# Submission note: Task 3

(Submit only after your own restore test shows PASS. Edit anything that differs.)

I wrote a Bash script that copies the SunGrid database on the field server,
compresses it with tar and gzip, records SHA-256 hashes, sends it to the lab
machine and writes a dated log line. I ran it twice, deleted the live database
and restored it from the newest archive. Row counts and the database hash before
and after matched, as shown in restore-test.log.

Why: a backup is only useful if it can be restored. The hashes show the file was
not changed, the row counts show the data is there, and the script stops with a
clear error if the database is missing, so an empty backup is never recorded as good.
