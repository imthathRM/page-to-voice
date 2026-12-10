import os
import logging
import time
from typing import Optional, List, Tuple
from pathlib import Path
from dotenv import load_dotenv
import httpx

from services.text_processor import detect_language

# Ensure environment variables are loaded
env_path = Path(__file__).resolve().parent.parent / ".env"
load_dotenv(dotenv_path=env_path)

logger = logging.getLogger("gemini_service")

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")
DEFAULT_MODEL = os.getenv("GEMINI_MODEL", "gemini-3.1-flash-lite")

# Maximum characters per chunk for API requests
CHUNK_SIZE_CHARS = 3500


def call_gemini_api(
    prompt: str,
    temperature: float = 0.2,
    max_retries: int = 2,
    timeout: float = 45.0,
) -> str:
    """
    Call Google Gemini REST API generateContent endpoint.
    Handles network retries, timeout, and extracts text from candidates.
    Never silently swallows errors.
    """
    api_key = os.getenv("GEMINI_API_KEY", GEMINI_API_KEY).strip()
    primary_model = os.getenv("GEMINI_MODEL", DEFAULT_MODEL).strip()

    if not api_key:
        raise ValueError("GEMINI_API_KEY is not configured in backend environment (.env).")

    fallback_models = [
        "gemini-flash-lite-latest",
        "gemini-3.1-flash-lite-preview",
        "gemini-3.5-flash-lite",
        "gemini-3-flash-preview",
    ]
    candidate_models = [primary_model] + [m for m in fallback_models if m != primary_model]

    headers = {
        "Content-Type": "application/json",
        "x-goog-api-key": api_key,
    }
    payload = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "temperature": temperature,
        },
    }

    last_error = None
    for model in candidate_models:
        url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"
        for attempt in range(max_retries + 1):
            try:
                with httpx.Client(timeout=timeout, trust_env=False) as client:
                    response = client.post(url, headers=headers, json=payload)
                    if response.status_code == 200:
                        res_json = response.json()
                        candidates = res_json.get("candidates", [])
                        if not candidates:
                            raise RuntimeError(f"Gemini API returned no candidates. Response: {res_json}")

                        candidate = candidates[0]
                        parts = candidate.get("content", {}).get("parts", [])
                        if not parts or "text" not in parts[0]:
                            raise RuntimeError(f"Gemini API returned candidate with no text parts. Response: {candidate}")

                        return parts[0]["text"].strip()

                    elif response.status_code == 404:
                        last_error = f"Gemini model '{model}' not found [404]: {response.text[:300]}"
                        logger.warning(f"{last_error}; trying next fallback model if available.")
                        break

                    elif response.status_code in (429, 503):
                        last_error = f"Gemini API [{model}] rate limited/unavailable [{response.status_code}]: {response.text[:300]}"
                        wait_time = 1.0 * (attempt + 1)
                        logger.warning(f"{last_error}, retrying in {wait_time}s...")
                        if attempt < max_retries:
                            time.sleep(wait_time)
                            continue
                        break

                    else:
                        error_detail = response.text[:400]
                        raise RuntimeError(f"Gemini API request failed [{response.status_code}]: {error_detail}")

            except (httpx.TimeoutException, httpx.NetworkError) as net_err:
                last_error = f"Gemini network error [{model}]: {net_err}"
                logger.warning(f"{last_error} (attempt {attempt+1}/{max_retries+1})")
                if attempt < max_retries:
                    time.sleep(1.0 * (attempt + 1))
                    continue
                break
            except Exception as exc:
                last_error = exc
                if "request failed [4" in str(exc):
                    raise
                break

    raise RuntimeError(f"Gemini API call failed: {last_error}")


def chunk_text(text: str, max_chars: int = CHUNK_SIZE_CHARS) -> List[str]:
    """Split text into natural paragraph-aligned chunks."""
    if not text:
        return []
    if len(text) <= max_chars:
        return [text]

    paragraphs = text.split("\n\n")
    chunks = []
    current_chunk = []
    current_length = 0

    for para in paragraphs:
        para_len = len(para)
        if current_length + para_len > max_chars and current_chunk:
            chunks.append("\n\n".join(current_chunk))
            current_chunk = [para]
            current_length = para_len
        else:
            current_chunk.append(para)
            current_length += para_len + 2

    if current_chunk:
        chunks.append("\n\n".join(current_chunk))

    return chunks


def normalize_language_code(code: Optional[str]) -> str:
    """Normalize language code or name to 'en', 'ta', or 'si'."""
    if not code:
        return "en"
    c = code.strip().lower()
    if c.startswith("ta") or c == "tamil":
        return "ta"
    elif c.startswith("si") or c == "sinhala":
        return "si"
    elif c.startswith("en") or c == "english":
        return "en"
    return "en"


def clean_text_for_narration(text: str, language: Optional[str] = None) -> str:
    """
    Use Gemini AI to clean, polish and prepare text for reading and voice narration:
    - Corrects OCR errors, typos, spelling mistakes, and broken/hyphenated words.
    - Removes visual artifacts, footnotes, citations (e.g. [1], (p. 45)), and URLs.
    - Preserves original narrative meaning, technical terms, names, equations, numbers, and paragraph structure.
    - Does NOT summarize, shorten, or translate.
    - Does NOT silently return original text on error.
    """
    if not text or not text.strip():
        return ""

    norm_lang = normalize_language_code(language)
    # Detect actual script from text to prevent misclassifying Tamil/Sinhala as English
    detected_lang, scores = detect_language(text)
    if detected_lang in ("ta", "si") and scores.get(detected_lang, 0) > 0.3:
        norm_lang = detected_lang

    lang_desc = {
        "si": "Sinhala (සිංහල)",
        "ta": "Tamil (தமிழ்)",
        "en": "English",
    }.get(norm_lang, "English")

    prompt_template = (
        f"You are an expert manuscript editor and proofreader. Clean and correct the following {lang_desc} text for reading and voice narration.\n\n"
        "Strict Rules:\n"
        "1. Correct OCR recognition glitches, scanning artifacts, typos, spelling errors, and broken/hyphenated line breaks.\n"
        "2. Remove non-spoken artifacts: footnotes, page numbers, bracketed citations (e.g. [1], [2]), header/footer repetitions, and URL links.\n"
        "3. PRESERVE the exact narrative meaning, word count, paragraph structure, headings, technical terms, proper names, numbers, equations, and mathematical formulas.\n"
        f"4. Do NOT summarize or shorten the narrative. Keep all story/article content intact word-for-word in {lang_desc}.\n"
        f"5. Do NOT translate. Keep strictly in the original {lang_desc} language and script.\n"
        "6. Output ONLY the cleaned text with no preamble, quotes, introductory phrases, or markdown explanations.\n\n"
        "Text to clean:\n"
    )

    chunks = chunk_text(text, max_chars=3500)
    cleaned_chunks = []

    for idx, chunk in enumerate(chunks):
        cleaned = call_gemini_api(f"{prompt_template}\n{chunk}", temperature=0.1)
        if not cleaned or not cleaned.strip():
            raise RuntimeError(f"AI text cleaning returned empty result on chunk {idx + 1}")
        cleaned_chunks.append(cleaned.strip())

    return "\n\n".join(cleaned_chunks)


def summarize_chapter(text: str, language: Optional[str] = None) -> str:
    """
    Generate a cohesive, insightful 2-3 paragraph chapter summary using Gemini AI.
    - Preserves source language unless an explicit language is requested.
    - Safely handles long documents via recursive chunking.
    - Captures key points, important details, and main ideas objectively.
    """
    if not text or not text.strip():
        return "No text available for summarization."

    norm_lang = normalize_language_code(language)
    detected_lang, scores = detect_language(text)
    if detected_lang in ("ta", "si") and scores.get(detected_lang, 0) > 0.3:
        norm_lang = detected_lang

    lang_desc = {
        "si": "Sinhala (සිංහල)",
        "ta": "Tamil (தமிழ்)",
        "en": "English",
    }.get(norm_lang, "English")

    # If text is within token limits, single-pass summary
    if len(text) <= 10000:
        prompt = (
            f"Provide a clear, cohesive 2-3 paragraph summary in {lang_desc} of the following text.\n\n"
            "Guidelines:\n"
            "1. Capture the main ideas, key events, important details, and core takeaways.\n"
            "2. Be factual and objective; avoid inventing details not present in the source.\n"
            f"3. Write the summary fluently in natural {lang_desc}.\n"
            "4. Output ONLY the summary with no introductory or meta comments.\n\n"
            f"Source Text:\n{text}"
        )
        return call_gemini_api(prompt, temperature=0.3)

    # For long documents (> 10,000 chars), summarize chunks then synthesize
    chunks = chunk_text(text, max_chars=8000)
    intermediate_summaries = []
    for idx, chunk in enumerate(chunks):
        chunk_prompt = (
            f"Provide a concise summary in {lang_desc} of this section (Part {idx + 1} of {len(chunks)}):\n\n{chunk}"
        )
        part_sum = call_gemini_api(chunk_prompt, temperature=0.3)
        intermediate_summaries.append(part_sum.strip())

    combined_intermediate = "\n\n".join(intermediate_summaries)
    final_prompt = (
        f"Synthesize the following section summaries into a single, cohesive, comprehensive 2-3 paragraph summary in {lang_desc}.\n"
        "Highlight all major themes, key points, and final conclusions. Output ONLY the summary.\n\n"
        f"Section Summaries:\n{combined_intermediate}"
    )
    return call_gemini_api(final_prompt, temperature=0.3)


def translate_text(text: str, source_lang: Optional[str] = None, target_lang: str = "en") -> str:
    """
    Translate text between English, Tamil, and Sinhala using Gemini AI:
    - Supports all 6 language pairs (en<->ta, en<->si, ta<->si).
    - Automatically identifies source language using script detection if unspecified.
    - Preserves paragraph structure, headings, names, numbers, and technical terms.
    - Outputs natural, fluent target script.
    """
    if not text or not text.strip():
        return ""

    tgt_code = normalize_language_code(target_lang)
    src_code = normalize_language_code(source_lang) if source_lang else None

    # Automatically identify source language from text
    detected_code, scores = detect_language(text)
    if not src_code or (src_code == tgt_code and detected_code != tgt_code):
        src_code = detected_code
    elif detected_code != src_code and scores.get(detected_code, 0) > 0.4:
        # Script frequency strongly indicates actual source language
        src_code = detected_code

    if src_code == tgt_code:
        return text

    lang_names = {
        "en": "English",
        "ta": "Tamil (தமிழ்)",
        "si": "Sinhala (සිංහල)",
    }
    src_name = lang_names.get(src_code, "English")
    tgt_name = lang_names.get(tgt_code, "English")

    prompt_template = (
        f"You are a professional literary translator. Translate the following text from {src_name} into {tgt_name}.\n\n"
        "Strict Requirements:\n"
        "1. Maintain accurate literary meaning, emotional tone, nuances, proper names, and numbers.\n"
        "2. Preserve original paragraph breaks, sentence structure, headings, and formatting exactly.\n"
        f"3. The {tgt_name} output must be natural, fluent, and idiomatic in standard {tgt_name} script/text.\n"
        "4. Do NOT summarize or omit any content.\n"
        "5. Output ONLY the raw translated text. Do NOT add preamble, quotes, introductory phrases, or markdown explanations.\n\n"
        "Source Text to Translate:\n"
    )

    chunks = chunk_text(text, max_chars=3000)
    translated_chunks = []

    for idx, chunk in enumerate(chunks):
        translated = call_gemini_api(f"{prompt_template}\n{chunk}", temperature=0.2)
        if not translated or not translated.strip():
            raise RuntimeError(f"Translation returned empty result on chunk {idx + 1}")
        translated_chunks.append(translated.strip())

    return "\n\n".join(translated_chunks)


def generate_text(prompt: str) -> str:
    """General purpose text generation utility for testing."""
    return call_gemini_api(prompt, temperature=0.2)
