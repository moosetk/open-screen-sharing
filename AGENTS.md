# open-screen-sharing（moosetk fork，Hardware Display）

全局规则以 [`moosetk/agent-guide`](https://github.com/moosetk/agent-guide) 为准。打开本仓库不会自动读取总指南，项目 agent 还应去读那个仓库。下面短抄其中会在本仓库用到的红线；完整条文以总指南为准。

多个编码 agent 会轮流改同一仓库。先读本文件和 `HANDOFF.md`，再看 `git status`、diff 和最近提交，接着做；不要重头描述项目，也不要重做已经完成的工作。换手之前更新 `HANDOFF.md`。

不要再单独写一份与本文件重复的 `GEMINI.md` 或 `CLAUDE.md`。若某工具必须有自己的入口文件，只放一行指向本文件，例如 `@./AGENTS.md`。

## 总指南红线（短抄）

### 包名与 Bundle ID

新应用的软件包名（Android `applicationId` / package，以及 iOS、Mac 的 Bundle ID）都应以 `com.moose.` 开头。不要自行改已有应用的包名，除非用户明确要求。

本 fork 继续使用上游官方标识：macOS / iOS 与 Android 均为 `io.nekohasekai.screensharing`。不要改这些官方包名或 Bundle ID，除非 Xiang Xiang 明确要求。若以后做全新应用，再使用 `com.moose.*`。

### 测试制品保留期

测试/调试构建制品（如 GitHub Actions 的 test/debug artifacts）只保留 **1 天**。本仓库用于调试的未签名 macOS 构建（`.github/workflows/fork-build-macos.yml`）已设置 `retention-days: 1`。正式 GitHub Release 的发布包和日志要保留：不要改它们的保留策略，也不要删正式 Release 资产。

### Android 正式签名

若以后要为 Android 做正式签名，只用以下 GitHub Actions secret 名称：

- `ANDROID_KEYSTORE_BASE64`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

不要改成 `SIGNING_` 前缀。不要把密钥或密码写进仓库或文档。当前 fork 的正式 GitHub Release 只附未签名 macOS 包，没有走这套 Android 签名流程。

### 密钥不进仓库

秘密不要硬编码进项目代码或文档。上游同步若需推送含 `.github/workflows/` 的改动，使用仓库 secret `FORK_SYNC_TOKEN`（只写名称，不要写 token 值）。

### 文档与路径

`README.md`、`AGENTS.md`、`HANDOFF.md` 等仓库文档禁止写入本机绝对路径（如 `/Users/<用户名>/...`），统一使用仓库相对路径或 `~/`。

总指南里的「网页项目 / modern-web-guidance」和 Android 体积优化细则主要针对全新应用；不要为了本 fork 去改官方客户端的 minify / 图标依赖，除非用户明确要求。

## 项目是什么

这是 [nekohasekai/open-screen-sharing](https://github.com/nekohasekai/open-screen-sharing) 的 fork。功能补丁与上游同步方式见：

- [`HARDWARE_DISPLAY_RESTORATION.md`](HARDWARE_DISPLAY_RESTORATION.md)：恢复 Apple VNC 的 Hardware Display（实体屏幕）模式
- [`.github/fork/README.md`](.github/fork/README.md)：上游同步、未签名 macOS 构建与冲突处理

在上游之上，本 fork 目前保留这些功能性改动（不要无故丢掉）：

- **Hardware Display**：`wantsVirtualDisplay` 必须同时要求 `usesDynamicResolution`；该字段存在于 `SessionMemory`、`SessionController` 和 `Computer`；`restore-hardware-display` 数据库迁移必须排在上游迁移之后。细节与验收清单见 `HARDWARE_DISPLAY_RESTORATION.md`。
- **RDP 触控板捏合缩放**：不要把画面在本地放大。RDP 下把捏合转成发给远端的 Ctrl+滚轮（`SessionController.sendRemotePinch`）。Apple VNC 仍走原来的 `magnify`。客户端「缩放模式」仍可缩放本地画面。这是 fork 专有逻辑，等上游有同等实现后再考虑删除。
- **未签名构建**：编译开关 `UNSIGNED_BUILD` 让 `AppDirectory.group` 改用 `~/Library/Application Support/io.nekohasekai.screensharing`，避免 ad-hoc 签名无法使用 app group 容器。只应出现在未签名构建里；正式签名构建的行为不要改。

显示版本号必须跟随已集成的上游版本（marketing version 与 build number），不要写死成旧的 `1.0.1`。解析逻辑在 `.github/fork/resolve-version.sh`。

## 构建与 CI

日常构建走 GitHub Actions，不要在用户的 Mac 上编译，除非用户明确要求。

- **Fork - Sync upstream**（`.github/workflows/fork-sync-upstream.yml`）：定时（每天 03:17 Asia/Shanghai）或手动，把上游 `main` 合并到新的 `fork-sync/*` 候选分支，跑未签名 macOS 构建，并开 PR 到本仓库 `main`。Owner 已于 2026-12-07 决定：上游合并无冲突、版本解析与未签名 macOS 构建都通过、且 GitHub 判定可合并时，该工作流用 **merge commit** 自动把 sync PR 合入 `main` 并删掉候选分支。冲突、构建/版本测试失败或不可合并时保持原有行为：只开或更新 PR，`main` 原样不动，工作流标红等人处理。自动合并只用已有的仓库 secret `FORK_SYNC_TOKEN`；该工作流只有 schedule 与手动触发，合并进 `main` 不会把它再触发一遍（上游 `Build` 工作流继续保持在仓库设置里禁用）。
- **Fork - Build macOS (unsigned)**（`.github/workflows/fork-build-macos.yml`）：构建未签名、未公证的 ad-hoc macOS 应用；推送到 `cursor/**` 也会触发。制品只保留 1 天。
- Apple / macOS / iOS 编译 job 的 runner 标签是自定义的 `moosetk-xcode-27`，用来分给本 fork 的 Mac Studio。不要改回 GitHub 托管标签 `xcode-27`、`macos-latest`、`macos-15`、`macos-26` 等。Linux、Windows、ubuntu job 保持原样。上游同步若改了 `build.yml`，合入后 Apple job 仍须是 `runs-on: moosetk-xcode-27`。
- 跑在 `moosetk-xcode-27` 上的 job 一律跳过 `sudo`（Owner 于 2026-12-29 决定），范围包括它们调用的脚本、action 和 Makefile 目标：在自托管 runner 上跳过该步，或改成不需要 root 的做法。上游同步带来 `sudo` 时同样处理，并保留已有的跳过改动。Linux 和 GitHub 托管 runner 上的 `sudo` 不要改，也不要为此改 runner 配置、`sudoers` 或 Mac Studio 系统设置。详见 `.github/fork/README.md`。
- 上游自带的 **Build** 工作流应保持在仓库 Actions 设置里禁用（这是仓库设置，不是文件改动，这样上游同步不会为此冲突）。不要重新启用以避免跑完整官方矩阵。
- 上游自带的 **Release** 工作流依赖已签名的 `nightly` 资产，本 fork 没有对应的 Apple 正式签名包。不要用它来发本 fork 的版；需要发版时由用户明确要求后，按当前方式打 GitHub Release（未签名 macOS 包）。

## 发版与合并

**不要擅自打官方 tag，也不要创建 GitHub Release**，除非用户明确要求。

合并指向本仓库的应用 / 同步 PR 时使用 merge commit，不要 squash 或 rebase。未经用户明确要求，agent 不要自己合并 PR；工作流的自动合并是 owner 已批准的行为，见上面的 Fork - Sync upstream 与 `.github/fork/README.md`。

默认分支是 `main`。`fork-sync/*` 是工作流产生的临时候选分支，PR 合入后即可删除；不要长期堆积已合并的 PR 头部分支。Git 作者与提交者使用 `Moose <26472247+moosetk@users.noreply.github.com>`。

## 不要做

- 未经用户明确要求，agent 不要打官方 tag、不要创建 GitHub Release、不要自己合并 PR（工作流按上面规则自动合并 clean sync 是 owner 已批准的）。
- 不要改官方包名或 Bundle ID `io.nekohasekai.screensharing`。
- 不要丢掉 Hardware Display 补丁的不变量，也不要把 RDP 捏合改回只缩放本地画面。
- 不要把 `UNSIGNED_BUILD` 的数据路径改动带进正式签名构建。
- 不要重新启用上游完整 `Build` 矩阵，也不要用上游 `Release` 工作流发本 fork 的版。
- 不要把密钥、密码、token 或本机绝对路径写进仓库文档。
- 不要使用用户的 Mac 做默认编译，除非用户明确要求。
