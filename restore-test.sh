#!/usr/bin/env bash
# Full proof: backup twice, delete the live DB, restore, compare. Saves restore-test.log
source "$(dirname "$0")/common.sh"
S="$PROJECT_DIR/scripts"
[[ -f "$DB_PATH" ]] || die "database file is missing: $DB_PATH"

echo "This will DELETE $DB_PATH and restore it from backup."
read -r -p "Type YES to continue: " answer
[[ "$answer" == "YES" ]] || { echo "Cancelled."; exit 1; }

run_test() {
  step() { echo; echo "===== $* ====="; }
  echo "SunGrid restore test - $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "Host: $(hostname)   Live DB: $DB_PATH   Backups: $BACKUP_DEST"

  step "1. Backup run 1";  bash "$S/backup.sh"
  sleep 2
  step "2. Backup run 2";  bash "$S/backup.sh"
  step "3. Archives at second location"; on_dest "ls -l '$DEST_DIR'"
  step "4. Backup log entries"; tail -n 2 "$LOG_FILE"

  step "5. Before delete: row counts and hash"
  local before_counts before_hash after_counts after_hash
  before_counts="$(row_counts "$DB_PATH")"; before_hash="$(file_hash "$DB_PATH")"
  echo "$before_counts"; echo "SHA-256: $before_hash"

  step "6. Verify newest archive before deleting anything"
  bash "$S/restore.sh" --verify-only

  step "7. DELETE live database"
  ls -l "$DB_PATH"
  rm -f "$DB_PATH" "$DB_PATH-wal" "$DB_PATH-shm"
  ls -l "$DB_PATH" 2>&1 || echo "Confirmed: live database is gone"

  step "8. Backup script with the database missing (must fail clearly)"
  if bash "$S/backup.sh"; then echo "FAIL: backup should not succeed"; return 1
  else echo "Exit code $? - correct"; fi

  step "9. Restore from newest archive"
  bash "$S/restore.sh"

  step "10. After restore: row counts and hash"
  after_counts="$(row_counts "$DB_PATH")"; after_hash="$(file_hash "$DB_PATH")"
  echo "$after_counts"; echo "SHA-256: $after_hash"

  step "RESULT"
  echo "Hash before: $before_hash"
  echo "Hash after:  $after_hash"
  if [[ "$before_counts" == "$after_counts" && "$before_hash" == "$after_hash" ]]; then
    echo "PASS: row counts and SHA-256 match"
  else
    echo "FAIL: mismatch"; return 1
  fi
}

run_test 2>&1 | tee "$PROJECT_DIR/restore-test.log"
