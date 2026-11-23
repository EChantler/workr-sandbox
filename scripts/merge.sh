#!/usr/bin/env bash
# Merge one PR the way CLAUDE.md "Merging and deploying" says, so the merge session only reviews and decides:
# fetch, merge origin/main into the PR branch, bump the version once, push, wait for GitHub, squash-merge.
#
#   scripts/merge.sh <pr> [--rebase] [--dry-run] [--tested]     also: make merge PR=<n> [ARGS=--rebase|--dry-run]
#   scripts/merge.sh <pr> <pr>... [--rebase] [--dry-run] [--tested]    a batch, in the order given (make merge PR="<n> <n>")
#
# It works in a scratch worktree under /tmp, never in a checkout whose build folders are in use. Squash mode (the
# default) merges origin/main into the PR branch rather than rebasing it: the squash flattens the branch anyway, the
# branch only moves forward, so it's pushed without force, and a merge the PR's session made to resolve conflicts
# with main is kept rather than dropped and replayed. Where the merge conflicts but a branch without merge commits
# replays onto origin/main cleanly (a stacked PR whose parent was squash-merged), and the replay differs from the merge
# only in the files that conflicted, it records the replayed tree as the merge, so the branch still only moves forward. --rebase (for a PR whose commits should land separately) rebases
# the branch onto origin/main and pushes it with --force-with-lease; it refuses a branch with merge commits, naming
# them. Either way a conflict only in the version files (web/package.json, web/package-lock.json, server/Cargo.toml,
# server/Cargo.lock) takes main's side; any other conflict stops with the files listed, before anything is pushed. The
# bump (`make bump`, main's version plus one patch) is a commit at the end of the branch, so a squash carries it and a
# rebase merge adds one commit. It prints whether the merged (or rebased) tree differs from the PR head that was
# tested, apart from the version files: the "same tree" test that decides whether `make live` and `make e2e` must run
# on the result. --dry-run does everything up to and including the bump in the scratch worktree and stops before the
# push; when the tree differs it leaves that worktree for make live and make e2e, and says how to remove it. It doesn't
# deploy: a real run refuses to push a different tree unless --tested says make live and make e2e passed on the dry
# run's result. `make restart` stays a separate step.
#
# A batch (two or more PRs, all targeting main, deployed together) tests the combined tree once instead of each PR's
# own result. --dry-run brings the PRs in one on top of the other onto origin/main in a scratch worktree, which it
# always keeps: that tree is what make live and make e2e must run on. In squash mode each PR merges in origin/main
# plus a single squashed commit per PR before it, as the real run will see them. It prints each PR's next version and
# records the combined tree under refs/codr-merge/<key>/<n>, the key being a hash of origin/main's commit and the PR
# heads. The real run needs --tested (make live and make e2e passed on that tree), refuses if no dry run was made for
# exactly this origin/main and these PR heads, then merges each PR in order as a single-PR run would (merge or rebase,
# one bump, push, squash or --rebase) and, before pushing each, stops if its tree differs from the tested one apart
# from the version files. After the last it checks origin/main's tree against the tested one the same way. A conflict
# outside the version files stops the dry run: if it comes from origin/main, that PR's session merges origin/main into
# its branch (the conflict banner's Resolve Conflicts) and pushes; if it comes from a PR before it in the batch, leave
# that PR out of the batch and merge it once they've landed. Then run it again.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
export GH_HOST=${GH_HOST:-github.com}
VERSION_FILES=(web/package.json web/package-lock.json server/Cargo.toml server/Cargo.lock)

PRS=() MODE=--squash DRY=0 TESTED=0 EXPECT= BELOW= CUR= OTHER= WHY= MAIN=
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
PR=${PRS[0]} CUR=${PRS[0]}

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

# Lists the conflicted files outside the version files and stops, or prints nothing when only version files conflict.
other_conflicts() {
  printf '%s\n' "$1" | grep -vxF "$(printf '%s\n' "${VERSION_FILES[@]}")" || true
}

# Prints the conflicts ($1) that stop the run and how to fix them on PR #$CUR's branch ($3, bringing in $2), then exits.
# In a batch, BELOW lists the PRs before it; if HEAD merges cleanly with origin/main ($MAIN), they caused the conflict.
conflict_stop() {
  local fix
  printf 'merge: conflicts outside the version files; nothing was pushed:\n' >&2
  # shellcheck disable=SC2086
  printf '  %s\n' $1 >&2
  if [ "$MODE" = --squash ]; then
    fix="merge origin/main into $3 (the conflict banner's Resolve Conflicts), keeping both sides, push it without force and run this again"
  else
    fix="rebase $3 onto origin/main, resolve them keeping both sides, push it with --force-with-lease and run this again"
  fi
  if [ -n "${BELOW:-}" ] && [ -z "$(main_conflicts)" ]; then
    printf 'they come from %s, before it in this batch: leave #%s out of the batch and merge it once they'"'"'ve landed\n' "$BELOW" "$CUR" >&2
  else
    printf 'fix them: %s\n' "$fix" >&2
  fi
  exit 1
}

# Lists the files outside the version files where HEAD conflicts with origin/main ($MAIN) on its own.
main_conflicts() {
  local out
  out=$(git merge-tree --write-tree --name-only --no-messages "$MAIN" HEAD 2>/dev/null) || true
  other_conflicts "$(printf '%s\n' "$out" | tail -n +2)" | grep -v '^$' || true
}

# Succeeds while a rebase is stopped in this worktree.
rebasing() {
  [ -d "$(git rev-parse --git-path rebase-merge)" ] || [ -d "$(git rev-parse --git-path rebase-apply)" ]
}

# Rebases HEAD onto $1; a conflict only in the version files takes $1's side. It succeeds only if the rebase ran to the
# end with $1 an ancestor of HEAD. Otherwise it aborts the rebase and fails, leaving the conflicting files outside the
# version files in OTHER or, when it stopped for another reason, that reason in WHY. With $2 = nohooks it runs no hooks.
rebase_onto() {
  local base=$1 conflicts out='' stopped last=''
  local g=(git)
  [ "${2:-}" != nohooks ] || g=(git -c core.hooksPath=/dev/null)
  OTHER='' WHY=''
  if ! out=$(GIT_EDITOR=true "${g[@]}" rebase "$base" 2>&1); then
    while rebasing; do
      conflicts=$(git diff --name-only --diff-filter=U)
      if [ -z "$conflicts" ]; then
        # Stopped without conflicts: a commit left with nothing the base lacks can be skipped; a resolved one whose
        # --continue failed (a hook, say) gets one more try. Never skip staged work.
        stopped=$(git rev-parse -q --verify --short REBASE_HEAD || echo unknown)
        if [ "$stopped" != "$last" ]; then
          last=$stopped
          if git diff --cached --quiet HEAD && git diff --quiet; then
            GIT_EDITOR=true "${g[@]}" rebase --skip >/dev/null 2>&1 || true
          else
            GIT_EDITOR=true "${g[@]}" rebase --continue >/dev/null 2>&1 || true
          fi
          continue
        fi
        "${g[@]}" rebase --abort >/dev/null 2>&1 || true
        WHY="git rebase stopped on $stopped without conflicts and wouldn't continue"
        return 1
      fi
      OTHER=$(other_conflicts "$conflicts")
      if [ -n "$OTHER" ]; then
        "${g[@]}" rebase --abort >/dev/null 2>&1 || true
        return 1
      fi
      say "  conflict in the version files only: taking the base's side"
      # During a rebase "ours" is the base being rebased onto.
      # shellcheck disable=SC2086
      "${g[@]}" checkout --ours -- $conflicts
      # shellcheck disable=SC2086
      git add -- $conflicts
      GIT_EDITOR=true "${g[@]}" rebase --continue >/dev/null 2>&1 || true
    done
  fi
  if rebasing || ! git merge-base --is-ancestor "$base" HEAD; then
    "${g[@]}" rebase --abort >/dev/null 2>&1 || true
    WHY="git rebase didn't run to the end ($(printf '%s\n' "$out" | grep -m1 -E '^(error|fatal):|cannot' || printf '%s' "$out" | tail -1))"
    return 1
  fi
}

# Merging $1 (named $2) into HEAD, the branch $3, conflicted outside the version files, in $4. A branch without merge
# commits may still replay onto $1 cleanly, commit by commit, as a rebase would: a stacked PR whose parent was
# squash-merged into $1, say, whose own copies of the parent's commits then replay as no-ops. If it does, and the
# replayed tree differs from what the merge made only in the files the merge conflicted on (and the version files),
# this records the replayed tree as the merge of $1 (its parents the branch and $1), so the branch still only moves
# forward. Otherwise it stops.
replay_as_merge() {
  local base=$1 name=$2 into=$3 other=$4 head ref tree commit out merged drift
  [ -z "$(git rev-list --merges "$base..HEAD")" ] || conflict_stop "$other" "$name" "$into"
  head=$(git rev-parse HEAD)
  base=$(git rev-parse "$base^{commit}")
  ref=$(git symbolic-ref -q HEAD || true)
  git -c core.hooksPath=/dev/null checkout -q --detach
  if ! rebase_onto "$base" nohooks; then
    [ -z "$WHY" ] || printf 'merge: replaying the branch'"'"'s commits onto %s instead failed: %s\n' "$name" "$WHY" >&2
    git -c core.hooksPath=/dev/null checkout -q --detach "$head"
    conflict_stop "$other" "$name" "$into"
  fi
  tree=$(git rev-parse "HEAD^{tree}")
  out=$(git merge-tree --write-tree --no-messages "$head" "$base" 2>/dev/null) || true
  merged=${out%%$'\n'*}
  git cat-file -e "$merged^{tree}" 2>/dev/null || die "git merge-tree failed on ${head:0:9} and $name; nothing was pushed"
  drift=$(git diff --no-renames --name-only "$merged" "$tree" -- . "${VERSION_FILES[@]/#/:(exclude)}" | grep -vxF "$other" || true)
  if [ -n "$drift" ]; then
    printf 'merge: replaying the branch'"'"'s commits onto %s goes through, but it also changes files the merge resolved cleanly:\n' "$name" >&2
    # shellcheck disable=SC2086
    printf '  %s\n' $drift >&2
    git -c core.hooksPath=/dev/null checkout -q --detach "$head"
    conflict_stop "$other" "$name" "$into"
  fi
  commit=$(git commit-tree "$tree" -p "$head" -p "$base" -m "Merge $name into $into" \
    -m "Merging conflicted in $(printf '%s' "$other" | tr '\n' ' ')but the branch's commits replay onto $name cleanly, so this merge records that result.")
  if [ -n "$ref" ]; then
    git -c core.hooksPath=/dev/null checkout -q -B "${ref#refs/heads/}" "$commit"
  else
    git -c core.hooksPath=/dev/null checkout -q --detach "$commit"
  fi
  say "  merging $name conflicted, but the branch's commits replay onto it cleanly: recorded that result as the merge"
}

# Brings commit $1 (named $2 in messages) into HEAD, a scratch worktree's checkout of PR branch $3. A conflict only in
# the version files takes $1's side; any other stops before anything is pushed.
#
# --squash (the default) merges $1 into the branch. GitHub's squash flattens the branch anyway, and the branch only moves
# forward, so it's pushed without force and keeps the merges its session made to resolve conflicts. A rebase would drop
# those merges and replay the branch's own commits onto $1, bringing back the conflicts they resolved. Where the merge
# conflicts but a branch without merges replays cleanly, it records the replayed tree as the merge (replay_as_merge).
# --rebase rebases onto $1, as the commits land one by one; it refuses a branch with merge commits, naming them.
bring_in() {
  local base=$1 name=$2 into=$3 conflicts other merges
  if [ "$MODE" = --squash ]; then
    if git merge-base --is-ancestor "$base" HEAD; then
      say "  already contains $name"
      return 0
    fi
    if git merge --no-ff --no-edit -m "Merge $name into $into" "$base" >/dev/null 2>&1; then
      say "  merged $name in"
    else
      conflicts=$(git diff --name-only --diff-filter=U)
      [ -n "$conflicts" ] || { git merge --abort >/dev/null 2>&1 || true; die "git merge $name failed; nothing was pushed"; }
      other=$(other_conflicts "$conflicts")
      if [ -n "$other" ]; then
        git merge --abort || true
        replay_as_merge "$base" "$name" "$into" "$other"
      else
        say "  conflict in the version files only: taking $name's side"
        # During a merge "theirs" is the base being merged in.
        # shellcheck disable=SC2086
        git checkout --theirs -- $conflicts
        # shellcheck disable=SC2086
        git add -- $conflicts
        # strip: drop the "# Conflicts:" lines git puts in the message, which a squash would carry into main's log.
        git commit -q --no-edit --cleanup=strip || die "couldn't commit the merge of $name; nothing was pushed"
        say "  merged $name in"
      fi
    fi
  else
    merges=$(git rev-list --merges "$base..HEAD")
    if [ -n "$merges" ]; then
      printf 'merge: --rebase lands the commits one by one, but the branch has merge commits that a rebase would drop:\n' >&2
      # shellcheck disable=SC2086
      git log --no-walk --format='  %h %s' $merges >&2
      printf 'merge it without --rebase (squash), which merges %s in instead; nothing was pushed\n' "$name" >&2
      exit 1
    fi
    if git merge-base --is-ancestor "$base" HEAD; then
      say "  already on $name"
    elif ! rebase_onto "$base"; then
      [ -z "$WHY" ] || die "$WHY; nothing was pushed"
      conflict_stop "$OTHER" "$name" "$into"
    fi
  fi
  git merge-base --is-ancestor "$base" HEAD || die "bringing $name in did not finish; nothing was pushed"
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
  local i pr n=${#PRS[@]} key tip cur oids=() heads=() old name
  cd "$ROOT"
  REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
  step "batch of $n: ${PRS[*]}"
  retry git fetch --quiet origin main || die "git fetch failed three times"
  MAIN=$(git rev-parse origin/main)
  say "origin/main at ${MAIN:0:9}"
  for pr in "${PRS[@]}"; do
    pr_info "$pr"
    oids+=("$OID")
    heads+=("$HEAD")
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
      CUR=${PRS[$i]} BELOW= name=origin/main
      if [ "$i" -gt 0 ]; then
        BELOW="#$(printf '%s' "${PRS[*]:0:i}" | sed 's/ /, #/g')"
        name="origin/main + #$(printf '%s' "${PRS[*]:0:i}" | sed 's/ / + #/g')"
      fi
      bring_in "$tip" "$name" "${heads[$i]}"
      # The real run squash-merges each PR, so the next one gets a single commit per PR below it, not their commits.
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

if [ "$MODE" = --squash ]; then DONE=merged; else DONE=rebased; fi
step "$([ "$MODE" = --squash ] && echo "merge origin/main in" || echo "rebase onto origin/main") (scratch worktree $T)"
rmdir "$T"
git branch -D "$BRANCH" >/dev/null 2>&1 || true
git worktree add -q -b "$BRANCH" "$T" "$OID"
cd "$T"
bring_in origin/main origin/main "$HEAD"
say "$DONE: $(git rev-list --count origin/main..HEAD) commit(s) on top of origin/main"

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
  die "the $DONE tree differs from the batch's tested combined tree (main moved or the PR changed): nothing was pushed; run the batch's --dry-run again"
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
  say "would push $BRANCH to $HEAD $([ "$MODE" = --squash ] && echo "(a fast-forward, no force)" || echo "with --force-with-lease"), wait for GitHub to call #$PR mergeable, then gh pr merge $MODE"
  say "next version $NEXT; same tree: $([ "$SAME" = 1 ] && echo yes || echo no); nothing was pushed or merged"
  if [ "$SAME" = 0 ]; then
    KEEP=1
    say "the $DONE result is in $T (branch $BRANCH): run make live and make e2e there, then"
    say "  git worktree remove --force $T && git branch -D $BRANCH"
  fi
  exit 0
fi

if [ "$SAME" = 0 ] && [ "$TESTED" = 0 ]; then
  die "the $DONE tree differs from the tested head: run scripts/merge.sh $PR --dry-run, test the kept worktree with make live and make e2e, then re-run with --tested (nothing was pushed)"
fi

step "push"
if [ "$MODE" = --squash ]; then
  # The branch only moved forward (main merged in, the bump), so a plain push; git refuses it if the PR head moved.
  git merge-base --is-ancestor "$OID" HEAD || die "the result doesn't descend from the PR head ${OID:0:9}; nothing was pushed"
  retry git push --quiet origin "HEAD:refs/heads/$HEAD" || die "git push failed three times (or the PR head moved and the push isn't a fast-forward)"
else
  retry git push --quiet --force-with-lease="$HEAD:$OID" origin "HEAD:refs/heads/$HEAD" || die "git push failed three times (or the PR head moved: --force-with-lease refused)"
fi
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
