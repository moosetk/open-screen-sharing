# Fork maintenance

Fork-only files (keep them out of upstream merges' way):

- `HARDWARE_DISPLAY_RESTORATION.md` – the functional patch and how to verify it
- `.github/fork/sync-upstream.sh` – merges upstream into a candidate branch (git only)
- `.github/fork/resolve-version.sh` – marketing version and build number for that candidate
- `.github/fork/resolve-version-test.sh` – regression checks for the resolver
- `.github/workflows/fork-sync-upstream.yml` – scheduled/manual upstream sync; merges a clean,
  built sync PR into `main` automatically
- `.github/workflows/fork-build-macos.yml` – unsigned macOS build, read-only token, no secrets

Everything else is upstream code. `release.yml` and `select_xcode.sh` stay as
upstream wrote them. Apple jobs in `build.yml` use this fork's runner label
`moosetk-xcode-27` (see Enabling); keep that label when resolving an upstream
merge of `build.yml`.

A temporary behavioral change sits in upstream code. Remove it when upstream fixes that
case. Apple VNC is unchanged.

- A trackpad pinch on RDP sends Ctrl+wheel instead of scaling the local picture.
  Windows apps zoom their own content on that chord, which is what a Windows trackpad
  pinch becomes. Zoom mode still scales the local picture. The code is
  `SessionController.sendRemotePinch`, used from `RemoteScreenMacView` and, for an
  indirect pinch, `ScreenInput`.

## How updates flow

`main` is the fork's known-good branch and carries the patch as normal commits on top of
upstream history. Upstream is integrated by **merging**, never by rebasing, so no history
is rewritten and no force push is needed.

`Fork - Sync upstream` (daily at 19:17 UTC / 03:17 UTC+8, or Run workflow):

1. **prepare** (git only): if upstream `main` is already in fork `main`, stop.
   Otherwise create `fork-sync/upstream-<sha>` from fork `main`, merge upstream into it,
   and push that new branch. Existing branches are never overwritten, and the push is
   not forced. `actions/checkout` persists `FORK_SYNC_TOKEN` for the script's `git fetch`
   and `git push` of `origin`. The default `GITHUB_TOKEN` cannot push commits that change
   `.github/workflows/`, so the job fails if that secret is missing instead of falling
   back to it. The merge commit message records the upstream SHA and the fork `main` SHA
   it was based on.
2. **build** (`contents: read`, no secrets, credentials not persisted): resolves the
   upstream version contained in that branch, builds it with `Fork - Build macOS (unsigned)`,
   and uploads the app plus `metadata.json`. The project file's `1.0.1` / `1` placeholders
   are not what gets embedded.
3. **propose** (`pull-requests: write`): opens a PR `fork-sync/... → main` that links the
   upstream commit and the run with the artifact, including when the build failed, and passes
   the PR number to the next job.
4. **merge** (`contents: write`, `pull-requests: write`, `FORK_SYNC_TOKEN`): merges that PR
   into `main` with a **merge commit** and then deletes the throwaway `fork-sync/*` branch.
   It runs only when the upstream merge was clean, the version resolution and unsigned macOS
   build passed, and GitHub reports the PR `MERGEABLE`. It never forces a merge.
5. **report**: run summary with the build and the auto-merge result. The run fails on merge
   conflicts, on a build failure, and on a clean sync that could not be merged.

Owner decision (2026-12-07): a clean sync whose version resolution and unsigned build passed
is merged into `main` automatically, so `main` follows upstream without waiting for a human.
Everything else keeps the old behaviour. On a conflict, a build or version-resolution failure,
or a PR GitHub will not merge, `main` and its last good build stay exactly as they are, the PR
stays open with the failure recorded on it, and the run is red so it gets looked at; merge it
by hand with a **merge commit** (not squash or rebase) once the artifact is good. If a newer
upstream commit arrives first, a new branch and PR are created; close the older one.

A candidate branch that already exists is reused as it is: `sync-upstream.sh` reports `exists`
and does not rebase it onto a newer `main`. So a branch left over from a failed run keeps its
old failure even after the cause is fixed on `main`. To fix one forward, delete the branch, close
its PR, and run the workflow again; it rebuilds the same upstream commit on the current `main`.

Nothing else moves `main`. This workflow triggers only on the schedule and on **Run workflow**,
so an auto-merge cannot start another sync run, and the unsigned build triggers on
`cursor/**` pushes, not on `main`. Upstream's own `Build` workflow, which would otherwise run
on a push to `main`, stays disabled in the repository's Actions settings (see below). Release
tags and GitHub Releases are still never created automatically.

## Version numbers

macOS shows `CFBundleShortVersionString (CFBundleVersion)` in About and in Finder.
The first number is the marketing version. The number in parentheses is the build number.

The Xcode project still says `MARKETING_VERSION = 1.0.1` and `CURRENT_PROJECT_VERSION = 1`.
Those are upstream placeholders from the initial commit. Upstream's signed build replaces
them with `xcodebuild` settings and does not commit the real numbers. This fork's unsigned
build used to leave the placeholders in place, so every candidate was `1.0.1` with build
`1`, which macOS displays as `1.0.1 (1)`.

`resolve-version.sh` reads the newest upstream commit that is actually in the tree being
built (the merge-base of `HEAD` and upstream `main`):

- **Marketing version** is the `version` field in `metadata.json` of the newest upstream
  GitHub release whose `vX.Y.Z` tag is an ancestor of that commit. It is not incremented.
  A commit newer than the latest release stays on that release's version.
- **Build number** is the positive integer upstream published for the newest build
  contained in that tree. A release contributes the `build` field of its `metadata.json`.
  Upstream's `nightly` tag is annotated with the build number of that nightly; it counts
  only when that nightly commit is in the tree, and only when it is at least the release
  build. The script does not invent the next build number.

Upstream nightlies put the *next* marketing version in their `metadata.json` (latest
release + 1) before that version exists as a release. That value is recorded as
`ignored_nightly_marketing_version` and is not the app version. The fork's own `nightly`
tag is not consulted.

As of 2026-12-07, upstream release [v1.0.12](https://github.com/nekohasekai/open-screen-sharing/releases/tag/v1.0.12)
is still commit `4c740eb5` ("Fix pointer tracking at screen edges in full screen on macOS") with
`metadata.json` `{"version":"1.0.12","build":84}`, and the upstream `nightly` tag is
`80ad668c` ("Fix disabled minimize buttons on macOS"), annotation `88`, with metadata
`{"version":"1.0.13","build":88,"nightly":88}`. The `1.0.13` marketing version is recorded as
`ignored_nightly_marketing_version`; the tip displays `1.0.12 (88)`.

Release tags are fixed, so a commit's release-derived numbers never change. The `nightly` tag
is not: upstream moves it to every nightly build, so a tree gets that nightly's build only while
the nightly commit is inside it, and falls back to its release build once the tag has moved past
it. `2480bb76` was the nightly until 2026-12-07 and displayed `1.0.12 (87)`; after
the tag moved to `80ad668c` it resolves to `1.0.12 (84)`. An older tree such as `4c740eb5` or
`4ca2b610` likewise stays on the newest release that is an ancestor (`v1.0.12` build `84`, or
`v1.0.11` build `81`), and `5a85706` stays on
[v1.0.6](https://github.com/nekohasekai/open-screen-sharing/releases/tag/v1.0.6)
(`199d9d1`, build `58`). `resolve-version-test.sh` asserts the nightly fields of these commits
from the live tag rather than from a recorded annotation, so it keeps passing as upstream moves
the tag, and its upstream-tip case always covers the "nightly is in the tree" path.

| Integrated upstream commit | Marketing version | Build | Display |
| --- | --- | --- | --- |
| `199d9d1` (v1.0.6) | 1.0.6 | 58 | 1.0.6 (58) |
| `5a85706` (older than later releases) | 1.0.6 | 58 | 1.0.6 (58) |
| `d759656` (v1.0.11) | 1.0.11 | 81 | 1.0.11 (81) |
| `4ca2b610` (older than later nightly/release) | 1.0.11 | 81 | 1.0.11 (81) |
| `4c740eb5` (v1.0.12) | 1.0.12 | 84 | 1.0.12 (84) |
| `2480bb76` (was the nightly, tag has moved past it) | 1.0.12 | 84 | 1.0.12 (84) |
| `80ad668c` (current nightly, upstream tip) | 1.0.12 | 88 | 1.0.12 (88) |

The candidate artifact's `metadata.json` keeps upstream's `version` and `build` fields and
adds the commit and the source of each number. `resolve-version-test.sh` runs in the
unsigned build before compilation. The project file is left unchanged so an upstream
merge does not conflict on those lines; a local `xcodebuild` that skips the script still
embeds the placeholders.

## Enabling

- Scheduled workflows only run from the default branch, so the workflow files must be on
  `main` (merge the PR that adds them). Manual runs can target any branch that has them.
- Actions must be enabled for the fork (Actions tab). GitHub disables scheduled workflows
  in public repositories after 60 days without repository activity; re-enable from the
  workflow page when that happens.
- Repository secret `FORK_SYNC_TOKEN` (Settings › Secrets and variables › Actions): a
  fine-grained PAT with Contents, Workflows and **Pull requests** read/write, limited to this
  repository. Prepare uses it for every fetch and push of the candidate branch, and the merge
  job uses it for the merge commit and the branch delete. Upstream merges often change
  `.github/workflows/`, and GitHub rejects the default `GITHUB_TOKEN` for those pushes
  (`without workflows permission`) without updating `main`. If the secret is
  missing, prepare fails and does not fall back to `GITHUB_TOKEN`. Prepare still
  pushes only a new `fork-sync/*` branch, never `main`, and never with `--force`. If the token
  lacks the Pull requests scope, the branch, build and PR are still fine and only the merge job
  fails: `main` is unchanged, so fix the scopes or merge the PR by hand.
- For the propose and merge steps: Settings › Actions › General › Workflow permissions ›
  enable "Allow GitHub Actions to create and approve pull requests". Without it the build still
  runs and the branch is pushed; open the PR and merge it by hand.
- Runner: Apple / macOS / iOS compile jobs use the custom label `moosetk-xcode-27`
  so they land on this fork's Mac Studio runner. Linux and Windows jobs stay on
  `ubuntu-latest` and `windows-latest`. Upstream `build.yml` still writes
  `xcode-27`; after an upstream merge, restore `moosetk-xcode-27` on every Apple
  job in `build.yml` and in `.github/workflows/fork-build-macos.yml`.
- No `sudo` on that runner (owner decision, 2026-12-29): every job on `moosetk-xcode-27` must
  run without `sudo`, including the scripts, actions and Makefile targets it calls. Skip the
  `sudo` step there, or replace it with a rootless equivalent such as the `DEVELOPER_DIR`
  approach of `.github/select_xcode.sh`. A shared Makefile target or script can branch on
  `RUNNER_ENVIRONMENT=self-hosted`. Keep every such fork change when upstream is merged and
  list it here; as of this decision none of these jobs calls `sudo`. Leave `sudo` on Linux and
  GitHub-hosted runners alone (for example `sudo apt-get` in `build_windows_av`), and do not
  change the runner configuration, `sudoers` or the Mac Studio's system settings to work around
  this. `OpenScreenSharing/PackageScripts/postinstall` only runs when the installer package is
  installed on a user's Mac, so its `sudo` is not part of any build job.

## Upstream's own workflows in this fork

This fork only needs macOS builds, which the `fork-*` workflows provide. Upstream's
`build.yml` ("Build") would otherwise run on every push to `main`: its signed macOS job is
skipped (no Developer ID secrets), while its iOS IPA job and **Publish nightly** job run
and publish a "Nightly build" pre-release and move the `nightly` tag in this fork.

Recommended setup (already applied on 2026-11-08): Actions › "Build" › ⋯ › **Disable workflow**. This is a repository
setting, not a file change, so upstream merges stay conflict-free. `release.yml` only runs
when started by hand and can be left alone (or disabled the same way).

## Using the unsigned macOS build

Download `OpenScreenSharing-macOS-unsigned-<sha>` from the run, unzip, move the app to
/Applications. It is ad-hoc signed and not notarized, so macOS blocks the first launch:
use System Settings › Privacy & Security › Open Anyway, or
`xattr -dr com.apple.quarantine "/Applications/<app>.app"`.

An ad-hoc signed app cannot use the app group container (macOS denies it, and the app
would crash in `AppDatabase.open()` at launch). The workflow therefore compiles with
`UNSIGNED_BUILD`, which makes `AppDirectory.group` use
`~/Library/Application Support/io.nekohasekai.screensharing` instead. Connections saved by
the official app are not visible to this build. This is the only fork change outside the
Hardware Display patch, in `OpenScreenSharing/Model/AppDirectory.swift`.

## Resolving a conflict by hand

```bash
git fetch origin main
git fetch https://github.com/nekohasekai/open-screen-sharing.git main
git switch -c fork-sync/manual-$(date +%Y%m%d) origin/main
git merge FETCH_HEAD          # resolve; keep upstream's changes plus the patch
git push -u origin HEAD       # then open a PR to main
```

Keep the patch's invariants (see `HARDWARE_DISPLAY_RESTORATION.md`): `wantsVirtualDisplay`
requires `usesDynamicResolution`; the field is in `SessionMemory`, `SessionController` and
`Computer`; the `restore-hardware-display` migration stays after upstream's migrations.
Apple compile jobs keep `runs-on: moosetk-xcode-27` and call no `sudo`, including through
the scripts and Makefile targets they use.
Pushing a `cursor/**` branch runs the unsigned macOS build for it.

Local dry run of the merge (does not push):

```bash
.github/fork/sync-upstream.sh
```
