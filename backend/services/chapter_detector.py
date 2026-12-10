import re
from typing import Any, Dict, List, Optional
from services.text_processor import _strip_repeated_headers_footers, clean_text

ENGLISH_NUMBER_WORDS = (
    "ONE|TWO|THREE|FOUR|FIVE|SIX|SEVEN|EIGHT|NINE|TEN|"
    "ELEVEN|TWELVE|THIRTEEN|FOURTEEN|FIFTEEN|SIXTEEN|SEVENTEEN|EIGHTEEN|NINETEEN|TWENTY|"
    "FIRST|SECOND|THIRD|FOURTH|FIFTH"
)

# Regex patterns for English, Tamil, and Sinhala chapter/section headings
CHAPTER_PATTERNS = [
    # English
    rf"^(?:CHAPTER|Chapter)\s+(?:\d+|[IVXLCDM]+|{ENGLISH_NUMBER_WORDS})(?:\s*[:.\-–—]\s*.*)?$",
    rf"^(?:PART|Part)\s+(?:\d+|[IVXLCDM]+|{ENGLISH_NUMBER_WORDS})(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:SECTION|Section)\s+\d+(?:\.\d+)*(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:UNIT|Unit)\s+(?:\d+|[IVXLCDM]+)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:LESSON|Lesson)\s+(?:\d+|[IVXLCDM]+)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:MODULE|Module)\s+\d+(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:ACT|Act)\s+(?:\d+|[IVXLCDM]+)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:SLIDE|Slide)\s+\d+(?:\s*[:.\-–—]\s*.*)?$",
    r"^\d{1,2}\.\s+[A-Z][A-Za-z0-9\s,'\-:&()]{2,80}$",
    r"^(?:Prologue|Epilogue|Preface|Foreword|Introduction|Conclusion|Appendix(?:\s+[A-Z0-9]+)?)$",
    # Sinhala: පරිච්ඡේදය (Chapter), කොටස (Part/Section), පාඩම (Lesson), ඒකකය (Unit)
    r"^(?:පරිච්ඡේදය|පරිච්ඡෙදය)\s*\d+(?:\s*[:.\-–—]\s*.*)?$",
    r"^\d+\s*(?:වන|වැනි)\s*(?:පරිච්ඡේදය|පරිච්ඡෙදය|කොටස|පාඩම|ඒකකය)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:කොටස|පාඩම|ඒකකය)\s*\d+(?:\s*[:.\-–—]\s*.*)?$",
    # Tamil: அத்தியாயம் (Chapter), பகுதி (Part), பாடம் (Lesson), அலகு (Unit), பிரிவு (Section)
    r"^(?:அத்தியாயம்|அத்தியாயம்:)\s*(?:\d+|[௧-௰]+)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:\d+|[௧-௰]+)\s*(?:ஆம்|வது)?\s*(?:அத்தியாயம்|பகுதி|பாடம்|அலகு|பிரிவு)(?:\s*[:.\-–—]\s*.*)?$",
    r"^(?:பகுதி|பாடம்|அலகு|பிரிவு)\s*(?:\d+|[௧-௰]+)(?:\s*[:.\-–—]\s*.*)?$",
]

COMBINED_CHAPTER_REGEX = re.compile("|".join(CHAPTER_PATTERNS), re.MULTILINE | re.IGNORECASE)


def _split_large_block(
    raw_text: str,
    base_title: str = "Section",
    target_chunk_len: int = 8000,
    start_num: int = 1,
) -> List[Dict[str, Any]]:
    """Fallback balanced splitting on paragraph boundaries without inventing titles."""
    paragraphs = [p.strip() for p in raw_text.split("\n\n") if p.strip()]
    if not paragraphs:
        return []

    chunked: List[Dict[str, Any]] = []
    current_paras: List[str] = []
    current_len = 0
    sec_num = start_num

    for p in paragraphs:
        current_paras.append(p)
        current_len += len(p)
        if current_len >= target_chunk_len:
            block = "\n\n".join(current_paras)
            chunked.append({
                "chapter_number": sec_num,
                "title": f"{base_title} {sec_num}",
                "original_text": block,
                "processed_text": clean_text(block),
            })
            sec_num += 1
            current_paras = []
            current_len = 0

    if current_paras:
        block = "\n\n".join(current_paras)
        chunked.append({
            "chapter_number": sec_num,
            "title": f"{base_title} {sec_num}",
            "original_text": block,
            "processed_text": clean_text(block),
        })

    return chunked


def detect_chapters(
    raw_text: str,
    headings: Optional[List[Dict[str, Any]]] = None,
    document_title: str = "Document",
    sections: Optional[List[Dict[str, Any]]] = None,
    pages_text: Optional[List[str]] = None,
) -> List[Dict[str, Any]]:
    """
    Split text into logical chapters/sections based on:
    1. Explicit ordered sections (e.g., EPUB spine documents, PPT/PPTX slides).
    2. Regular expression matches for Chapter/Unit/Lesson/Section titles (EN, SI, TA).
    3. Document heading structures (DOCX/ODT/PDF bookmarks & font headings).
    4. Sensible fallback sectioning for large unstructured documents without inventing titles.
    """
    # 1. Pre-segmented ordered sections (EPUB spine chapters, PPT/PPTX slides)
    if sections:
        non_empty_sections = [s for s in sections if (s.get("text") or "").strip()]
        if non_empty_sections:
            # If an EPUB has 1 massive spine section with internal chapter headings, let regex/heading pass inspect it
            if len(non_empty_sections) == 1 and len(non_empty_sections[0]["text"]) > 15000:
                pass
            else:
                result: List[Dict[str, Any]] = []
                for idx, sec in enumerate(non_empty_sections, start=1):
                    sec_text = sec["text"].strip()
                    sec_title = (sec.get("title") or "").strip() or f"Section {idx}"
                    result.append({
                        "chapter_number": idx,
                        "title": sec_title[:255],
                        "original_text": sec_text,
                        "processed_text": clean_text(sec_text),
                    })
                return result

    if not raw_text or not raw_text.strip():
        return [
            {
                "chapter_number": 1,
                "title": document_title or "Document",
                "original_text": "",
                "processed_text": "",
            }
        ]

    # When multi-page text is provided (e.g. PDF), identify repeated headers/footers to strip from processed_text
    cleaned_source_pages = _strip_repeated_headers_footers(pages_text) if pages_text and len(pages_text) > 1 else None
    stripped_header_footer_lines = set()
    if cleaned_source_pages and pages_text:
        for orig_p, clean_p in zip(pages_text, cleaned_source_pages):
            orig_lines = {ln.strip() for ln in orig_p.splitlines() if ln.strip()}
            clean_lines = {ln.strip() for ln in clean_p.splitlines() if ln.strip()}
            stripped_header_footer_lines.update(orig_lines - clean_lines)

    def _clean_chapter_block(block: str) -> str:
        if stripped_header_footer_lines:
            kept = [ln for ln in block.splitlines() if ln.strip() not in stripped_header_footer_lines]
            return clean_text("\n".join(kept))
        return clean_text(block)

    lines = raw_text.splitlines()
    chapter_splits: List[Dict[str, Any]] = []

    # 2. Explicit heading metadata from DOCX/ODT/PDF/EPUB
    heading_titles = set()
    if headings:
        for h in headings:
            t = (h.get("title") or "").strip()
            level = h.get("level", 1)
            # Use top-level headings (level 1-2) to avoid splitting every tiny sub-label
            if t and len(t) < 120 and level <= 2:
                heading_titles.add(t.lower())

    # 3. Scan lines for chapter heading matches
    current_title = "Introduction"
    current_lines: List[str] = []
    chapter_index = 1

    for line in lines:
        stripped = line.strip()
        is_match = False
        matched_title = ""

        if stripped and len(stripped) <= 120:
            if COMBINED_CHAPTER_REGEX.match(stripped):
                is_match = True
                matched_title = stripped
            elif stripped.lower() in heading_titles:
                is_match = True
                matched_title = stripped

        if is_match and current_lines:
            text_block = "\n".join(current_lines).strip()
            if len(text_block) > 40:
                chapter_splits.append({
                    "chapter_number": chapter_index,
                    "title": current_title[:255],
                    "original_text": text_block,
                    "processed_text": _clean_chapter_block(text_block),
                })
                chapter_index += 1
                current_lines = []
                current_title = matched_title
            else:
                # Merge short preamble directly instead of creating a tiny orphan chapter
                if current_title == "Introduction" and not chapter_splits:
                    current_title = matched_title
                current_lines.append(line)
        elif is_match:
            current_title = matched_title
        else:
            current_lines.append(line)

    if current_lines:
        text_block = "\n".join(current_lines).strip()
        resolved_title = (
            current_title
            if (chapter_splits or current_title != "Introduction")
            else f"{document_title} - Full Content"
        )
        chapter_splits.append({
            "chapter_number": chapter_index,
            "title": resolved_title[:255],
            "original_text": text_block,
            "processed_text": _clean_chapter_block(text_block),
        })

    # 4. Fallback: If only 1 section was found and text is very large (> 15,000 chars),
    # split cleanly by paragraphs without inventing chapter titles
    if len(chapter_splits) == 1 and len(raw_text) > 15000:
        chunked = _split_large_block(raw_text, base_title="Section", target_chunk_len=8000)
        if len(chunked) > 1:
            return chunked

    for i, chap in enumerate(chapter_splits):
        chap["chapter_number"] = i + 1
        if not chap["title"]:
            chap["title"] = f"Section {i + 1}"

    return chapter_splits
