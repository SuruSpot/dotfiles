import os
import re
import argparse
from pathlib import Path

def clean_directory(target_dir):
    """Removes common torrent clutter files (.txt, .url, .exe, etc.)."""
    clutter_extensions = {'.txt', '.url', '.exe', '.bat', '.nfo'}
    for root, _, files in os.walk(target_dir):
        for file in files:
            path = Path(root) / file
            if path.suffix.lower() in clutter_extensions:
                try:
                    path.unlink()
                    print(f"[-] Removed clutter: {path.name}")
                except Exception as e:
                    print(f"[!] Failed to remove {path.name}: {e}")

def normalize_shows(base_directory):
    """Scans and normalizes the TV show directory structure to Jellyfin standards."""
    base_path = Path(base_directory)
    if not base_path.exists():
        print(f"[!] Error: Directory '{base_directory}' does not exist.")
        return

    print(f"[*] Scanning base directory: {base_path}")
    
    for series_dir in base_path.iterdir():
        if not series_dir.is_dir():
            continue
            
        series_name = series_dir.name
        print(f"\n[*] Processing Series: {series_name}")
        
        for season_dir in series_dir.iterdir():
            if not season_dir.is_dir():
                continue
                
            season_match = re.search(r'season\s*(\d+)', season_dir.name, re.IGNORECASE)
            if season_match:
                season_num = int(season_match.group(1))
                new_season_name = f"Season {season_num:02d}"
                new_season_path = series_dir / new_season_name
                
                if season_dir.name != new_season_name:
                    season_dir.rename(new_season_path)
                    print(f"  [+] Renamed folder: '{season_dir.name}' -> '{new_season_name}'")
                    season_dir = new_season_path
                
                for ep_file in season_dir.iterdir():
                    if not ep_file.is_file():
                        continue
                        
                    # Capture all suffixes to preserve things like .en.srt
                    extensions = "".join(ep_file.suffixes)
                    if not extensions:
                        continue
                        
                    is_video = any(ext in extensions.lower() for ext in ['.mkv', '.mp4', '.avi'])
                    is_sub = any(ext in extensions.lower() for ext in ['.srt', '.ass', '.vtt'])
                    
                    if not (is_video or is_sub):
                        continue
                        
                    ep_match = re.search(r'S(\d{2})[E|x](\d{2,3})', ep_file.name, re.IGNORECASE)
                    if ep_match:
                        s_num = ep_match.group(1)
                        e_num = ep_match.group(2)
                        
                        clean_series_name = re.sub(r'\[.*?\]|\(.*?\)', '', series_name).strip()
                        new_ep_name = f"{clean_series_name} S{s_num}E{e_num}{extensions}"
                        new_ep_path = season_dir / new_ep_name
                        
                        if ep_file.name != new_ep_name:
                            ep_file.rename(new_ep_path)
                            print(f"    [+] Renamed file: '{ep_file.name}' -> '{new_ep_name}'")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Jellyfin TV Show Renamer")
    parser.add_argument("directory", help="Base directory containing TV shows (e.g., '/mnt/SV/media/TV shows')")
    parser.add_argument("--clean", action="store_true", help="Remove clutter files like .txt before renaming")
    
    args = parser.parse_args()

    if args.clean:
        print("[*] Cleaning up torrent clutter...")
        clean_directory(args.directory)
        
    normalize_shows(args.directory)
    print("\n[*] Done! Trigger a library scan in Jellyfin.")
