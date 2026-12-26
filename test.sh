#!/usr/bin/env bash
# Runs claude-keep against the fixture folders in this repo (copied to a temp dir).
HERE="$(cd "$(dirname "$0")" && pwd)"
KEEP_BIN="$HERE/claude-keep"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
PASS=0; FAIL=0

ok()   { PASS=$((PASS + 1)); echo "ok   - $1"; }
bad()  { FAIL=$((FAIL + 1)); echo "FAIL - $1"; }
has()  { case "$2" in *"$3"*) ok "$1" ;; *) bad "$1 (wanted: $3, got: $2)" ;; esac; }
hasnt(){ case "$2" in *"$3"*) bad "$1 (should not contain: $3, got: $2)" ;; *) ok "$1" ;; esac; }
run()  { bash "$KEEP_BIN" "$@" 2>&1; }

A=11111111-aaaa-4bbb-8ccc-000000000001
B=22222222-aaaa-4bbb-8ccc-000000000002
C=33333333-aaaa-4bbb-8ccc-000000000003

cp -R "$HERE/fixtures/claude" "$T/claude"
export CLAUDE_DIR="$T/claude"
export KEEP_DIR="$T/keep"

# 1. first backup copies all three, warns about the broken one but still copies it
out="$(run backup)"
has "first backup copies 3 new files" "$out" "3 new"
has "broken jsonl is flagged" "$out" "does not start with {"
[ -f "$KEEP_DIR/projects/-Users-you-app/$C.jsonl" ] && ok "broken jsonl is still copied" || bad "broken jsonl not copied"

# 2. second backup changes nothing
out="$(run backup)"
has "second backup sees 3 unchanged" "$out" "3 unchanged"

# 3. backup never deletes: remove a session from the source, run again
rm "$CLAUDE_DIR/projects/-Users-you-site/$B.jsonl"
run backup >/dev/null
[ -f "$KEEP_DIR/projects/-Users-you-site/$B.jsonl" ] && ok "deleted source session stays in backup" || bad "backup lost a session"

# 4. a shorter (cut off) source never replaces a bigger backup copy
printf '{"x"' > "$CLAUDE_DIR/projects/-Users-you-app/$A.jsonl"
touch "$CLAUDE_DIR/projects/-Users-you-app/$A.jsonl"
out="$(run backup)"
has "cut-off source is not copied over" "$out" "1 kept"
lines="$(wc -l < "$KEEP_DIR/projects/-Users-you-app/$A.jsonl" | tr -d ' ')"
[ "$lines" = "2" ] && ok "backup copy still has both lines" || bad "backup copy was damaged ($lines lines)"

# 5. list shows the ids
out="$(run list)"
has "list shows session id" "$out" "$B"
has "list shows the total" "$out" "3 sessions"

# 6. restore: works for a missing file, refuses to overwrite, --force overwrites
out="$(run restore 22222222)"
has "restore by id prefix" "$out" "restored"
[ -f "$CLAUDE_DIR/projects/-Users-you-site/$B.jsonl" ] && ok "restored file is back in place" || bad "restored file missing"
out="$(run restore "$B")"; rc=$?
has "restore refuses to overwrite" "$out" "not overwriting"
out="$(run restore "$A" --force)"
has "restore --force overwrites" "$out" "restored"
lines="$(wc -l < "$CLAUDE_DIR/projects/-Users-you-app/$A.jsonl" | tr -d ' ')"
[ "$lines" = "2" ] && ok "forced restore brought back the whole file" || bad "forced restore wrong ($lines lines)"
out="$(run restore nosuchid)"
has "restore of unknown id fails with a message" "$out" "no backed up session"

# 7. missing sessions folder: clear error, non-zero exit, nothing created
CLAUDE_DIR="$T/nope" KEEP_DIR="$T/keep2" bash "$KEEP_BIN" backup >"$T/out" 2>&1; rc=$?
[ "$rc" -ne 0 ] && ok "missing folder exits non-zero" || bad "missing folder exit code was 0"
has "missing folder message" "$(cat "$T/out")" "no sessions folder"
[ ! -e "$T/keep2" ] && ok "missing folder creates nothing" || bad "missing folder created a backup folder"

# 8. status reads cleanupPeriodDays with plain grep
for case_ in settings-30 settings-90 settings-broken; do
  mkdir -p "$T/s-$case_"; cp -R "$HERE/fixtures/claude/projects" "$T/s-$case_/projects"
  cp "$HERE/fixtures/$case_/settings.json" "$T/s-$case_/settings.json"
done
out="$(CLAUDE_DIR="$T/s-settings-30" run status)"
has "status warns at 30 days" "$out" "WARNING: cleanupPeriodDays is 30"
out="$(CLAUDE_DIR="$T/s-settings-90" run status)"
has "status is ok at 90 days" "$out" "ok: cleanupPeriodDays is 90"
out="$(CLAUDE_DIR="$T/s-settings-broken" run status)"
has "status warns on broken settings.json" "$out" "looks broken"
mkdir -p "$T/s-none"; cp -R "$HERE/fixtures/claude/projects" "$T/s-none/projects"
out="$(CLAUDE_DIR="$T/s-none" KEEP_DIR="$T/emptykeep" run status)"
has "status warns when settings.json is missing" "$out" "default (30 days)"
has "status counts sessions not backed up" "$out" "3 not backed up"

# 9. install-mac only prints
before="$(find "$T" -type f | wc -l | tr -d ' ')"
out="$(run install-mac)"
after="$(find "$T" -type f | wc -l | tr -d ' ')"
has "install-mac prints a plist" "$out" "<key>StartCalendarInterval</key>"
has "plist runs backup" "$out" "<string>backup</string>"
[ "$before" = "$after" ] && ok "install-mac writes no files" || bad "install-mac wrote files"

echo
if [ "$FAIL" -ne 0 ]; then echo "$FAIL FAILED"; exit 1; fi
echo "TESTS PASSED: $PASS"
