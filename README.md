# Adaptive Bitrate Video Encoding Script

This script automates the process of encoding a single input video file into multiple adaptive bitrate streams (HLS and DASH) at different resolutions. It uses `ffmpeg` to process the video and generate the necessary segments and manifest files.

## Features

- **HLS (HTTP Live Streaming)**: Encodes video into H.264/AAC and generates a master `.m3u8` playlist with sub-playlists for different resolutions.
- **DASH (Dynamic Adaptive Streaming over HTTP)**: Encodes video into VP9/Opus and generates an `.mpd` manifest file.
- **Multiple Resolutions**: Automatically generates streams for:
  - 360p (640x360)
  - 480p (854x480)
  - 720p (1280x720)
  - 1080p (1920x1080)

## Prerequisites

Before running the script, ensure you have `ffmpeg` installed on your system.

**For Ubuntu/Debian:**
```bash
sudo apt update
sudo apt install ffmpeg
```

**For Windows (using Chocolatey):**
```bash
choco install ffmpeg
```

## Usage

1. Open your terminal or bash environment.
2. Make sure the script has execution permissions:
   ```bash
   chmod +x encode-adaptive.sh
   ```
3. Run the script by providing the input video file and a name for the output folder:
   ```bash
   ./encode-adaptive.sh <input_video.mp4> <output_folder_name>
   ```

### Example
```bash
./encode-adaptive.sh sample.mp4 my_encoded_video
```

## Output Structure

The script will create a new directory based on the `<output_folder_name>` provided. The structure will look like this:

```text
my_encoded_video/
├── dash/
│   ├── audio_128k.webm
│   ├── manifest.mpd
│   ├── video_1080p.webm
│   ├── video_360p.webm
│   ├── video_480p.webm
│   └── video_720p.webm
└── hls/
    ├── 1080p/
    │   ├── playlist.m3u8
    │   └── segment_000.ts ...
    ├── 360p/
    │   ├── playlist.m3u8
    │   └── segment_000.ts ...
    ├── 480p/
    │   ├── playlist.m3u8
    │   └── segment_000.ts ...
    ├── 720p/
    │   ├── playlist.m3u8
    │   └── segment_000.ts ...
    └── master.m3u8
```

You can then serve this directory using a standard web server (like Nginx, Apache, or a simple Python server) and play the streams using a compliant video player (such as Video.js, Shaka Player, or hls.js).
