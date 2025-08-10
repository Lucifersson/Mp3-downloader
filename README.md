# MP3 Downloader desde playlist de Spotify

Aplicación web (Flask) que permite:
- Introducir un enlace de una playlist de Spotify.
- Obtener la referencia de cada canción (título + artista/s).
- Buscar la mejor coincidencia en YouTube.
- Descargar el audio como MP3 (vía yt-dlp + FFmpeg), y ofrecer descarga individual o un ZIP con todos los MP3.

> Aviso: respeta los términos de servicio de Spotify y YouTube. Descarga contenido solo si tienes derecho a hacerlo.

## Requisitos
- Python 3.9+ (recomendado 3.10 o superior)
- FFmpeg instalado y accesible desde el PATH
- Credenciales de la API de Spotify (Client ID y Client Secret)

## Instalación
1. Clona este repositorio y entra en la carpeta del proyecto.
2. (Opcional) Crea y activa un entorno virtual:
   - Linux/macOS:
     ```bash
     python3 -m venv .venv
     source .venv/bin/activate
     ```
   - Windows (PowerShell):
     ```powershell
     py -m venv .venv
     .\.venv\Scripts\Activate.ps1
     ```
3. Instala dependencias:
   ```bash
   pip install -r requirements.txt
   ```
4. Configura las credenciales de Spotify (elige una opción):
   - Opción A (recomendada): inicia la app y, en la web, introduce tu Client ID y Client Secret. La app los guardará en `.env` automáticamente.
   - Opción B (manual): crea un archivo `.env` en la raíz del proyecto con el siguiente contenido:
   ```env
   SPOTIFY_CLIENT_ID=tu_client_id
   SPOTIFY_CLIENT_SECRET=tu_client_secret
   # PORT=5000  (opcional)
   ```
5. Asegúrate de tener FFmpeg instalado y disponible en el PATH:
   - Linux (Debian/Ubuntu): `sudo apt-get install ffmpeg`
   - macOS (Homebrew): `brew install ffmpeg`
   - Windows: descarga desde https://ffmpeg.org/ o https://www.gyan.dev/ffmpeg/builds/ y añade la carpeta `bin` al PATH.

## Uso
1. Ejecuta la aplicación:
   ```bash
   python app.py
   ```
   La app se abrirá en `http://localhost:5000` (o el puerto definido por `PORT`).

2. En la página principal:
   - Pega el enlace de una playlist pública de Spotify (por ejemplo, `https://open.spotify.com/playlist/...`).
   - Pulsa “Descargar MP3s”.

3. Resultados:
   - La aplicación intentará buscar cada tema en YouTube y descargar el audio como MP3.
   - Podrás descargar cada MP3 individualmente o un ZIP con todos los archivos.
   - Los archivos se guardan en la carpeta `downloads/` dentro del proyecto.

## Notas
- La playlist debe ser pública o compartible sin autenticación. Con el flujo de credenciales de cliente no se accede a playlists privadas del usuario.
- Si faltan credenciales de Spotify, la web te las pedirá y, al introducirlas, las guardará automáticamente en `.env`.
- Si FFmpeg no está disponible, la aplicación mostrará un aviso.
- Los nombres de archivo se sanitizan y se limita su longitud para evitar problemas en sistemas de archivos.

## Estructura del proyecto
```
.
├── app.py
├── services/
│   ├── __init__.py
│   ├── spotify_service.py
│   └── downloader.py
├── templates/
│   ├── index.html
│   └── result.html
├── static/
│   └── style.css
├── downloads/
│   └── (se crean subcarpetas por tarea y archivos .mp3/.zip)
├── requirements.txt
└── README.md
```

## Solución de problemas
- Error credenciales Spotify: revisa que las variables en `.env` son correctas y que la playlist es accesible públicamente.
- FFmpeg no encontrado: instala FFmpeg y reinicia la terminal para que tome el PATH actualizado.
- Descargas fallidas/limitadas: YouTube puede aplicar límites/regiones. Vuelve a intentar o prueba con otra conexión.

## Licencia
Proyecto con fines educativos. Úsalo bajo tu propia responsabilidad y respetando las licencias y TOS de terceros.


## Instalación automática (recomendada)

Para configurar Python, FFmpeg y todas las dependencias de requirements.txt de forma automática:

- Linux/macOS:
  ```bash
  bash scripts/install.sh
  ```
  Esto intentará instalar Python 3 y FFmpeg con tu gestor de paquetes (apt, dnf, pacman, apk o brew), creará un entorno virtual .venv e instalará las dependencias.

- Windows (PowerShell):
  ```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ./scripts/install.ps1
  ```
  El script intentará usar winget, chocolatey o scoop para instalar Python 3 y FFmpeg, creará .venv e instalará las dependencias.

Tras la instalación, para ejecutar la app:
- Linux/macOS:
  ```bash
  source .venv/bin/activate
  python app.py
  ```
- Windows (PowerShell):
  ```powershell
  .\.venv\Scripts\Activate.ps1
  python app.py
  ```

Si el script no puede instalar Python o FFmpeg automáticamente en tu sistema, seguirá las instrucciones manuales que ya están documentadas más arriba.


## Ejecución en un paso (recomendado)

Estos scripts automatizan todo lo posible sin pedirte datos personales. No guardan tus credenciales; las introducirás luego desde la web.

- Linux/macOS:
  ```bash
  bash scripts/run.sh
  ```
  Esto instalará Python/FFmpeg/dependencias (si es posible), creará un `.env` con campos vacíos, abrirá el navegador y arrancará la app. En la web podrás pegar tu Spotify Client ID/Secret para guardarlos en `.env`.

- Windows (PowerShell):
  ```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ./scripts/run.ps1
  ```
  Hará lo mismo en Windows y abrirá automáticamente tu navegador.

Si prefieres hacerlo manualmente o si la instalación automática no es compatible con tu sistema, utiliza la sección de "Instalación automática" o los pasos detallados al inicio del README.


## Publicar este proyecto en tu GitHub

¿Quieres subir este proyecto a tu cuenta de GitHub con el mínimo esfuerzo?

Requisitos:
- Tener git instalado y configurado (git config --global user.name "Tu Nombre" y git config --global user.email "tu-email@ejemplo.com").
- Opcional: GitHub CLI (gh) instalado y autenticado (gh auth login) para crear el repo automáticamente.

Linux / macOS:
```bash
bash scripts/publish_github.sh
```
- Si tienes gh, te preguntará si quieres crear el repositorio (público o privado) y lo empujará automáticamente.
- Si no tienes gh, te pedirá que pegues la URL de un repositorio vacío que hayas creado en GitHub.

Windows (PowerShell):
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
./scripts/publish_github.ps1
```

Pasos manuales (alternativa):
```bash
git init
git add .
git commit -m "Initial commit: MP3 Downloader"
git branch -M main
git remote add origin https://github.com/TU_USUARIO/TU_REPO.git
git push -u origin main
```

---

## Descargar desde GitHub y usar (para quien se lo baja)

Sigue estos pasos como usuario final que descarga la app desde la página del repositorio en GitHub:

1) Descargar
- En la página del repositorio: botón "Code" > "Download ZIP".
- Descomprime el ZIP donde prefieras.

2) Ejecutar instalador y lanzar la app
- Windows (PowerShell):
  ```powershell
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  cd RUTA\A\LA\CARPETA\DEL\PROYECTO
  ./scripts/run.ps1
  ```
- macOS / Linux (Terminal):
  ```bash
  cd /ruta/a/la/carpeta/del/proyecto
  bash scripts/run.sh
  ```
  Estos scripts intentan instalar Python/FFmpeg (si es posible), crean el entorno, y lanzan la web.

3) Primer uso en el navegador
- Abre http://localhost:5000 (el script suele abrirlo solo).
- La web te pedirá tu Spotify Client ID y Client Secret la primera vez. Pégalos y guarda.
- Luego pega el enlace de la playlist pública de Spotify y pulsa "Descargar MP3s".

4) ¿Dónde quedan los archivos?
- En la carpeta downloads/ dentro del proyecto. También puedes descargar un ZIP con todos los MP3 desde la página de resultados.

Si hay problemas, revisa las secciones "Instalación automática" y "Ejecución en un paso" de este README y la sección de "Solución de problemas".
