import shutil
from pathlib import Path
from typing import Tuple, Optional


def ensure_ffmpeg_available() -> Tuple[bool, str]:
    """
    Checks for yt-dlp import and FFmpeg availability.
    Returns (ok, message).
    """
    try:
        import yt_dlp  # noqa: F401
    except Exception:
        return False, 'yt-dlp no está instalado. Añádelo con pip install -r requirements.txt'

    ffmpeg_path = shutil.which('ffmpeg') or shutil.which('ffmpeg.exe')
    if not ffmpeg_path:
        return False, 'FFmpeg no está disponible en el PATH. Instálalo y asegúrate de que "ffmpeg" esté en el PATH.'
    return True, 'OK'


def download_track_mp3(query: str, output_dir: Path, filename_prefix: Optional[str] = None) -> Optional[str]:
    """
    Busca en YouTube usando yt-dlp y descarga el mejor audio, convirtiéndolo a MP3 con FFmpeg.
    Devuelve la ruta del archivo MP3 generado o None si falla.

    - output_dir: carpeta donde se guardará el MP3.
    - filename_prefix: prefijo opcional (por ejemplo, "001 - ") para evitar colisiones en una carpeta única.
    """
    from yt_dlp import YoutubeDL

    out_dir = Path(output_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    prefix = filename_prefix or ''
    # Compose output template with optional prefix for uniqueness
    outtmpl = str(out_dir / f"{prefix}%(title).200s.%(ext)s")

    ydl_opts = {
        'format': 'bestaudio/best',
        'postprocessors': [{
            'key': 'FFmpegExtractAudio',
            'preferredcodec': 'mp3',
            'preferredquality': '192',
        }],
        'outtmpl': outtmpl,
        'restrictfilenames': True,
        'noplaylist': True,
        'quiet': True,
        'nocheckcertificate': True,
        'retries': 3,
        'extractor_retries': 3,
        'default_search': 'ytsearch',
        'cachedir': False,
        'ignoreerrors': True,
        'geo_bypass': True,
        'concurrent_fragment_downloads': 1,
    }

    # Capture filenames reported by yt-dlp (pre or post-processed)
    downloaded_files = []

    def hook(d):
        if d.get('status') == 'finished':
            fname = d.get('filename') or (d.get('info_dict') or {}).get('_filename')
            if fname:
                downloaded_files.append(fname)

    ydl_opts['progress_hooks'] = [hook]

    search_url = f"ytsearch1:{query}"
    with YoutubeDL(ydl_opts) as ydl:
        # extract_info returns info dict; we rely on filesystem scan to find final MP3
        ydl.extract_info(search_url, download=True)

    # Find the newest MP3 in the directory (one per job_dir)
    candidates = list(out_dir.glob('*.mp3'))
    if candidates:
        candidates.sort(key=lambda p: p.stat().st_mtime, reverse=True)
        return str(candidates[0])

    return None
