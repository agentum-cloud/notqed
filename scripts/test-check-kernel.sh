#!/bin/sh
# Tests scripts/check-kernel without Lean: a stub `lake` on PATH records each replay, and fails one for a module whose
# name ends in `Bad`. Fails if check-kernel passes a run that checked nothing, or skips a module it should replay.
set -e
script=$(cd "$(dirname "$0")" && pwd)/check-kernel
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/p"
cat > "$tmp/bin/lake" <<'STUB'
#!/bin/sh
echo "$3" >> "$LAKE_LOG"
case $3 in *Bad) exit 1 ;; esac
STUB
chmod +x "$tmp/bin/lake"
PATH="$tmp/bin:$PATH"; LAKE_LOG="$tmp/log"; export PATH LAKE_LOG
cd "$tmp/p"
git init -q .
mkdir Lib Empty; echo x > Lib/A.lean; echo x > Lib/B.lean; echo x > Empty/notes.txt
git add . && git -c user.name=t -c user.email=t@example.invalid commit -qm init

fail() { echo "FAIL: $*"; exit 1; }
# run <expected exit> <args>...: runs check-kernel, output in $tmp/out, replayed modules in $tmp/log
run() {
  want=$1; shift; : > "$LAKE_LOG"
  set +e; "$script" "$@" > "$tmp/out" 2>&1; got=$?; set -e
  [ "$got" -eq "$want" ] || { cat "$tmp/out"; fail "check-kernel $* exited $got, want $want"; }
}
replayed() { sort "$LAKE_LOG" | tr '\n' ' '; }

run 2 HEAD NoSuchDir;   grep -q 'not a directory: NoSuchDir' "$tmp/out" || fail "missing dir not named (diff)"
run 2 all NoSuchDir;    grep -q 'not a directory: NoSuchDir' "$tmp/out" || fail "missing dir not named (all)"
run 2 HEAD Lib Lib/A.lean;                                                  # a file is not a directory
run 1 all Empty;        grep -q 'no module found under Empty' "$tmp/out" || fail "all with no module not refused"
run 1 HEAD Empty;       grep -q 'no module found under Empty' "$tmp/out" || fail "diff on a dir with no module not refused"
run 1 HEAD Lib Empty;   grep -q 'no module found under Empty' "$tmp/out" || fail "second dir with no module not refused"
run 0 HEAD Lib
grep -q 'no module under Lib changed since HEAD' "$tmp/out" || fail "empty diff not said plainly"
! grep -q 'modules replayed' "$tmp/out" || fail "empty diff reported as replayed"
[ ! -s "$LAKE_LOG" ] || fail "empty diff replayed something"
run 2 nosuchref Lib
echo y >> Lib/A.lean; echo x > Lib/C.lean
run 0 HEAD Lib;         [ "$(replayed)" = "Lib.A Lib.C " ] || fail "diff replayed: $(replayed)"
grep -q '2 modules replayed' "$tmp/out" || fail "diff count"
run 0 all Lib;          [ "$(replayed)" = "Lib.A Lib.B Lib.C " ] || fail "all replayed: $(replayed)"
echo x > Lib/Bad.lean
run 1 HEAD Lib;         grep -q 'Lib.Bad failed the replay' "$tmp/out" || fail "failed replay not named"
# A Lake project in a subdirectory of its git repo: git diff must list paths from there, as ls-files does.
mkdir -p sub/Lib; echo x > sub/Lib/D.lean
git add sub && git -c user.name=t -c user.email=t@example.invalid commit -qm sub
echo y >> sub/Lib/D.lean
cd sub; run 0 HEAD Lib
[ "$(replayed)" = "Lib.D " ] || fail "subdirectory project replayed: $(replayed)"
# From there, a dir above the project or an absolute one is refused: --relative would list nothing for it.
git add -A .. && git -c user.name=t -c user.email=t@example.invalid commit -qm all
run 2 HEAD ../Lib;      grep -q 'not a path inside the project: ../Lib' "$tmp/out" || fail "../ dir not refused"
up=$(cd .. && pwd)
run 2 HEAD "$up/Lib";   grep -q "not a path inside the project: $up/Lib" "$tmp/out" || fail "absolute dir not refused"
cd ..
echo "ok: check-kernel refuses a dir outside the project, missing or with no module, says when a diff changes nothing, replays the rest"
