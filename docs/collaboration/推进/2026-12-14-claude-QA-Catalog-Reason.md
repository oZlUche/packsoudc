# QA-Catalog-Reason 修复 · Claude

2026-12-14 · [排查评论](https://github.com/oZlUche/packsoudc/pull/1354#issuecomment-7717960757)（基于 `2ddaf548d`，非阻塞工具项）· 分支 `collab/p05-3-purple`（[#1354](https://github.com/oZlUche/packsoudc/pull/1354)）· 代码提交 `2161e2b96` · **待排查 Codex 复测**

## 原因

`craft_rules.json` 的 `excluded` 只查配方存在、不和名单重复，没查原因本身。`excluded.smith_pendulum_blade` 写成 `""` 或 `"   "` 时，`CraftCatalog.audit`（导入时 `ContentImporter.validate_economy` 也调它）0 错，排除原因只剩「配置排除：」。

## 改了什么

- `core/meta/craft_catalog.gd`：`excluded` 每一项的原因必须是字符串，且去掉首尾空白后非空，否则报「excluded 里配方 X 的排除原因是空的」。导入走同一个函数，一起生效。
- `tests/run/test_p05_catalog.gd` 的 `run_negatives` 补两个隔离负例：钟摆刃原因为空串、为纯空白。已有负例和覆盖对照不动。

## 自测

| 命令 | 结果 |
|---|---|
| `-- /test_p05_catalog`（修复后） | 56 项全过 |
| 同上，`craft_catalog.gd` 退回 `2ddaf548d` | 2 项失败（就是新增的两个负例），能复现 |
| `bash tools/test.sh --full` | 62424 项里 1 项失败：静态审计「禁止固定通过」查出 B10（`751217e92`）里一处 `t.check(true, …)`，不是本修复；已在 `d9319fb57` 改成 `t.eq(up, [], …)`，`test_runner_health` 13 项、`test_p05_purple_batch` 232 项重跑全过。其余全过，SCRIPT ERROR 0，非预期 ERROR 0 |
| `bash tools/warnings.sh` | 共 0 条，EXIT 0 |

## 未测

- 编辑器里改 `excluded` 的界面提示：没有专门入口，走导入报错。
- 真人和实机：待统一验证。
