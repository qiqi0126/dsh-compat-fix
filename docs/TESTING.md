# 测试说明 · Testing

## 简体中文

| 检查项 | 命令 | 结果 |
| --- | --- | --- |
| Node 自测 | `node --test tests/selftest.mjs` | **3 / 3 通过** |
| JavaScript 语法 | `node --check patch-apply.js`、`node --check verify.js` | 通过 |
| PowerShell 语法 | `Parser::ParseFile` 解析 `apply.ps1`、`rollback.ps1` | 0 错误 |
| 真实 DSH profile apply/rollback | 发布前未执行 | 应由用户关闭 DSH 后在外部终端手动运行 |

自测覆盖：

1. `patch-apply.js --dry-run` 只报告改动，不写文件。
2. `patch-apply.js` 对齐三项依赖、保留其它依赖字段，重复执行返回 “already at the target state”。
3. 基于临时 profile：模拟快照、安装后的 `node_modules` 版本与 `verify.js` 通过；修改 `dsh.profile.bundles` 顺序后 `verify.js` 以退出码 2 报告 `DRIFTED!`。

## English

| Check | Command | Result |
| --- | --- | --- |
| Node self-test | `node --test tests/selftest.mjs` | **3 / 3 passed** |
| JavaScript syntax | `node --check patch-apply.js`, `node --check verify.js` | passed |
| PowerShell syntax | `Parser::ParseFile` on `apply.ps1` and `rollback.ps1` | 0 errors |
| apply/rollback on a real DSH profile | not run before publication | run manually in an external terminal with DSH closed |

The self-test covers: (1) `patch-apply.js --dry-run` reports changes without writing; (2) `patch-apply.js` aligns the three dependencies, preserves other fields and returns “already at the target state” on repeat; (3) with a temporary profile, snapshot simulation, installed `node_modules` versions and `verify.js` pass, and reordering `dsh.profile.bundles` makes `verify.js` exit 2 with `DRIFTED!`.
