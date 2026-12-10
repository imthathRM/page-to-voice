import re
import unicodedata
from collections import Counter
from typing import Any, Dict, List, Optional, Tuple


# Patterns for confident page numbers and OCR noise
PAGE_NUMBER_LINE_RE = re.compile(
    r"^(?:"
    r"page\s*\d+(?:\s*(?:of|/)\s*\d+)?"
    r"|p\.\s*\d+"
    r"|[-–—\s]*\d{1,4}[-–—\s]*"
    r"|\d{1,4}\s*/\s*\d{1,4}"
    r")$",
    re.IGNORECASE,
)

# Isolated OCR symbol noise (lines with no letters or digits across EN/TA/SI)
OCR_NOISE_LINE_RE = re.compile(r"^[\s|_~^`°•·.,:;!?\"'\\/\-\+\*=\[\]\(\)\{\}<>]{1,8}$")

# List item / structural line starters that should NOT be merged into previous line
LIST_ITEM_RE = re.compile(
    r"^(?:[-*•◦▪‣]|(?:\d{1,3}|[a-zA-Z]|[ivxlcdmIVXLCDM]{1,5})[.)])\s+"
)

# Heading-like short line (title case or all caps or chapter/section marker)
STRUCTURAL_HEADING_RE = re.compile(
    r"^(?:"
    r"(?:chapter|section|part|unit|lesson|module|act|slide)\s+(?:\d+|[ivxlcdm]+|[a-z]+)"
    r"|(?:පරිච්ඡේදය|පරිච්ඡෙදය|කොටස|පාඩම|ඒකකය)\s*\d*"
    r"|(?:අத்தியாயம்|அத்தியாயம்|பகுதி|பாடம்|அலகு)\s*\d*"
    r"|\d+(?:\.\d+)*\s+[A-Z\u0B80-\u0BFF\u0D80-\u0DFF]"
    r")",
    re.IGNORECASE,
)


def _strip_repeated_headers_footers(pages_text: List[str]) -> List[str]:
    """
    Identify and remove repeated top headers and bottom footers across multi-page documents,
    plus confident standalone page numbers at page boundaries.
    Only activates header/footer stripping when >= 3 pages exist and repetition is confident.
    """
    if not pages_text:
        return []

    split_pages: List[List[str]] = [p.splitlines() for p in pages_text]
    first_lines: Counter = Counter()
    last_lines: Counter = Counter()

    for lines in split_pages:
        non_empty = [ln.strip() for ln in lines if ln.strip()]
        if not non_empty:
            continue
        top = non_empty[0]
        bottom = non_empty[-1]
        if 2 <= len(top) <= 90 and not PAGE_NUMBER_LINE_RE.match(top):
            first_lines[top] += 1
        if len(non_empty) > 1 and 2 <= len(bottom) <= 90 and not PAGE_NUMBER_LINE_RE.match(bottom):
            last_lines[bottom] += 1

    min_repeats = max(3, int(len(split_pages) * 0.5 + 0.5)) if len(split_pages) >= 3 else 999999
    repeated_headers = {line for line, cnt in first_lines.items() if cnt >= min_repeats}
    repeated_footers = {line for line, cnt in last_lines.items() if cnt >= min_repeats}

    cleaned_pages: List[str] = []
    for lines in split_pages:
        # Work on non-empty indices at top and bottom
        filtered = list(lines)

        # Trim top repeated header / page number
        for idx, ln in enumerate(filtered):
            stripped = ln.strip()
            if not stripped:
                continue
            if stripped in repeated_headers or PAGE_NUMBER_LINE_RE.match(stripped):
                filtered[idx] = ""
            break

        # Trim bottom repeated footer / page number
        for idx in range(len(filtered) - 1, -1, -1):
            stripped = filtered[idx].strip()
            if not stripped:
                continue
            if stripped in repeated_footers or PAGE_NUMBER_LINE_RE.match(stripped):
                filtered[idx] = ""
            break

        cleaned_pages.append("\n".join(filtered))

    return cleaned_pages


def _is_heading_or_list(line: str) -> bool:
    s = line.strip()
    if not s:
        return False
    if LIST_ITEM_RE.match(s):
        return True
    if STRUCTURAL_HEADING_RE.match(s) and len(s) <= 100:
        return True
    return False


def _reconstruct_paragraphs(text: str) -> str:
    """
    Reconstruct wrapped lines into paragraphs while preserving:
    - Explicit blank-line paragraph breaks
    - Headings and short title lines
    - Numbered and bulleted lists
    """
    raw_blocks = re.split(r"\n{2,}", text)
    reconstructed_blocks: List[str] = []

    for block in raw_blocks:
        lines = [ln.strip() for ln in block.splitlines() if ln.strip()]
        if not lines:
            continue

        out_lines: List[str] = []
        for idx, line in enumerate(lines):
            if not out_lines:
                out_lines.append(line)
                continue

            prev = out_lines[-1]
            # Keep line break if either line is a heading/list item or table row
            if (
                _is_heading_or_list(prev)
                or _is_heading_or_list(line)
                or "|" in prev
                or "|" in line
            ):
                out_lines.append(line)
                continue

            # Keep line break if previous line clearly ends a sentence/colon and is short or complete
            ends_sentence = prev[-1] in ".!?।:;"
            # If previous line does not end with sentence punctuation and is reasonably wrapped, join
            if not ends_sentence:
                out_lines[-1] = f"{prev} {line}"
            else:
                # Even if it ends with period, if it's a long wrapped line in the middle of a paragraph, keep
                # or join? Preserving sentence-end breaks only when short keeps intentional line lists intact,
                # while joining long wrapped prose (> 55 chars) reconstructs paragraphs cleanly.
                if len(prev) >= 55 and line[0].isupper():
                    out_lines[-1] = f"{prev} {line}"
                else:
                    out_lines.append(line)

        reconstructed_blocks.append("\n".join(out_lines))

    return "\n\n".join(reconstructed_blocks)


def clean_text(text: str, pages_text: Optional[List[str]] = None) -> str:
    """
    Unified text cleaning pipeline for all 13 document formats:
    - Removes repeated headers/footers and standalone page numbers (when page list provided or inline).
    - Normalizes Unicode using NFC to preserve composite glyphs in Tamil and Sinhala.
    - Preserves Sinhala ZWJ (\u200D) and ZWNJ (\u200C) conjuncts while removing BOM/zero-width spaces.
    - Fixes broken hyphenated words caused by PDF line wrapping.
    - Safely removes isolated OCR symbol noise without removing meaningful numbers or punctuation.
    - Reconstructs paragraphs while preserving headings, lists, and original meaning.
    """
    if pages_text and len(pages_text) > 1:
        stripped_pages = _strip_repeated_headers_footers(pages_text)
        working = "\n\n".join(stripped_pages)
    elif text:
        working = text
    else:
        return ""

    if not working or not working.strip():
        return ""

    # Normalize Unicode (NFC preserves combined characters in Tamil & Sinhala)
    normalized = unicodedata.normalize("NFC", working)

    # Replace non-breaking spaces and strip BOM/zero-width space (keep \u200D/\u200C for Sinhala conjuncts!)
    normalized = normalized.replace("\u00A0", " ").replace("\u200B", "").replace("\uFEFF", "")
    normalized = normalized.replace("\r\n", "\n").replace("\r", "\n")

    # Remove non-printable control characters except newline and tab
    normalized = re.sub(r"[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]", "", normalized)

    # Fix broken hyphenated English words across line breaks (e.g. "govern-\nment" -> "government")
    normalized = re.sub(r"([A-Za-z]{2,})-\s*\n\s*([a-z]{2,})", r"\1\2", normalized)

    lines = normalized.split("\n")
    cleaned_lines: List[str] = []
    for line in lines:
        collapsed = re.sub(r"[ \t]+", " ", line).strip()
        if not collapsed:
            cleaned_lines.append("")
            continue
        # Remove isolated standalone page-number markers like "Page 3" or "- 14 -"
        if PAGE_NUMBER_LINE_RE.match(collapsed) and not re.fullmatch(r"\d{1,4}", collapsed):
            continue
        # Remove isolated OCR symbol garbage lines (no letters/digits anywhere)
        if OCR_NOISE_LINE_RE.match(collapsed) and not re.search(r"[0-9A-Za-z\u0B80-\u0BFF\u0D80-\u0DFF]", collapsed):
            continue
        cleaned_lines.append(collapsed)

    intermediate = "\n".join(cleaned_lines)
    intermediate = re.sub(r"\n{3,}", "\n\n", intermediate).strip()

    # Reconstruct paragraphs gently without destroying headings or lists
    reconstructed = _reconstruct_paragraphs(intermediate)
    reconstructed = re.sub(r"\n{3,}", "\n\n", reconstructed)
    return reconstructed.strip()


def detect_language(text: str) -> Tuple[str, Dict[str, float]]:
    """
    Detect primary language based on Unicode script frequency:
    - English ('en')
    - Tamil ('ta')
    - Sinhala ('si')
    Returns: (detected_code, confidence_scores_dict)
    """
    if not text or not text.strip():
        return "en", {"en": 1.0, "ta": 0.0, "si": 0.0}

    sinhala_chars = len(re.findall(r"[\u0D80-\u0DFF]", text))
    tamil_chars = len(re.findall(r"[\u0B80-\u0BFF]", text))
    latin_chars = len(re.findall(r"[a-zA-Z]", text))

    total = sinhala_chars + tamil_chars + latin_chars
    if total == 0:
        return "en", {"en": 1.0, "ta": 0.0, "si": 0.0}

    scores = {
        "si": round(sinhala_chars / total, 3),
        "ta": round(tamil_chars / total, 3),
        "en": round(latin_chars / total, 3),
    }

    detected = max(scores, key=scores.get)
    return detected, scores


def detect_language_details(text: str) -> Dict[str, Any]:
    """
    Return extended language detection metadata including multilingual awareness.
    """
    primary, scores = detect_language(text)
    languages_present = [lang for lang, score in scores.items() if score >= 0.08]
    if primary not in languages_present:
        languages_present.insert(0, primary)

    return {
        "primary_language": primary,
        "scores": scores,
        "languages_present": languages_present,
        "is_multilingual": len(languages_present) > 1,
    }
