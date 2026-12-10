import logging
import os
import shutil
import subprocess
import tempfile
from contextlib import contextmanager
from pathlib import Path
from typing import Iterator, Optional

logger = logging.getLogger("converter_service")


def find_libreoffice_binary() -> Optional[str]:
    """Locate LibreOffice (soffice) executable safely."""
    env_path = os.getenv("LIBREOFFICE_PATH", "").strip()
    if env_path and Path(env_path).is_file():
        return env_path

    for cmd in ("soffice", "libreoffice"):
        found = shutil.which(cmd)
        if found:
            return found

    windows_candidates = [
        r"C:\Program Files\LibreOffice\program\soffice.exe",
        r"C:\Program Files (x86)\LibreOffice\program\soffice.exe",
    ]
    for candidate in windows_candidates:
        if Path(candidate).is_file():
            return candidate

    return None


def find_calibre_binary() -> Optional[str]:
    """Locate Calibre's ebook-convert executable safely."""
    env_path = os.getenv("CALIBRE_EBOOK_CONVERT_PATH", "").strip()
    if env_path and Path(env_path).is_file():
        return env_path

    found = shutil.which("ebook-convert")
    if found:
        return found

    windows_candidates = [
        r"C:\Program Files\Calibre2\ebook-convert.exe",
        r"C:\Program Files (x86)\Calibre2\ebook-convert.exe",
        r"C:\Program Files\Calibre\ebook-convert.exe",
    ]
    for candidate in windows_candidates:
        if Path(candidate).is_file():
            return candidate

    return None


def _stage_safe_input(source_path: Path, temp_dir: Path, fallback_ext: str) -> Path:
    """Copy source file into an isolated temp path with a strictly safe filename."""
    if not source_path.is_file():
        raise FileNotFoundError("Source document file does not exist.")
    safe_ext = source_path.suffix.lower() or fallback_ext
    staged_input = temp_dir / f"input{safe_ext}"
    shutil.copy2(source_path, staged_input)
    return staged_input


@contextmanager
def convert_with_libreoffice(
    filepath: str,
    target_format: str,
    timeout_seconds: int = 90,
) -> Iterator[Path]:
    """
    Convert a legacy Office file (.doc -> .docx, .ppt -> .pptx) using LibreOffice
    inside a temporary directory without modifying the original uploaded file.
    """
    soffice_bin = find_libreoffice_binary()
    if not soffice_bin:
        raise RuntimeError(
            f"LibreOffice is required to process .{Path(filepath).suffix.lstrip('.').lower()} files, "
            "but 'soffice' is not installed or not configured (set LIBREOFFICE_PATH or install LibreOffice)."
        )

    allowed_targets = {"docx", "pptx"}
    if target_format not in allowed_targets:
        raise ValueError(f"Unsupported LibreOffice conversion target: {target_format}")

    source_path = Path(filepath).resolve()
    with tempfile.TemporaryDirectory(prefix="ptv_lo_") as tmp:
        tmp_dir = Path(tmp)
        profile_dir = tmp_dir / "lo_profile"
        out_dir = tmp_dir / "out"
        profile_dir.mkdir(parents=True, exist_ok=True)
        out_dir.mkdir(parents=True, exist_ok=True)

        staged_input = _stage_safe_input(source_path, tmp_dir, f".{target_format[:3]}")
        profile_uri = profile_dir.as_uri()

        cmd = [
            soffice_bin,
            "--headless",
            "--norestore",
            "--nolockcheck",
            "--nodefault",
            f"-env:UserInstallation={profile_uri}",
            "--convert-to",
            target_format,
            "--outdir",
            str(out_dir),
            str(staged_input),
        ]

        try:
            proc = subprocess.run(
                cmd,
                shell=False,
                capture_output=True,
                text=True,
                timeout=timeout_seconds,
            )
        except subprocess.TimeoutExpired as exc:
            logger.error(f"LibreOffice conversion timed out after {timeout_seconds}s")
            raise RuntimeError(
                f"Document conversion timed out while converting to {target_format.upper()}."
            ) from exc
        except OSError as exc:
            logger.error(f"Failed to launch LibreOffice: {exc}")
            raise RuntimeError("Failed to execute LibreOffice document converter.") from exc

        converted_path = out_dir / f"{staged_input.stem}.{target_format}"
        if proc.returncode != 0 or not converted_path.is_file() or converted_path.stat().st_size == 0:
            err_snippet = (proc.stderr or proc.stdout or "").lower()
            if "password" in err_snippet or "encrypted" in err_snippet:
                raise ValueError("This document is password-protected and cannot be converted.")
            logger.error(
                f"LibreOffice conversion failed (code={proc.returncode}): {(proc.stderr or proc.stdout or '').strip()[:300]}"
            )
            raise RuntimeError(
                f"LibreOffice failed to convert this file to {target_format.upper()}. The file may be corrupted or unsupported."
            )

        yield converted_path


@contextmanager
def convert_mobi_to_epub(filepath: str, timeout_seconds: int = 120) -> Iterator[Path]:
    """
    Convert a MOBI file to EPUB using Calibre's ebook-convert inside a temporary directory.
    Does not modify the original file and refuses DRM-protected files cleanly.
    """
    ebook_convert_bin = find_calibre_binary()
    if not ebook_convert_bin:
        raise RuntimeError(
            "Calibre (ebook-convert) is required to process .mobi files, "
            "but 'ebook-convert' is not installed or not configured (set CALIBRE_EBOOK_CONVERT_PATH or install Calibre)."
        )

    source_path = Path(filepath).resolve()
    with tempfile.TemporaryDirectory(prefix="ptv_calibre_") as tmp:
        tmp_dir = Path(tmp)
        staged_input = _stage_safe_input(source_path, tmp_dir, ".mobi")
        output_epub = tmp_dir / "converted.epub"

        cmd = [
            ebook_convert_bin,
            str(staged_input),
            str(output_epub),
        ]

        try:
            proc = subprocess.run(
                cmd,
                shell=False,
                capture_output=True,
                text=True,
                timeout=timeout_seconds,
            )
        except subprocess.TimeoutExpired as exc:
            logger.error(f"Calibre conversion timed out after {timeout_seconds}s")
            raise RuntimeError("MOBI conversion timed out.") from exc
        except OSError as exc:
            logger.error(f"Failed to launch Calibre ebook-convert: {exc}")
            raise RuntimeError("Failed to execute Calibre ebook-convert.") from exc

        combined_output = f"{proc.stdout or ''}\n{proc.stderr or ''}".lower()
        if "drm" in combined_output and ("protected" in combined_output or "drmerror" in combined_output or "cannot convert" in combined_output):
            raise ValueError("This MOBI file is protected by DRM and cannot be processed.")

        if proc.returncode != 0 or not output_epub.is_file() or output_epub.stat().st_size == 0:
            logger.error(f"Calibre conversion failed (code={proc.returncode}): {combined_output[:300]}")
            raise RuntimeError(
                "Calibre failed to convert this MOBI file to EPUB. The file may be corrupted or unsupported."
            )

        yield output_epub
