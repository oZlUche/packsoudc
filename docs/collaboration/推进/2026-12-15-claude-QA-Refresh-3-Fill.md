# QA-Refresh-Pending（再退回）、旧档兼容、QA-Fill-Source、QA-Fill-Stale

- 来源：#1375 评论 7729111626（Pending 再退回）、7729115138（4e677a130 旧待选兼容）；#1384 评论 7729188543（QA-Fill-Source）、7729226133（QA-Fill-Stale）。
- 刷新：`collab/p05-4-refresh` 代码 `5e2d9d93c`。补槽：`collab/p05-5-fill` 先并入刷新线（`e6697f92b`），代码 `ac8f3075a`。候选：刷新 `5e2d9d93c`，补槽合流 `ac8f3075a`（开发页同一个）。

## QA-Refresh-Pending（再退回）

原因：`hold_matches` 只比两份报价是否相同，没核对报价里写的是哪件；凭据被删或挪到别件时，真正付费的那件没保护、能卖。

改法：
- `key_matches`：报价前四段（操作号、编号、定义、选位）与待选记录、目标实物逐项一致才通过。
- 读档 `reconcile`：有待选时不动凭据；待选和报价里提到、身上没凭据的件挂 `process_guard`（只防卖、不算凭据，`hold_matches` 不认），收尾时摘掉；写失败撤回也恢复它。

## 旧档兼容（4e677a130 付费的待选）

那一版凭据是整数操作号。`hold_matches` 认它的条件：整数等于待选操作号、全仓库只有这一件挂保护，且完整报价、编号、定义、选位、快照都对得上 → 保留换新；两件都挂或待选没有完整报价 → 只许留旧。不从待选编号补挂。

## QA-Fill-Source

原因：`AffixFill.plan` 不看来源能不能算主属性；src 为未知值或旧夹具 loot（bloodletter 不在 loot 点名清单）时主属性为空，照样扣 40 金 20 尘、写入值 0 的词条。

改法：`plan` 里 `stat_for(def, src)` 为空或来源不在白名单 → `fill.src_bad`；提交走同一份 plan，一并拒绝，零变化。

## QA-Fill-Stale

原因：`submit` 只看报价操作号 ≤ `process_ops` 就说「已经做过」。

改法：还要报价里的补槽次数（第 3 段）≤ `fill_ops` 才是 `fill.stale`；只被刷新占了操作号 → `refresh.quote_changed`。

## 测试

- `test_p05_refresh.run_pending_hold`：新增「A 的凭据挪到 B、待选改指 B（报价仍写 A）」；四种改坏 × 两种仓库顺序，付费的 A 都卖不掉；读档不给 A、B 补挂凭据。
- `test_p05_refresh.run_pending_legacy_hold`：唯一整数凭据 → 换新写到 A、不重扣；两件整数 / 无完整报价 → 只许留旧，词条不变、保护摘掉。
- `test_p05_fill.run_source`：other、loot 预览和提交都 `fill.src_bad`、零变化；对照 real、无词条旧物照常补且值 > 0。
- `test_p05_fill.run_stale_text`：预览补槽 → 刷新留旧 → 交旧报价 = `refresh.quote_changed` 零变化；真补过再交 = `fill.stale` 不重扣。原有重复扣费负例保留。
- 改坏证据：`evidence/2026-12-15-qa-refresh/mutation_identity_7bc29086e.txt`（7bc29086e 版 32 项失败）；`evidence/2026-12-15-qa-fill/mutation_old_affix_fill.txt`（旧 affix_fill 7 项失败）。

| 命令 | 结果 |
| --- | --- |
| `-- /test_p05_refresh`（`5e2d9d93c`） | 608 通过，EXIT 0 |
| `-- p05_fill`（`ac8f3075a`） | 336 通过，EXIT 0 |
| `bash tools/test.sh --full`（`ac8f3075a`） | 63620 项 / 462 套件全过，未覆盖 0，SCRIPT ERROR 0，警告门 0，EXIT 0 |
| `bash tools/warnings.sh` | 共 0 条 |

## 待统一验证

无界面改动；真机待统一验证项沿用上一份简报。
