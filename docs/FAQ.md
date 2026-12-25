# 常见问题 · FAQ

## 简体中文

**Q：这个工具修的是什么问题？**
A：当 DSH 宿主已升级但 desktop profile 的依赖树仍停留在旧版本时，部分官方包或第三方插件会因 peer 版本范围不匹配报错。工具把 `@deepseek-ai/dsh-webhook`、`@deepseek-ai/dsh-client-ui-settings`、`@deepseek-ai/dsh-client-ui-slots` 对齐到宿主版本（默认 `0.2.2-rc.5`），并保持其它依赖与 bundle 顺序不变。

**Q：会动我的插件或配置吗？**
A：不会。只改 profile `package.json` 中三项依赖并运行 `pnpm install`；不修改 `cordis.patch.yml` 内容、不改变 `dsh.profile.bundles` 顺序、不启停插件、不重启 DSH。

**Q：怎么预演而不写入？**
A：运行 `node patch-apply.js --profile <profile目录> --dry-run`，只打印计划改动。

**Q：apply 失败了怎么办？**
A：在外部终端运行 `rollback.bat`。它会从 `.compat-fix-snapshot` 恢复四个配置文件，并用 `pnpm install --frozen-lockfile` 还原依赖树。

**Q：如何指定别的版本或 profile？**
A：`--target-version 0.2.3` / 环境变量 `DSH_TARGET_VERSION` 指定版本；`--profile <dir>` 或 `DSH_PROFILE_DIR` 指定 profile；DSH 自带 Node/pnpm 路径可用 `DSH_NODE_EXECUTABLE` / `DSH_PNPM_CJS` 覆盖。

**Q：快照在哪，可以删吗？**
A：在 `<profile>\.compat-fix-snapshot`。确认修复稳定后可手动删除；删除后 `rollback` 无法恢复旧版本。

## English

**Q: What problem does this fix?**
A: When the DSH host has been upgraded while the desktop profile dependency tree stays on older versions, official packages or third-party plugins can fail peer-range checks. The tool aligns `@deepseek-ai/dsh-webhook`, `@deepseek-ai/dsh-client-ui-settings` and `@deepseek-ai/dsh-client-ui-slots` to the host version (default `0.2.2-rc.5`) while leaving other dependencies and bundle order untouched.

**Q: Will it touch my plugins or configuration?**
A: No. It only rewrites three dependencies in the profile `package.json` and runs `pnpm install`; it does not edit `cordis.patch.yml`, reorder `dsh.profile.bundles`, start/stop plugins or restart DSH.

**Q: How do I preview without writing?**
A: Run `node patch-apply.js --profile <profile-dir> --dry-run`; it only prints planned changes.

**Q: What if apply fails?**
A: Run `rollback.bat` in an external terminal. It restores the four configuration files from `.compat-fix-snapshot` and reinstalls dependencies with `pnpm install --frozen-lockfile`.

**Q: How do I target another version or profile?**
A: Use `--target-version 0.2.3` / `DSH_TARGET_VERSION` and `--profile <dir>` / `DSH_PROFILE_DIR`. Override the bundled Node/pnpm paths with `DSH_NODE_EXECUTABLE` / `DSH_PNPM_CJS`.

**Q: Where is the snapshot and can I delete it?**
A: `<profile>\.compat-fix-snapshot`. Delete it manually once the fix is confirmed stable; after deletion `rollback` can no longer restore the old versions.
