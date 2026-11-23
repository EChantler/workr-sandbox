#!/usr/bin/env bash
# Merge one PR the way CLAUDE.md "Merging and deploying" says, so the merge session only reviews and decides:
# fetch, rebase the PR branch onto origin/main, bump the version once, push, wait for GitHub, merge.
#
#   scripts/merge.sh <pr> [--rebase] [--dry-run] [--tested]     also: make merge PR=<n> [ARGS=--rebase|--dry-run]
#   scripts/merge.sh <pr> <pr>... [--rebase] [--dry-run] [--tested]    a batch, in the order given (make merge PR="<n> <n>")
#
# It works in a scratch worktree under /tmp, never in a checkout whose build folders are in use. A conflict only in the
# version files (web/package.json, web/package-lock.json, server/Cargo.toml, server/Cargo.lock) takes main's side; any
# other conflict stops with the files listed, before anything is pushed. The bump (`make bump`, main's version plus one
# patch) is a commit at the end of the branch, so a squash carries it and a rebase merge (--rebase, for a PR whose
# commits should land separately) adds one commit. It prints whether the rebased tree differs from the PR head that
# was tested, apart from the version files: the "same tree" test that decides whether `make live` and `make e2e` must
# run on the result. --dry-run does everything up to and including the bump in the scratch worktree and stops before
# the push; when the tree differs it leaves that worktree for make live and make e2e, and says how to remove it. It
# doesn't deploy: a real run refuses to push a different tree unless --tested says make live and make e2e passed on the
# dry run's result. `make restart` stays a separate step.
#
# A batch (two or more PRs, all targeting main, deployed together) tests the combined tree once instead of each PR's
# rebased tree. --dry-run rebases the PRs one on top of the other onto origin/main in a scratch worktree, which it
# always keeps: that tree is what make live and make e2e must run on. It prints each PR's next version and records
# the combined tree under refs/codr-merge/<key>/<n>, the key being a hash of origin/main's commit and the PR heads.
# The real run needs --tested (make live and make e2e passed on that tree), refuses if no dry run was made for
# exactly this origin/main and these PR heads, then merges each PR in order as a single-PR run would (rebase, one bump,
# push, squash or --rebase) and, before pushing each, stops if its rebased tree differs from the tested one apart from
# the version files. After the last it checks origin/main's tree against the tested one the same way. A conflict
# outside the version files stops the dry run: rebase that PR by hand onto the PR below it, push, and run it again.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
export GH_HOST=${GH_HOST:-github.com}
VERSION_FILES=(web/package.json web/package-lock.json server/Cargo.toml server/Cargo.lock)

PRS=() MODE=--squash DRY=0 TESTED=0 EXPECT=
while [ $# -gt 0 ]; do
  case $1 in
    --rebase) MODE=--rebase ;;
    --dry-run) DRY=1 ;;
    --tested) TESTED=1 ;;
    --expect) shift; EXPECT=${1:?--expect needs a commit}; EXPECT=$(git rev-parse --verify -q "$EXPECT^{commit}") || { echo "merge: --expect: no such commit" >&2; exit 2; } ;; # internal: a batch's tested tree
    -h | --help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;;
    -*) echo "merge: unknown option $1" >&2; exit 2 ;;
    "" | *[!0-9]*) echo "usage: scripts/merge.sh <pr number>... [--rebase] [--dry-run]" >&2; exit 2 ;;
    *) PRS+=("$1") ;;
  esac
  shift
done
[ ${#PRS[@]} -gt 0 ] || { echo "usage: scripts/merge.sh <pr number>... [--rebase] [--dry-run]" >&2; exit 2; }
PR=${PRS[0]}

say() { printf '%s\n' "$*"; }
step() { printf '\n== %s\n' "$*"; }
die() { printf 'merge: %s\n' "$*" >&2; exit 1; }

# Runs "$@" up to three times, for GitHub's flaky SSH.
retry() {
  local n
  for n in 1 2 3; do
    "$@" && return 0
    [ "$n" = 3 ] || { say "  failed (attempt $n of 3), retrying: $*"; sleep $((n * 3)); }
  done
  return 1
}

KEEP=0 T= BRANCH=
cleanup() {
  cd "$ROOT"
  [ "$KEEP" = 0 ] || return 0
  git worktree remove --force "$T" 2>/dev/null || true
  git branch -D "$BRANCH" >/dev/null 2>&1 || true
  rmdir "$T" 2>/dev/null || true
}

# Rebases HEAD (a scratch worktree's) onto $1; a conflict only in the version files takes $1's side, any other stops.
rebase_onto() {
  local base=$1 conflicts other
  if git merge-base --is-ancestor "$base" HEAD; then
    say "already on $base"
  elif ! git rebase "$base" >/dev/null 2>&1; then
    while [ -d "$(git rev-parse --git-path rebase-merge)" ] || [ -d "$(git rev-parse --git-path rebase-apply)" ]; do
      conflicts=$(git diff --name-only --diff-filter=U)
      other=$(printf '%s\n' "$conflicts" | grep -vxF "$(printf '%s\n' "${VERSION_FILES[@]}")" || true)
      if [ -n "$other" ]; then
        git rebase --abort || true
        printf 'merge: conflicts outside the version files; nothing was pushed:\n' >&2
        printf '  %s\n' $other >&2
        exit 1
      fi
      say "  conflict in the version files only: taking the base's side"
      # During a rebase "ours" is the base being rebased onto.
      # shellcheck disable=SC2086
      git checkout --ours -- $conflicts
      # shellcheck disable=SC2086
      git add -- $conflicts
      GIT_EDITOR=true git rebase --continue >/dev/null 2>&1 || true
    done
  fi
  git merge-base --is-ancestor "$base" HEAD || die "the rebase did not finish; nothing was pushed"
}

# Succeeds if commits $1 and $2 have the same tree apart from the version files.
same_tree() {
  local excludes=() f
  for f in "${VERSION_FILES[@]}"; do excludes+=(":(exclude)$f"); done
  git diff --quiet "$1" "$2" -- . "${excludes[@]}"
}

# Checks PR $1 is open, from this repo and targeting main; sets HEAD, OID and TITLE, and fetches its head.
pr_info() {
  local STATE BASE CROSS info
  info=$(gh pr view "$1" -R "$REPO" --json state,headRefName,baseRefName,headRefOid,isCrossRepository,title \
    -q '[.state, .headRefName, .baseRefName, .headRefOid, (.isCrossRepository | tostring), .title] | join("\t")')
  IFS=$'\t' read -r STATE HEAD BASE OID CROSS TITLE <<<"$info"
  say "$REPO#$1 $TITLE ($HEAD -> $BASE, head ${OID:0:9})"
  [ "$STATE" = OPEN ] || die "#$1 is $STATE, not OPEN"
  [ "$CROSS" = false ] || die "#$1 comes from a fork; merge it by hand"
  [ "$BASE" = main ] || die "#$1 targets $BASE, not main: merge the PR below it first"
  retry git fetch --quiet origin "$HEAD" || die "git fetch failed three times"
  [ "$(git rev-parse "origin/$HEAD")" = "$OID" ] || die "origin/$HEAD isn't the PR head $OID; try again"
}

main_version() { git show origin/main:server/Cargo.toml | awk -F'"' '/^version = / { print $2; exit }'; }

batch() {
  local i pr n=${#PRS[@]} key tip cur oids=() old
  cd "$ROOT"
  REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
  step "batch of $n: ${PRS[*]}"
  retry git fetch --quiet origin main || die "git fetch failed three times"
  MAIN=$(git rev-parse origin/main)
  say "origin/main at ${MAIN:0:9}"
  for pr in "${PRS[@]}"; do
    pr_info "$pr"
    oids+=("$OID")
  done
  [ "$(printf '%s\n' "${PRS[@]}" | sort -u | wc -l)" -eq "$n" ] || die "a PR is listed twice"
  key=$(printf '%s\n' "$MAIN" "${oids[@]}" | git hash-object --stdin | cut -c1-12)
  cur=$(main_version)
  case $cur in [0-9]*.[0-9]*.[0-9]*) ;; *) die "can't read main's version from server/Cargo.toml (got '$cur')" ;; esac

  if [ "$DRY" = 1 ]; then
    step "combined tree (key $key)"
    BRANCH=codr-merge-batch-$key
    old=$(git worktree list --porcelain | awk -v b="refs/heads/$BRANCH" '$1 == "worktree" { w = $2 } $1 == "branch" && $2 == b { print w }')
    [ -z "$old" ] || git worktree remove --force "$old"
    git branch -D "$BRANCH" >/dev/null 2>&1 || true
    T=$(mktemp -d /tmp/codr-merge-batch.XXXXXX)
    rmdir "$T"
    git worktree add -q -b "$BRANCH" "$T" "$MAIN"
    trap cleanup EXIT # removes the worktree unless the dry run gets to the end
    cd "$T"
    tip=$MAIN
    for i in "${!PRS[@]}"; do
      say "#${PRS[$i]}:"
      git checkout -q --detach "${oids[$i]}"
      rebase_onto "$tip"
      # The real run squash-merges each PR, so the next one is rebased onto a single commit, not onto this PR's commits.
      if [ "$MODE" = --squash ]; then
        tip=$(git commit-tree "HEAD^{tree}" -p "$tip" -m "#${PRS[$i]} (squashed)")
      else
        tip=$(git rev-parse HEAD)
      fi
      git update-ref "refs/codr-merge/$key/$((i + 1))" "$tip"
      say "  on top of the batch so far: $(git rev-list --count "$MAIN..$tip") commit(s) in all; lands $(printf '%s' "${cur%.*}.$((${cur##*.} + i + 1))")"
    done
    git checkout -q -B "$BRANCH" "$tip"
    KEEP=1
    step "dry run: stopping here"
    say "the batch's combined tree (origin/main + ${PRS[*]}) is in $T (branch $BRANCH): run make live and make e2e there,"
    say "plus the gaps of each PR's own \"Live test\" section, then merge for real with --tested:"
    say "  scripts/merge.sh ${PRS[*]} --tested$([ "$MODE" = --rebase ] && echo ' --rebase')"
    say "and remove the scratch worktree when done: git worktree remove --force $T && git branch -D $BRANCH"
    say "nothing was pushed or merged; the real run lands ${cur%.*}.$((${cur##*.} + 1)) to ${cur%.*}.$((${cur##*.} + n))"
    exit 0
  fi

  git rev-parse --verify -q "refs/codr-merge/$key/$n" >/dev/null ||
    die "no dry run for exactly this origin/main (${MAIN:0:9}) and these PR heads: run scripts/merge.sh ${PRS[*]} --dry-run and test its tree"
  [ "$TESTED" = 1 ] || die "pass --tested once make live and make e2e passed on the dry run's combined tree (nothing was pushed)"
  for i in "${!PRS[@]}"; do
    step "#${PRS[$i]} ($((i + 1)) of $n)"
    "$ROOT/scripts/merge.sh" "${PRS[$i]}" --tested --expect "refs/codr-merge/$key/$((i + 1))" ${MODE/--squash/} ||
      die "stopped at #${PRS[$i]}; merged so far: ${PRS[*]:0:i} (none if empty). main moved, so dry-run and test the rest again"
  done
  step "final tree"
  retry git fetch --quiet origin main || die "git fetch failed three times"
  same_tree "refs/codr-merge/$key/$n" origin/main ||
    die "origin/main's tree differs from the tested combined tree apart from the version files: $(git diff --stat "refs/codr-merge/$key/$n" origin/main | tail -1)"
  say "origin/main (${cur%.*}.$((${cur##*.} + n))) has the tested tree apart from the version files. Not deployed: make restart in the main checkout is a separate step."
  git for-each-ref --format='%(refname)' "refs/codr-merge/$key" | xargs -n1 git update-ref -d
  exit 0
}

[ ${#PRS[@]} -lt 2 ] || batch

T=$(mktemp -d /tmp/codr-merge.XXXXXX)
BRANCH=codr-merge-$PR
trap cleanup EXIT

step "PR #$PR"
cd "$ROOT"
REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
pr_info "$PR"

step "fetch"
retry git fetch --quiet origin main || die "git fetch failed three times"
MAIN=$(git rev-parse origin/main)
say "origin/main at ${MAIN:0:9}"

step "rebase onto origin/main (scratch worktree $T)"
rmdir "$T"
git branch -D "$BRANCH" >/dev/null 2>&1 || true
git worktree add -q -b "$BRANCH" "$T" "$OID"
cd "$T"
rebase_onto origin/main
say "rebased: $(git rev-list --count origin/main..HEAD) commit(s) on origin/main"

step "same tree?"
if same_tree "$OID" HEAD; then
  SAME=1
  say "SAME TREE apart from the version files as the tested head ${OID:0:9}: no post-merge make live / make e2e needed"
else
  SAME=0
  say "DIFFERENT TREE from the tested head ${OID:0:9} (other PRs came in underneath): run make live and make e2e on the result. Changed:"
  git diff --stat "$OID" HEAD -- . "${VERSION_FILES[@]/#/:(exclude)}" | sed 's/^/  /'
fi

if [ -n "$EXPECT" ] && ! same_tree "$EXPECT" HEAD; then
  die "the rebased tree differs from the batch's tested combined tree (main moved or the PR changed): nothing was pushed; run the batch's --dry-run again"
fi

step "bump"
cur=$(main_version)
case $cur in [0-9]*.[0-9]*.[0-9]*) ;; *) die "can't read main's version from server/Cargo.toml (got '$cur')" ;; esac
NEXT=${cur%.*}.$((${cur##*.} + 1))
say "main is $cur, this PR lands $NEXT"
make bump V="$NEXT" >/dev/null
git add -- "${VERSION_FILES[@]}"
if git diff --cached --quiet; then say "the branch already carries $NEXT"; else git commit -q -m "Bump the version to $NEXT"; say "committed the bump"; fi

if [ "$DRY" = 1 ]; then
  step "dry run: stopping here"
  say "would push $BRANCH to $HEAD with --force-with-lease, wait for GitHub to call #$PR mergeable, then gh pr merge $MODE"
  say "next version $NEXT; same tree: $([ "$SAME" = 1 ] && echo yes || echo no); nothing was pushed or merged"
  if [ "$SAME" = 0 ]; then
    KEEP=1
    say "the rebased result is in $T (branch $BRANCH): run make live and make e2e there, then"
    say "  git worktree remove --force $T && git branch -D $BRANCH"
  fi
  exit 0
fi

if [ "$SAME" = 0 ] && [ "$TESTED" = 0 ]; then
  die "the rebased tree differs from the tested head: run scripts/merge.sh $PR --dry-run, test the kept worktree with make live and make e2e, then re-run with --tested (nothing was pushed)"
fi

step "push"
retry git push --quiet --force-with-lease="$HEAD:$OID" origin "HEAD:refs/heads/$HEAD" || die "git push failed three times (or the PR head moved: --force-with-lease refused)"
say "pushed $(git rev-parse --short HEAD) to $HEAD"

step "wait for mergeable"
delay=2
for attempt in 1 2 3 4 5 6 7 8; do
  m=$(gh pr view "$PR" -R "$REPO" --json mergeable,mergeStateStatus -q '.mergeable + " " + .mergeStateStatus' || echo "UNKNOWN gh-failed")
  say "  $m"
  case $m in
    MERGEABLE\ *) break ;;
    CONFLICTING\ *) die "GitHub says #$PR conflicts; pushed, not merged" ;;
  esac
  [ "$attempt" = 8 ] && die "#$PR isn't mergeable after $attempt checks ($m); pushed, not merged"
  sleep $delay
  delay=$((delay * 2 > 30 ? 30 : delay * 2))
done

step "merge ($MODE)"
retry gh pr merge "$PR" -R "$REPO" "$MODE" --match-head-commit "$(git rev-parse HEAD)" || die "gh pr merge failed"
say "merged #$PR as $NEXT. Not deployed: make restart in the main checkout is a separate step."
