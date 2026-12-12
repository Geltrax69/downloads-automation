# Organise Downloads — no-Shortcuts automatic sorter

Built 2026-11-11 because the Shortcuts app is blocked for computer use on the
Mac (`app_blocked`, retryable=false), so the "Organise Downloads" shortcut +
Folder automation could not be GUI-built. This does the same job with a
launchd folder watcher instead — no Shortcuts, no app to open.

## Files

- `organise-downloads.sh` — the sorter (macOS bash 3.2 compatible).
- `com.geltrax.organise-downloads.plist` — launchd agent: runs the sorter
  whenever anything changes in Downloads, plus a sweep every 5 minutes and
  once at login.

## Sorting (same folders as the 2026-11-11 manual sort)

| Type | Destination |
|---|---|
| Images (jpg, png, heic, gif, webp, …) | `~/Pictures/Sorted Downloads/Images` |
| Documents (pdf, docx, xlsx, txt, …) | `~/Documents/Sorted Downloads/Documents` |
| Videos (mp4, mov, mkv, …) | `~/Movies/Sorted Downloads/Videos` |
| Installers (dmg, pkg, iso) | `~/Downloads/Installers` |
| Archives (zip, rar, 7z, …) | `~/Downloads/Archives` |
| Anything else | `~/Downloads/Other` |

Safety: folders are never moved; hidden files never moved; in-progress
downloads (`.download`, `.crdownload`, `.part`, `.aria2`, `.tmp`) never moved;
a file moves only if its size is stable for 2 seconds; name clashes get
` (2)`, ` (3)`… instead of overwriting. Log:
`~/Library/Logs/organise-downloads.log`.

## Install (needs the user's yes — it writes to the Mac and loads a launch agent)

1. Copy `organise-downloads.sh` to `~/Library/Scripts/organise-downloads.sh`
   on the Mac and make it executable (`chmod +x`).
2. Copy the plist to `~/Library/LaunchAgents/com.geltrax.organise-downloads.plist`.
3. Load it once: `launchctl load ~/Library/LaunchAgents/com.geltrax.organise-downloads.plist`
   (or log out and back in — `RunAtLoad` starts it).
4. Test: download any small image; it should land in
   `Pictures/Sorted Downloads/Images` within seconds (5 min at most).

## Uninstall

`launchctl unload ~/Library/LaunchAgents/com.geltrax.organise-downloads.plist`,
then delete the plist and the script. Already-sorted files stay sorted.

## Verification (done in the VM sandbox, 2026-11-11)

- `bash -n` syntax OK; plist parses with Python `plistlib`.
- Test run with a fake `$HOME`: 11 files of every type sorted correctly,
  including uppercase `.JPG`, extensionless `7011` → Other, `.icns` → Other;
  name clash became `photo (2).JPG` without overwriting; folders
  (`Code_Data`, `Documents_Academic`), `.hidden`, and `half.crdownload`
  untouched; filenames with spaces handled.
- Not yet verified on the Mac itself: the plist paths use
  `/Users/lalitsingh` (from the Unity project path in memory) — confirm the
  home folder name before loading.
