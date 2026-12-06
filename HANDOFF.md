# open-screen-sharing 交接

更新于 2026-12-06 10:11（Asia/Shanghai）。

## 仓库与分支

- Fork：https://github.com/moosetk/open-screen-sharing（默认分支 `main`）
- 上游：https://github.com/nekohasekai/open-screen-sharing
- `main` 当前在 merge commit [`139a520d38b8245bb79df84d5e9448b64577fa82`](https://github.com/moosetk/open-screen-sharing/commit/139a520d38b8245bb79df84d5e9448b64577fa82)（[PR #14](https://github.com/moosetk/open-screen-sharing/pull/14)，同步上游 `2480bb76`）。该 merge 的第二父提交是 PR 头 `ed6bb9b6`（含版本测试修复）。
- 合入后已删除临时分支 `fork-sync/upstream-2480bb767ed9`。`fork-sync/*` 仍可由同步工作流按需新建，合入后应再删掉。

## 正式版

- 最新 Tag / Release：[`v1.0.12-87`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.0.12-87)（2026-12-06 10:10 Asia/Shanghai 发布）
- 标题：`v1.0.12 (87) (moosetk fork, Hardware Display)`
- 目标提交：`139a520d`
- 显示版本 1.0.12 (87)：marketing 跟随上游正式版 [v1.0.12](https://github.com/nekohasekai/open-screen-sharing/releases/tag/v1.0.12)（`4c740eb5` / 84）；build 来自上游 nightly 注解 87（`2480bb76`）。nightly metadata 里的 `1.0.13` 记为 `ignored_nightly_marketing_version`，不作为显示版本。
- 既有正式版 [`v1.0.12`](https://github.com/moosetk/open-screen-sharing/releases/tag/v1.0.12)（84，目标 `179989de`）保留不动，不要重打。
- 本 fork 仍没有 Apple 正式签名包。Release 只附未签名 macOS 构建。GitHub Release 资产需保留。

| 资产 | SHA-256 |
| --- | --- |
| `OpenScreenSharing-macOS-unsigned-1.0.12-87.zip` | `baa97e794d6472b202a1df3f1c6547f2227c7a3693319e0b1e19e6ff26d6a8f0` |
| `SHA256SUMS` | （随 Release 一同发布） |

未签名包首次打开会被 macOS 拦截，需在「系统设置 › 隐私与安全性」里选「仍要打开」，或执行 `xattr -dr com.apple.quarantine`。数据目录是 `~/Library/Application Support/io.nekohasekai.screensharing`，看不到正式签名版里保存的连接。

本地副本（可重建）：`/workspace/open-screen-sharing-build/OpenScreenSharing-macOS-unsigned-1.0.12-87-ed6bb9b635ca.zip`；CI 运行 https://github.com/moosetk/open-screen-sharing/actions/runs/47596131747 。

## 已合入且仍在当前正式版中的补丁

- Hardware Display（实体屏幕）补丁：最初由 [PR #1](https://github.com/moosetk/open-screen-sharing/pull/1) / [PR #2](https://github.com/moosetk/open-screen-sharing/pull/2) 合入，之后的上游同步都按该方向解决冲突并保留。说明见 `HARDWARE_DISPLAY_RESTORATION.md`。
- RDP 触控板捏合缩放：[PR #11](https://github.com/moosetk/open-screen-sharing/pull/11)（merge commit `c74ef43`）把捏合改成发给远端的 Ctrl+滚轮，不再只放大本地画面。先前 [PR #5](https://github.com/moosetk/open-screen-sharing/pull/5) 的本地缩放做法已关闭，不要再合回去。Apple VNC 仍走 `magnify`。Xiang Xiang 此前确认 RDP 滚动方向可用。
- 版本号跟随已集成的上游版本：[PR #4](https://github.com/moosetk/open-screen-sharing/pull/4)、[PR #10](https://github.com/moosetk/open-screen-sharing/pull/10)；[PR #14](https://github.com/moosetk/open-screen-sharing/pull/14) 把 live 回归用例更新到 nightly `2480bb76` / build 87。

## 上游同步（已完成的近期次数）

均使用 **merge commit** 合入 `main`（未 squash / rebase）：

- [PR #14](https://github.com/moosetk/open-screen-sharing/pull/14) → 上游 `2480bb76`，merge `139a520d`（当前 `main` / v1.0.12-87）。上游改动：macOS 连接表单导航；手机跟随设备方向；会话进行中从 Dock 重开连接窗口，Dock 菜单列出已保存电脑。
- [PR #13](https://github.com/moosetk/open-screen-sharing/pull/13) → 文档：`AGENTS.md` / `HANDOFF.md`，merge `7e755709`
- [PR #12](https://github.com/moosetk/open-screen-sharing/pull/12) → 上游 `4c740eb5`，merge `179989de`（v1.0.12 / 84）
- [PR #9](https://github.com/moosetk/open-screen-sharing/pull/9) → 上游 `4ca2b610`，merge `421f7ab`（三个冲突按保留实体屏幕 / 动态分辨率补丁的方向处理）。过时的 [PR #7](https://github.com/moosetk/open-screen-sharing/pull/7) 已关闭。
- [PR #3](https://github.com/moosetk/open-screen-sharing/pull/3) → 上游 `5a85706e`

同步工作流需要仓库 secret `FORK_SYNC_TOKEN`，以便候选分支能包含上游对 `.github/workflows/` 的改动（[PR #6](https://github.com/moosetk/open-screen-sharing/pull/6)）。

## 进行中

没有未合并的功能分支。下一轮上游同步仍走 Fork - Sync upstream 工作流：生成 `fork-sync/*` 候选分支和未签名构建，开 PR 后等用户说「合并」再用 merge commit 合入。不要自动合并，也不要在未要求时再发新版。

## 不要做

不要 squash / rebase 已合并的历史。不要改官方包名 `io.nekohasekai.screensharing`。不要删除或缩短正式 GitHub Release 资产的保留期。不要重打 `v1.0.12` 或 `v1.0.12-87`。不要使用用户的 Mac 做默认编译。不要重新启用上游完整 Build 矩阵。
