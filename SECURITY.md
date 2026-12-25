# Security Policy · 安全策略

## 支持范围 / Supported versions

| 版本 / Version | 支持 / Supported |
| --- | --- |
| 1.0.0（最新 / latest） | ✅ |
| 更早版本 / Older versions | ❌ |

## 安全模型 / Security model

工具只改写 profile 的 `package.json` 三项依赖并运行 pnpm，不触碰 bundle 顺序、不修改 `cordis.patch.yml` 内容、不修改其它插件、不自动重启 DSH。首次运行会先把关键文件备份到 profile 下的 `.compat-fix-snapshot`；`rollback` 可完整恢复。建议先关闭 DSH 再执行，避免运行中替换 `node_modules`。

The tool only rewrites three dependencies in the profile `package.json` and runs pnpm; it does not reorder bundles, edit `cordis.patch.yml`, change other plugins or restart DSH. The first run snapshots the key files into `.compat-fix-snapshot`; `rollback` restores them. Close DSH before applying to avoid replacing `node_modules` while it is running.

## 报告漏洞 / Reporting a vulnerability

请使用 GitHub 的私密漏洞报告渠道（Security → Report a vulnerability），不要为安全问题开公开 Issue，也不要在 Issue 中粘贴真实凭据、主机地址、会话 ID 或日志。

Please use GitHub private vulnerability reporting (Security → Report a vulnerability). Do not open a public issue for security problems and never paste real credentials, host addresses, session IDs or logs into an issue.

请尽量包含：受影响版本、复现步骤、影响范围、最小化脱敏后的证据，以及你希望的修复方向。

Include the affected version, reproduction steps, impact, minimized redacted evidence and any suggested fix.

## 不在范围内的内容 / Out of scope

- 需要本机已被入侵、管理员权限已丢失或恶意插件已安装才能触发的场景 / Scenarios that require an already-compromised machine, admin access or a malicious plugin
- 社会工程、物理访问或第三方软件（DSH、ToDesk、SSH 服务器、pnpm 等）自身漏洞 / Social engineering, physical access or vulnerabilities in third-party software
- 未按 README 提示配置导致的误操作 / Misuse caused by ignoring README guidance
