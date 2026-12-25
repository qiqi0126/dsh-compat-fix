# 架构说明 · Architecture

## 简体中文

`dsh-compat-fix` 是一个面向 DeepSeek Harness 桌面 profile 的离线修复工具，只做四步：**快照 → 幂等改写 `package.json` → `pnpm install` → 校验**，并支持完整回滚。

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

### 关键设计

- **幂等**：`patch-apply.js` 已是目标版本时不写文件；`apply.ps1` 复用已有快照；`rollback.ps1` 可重复执行。
- **最小改动**：只对齐三项 `@deepseek-ai` 依赖，不动 `dsh.profile.bundles` 顺序、不改 `cordis.patch.yml` 内容、不升级其它插件、不自动重启 DSH。
- **路径参数化**：`DSH_HOME`、`DSH_PROFILE_DIR`、`DSH_NODE_EXECUTABLE`、`DSH_PNPM_CJS`、`DSH_TARGET_VERSION` 全部可覆盖；默认使用 `%USERPROFILE%\.dsh\profiles\desktop` 与 Windows 上 DSH 自带的 Node/pnpm，找不到时回退 PATH。
- **可验证**：`verify.js` 默认模式检查三项包版本等于目标版本；`--baseline` 报告回滚后版本并比较 `dsh.profile.bundles` 与快照；bundle 顺序变化会判定失败（退出码 2）。
- **安全边界**：不改动其它文件；快照保留至用户手动删除；不在后台重启或启停服务。

## English

`dsh-compat-fix` is an offline repair toolkit for a DeepSeek Harness desktop profile. It performs four steps — **snapshot → idempotent `package.json` patch → `pnpm install` → verify** — and supports a complete rollback.

```text
apply.bat / apply.ps1
  ├─ 1. Snapshot: package.json / pnpm-lock.yaml / pnpm-workspace.yaml / cordis.patch.yml
  │      → <profile>/.compat-fix-snapshot (created once, never overwritten)
  ├─ 2. patch-apply.js --profile <dir> --target-version <ver>
  │      rewrites only three dependencies: dsh-webhook / dsh-client-ui-settings / dsh-client-ui-slots
  ├─ 3. pnpm install (hoisted; bundled DSH Node/pnpm or PATH)
  └─ 4. verify.js: installed versions + bundles equal to snapshot

rollback.bat / rollback.ps1
  ├─ restores the four files from the snapshot
  ├─ pnpm install --frozen-lockfile
  └─ verify.js --baseline: reports actual versions and bundle integrity
```

Key decisions: idempotent patching and snapshots; minimal scope (only three `@deepseek-ai` dependencies — bundle order, `cordis.patch.yml`, other plugins and DSH process are untouched); fully parameterized paths (`DSH_HOME`, `DSH_PROFILE_DIR`, `DSH_NODE_EXECUTABLE`, `DSH_PNPM_CJS`, `DSH_TARGET_VERSION`) with auto-detection of Windows DSH-bundled Node/pnpm and PATH fallback; verifiable outcome (version match, bundle drift exits 2); and a clear safety boundary (snapshot kept until manually deleted, no restarts, no service changes).
