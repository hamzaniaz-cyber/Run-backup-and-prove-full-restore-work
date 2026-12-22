#!/usr/bin/env bash
# ONLY if you do not already have a SunGrid database from Task 2. Never overwrites.
source "$(dirname "$0")/common.sh"
[[ ! -e "$DB_PATH" ]] || die "database already exists: $DB_PATH"
mkdir -p "$(dirname "$DB_PATH")"
sqlite3 "$DB_PATH" <<'SQL'
CREATE TABLE sites(id INTEGER PRIMARY KEY, name TEXT NOT NULL, capacity_kw REAL);
CREATE TABLE readings(id INTEGER PRIMARY KEY, site_id INTEGER REFERENCES sites(id), taken_at TEXT, output_kw REAL);
INSERT INTO sites(name,capacity_kw) VALUES ('Sample Site A',50),('Sample Site B',75),('Sample Site C',120);
WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<300)
INSERT INTO readings(site_id,taken_at,output_kw)
SELECT 1+i%3, datetime('2026-12-01', '+'||i||' hours'), (i*7)%50 FROM n;
SQL
echo "Sample (made-up) database created: $DB_PATH"
