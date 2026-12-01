#!/usr/bin/env python3
"""
Automated Camera Photo & Video Importer
Imports media from connected cameras (PTP/MTP/SD Cards) to the computer
and frees up space on the camera safely.
"""

import os
import sys
import time
import json
import shutil
import hashlib
import logging
import argparse
import subprocess
import threading
from pathlib import Path

# GIO for volume monitoring and mount integration
try:
    import gi
    gi.require_version("Gio", "2.0")
    gi.require_version("GLib", "2.0")
    from gi.repository import Gio, GLib
except ImportError:
    print("Error: PyGObject (gi.repository) is required but not installed.", file=sys.stderr)
    sys.exit(1)

# Default paths
DEFAULT_CONFIG_PATH = Path.home() / ".config" / "camera-import" / "config.json"
DEFAULT_STATE_DIR = Path.home() / ".local" / "state" / "camera-import"
DEFAULT_LOG_PATH = DEFAULT_STATE_DIR / "camera-import.log"
DEFAULT_DEST_DIR = Path("/mnt/SV/Pictures/Camera/101NIKON")
UPLOADED_TRACKER_PATH = DEFAULT_STATE_DIR / "uploaded.txt"

# Supported media extensions (case-insensitive)
DEFAULT_EXTENSIONS = [
    # JPEG / Standard Images
    ".jpg", ".jpeg", ".png", ".tif", ".tiff", ".heic", ".heif", ".webp",
    # RAW Camera Formats
    ".nef", ".nrw",  # Nikon
    ".cr2", ".cr3", ".crw",  # Canon
    ".arw", ".srf", ".sr2",  # Sony
    ".orf",  # Olympus
    ".rw2",  # Panasonic / Lumix
    ".pef", ".ptx",  # Pentax
    ".raf",  # Fujifilm
    ".dng",  # Adobe / Leica / Generic
    ".x3f",  # Sigma
    ".srw",  # Samsung
    # Videos
    ".mp4", ".mov", ".avi", ".mkv", ".mts", ".m2ts", ".3gp", ".webm",
    # Voice memos / audio attachments
    ".wav", ".m4a"
]

DEFAULT_CONFIG = {
    "destination_dir": str(DEFAULT_DEST_DIR),
    "organize_by_date": False,
    "delete_from_camera": True,
    "notifications": True,
    "include_gphoto2": True,
    "include_sd_cards": True,
    "include_mtp": False,
    "media_extensions": DEFAULT_EXTENSIONS,
    "cloud_backup": {
        "enabled": True,
        "rclone_remote": "gphotos:upload",
        "backup_in_background": True
    }
}

# Global lock to prevent concurrent import runs
import_lock = threading.Lock()


def setup_logging(verbose=False):
    """Setup logging to state file and console."""
    DEFAULT_STATE_DIR.mkdir(parents=True, exist_ok=True)
    level = logging.DEBUG if verbose else logging.INFO
    
    handlers = [
        logging.StreamHandler(sys.stdout),
        logging.FileHandler(DEFAULT_LOG_PATH, encoding="utf-8")
    ]
    logging.basicConfig(
        level=level,
        format="%(asctime)s [%(levelname)s] %(message)s",
        datefmt="%Y-%m-%d %H:%M:%S",
        handlers=handlers
    )


def load_config(config_path=DEFAULT_CONFIG_PATH):
    """Load configuration from JSON, creating default if missing."""
    config_path = Path(config_path)
    if not config_path.exists():
        config_path.parent.mkdir(parents=True, exist_ok=True)
        with open(config_path, "w", encoding="utf-8") as f:
            json.dump(DEFAULT_CONFIG, f, indent=2)
        return dict(DEFAULT_CONFIG)
    
    try:
        with open(config_path, "r", encoding="utf-8") as f:
            data = json.load(f)
        cfg = dict(DEFAULT_CONFIG)
        cfg.update(data)
        return cfg
    except Exception as e:
        logging.error(f"Error reading {config_path}: {e}. Using defaults.")
        return dict(DEFAULT_CONFIG)


def send_notification(title, message, icon="camera-photo", urgency="normal"):
    """Send a desktop notification via notify-send."""
    try:
        subprocess.run(
            ["notify-send", "-a", "Camera Importer", "-i", icon, "-u", urgency, title, message],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL
        )
    except Exception:
        pass


def compute_file_hash(path, chunk_size=64 * 1024):
    """Compute SHA-256 hash of a file."""
    h = hashlib.sha256()
    with open(path, "rb") as f:
        while chunk := f.read(chunk_size):
            h.update(chunk)
    return h.digest()


def safe_transfer_file(src_path, dst_path, delete_source=True, dry_run=False):
    """
    Safely transfers a file from src_path to dst_path.
    1. Computes source hash during streaming copy to a temporary file.
    2. Verifies destination byte count and checksum.
    3. Atomically replaces destination path.
    4. Only deletes source file from camera after verified completion.
    """
    if dry_run:
        logging.info(f"[DRY-RUN] Would move: {src_path} -> {dst_path}")
        return True, os.path.getsize(src_path)

    src_size = os.path.getsize(src_path)
    tmp_dst = f"{dst_path}.importing_{int(time.time())}"
    
    # Destination directory creation
    os.makedirs(os.path.dirname(dst_path), exist_ok=True)

    # Stream copy while computing SHA-256 hash
    src_hash = hashlib.sha256()
    bytes_copied = 0
    try:
        with open(src_path, "rb") as fsrc, open(tmp_dst, "wb") as fdst:
            while chunk := fsrc.read(64 * 1024):
                src_hash.update(chunk)
                fdst.write(chunk)
                bytes_copied += len(chunk)
    except Exception as e:
        if os.path.exists(tmp_dst):
            try:
                os.remove(tmp_dst)
            except Exception:
                pass
        raise IOError(f"Read/write error during transfer of {src_path}: {e}")

    # Verify size
    if src_size > 0 and bytes_copied != src_size:
        if os.path.exists(tmp_dst):
            os.remove(tmp_dst)
        raise IOError(f"Size mismatch: expected {src_size} bytes, got {bytes_copied}")

    # Read back temporary file on local disk to verify SHA-256
    dst_hash = compute_file_hash(tmp_dst)
    if src_hash.digest() != dst_hash:
        if os.path.exists(tmp_dst):
            os.remove(tmp_dst)
        raise IOError(f"Checksum verification failed for {dst_path}")

    # Atomic move to final destination path
    os.replace(tmp_dst, dst_path)

    # Double-check final file existence and size
    if not os.path.exists(dst_path) or os.path.getsize(dst_path) != src_size:
        raise IOError(f"Final verification failed for {dst_path}")

    # Safe deletion from camera to free up space
    if delete_source:
        try:
            os.remove(src_path)
        except Exception as e:
            # Fallback to Gio delete
            try:
                gfile = Gio.File.new_for_path(src_path)
                gfile.delete(None)
            except Exception as ge:
                logging.warning(f"Could not delete camera original {src_path}: {e} / {ge}")
                return True, src_size

    return True, src_size


def get_unique_target(target_path):
    """If target already exists, returns a numbered variant like name_1.ext."""
    if not os.path.exists(target_path):
        return target_path
    
    base_dir = os.path.dirname(target_path)
    stem = Path(target_path).stem
    suffix = Path(target_path).suffix
    
    counter = 1
    while True:
        candidate = os.path.join(base_dir, f"{stem}_{counter}{suffix}")
        if not os.path.exists(candidate):
            return candidate
        counter += 1


def find_dcim_directory(mount_path):
    """Finds the DCIM directory inside a mount path (case-insensitive)."""
    if not mount_path or not os.path.isdir(mount_path):
        return None
    try:
        for entry in os.listdir(mount_path):
            if entry.upper() == "DCIM":
                candidate = os.path.join(mount_path, entry)
                if os.path.isdir(candidate):
                    return candidate
    except Exception as e:
        logging.debug(f"Error checking DCIM in {mount_path}: {e}")
    return None


def is_camera_mount(mount, config):
    """Determine if a Gio.Mount corresponds to an eligible camera/SD card."""
    root = mount.get_root()
    uri = root.get_uri() or ""
    scheme = root.get_uri_scheme() or ""
    path = root.get_path()

    # gphoto2 PTP camera
    if scheme == "gphoto2" or "gphoto2" in uri:
        return config.get("include_gphoto2", True), "gphoto2"
    
    # MTP device (phone/camera)
    if scheme == "mtp" or "mtp" in uri:
        return config.get("include_mtp", False), "mtp"

    # SD Card / Mass Storage
    if path and config.get("include_sd_cards", True):
        dcim = find_dcim_directory(path)
        if dcim:
            return True, "sdcard"

    return False, None


def get_connected_cameras(config):
    """Scans for all currently mounted camera devices."""
    vm = Gio.VolumeMonitor.get()
    cameras = []

    # Check active mounts
    for mount in vm.get_mounts():
        is_cam, cam_type = is_camera_mount(mount, config)
        if is_cam:
            root = mount.get_root()
            path = root.get_path()
            name = mount.get_name()
            dcim = find_dcim_directory(path) if path else None
            cameras.append({
                "name": name,
                "type": cam_type,
                "mount": mount,
                "path": path,
                "uri": root.get_uri(),
                "dcim": dcim
            })

    # Also check unmounted volumes that can be mounted
    for vol in vm.get_volumes():
        vol_name = vol.get_name().lower()
        dev = vol.get_identifier("unix-device") or ""
        # If it's a camera or storage device and unmounted
        if ("ptp" in vol_name or "nikon" in vol_name or "canon" in vol_name or "camera" in vol_name) and vol.can_mount():
            # Check if it already has a mount
            existing_mount = next((c for c in cameras if c["name"] == vol.get_name()), None)
            if not existing_mount:
                logging.info(f"Detected unmounted camera volume '{vol.get_name()}'. Attempting to mount...")
                try:
                    subprocess.run(["gio", "mount", "-d", dev], timeout=5, check=False)
                    time.sleep(1.5)
                except Exception as e:
                    logging.warning(f"Failed to mount volume {vol.get_name()}: {e}")

    return cameras


def import_media_from_camera(camera_info, config, dry_run=False, delete_source=True, dest_override=None):
    """
    Scans a camera's DCIM directory and imports all photos/videos to the local folder.
    """
    cam_name = camera_info["name"]
    dcim_path = camera_info.get("dcim")
    
    if not dcim_path or not os.path.exists(dcim_path):
        logging.info(f"No DCIM directory found on '{cam_name}'. Skipping.")
        return 0, 0

    dest_dir = Path(os.path.expanduser(dest_override or config.get("destination_dir", str(DEFAULT_DEST_DIR))))
    dest_dir.mkdir(parents=True, exist_ok=True)
    
    valid_exts = set(ext.lower() for ext in config.get("media_extensions", DEFAULT_EXTENSIONS))
    organize_by_date = config.get("organize_by_date", False)

    # Discover all media files in DCIM
    media_files = []
    try:
        for root, _, files in os.walk(dcim_path):
            for file in sorted(files):
                # Ignore hidden files
                if file.startswith("."):
                    continue
                ext = Path(file).suffix.lower()
                if ext in valid_exts or not valid_exts:
                    media_files.append(os.path.join(root, file))
    except Exception as e:
        logging.error(f"Error scanning DCIM folder on {cam_name}: {e}")
        return 0, 0

    total_files = len(media_files)
    if total_files == 0:
        logging.info(f"Camera '{cam_name}' connected, but no new photos or videos found.")
        return 0, 0

    logging.info(f"Found {total_files} photo/video file(s) on '{cam_name}'. Starting import...")
    if config.get("notifications", True) and not dry_run:
        send_notification("Camera Connected", f"Importing {total_files} photos/videos from {cam_name}...")

    success_count = 0
    total_bytes = 0
    errors = 0
    imported_files = []

    for idx, src_file in enumerate(media_files, start=1):
        filename = os.path.basename(src_file)
        
        # Subdirectory logic
        if organize_by_date:
            try:
                mtime = os.path.getmtime(src_file)
                if mtime > 0:
                    date_folder = time.strftime("%Y/%Y-%m-%d", time.localtime(mtime))
                else:
                    date_folder = time.strftime("%Y/%Y-%m-%d")
            except Exception:
                date_folder = time.strftime("%Y/%Y-%m-%d")
            target_folder = dest_dir / date_folder
        else:
            target_folder = dest_dir

        target_file = target_folder / filename
        
        # Collision handling & deduplication check
        if target_file.exists():
            # Check if source and existing target are identical
            try:
                if target_file.stat().st_size == os.path.getsize(src_file):
                    if compute_file_hash(target_file) == compute_file_hash(src_file):
                        logging.info(f"[{idx}/{total_files}] File {filename} already imported. Removing from camera to free space.")
                        if delete_source and not dry_run:
                            try:
                                os.remove(src_file)
                            except Exception:
                                Gio.File.new_for_path(src_file).delete(None)
                        success_count += 1
                        continue
            except Exception:
                pass
            # Not identical - find a new unique name
            target_file = Path(get_unique_target(str(target_file)))

        logging.info(f"[{idx}/{total_files}] Moving {filename} -> {target_file.name}...")
        last_err = None
        for attempt in (1, 2):
            try:
                ok, b_copied = safe_transfer_file(src_file, str(target_file), delete_source=delete_source, dry_run=dry_run)
                if ok:
                    success_count += 1
                    total_bytes += b_copied
                    imported_files.append(str(target_file))
                last_err = None
                break
            except Exception as e:
                last_err = e
                if attempt == 1:
                    logging.warning(f"Transient error moving {filename}, retrying in 1s: {e}")
                    time.sleep(1.0)
        if last_err is not None:
            logging.error(f"Failed to import {filename}: {last_err}")
            errors += 1

    # Format bytes to human readable
    mb_copied = total_bytes / (1024 * 1024)
    size_str = f"{mb_copied:.1f} MB" if mb_copied < 1024 else f"{(mb_copied / 1024):.2f} GB"

    if success_count == 0 and errors > 0:
        title = "Camera Import Failed"
        summary_msg = f"Failed to import {errors} file(s) from {cam_name}."
    else:
        title = "Camera Import Complete"
        summary_msg = f"Imported {success_count} file(s) ({size_str}) to {dest_dir}."
        if delete_source and not dry_run and success_count > 0:
            summary_msg += " Camera storage freed."
        if errors > 0:
            summary_msg += f" ({errors} error(s))"

    logging.info(f"{title}: {summary_msg}")

    if config.get("notifications", True) and not dry_run:
        urgency = "critical" if errors > 0 else "normal"
        send_notification(title, summary_msg, urgency=urgency)

    # Trigger cloud backup ONLY for the newly imported files
    if imported_files and not dry_run:
        backup_to_cloud(dest_dir, config, files_to_upload=imported_files)

    return success_count, total_bytes


def get_uploaded_history():
    """Reads the set of files already uploaded or marked as uploaded."""
    if not UPLOADED_TRACKER_PATH.exists():
        return set()
    try:
        with open(UPLOADED_TRACKER_PATH, "r", encoding="utf-8") as f:
            return set(line.strip() for line in f if line.strip())
    except Exception as e:
        logging.warning(f"Could not read upload history: {e}")
        return set()


def record_uploaded_history(filenames):
    """Appends uploaded filenames to the tracker."""
    try:
        UPLOADED_TRACKER_PATH.parent.mkdir(parents=True, exist_ok=True)
        with open(UPLOADED_TRACKER_PATH, "a", encoding="utf-8") as f:
            for fn in filenames:
                f.write(f"{fn}\n")
    except Exception as e:
        logging.warning(f"Could not update upload history: {e}")


def backup_to_cloud(source_dir, config, files_to_upload=None, async_upload=True):
    """
    Backs up ONLY new, un-uploaded photos to Google Photos or Google Drive using rclone.
    Existing/previously uploaded files are strictly ignored.
    """
    cloud_cfg = config.get("cloud_backup", {})
    if not cloud_cfg.get("enabled", False):
        return

    remote = cloud_cfg.get("rclone_remote", "gphotos:upload")
    if not remote:
        logging.warning("Cloud backup is enabled but no rclone_remote specified in config.")
        return

    remote_name = remote.split(":")[0] + ":"

    rclone_bin = shutil.which("rclone") or str(Path.home() / ".local" / "bin" / "rclone")
    if not os.path.exists(rclone_bin) and not shutil.which("rclone"):
        logging.error("rclone binary not found. Cannot perform cloud backup.")
        return

    # Check if remote exists in rclone configuration
    try:
        res = subprocess.run([rclone_bin, "listremotes"], capture_output=True, text=True, check=True)
        configured_remotes = [r.strip() for r in res.stdout.strip().splitlines()]
        if remote_name not in configured_remotes:
            msg = f"rclone remote '{remote_name}' not configured. Run 'rclone config' in terminal to link Google account."
            logging.warning(msg)
            if config.get("notifications", True):
                send_notification("Cloud Backup Pending", msg, urgency="normal")
            return
    except Exception as e:
        logging.error(f"Error checking rclone remotes: {e}")
        return

    already_uploaded = get_uploaded_history()

    # Determine which files need uploading
    upload_candidates = []
    if files_to_upload:
        for f in files_to_upload:
            rel = os.path.relpath(f, source_dir)
            if rel not in already_uploaded and os.path.basename(rel) not in already_uploaded:
                upload_candidates.append(rel)
    else:
        # Scan source_dir for untracked files
        valid_exts = set(ext.lower() for ext in config.get("media_extensions", DEFAULT_EXTENSIONS))
        for root, _, files in os.walk(source_dir):
            for file in sorted(files):
                if file.startswith("."):
                    continue
                if Path(file).suffix.lower() in valid_exts or not valid_exts:
                    full_p = os.path.join(root, file)
                    rel = os.path.relpath(full_p, source_dir)
                    if rel not in already_uploaded and os.path.basename(rel) not in already_uploaded:
                        upload_candidates.append(rel)

    if not upload_candidates:
        logging.info("All photos are already backed up or marked as uploaded. Nothing new to upload.")
        return

    def _do_upload():
        import tempfile
        num_files = len(upload_candidates)
        logging.info(f"Starting cloud backup of {num_files} new photo(s) from {source_dir} to {remote}...")
        if config.get("notifications", True):
            send_notification("Cloud Backup Started", f"Backing up {num_files} new photo(s) to {remote_name.rstrip(':')}...", icon="cloud-upload")

        with tempfile.NamedTemporaryFile(mode="w", delete=False, encoding="utf-8") as manifest:
            for fn in upload_candidates:
                manifest.write(f"{fn}\n")
            manifest_path = manifest.name

        try:
            cmd = [
                rclone_bin, "copy",
                "--files-from", manifest_path,
                str(source_dir), remote,
                "--transfers", "4",
                "-v", "--stats", "10s"
            ]
            proc = subprocess.run(cmd, capture_output=True, text=True, check=False)
            if proc.returncode == 0:
                record_uploaded_history(upload_candidates)
                logging.info(f"Cloud backup complete: {num_files} new photo(s) uploaded to {remote}.")
                if config.get("notifications", True):
                    send_notification("Cloud Backup Complete", f"{num_files} new photo(s) backed up to {remote_name.rstrip(':')}.", icon="cloud")
            else:
                err = proc.stderr.strip() or "Unknown error"
                logging.error(f"Cloud backup failed (code {proc.returncode}): {err}")
                if config.get("notifications", True):
                    if "invalid_grant" in err or "token expired" in err:
                        notify_msg = f"Google login expired. Run: rclone config reconnect {remote_name}"
                    else:
                        notify_msg = f"Upload error: {err[:120]}"
                    send_notification("Cloud Backup Failed", notify_msg, urgency="critical")
        except Exception as e:
            logging.error(f"Cloud backup execution error: {e}")
        finally:
            if os.path.exists(manifest_path):
                os.remove(manifest_path)

    if async_upload and cloud_cfg.get("backup_in_background", True):
        threading.Thread(target=_do_upload, daemon=True).start()
    else:
        _do_upload()


def process_all_connected_cameras(config, dry_run=False, delete_source=True, dest_override=None):
    """Processes all detected cameras once under import_lock."""
    if not import_lock.acquire(blocking=False):
        logging.info("Import already in progress. Skipping concurrent request.")
        return

    try:
        cameras = get_connected_cameras(config)
        if not cameras:
            logging.info("No supported camera or camera SD card detected.")
            return

        for cam in cameras:
            import_media_from_camera(
                cam,
                config,
                dry_run=dry_run,
                delete_source=delete_source,
                dest_override=dest_override
            )
    finally:
        import_lock.release()


def run_daemon(config):
    """Runs the background daemon waiting for camera connection events."""
    logging.info("Starting Camera Importer daemon (listening for camera connections)...")
    
    vm = Gio.VolumeMonitor.get()
    recent_mounts = {}
    events_lock = threading.Lock()

    def on_mount_added(monitor, mount):
        is_cam, cam_type = is_camera_mount(mount, config)
        if not is_cam:
            return

        name = mount.get_name()
        uri = mount.get_root().get_uri() or name
        now = time.monotonic()

        with events_lock:
            last_seen = recent_mounts.get(uri, 0.0)
            if now - last_seen < 5.0:
                logging.debug(f"Ignoring duplicate mount event for '{name}' ({uri}).")
                return
            recent_mounts[uri] = now

        logging.info(f"Camera mount detected: '{name}'. Initializing import in 2 seconds...")

        # Settle delay in background thread to let FUSE finish mounting
        def delayed_import():
            time.sleep(2.0)
            if not import_lock.acquire(blocking=False):
                logging.info("Import already in progress. Skipping duplicate mount trigger.")
                return
            try:
                root = mount.get_root()
                path = root.get_path()
                dcim = find_dcim_directory(path) if path else None
                cam_info = {
                    "name": name,
                    "type": cam_type,
                    "mount": mount,
                    "path": path,
                    "uri": root.get_uri(),
                    "dcim": dcim
                }
                import_media_from_camera(
                    cam_info,
                    config,
                    dry_run=False,
                    delete_source=config.get("delete_from_camera", True)
                )
            finally:
                import_lock.release()

        threading.Thread(target=delayed_import, daemon=True).start()

    def on_volume_added(monitor, volume):
        vol_name = volume.get_name().lower()
        dev = volume.get_identifier("unix-device") or ""
        if ("ptp" in vol_name or "nikon" in vol_name or "canon" in vol_name or "camera" in vol_name) and volume.can_mount():
            def mount_if_needed():
                time.sleep(1.5)
                if import_lock.locked() or volume.get_mount() is not None:
                    return
                # Check if GVFS already mounted a matching mount without linking volume
                for m in vm.get_mounts():
                    if m.get_name() == volume.get_name():
                        return
                logging.info(f"Camera volume detected unmounted: '{volume.get_name()}'. Mounting...")
                try:
                    subprocess.run(["gio", "mount", "-d", dev], timeout=5, check=False)
                except Exception as e:
                    logging.warning(f"Could not mount {volume.get_name()}: {e}")

            threading.Thread(target=mount_if_needed, daemon=True).start()

    vm.connect("mount-added", on_mount_added)
    vm.connect("volume-added", on_volume_added)

    # Enter GLib main event loop
    loop = GLib.MainLoop()
    try:
        loop.run()
    except (KeyboardInterrupt, SystemExit):
        logging.info("Camera Importer daemon stopped.")


def print_status(config):
    """Prints detection status and configuration information."""
    print("=== Camera Importer Status ===")
    print(f"Destination Directory : {config.get('destination_dir')}")
    print(f"Delete After Import   : {config.get('delete_from_camera')}")
    print(f"Organize by Date      : {config.get('organize_by_date')}")
    print(f"Config File           : {DEFAULT_CONFIG_PATH}")
    print(f"Log File              : {DEFAULT_LOG_PATH}")
    
    # Cloud backup status
    cloud_cfg = config.get("cloud_backup", {})
    cloud_enabled = cloud_cfg.get("enabled", False)
    remote = cloud_cfg.get("rclone_remote", "gphotos:upload")
    print(f"Cloud Backup Enabled  : {cloud_enabled}")
    if cloud_enabled:
        print(f"Cloud Remote          : {remote}")
        rclone_bin = shutil.which("rclone") or str(Path.home() / ".local" / "bin" / "rclone")
        has_rclone = os.path.exists(rclone_bin)
        remote_name = remote.split(":")[0] + ":"
        configured = False
        if has_rclone:
            try:
                res = subprocess.run([rclone_bin, "listremotes"], capture_output=True, text=True, check=True)
                configured = remote_name in [r.strip() for r in res.stdout.strip().splitlines()]
            except Exception:
                pass
        print(f"Remote Linked         : {configured}")
        if not configured:
            print(f"  -> Run 'rclone config' in terminal to link '{remote_name}'")
    
    # Check background service status
    try:
        res = subprocess.run(
            ["systemctl", "--user", "is-active", "camera-importer.service"],
            capture_output=True, text=True, check=False
        )
        svc_status = res.stdout.strip()
    except Exception:
        svc_status = "unknown"
    print(f"Background Service    : {svc_status}")
    print("\n--- Connected Devices ---")

    cameras = get_connected_cameras(config)
    if not cameras:
        print("No camera or camera SD card currently connected.")
    else:
        for cam in cameras:
            print(f"Device Name : {cam['name']}")
            print(f"Type        : {cam['type']}")
            print(f"URI         : {cam['uri']}")
            print(f"Path        : {cam['path']}")
            print(f"DCIM Folder : {cam['dcim'] or 'None found'}")
            if cam['dcim'] and os.path.exists(cam['dcim']):
                count = 0
                for _, _, files in os.walk(cam['dcim']):
                    count += len(files)
                print(f"Files Found : {count} file(s) waiting")


def main():
    parser = argparse.ArgumentParser(description="Automated Camera Photo & Video Importer")
    parser.add_argument("--daemon", action="store_true", help="Run as background listener daemon")
    parser.add_argument("--status", action="store_true", help="Display current detection and service status")
    parser.add_argument("--dry-run", action="store_true", help="Show files that would be moved without modifying anything")
    parser.add_argument("--no-delete", action="store_true", help="Copy files but do not delete from camera")
    parser.add_argument("--dest", type=str, help="Override destination directory for this run")
    parser.add_argument("--cloud-sync", action="store_true", help="Run cloud backup on the destination directory right now")
    parser.add_argument("--config", type=str, default=str(DEFAULT_CONFIG_PATH), help="Path to config file")
    parser.add_argument("-v", "--verbose", action="store_true", help="Enable verbose debug logging")

    args = parser.parse_args()
    setup_logging(verbose=args.verbose)
    config = load_config(args.config)

    if args.status:
        print_status(config)
        return

    if args.cloud_sync:
        dest_dir = Path(os.path.expanduser(args.dest or config.get("destination_dir", str(DEFAULT_DEST_DIR))))
        logging.info(f"Triggering on-demand cloud sync for {dest_dir}...")
        backup_to_cloud(dest_dir, config, async_upload=False)
        return

    delete_source = not args.no_delete if args.no_delete else config.get("delete_from_camera", True)

    if args.daemon:
        run_daemon(config)
    else:
        process_all_connected_cameras(
            config,
            dry_run=args.dry_run,
            delete_source=delete_source,
            dest_override=args.dest
        )


if __name__ == "__main__":
    main()
