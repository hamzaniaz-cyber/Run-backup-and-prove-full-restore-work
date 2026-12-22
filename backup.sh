#!/usr/bin/env bash
# Copy the database, compress it, hash it, send it to the second location, log it.
source "$(dirname "$0")/common.sh"

[[ -f "$DB_PATH" ]] || die "database file is missing: $DB_PATH (nothing was backed up)"
[[ "$(sqlite3 "$DB_PATH" 'PRAGMA integrity_check;')" == "ok" ]] || die "integrity check failed: $DB_PATH"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
STAMP="$(date '+%Y%m%d-%H%M%S')"
ARCHIVE="sungrid-$STAMP.tar.gz"

# Flush any write-ahead log, then copy while holding a write lock,
# so the copy is consistent and byte-identical to the live file.
sqlite3 "$DB_PATH" 'PRAGMA wal_checkpoint(TRUNCATE);' >/dev/null
sqlite3 "$DB_PATH" "BEGIN IMMEDIATE;" ".shell cp '$DB_PATH' '$WORK/sungrid.db'" "ROLLBACK;"
[[ -s "$WORK/sungrid.db" ]] || die "copy of database failed"
[[ ! -s "$DB_PATH-wal" ]] || die "database is being written to; stop the application and retry"

DB_HASH="$(file_hash "$WORK/sungrid.db")"
[[ "$DB_HASH" == "$(file_hash "$DB_PATH")" ]] || die "copy does not match live database"
echo "$DB_HASH  sungrid.db" > "$WORK/sungrid.db.sha256"
row_counts "$WORK/sungrid.db" > "$WORK/rowcounts.txt"

tar -czf "$WORK/$ARCHIVE" -C "$WORK" sungrid.db sungrid.db.sha256 rowcounts.txt
(cd "$WORK" && sha256sum "$ARCHIVE" > "$ARCHIVE.sha256")

on_dest "mkdir -p '$DEST_DIR'" || die "cannot reach backup destination: $BACKUP_DEST"
on_dest "test ! -e '$DEST_DIR/$ARCHIVE'" || die "$ARCHIVE already exists, wait one second and retry"
send "$WORK/$ARCHIVE" "$WORK/$ARCHIVE.sha256" || die "copy to $BACKUP_DEST failed"
on_dest "cd '$DEST_DIR' && sha256sum -c --quiet '$ARCHIVE.sha256'" || die "hash mismatch after copy: $ARCHIVE"

ARCHIVE_HASH="$(awk '{print $1}' "$WORK/$ARCHIVE.sha256")"
log "OK archive=$ARCHIVE archive_sha256=$ARCHIVE_HASH db_sha256=$DB_HASH"
echo "Backup OK: $ARCHIVE"
echo "Archive SHA-256:  $ARCHIVE_HASH"
echo "Database SHA-256: $DB_HASH"
