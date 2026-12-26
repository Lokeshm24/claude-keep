# claude-keep

Claude Code removes old sessions after 30 days. Your history goes with them.

Back up Claude Code session transcripts (jsonl) before the 30 day cleanup. One bash file, no pip or git.

![claude-keep test run: backup never deletes, broken settings.json is caught](demo.png)

Claude Code keeps every session as a `.jsonl` file under `~/.claude/projects/`, and removes old ones after `cleanupPeriodDays` (30 by default, set in `~/.claude/settings.json`). `claude-keep` copies them somewhere safe first.

## Quick start (3 commands)

```bash
curl -O https://raw.githubusercontent.com/Lokeshm24/claude-keep/main/claude-keep && chmod +x claude-keep
./claude-keep backup      # copies new sessions to ~/claude-keep-backup
./claude-keep status      # warns if cleanupPeriodDays is the default or settings.json is broken
```

Run it again any time, it only copies what is new. To run it every day on a Mac:

```bash
./claude-keep install-mac > ~/Library/LaunchAgents/local.claude-keep.plist
launchctl load ~/Library/LaunchAgents/local.claude-keep.plist
```

`install-mac` only prints the plist. You load it yourself.

## Commands

| Command | What it does |
| --- | --- |
| `backup [--to DIR]` | Copies every session `.jsonl` with `cp -p`. Never deletes anything. |
| `list [--to DIR]` | Shows the id, date, size and project of each backed up session. |
| `restore ID [--force]` | Puts a session back in `~/.claude/projects/`. ID can be a unique start of the id. Refuses to overwrite unless `--force`. |
| `status` | Reads `cleanupPeriodDays` from `settings.json` with plain grep. Warns if it is not set (default 30), is 30 or less, or the file looks broken. Counts sessions not backed up yet. |
| `install-mac` | Prints a launchd plist that runs `backup` daily at 12:00. |

Set `CLAUDE_DIR` (default `~/.claude`) or `KEEP_DIR` (default `~/claude-keep-backup`) if yours are elsewhere.

## Rules it follows

- It never deletes a file, in the source or in the backup.
- If your backup copy is newer or bigger than the source (for example a cut-off transcript), the backup copy stays.
- A file that does not start with `{` is copied anyway and a warning is printed. A missing sessions folder is a clear error, not a crash.

## Real output

```
ok   - deleted source session stays in backup
ok   - cut-off source is not copied over
ok   - restore refuses to overwrite
ok   - missing folder exits non-zero
ok   - status warns at 30 days
ok   - status is ok at 90 days
ok   - status warns on broken settings.json
ok   - status warns when settings.json is missing
ok   - install-mac writes no files

TESTS PASSED: 26
```

These are lines picked from a `test.sh` run (26 checks in all). It runs the script against fixture folders in this repo, including a broken jsonl and a missing folder: `bash test.sh`

## Other tools

These do more than this script, and some may suit you better. They need Python (pip), and one needs git:

- [claude-session-backup](https://pypi.org/project/claude-session-backup/) by DazzleML: git-backed backups with a timeline, restore and a TTL setting.
- [claude-history-backup](https://pypi.org/project/claude-history-backup/): syncs and zips your history.
- [cc-janitor](https://pypi.org/project/cc-janitor/): a cleanup tool, not a backup.

`claude-keep` is the small option: one file you copy, nothing to install, a schedule for Mac, and a check of the cleanup setting.

## Where the idea comes from

These anthropics/claude-code issues are the reports behind this tool, credited by number. No code was copied from any of them:

- [#62272](https://github.com/anthropics/claude-code/issues/62272)- [#62250](https://github.com/anthropics/claude-code/issues/62250)
- [#41458](https://github.com/anthropics/claude-code/issues/41458)
- [#90866](https://github.com/anthropics/claude-code/issues/90866)
- [#83019](https://github.com/anthropics/claude-code/issues/83019)

## Limits

- It copies `.jsonl` files only, and the backup is not encrypted. Transcripts can contain secrets, so keep the backup folder private.
- `status` reads `cleanupPeriodDays` with grep, so a setting spread over odd formatting may be missed.
- It is plain bash 3.2 style code, tested only in a plain bash test box. Check `./claude-keep status` on your own Mac before you trust the schedule.

## License

MIT. See LICENSE.
