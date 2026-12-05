# open-screen-sharing 交接

更新于 2026-12-05 11:17（Asia/Shanghai）。

## 仓库与分支

- Fork：https://github.com/moosetk/open-screen-sharing（默认分支 `main`）
- 上游：https://github.com/nekohasekai/open-screen-sharing
- `main` 当前在 merge commit [`179989dedb7d8c7cb00d20237eead176eac766a4`](https://github.com/moosetk/open-screen-sharing/commit/179989dedb7d8c7cb00d20237eead176eac766a4)（[PR #12](https://github.com/moosetk/open-screen-sharing/pull/12)，同步上游 `4c740eb5`）。该 merge 的 tree 与 PR 头 `dac3f736` 相同。
- 2026-12-05 已清理已合并或已关闭 PR 留下的旧分支，仓库里长期保留的只有 `main`。`fork-sync/*` 仍可由同步工作流按需新建，合入后应再删掉。

## 正式版

- Tag / Release：[`v1.0.12`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.0.12)（2026-12-05 11:12 Asia/Shanghai 发布）
- 标题：`v1.0.12 (84) (moosetk fork, Hardware Display)`
- 目标提交：`179989de`
- 显示版本 1.0.12 (84)，与上游已发布的 [v1.0.12](https://github.com/nekohasekai/open-screen-sharing/releases/tag/v1.0.12) 对齐。
- 本 fork 仍没有 Apple 正式签名包。Release 只附未签名 macOS 构建。不要重打同一 tag。GitHub Release 资产需保留。

| 资产 | SHA-256 |
| --- | --- |
| `OpenScreenSharing-macOS-unsigned-1.0.12-84.zip` | `01a0fa7fe05e5a295d80d58c12206b37e71f3bb9b4bcd297a4ec65a672eec38b` |
| `SHA256SUMS` | （随 Release 一同发布） |

未签名包首次打开会被 macOS 拦截，需在「系统设置 › 隐私与安全性」里选「仍要打开」，或执行 `xattr -dr com.apple.quarantine`。数据目录是 `~/Library/Application Support/io.nekohasekai.screensharing`，看不到正式签名版里保存的连接。

## 已合入且仍在 v1.0.12 中的补丁

- Hardware Display（实体屏幕）补丁：最初由 [PR #1](https://github.com/moosetk/open-screen-sharing/pull/1) / [PR #2](https://github.com/moosetk/open-screen-sharing/pull/2) 合入，之后的上游同步都按该方向解决冲突并保留。说明见 `HARDWARE_DISPLAY_RESTORATION.md`。
- RDP 触控板捏合缩放：[PR #11](https://github.com/moosetk/open-screen-sharing/pull/11)（merge commit `c74ef43`）把捏合改成发给远端的 Ctrl+滚轮，不再只放大本地画面。先前 [PR #5](https://github.com/moosetk/open-screen-sharing/pull/5) 的本地缩放做法已关闭，不要再合回去。Apple VNC 仍走 `magnify`。Xiang Xiang 此前确认 RDP 滚动方向可用。
- 版本号跟随已集成的上游版本：[PR #4](https://github.com/moosetk/open-screen-sharing/pull/4)、[PR #10](https://github.com/moosetk/open-screen-sharing/pull/10)。

## 上游同步（已完成的近期次数）

均使用 **merge commit** 合入 `main`（未 squash / rebase）：

- [PR #12](https://github.com/moosetk/open-screen-sharing/pull/12) → 上游 `4c740eb5`，merge `179989de`（当前 `main` / v1.0.12）
- [PR #9](https://github.com/moosetk/open-screen-sharing/pull/9) → 上游 `4ca2b610`，merge `421f7ab`（三个冲突按保留实体屏幕 / 动态分辨率补丁的方向处理）。过时的 [PR #7](https://github.com/moosetk/open-screen-sharing/pull/7) 已关闭。
- [PR #3](https://github.com/moosetk/open-screen-sharing/pull/3) → 上游 `5a85706e`

同步工作流需要仓库 secret `FORK_SYNC_TOKEN`，以便候选分支能包含上游对 `.github/workflows/` 的改动（[PR #6](https://github.com/moosetk/open-screen-sharing/pull/6)）。

## 进行中

没有未合并的功能分支。下一轮上游同步仍走 Fork - Sync upstream 工作流：生成 `fork-sync/*` 候选分支和未签名构建，开 PR 后等用户说「合并」再用 merge commit 合入。不要自动合并，也不要在未要求时再发新版。

## 不要做

不要 squash / rebase 已合并的历史。不要改官方包名 `io.nekohasekai.screensharing`。不要删除或缩短正式 GitHub Release 资产的保留期。不要重打 `v1.0.12`。不要使用用户的 Mac 做默认编译。不要重新启用上游完整 Build 矩阵。
