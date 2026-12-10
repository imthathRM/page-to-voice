import logging
import os
import threading
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Dict, List, Optional

import fitz  # PyMuPDF
import numpy as np
from PIL import Image, ImageEnhance, ImageOps

BASE_DIR = Path(__file__).resolve().parent.parent

# Ensure PaddleX and Matplotlib store caches in writable workspace directories
os.environ.setdefault("PADDLE_PDX_CACHE_HOME", str(BASE_DIR / ".paddlex_cache"))
os.environ.setdefault("MPLCONFIGDIR", str(BASE_DIR / ".matplotlib_cache"))
os.environ.setdefault("PADDLE_PDX_DISABLE_MODEL_SOURCE_CHECK", "True")
os.environ.setdefault("PADDLE_PDX_ENABLE_MKLDNN_BYDEFAULT", "False")
os.environ.setdefault("HF_HUB_DISABLE_XET", "1")

logger = logging.getLogger("ocr_service")

_ocr_lock = threading.Lock()
_ocr_instances: Dict[str, Any] = {}

SUPPORTED_PADDLE_LANGUAGES = {"en", "ta"}


@dataclass
class OCRPageResult:
    text: str
    avg_confidence: float
    line_count: int
    engine_language: str
    low_confidence: bool = False
    language_limitation: Optional[str] = None
    error: Optional[str] = None


def is_paddleocr_available() -> bool:
    """Return True if PaddleOCR and PaddlePaddle can be imported."""
    try:
        import paddleocr  # noqa: F401
        return True
    except Exception:
        return False


def _get_paddle_ocr(language: str = "en") -> tuple[Any, str, Optional[str]]:
    """
    Lazily initialize and cache a PaddleOCR engine for the requested language.
    Returns: (ocr_instance, actual_ocr_lang, limitation_note)
    """
    norm_lang = (language or "en").strip().lower()
    limitation_note: Optional[str] = None

    if norm_lang == "si":
        limitation_note = (
            "PaddleOCR does not include an official Sinhala (si) recognition model; "
            "using English/Latin OCR fallback."
        )
        target_lang = "en"
    elif norm_lang == "ta":
        target_lang = "ta"
    else:
        target_lang = "en"

    with _ocr_lock:
        if target_lang in _ocr_instances:
            return _ocr_instances[target_lang], target_lang, limitation_note

        try:
            from paddleocr import PaddleOCR
        except ImportError as exc:
            raise RuntimeError(
                "PaddleOCR is not installed. Install 'paddlepaddle' and 'paddleocr' to process scanned/image PDFs."
            ) from exc

        kwargs: Dict[str, Any] = {
            "use_doc_orientation_classify": False,
            "use_doc_unwarping": False,
            "use_textline_orientation": False,
            "enable_mkldnn": False,
        }
        if target_lang == "ta":
            # Use PP-OCRv4_mobile_det with Tamil recognition model (avoids PP-OCRv5_server_det CPU crash on Windows)
            kwargs["text_detection_model_name"] = "PP-OCRv4_mobile_det"
            kwargs["text_recognition_model_name"] = "ta_PP-OCRv5_mobile_rec"
        else:
            kwargs["lang"] = target_lang
            kwargs["ocr_version"] = "PP-OCRv4"

        try:
            instance = PaddleOCR(**kwargs)
            _ocr_instances[target_lang] = instance
            return instance, target_lang, limitation_note
        except Exception as exc:
            logger.error(f"Failed to initialize PaddleOCR (lang={target_lang}): {exc}")
            raise RuntimeError(f"Failed to initialize PaddleOCR engine ({target_lang}): {exc}") from exc


def _preprocess_for_poor_quality(image_rgb: np.ndarray) -> np.ndarray:
    """Enhance low-contrast / washed-out page scans using PIL autocontrast & mild sharpening."""
    pil_img = Image.fromarray(image_rgb)
    gray = pil_img.convert("L")
    enhanced = ImageOps.autocontrast(gray, cutoff=1)
    enhanced = ImageEnhance.Contrast(enhanced).enhance(1.35)
    enhanced = ImageEnhance.Sharpness(enhanced).enhance(1.3)
    return np.array(enhanced.convert("RGB"))


def _sort_ocr_lines_reading_order(
    polys: List[Any],
    texts: List[str],
    scores: List[float],
    min_confidence: float = 0.30,
) -> tuple[str, float, int]:
    """
    Order OCR text detections top-to-bottom, left-to-right, clustering boxes on the same line.
    Filters ultra-low-confidence noise (< min_confidence).
    """
    items = []
    for poly, txt, score in zip(polys, texts, scores):
        clean_txt = (txt or "").strip()
        conf = float(score) if score is not None else 0.0
        if not clean_txt or conf < min_confidence:
            continue

        pts = np.asarray(poly, dtype=float)
        if pts.ndim != 2 or len(pts) == 0:
            continue
        x_min = float(np.min(pts[:, 0]))
        y_min = float(np.min(pts[:, 1]))
        y_max = float(np.max(pts[:, 1]))
        height = max(4.0, y_max - y_min)
        y_center = (y_min + y_max) / 2.0
        items.append({
            "text": clean_txt,
            "conf": conf,
            "x_min": x_min,
            "y_center": y_center,
            "height": height,
        })

    if not items:
        return "", 0.0, 0

    # Sort top-to-bottom first
    items.sort(key=lambda it: (it["y_center"], it["x_min"]))

    # Group into horizontal lines
    lines: List[List[Dict[str, Any]]] = []
    for item in items:
        if not lines:
            lines.append([item])
            continue
        last_line = lines[-1]
        avg_y = sum(x["y_center"] for x in last_line) / len(last_line)
        avg_h = sum(x["height"] for x in last_line) / len(last_line)
        if abs(item["y_center"] - avg_y) <= max(avg_h, item["height"]) * 0.55:
            last_line.append(item)
        else:
            lines.append([item])

    ordered_lines: List[str] = []
    kept_confs: List[float] = []
    for line in lines:
        line.sort(key=lambda x: x["x_min"])
        ordered_lines.append(" ".join(x["text"] for x in line))
        kept_confs.extend(x["conf"] for x in line)

    avg_conf = round(sum(kept_confs) / len(kept_confs), 3) if kept_confs else 0.0
    return "\n".join(ordered_lines), avg_conf, len(ordered_lines)


def _run_paddle_predict(ocr_engine: Any, image_rgb: np.ndarray) -> tuple[str, float, int]:
    """Execute PaddleOCR predict() on an RGB numpy array and parse reading-order text."""
    results = list(ocr_engine.predict(image_rgb))
    if not results:
        return "", 0.0, 0

    res = results[0]
    texts = list(res.get("rec_texts") or []) if hasattr(res, "get") else []
    scores = list(res.get("rec_scores") or []) if hasattr(res, "get") else []
    polys = list(res.get("rec_polys") or []) if hasattr(res, "get") else []

    if not texts:
        return "", 0.0, 0

    return _sort_ocr_lines_reading_order(polys, texts, scores)


def ocr_image_array(image_rgb: np.ndarray, language: str = "en") -> OCRPageResult:
    """
    Run PaddleOCR on an RGB numpy array with poor-image contrast retry fallback.
    """
    try:
        ocr_engine, actual_lang, limitation_note = _get_paddle_ocr(language)
    except Exception as exc:
        return OCRPageResult(
            text="",
            avg_confidence=0.0,
            line_count=0,
            engine_language=language,
            error=str(exc),
        )

    try:
        text, avg_conf, line_count = _run_paddle_predict(ocr_engine, image_rgb)

        # If image yielded weak/empty OCR (poor scan quality), retry with contrast enhancement
        if not text.strip() or avg_conf < 0.58:
            enhanced_rgb = _preprocess_for_poor_quality(image_rgb)
            enh_text, enh_conf, enh_lines = _run_paddle_predict(ocr_engine, enhanced_rgb)
            if enh_text.strip() and (len(enh_text) > len(text) or enh_conf > avg_conf):
                text, avg_conf, line_count = enh_text, enh_conf, enh_lines

        return OCRPageResult(
            text=text,
            avg_confidence=avg_conf,
            line_count=line_count,
            engine_language=actual_lang,
            low_confidence=bool(text.strip() and avg_conf < 0.60),
            language_limitation=limitation_note,
        )
    except Exception as exc:
        logger.error(f"PaddleOCR prediction failed: {exc}")
        return OCRPageResult(
            text="",
            avg_confidence=0.0,
            line_count=0,
            engine_language=actual_lang,
            language_limitation=limitation_note,
            error=f"OCR recognition error: {exc}",
        )


def render_pdf_page_to_rgb(page: fitz.Page, dpi: int = 250) -> np.ndarray:
    """Render a PyMuPDF PDF page to an RGB numpy array without alpha channel."""
    scale = dpi / 72.0
    pix = page.get_pixmap(matrix=fitz.Matrix(scale, scale), colorspace=fitz.csRGB, alpha=False)
    arr = np.frombuffer(pix.samples, dtype=np.uint8).reshape(pix.height, pix.width, pix.n)
    return arr


def ocr_pdf_page(page: fitz.Page, language: str = "en", dpi: int = 250) -> OCRPageResult:
    """Render a PDF page using PyMuPDF and extract text via PaddleOCR."""
    image_rgb = render_pdf_page_to_rgb(page, dpi=dpi)
    return ocr_image_array(image_rgb, language=language)
