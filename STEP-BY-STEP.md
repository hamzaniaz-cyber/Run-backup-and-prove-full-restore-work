# What to do (in order)

"Field server" = the VM holding the database. "Lab machine" = the other VM (stores backups).
Replace `labuser`, `fielduser` and the IPs with your own (`whoami`, `ip a`).

## 1. Check tools (both VMs)
    which sqlite3 tar gzip sha256sum ssh scp
    systemctl status ssh        # lab machine needs the SSH server
If something is missing: power off the VM, add a temporary NAT adapter, run
`sudo apt update && sudo apt install sqlite3 openssh-server`, power off, REMOVE
the NAT adapter, and confirm the field server has no internet again.

## 2. Copy the folder into the field server
From Windows PowerShell, in the folder where you unzipped it:

    scp -r sungrid-task3 fielduser@FIELD_IP:~/
(Needs the SSH server on the field server too.)

## 3. Set up key login (on the field server)
    ssh-keygen -t ed25519          # press Enter at each question
    ssh-copy-id labuser@LAB_IP
    ssh labuser@LAB_IP hostname    # must work without a password

## 4. Configure
    cd ~/sungrid-task3
    nano config.env                # set DB_PATH and BACKUP_DEST
If you have no database from Task 2: `bash scripts/make-sample-db.sh`

## 5. Run the test (it runs the backup twice for you)
    bash scripts/restore-test.sh   # type YES
The last line must say `PASS`. Check: `cat restore-test.log` and `cat backup.log`.

## 6. Bring the logs back to Windows (PowerShell)
    scp fielduser@FIELD_IP:~/sungrid-task3/restore-test.log sungrid-task3\
    scp fielduser@FIELD_IP:~/sungrid-task3/backup.log sungrid-task3\
    scp fielduser@FIELD_IP:~/sungrid-task3/config.env sungrid-task3\

## 7. Commit and push (create an empty GitHub repo first)
    cd sungrid-task3
    git init
    git add .
    git commit -m "Task 3: backup script and restore proof"
    git branch -M main
    git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
    git push -u origin main
If you keep all tasks in one repo, copy this folder into it instead and commit there.

## Mentor checklist
- [ ] backup.log has two dated OK lines with archive name and hash
- [ ] restore-test.log shows delete, restore, matching counts and hash, PASS
- [ ] Step 8 in the log shows the missing-database error
- [ ] restore-test.log is committed and visible on GitHub
