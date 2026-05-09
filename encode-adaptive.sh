#!/bin/bash

# Adaptive Bitrate Video Encoding Script
# Usage: ./encode.sh input.mp4 my_video_folder

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <input_video> <output_name>"
    exit 1
fi

INPUT_VIDEO="$1"
VIDEO_NAME="$2"

# 1. DEFINE PATHS (Fixes the "No such file or directory" error)
# This creates a folder named after your video in the current directory
TARGET_DIR="$(pwd)/${VIDEO_NAME}"
HLS_DIR="${TARGET_DIR}/hls"
DASH_DIR="${TARGET_DIR}/dash"

if [ ! -f "${INPUT_VIDEO}" ]; then
    echo "Error: Input file '${INPUT_VIDEO}' not found!"
    exit 1
fi

# 2. CREATE DIRECTORIES
echo "Creating directories in ${TARGET_DIR}..."
mkdir -p "${HLS_DIR}/360p" "${HLS_DIR}/480p" "${HLS_DIR}/720p" "${HLS_DIR}/1080p"
mkdir -p "${DASH_DIR}"

echo "=========================================="
echo "Starting ABR Encoding"
echo "Output path: ${TARGET_DIR}"
echo "=========================================="

###########################################
# HLS ENCODING
###########################################
echo "[1/2] Encoding HLS streams..."

ffmpeg -i "${INPUT_VIDEO}" \
  -filter_complex \
  "[0:v]split=4[v1][v2][v3][v4]; \
   [v1]scale=w=640:h=360[v360p]; \
   [v2]scale=w=854:h=480[v480p]; \
   [v3]scale=w=1280:h=720[v720p]; \
   [v4]scale=w=1920:h=1080[v1080p]" \
  -map "[v360p]" -c:v:0 libx264 -b:v:0 800k -maxrate:v:0 856k -bufsize:v:0 1200k -g 48 -keyint_min 48 -sc_threshold 0 -profile:v:0 baseline -preset veryfast \
  -map 0:a -c:a:0 aac -b:a:0 96k -ar 44100 \
  -f hls -hls_time 4 -hls_playlist_type vod -hls_segment_filename "${HLS_DIR}/360p/segment_%03d.ts" "${HLS_DIR}/360p/playlist.m3u8" \
  -map "[v480p]" -c:v:1 libx264 -b:v:1 1400k -maxrate:v:1 1498k -bufsize:v:1 2100k -g 48 -keyint_min 48 -sc_threshold 0 -profile:v:1 main -preset veryfast \
  -map 0:a -c:a:1 aac -b:a:1 128k -ar 44100 \
  -f hls -hls_time 4 -hls_playlist_type vod -hls_segment_filename "${HLS_DIR}/480p/segment_%03d.ts" "${HLS_DIR}/480p/playlist.m3u8" \
  -map "[v720p]" -c:v:2 libx264 -b:v:2 2800k -maxrate:v:2 2996k -bufsize:v:2 4200k -g 48 -keyint_min 48 -sc_threshold 0 -profile:v:2 main -preset veryfast \
  -map 0:a -c:a:2 aac -b:a:2 128k -ar 44100 \
  -f hls -hls_time 4 -hls_playlist_type vod -hls_segment_filename "${HLS_DIR}/720p/segment_%03d.ts" "${HLS_DIR}/720p/playlist.m3u8" \
  -map "[v1080p]" -c:v:3 libx264 -b:v:3 5000k -maxrate:v:3 5350k -bufsize:v:3 7500k -g 48 -keyint_min 48 -sc_threshold 0 -profile:v:3 high -preset veryfast \
  -map 0:a -c:a:3 aac -b:a:3 192k -ar 44100 \
  -f hls -hls_time 4 -hls_playlist_type vod -hls_segment_filename "${HLS_DIR}/1080p/segment_%03d.ts" "${HLS_DIR}/1080p/playlist.m3u8"

# Create Master Playlist
cat > "${HLS_DIR}/master.m3u8" << EOF
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-STREAM-INF:BANDWIDTH=896000,RESOLUTION=640x360
360p/playlist.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=1528000,RESOLUTION=854x480
480p/playlist.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=2928000,RESOLUTION=1280x720
720p/playlist.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=5192000,RESOLUTION=1920x1080
1080p/playlist.m3u8
EOF

###########################################
# DASH ENCODING
###########################################
echo "[2/2] Encoding DASH streams..."

# Encode Video
ffmpeg -i "${INPUT_VIDEO}" \
  -c:v libvpx-vp9 -keyint_min 150 -g 150 -tile-columns 4 -frame-parallel 1 -speed 4 -threads 8 \
  -an -vf scale=640:360 -b:v 800k -f webm -dash 1 "${DASH_DIR}/video_360p.webm" \
  -an -vf scale=854:480 -b:v 1400k -f webm -dash 1 "${DASH_DIR}/video_480p.webm" \
  -an -vf scale=1280:720 -b:v 2800k -f webm -dash 1 "${DASH_DIR}/video_720p.webm" \
  -an -vf scale=1920:1080 -b:v 5000k -f webm -dash 1 "${DASH_DIR}/video_1080p.webm"

# Encode Audio
ffmpeg -i "${INPUT_VIDEO}" -c:a libopus -b:a 128k -vn -f webm -dash 1 "${DASH_DIR}/audio_128k.webm"

# Create DASH Manifest
ffmpeg \
  -f webm_dash_manifest -i "${DASH_DIR}/video_360p.webm" \
  -f webm_dash_manifest -i "${DASH_DIR}/video_480p.webm" \
  -f webm_dash_manifest -i "${DASH_DIR}/video_720p.webm" \
  -f webm_dash_manifest -i "${DASH_DIR}/video_1080p.webm" \
  -f webm_dash_manifest -i "${DASH_DIR}/audio_128k.webm" \
  -c copy -map 0 -map 1 -map 2 -map 3 -map 4 \
  -f webm_dash_manifest -adaptation_sets "id=0,streams=0,1,2,3 id=1,streams=4" \
  "${DASH_DIR}/manifest.mpd"

echo "Encoding Complete! Find your files in: ${TARGET_DIR}"