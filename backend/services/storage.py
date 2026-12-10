import os
import re
import uuid
import zipfile
import aiofiles
from pathlib import Path
from fastapi import UploadFile, HTTPException, status

BASE_DIR = Path(__file__).resolve().parent.parent
UPLOAD_DIR = BASE_DIR / "uploads"
DOCUMENTS_DIR = UPLOAD_DIR / "documents"
AUDIO_DIR = UPLOAD_DIR / "audio"

# Ensure upload directories exist
DOCUMENTS_DIR.mkdir(parents=True, exist_ok=True)
AUDIO_DIR.mkdir(parents=True, exist_ok=True)

ALLOWED_EXTENSIONS = {
    ".pdf",
    ".docx",
    ".doc",
    ".txt",
    ".rtf",
    ".epub",
    ".mobi",
    ".odt",
    ".pptx",
    ".ppt",
}
MAX_FILE_SIZE_BYTES = 50 * 1024 * 1024  # 50 MB

OLE2_MAGIC = b"\xD0\xCF\x11\xE0\xA1\xB1\x1A\xE1"
BINARY_MAGIC_PREFIXES = (
    b"%PDF-",
    b"PK\x03\x04",
    OLE2_MAGIC,
    b"\x89PNG\r\n\x1a\n",
    b"\xff\xd8\xff",
    b"GIF87a",
    b"GIF89a",
    b"MZ",
    b"\x7fELF",
)


def validate_file(file: UploadFile) -> str:
    """Validate file extension and return normalized extension."""
    if not file.filename:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Filename is required",
        )

    ext = Path(file.filename).suffix.lower()
    if ext not in ALLOWED_EXTENSIONS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unsupported file extension '{ext}'. Allowed extensions: {', '.join(sorted(ALLOWED_EXTENSIONS))}",
        )
    return ext


def validate_file_signature(filepath: Path, ext: str) -> None:
    """
    Validate uploaded file content against expected file signatures and container structures
    for all supported formats to prevent spoofed or corrupted files.
    """
    try:
        file_size = filepath.stat().st_size
    except OSError as exc:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded file could not be read.",
        ) from exc

    if file_size == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Uploaded file is empty.",
        )

    with open(filepath, "rb") as f:
        header = f.read(4096)

    if ext == ".pdf":
        if b"%PDF-" not in header[:1024]:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid PDF file: missing %PDF- header signature.",
            )
        return

    if ext in {".docx", ".pptx", ".odt", ".epub"}:
        if not zipfile.is_zipfile(filepath):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Corrupted or invalid {ext.upper().lstrip('.')} archive.",
            )
        try:
            with zipfile.ZipFile(filepath, "r") as zf:
                names = set(zf.namelist())
                if ext == ".docx" and "word/document.xml" not in names:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="Invalid DOCX file: missing word/document.xml.",
                    )
                if ext == ".pptx" and "ppt/presentation.xml" not in names:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="Invalid PPTX file: missing ppt/presentation.xml.",
                    )
                if ext == ".odt" and "content.xml" not in names:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="Invalid ODT file: missing content.xml.",
                    )
                if ext == ".epub" and "META-INF/container.xml" not in names and "mimetype" not in names:
                    raise HTTPException(
                        status_code=status.HTTP_400_BAD_REQUEST,
                        detail="Invalid EPUB file: missing META-INF/container.xml.",
                    )
        except HTTPException:
            raise
        except zipfile.BadZipFile as exc:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Corrupted {ext.upper().lstrip('.')} file.",
            ) from exc
        return

    if ext in {".doc", ".ppt"}:
        if not header.startswith(OLE2_MAGIC):
            # Some legacy .doc files are actually RTF documents saved with .doc extension
            stripped_hdr = header.lstrip(b"\xef\xbb\xbf \t\r\n")
            if not (ext == ".doc" and stripped_hdr.startswith(b"{\\rtf")):
                raise HTTPException(
                    status_code=status.HTTP_400_BAD_REQUEST,
                    detail=f"Invalid or unsupported {ext.upper().lstrip('.')} file signature.",
                )
        return

    if ext == ".rtf":
        stripped_hdr = header.lstrip(b"\xef\xbb\xbf \t\r\n")
        if not stripped_hdr.startswith(b"{\\rtf"):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid RTF file: missing {\\rtf header.",
            )
        return

    if ext == ".mobi":
        if len(header) < 68 or header[60:68] not in (b"BOOKMOBI", b"TEXtREAd"):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid MOBI file: missing PalmDOC/BOOKMOBI signature.",
            )
        return

    if ext == ".txt":
        has_utf16_bom = header.startswith((b"\xff\xfe", b"\xfe\xff"))
        if any(header.startswith(sig) for sig in BINARY_MAGIC_PREFIXES):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid TXT file: binary content detected.",
            )
        if not has_utf16_bom and b"\x00" in header:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Invalid TXT file: binary NUL bytes detected.",
            )


async def save_uploaded_file(file: UploadFile) -> tuple[str, str, int]:
    """
    Save uploaded file into DOCUMENTS_DIR with a unique, sanitized filename,
    and validate file size and signature.
    Returns: (stored_filename, absolute_path, file_size_bytes)
    """
    ext = validate_file(file)
    raw_stem = Path(file.filename).stem[:40]
    safe_basename = re.sub(r"[^a-zA-Z0-9_-]", "_", raw_stem).strip("_") or "document"
    unique_filename = f"{uuid.uuid4().hex[:12]}_{safe_basename}{ext}"
    destination_path = DOCUMENTS_DIR / unique_filename

    total_bytes = 0
    try:
        async with aiofiles.open(destination_path, "wb") as out_file:
            while chunk := await file.read(1024 * 64):  # 64 KB chunks
                total_bytes += len(chunk)
                if total_bytes > MAX_FILE_SIZE_BYTES:
                    # Clean up file and abort
                    await out_file.close()
                    if destination_path.exists():
                        destination_path.unlink()
                    raise HTTPException(
                        status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                        detail="File exceeds maximum size limit of 50 MB",
                    )
                await out_file.write(chunk)

        validate_file_signature(destination_path, ext)
    except HTTPException:
        if destination_path.exists():
            destination_path.unlink()
        raise
    except Exception as exc:
        if destination_path.exists():
            destination_path.unlink()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Failed to save file: {str(exc)}",
        )

    return unique_filename, str(destination_path), total_bytes


def get_audio_filepath(filename: str) -> Path:
    """Get absolute path to an audio file inside AUDIO_DIR."""
    return AUDIO_DIR / filename

