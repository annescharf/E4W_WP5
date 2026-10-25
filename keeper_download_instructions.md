# Downloading a large folder from Keeper (keeper.mpdl.mpg.de) with rclone

Date: 2026-10-15
Case: a folder in my own Keeper library, about 5000 files of about 20 MB each (about 100 GB).

Keeper runs on Seafile 12 (Pro). Its WebDAV address returns 404, so use rclone's Seafile backend: a single program, no admin rights, resumable, parallel transfers.

**Run everything in your own terminal, not through the assistant (`!`), so the Keeper login stays in your account.**

## Disk space

On 2026-10-15 the disk had 182 GB free (90 % full). 100 GB fits, but only about 80 GB would remain. Check the folder size with `rclone size` (step 3) before downloading.

## 1. Install rclone (no admin rights needed)

```bash
cd ~ && curl -O https://downloads.rclone.org/rclone-current-linux-amd64.zip
unzip rclone-current-linux-amd64.zip
mkdir -p ~/bin && cp rclone-*-linux-amd64/rclone ~/bin/ && export PATH=~/bin:$PATH
```

## 2. Connect rclone to Keeper (once)

```bash
rclone config
#  n          (new remote)
#  name:      keeper
#  storage:   seafile
#  url:       https://keeper.mpdl.mpg.de
#  user:      your Keeper login e-mail
#  pass:      your Keeper password (saved scrambled in ~/.config/rclone/rclone.conf)
#  2fa:       only if you use two-factor login
#  library:   leave empty (gives access to all libraries)
```

If you log in to Keeper through MPG single sign-on and the password doesn't work, use an API token instead (rclone's advanced option `auth_token`).

## 3. Check the folder

```bash
rclone lsd keeper:                          # list your libraries
rclone size "keeper:<Library>/<Folder>"     # should show ~5000 files, ~100 GB
```

## 4. Download in the background

```bash
nohup rclone copy "keeper:E4Warning/WP5/Birds/DATA/Habitat_suitability_for_bird_species_across_Eu" /srv/aiwork/e4w/keeper_HSM\
  --transfers 4 --checkers 8 --retries 10 --low-level-retries 20 \
  --stats 1m --log-file ~/keeper_download.log --log-level INFO &
tail -f ~/keeper_download.log               # follow progress
```

- `nohup` keeps the download running after you log out; `tmux` or `screen` also work.
- If it stops: run the same command again. rclone skips files that are already complete.

## 5. Verify

```bash
rclone check "keeper:E4Warning/WP5/Birds/DATA/Habitat_suitability_for_bird_species_across_Eu" /srv/aiwork/e4w/keeper_HSM\
```

## Alternative

The Keeper/Seafile command-line client (`seaf-cli`, package `seafile-cli`) syncs whole libraries too, but it needs a system package install, and this account has no admin rights. rclone is the simpler route here.

## Sources

- [rclone Seafile backend](https://rclone.org/seafile/)
- [seaf-cli man page](https://www.mankier.com/1/seaf-cli)
- [seafile-cli package (Debian)](https://packages-pkgmirror-csail.debian.org/sid/seafile-cli)
- [seadu – Seafile downloader/uploader (PyPI)](https://pypi.org/project/seadu/)
