import logging
import re
import zipfile
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

import docx  # python-docx
from docx.oxml.table import CT_Tbl
from docx.oxml.text.paragraph import CT_P
from docx.table import Table
from docx.text.paragraph import Paragraph
import fitz  # PyMuPDF
from bs4 import BeautifulSoup
from charset_normalizer import from_bytes
from ebooklib import epub
from odf import opendocument, teletype
from pptx import Presentation
from striprtf.striprtf import rtf_to_text

from services.converter_service import (
    convert_mobi_to_epub,
    convert_with_libreoffice,
)
from services.ocr_service import ocr_pdf_page
from services.text_processor import detect_language

logger = logging.getLogger("document_parser")


class ParsedDocument:
    """Unified extracted representation across all 13 supported document formats."""

    def __init__(
        self,
        full_text: str,
        page_count: int = 1,
        headings: Optional[List[Dict[str, Any]]] = None,
        metadata: Optional[Dict[str, Any]] = None,
        pages_text: Optional[List[str]] = None,
        document_format: str = "Unknown",
        processing_mode: str = "text",
        sections: Optional[List[Dict[str, Any]]] = None,
    ):
        self.full_text = full_text
        self.page_count = page_count
        self.headings = headings or []
        self.metadata = metadata or {}
        self.pages_text = pages_text or []
        self.document_format = document_format
        self.processing_mode = processing_mode
        self.sections = sections or []


def _extract_pdf_page_blocks_and_headings(page: fitz.Page, page_num: int) -> Tuple[str, List[Dict[str, Any]]]:
    """
    Extract digital text in reading order using PyMuPDF blocks/dict and identify
    heading candidates based on font sizes and bold styling.
    """
    blocks = page.get_text("blocks") or []
    # Filter text blocks (block_type == 0) and sort top-to-bottom, left-to-right
    text_blocks = [b for b in blocks if len(b) >= 7 and b[6] == 0 and (b[4] or "").strip()]
    text_blocks.sort(key=lambda b: (round(b[1] / 12.0), b[0]))

    ordered_parts = [b[4].strip() for b in text_blocks if (b[4] or "").strip()]
    digital_text = "\n\n".join(ordered_parts).strip()

    # Collect heading candidates from font spans
    headings: List[Dict[str, Any]] = []
    try:
        page_dict = page.get_text("dict")
        span_sizes: List[float] = []
        line_candidates: List[Tuple[str, float, bool]] = []

        for block in page_dict.get("blocks", []):
            if block.get("type") != 0:
                continue
            for line in block.get("lines", []):
                spans = line.get("spans", [])
                if not spans:
                    continue
                line_text = "".join(sp.get("text", "") for sp in spans).strip()
                if not line_text:
                    continue
                max_size = max(float(sp.get("size", 0)) for sp in spans)
                is_bold = any(bool(sp.get("flags", 0) & 16) or "bold" in (sp.get("font", "").lower()) for sp in spans)
                span_sizes.extend(float(sp.get("size", 0)) for sp in spans if (sp.get("text") or "").strip())
                if len(line_text) <= 100:
                    line_candidates.append((line_text, max_size, is_bold))

        if span_sizes:
            sorted_sizes = sorted(span_sizes)
            median_size = sorted_sizes[len(sorted_sizes) // 2]
            for line_text, max_size, is_bold in line_candidates:
                if max_size >= median_size * 1.18 or (is_bold and max_size >= median_size and len(line_text.split()) <= 10):
                    headings.append({"level": 1 if max_size >= median_size * 1.3 else 2, "title": line_text, "page": page_num + 1})
    except Exception:
        pass

    return digital_text, headings


def _page_has_visual_content(page: fitz.Page) -> bool:
    """Return True if a PDF page contains embedded images or non-trivial vector drawings."""
    if page.get_images(full=True):
        return True
    if page.get_drawings():
        return True
    return False


def extract_text_from_pdf(filepath: str, ocr_language: Optional[str] = None) -> ParsedDocument:
    """
    Extract text from Digital, Scanned, Mixed, and Image-Based PDFs using PyMuPDF + PaddleOCR:
    - Classifies each page individually.
    - Extracts digital text directly with PyMuPDF (never runs OCR unnecessarily on digital pages).
    - Renders scanned / image-based pages with PyMuPDF and runs PaddleOCR.
    - Preserves original page order and produces accurate format classification.
    """
    try:
        doc = fitz.open(filepath)
    except Exception as exc:
        raise ValueError(f"Failed to open PDF file (it may be corrupted): {exc}") from exc

    try:
        if doc.is_encrypted or doc.needs_pass:
            raise ValueError("This PDF document is password-protected and cannot be processed.")

        total_pages = len(doc)
        if total_pages == 0:
            raise ValueError("This PDF file contains no pages.")

        # Extract PDF table of contents bookmarks
        headings: List[Dict[str, Any]] = []
        toc = doc.get_toc() or []
        for item in toc:
            if len(item) >= 2 and (item[1] or "").strip():
                headings.append({
                    "level": int(item[0]),
                    "title": item[1].strip(),
                    "page": int(item[2]) if len(item) > 2 else 1,
                })

        pages_text: List[str] = []
        digital_pages_count = 0
        ocr_pages_count = 0
        pure_image_pages_count = 0
        ocr_confidences: List[float] = []
        low_confidence_pages: List[int] = []
        ocr_errors: List[str] = []
        limitation_notes: List[str] = []

        # Guess initial OCR language if caller didn't specify (from any digital text or title)
        sample_digital_text = ""
        for p_idx in range(min(3, total_pages)):
            sample_digital_text += "\n" + (doc[p_idx].get_text("text") or "")
        if not ocr_language and len(sample_digital_text.strip()) >= 30:
            ocr_language, _ = detect_language(sample_digital_text)
        active_ocr_lang = ocr_language or "en"

        for page_num in range(total_pages):
            page = doc[page_num]
            digital_text, page_headings = _extract_pdf_page_blocks_and_headings(page, page_num)
            headings.extend(page_headings)

            non_ws_chars = len(re.sub(r"\s+", "", digital_text))
            page_images = page.get_images(full=True)
            page_fonts = page.get_fonts(full=True)

            if non_ws_chars >= 30:
                # Digital page: use PyMuPDF output directly without invoking OCR
                digital_pages_count += 1
                pages_text.append(digital_text)
            elif _page_has_visual_content(page):
                # Scanned or image-based page: render with PyMuPDF and run PaddleOCR
                is_pure_image = non_ws_chars == 0 and len(page_fonts) == 0 and len(page_images) > 0
                ocr_res = ocr_pdf_page(page, language=active_ocr_lang, dpi=250)

                if ocr_res.language_limitation and ocr_res.language_limitation not in limitation_notes:
                    limitation_notes.append(ocr_res.language_limitation)

                if ocr_res.error:
                    ocr_errors.append(f"Page {page_num + 1}: {ocr_res.error}")

                if ocr_res.text.strip():
                    ocr_pages_count += 1
                    if is_pure_image:
                        pure_image_pages_count += 1
                    if ocr_res.avg_confidence > 0:
                        ocr_confidences.append(ocr_res.avg_confidence)
                    if ocr_res.low_confidence:
                        low_confidence_pages.append(page_num + 1)
                    pages_text.append(ocr_res.text.strip())
                elif digital_text.strip():
                    # Minimal text existed and OCR found nothing better
                    digital_pages_count += 1
                    pages_text.append(digital_text.strip())
                else:
                    ocr_pages_count += 1
                    if is_pure_image:
                        pure_image_pages_count += 1
                    pages_text.append("")
            else:
                if digital_text.strip():
                    digital_pages_count += 1
                    pages_text.append(digital_text.strip())
                else:
                    pages_text.append("")

            # Release page references promptly for large PDFs
            page = None

        # Classify PDF subtype based on actual per-page content
        if digital_pages_count > 0 and ocr_pages_count == 0:
            pdf_classification = "Digital PDF"
            processing_mode = "pymupdf"
        elif digital_pages_count > 0 and ocr_pages_count > 0:
            pdf_classification = "Mixed PDF"
            processing_mode = "pymupdf+paddleocr"
        elif ocr_pages_count > 0 and pure_image_pages_count == ocr_pages_count:
            pdf_classification = "Image-Based PDF"
            processing_mode = "pymupdf+paddleocr"
        elif ocr_pages_count > 0:
            pdf_classification = "Scanned PDF"
            processing_mode = "pymupdf+paddleocr"
        else:
            pdf_classification = "Digital PDF"
            processing_mode = "pymupdf"

        full_text = "\n\n".join(p for p in pages_text if p.strip()).strip()
        if not full_text:
            if ocr_errors:
                raise RuntimeError(f"OCR extraction failed: {ocr_errors[0]}")
            raise ValueError("No readable text could be extracted from this PDF. Pages may be blank or unreadable.")

        avg_ocr_conf = round(sum(ocr_confidences) / len(ocr_confidences), 3) if ocr_confidences else None
        raw_meta = doc.metadata or {}

        metadata: Dict[str, Any] = {
            "format": "PDF",
            "pdf_classification": pdf_classification,
            "page_count": total_pages,
            "digital_pages": digital_pages_count,
            "ocr_pages": ocr_pages_count,
            "pure_image_pages": pure_image_pages_count,
            "avg_ocr_confidence": avg_ocr_conf,
            "low_confidence_pages": low_confidence_pages,
            "author": (raw_meta.get("author") or "").strip() or None,
            "title": (raw_meta.get("title") or "").strip() or None,
        }
        if limitation_notes:
            metadata["ocr_warnings"] = limitation_notes
        if ocr_errors:
            metadata["ocr_errors"] = ocr_errors

        return ParsedDocument(
            full_text=full_text,
            page_count=total_pages,
            headings=headings,
            metadata=metadata,
            pages_text=pages_text,
            document_format=pdf_classification,
            processing_mode=processing_mode,
        )
    finally:
        doc.close()


def _format_docx_table(table: Table) -> str:
    """Extract table rows cleanly, deduplicating horizontally merged cells."""
    rows_text: List[str] = []
    for row in table.rows:
        seen_tcs = set()
        cells: List[str] = []
        for cell in row.cells:
            tc_id = id(cell._tc)
            if tc_id in seen_tcs:
                continue
            seen_tcs.add(tc_id)
            cell_txt = " ".join(p.text.strip() for p in cell.paragraphs if p.text.strip())
            if cell_txt:
                cells.append(cell_txt)
        if cells:
            rows_text.append(" | ".join(cells))
    return "\n".join(rows_text)


def extract_text_from_docx(filepath: str) -> ParsedDocument:
    """
    Extract paragraphs, headings, lists, and tables in exact document reading order
    using python-docx.
    """
    with open(filepath, "rb") as f:
        magic = f.read(8)
    if magic.startswith(b"\xD0\xCF\x11\xE0"):
        raise ValueError("This DOCX file is encrypted or password-protected and cannot be opened.")

    try:
        document = docx.Document(filepath)
    except Exception as exc:
        raise ValueError(f"Failed to read DOCX document (it may be corrupted or encrypted): {exc}") from exc

    blocks_text: List[str] = []
    headings: List[Dict[str, Any]] = []
    paragraph_count = 0
    table_count = 0

    for child in document.element.body.iterchildren():
        if isinstance(child, CT_P):
            para = Paragraph(child, document)
            p_text = para.text.strip()
            if not p_text:
                continue

            paragraph_count += 1
            style_name = (para.style.name or "").lower() if para.style else ""

            if "heading" in style_name or style_name == "title":
                level = 1
                m = re.search(r"(\d+)", style_name)
                if m:
                    level = int(m.group(1))
                headings.append({"level": level, "title": p_text, "paragraph_index": paragraph_count})
                blocks_text.append(p_text)
                continue

            # Preserve list item formatting
            has_num_pr = para._p.pPr is not None and para._p.pPr.numPr is not None
            if ("list" in style_name or has_num_pr) and not re.match(r"^(?:[-*•◦]|\d+[.)])\s+", p_text):
                blocks_text.append(f"• {p_text}")
            else:
                blocks_text.append(p_text)

        elif isinstance(child, CT_Tbl):
            tbl = Table(child, document)
            tbl_text = _format_docx_table(tbl)
            if tbl_text:
                table_count += 1
                blocks_text.append(tbl_text)

    full_text = "\n\n".join(blocks_text).strip()
    if not full_text:
        raise ValueError("This DOCX document contains no readable text.")

    core_props = getattr(document, "core_properties", None)
    metadata = {
        "format": "DOCX",
        "paragraph_count": paragraph_count,
        "table_count": table_count,
        "heading_count": len(headings),
        "author": (getattr(core_props, "author", None) or "").strip() or None,
        "title": (getattr(core_props, "title", None) or "").strip() or None,
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=max(1, paragraph_count // 25),
        headings=headings,
        metadata=metadata,
        document_format="DOCX",
        processing_mode="python-docx",
    )


def extract_text_from_doc(filepath: str) -> ParsedDocument:
    """
    Convert legacy .doc to .docx using LibreOffice (without modifying the original file)
    and extract structured content using python-docx.
    """
    with convert_with_libreoffice(filepath, target_format="docx") as converted_docx:
        parsed = extract_text_from_docx(str(converted_docx))
        parsed.document_format = "DOC"
        parsed.processing_mode = "libreoffice+python-docx"
        parsed.metadata["format"] = "DOC"
        parsed.metadata["converted_via"] = "LibreOffice"
        return parsed


def extract_text_from_txt(filepath: str) -> ParsedDocument:
    """
    Extract text from a plain TXT file using Python file handling with encoding detection
    (UTF-8, UTF-8-BOM, UTF-16, Windows-1252, Latin-1) while preserving paragraphs and structure.
    """
    raw_bytes = Path(filepath).read_bytes()
    if not raw_bytes:
        raise ValueError("This TXT file is empty.")

    content: Optional[str] = None

    # Check explicit BOMs first
    if raw_bytes.startswith(b"\xef\xbb\xbf"):
        content = raw_bytes.decode("utf-8-sig", errors="replace")
    elif raw_bytes.startswith((b"\xff\xfe", b"\xfe\xff")):
        content = raw_bytes.decode("utf-16", errors="replace")
    else:
        for enc in ("utf-8",):
            try:
                content = raw_bytes.decode(enc)
                break
            except UnicodeDecodeError:
                pass

    if content is None:
        best_match = from_bytes(raw_bytes).best()
        if best_match is not None:
            content = str(best_match)
            detected_encoding = best_match.encoding
        else:
            detected_encoding = "latin-1"
            content = raw_bytes.decode("latin-1", errors="replace")
    else:
        detected_encoding = "utf-8"

    lines = content.splitlines()
    non_empty_lines = [ln for ln in lines if ln.strip()]
    if not non_empty_lines:
        raise ValueError("This TXT file contains no readable text.")

    full_text = "\n".join(lines).strip()
    metadata = {
        "format": "TXT",
        "encoding": detected_encoding,
        "line_count": len(lines),
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=max(1, len(lines) // 45),
        headings=[],
        metadata=metadata,
        document_format="TXT",
        processing_mode="python-io",
    )


def extract_text_from_rtf(filepath: str) -> ParsedDocument:
    """
    Extract readable text from an RTF file using striprtf, removing control codes
    while preserving paragraph breaks.
    """
    raw_bytes = Path(filepath).read_bytes()
    if not raw_bytes:
        raise ValueError("This RTF file is empty.")

    try:
        raw_rtf = raw_bytes.decode("utf-8")
    except UnicodeDecodeError:
        raw_rtf = raw_bytes.decode("latin-1", errors="replace")

    try:
        extracted = rtf_to_text(raw_rtf, errors="ignore")
    except Exception as exc:
        raise ValueError(f"Failed to parse RTF file (it may be corrupted): {exc}") from exc

    if not extracted or not extracted.strip():
        raise ValueError("No readable text could be extracted from this RTF file.")

    # Normalize paragraph breaks from striprtf output
    paragraphs = [p.strip() for p in re.split(r"\n{2,}", extracted.replace("\r\n", "\n")) if p.strip()]
    full_text = "\n\n".join(paragraphs) if paragraphs else extracted.strip()

    metadata = {
        "format": "RTF",
        "paragraph_count": len(paragraphs),
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=max(1, len(paragraphs) // 25),
        headings=[],
        metadata=metadata,
        document_format="RTF",
        processing_mode="striprtf",
    )


def _check_epub_drm(filepath: str) -> None:
    """Detect DRM-encrypted EPUB files without attempting any bypass."""
    try:
        with zipfile.ZipFile(filepath, "r") as zf:
            if "META-INF/encryption.xml" in zf.namelist():
                enc_xml = zf.read("META-INF/encryption.xml").decode("utf-8", errors="ignore")
                # Allow benign font obfuscation, reject actual content encryption / DRM
                if "EncryptedData" in enc_xml and "adobe" not in enc_xml.lower() and "idpf.org/2008/embedding" not in enc_xml:
                    raise ValueError("This EPUB file is DRM-protected or encrypted and cannot be processed.")
    except zipfile.BadZipFile as exc:
        raise ValueError("This EPUB file is corrupted or not a valid EPUB archive.") from exc


def _extract_html_blocks(html_bytes: bytes) -> Tuple[str, List[Dict[str, Any]], Optional[str]]:
    """Parse XHTML/HTML content in DOM order into structured text and headings."""
    try:
        soup = BeautifulSoup(html_bytes, "lxml")
    except Exception:
        soup = BeautifulSoup(html_bytes, "html.parser")

    for tag in soup(["script", "style", "noscript"]):
        tag.decompose()

    root = soup.body or soup
    blocks: List[str] = []
    headings: List[Dict[str, Any]] = []
    first_heading: Optional[str] = None

    block_tags = {"h1", "h2", "h3", "h4", "h5", "h6", "p", "li", "blockquote", "pre", "tr"}
    for el in root.find_all(list(block_tags)):
        # Skip nested elements whose parent block is already processed (e.g., <p> inside <li> or <td>)
        if el.name == "p" and el.find_parent(["li", "td", "th", "blockquote"]):
            continue
        if el.name == "tr":
            cells = [" ".join(c.get_text(" ", strip=True).split()) for c in el.find_all(["td", "th"])]
            cells = [c for c in cells if c]
            if cells:
                blocks.append(" | ".join(cells))
            continue

        text = " ".join(el.get_text(" ", strip=True).split())
        if not text:
            continue

        if el.name in {"h1", "h2", "h3", "h4", "h5", "h6"}:
            level = int(el.name[1])
            headings.append({"level": level, "title": text})
            if first_heading is None:
                first_heading = text
            blocks.append(text)
        elif el.name == "li":
            blocks.append(f"• {text}")
        else:
            blocks.append(text)

    if not blocks:
        fallback_txt = " ".join(root.get_text(" ", strip=True).split())
        if fallback_txt:
            blocks.append(fallback_txt)

    return "\n\n".join(blocks), headings, first_heading


def extract_text_from_epub(filepath: str) -> ParsedDocument:
    """
    Extract metadata, headings, chapters, and ordered content from an EPUB file
    using EbookLib while strictly following the EPUB spine reading order.
    """
    _check_epub_drm(filepath)
    try:
        book = epub.read_epub(filepath)
    except Exception as exc:
        raise ValueError(f"Failed to read EPUB file (it may be corrupted or DRM-protected): {exc}") from exc

    titles = book.get_metadata("DC", "title")
    creators = book.get_metadata("DC", "creator")
    languages = book.get_metadata("DC", "language")

    book_title = titles[0][0].strip() if titles and titles[0] and titles[0][0] else None
    book_author = creators[0][0].strip() if creators and creators[0] and creators[0][0] else None
    book_language = languages[0][0].strip() if languages and languages[0] and languages[0][0] else None

    all_headings: List[Dict[str, Any]] = []
    sections: List[Dict[str, Any]] = []
    spine_texts: List[str] = []

    spine_items = book.spine or []
    for idx, spine_entry in enumerate(spine_items, start=1):
        item_id = spine_entry[0] if isinstance(spine_entry, (tuple, list)) else spine_entry
        if item_id == "nav":
            continue
        item = book.get_item_with_id(item_id)
        if item is None:
            continue

        section_text, item_headings, first_heading = _extract_html_blocks(item.get_content())
        if not section_text.strip():
            continue

        # Skip short pure table-of-contents / cover boilerplate only if it has <= 3 words and no prose
        section_title = first_heading or f"Chapter {len(sections) + 1}"
        all_headings.extend(item_headings)
        sections.append({"title": section_title, "text": section_text})
        spine_texts.append(section_text)

    full_text = "\n\n".join(spine_texts).strip()
    if not full_text:
        raise ValueError("No readable text could be extracted from this EPUB file.")

    metadata = {
        "format": "EPUB",
        "title": book_title,
        "author": book_author,
        "book_language": book_language,
        "spine_chapters": len(sections),
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=max(1, len(sections)),
        headings=all_headings,
        metadata=metadata,
        document_format="EPUB",
        processing_mode="ebooklib",
        sections=sections,
    )


def extract_text_from_mobi(filepath: str) -> ParsedDocument:
    """
    Convert MOBI to EPUB using Calibre's ebook-convert (without modifying original file)
    and extract content/chapters using EbookLib.
    """
    with convert_mobi_to_epub(filepath) as converted_epub:
        parsed = extract_text_from_epub(str(converted_epub))
        parsed.document_format = "MOBI"
        parsed.processing_mode = "calibre+ebooklib"
        parsed.metadata["format"] = "MOBI"
        parsed.metadata["converted_via"] = "Calibre"
        return parsed


def _walk_odt_nodes(node: Any, blocks: List[str], headings: List[Dict[str, Any]]) -> None:
    """Recursively extract headings, paragraphs, lists, and tables from ODT XML in document order."""
    qname = getattr(node, "qname", None)
    local_name = qname[1] if isinstance(qname, tuple) and len(qname) == 2 else ""

    if local_name == "h":
        txt = teletype.extractText(node).strip()
        if txt:
            level_attr = node.getAttribute("outlinelevel") if hasattr(node, "getAttribute") else None
            level = int(level_attr) if level_attr and str(level_attr).isdigit() else 1
            headings.append({"level": level, "title": txt})
            blocks.append(txt)
        return

    if local_name == "p":
        txt = teletype.extractText(node).strip()
        if txt:
            blocks.append(txt)
        return

    if local_name == "list":
        for child in getattr(node, "childNodes", []):
            child_qname = getattr(child, "qname", None)
            child_local = child_qname[1] if isinstance(child_qname, tuple) and len(child_qname) == 2 else ""
            if child_local == "list-item":
                item_blocks: List[str] = []
                for sub in getattr(child, "childNodes", []):
                    sub_q = getattr(sub, "qname", None)
                    sub_l = sub_q[1] if isinstance(sub_q, tuple) and len(sub_q) == 2 else ""
                    if sub_l == "list":
                        _walk_odt_nodes(sub, blocks, headings)
                    else:
                        t = teletype.extractText(sub).strip()
                        if t:
                            item_blocks.append(t)
                if item_blocks:
                    blocks.append(f"• {' '.join(item_blocks)}")
        return

    if local_name == "table":
        for row in getattr(node, "childNodes", []):
            row_q = getattr(row, "qname", None)
            row_l = row_q[1] if isinstance(row_q, tuple) and len(row_q) == 2 else ""
            if row_l == "table-row":
                cells = []
                for cell in getattr(row, "childNodes", []):
                    cell_q = getattr(cell, "qname", None)
                    cell_l = cell_q[1] if isinstance(cell_q, tuple) and len(cell_q) == 2 else ""
                    if cell_l == "table-cell":
                        c_txt = " ".join(teletype.extractText(cell).split())
                        if c_txt:
                            cells.append(c_txt)
                if cells:
                    blocks.append(" | ".join(cells))
        return

    for child in getattr(node, "childNodes", []):
        _walk_odt_nodes(child, blocks, headings)


def extract_text_from_odt(filepath: str) -> ParsedDocument:
    """
    Extract headings, paragraphs, lists, and tables in logical order from an ODT file using odfpy.
    """
    try:
        with zipfile.ZipFile(filepath, "r") as zf:
            if "META-INF/manifest.xml" in zf.namelist():
                manifest = zf.read("META-INF/manifest.xml").decode("utf-8", errors="ignore")
                if "encryption-data" in manifest:
                    raise ValueError("This ODT document is password-protected and cannot be processed.")
        doc = opendocument.load(filepath)
    except ValueError:
        raise
    except Exception as exc:
        raise ValueError(f"Failed to load ODT document (it may be corrupted): {exc}") from exc

    blocks: List[str] = []
    headings: List[Dict[str, Any]] = []
    if getattr(doc, "text", None) is not None:
        _walk_odt_nodes(doc.text, blocks, headings)

    full_text = "\n\n".join(blocks).strip()
    if not full_text:
        raise ValueError("This ODT document contains no readable text.")

    metadata = {
        "format": "ODT",
        "paragraph_count": len(blocks),
        "heading_count": len(headings),
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=max(1, len(blocks) // 25),
        headings=headings,
        metadata=metadata,
        document_format="ODT",
        processing_mode="odfpy",
    )


def _extract_pptx_shape_text(shape: Any, blocks: List[str]) -> None:
    """Recursively extract text frames, bulleted paragraphs, tables, and group shapes."""
    if getattr(shape, "has_text_frame", False):
        para_lines: List[str] = []
        for p in shape.text_frame.paragraphs:
            txt = p.text.strip()
            if not txt:
                continue
            level = getattr(p, "level", 0) or 0
            if level > 0 and not re.match(r"^(?:[-*•]|\d+[.)])\s+", txt):
                para_lines.append(f"• {txt}")
            else:
                para_lines.append(txt)
        if para_lines:
            blocks.append("\n".join(para_lines))

    if getattr(shape, "has_table", False):
        rows_text: List[str] = []
        for row in shape.table.rows:
            cells = [" ".join(cell.text.split()) for cell in row.cells if cell.text.strip()]
            if cells:
                rows_text.append(" | ".join(cells))
        if rows_text:
            blocks.append("\n".join(rows_text))

    if hasattr(shape, "shapes"):
        nested = sorted(shape.shapes, key=lambda s: (getattr(s, "top", 0) or 0, getattr(s, "left", 0) or 0))
        for sub_shape in nested:
            _extract_pptx_shape_text(sub_shape, blocks)


def extract_text_from_pptx(filepath: str) -> ParsedDocument:
    """
    Extract slide titles, text boxes, paragraphs, bullet points, and tables in slide order
    using python-pptx. Represents each slide as an ordered content section.
    """
    with open(filepath, "rb") as f:
        magic = f.read(8)
    if magic.startswith(b"\xD0\xCF\x11\xE0"):
        raise ValueError("This PPTX presentation is encrypted or password-protected and cannot be opened.")

    try:
        prs = Presentation(filepath)
    except Exception as exc:
        raise ValueError(f"Failed to open PPTX presentation (it may be corrupted or encrypted): {exc}") from exc

    sections: List[Dict[str, Any]] = []
    headings: List[Dict[str, Any]] = []
    slide_texts: List[str] = []

    for slide_idx, slide in enumerate(prs.slides, start=1):
        title_shape = getattr(slide.shapes, "title", None)
        slide_title_raw = title_shape.text.strip() if title_shape and title_shape.has_text_frame else ""

        ordered_shapes = sorted(
            slide.shapes,
            key=lambda s: (getattr(s, "top", 0) or 0, getattr(s, "left", 0) or 0),
        )
        body_blocks: List[str] = []
        for shape in ordered_shapes:
            if title_shape is not None and shape == title_shape:
                continue
            _extract_pptx_shape_text(shape, body_blocks)

        section_title = f"Slide {slide_idx}: {slide_title_raw}" if slide_title_raw else f"Slide {slide_idx}"
        content_parts = ([slide_title_raw] if slide_title_raw else []) + body_blocks
        slide_full = "\n\n".join(part for part in content_parts if part.strip()).strip()
        if not slide_full:
            continue

        headings.append({"level": 1, "title": section_title, "slide": slide_idx})
        sections.append({"title": section_title, "text": slide_full})
        slide_texts.append(slide_full)

    full_text = "\n\n".join(slide_texts).strip()
    if not full_text:
        raise ValueError("This PPTX presentation contains no readable text.")

    metadata = {
        "format": "PPTX",
        "page_count": len(prs.slides),
        "slide_count": len(prs.slides),
        "non_empty_slides": len(sections),
    }
    return ParsedDocument(
        full_text=full_text,
        page_count=len(prs.slides),
        headings=headings,
        metadata=metadata,
        document_format="PPTX",
        processing_mode="python-pptx",
        sections=sections,
    )


def extract_text_from_ppt(filepath: str) -> ParsedDocument:
    """
    Convert legacy .ppt to .pptx using LibreOffice (without modifying original file)
    and extract slide content using python-pptx.
    """
    with convert_with_libreoffice(filepath, target_format="pptx") as converted_pptx:
        parsed = extract_text_from_pptx(str(converted_pptx))
        parsed.document_format = "PPT"
        parsed.processing_mode = "libreoffice+python-pptx"
        parsed.metadata["format"] = "PPT"
        parsed.metadata["converted_via"] = "LibreOffice"
        return parsed


def extract_document_text(filepath: str, ocr_language: Optional[str] = None) -> ParsedDocument:
    """
    Master extraction router based on file extension across all 13 document types:
    - PDF (.pdf): Digital PDF, Scanned PDF, Mixed PDF, Image-Based PDF
    - Word (.docx, .doc)
    - Text / Rich Text (.txt, .rtf)
    - Ebooks (.epub, .mobi)
    - OpenDocument (.odt)
    - Presentations (.pptx, .ppt)
    """
    ext = Path(filepath).suffix.lower()
    if ext == ".pdf":
        return extract_text_from_pdf(filepath, ocr_language=ocr_language)
    elif ext == ".docx":
        return extract_text_from_docx(filepath)
    elif ext == ".doc":
        return extract_text_from_doc(filepath)
    elif ext == ".txt":
        return extract_text_from_txt(filepath)
    elif ext == ".rtf":
        return extract_text_from_rtf(filepath)
    elif ext == ".epub":
        return extract_text_from_epub(filepath)
    elif ext == ".mobi":
        return extract_text_from_mobi(filepath)
    elif ext == ".odt":
        return extract_text_from_odt(filepath)
    elif ext == ".pptx":
        return extract_text_from_pptx(filepath)
    elif ext == ".ppt":
        return extract_text_from_ppt(filepath)
    else:
        raise ValueError(f"Unsupported file format: {ext}")
