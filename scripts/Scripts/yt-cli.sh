#!/bin/bash
# Simple minimal YouTube CLI using yt-dlp, fzf, and mpv
# Usage: ./yt-cli.sh [search term]

if [ -z "$1" ]; then
    echo "Usage: $0 <search query>"
    exit 1
fi

query="$*"
echo "Searching YouTube for: $query"

# Fetch results using yt-dlp
# We search for 15 results and print: Title - Channel | VideoID
results=$(yt-dlp --print "%(title)s - %(channel)s (%(duration_string)s) | %(id)s" "ytsearch15:$query" 2>/dev/null)

if [ -z "$results" ]; then
    echo "No results found."
    exit 1
fi

# Use fzf to select a video
selected=$(echo "$results" | fzf --prompt="Select video (Enter to play): " --height=20 --reverse)

if [ -n "$selected" ]; then
    # Extract the video ID from the selection
    video_id=$(echo "$selected" | awk -F' \\| ' '{print $NF}')
    echo "Playing video ID: $video_id"
    # Play using mpv, limiting resolution to 1080p to save CPU, and using hardware decoding
    mpv --ytdl-format="bestvideo[height<=1080]+bestaudio/best" --hwdec=auto "https://www.youtube.com/watch?v=$video_id"
else
    echo "Cancelled."
fi
