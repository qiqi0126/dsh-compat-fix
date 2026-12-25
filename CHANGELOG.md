# Changelog · 更新日志

All notable changes to **DSH Compatibility Fix** are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

本项目的重要变更均记录于此，格式参考 Keep a Changelog 与语义化版本。

## [1.0.0] — 2026-12-25

### Added / 新增

- `apply.ps1` / `apply.bat`：创建 `.compat-fix-snapshot`（只建一次、不覆盖），调用 `patch-apply.js` 对齐三项依赖，执行 pnpm 安装，再运行 `verify.js`。
- `rollback.ps1` / `rollback.bat`：从快照恢复 `package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`cordis.patch.yml`，用恢复后的锁文件执行 `pnpm install --frozen-lockfile`，输出回滚基线报告。
- `patch-apply.js`：幂等依赖对齐，支持 `--dry-run`、`--profile` 与 `--target-version`。
- `verify.js`：检查三项包实际版本与 `dsh.profile.bundles` 是否和快照一致，支持 `--baseline`。
- 路径全部参数化：`DSH_HOME`、`DSH_PROFILE_DIR`、`DSH_NODE_EXECUTABLE`、`DSH_PNPM_CJS`、`DSH_TARGET_VERSION`，默认自动探测 Windows 上的 DSH 自带 Node/pnpm 与 PATH。

- `apply.ps1` / `apply.bat`: creates `.compat-fix-snapshot` once and never overwrites it, calls `patch-apply.js` to align three dependencies, runs pnpm install and verifies with `verify.js`.
- `rollback.ps1` / `rollback.bat`: restores `package.json`, `pnpm-lock.yaml`, `pnpm-workspace.yaml`, `cordis.patch.yml` from the snapshot, runs `pnpm install --frozen-lockfile` and prints a baseline report.
- `patch-apply.js`: idempotent dependency alignment with `--dry-run`, `--profile` and `--target-version`.
- `verify.js`: checks installed versions of the three packages and that `dsh.profile.bundles` equals the snapshot; supports `--baseline`.
- All paths are parameterized via `DSH_HOME`, `DSH_PROFILE_DIR`, `DSH_NODE_EXECUTABLE`, `DSH_PNPM_CJS`, `DSH_TARGET_VERSION`, with auto-detection of the bundled Windows DSH Node/pnpm and PATH fallbacks.

### Verified / 验证

- Node 自测：**3 / 3 通过**（`--dry-run` 不写文件、幂等对齐且保留其它字段、`verify.js` 通过并在 bundles 漂移时失败）。
- `patch-apply.js`、`verify.js` 通过 `node --check`；`apply.ps1`、`rollback.ps1` 通过 PowerShell AST 解析，0 错误。
- 本次发布未对你的真实 DSH profile 执行 apply/rollback。

### Documentation / 文档

- 统一为 `local-desktop-control` 风格的中英双语 README 与配套文档；README 图片使用 jsDelivr CDN 地址，避免 `raw.githubusercontent.com` 不可达导致裂图。
- Bilingual README unified with the `local-desktop-control` template; README images use jsDelivr CDN URLs so they load even when `raw.githubusercontent.com` is unreachable.
- Public release sanitized: personal paths, real server credentials, private session logs and backups removed.
