#!/usr/bin/env bash
# Shared settings and helpers. Sourced by the other scripts.
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "${CONFIG_FILE:-$PROJECT_DIR/config.env}"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG_FILE"; }
die() { echo "ERROR: $*" >&2; log "ERROR $*"; exit 1; }

for tool in sqlite3 tar gzip sha256sum; do
  command -v "$tool" >/dev/null || die "required tool not installed: $tool"
done

# Is the destination another machine (user@host:/path) or a local folder?
if [[ "$BACKUP_DEST" == *:* ]]; then
  REMOTE_HOST="${BACKUP_DEST%%:*}"; DEST_DIR="${BACKUP_DEST#*:}"
else
  REMOTE_HOST=""; DEST_DIR="$BACKUP_DEST"
fi

on_dest() { if [[ -n "$REMOTE_HOST" ]]; then ssh "$REMOTE_HOST" "$1"; else bash -c "$1"; fi; }
send() { if [[ -n "$REMOTE_HOST" ]]; then scp -q "$@" "$BACKUP_DEST/"; else cp "$@" "$DEST_DIR/"; fi; }
fetch() { if [[ -n "$REMOTE_HOST" ]]; then scp -q "$REMOTE_HOST:$DEST_DIR/$1" "$2/"; else cp "$DEST_DIR/$1" "$2/"; fi; }
file_hash() { sha256sum "$1" | awk '{print $1}'; }

# One "table=rows" line per table
row_counts() {
  local t
  sqlite3 "$1" "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name;" |
  while IFS= read -r t; do
    echo "$t=$(sqlite3 "$1" "SELECT COUNT(*) FROM \"$t\";")"
  done
}
