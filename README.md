# DSH 兼容性修复工具 · DSH Compat Fix

<p align="center">
  <img src="https://cdn.jsdelivr.net/gh/qiqi0126/dsh-compat-fix@main/assets/icon.png" alt="DSH Compat Fix icon" width="180" height="180">
</p>

<p align="center">
  <strong>DeepSeek Harness 桌面 profile 依赖失配的离线修复工具 —— 快照、幂等对齐版本、重装依赖、校验，并支持一键完整回滚。</strong><br>
  <strong>An offline repair toolkit for DeepSeek Harness desktop profile peer-dependency mismatches — snapshot, idempotent version alignment, reinstall, verify and full rollback.</strong>
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-2563EB.svg"></a>
  <a href="CHANGELOG.md"><img alt="Toolkit v1.0.0" src="https://img.shields.io/badge/toolkit-v1.0.0-7C3AED.svg"></a>
  <a href="docs/ARCHITECTURE.md"><img alt="Platform" src="https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6.svg"></a>
  <a href="docs/ARCHITECTURE.md"><img alt="Runtime" src="https://img.shields.io/badge/runtime-Node.js%2018%2B%20%2F%20PowerShell%205.1-5391FE.svg"></a>
  <a href="docs/ARCHITECTURE.md"><img alt="Stack" src="https://img.shields.io/badge/stack-Windows%20PowerShell%205.1-512BD4.svg"></a>
  <a href="#文档索引"><img alt="Docs" src="https://img.shields.io/badge/docs-bilingual%20%E4%B8%AD%2FEN-10B981.svg"></a>
</p>

<p align="center">
  <a href="#简体中文">简体中文</a> · <a href="#english">English</a> · <a href="docs/ARCHITECTURE.md">架构 ARCHITECTURE.md</a> · <a href="docs/FAQ.md">常见问题 FAQ</a>
</p>

---

## 简体中文

### 项目简介

**DSH 兼容性修复工具（dsh-compat-fix）** 是一个面向 DeepSeek Harness 桌面 profile 的离线修复工具包。当 DSH 宿主已升级而 profile 的依赖树仍停留在旧版本时，部分官方包或第三方插件会因 peer 版本范围不匹配报错；本工具只做四步：**快照 → 幂等改写 `package.json` → `pnpm install` → 校验**，并支持**完整回滚**。

- **四步修复流程**：备份 4 个配置文件到 `<profile>/.compat-fix-snapshot`，仅改写三项 `@deepseek-ai` 依赖，执行 `pnpm install`（hoisted），再检查实际安装版本与 bundles 一致性。
- **只对齐三个包**：`@deepseek-ai/dsh-webhook`、`@deepseek-ai/dsh-client-ui-settings`、`@deepseek-ai/dsh-client-ui-slots`，默认目标版本 `0.2.2-rc.5`，可用环境变量或参数覆盖。
- **幂等且最小改动**：已是目标版本时不写文件；快照只建一次不覆盖；不动 `dsh.profile.bundles` 顺序、不改 `cordis.patch.yml` 内容、不升级其它插件、不重启 DSH。
- **路径全参数化**：`DSH_HOME`、`DSH_PROFILE_DIR`、`DSH_NODE_EXECUTABLE`、`DSH_PNPM_CJS`、`DSH_TARGET_VERSION` 全部可覆盖，自动探测 Windows 上 DSH 自带 Node / pnpm 并回退 PATH。
- **可验证结果**：`verify.js` 默认检查三项实际版本等于目标版本；`--baseline` 报告回滚后版本并比较 bundles 与快照，顺序漂移以退出码 `2` 失败。
- **可回滚**：`rollback.bat` 从快照恢复 4 个文件，`pnpm install --frozen-lockfile` 还原本地依赖树，再用 `verify.js --baseline` 报告结果。

> 版本：**1.0.0** · 许可证：**MIT** · 平台：**Windows 10 / 11** · 运行时：**Node.js 18+** 与 **Windows PowerShell 5.1**（系统自带）· 包管理器：**pnpm**（优先使用 DSH 自带，回退 PATH）

### 核心特性

| 脚本 / 文件 | 作用 | 关键参数 / 环境变量 |
| --- | --- | --- |
| **`apply.bat` / `apply.ps1`** | 完整修复：快照 → 改写依赖 → `pnpm install` → 校验 | 环境变量见下表；运行前关闭 DSH |
| **`rollback.bat` / `rollback.ps1`** | 从快照恢复 4 个配置文件并 `pnpm install --frozen-lockfile` | 同样读取 `DSH_HOME` / `DSH_PROFILE_DIR` 等 |
| **`patch-apply.js`** | 幂等改写 profile `package.json` 中三项依赖 | `--profile <dir>`、`--target-version <ver>`、`--dry-run` |
| **`verify.js`** | 校验安装版本与 bundles 一致性 | `--profile <dir>`、`--target-version <ver>`、`--baseline`；退出码 `0` 通过 / `2` 不匹配 |
| **`tests/selftest.mjs`** | 3 项 `node:test` 自测 | `node --test tests/selftest.mjs` |

| 环境变量 | 默认值 | 说明 |
| --- | --- | --- |
| `DSH_HOME` | `%USERPROFILE%\.dsh` | DSH 主目录 |
| `DSH_PROFILE_DIR` | `%DSH_HOME%\profiles\desktop` | 要修复的 profile 目录 |
| `DSH_NODE_EXECUTABLE` | DSH 自带 `node.exe`，否则 PATH 的 `node` | 指定 Node 可执行文件 |
| `DSH_PNPM_CJS` | DSH 自带 `pnpm.cjs`，否则 PATH 的 `pnpm` | 指定 pnpm 脚本 |
| `DSH_TARGET_VERSION` | `0.2.2-rc.5` | 三项依赖的目标版本 |

| 机制 | 说明 |
| --- | --- |
| **快照** | 把 `package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`cordis.patch.yml` 复制到 `<profile>/.compat-fix-snapshot`；目录存在时不覆盖，并写入 `snapshot-meta.txt`。 |
| **幂等补丁** | `patch-apply.js` 只在版本不同时改写 `package.json`，其余字段与顺序保持不变；重复运行返回 `already at the target state`。 |
| **依赖安装** | `apply.ps1` 以 `CI=1` 和 hoisted 布局调用 pnpm；`rollback.ps1` 使用 `--frozen-lockfile` 还原。 |
| **校验** | `verify.js` 读取 `node_modules/@deepseek-ai/<pkg>/package.json` 实际版本，并与快照中的 `dsh.profile.bundles` 逐项比较。 |
| **零侵入边界** | 不修改其它文件、不启停插件、不重启或结束 DSH 进程；所有写操作只在 profile 目录内。 |

### 实测验证摘要

2026-12-25 发布前执行的检查：

- **Node 自测**：`node --test tests/selftest.mjs` **3 / 3 通过** —— `--dry-run` 只报告不写文件；`patch-apply.js` 对齐三项依赖、保留其它字段，重复运行返回 `already at the target state`；临时 profile 模拟快照、安装后版本与 `verify.js` 通过，打乱 `dsh.profile.bundles` 顺序后 `verify.js` 以退出码 `2` 报告 `DRIFTED!`。
- **JavaScript 语法**：`patch-apply.js`、`verify.js`、`tests/selftest.mjs` 通过 `node --check`。
- **PowerShell 语法**：`apply.ps1`、`rollback.ps1` 通过 PowerShell AST 解析，**0 错误**。
- **真实 DSH profile 的 apply / rollback**：发布前未执行 —— 应由用户关闭 DSH 后在外部终端手动运行。

完整记录见 [docs/TESTING.md](docs/TESTING.md)。

### 系统要求 / Requirements

- **操作系统**：Windows 10 / Windows 11（`.bat` 入口与 PowerShell 5.1 脚本）
- **运行时**：Node.js 18 及以上（用于 `patch-apply.js`、`verify.js` 与自测）；Windows PowerShell 5.1（系统自带）
- **包管理器**：pnpm —— 优先使用 DSH 安装目录自带的 `pnpm.cjs`，否则需要 PATH 中的 `pnpm`
- **DSH profile**：存在 `<profile>/package.json`；运行修复前请**完全退出 DeepSeek Harness**
- **权限**：对 profile 目录及 pnpm 缓存/安装目录有读写权限
- **网络**：`pnpm install` 需要访问 npm registry（或已配置的镜像 / 离线存储）

> 仅支持 Windows 入口；核心 Node 脚本 `patch-apply.js` / `verify.js` 本身跨平台，但 `.bat` 与 `.ps1` 仅面向 Windows。

### 安装与启用

本工具不是 DSH 插件，不需要 `dsh plugin add`；下载到本机、关闭 DSH 后直接运行即可。

#### 方式 A：克隆或下载源码

```powershell
git clone https://github.com/qiqi0126/dsh-compat-fix.git
cd dsh-compat-fix
```

或从 [Releases](https://github.com/qiqi0126/dsh-compat-fix/releases/latest) 下载 `dsh-compat-fix-v1.0.0.zip` 并用 `SHA256SUMS-dsh-compat-fix.txt` 校验后解压。

#### 方式 B：运行修复

1. **完全退出 DeepSeek Harness**（托盘图标也要退出）。
2. 在仓库目录打开终端，按需设置环境变量后运行：

```powershell
# 可选：覆盖默认 profile 或目标版本
$env:DSH_PROFILE_DIR = "$env:USERPROFILE\.dsh\profiles\desktop"
$env:DSH_TARGET_VERSION = "0.2.2-rc.5"

# 修复（快照 → 改写 → pnpm install → 校验）
.\apply.bat
```

3. 看到校验通过后重新启动 DSH。

#### 方式 C：预演、校验与回滚

```powershell
# 只预演，不写文件
node .\patch-apply.js --profile "$env:USERPROFILE\.dsh\profiles\desktop" --dry-run

# 单独校验（默认检查三项版本与 bundles）
node .\verify.js --profile "$env:USERPROFILE\.dsh\profiles\desktop" --target-version 0.2.2-rc.5

# 完整回滚（恢复 4 个文件 + frozen-lockfile 安装 + baseline 报告）
.\rollback.bat
```

### 快速开始

#### 预期输出流程

```text
=== DSH compatibility fix / apply ===
[1/4] Snapshot created: <profile>\.compat-fix-snapshot
[2/4] Patching package.json ...
[3/4] pnpm install (hoisted layout; may take several minutes, do not interrupt) ...
[4/4] verify ...
```

`verify.js` 会逐项打印三项包的已安装版本与 bundles 比较结果：

```text
[verify] post-fix check — installed node_modules versions
  dsh-webhook               expected 0.2.2-rc.5  got 0.2.2-rc.5  [OK]
  ...
  bundles: 5/5 identical to snapshot  [OK]
```

任何不匹配都会让退出码为 `2`；此时运行 `rollback.bat` 回到修复前状态。

#### 直接调用 Node 脚本

```powershell
node .\patch-apply.js --profile "<profile目录>" --target-version 0.2.2-rc.5
node .\verify.js --profile "<profile目录>" --target-version 0.2.2-rc.5
node .\verify.js --profile "<profile目录>" --baseline
```

### 命令速览

| 分类 | 命令 / 文件 | 作用 |
| --- | --- | --- |
| 修复 | `.\apply.bat` / `.\apply.ps1` | 快照、改写依赖、`pnpm install`、校验一条龙 |
| 回滚 | `.\rollback.bat` / `.\rollback.ps1` | 从快照恢复配置并 frozen-lockfile 重装 |
| 预演 | `node .\patch-apply.js --profile <dir> --dry-run` | 只打印计划改动，不写文件 |
| 改写 | `node .\patch-apply.js --profile <dir> --target-version <ver>` | 幂等改写三项依赖 |
| 校验 | `node .\verify.js --profile <dir> [--baseline]` | 检查版本 / bundles 一致性，失败退出码 2 |
| 自测 | `node --test tests\selftest.mjs` | 3 项自测 |
| 语法 | `node --check patch-apply.js`、`node --check verify.js` | JavaScript 语法检查 |

### 架构总览

```text
apply.bat / apply.ps1
  ├─ 1. 快照：package.json / pnpm-lock.yaml / pnpm-workspace.yaml / cordis.patch.yml
  │      → <profile>/.compat-fix-snapshot（只建一次，不覆盖）
  ├─ 2. patch-apply.js --profile <dir> --target-version <ver>
  │      仅改写三项依赖：dsh-webhook / dsh-client-ui-settings / dsh-client-ui-slots
  ├─ 3. pnpm install（hoisted；复用 DSH 自带 Node/pnpm 或 PATH）
  └─ 4. verify.js：检查三项实际版本 + bundles 与快照一致

rollback.bat / rollback.ps1
  ├─ 从快照恢复 4 个文件
  ├─ pnpm install --frozen-lockfile
  └─ verify.js --baseline：报告回滚后的实际版本与 bundles 一致性
```

- **`apply.ps1`**：检查 profile、解析 Node / pnpm 路径、执行四步；遇到错误立即停止。
- **`rollback.ps1`**：校验快照存在后恢复 4 个文件并重装，最后报告 baseline。
- **`patch-apply.js`**：参数化改写 profile `package.json` 的三项依赖，支持 `--dry-run` 与幂等。
- **`verify.js`**：校验安装版本与 `dsh.profile.bundles` 顺序；`--baseline` 用于回滚后报告模式。
- 详细设计见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

### 安全与可靠性

- **快照先于一切**：任何改写与安装之前先创建快照，且已有快照永不覆盖；如需完全重新开始，先执行回滚或手动删除快照。
- **最小改动面**：只改写 profile `package.json` 的三项依赖，不改其它文件、`cordis.patch.yml`、bundle 顺序或其它插件。
- **不触碰运行中的 DSH**：脚本不会启停或重启 DSH；请先手动完全退出 DSH。
- **失败即停**：`apply.ps1` 与 `rollback.ps1` 使用 `$ErrorActionPreference = 'Stop'`，任一步失败不会继续执行后续步骤。
- **可校验的退出码**：`verify.js` 以 `0` 表示通过、`2` 表示不匹配，便于脚本与 CI 判定。
- **隐私边界**：仓库不包含任何真实 profile、个人路径、锁文件、node_modules 或凭据；快照只留在本机 profile 目录。

### 目录结构

```text
dsh-compat-fix/
├── apply.bat                  # Windows 修复入口（调用 apply.ps1）
├── apply.ps1                  # 四步修复：快照 → patch → pnpm install → verify
├── rollback.bat               # Windows 回滚入口（调用 rollback.ps1）
├── rollback.ps1               # 恢复快照 → frozen-lockfile 安装 → baseline 报告
├── patch-apply.js             # 幂等改写 profile package.json 三项依赖
├── verify.js                  # 校验已安装版本与 bundles 一致性
├── tests/
│   └── selftest.mjs           # 3 项 node:test 自测（临时 profile）
├── docs/
│   ├── ARCHITECTURE.md        # 架构与关键设计（中英双语）
│   ├── TESTING.md             # 测试说明（中英双语）
│   └── FAQ.md                 # 常见问题（中英双语）
├── assets/icon.png            # 512×512 项目图标
├── package.json               # 元数据与 scripts.test
├── README.md                  # 本文件（中英双语）
├── CHANGELOG.md / CONTRIBUTING.md / SECURITY.md / AGENTS.md
├── LICENSE                    # MIT License
└── .github/                   # CI 工作流、Issue 与 PR 模板
```

### 文档索引

| 文档 | 内容 | 语言 |
| --- | --- | --- |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 四步修复、回滚流程、幂等与参数化设计 | 中英双语 |
| [docs/TESTING.md](docs/TESTING.md) | 3 项自测、语法检查与真实 profile 测试边界 | 中英双语 |
| [docs/FAQ.md](docs/FAQ.md) | 修复对象、是否动插件、预演、失败处理与快照位置 | 中英双语 |
| [CHANGELOG.md](CHANGELOG.md) | 版本记录与验证结果 | 中英双语 |
| [CONTRIBUTING.md](CONTRIBUTING.md) | 贡献流程与规范 | 中英双语 |
| [SECURITY.md](SECURITY.md) | 写入范围、快照与报告方式 | 中英双语 |
| [AGENTS.md](AGENTS.md) | 面向 AI 编程代理的仓库约定 | 中英双语 |
| [LICENSE](LICENSE) | MIT License | English |

### 开发与测试

```powershell
# 3 项自测（无需真实 DSH profile）
node --test tests\selftest.mjs

# JavaScript 语法
node --check patch-apply.js
node --check verify.js

# PowerShell 语法（应输出 0）
foreach ($f in 'apply.ps1','rollback.ps1') {
  $tokens = $null; $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $f), [ref]$tokens, [ref]$errors)
  "$f errors: $($errors.Count)"
}
```

- **CI**：`.github/workflows/ci.yml` 在 `windows-latest` 上执行 JS 语法检查、3 项自测，并解析 `apply.ps1` / `rollback.ps1`；`ubuntu-latest` 上执行 JS 语法与自测。
- **修改约定**：改参数或默认版本时同步更新 `apply.ps1`、`rollback.ps1`、`patch-apply.js`、`verify.js`、README 与 `docs/`；`.ps1` 保持 Windows PowerShell 5.1 兼容并只用 ASCII；中英文文档保持同步。

### 已知限制与注意事项

- **默认目标版本是 `0.2.2-rc.5`**：这是编写时的宿主版本；DSH 升级后请用 `DSH_TARGET_VERSION` 或 `--target-version` 指定匹配版本。
- **真实 profile 未在发布前执行 apply / rollback**：发布验证仅覆盖 3 项自测与语法解析；首次使用请先关 DSH 并保留快照。
- **需要 pnpm 可用**：DSH 自带运行时路径不存在且 PATH 中也没有 pnpm 时，需设置 `DSH_PNPM_CJS` 或安装 pnpm。
- **`pnpm install` 可能耗时数分钟**：期间不要中断；网络失败时重跑 `apply.bat` 即可（快照不会覆盖）。
- **不处理其它类型的不兼容**：只对齐三项 `@deepseek-ai` 依赖；其它 peer 冲突、损坏的 lockfile 或自定义 registry 需单独处理。
- **快照可被手动删除**：删除 `<profile>/.compat-fix-snapshot` 后 `rollback` 无法恢复旧版本。
- **Windows 入口**：`.bat` / `.ps1` 仅 Windows 可用；其它平台请手动调用 Node 脚本并自行管理快照。

### 贡献与反馈

欢迎提交 Issue 与 Pull Request。提交前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)、[SECURITY.md](SECURITY.md) 与 [AGENTS.md](AGENTS.md)，保持中英文档同步，并附上 Windows 版本、Node 版本、DSH 版本、执行的命令与脱敏后的输出。请勿在 Issue 中粘贴 profile 路径、npm token、私有 registry 或完整 `package.json`。安全问题请通过 GitHub 私密漏洞报告渠道反馈。

### 许可证

本项目采用 [MIT License](LICENSE) 开源。Copyright © 2026 qiqi0126。

### 免责声明

本工具会修改 DeepSeek Harness profile 的 `package.json`、运行 `pnpm install` 并改写本地依赖树；虽然提供了快照与回滚，但仍可能受网络、registry 状态、lockfile 或磁盘空间影响。使用者应自行备份重要配置并确认目标 profile 与版本正确。作者不对因版本选择错误、安装失败、依赖树变化、数据丢失或 DSH 无法启动造成的任何损失承担责任。

---

## English

### Overview

**DSH Compat Fix (`dsh-compat-fix`)** is an offline repair toolkit for DeepSeek Harness desktop profiles. When the DSH host has been upgraded while the profile's dependency tree stays on older versions, official packages or third-party plugins can fail peer-range checks; this toolkit performs exactly four steps — **snapshot → idempotent `package.json` patch → `pnpm install` → verify** — and supports a **complete rollback**.

- **Four-step repair**: backs up four config files to `<profile>/.compat-fix-snapshot`, rewrites only three `@deepseek-ai` dependencies, runs `pnpm install` (hoisted), then checks installed versions and bundle integrity.
- **Only three packages aligned**: `@deepseek-ai/dsh-webhook`, `@deepseek-ai/dsh-client-ui-settings` and `@deepseek-ai/dsh-client-ui-slots`, default target `0.2.2-rc.5`, overridable by env or flag.
- **Idempotent, minimal change**: writes nothing when already at target; the snapshot is created once and never overwritten; bundle order, `cordis.patch.yml`, other plugins and the DSH process stay untouched.
- **Fully parameterized paths**: `DSH_HOME`, `DSH_PROFILE_DIR`, `DSH_NODE_EXECUTABLE`, `DSH_PNPM_CJS`, `DSH_TARGET_VERSION`; auto-detects DSH-bundled Node/pnpm on Windows and falls back to PATH.
- **Verifiable outcome**: `verify.js` checks the three installed versions by default; `--baseline` reports post-rollback versions and compares bundles against the snapshot, exiting `2` on drift.
- **Reversible**: `rollback.bat` restores four files, runs `pnpm install --frozen-lockfile` and reports with `verify.js --baseline`.

> Version: **1.0.0** · License: **MIT** · Platform: **Windows 10 / 11** · Runtime: **Node.js 18+** and **Windows PowerShell 5.1** (built in) · Package manager: **pnpm** (bundled DSH copy first, then PATH)

### Key Features

| Script / file | Purpose | Key parameters / env vars |
| --- | --- | --- |
| **`apply.bat` / `apply.ps1`** | Full repair: snapshot → patch → `pnpm install` → verify | Env vars below; close DSH first |
| **`rollback.bat` / `rollback.ps1`** | Restore four files from snapshot and run `pnpm install --frozen-lockfile` | Reads the same `DSH_HOME` / `DSH_PROFILE_DIR` overrides |
| **`patch-apply.js`** | Idempotently rewrite the three dependencies in the profile `package.json` | `--profile <dir>`, `--target-version <ver>`, `--dry-run` |
| **`verify.js`** | Check installed versions and bundle consistency | `--profile <dir>`, `--target-version <ver>`, `--baseline`; exit `0` pass / `2` mismatch |
| **`tests/selftest.mjs`** | 3 `node:test` self-tests | `node --test tests/selftest.mjs` |

| Environment variable | Default | Meaning |
| --- | --- | --- |
| `DSH_HOME` | `%USERPROFILE%\.dsh` | DSH home directory |
| `DSH_PROFILE_DIR` | `%DSH_HOME%\profiles\desktop` | Profile directory to repair |
| `DSH_NODE_EXECUTABLE` | bundled DSH `node.exe`, else `node` on PATH | Node executable override |
| `DSH_PNPM_CJS` | bundled DSH `pnpm.cjs`, else `pnpm` on PATH | pnpm script override |
| `DSH_TARGET_VERSION` | `0.2.2-rc.5` | Target version for the three dependencies |

| Mechanism | Details |
| --- | --- |
| **Snapshot** | Copies `package.json`, `pnpm-lock.yaml`, `pnpm-workspace.yaml`, `cordis.patch.yml` into `<profile>/.compat-fix-snapshot`; an existing directory is never overwritten, and `snapshot-meta.txt` records creation time, target and reason. |
| **Idempotent patch** | `patch-apply.js` rewrites `package.json` only when versions differ and keeps all other fields and order; reruns report `already at the target state`. |
| **Install** | `apply.ps1` invokes pnpm with `CI=1` and a hoisted layout; `rollback.ps1` uses `--frozen-lockfile`. |
| **Verify** | `verify.js` reads actual versions from `node_modules/@deepseek-ai/<pkg>/package.json` and compares `dsh.profile.bundles` item by item with the snapshot. |
| **Zero-footprint boundary** | No other files are modified, no plugins or DSH processes are started, stopped or restarted; all writes stay inside the profile directory. |

### Verified Test Summary

Checks run before publication on 2026-12-25:

- **Node self-tests**: `node --test tests/selftest.mjs` — **3 / 3 passed**: `--dry-run` reports without writing; `patch-apply.js` aligns the three dependencies, keeps other fields and reports `already at the target state` on rerun; a temporary profile simulates snapshot, installed versions and a passing `verify.js`, and reordering `dsh.profile.bundles` makes `verify.js` exit `2` with `DRIFTED!`.
- **JavaScript syntax**: `patch-apply.js`, `verify.js`, `tests/selftest.mjs` pass `node --check`.
- **PowerShell syntax**: `apply.ps1` and `rollback.ps1` parse with **0 PowerShell AST errors**.
- **apply / rollback on a real DSH profile**: not run before publication — run manually in an external terminal with DSH closed.

Full record in [docs/TESTING.md](docs/TESTING.md).

### 系统要求 / Requirements

- **OS**: Windows 10 / Windows 11 (for the `.bat` entry points and PowerShell 5.1 scripts)
- **Runtime**: Node.js 18+ (for `patch-apply.js`, `verify.js` and self-tests); Windows PowerShell 5.1 (built in)
- **Package manager**: pnpm — prefers the `pnpm.cjs` bundled with DSH on Windows, otherwise `pnpm` on PATH
- **DSH profile**: a `<profile>/package.json` must exist; **fully exit DeepSeek Harness** before applying
- **Permissions**: read/write access to the profile directory and pnpm cache/store
- **Network**: `pnpm install` needs access to the npm registry (or a configured mirror / offline store)

> Only the Windows entry points are Windows-specific; the core Node scripts `patch-apply.js` / `verify.js` are cross-platform, while `.bat` and `.ps1` are Windows-only.

### Installation

This is not a DSH plugin — no `dsh plugin add` is needed. Download it locally, close DSH and run.

#### Option A — Clone or download the source

```powershell
git clone https://github.com/qiqi0126/dsh-compat-fix.git
cd dsh-compat-fix
```

Or download `dsh-compat-fix-v1.0.0.zip` from [Releases](https://github.com/qiqi0126/dsh-compat-fix/releases/latest), verify it against `SHA256SUMS-dsh-compat-fix.txt` and extract.

#### Option B — Run the repair

1. **Fully exit DeepSeek Harness** (including the tray icon).
2. Open a terminal in the repository directory, optionally set overrides and run:

```powershell
# Optional: override the default profile or target version
$env:DSH_PROFILE_DIR = "$env:USERPROFILE\.dsh\profiles\desktop"
$env:DSH_TARGET_VERSION = "0.2.2-rc.5"

# Repair (snapshot → patch → pnpm install → verify)
.\apply.bat
```

3. Once verification passes, restart DSH.

#### Option C — Preview, verify and roll back

```powershell
# Preview only, no writes
node .\patch-apply.js --profile "$env:USERPROFILE\.dsh\profiles\desktop" --dry-run

# Standalone verify (checks versions and bundles)
node .\verify.js --profile "$env:USERPROFILE\.dsh\profiles\desktop" --target-version 0.2.2-rc.5

# Full rollback (restore four files + frozen-lockfile install + baseline report)
.\rollback.bat
```

### Quick Start

#### Expected output flow

```text
=== DSH compatibility fix / apply ===
[1/4] Snapshot created: <profile>\.compat-fix-snapshot
[2/4] Patching package.json ...
[3/4] pnpm install (hoisted layout; may take several minutes, do not interrupt) ...
[4/4] verify ...
```

`verify.js` prints each installed version and the bundle comparison:

```text
[verify] post-fix check — installed node_modules versions
  dsh-webhook               expected 0.2.2-rc.5  got 0.2.2-rc.5  [OK]
  ...
  bundles: 5/5 identical to snapshot  [OK]
```

Any mismatch exits with code `2`; run `rollback.bat` to return to the pre-fix state.

#### Calling the Node scripts directly

```powershell
node .\patch-apply.js --profile "<profile-dir>" --target-version 0.2.2-rc.5
node .\verify.js --profile "<profile-dir>" --target-version 0.2.2-rc.5
node .\verify.js --profile "<profile-dir>" --baseline
```

### Command Overview

| Category | Command / file | Purpose |
| --- | --- | --- |
| Repair | `.\apply.bat` / `.\apply.ps1` | Snapshot, patch, `pnpm install` and verify in one run |
| Rollback | `.\rollback.bat` / `.\rollback.ps1` | Restore config from snapshot and reinstall with frozen lockfile |
| Preview | `node .\patch-apply.js --profile <dir> --dry-run` | Print planned changes without writing |
| Patch | `node .\patch-apply.js --profile <dir> --target-version <ver>` | Idempotently align the three dependencies |
| Verify | `node .\verify.js --profile <dir> [--baseline]` | Check versions / bundles, exit 2 on mismatch |
| Tests | `node --test tests\selftest.mjs` | 3 self-tests |
| Syntax | `node --check patch-apply.js`, `node --check verify.js` | JavaScript syntax checks |

### Architecture Overview

```text
apply.bat / apply.ps1
  ├─ 1. Snapshot: package.json / pnpm-lock.yaml / pnpm-workspace.yaml / cordis.patch.yml
  │      → <profile>/.compat-fix-snapshot (created once, never overwritten)
  ├─ 2. patch-apply.js --profile <dir> --target-version <ver>
  │      rewrites only three dependencies: dsh-webhook / dsh-client-ui-settings / dsh-client-ui-slots
  ├─ 3. pnpm install (hoisted; bundled DSH Node/pnpm or PATH)
  └─ 4. verify.js: installed versions + bundles equal to snapshot

rollback.bat / rollback.ps1
  ├─ restore the four files from the snapshot
  ├─ pnpm install --frozen-lockfile
  └─ verify.js --baseline: report post-rollback versions and bundle integrity
```

- **`apply.ps1`**: validates the profile, resolves Node / pnpm, runs the four steps and stops on first error.
- **`rollback.ps1`**: checks the snapshot, restores four files, reinstalls and prints the baseline report.
- **`patch-apply.js`**: parameterized rewrite of the three dependencies with `--dry-run` and idempotency.
- **`verify.js`**: checks installed versions and `dsh.profile.bundles` order; `--baseline` is the post-rollback report mode.
- See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for details.

### Security & Reliability

- **Snapshot first**: a snapshot is taken before any rewrite or install and never overwritten; to start completely fresh, roll back or delete the snapshot manually.
- **Minimal blast radius**: only three dependencies in the profile `package.json` change; other files, `cordis.patch.yml`, bundle order and other plugins stay untouched.
- **Never touches running DSH**: scripts do not start, stop or restart DSH; exit DSH manually first.
- **Stop on failure**: `apply.ps1` and `rollback.ps1` use `$ErrorActionPreference = 'Stop'`; no later step runs after a failure.
- **Scriptable exit codes**: `verify.js` exits `0` for pass and `2` for mismatch.
- **Privacy boundary**: the repository contains no real profiles, personal paths, lockfiles, `node_modules` or credentials; snapshots stay locally in the profile directory.

### Repository Layout

```text
dsh-compat-fix/
├── apply.bat                  # Windows repair entry (calls apply.ps1)
├── apply.ps1                  # four-step repair: snapshot → patch → pnpm install → verify
├── rollback.bat               # Windows rollback entry (calls rollback.ps1)
├── rollback.ps1               # restore snapshot → frozen-lockfile install → baseline report
├── patch-apply.js             # idempotent rewrite of three dependencies in profile package.json
├── verify.js                  # checks installed versions and bundle consistency
├── tests/
│   └── selftest.mjs           # 3 node:test self-tests (temporary profile)
├── docs/
│   ├── ARCHITECTURE.md        # architecture and key decisions (bilingual)
│   ├── TESTING.md             # testing guide (bilingual)
│   └── FAQ.md                 # FAQ (bilingual)
├── assets/icon.png            # 512×512 project icon
├── package.json               # metadata and scripts.test
├── README.md                  # This file (bilingual)
├── CHANGELOG.md / CONTRIBUTING.md / SECURITY.md / AGENTS.md
├── LICENSE                    # MIT License
└── .github/                   # CI workflow, issue and PR templates
```

### Documentation Index

| Document | Contents | Language |
| --- | --- | --- |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | four-step repair, rollback flow, idempotency and parameterization | 中文 + English |
| [docs/TESTING.md](docs/TESTING.md) | 3 self-tests, syntax checks and live-profile test boundary | 中文 + English |
| [docs/FAQ.md](docs/FAQ.md) | what it fixes, plugin safety, preview, failure handling and snapshot location | 中文 + English |
| [CHANGELOG.md](CHANGELOG.md) | version history and verification results | 中文 + English |
| [CONTRIBUTING.md](CONTRIBUTING.md) | contribution flow and conventions | 中文 + English |
| [SECURITY.md](SECURITY.md) | write scope, snapshot and reporting | 中文 + English |
| [AGENTS.md](AGENTS.md) | repository conventions for AI coding agents | 中文 + English |
| [LICENSE](LICENSE) | MIT License | English |

### Development & Testing

```powershell
# 3 self-tests (no real DSH profile needed)
node --test tests\selftest.mjs

# JavaScript syntax
node --check patch-apply.js
node --check verify.js

# PowerShell syntax (expect 0 errors each)
foreach ($f in 'apply.ps1','rollback.ps1') {
  $tokens = $null; $errors = $null
  [void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $f), [ref]$tokens, [ref]$errors)
  "$f errors: $($errors.Count)"
}
```

- **CI**: `.github/workflows/ci.yml` runs JS syntax checks and the 3 self-tests on `windows-latest` plus PowerShell parsing of `apply.ps1` / `rollback.ps1`, and runs the JS checks and self-tests on `ubuntu-latest`.
- **Editing conventions**: when changing parameters or the default version, update `apply.ps1`, `rollback.ps1`, `patch-apply.js`, `verify.js`, README and `docs/` together; keep `.ps1` files Windows PowerShell 5.1 compatible and ASCII-only; keep Chinese and English docs in sync.

### Known Limitations

- **Default target is `0.2.2-rc.5`**: that was the host version when written; after a DSH upgrade set `DSH_TARGET_VERSION` or `--target-version` to the matching version.
- **No live profile apply/rollback before publication**: publication verified 3 self-tests and syntax parsing; exit DSH and keep the snapshot on first use.
- **pnpm must be available**: if the bundled DSH runtime path does not exist and pnpm is not on PATH, set `DSH_PNPM_CJS` or install pnpm.
- **`pnpm install` can take minutes**: do not interrupt it; if the network fails, rerun `apply.bat` (the snapshot is not overwritten).
- **Only one class of incompatibility**: only three `@deepseek-ai` dependencies are aligned; other peer conflicts, corrupted lockfiles or custom registries are out of scope.
- **Snapshot can be deleted**: once `<profile>/.compat-fix-snapshot` is removed, `rollback` cannot restore the old versions.
- **Windows entry points**: `.bat` / `.ps1` are Windows-only; on other platforms call the Node scripts directly and manage the snapshot yourself.

### Contributing & Feedback

Issues and Pull Requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md) and [AGENTS.md](AGENTS.md) first, keep Chinese and English docs in sync, and include Windows version, Node version, DSH version, commands run and redacted output. Never paste profile paths, npm tokens, private registries or full `package.json` files into an issue. Report security issues through GitHub private vulnerability reporting.

### License

Released under the [MIT License](LICENSE). Copyright © 2026 qiqi0126.

### Disclaimer

This toolkit modifies the DeepSeek Harness profile `package.json`, runs `pnpm install` and rewrites the local dependency tree; despite snapshots and rollback, it can still be affected by network, registry state, lockfile or disk space. Users should back up important configuration and confirm the target profile and version are correct. The authors accept no liability for loss caused by a wrong version choice, failed installation, dependency-tree changes, data loss or DSH failing to start.

---

## 更多项目 · More Projects

**qiqi0126** 持续发布 DeepSeek Harness 插件、Windows 桌面自动化、Agent 技能与独立游戏。浏览全部项目与中英双语介绍：[github.com/qiqi0126](https://github.com/qiqi0126)

**qiqi0126** keeps shipping DeepSeek Harness plugins, Windows desktop automation, agent skills and indie games. Browse every project with bilingual docs at [github.com/qiqi0126](https://github.com/qiqi0126).
