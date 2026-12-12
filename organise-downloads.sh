#!/bin/bash
# Organise Downloads — automatic sorter, no Shortcuts needed.
#
# Runs from a launchd agent (com.geltrax.organise-downloads.plist) that
# watches ~/Downloads and also sweeps every 5 minutes. Every loose file in
# Downloads is moved by extension into the same folders the manual sort
# used on 2026-11-11:
#   Images     -> ~/Pictures/Sorted Downloads/Images
#   Documents  -> ~/Documents/Sorted Downloads/Documents
#   Videos     -> ~/Movies/Sorted Downloads/Videos
#   Installers -> ~/Downloads/Installers
#   Archives   -> ~/Downloads/Archives
#   Other      -> ~/Downloads/Other
#
# Safety rules:
#   - Folders are never moved (Code_Data, Documents_Academic, etc. stay put).
#   - Hidden files (starting with .) are never moved.
#   - In-progress downloads (.download, .crdownload, .part, .aria2, .tmp)
#     are never moved.
#   - A file is moved only if its size is unchanged across a 2-second check,
#     so a download still in progress is left alone for the next run.
#   - Never overwrites: if the destination name exists, " (2)", " (3)"...
#     is added before the extension.
#   - Writes one line per move to ~/Library/Logs/organise-downloads.log
#
# Written for macOS bash 3.2 (no bash 4+ features) and tested on Linux bash.
# To uninstall: launchctl unload ~/Library/LaunchAgents/com.geltrax.organise-downloads.plist
# and delete the plist and this script. Sorting already done is not undone.

DOWNLOADS="$HOME/Downloads"
IMG_DIR="$HOME/Pictures/Sorted Downloads/Images"
DOC_DIR="$HOME/Documents/Sorted Downloads/Documents"
VID_DIR="$HOME/Movies/Sorted Downloads/Videos"
INS_DIR="$HOME/Downloads/Installers"
ARC_DIR="$HOME/Downloads/Archives"
OTH_DIR="$HOME/Downloads/Other"
LOG_FILE="$HOME/Library/Logs/organise-downloads.log"

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG_FILE" 2>/dev/null || true
}

# Lower-case extension of a filename (empty when there is none).
extension_of() {
    local name="$1"
    case "$name" in
        *.*) printf '%s' "${name##*.}" | tr '[:upper:]' '[:lower:]' ;;
        *)   printf '' ;;
    esac
}

# Destination folder for an extension. Prints the folder path.
dest_for_ext() {
    case "$1" in
        jpg|jpeg|png|heic|heif|gif|webp|tiff|tif|bmp|svg|raw) printf '%s' "$IMG_DIR" ;;
        pdf|doc|docx|xls|xlsx|ppt|pptx|txt|rtf|csv|pages|numbers|key) printf '%s' "$DOC_DIR" ;;
        mp4|mov|mkv|m4v|avi|webm) printf '%s' "$VID_DIR" ;;
        dmg|pkg|iso) printf '%s' "$INS_DIR" ;;
        zip|rar|7z|tar|gz|bz2|xz) printf '%s' "$ARC_DIR" ;;
        *) printf '%s' "$OTH_DIR" ;;
    esac
}

# Move one file, adding " (n)" before the extension on a name clash.
move_file() {
    local src="$1" dest_dir="$2"
    local name base ext target n
    name="$(basename "$src")"
    mkdir -p "$dest_dir" || return 1
    case "$name" in
        *.*) base="${name%.*}"; ext=".${name##*.}" ;;
        *)   base="$name"; ext="" ;;
    esac
    target="$dest_dir/$name"
    n=2
    while [ -e "$target" ]; do
        target="$dest_dir/$base ($n)$ext"
        n=$((n + 1))
    done
    if mv -n "$src" "$target"; then
        log "moved: $name -> $target"
    else
        log "FAILED to move: $src"
    fi
}

main() {
    [ -d "$DOWNLOADS" ] || exit 0
    mkdir -p "$IMG_DIR" "$DOC_DIR" "$VID_DIR" "$INS_DIR" "$ARC_DIR" "$OTH_DIR" 2>/dev/null
    mkdir -p "$(dirname "$LOG_FILE")" 2>/dev/null

    shopt -s nullglob
    for f in "$DOWNLOADS"/*; do
        [ -f "$f" ] || continue            # folders and links are left alone
        name="$(basename "$f")"
        case "$name" in
            .*) continue ;;                  # hidden files left alone
        esac
        ext="$(extension_of "$name")"
        case "$ext" in
            download|crdownload|part|aria2|tmp) continue ;;  # still downloading
        esac
        # Only move a file whose size is stable across 2 seconds, so an
        # in-progress download is skipped until a later run.
        size1="$(wc -c < "$f" 2>/dev/null)"
        sleep 2
        size2="$(wc -c < "$f" 2>/dev/null)"
        [ "$size1" = "$size2" ] || continue
        move_file "$f" "$(dest_for_ext "$ext")"
    done
}

main
