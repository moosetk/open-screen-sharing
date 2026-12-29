# open-screen-sharing 交接

更新于 2026-12-29 13:27（Asia/Shanghai）。

## 仓库与分支

- Fork：https://github.com/moosetk/open-screen-sharing（默认分支 `main`）
- 上游：https://github.com/nekohasekai/open-screen-sharing
- 写本次交接时 `main` 在 merge commit [`2b78010d8997e066b15a787fed364646e0c2f272`](https://github.com/moosetk/open-screen-sharing/commit/2b78010d8997e066b15a787fed364646e0c2f272)（[PR #22](https://github.com/moosetk/open-screen-sharing/pull/22)，同步上游 `88d401bcfc6d`，显示版本 1.1.1）。之后合入记录跳过 `sudo` 规则的文档 PR（分支 `moosetk/skip-sudo-self-hosted`）。
- `fork-sync/*` 仍可由同步工作流按需新建，合入后应再删掉。

## Apple 编译 runner

GitHub 现在把 `xcode-27` 当作托管 macOS runner 标签。workflow 写 `runs-on: xcode-27` 时任务会进托管队列，不会分给 Mac Studio 上的 ghalet。主人已决定改用自定义标签 `moosetk-xcode-27`。本机 ghalet 的 scale set 已改成同名。

本仓库 Apple / macOS / iOS 编译 job 已改为 `runs-on: moosetk-xcode-27`：

- `.github/workflows/build.yml`：`build_apple_library`、`build_ios`、`build_ios_ipa`、`build_macos`
- `.github/workflows/fork-build-macos.yml`：`build`

Linux / ubuntu / Windows job 未改。签名、发布、版本逻辑未改。未签名构建制品 `retention-days: 1` 未改。

上游 `build.yml` 仍写 `xcode-27`。同步合入后，Apple job 必须仍是 `moosetk-xcode-27`。说明见 `AGENTS.md` 与 `.github/fork/README.md`。

对 `fork-sync/*` 候选分支做 `workflow_dispatch` 时，GitHub 读的是该分支上的 workflow。已存在的候选分支若仍写旧托管标签，需要先把带 `moosetk-xcode-27` 的 `main` 合进去，或从带新标签的 `main` 重建后再跑。

### 自托管 runner 一律跳过 sudo

主人于 2026-12-29 决定：以后跑在 `moosetk-xcode-27` 上的任务一律跳过 `sudo`，包括这些 job 调用的脚本、action 和 Makefile 目标。遇到 `sudo` 时，只在自托管 runner 上跳过该步，或改成不需要 root 的做法（例如 `select_xcode.sh` 用 `DEVELOPER_DIR` 选 Xcode）。共用的脚本或 Makefile 目标可按 `RUNNER_ENVIRONMENT=self-hosted` 区分。Linux 和 GitHub 托管 runner 上的 `sudo` 保持原样。不要为此修改 runner 配置、`sudoers` 或 Mac Studio 系统设置。

2026-12-29 检查结果：上面五个 job 及其调用的 `.github/select_xcode.sh`、`.github/fork/resolve-version.sh`、`Makefile` 各 Apple 目标、`sing-ffi`，以及 `actions/checkout`、`actions/setup-go`、`actions/cache`、`actions/upload-artifact`，都不会在 runner 上执行 `sudo`，因此构建步骤无需修改。仓库里另外两处 `sudo` 保持原样：

- `build.yml` 的 `build_windows_av` 用 `sudo apt-get` 安装 NASM，跑在 `ubuntu-latest`。
- `OpenScreenSharing/PackageScripts/postinstall` 只在用户 Mac 安装 `.pkg` 时执行，构建时仅被打包。

以后同步上游时，检查 Apple job 和它们调用的脚本、`Makefile` 是否新增 `sudo`；已有的跳过改动要保留，并把新增的改动记入 `.github/fork/README.md` 的 Enabling 一节。这条规则也写在 `AGENTS.md` 和 `.github/fork/README.md`。

## 正式版

- 最新 Tag / Release：[`v1.1.1`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.1.1)（2026-12-27 23:04 Asia/Shanghai 发布）
- 标题：`v1.1.1 (109) (moosetk fork, Hardware Display)`
- 目标提交：`2b78010d`
- 既有正式版 [`v1.1.0`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.1.0)、[`v1.0.12-87`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.0.12-87)、[`v1.0.12`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.0.12) 保留不动，不要重打。
- 本 fork 仍没有 Apple 正式签名包。Release 只附未签名 macOS 构建。GitHub Release 资产需保留。

| 资产 | 说明 |
| --- | --- |
| `OpenScreenSharing-macOS-unsigned-1.1.1-109.zip` | 未签名 macOS 包 |
| `SHA256SUMS` | 随 Release 一同发布 |

未签名包首次打开会被 macOS 拦截，需在「系统设置 › 隐私与安全性」里选「仍要打开」，或执行 `xattr -dr com.apple.quarantine`。数据目录是 `~/Library/Application Support/io.nekohasekai.screensharing`，看不到正式签名版里保存的连接。

## 已合入且仍在当前正式版中的补丁

- Hardware Display（实体屏幕）补丁：最初由 [PR #1](https://github.com/moosetk/open-screen-sharing/pull/1) / [PR #2](https://github.com/moosetk/open-screen-sharing/pull/2) 合入，之后的上游同步都按该方向解决冲突并保留。说明见 `HARDWARE_DISPLAY_RESTORATION.md`。
- RDP 触控板捏合缩放：[PR #11](https://github.com/moosetk/open-screen-sharing/pull/11) 把捏合改成发给远端的 Ctrl+滚轮，不再只放大本地画面。先前 [PR #5](https://github.com/moosetk/open-screen-sharing/pull/5) 的本地缩放做法已关闭，不要再合回去。Apple VNC 仍走 `magnify`。
- 版本号跟随已集成的上游版本：[PR #4](https://github.com/moosetk/open-screen-sharing/pull/4)、[PR #10](https://github.com/moosetk/open-screen-sharing/pull/10)、[PR #16](https://github.com/moosetk/open-screen-sharing/pull/16)。nightly 计数与上游 Apple build 不一致时，按已集成上游版本解析（`5765efd`）。

## 上游同步

均使用 **merge commit** 合入 `main`（未 squash / rebase）。近期：

- [PR #22](https://github.com/moosetk/open-screen-sharing/pull/22) → 上游 `88d401bcfc6d`，merge `2b78010`（当前正式版目标提交）
- [PR #21](https://github.com/moosetk/open-screen-sharing/pull/21) → 上游 `5820d6e60806`，merge `055361e`
- [PR #20](https://github.com/moosetk/open-screen-sharing/pull/20) → 上游 `1eeb6b91520e`
- [PR #19](https://github.com/moosetk/open-screen-sharing/pull/19) → 上游 `3fd17462155b`
- [PR #18](https://github.com/moosetk/open-screen-sharing/pull/18) → 上游 `5137abbc8f84`
- [PR #17](https://github.com/moosetk/open-screen-sharing/pull/17) → 上游 `80ad668c0657`
- [PR #16](https://github.com/moosetk/open-screen-sharing/pull/16) → 版本测试修复与干净同步自动合并

同步工作流需要仓库 secret `FORK_SYNC_TOKEN`，以便候选分支能包含上游对 `.github/workflows/` 的改动（[PR #6](https://github.com/moosetk/open-screen-sharing/pull/6)）。干净同步在版本解析与未签名构建通过后由 `merge` job 自动合入。

`sync-upstream.sh` 发现远端已有同名候选分支就直接报 `exists` 并复用那个旧分支。要从新 `main` 重建，先删掉该 `fork-sync/*` 分支并关掉对应 PR，再跑一次 Fork - Sync upstream。PR #22 当时按主人要求把 `origin/main` 合进已有候选分支，没有删分支重建。

## 进行中

- 定时 Fork - Sync upstream 仍在 Checkout 失败（`could not read Username for github.com`，可能是 `FORK_SYNC_TOKEN` 失效），例如 [52432648573](https://github.com/moosetk/open-screen-sharing/actions/runs/52432648573)。本次未处理。

## 不要做

不要 squash / rebase 已合并的历史。不要改官方包名 `io.nekohasekai.screensharing`。不要删除或缩短正式 GitHub Release 资产的保留期。不要重打已发布的 tag。不要把 Apple job 改回 `xcode-27` 或其他 GitHub 托管 Mac 标签，也不要让 `moosetk-xcode-27` 上的任务执行 `sudo`。不要使用用户的 Mac 做默认编译。不要重新启用上游完整 Build 矩阵。
