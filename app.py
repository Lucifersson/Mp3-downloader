import os
import shutil
import uuid
from datetime import datetime
from pathlib import Path
from typing import List, Dict, Any

from flask import Flask, request, render_template, send_from_directory, url_for
from dotenv import load_dotenv, set_key

# Load environment variables from .env if present
load_dotenv()

# Initialize Flask app
app = Flask(__name__, static_folder='static', template_folder='templates', static_url_path='/static')

# Inject static version for cache-busting
@app.context_processor
def inject_static_version():
    try:
        css_path = Path(__file__).resolve().parent / 'static' / 'style.css'
        version = int(css_path.stat().st_mtime)
    except Exception:
        version = 1
    return {'STATIC_VERSION': version}

# Directories
BASE_DIR = Path(__file__).resolve().parent
DOWNLOADS_DIR = BASE_DIR / 'downloads'
DOWNLOADS_DIR.mkdir(parents=True, exist_ok=True)

# Lazy imports of services to keep app startup light
from services.spotify_service import get_playlist_tracks, SpotifyConfigError, SpotifyPlaylistError
from services.downloader import download_track_mp3, ensure_ffmpeg_available


def _valid_spotify_playlist_url(url: str) -> bool:
    if not url:
        return False
    return ('open.spotify.com/playlist/' in url) or url.startswith('spotify:playlist:')


@app.route('/', methods=['GET'])
def index():
    missing_env = []
    if not os.getenv('SPOTIFY_CLIENT_ID'):
        missing_env.append('SPOTIFY_CLIENT_ID')
    if not os.getenv('SPOTIFY_CLIENT_SECRET'):
        missing_env.append('SPOTIFY_CLIENT_SECRET')
    ffmpeg_ok, ffmpeg_msg = ensure_ffmpeg_available()
    return render_template('index.html', missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)


@app.route('/save-credentials', methods=['POST'])
def save_credentials():
    client_id = request.form.get('spotify_client_id', '').strip()
    client_secret = request.form.get('spotify_client_secret', '').strip()

    ffmpeg_ok, ffmpeg_msg = ensure_ffmpeg_available()

    if not client_id or not client_secret:
        missing_env = []
        if not client_id:
            missing_env.append('SPOTIFY_CLIENT_ID')
        if not client_secret:
            missing_env.append('SPOTIFY_CLIENT_SECRET')
        return render_template(
            'index.html',
            error='Por favor, introduce tu Client ID y Client Secret de Spotify.',
            missing_env=missing_env,
            ffmpeg_ok=ffmpeg_ok,
            ffmpeg_msg=ffmpeg_msg,
        )

    dotenv_path = BASE_DIR / '.env'
    try:
        if not dotenv_path.exists():
            dotenv_path.touch()
        set_key(str(dotenv_path), 'SPOTIFY_CLIENT_ID', client_id)
        set_key(str(dotenv_path), 'SPOTIFY_CLIENT_SECRET', client_secret)
        # Make available immediately within current process
        os.environ['SPOTIFY_CLIENT_ID'] = client_id
        os.environ['SPOTIFY_CLIENT_SECRET'] = client_secret
        message = 'Credenciales guardadas. Ya puedes pegar el enlace de la playlist y descargar.'
    except Exception as e:
        return render_template(
            'index.html',
            error=f'No se pudieron guardar las credenciales: {e}',
            missing_env=['SPOTIFY_CLIENT_ID', 'SPOTIFY_CLIENT_SECRET'],
            ffmpeg_ok=ffmpeg_ok,
            ffmpeg_msg=ffmpeg_msg,
        )

    # Recompute state after saving
    missing_env = []
    return render_template('index.html', message=message, missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)


@app.route('/process', methods=['POST'])
def process():
    playlist_url = request.form.get('playlist_url', '').strip()
    if not _valid_spotify_playlist_url(playlist_url):
        return render_template('index.html', error='Por favor, introduce un enlace válido de playlist de Spotify.', missing_env=[], ffmpeg_ok=True, ffmpeg_msg='')

    # Pre-flight checks
    missing_env = []
    if not os.getenv('SPOTIFY_CLIENT_ID'):
        missing_env.append('SPOTIFY_CLIENT_ID')
    if not os.getenv('SPOTIFY_CLIENT_SECRET'):
        missing_env.append('SPOTIFY_CLIENT_SECRET')
    ffmpeg_ok, ffmpeg_msg = ensure_ffmpeg_available()

    if missing_env:
        return render_template('index.html', error=f"Faltan variables de entorno: {', '.join(missing_env)}", missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)
    if not ffmpeg_ok:
        return render_template('index.html', error=ffmpeg_msg or 'FFmpeg no está disponible.', missing_env=[], ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)

    # Fetch playlist tracks
    try:
        tracks: List[Dict[str, Any]] = get_playlist_tracks(playlist_url)
    except SpotifyConfigError as e:
        return render_template('index.html', error=str(e), missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)
    except SpotifyPlaylistError as e:
        return render_template('index.html', error=str(e), missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)
    except Exception as e:
        return render_template('index.html', error=f'Error obteniendo la playlist: {e}', missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)

    if not tracks:
        return render_template('index.html', error='No se encontraron canciones en la playlist (¿es privada o vacía?).', missing_env=missing_env, ffmpeg_ok=ffmpeg_ok, ffmpeg_msg=ffmpeg_msg)

    # Create job directory
    job_id = datetime.utcnow().strftime('%Y%m%d-%H%M%S') + '-' + uuid.uuid4().hex[:8]
    job_dir = DOWNLOADS_DIR / job_id
    job_dir.mkdir(parents=True, exist_ok=True)

    results = []

    # Download each track
    for idx, t in enumerate(tracks, start=1):
        title = t.get('title') or 'Unknown Title'
        artists = t.get('artists') or []
        artists_joined = ', '.join(artists) if isinstance(artists, list) else str(artists)
        query = f"{title} - {artists_joined}" if artists_joined else title

        # Create a per-track directory to avoid filename clashes and detect output easily
        track_dir_name = f"{idx:03d}"
        track_dir = job_dir / track_dir_name
        track_dir.mkdir(parents=True, exist_ok=True)

        try:
            file_path = download_track_mp3(query=query, output_dir=track_dir)
            if file_path and Path(file_path).exists():
                rel_path = Path(file_path).relative_to(DOWNLOADS_DIR)
                results.append({
                    'query': query,
                    'success': True,
                    'file_url': url_for('download_file', subpath=str(rel_path).replace('\\', '/'))
                })
            else:
                results.append({
                    'query': query,
                    'success': False,
                    'error': 'No se pudo descargar el MP3.'
                })
        except Exception as e:
            results.append({
                'query': query,
                'success': False,
                'error': f'Error descargando: {e}'
            })

    # Create ZIP archive of all downloaded MP3s
    zip_base = DOWNLOADS_DIR / f'{job_id}'
    try:
        zip_file = shutil.make_archive(base_name=str(zip_base), format='zip', root_dir=str(job_dir), base_dir='.')
    except Exception:
        zip_file = None

    zip_url = None
    if zip_file and Path(zip_file).exists():
        rel_zip = Path(zip_file).relative_to(DOWNLOADS_DIR)
        zip_url = url_for('download_file', subpath=str(rel_zip).replace('\\', '/'))

    # Summary
    total = len(results)
    ok = sum(1 for r in results if r.get('success'))

    return render_template('result.html', results=results, zip_url=zip_url, total=total, ok=ok, job_id=job_id)


@app.route('/downloads/<path:subpath>')
def download_file(subpath: str):
    # Serve files from the downloads directory
    safe_root = DOWNLOADS_DIR
    return send_from_directory(directory=str(safe_root), path=subpath, as_attachment=True)


if __name__ == '__main__':
    # Default port can be overridden by PORT env var
    port = int(os.getenv('PORT', '5000'))
    app.run(host='0.0.0.0', port=port, debug=True)
