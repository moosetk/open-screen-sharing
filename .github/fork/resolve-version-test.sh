#!/usr/bin/env bash
# Regression checks for resolve-version.sh.
# Hermetic cases use a local upstream. Live cases use nekohasekai/open-screen-sharing
# release metadata and tags. Set SKIP_LIVE_UPSTREAM=1 to skip the network cases.

set -euo pipefail

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
RESOLVE=$ROOT/.github/fork/resolve-version.sh
WORKFLOW=$ROOT/.github/workflows/fork-build-macos.yml
LIVE_UPSTREAM=https://github.com/nekohasekai/open-screen-sharing.git
LIVE_METADATA_BASE=https://github.com/nekohasekai/open-screen-sharing/releases/download

RELEASE_106=199d9d1b7ed17cb03a1459931e6ea21db0b7c65d
RELEASE_104=ace2b093f8202a251a469a00ea03ae50675499e5
RELEASE_101=78ff8dee7cf37cd45ad70abaa366d29011a9241b
UNRELEASED=5a85706eb4abafb4cf1d341aae626f636a28c5b3
AFTER_104=0d5e712148169d968fae245a62435e4255c6ef41

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_eq() {
  local name=$1 expected=$2 actual=$3
  if [ "$expected" != "$actual" ]; then
    fail "$name: expected [$expected] got [$actual]"
  fi
  echo "ok $name"
}

# The unsigned build has to inject both values. The committed Xcode settings
# are upstream placeholders and are not what the app displays.
grep -q 'resolve-version.sh' "$WORKFLOW" || fail "build workflow does not resolve the version"
grep -q 'MARKETING_VERSION=' "$WORKFLOW" || fail "build workflow does not pass MARKETING_VERSION"
grep -q 'CURRENT_PROJECT_VERSION=' "$WORKFLOW" || fail "build workflow does not pass CURRENT_PROJECT_VERSION"
grep -q 'CFBundleShortVersionString' "$WORKFLOW" || fail "build workflow does not check CFBundleShortVersionString"
grep -q 'CFBundleVersion' "$WORKFLOW" || fail "build workflow does not check CFBundleVersion"
grep -q 'var wantsVirtualDisplay' "$ROOT/OpenScreenSharing/Session/SessionController.swift" || fail "Hardware Display patch is missing"
grep -q 'Hardware Display' "$ROOT/OpenScreenSharing/SessionUI/SessionMenus.swift" || fail "Hardware Display menu string is missing"
echo "ok workflow injects marketing version and build number"

bare=$tmp/upstream.git
work=$tmp/work
meta=$tmp/meta
git init -q --bare "$bare"
git init -q -b main "$work"
git -C "$work" config user.email "version-test@example.com"
git -C "$work" config user.name "version-test"
git -C "$work" config commit.gpgsign false

commit() {
  printf '%s\n' "$1" >> "$work/file"
  git -C "$work" add file
  git -C "$work" commit -q -m "$1"
  git -C "$work" rev-parse HEAD
}

c0=$(commit base)
c4=$(commit release-104)
c4b=$(commit between)
c6=$(commit release-106)
cn=$(commit nightly-tip)
git -C "$work" tag v1.0.4 "$c4"
git -C "$work" tag v1.0.6 "$c6"
git -C "$work" tag -a nightly -m '59' "$cn"
git -C "$work" push -q "$bare" main
git -C "$work" push -q "$bare" v1.0.4 v1.0.6 nightly
# Decoys that exist only in the checkout. The resolver must use the upstream
# remote, not these, and not a fork's own nightly tag.
git -C "$work" tag -a -f nightly -m '1' "$c0" >/dev/null
git -C "$work" tag v9.9.9 "$cn"

mkdir -p "$meta"
printf '%s\n' '{"version":"1.0.4","build":51}' > "$meta/v1.0.4.json"
printf '%s\n' '{"version":"1.0.6","build":58}' > "$meta/v1.0.6.json"
printf '%s\n' '{"version":"1.0.7","build":59}' > "$meta/nightly.json"

envfile=$tmp/out.env
json=$tmp/version.json

resolve() {
  local rev=$1
  rm -f "$envfile" "$json"
  git -C "$work" checkout -q --detach "$rev"
  (
    cd "$work"
    env -u GITHUB_OUTPUT -u GITHUB_STEP_SUMMARY \
      UPSTREAM_URL="$bare" \
      METADATA_DIR="$meta" \
      VERSION_ENV="$envfile" \
      VERSION_JSON="$json" \
      UPSTREAM_SHA="${UPSTREAM_SHA_OVERRIDE:-}" \
      "$RESOLVE"
  ) >"$tmp/stdout"
  # shellcheck disable=SC1090
  . "$envfile"
}

UPSTREAM_SHA_OVERRIDE=
resolve "$cn"
assert_eq "unreleased tip marketing version" "1.0.7" "$marketing_version"
assert_eq "unreleased tip build" "59" "$build_number"
assert_eq "unreleased tip ignored nightly is empty" "" "$ignored_nightly_marketing_version"
assert_eq "unreleased tip upstream" "$cn" "$upstream_sha"
assert_eq "unreleased tip release tag" "v1.0.6" "$release_tag"
assert_eq "unreleased tip release commit" "$c6" "$release_sha"
assert_eq "unreleased tip nightly commit" "$cn" "$nightly_sha"
case $build_number_source in
  "upstream nightly metadata.json build 59 at $cn") ;;
  *) fail "build source [$build_number_source]" ;;
esac
case $marketing_version_source in
  "upstream nightly metadata.json version 1.0.7 at $cn") ;;
  *) fail "marketing source [$marketing_version_source]" ;;
esac
grep -q '^marketing_version=1.0.7$' "$tmp/stdout" || fail "stdout missing marketing version"
python3 - "$json" "$cn" "$c6" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["version"] == "1.0.7", data
assert data["build"] == 59, data
assert data["display"] == "1.0.7 (59)", data
assert data["ignored_nightly_marketing_version"] == "", data
assert data["upstream_commit"] == sys.argv[2], data
assert data["release_tag"] == "v1.0.6", data
assert data["release_commit"] == sys.argv[3], data
assert isinstance(data["build"], int)
PY
echo "ok unreleased tip follows the nightly marketing version and build"

resolve "$c6"
assert_eq "release commit marketing version" "1.0.6" "$marketing_version"
assert_eq "release commit build" "58" "$build_number"
assert_eq "release commit ignores nothing" "" "$ignored_nightly_marketing_version"
assert_eq "release commit has no nightly build" "" "$nightly_build"
case $build_number_source in
  "upstream release v1.0.6 metadata.json build 58 at $c6") ;;
  *) fail "release build source [$build_number_source]" ;;
esac
echo "ok exact release uses that release's metadata"

resolve "$c4b"
assert_eq "commit after 1.0.4 marketing version" "1.0.4" "$marketing_version"
assert_eq "commit after 1.0.4 build" "51" "$build_number"
assert_eq "commit after 1.0.4 is not labeled 1.0.6" "v1.0.4" "$release_tag"
echo "ok a later release tag that is not an ancestor is not used"

resolve "$c4"
assert_eq "1.0.4 commit marketing version" "1.0.4" "$marketing_version"
assert_eq "1.0.4 commit build" "51" "$build_number"

expect_reject() {
  local name=$1 rev=$2 pattern=$3
  git -C "$work" checkout -q --detach "$rev"
  if (
    cd "$work"
    env -u GITHUB_OUTPUT -u GITHUB_STEP_SUMMARY \
      UPSTREAM_URL="$bare" \
      METADATA_DIR="${META_OVERRIDE:-$meta}" \
      VERSION_ENV="$envfile" \
      UPSTREAM_SHA="${UPSTREAM_SHA_OVERRIDE:-}" \
      "$RESOLVE"
  ) >"$tmp/stdout" 2>"$tmp/stderr"; then
    fail "$name: expected rejection"
  fi
  if ! grep -q "$pattern" "$tmp/stderr"; then
    echo "stderr:" >&2
    cat "$tmp/stderr" >&2
    fail "$name: stderr did not match [$pattern]"
  fi
  echo "ok $name"
}

UPSTREAM_SHA_OVERRIDE=
META_OVERRIDE=
expect_reject "commit before any release" "$c0" "no upstream release tag is contained in"

UPSTREAM_SHA_OVERRIDE=$cn
expect_reject "upstream commit not in HEAD" "$c6" "is not contained in HEAD"
UPSTREAM_SHA_OVERRIDE=

git -C "$work" checkout -q --detach "$cn"
printf '%s\n' side >> "$work/file"
git -C "$work" add file
git -C "$work" commit -q -m side
side=$(git -C "$work" rev-parse HEAD)
UPSTREAM_SHA_OVERRIDE=$side
expect_reject "non-upstream commit" "$side" "is not an upstream commit"
UPSTREAM_SHA_OVERRIDE=

bad=$tmp/bad-meta
mkdir -p "$bad"
cp "$meta/v1.0.4.json" "$bad/v1.0.4.json"
printf '%s\n' '{"version":"9.9.9","build":58}' > "$bad/v1.0.6.json"
printf '%s\n' '{"version":"1.0.7","build":59}' > "$bad/nightly.json"
META_OVERRIDE=$bad
expect_reject "metadata version disagreeing with the tag" "$cn" "does not match tag"
META_OVERRIDE=

older=$tmp/older-nightly
mkdir -p "$older"
cp "$meta/v1.0.4.json" "$older/v1.0.4.json"
cp "$meta/v1.0.6.json" "$older/v1.0.6.json"
printf '%s\n' '{"version":"1.0.5","build":59}' > "$older/nightly.json"
META_OVERRIDE=$older
expect_reject "nightly marketing version older than the release" "$cn" "is older than the released version"
META_OVERRIDE=

mismatch=$tmp/mismatch
mkdir -p "$mismatch"
cp "$meta/v1.0.4.json" "$mismatch/v1.0.4.json"
cp "$meta/v1.0.6.json" "$mismatch/v1.0.6.json"
printf '%s\n' '{"version":"1.0.7","build":60}' > "$mismatch/nightly.json"
META_OVERRIDE=$mismatch
expect_reject "nightly metadata build disagreeing with the tag" "$cn" "does not match tag annotation"
META_OVERRIDE=

# Same commit as the nightly tip, but the published annotation regressed.
git -C "$work" tag -a -f nightly -m '1' "$cn" >/dev/null
git -C "$work" push -q -f "$bare" nightly
low=$tmp/low
mkdir -p "$low"
cp "$meta/v1.0.4.json" "$low/v1.0.4.json"
cp "$meta/v1.0.6.json" "$low/v1.0.6.json"
printf '%s\n' '{"version":"1.0.7","build":1}' > "$low/nightly.json"
META_OVERRIDE=$low
expect_reject "nightly build older than the release build" "$cn" "is older than release build"
echo "ok hermetic cases"

if [ "${SKIP_LIVE_UPSTREAM:-}" = 1 ]; then
  echo "skipped live upstream cases"
  exit 0
fi

live=$tmp/live
git clone -q --filter=blob:none "$LIVE_UPSTREAM" "$live"
git -C "$live" config user.email "version-test@example.com"
git -C "$live" config user.name "version-test"

resolve_live() {
  local rev=$1
  rm -f "$envfile" "$json"
  git -C "$live" checkout -q --detach "$rev"
  (
    cd "$live"
    env -u GITHUB_OUTPUT -u GITHUB_STEP_SUMMARY -u METADATA_DIR -u UPSTREAM_SHA \
      UPSTREAM_URL="$LIVE_UPSTREAM" \
      VERSION_ENV="$envfile" \
      VERSION_JSON="$json" \
      "$RESOLVE"
  ) >"$tmp/stdout"
  # shellcheck disable=SC1090
  . "$envfile"
}

# Downloads upstream's published metadata.json for a release tag, or for "nightly".
fetch_live_metadata() {
  local tag=$1 dest=$2
  if ! curl -fsSL --retry 3 --retry-delay 2 \
    "$LIVE_METADATA_BASE/$tag/metadata.json" -o "$dest"; then
    fail "cannot download $LIVE_METADATA_BASE/$tag/metadata.json"
  fi
}

# Writes "<version>\n<build>" from an upstream metadata.json into the file $2.
metadata_fields() {
  python3 - "$1" "$2" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as fh:
    data = json.load(fh)
with open(sys.argv[2], "w", encoding="utf-8") as out:
    out.write(str(data["version"]) + "\n" + str(data["build"]) + "\n")
PY
}

# True when the dotted version $1 is newer than the dotted version $2.
version_gt() {
  [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n 1)" != "$1" ]
}

# Upstream moves the `nightly` tag with every nightly build, so a case cannot hardcode what
# that tag contributes: a tree that contained the previous nightly may no longer contain it.
# Reads the live tag the last resolve_live fetched into $live and asserts the nightly fields
# of the tree $rev, whose newest contained release is $release_version build $release_build:
#   - nightly in the tree: marketing version follows nightly metadata.json; nightly_sha and
#     nightly_build are filled in; build uses the tag annotation when it beats the release
#     build; ignored_nightly_marketing_version stays empty
#   - nightly not in the tree: marketing stays on the release; no nightly fields; build is
#     the release build
# Reads the variables the last resolve_live sourced ($marketing_version, $build_number,
# $nightly_sha, $nightly_build, $ignored_nightly_marketing_version, $json).
assert_live_nightly() {
  local name=$1 rev=$2 release_version=$3 release_build=$4
  local nightly_commit annotation nightly_meta nightly_meta_version nightly_meta_build
  local expected_marketing expected_ignored expected_build

  if ! git -C "$live" rev-parse --verify --quiet refs/fork-upstream/nightly >/dev/null; then
    assert_eq "$name marketing version is the released version without a nightly tag" "$release_version" "$marketing_version"
    assert_eq "$name ignored nightly is empty without a nightly tag" "" "$ignored_nightly_marketing_version"
    assert_eq "$name build is the release build without a nightly tag" "$release_build" "$build_number"
    echo "note: $name - upstream has no nightly tag"
    return 0
  fi
  nightly_commit=$(git -C "$live" rev-parse refs/fork-upstream/nightly^{commit})
  annotation=$(git -C "$live" for-each-ref --format='%(contents:subject)' refs/fork-upstream/nightly)

  if ! git -C "$live" merge-base --is-ancestor "$nightly_commit" "$rev"; then
    assert_eq "$name marketing version stays on the release when nightly is not in the tree" "$release_version" "$marketing_version"
    assert_eq "$name ignored nightly is empty when nightly is not in the tree" "" "$ignored_nightly_marketing_version"
    assert_eq "$name nightly commit is empty when nightly is not in the tree" "" "$nightly_sha"
    assert_eq "$name build falls back to the release build" "$release_build" "$build_number"
    echo "note: $name - upstream nightly $annotation at ${nightly_commit:0:12} is not contained in ${rev:0:12}"
    return 0
  fi

  nightly_meta=$(mktemp "$tmp/nightly-metadata.XXXXXX")
  fetch_live_metadata nightly "$nightly_meta"
  metadata_fields "$nightly_meta" "$tmp/nightly-fields"
  {
    read -r nightly_meta_version
    read -r nightly_meta_build
  } < "$tmp/nightly-fields"
  expected_marketing=$nightly_meta_version
  expected_ignored=""
  if [ "$((10#$nightly_meta_build))" -gt "$((10#$release_build))" ]; then
    expected_build=$nightly_meta_build
  else
    expected_build=$release_build
  fi
  nightly_counter=$(python3 - "$nightly_meta" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
value = data.get("nightly")
print("" if value is None else value)
PY
)
  if [ -n "$nightly_counter" ]; then
    assert_eq "$name nightly metadata counter matches the tag annotation" "$annotation" "$nightly_counter"
  else
    assert_eq "$name nightly metadata build matches the tag annotation" "$annotation" "$nightly_meta_build"
  fi
  assert_eq "$name nightly commit is the live nightly tag" "$nightly_commit" "$nightly_sha"
  assert_eq "$name nightly build is the Apple build in nightly metadata" "$nightly_meta_build" "$nightly_build"
  assert_eq "$name marketing version follows nightly metadata" "$expected_marketing" "$marketing_version"
  assert_eq "$name ignored nightly marketing version is empty" "$expected_ignored" "$ignored_nightly_marketing_version"
  assert_eq "$name build is the newest build in the tree" "$expected_build" "$build_number"
  python3 - "$json" "$expected_marketing" "$expected_build" "$expected_ignored" "$nightly_commit" <<'PY'
import json
import sys

data = json.load(open(sys.argv[1], encoding="utf-8"))
version = sys.argv[2]
build = int(sys.argv[3])
assert data["version"] == version, data
assert data["build"] == build, data
assert data["display"] == version + " (" + str(build) + ")", data
assert data["ignored_nightly_marketing_version"] == sys.argv[4], data
assert data["nightly_commit"] == sys.argv[5], data
PY
}

resolve_live "$RELEASE_106"
assert_eq "v1.0.6 marketing version" "1.0.6" "$marketing_version"
assert_eq "v1.0.6 build" "58" "$build_number"
assert_eq "v1.0.6 upstream commit" "$RELEASE_106" "$upstream_sha"
assert_eq "v1.0.6 release tag" "v1.0.6" "$release_tag"
assert_eq "v1.0.6 ignored nightly version" "" "$ignored_nightly_marketing_version"
python3 - "$json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["display"] == "1.0.6 (58)", data
assert data["build"] == 58
PY

resolve_live "$RELEASE_101"
assert_eq "v1.0.1 marketing version" "1.0.1" "$marketing_version"
assert_eq "v1.0.1 build" "26" "$build_number"
assert_eq "v1.0.1 release tag" "v1.0.1" "$release_tag"

resolve_live "$RELEASE_104"
assert_eq "v1.0.4 marketing version" "1.0.4" "$marketing_version"
assert_eq "v1.0.4 build" "51" "$build_number"

resolve_live "$AFTER_104"
assert_eq "commit after v1.0.4 stays on 1.0.4" "1.0.4" "$marketing_version"
assert_eq "commit after v1.0.4 keeps build 51" "51" "$build_number"
if [ "$marketing_version" = "1.0.6" ] || [ "$marketing_version" = "1.0.7" ]; then
  fail "commit after v1.0.4 was labeled $marketing_version"
fi

resolve_live "$UNRELEASED"
assert_eq "5a85706 upstream commit" "$UNRELEASED" "$upstream_sha"
assert_eq "5a85706 release" "v1.0.6" "$release_tag"
if git -C "$live" rev-parse --verify --quiet refs/fork-upstream/nightly >/dev/null &&
  [ "$(git -C "$live" rev-parse refs/fork-upstream/nightly^{commit})" = "$UNRELEASED" ] &&
  [ "$(git -C "$live" for-each-ref --format='%(contents:subject)' refs/fork-upstream/nightly)" = 59 ]; then
  # The nightly tag still sits on this commit: the 2026-11-08 state, asserted exactly.
  assert_eq "5a85706 follows nightly marketing version" "1.0.7" "$marketing_version"
  assert_eq "5a85706 ignored nightly is empty" "" "$ignored_nightly_marketing_version"
  assert_eq "5a85706 build" "59" "$build_number"
  python3 - "$json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["version"] == "1.0.7", data
assert data["build"] == 59, data
assert data["display"] == "1.0.7 (59)", data
assert data["ignored_nightly_marketing_version"] == "", data
PY
else
  echo "note: upstream nightly is no longer annotation 59 at 5a85706; checking the nightly fields adaptively"
  assert_live_nightly "5a85706" "$UNRELEASED" 1.0.6 58
fi

# The commits below are fixed by upstream history and by upstream release tags, which do not
# move, so their release-derived numbers are asserted exactly. Only the nightly tag moves, so
# every nightly-dependent case goes through assert_live_nightly, and the upstream tip case
# keeps the "nightly is in the tree" path covered whatever that tag points at.
# As of 2026-12-14: when the live nightly commit is in the tree, marketing version follows
# that nightly metadata (for example tip with nightly metadata version 1.1.0 build 105
# resolves to 1.1.0 (105)). Trees that no longer contain the nightly tag stay on the newest
# contained release (for example 4c740eb5 / 2480bb76 -> 1.0.12 (84)).
RELEASE_1011=d759656204e5370eca75dccce858ed8cab311683
OLDER_NIGHTLY=4ca2b610bcc2af39b829ae525511cb33de039aa0
RELEASE_1012=4c740eb5fbcc118b52b473c975b7277fe305fb55
FORMER_NIGHTLY=2480bb767ed9aeb984e63961937ceb1bf78b0938

resolve_live "$RELEASE_1011"
assert_eq "v1.0.11 marketing version" "1.0.11" "$marketing_version"
assert_eq "v1.0.11 build" "81" "$build_number"
assert_eq "v1.0.11 upstream commit" "$RELEASE_1011" "$upstream_sha"
assert_eq "v1.0.11 release tag" "v1.0.11" "$release_tag"
assert_eq "v1.0.11 ignored nightly version" "" "$ignored_nightly_marketing_version"

resolve_live "$OLDER_NIGHTLY"
assert_eq "4ca2b610 marketing version stays on 1.0.11" "1.0.11" "$marketing_version"
assert_eq "4ca2b610 ignored nightly is empty when nightly is not in the tree" "" "$ignored_nightly_marketing_version"
assert_eq "4ca2b610 upstream commit" "$OLDER_NIGHTLY" "$upstream_sha"
assert_eq "4ca2b610 release" "v1.0.11" "$release_tag"
assert_eq "4ca2b610 build falls back to v1.0.11" "81" "$build_number"

resolve_live "$RELEASE_1012"
assert_eq "v1.0.12 marketing version" "1.0.12" "$marketing_version"
assert_eq "v1.0.12 ignored nightly is empty when nightly is not in the tree" "" "$ignored_nightly_marketing_version"
assert_eq "v1.0.12 upstream commit" "$RELEASE_1012" "$upstream_sha"
assert_eq "v1.0.12 release" "v1.0.12" "$release_tag"
assert_eq "v1.0.12 build" "84" "$build_number"

# 2480bb76 was a nightly once, so its tree used to contribute build 87. Whether it still does
# depends only on where the live nightly tag sits now, so both answers are accepted: 87 plus
# the nightly metadata version while the tag is on this commit, 84 once it has moved past it.
resolve_live "$FORMER_NIGHTLY"
assert_eq "2480bb76 upstream commit" "$FORMER_NIGHTLY" "$upstream_sha"
assert_eq "2480bb76 release" "v1.0.12" "$release_tag"
assert_live_nightly "2480bb76" "$FORMER_NIGHTLY" 1.0.12 84

# Upstream moves the nightly tag to a commit on its main branch, so the tip always contains
# it. Which release the tip belongs to changes when upstream ships the next version, so that
# release's version and build are read from its own published metadata.json.
upstream_tip=$(git -C "$live" rev-parse refs/fork-upstream/head^{commit})
resolve_live "$upstream_tip"
assert_eq "upstream tip upstream commit" "$upstream_tip" "$upstream_sha"
case $release_tag in
  v[0-9]*) ;;
  *) fail "upstream tip release tag [$release_tag] is not a dotted release" ;;
esac
fetch_live_metadata "$release_tag" "$tmp/tip-release-metadata.json"
metadata_fields "$tmp/tip-release-metadata.json" "$tmp/tip-release-fields"
{
  read -r tip_release_version
  read -r tip_release_build
} < "$tmp/tip-release-fields"
assert_live_nightly "upstream tip ${upstream_tip:0:12}" "$upstream_tip" "$tip_release_version" "$tip_release_build"

fork=$tmp/fork
git clone -q "$ROOT" "$fork"
git -C "$fork" config user.email "version-test@example.com"
git -C "$fork" config user.name "version-test"
git -C "$fork" config commit.gpgsign false
# A fork nightly tag and a fake newer release must not affect the result.
git -C "$fork" tag -a -f nightly -m '1' HEAD >/dev/null
git -C "$fork" tag -f v9.9.9 HEAD >/dev/null
rm -f "$envfile" "$json"
(
  cd "$fork"
  env -u GITHUB_OUTPUT -u GITHUB_STEP_SUMMARY -u METADATA_DIR -u UPSTREAM_SHA \
    UPSTREAM_URL="$LIVE_UPSTREAM" \
    VERSION_ENV="$envfile" \
    VERSION_JSON="$json" \
    "$RESOLVE"
) >"$tmp/stdout"
# shellcheck disable=SC1090
. "$envfile"
fork_marketing=$marketing_version
fork_build=$build_number
fork_upstream_sha=$upstream_sha
fork_release_tag=$release_tag
fork_ignored=$ignored_nightly_marketing_version
fork_nightly_sha=$nightly_sha
fork_json=$tmp/fork-version.json
cp "$json" "$fork_json"
if [ "$fork_build" = 1 ] || [ "$fork_marketing" = 1.0.1 ] || [ "$fork_marketing" = 9.9.9 ]; then
  fail "fork checkout used a local placeholder or decoy: $fork_marketing ($fork_build)"
fi
# The same integrated commit resolved in a clean upstream clone has to give the same numbers,
# whatever release and nightly upstream is on while this test runs.
resolve_live "$fork_upstream_sha"
assert_eq "fork checkout marketing version" "$marketing_version" "$fork_marketing"
assert_eq "fork checkout build" "$build_number" "$fork_build"
assert_eq "fork checkout release tag" "$release_tag" "$fork_release_tag"
assert_eq "fork checkout ignored nightly marketing version" "$ignored_nightly_marketing_version" "$fork_ignored"
assert_eq "fork checkout nightly commit" "$nightly_sha" "$fork_nightly_sha"
python3 - "$fork_json" "$fork_marketing" "$fork_build" <<'PY'
import json, sys
data = json.load(open(sys.argv[1], encoding="utf-8"))
assert data["version"] == sys.argv[2], data
assert data["build"] == int(sys.argv[3]), data
assert data["display"] == sys.argv[2] + " (" + sys.argv[3] + ")", data
assert data["upstream_commit"] != "", data
PY
echo "ok live upstream metadata"
