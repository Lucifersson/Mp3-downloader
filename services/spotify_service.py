import os
import re
from typing import List, Dict, Any

import spotipy
from spotipy.oauth2 import SpotifyClientCredentials

class SpotifyConfigError(Exception):
    pass


class SpotifyPlaylistError(Exception):
    pass


_SPOTIFY_PLAYLIST_RE = re.compile(r"playlist/([a-zA-Z0-9]+)")
_SPOTIFY_URI_RE = re.compile(r"spotify:playlist:([a-zA-Z0-9]+)")


def _extract_playlist_id(url_or_uri: str) -> str:
    m = _SPOTIFY_URI_RE.search(url_or_uri)
    if m:
        return m.group(1)
    m = _SPOTIFY_PLAYLIST_RE.search(url_or_uri)
    if m:
        return m.group(1)
    # Fallback: last path segment up to '?'
    if 'open.spotify.com/playlist/' in url_or_uri:
        try:
            segment = url_or_uri.split('open.spotify.com/playlist/', 1)[1]
            segment = segment.split('?', 1)[0]
            segment = segment.strip('/ ')
            if segment:
                return segment
        except Exception:
            pass
    raise SpotifyPlaylistError('No se pudo extraer el ID de la playlist del enlace proporcionado.')


def _get_spotify_client() -> spotipy.Spotify:
    client_id = os.getenv('SPOTIFY_CLIENT_ID')
    client_secret = os.getenv('SPOTIFY_CLIENT_SECRET')
    if not client_id or not client_secret:
        raise SpotifyConfigError('Variables de entorno SPOTIFY_CLIENT_ID y SPOTIFY_CLIENT_SECRET son requeridas.')
    auth_manager = SpotifyClientCredentials(client_id=client_id, client_secret=client_secret)
    return spotipy.Spotify(auth_manager=auth_manager)


def get_playlist_tracks(playlist_url_or_uri: str) -> List[Dict[str, Any]]:
    """
    Returns a list of tracks with fields: { 'title': str, 'artists': List[str] }
    """
    sp = _get_spotify_client()
    playlist_id = _extract_playlist_id(playlist_url_or_uri)

    tracks: List[Dict[str, Any]] = []

    limit = 100
    offset = 0

    try:
        while True:
            items_resp = sp.playlist_items(
                playlist_id,
                offset=offset,
                limit=limit,
                additional_types=["track"],
            )
            items = items_resp.get('items', []) or []
            for item in items:
                track = item.get('track') or {}
                if not track:
                    continue
                # Skip local or unavailable tracks
                if track.get('is_local'):
                    continue
                name = track.get('name')
                artists_data = track.get('artists') or []
                artists = [a.get('name') for a in artists_data if a and a.get('name')]
                if name:
                    tracks.append({'title': name, 'artists': artists})
            offset += len(items)
            total = items_resp.get('total', 0)
            if offset >= total or not items:
                break
    except spotipy.SpotifyException as e:
        raise SpotifyPlaylistError(f'Error de Spotify al obtener la playlist: {e}')

    return tracks
