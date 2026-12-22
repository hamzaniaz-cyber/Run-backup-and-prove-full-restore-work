# SunGrid Solar: Backup and Restore Proof (Task 3)

Backs up the SQLite database on the field server to a second lab location,
then proves it can be fully restored after deletion.

## Files
| File | Purpose |
|---|---|
| `config.env` | Database path, backup destination, log file |
| `scripts/backup.sh` | Copy, compress (tar + gzip), SHA-256, send, dated log line |
| `scripts/restore.sh` | Verify and restore the newest archive |
| `scripts/restore-test.sh` | Full test, writes `restore-test.log` |
| `scripts/make-sample-db.sh` | Made-up data, only if no database exists |
| `backup.log` | One dated line per backup, restore or error (created on run) |
| `restore-test.log` | Output of the restore test (created on run) |

## Requirements
`bash`, `sqlite3`, `tar`, `gzip`, `sha256sum`; `ssh`/`scp` with key login for a remote destination.

## Usage
    nano config.env
    bash scripts/backup.sh
    bash scripts/restore-test.sh    # deletes and restores the live database

## How it is verified
1. The database passes `PRAGMA integrity_check` before backup.
2. The file is copied under a write lock, so it matches the live file byte for byte.
3. The archive hash is checked again after it reaches the second location.
4. Restore checks the archive hash, database hash and integrity before replacing anything.
5. The test compares per-table row counts and SHA-256 before deletion and after restore.

## Error handling
Missing database, missing tool, unreachable destination or hash mismatch stops
the script with an `ERROR:` message, a non-zero exit code and a log line.

## Limitations
Archives are not encrypted, there is no retention/rotation or scheduling, and a
backup machine reachable over SSH from the field server could also be hit by ransomware.
