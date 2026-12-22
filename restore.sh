#!/usr/bin/env bash
# Restore the newest backup.  --verify-only checks it without touching the live file.
source "$(dirname "$0")/common.sh"

NEWEST="$(on_dest "ls -1 '$DEST_DIR' 2>/dev/null" | grep -E '^sungrid-[0-9]{8}-[0-9]{6}\.tar\.gz$' | sort | tail -n 1 || true)"
[[ -n "$NEWEST" ]] || die "no backup archive found in $BACKUP_DEST"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
fetch "$NEWEST" "$WORK" || die "could not fetch $NEWEST"
fetch "$NEWEST.sha256" "$WORK" || die "could not fetch hash file for $NEWEST"

(cd "$WORK" && sha256sum -c "$NEWEST.sha256") || die "archive hash does not match, not restoring"
tar -xzf "$WORK/$NEWEST" -C "$WORK"
(cd "$WORK" && sha256sum -c sungrid.db.sha256) || die "database hash does not match, not restoring"
[[ "$(sqlite3 "$WORK/sungrid.db" 'PRAGMA integrity_check;')" == "ok" ]] || die "restored database is corrupt"

if [[ "${1:-}" == "--verify-only" ]]; then
  echo "Verified: $NEWEST is safe to restore"
  exit 0
fi

mkdir -p "$(dirname "$DB_PATH")"
rm -f "$DB_PATH-wal" "$DB_PATH-shm" "$DB_PATH-journal"
cp "$WORK/sungrid.db" "$DB_PATH"
log "RESTORED archive=$NEWEST db_sha256=$(file_hash "$DB_PATH")"
echo "Restored $NEWEST to $DB_PATH"
