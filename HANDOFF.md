# open-screen-sharing 交接

更新于 2026-12-07 11:35（Asia/Shanghai）。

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

- 分支 `cursor/fix-version-tests-automerge`（头 `4e47bc7`）→ [PR #16](https://github.com/moosetk/open-screen-sharing/pull/16)，base `main`，`mergeable: MERGEABLE` / `mergeStateStatus: CLEAN`，两项检查都已通过（Resolve upstream version、Build macOS app (unsigned)），**未合并**，等用户说「合并」再用 merge commit 合入。注意：本 PR 改了 `.github/workflows/`，合它时要用有 Workflows 权限的身份（GitHub 网页用 owner 账号即可；没有 Workflows 权限的 fine-grained PAT 会被拒）。内容：
  - 修 `.github/fork/resolve-version-test.sh`：nightly 相关的 live 断言不再写死 nightly 落在哪个提交，改为读解析器自己抓到的 `refs/fork-upstream/nightly`，按该提交在不在树里断言应得结果；新增「上游 tip」用例，永久覆盖 nightly 在树里的路径；fork 干扰仓库用例改为与同一已集成提交在干净上游克隆里解析的结果交叉对比，不再写死版本号。本地全跑通过。
  - `.github/workflows/fork-sync-upstream.yml` 新增 `merge` job：上游合并无冲突、版本解析与未签名 macOS 构建都通过、且 GitHub 判定 `MERGEABLE` 时，用 `gh pr merge --merge`（merge commit）把 sync PR 合入 `main`，然后删掉 `fork-sync/*` 候选分支。用 `FORK_SYNC_TOKEN`。冲突 / 构建失败 / 不可合并时行为不变：只开或更新 PR，`main` 不动，工作流标红。该工作流只有 schedule 与手动触发，未签名构建只响应 `cursor/**` 推送，所以合入 `main` 不会再触发一轮 CI。
  - 文档：`.github/fork/README.md`、`AGENTS.md`、`HARDWARE_DISPLAY_RESTORATION.md` 同步更新自动合并策略与 `FORK_SYNC_TOKEN` 需要的权限（要加 Pull requests 读写）。
- `FORK_SYNC_TOKEN` 存在（仓库 secrets 列表可见），但它的 fine-grained 权限范围无法用 API 查到，**没有实测过 Pull requests 读写**。第一次跑到 `merge` job 时才能确认；失败只会让该 job 红，`main` 不动，届时补权限或手工 merge commit 合入。
- 未签名构建制品的 `retention-days: 1` 本来就有，未改（PR #16 那次运行的 artifact 名 `OpenScreenSharing-macOS-unsigned-1.0.12-84-4e47bc72ee64`）。正式 Release 资产未动。
- 上游 `nightly` 已从 `2480bb76`（注解 87）移到 `80ad668c0657`（"Fix disabled minimize buttons on macOS"，注解 88，metadata `1.0.13`）。`2480bb76` 现在解析为 `1.0.12 (84)`，`80ad668c` 为 `1.0.12 (88)`。
- 待处理的同步 PR：[#15](https://github.com/moosetk/open-screen-sharing/pull/15)（`fork-sync/upstream-80ad668c0657`，只含上游 `80ad668c`，`mergeable: CLEAN`，因版本测试失败没有构建产物）。**注意坑**：`sync-upstream.sh` 发现远端已有同名候选分支就直接报 `exists` 并复用那个旧分支，而旧分支里还是修好前的测试脚本，重跑只会再红一次。正确做法：本 PR 合入 `main` 之后，先删掉 `fork-sync/upstream-80ad668c0657` 并关掉 PR #15，再 `workflow_dispatch` 跑一次 Fork - Sync upstream，它会从带修好测试的新 `main` 重建候选分支，构建通过后由新的 `merge` job 自动合入（顺带端到端验证自动合并）。
- `main` 仍不需要额外手工同步：`80ad668c` 目前就是上游 tip。

## 不要做

不要 squash / rebase 已合并的历史。不要改官方包名 `io.nekohasekai.screensharing`。不要删除或缩短正式 GitHub Release 资产的保留期。不要重打 `v1.0.12` 或 `v1.0.12-87`。不要使用用户的 Mac 做默认编译。不要重新启用上游完整 Build 矩阵。
