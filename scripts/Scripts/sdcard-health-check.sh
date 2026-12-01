#!/usr/bin/env bash
# sdcard-health-check.sh — Comprehensive SD card health checker
# Tests: device info, filesystem integrity, bad blocks, fake capacity (f3), SMART
# Usage: sdcard-health-check.sh [/dev/sdX]
#        If no device given, lists removable devices and prompts.

set -euo pipefail

# ── Colors ──────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

banner()  { echo -e "\n${BLUE}${BOLD}═══ $1 ═══${NC}"; }
ok()      { echo -e "  ${GREEN}✓${NC} $1"; }
warn()    { echo -e "  ${YELLOW}⚠${NC} $1"; }
fail()    { echo -e "  ${RED}✗${NC} $1"; }
info()    { echo -e "  ${CYAN}→${NC} $1"; }

LOGDIR="/tmp/sdcard-health-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$LOGDIR"
LOGFILE="$LOGDIR/report.log"

log() { echo "$@" | tee -a "$LOGFILE"; }

# ── Require root ────────────────────────────────────────────────────────
if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}This script needs root privileges for low-level disk checks.${NC}"
    echo "Re-running with sudo..."
    exec sudo bash "$0" "$@"
fi

# ── Dependency check ───────────────────────────────────────────────────
check_deps() {
    local missing=()
    for cmd in lsblk blkid badblocks; do
        command -v "$cmd" &>/dev/null || missing+=("$cmd")
    done
    if [[ ${#missing[@]} -gt 0 ]]; then
        fail "Missing required tools: ${missing[*]}"
        exit 1
    fi

    # Optional tools
    if ! command -v f3write &>/dev/null || ! command -v f3read &>/dev/null; then
        warn "f3 not installed — fake-capacity test will be skipped"
        warn "Install with: yay -S f3"
        HAS_F3=false
    else
        HAS_F3=true
    fi

    if ! command -v smartctl &>/dev/null; then
        warn "smartmontools not installed — SMART check will be skipped"
        warn "Install with: sudo pacman -S smartmontools"
        HAS_SMART=false
    else
        HAS_SMART=true
    fi
}

# ── Device selection ────────────────────────────────────────────────────
select_device() {
    if [[ -n "${1:-}" ]]; then
        DEVICE="$1"
    else
        banner "Removable Block Devices"
        echo ""
        # List removable devices (SD cards, USB drives)
        local devs
        devs=$(lsblk -dno NAME,SIZE,MODEL,RM,TRAN | awk '$4 == "1" || $5 == "usb" {print "/dev/"$1, $2, $3}')
        if [[ -z "$devs" ]]; then
            fail "No removable devices found. Is the SD card plugged in?"
            exit 1
        fi
        echo "$devs" | nl -ba
        echo ""
        read -rp "Enter device (e.g. /dev/sdb) or number from list: " choice
        if [[ "$choice" =~ ^[0-9]+$ ]]; then
            DEVICE=$(echo "$devs" | sed -n "${choice}p" | awk '{print $1}')
        else
            DEVICE="$choice"
        fi
    fi

    # Strip partition number to get whole disk
    DEVICE=$(echo "$DEVICE" | sed 's/[0-9]*$//')

    if [[ ! -b "$DEVICE" ]]; then
        fail "$DEVICE is not a valid block device"
        exit 1
    fi

    # Safety: refuse to run on non-removable disks
    local removable
    removable=$(cat "/sys/block/$(basename "$DEVICE")/removable" 2>/dev/null || echo "0")
    local tran
    tran=$(lsblk -dno TRAN "$DEVICE" 2>/dev/null || echo "")
    if [[ "$removable" != "1" && "$tran" != "usb" ]]; then
        fail "$DEVICE does not look like a removable device (removable=$removable, transport=$tran)"
        fail "Refusing to run on what might be your system disk!"
        read -rp "Override? Type YES to continue: " override
        [[ "$override" == "YES" ]] || exit 1
    fi

    ok "Target device: $DEVICE"
}

# ── 1. Device Information ──────────────────────────────────────────────
device_info() {
    banner "Device Information"

    info "lsblk details:"
    lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT,MODEL,SERIAL,TRAN "$DEVICE" 2>/dev/null | tee -a "$LOGFILE"
    echo ""

    info "blkid:"
    blkid "${DEVICE}"* 2>/dev/null | tee -a "$LOGFILE" || true
    echo ""

    # Check dmesg for recent SD card messages
    info "Recent kernel messages for $(basename "$DEVICE"):"
    dmesg | grep -i "$(basename "$DEVICE")\|mmc\|sd card" | tail -10 | tee -a "$LOGFILE" || true
}

# ── 2. Filesystem Check ───────────────────────────────────────────────
filesystem_check() {
    banner "Filesystem Integrity Check"

    local partitions
    partitions=$(lsblk -lnpo NAME,FSTYPE "$DEVICE" | awk 'NR>1 && $2 != "" {print $1, $2}')

    if [[ -z "$partitions" ]]; then
        warn "No partitions with filesystems found on $DEVICE"
        return
    fi

    while IFS=' ' read -r part fstype; do
        info "Checking $part ($fstype)..."

        # Unmount if mounted
        local mnt
        mnt=$(findmnt -n -o TARGET "$part" 2>/dev/null || true)
        if [[ -n "$mnt" ]]; then
            warn "$part is mounted at $mnt — unmounting for check"
            umount "$part" || { fail "Cannot unmount $part. Skipping fsck."; continue; }
        fi

        case "$fstype" in
            ext2|ext3|ext4)
                if e2fsck -n -f "$part" 2>&1 | tee -a "$LOGFILE" | grep -qi "clean"; then
                    ok "$part: filesystem is clean"
                else
                    fail "$part: filesystem has errors!"
                    e2fsck -n -f "$part" 2>&1 | tail -5
                fi
                ;;
            vfat|fat32|fat16)
                if fsck.fat -n "$part" 2>&1 | tee -a "$LOGFILE"; then
                    ok "$part: FAT filesystem check passed"
                else
                    fail "$part: FAT filesystem has errors!"
                fi
                ;;
            exfat)
                if command -v exfatfsck &>/dev/null; then
                    exfatfsck "$part" 2>&1 | tee -a "$LOGFILE"
                elif command -v fsck.exfat &>/dev/null; then
                    fsck.exfat -n "$part" 2>&1 | tee -a "$LOGFILE"
                else
                    warn "No exfat fsck tool found. Install exfatprogs."
                fi
                ;;
            ntfs)
                if command -v ntfsfix &>/dev/null; then
                    ntfsfix -n "$part" 2>&1 | tee -a "$LOGFILE"
                else
                    warn "ntfsfix not available"
                fi
                ;;
            *)
                warn "No fsck handler for $fstype on $part"
                ;;
        esac
    done <<< "$partitions"
}

# ── 3. Bad Blocks Test ─────────────────────────────────────────────────
bad_blocks_test() {
    banner "Bad Blocks Test"

    local size
    size=$(lsblk -bdno SIZE "$DEVICE")
    local size_mb=$((size / 1024 / 1024))

    info "Device size: ${size_mb} MB"

    echo -e "  ${YELLOW}Choose test mode:${NC}"
    echo "    1) ${GREEN}Read-only (fast, non-destructive)${NC} — recommended first pass"
    echo "    2) ${YELLOW}Non-destructive read-write${NC} — thorough, preserves data, slower"
    echo "    3) ${RED}Destructive read-write${NC} — most thorough, ERASES ALL DATA"
    echo "    4) Skip bad blocks test"
    read -rp "  Choice [1]: " bb_choice
    bb_choice=${bb_choice:-1}

    case "$bb_choice" in
        1)
            info "Running read-only bad blocks test..."
            info "(This may take a while for large cards)"
            if badblocks -sv "$DEVICE" 2>&1 | tee "$LOGDIR/badblocks.log" | tail -3; then
                local bad_count
                bad_count=$(grep -c "^" "$LOGDIR/badblocks.log" 2>/dev/null || echo 0)
                # badblocks outputs bad block numbers, one per line, then a summary
                if grep -q "Pass completed, 0 bad blocks found" "$LOGDIR/badblocks.log" 2>/dev/null; then
                    ok "No bad blocks found!"
                else
                    fail "Bad blocks detected! Check $LOGDIR/badblocks.log"
                fi
            fi
            ;;
        2)
            info "Running non-destructive read-write test..."
            warn "This is slow but preserves your data"
            badblocks -nsv "$DEVICE" 2>&1 | tee "$LOGDIR/badblocks.log"
            ;;
        3)
            echo -e "  ${RED}WARNING: This will ERASE ALL DATA on $DEVICE!${NC}"
            read -rp "  Type DESTROY to confirm: " confirm
            if [[ "$confirm" == "DESTROY" ]]; then
                badblocks -wsv "$DEVICE" 2>&1 | tee "$LOGDIR/badblocks.log"
            else
                info "Skipped destructive test"
            fi
            ;;
        4)
            info "Skipping bad blocks test"
            ;;
    esac
}

# ── 4. Fake Capacity Test (f3) ─────────────────────────────────────────
fake_capacity_test() {
    banner "Fake Capacity Test (f3)"

    if [[ "$HAS_F3" != "true" ]]; then
        warn "f3 not installed — skipping"
        warn "This test detects counterfeit SD cards that report false capacity"
        warn "Install: yay -S f3"
        return
    fi

    echo -e "  ${YELLOW}This test writes data to fill the entire card, then reads it back.${NC}"
    echo -e "  ${RED}ALL DATA ON THE CARD WILL BE LOST!${NC}"
    echo -e "  The card must have a filesystem and be mountable."
    read -rp "  Run fake capacity test? [y/N]: " f3_confirm

    if [[ "$f3_confirm" =~ ^[Yy] ]]; then
        # Find or create mount point
        local mountpoint="/mnt/sdcard-test-$$"
        mkdir -p "$mountpoint"

        # Find first partition with a filesystem
        local part
        part=$(lsblk -lnpo NAME,FSTYPE "$DEVICE" | awk 'NR>1 && $2 != "" {print $1; exit}')

        if [[ -z "$part" ]]; then
            fail "No partition with filesystem found. Format the card first."
            rmdir "$mountpoint"
            return
        fi

        # Unmount if mounted elsewhere
        umount "$part" 2>/dev/null || true

        info "Mounting $part at $mountpoint..."
        if ! mount "$part" "$mountpoint"; then
            fail "Cannot mount $part"
            rmdir "$mountpoint"
            return
        fi

        info "Writing test data (this fills the entire card)..."
        f3write "$mountpoint" 2>&1 | tee "$LOGDIR/f3write.log"

        info "Reading back and verifying..."
        f3read "$mountpoint" 2>&1 | tee "$LOGDIR/f3read.log"

        # Parse results
        if grep -q "Data OK" "$LOGDIR/f3read.log"; then
            local data_ok data_lost
            data_ok=$(grep "Data OK" "$LOGDIR/f3read.log" | awk '{print $3, $4}')
            data_lost=$(grep "Data LOST" "$LOGDIR/f3read.log" | awk '{print $3, $4}' || echo "0")
            ok "Verified capacity: $data_ok"
            if [[ "$data_lost" != "0" && -n "$data_lost" ]]; then
                fail "FAKE CARD DETECTED! Lost data: $data_lost"
                fail "This card is likely counterfeit with inflated capacity!"
            else
                ok "Card capacity appears genuine!"
            fi
        fi

        # Cleanup
        umount "$mountpoint" 2>/dev/null || true
        rmdir "$mountpoint" 2>/dev/null || true
    else
        info "Skipping fake capacity test"
    fi
}

# ── 5. SMART Health ────────────────────────────────────────────────────
smart_check() {
    banner "SMART Health Check"

    if [[ "$HAS_SMART" != "true" ]]; then
        warn "smartmontools not installed — skipping"
        warn "Install: sudo pacman -S smartmontools"
        return
    fi

    info "Attempting SMART query (may not work for all SD card readers)..."
    if smartctl -i "$DEVICE" 2>&1 | tee -a "$LOGFILE" | grep -qi "device type"; then
        smartctl -H "$DEVICE" 2>&1 | tee -a "$LOGFILE"
        smartctl -A "$DEVICE" 2>&1 | tee -a "$LOGFILE" || true
    else
        warn "SMART not supported by this device/reader (common for SD card readers)"
    fi
}

# ── 6. Read Speed Test ─────────────────────────────────────────────────
speed_test() {
    banner "Read Speed Test"

    info "Sequential read speed (256MB sample)..."
    # Flush caches
    sync
    echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || true

    local result
    result=$(dd if="$DEVICE" of=/dev/null bs=1M count=256 iflag=direct 2>&1)
    echo "$result" | tee -a "$LOGFILE"

    local speed
    speed=$(echo "$result" | grep -oP '[\d.]+ [MG]B/s' | tail -1)
    if [[ -n "$speed" ]]; then
        ok "Sequential read: $speed"
    fi
}

# ── Summary ─────────────────────────────────────────────────────────────
summary() {
    banner "Summary"
    echo ""
    info "Full log saved to: $LOGDIR/"
    info "Files in log directory:"
    ls -la "$LOGDIR/" | sed 's/^/    /'
    echo ""
    echo -e "${BOLD}What to look for:${NC}"
    echo "  • Bad blocks > 0        → Card has dying sectors, don't trust it"
    echo "  • f3 data lost > 0      → FAKE card, real capacity is less than advertised"
    echo "  • Filesystem errors      → Corruption, may be recoverable with fsck"
    echo "  • Very slow read speed   → Card may be wearing out or is low quality"
    echo "  • SMART errors           → Drive controller reporting problems"
    echo ""
}

# ── Main ────────────────────────────────────────────────────────────────
main() {
    echo -e "${BOLD}${CYAN}"
    echo "  ╔═══════════════════════════════════════╗"
    echo "  ║     SD Card Health Check Tool         ║"
    echo "  ╚═══════════════════════════════════════╝"
    echo -e "${NC}"

    check_deps
    select_device "${1:-}"
    device_info
    filesystem_check
    speed_test
    bad_blocks_test
    fake_capacity_test
    smart_check
    summary
}

main "$@"
