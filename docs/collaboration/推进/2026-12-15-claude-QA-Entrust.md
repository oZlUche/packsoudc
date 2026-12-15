# 2026-12-15 · QA-Entrust 四条返修（修复线）

基线：`collab/p06-1-entrust` @ `cdf7e8a84`。修复分支 `fix/QA-Entrust`，PR 指回 `collab/p06-1-entrust`。

| 编号 | 提交 | 改法 | 新测试 | 旧代码对照 |
| --- | --- | --- | --- | --- |
| QA-Entrust-Overflow | `b4672afcf` | `MetaState.absorb`：保险箱 / 带回的实物仓库放不下时先临时加页（`Warehouse.rescue`），还放不下就进待入库 `reward_pending`（原实例），不再丢弃；`got["pending"]` 计数 | `tests/meta/test_qa_entrust_overflow.gd` 19 | 13 项不过，[证据](evidence/2026-12-15-qa-entrust/mutation_overflow_cdf7e8a84.txt) |
| QA-Entrust-Gift | `add8e3d4c` | 试用配发的信使背囊打 `ItemInstance.ISSUED_KEY = "trial"`；`RunResult` 结算去向 `reclaimed`（不进带回 / 保险箱）；商店拒收（`act.issued`）；仓库 `_adopt` 不收 | `tests/run/test_qa_entrust_gift.gd` 47（撤离 / 战败各 3 轮、自己的背包照带回、商店拒收） | 旧代码下解析失败（无新常量），[证据](evidence/2026-12-15-qa-entrust/mutation_gift_b4672afcf.txt) |
| QA-Entrust-Session | `425bf0412` + `0c4fa6d87` | `RunState.session_tag`：开局和读档各新建一个，不存档；`SafeModule._plan_key` 加上它和实物完整状态（排序键 JSON 的 sha256）。重读、切回、另一局拿来的确认一律 `stale`，零变化 | `tests/run/test_qa_entrust_session.gd` 21（重读、再读、状态变、新预览送一次、重复提交不扣次数、另一局同号同位同次数） | 6 项不过，[证据](evidence/2026-12-15-qa-entrust/mutation_session_add8e3d4c.txt) |
| QA-Entrust-Coverage | `c2d30b4cd` | `test_fusion_reform_c.run_no_random_source`：不再只数 31 件，改为对照独立分组清单双向求差 + 生成池 / 图鉴检查；补三类负例（换一件总数不变、漏标、混进生成池） | 同套件 24 | 负例本身就是检查能抓错的证明 |

## 命令

```
export XDG_DATA_HOME=/tmp/gx/d XDG_CONFIG_HOME=/tmp/gx/c XDG_CACHE_HOME=/tmp/gx/k TMPDIR=/tmp/gx GODOT=/usr/local/bin/godot
godot --headless --path . --script res://tests/run_tests.gd -- entrust      # 6 套件 251 通过（含 Session 新套件）
godot --headless --path . --script res://tests/run_tests.gd -- test_fusion_reform_c   # 24 通过
bash tools/warnings.sh    # 共 3 条，全是 tools/field_kit/bake.gd 旧有的（#1364），新增 0
bash tools/test.sh --full # 见下
```

全量（`0c4fa6d87`）：通过 60119 项断言、442 个套件，SCRIPT ERROR 0、非预期 ERROR 0；EXIT 1 只来自警告闸门的 3 条 `tools/field_kit/bake.gd` INTEGER_DIVISION（基线 `cdf7e8a84` 同样有，修复在 #1364，未并进这条线）。

## 待统一验证

- 真人操作：信使托付屏换档后旧确认被拒时的提示文字（沿用 `stale` 的现有提示，没新加文案）。
- Overflow 的临时加页上限（`RESCUE_PAGES`）用满后进待入库：只在单元层测过，没走界面领取。

## 退回一：QA-Entrust-Gift 旧档仍能变现（#1411 评论 7735518697）

- 原因：`add8e3d4c` 只在发放时打 `issued` 记号；修复前存的档，配发本体没有记号，商店只看记号。来源账 `item_sources[uid]` 明示 `source=trial, def=messenger_pack`。
- 改法 `e6117debe`：`RunState.issued_by_record(inst)` = 来源账 `source == "trial"` **且** 账上 `def` 与实物一致；`RunState.backfill_issued()` 在 `from_dict` 末尾（棋盘、地上）和 `install_modules` 之后（托付格子、寄存点）各补一次记号，记号随后跟着存档。`RunResult` 回收也改用 `issued_by_record`（原来只看 source，不核定义）。自有、来源不明、账上定义不符的同款一件不动。
- 测试 `test_qa_entrust_gift.run_old_save`：开局配发 → 抹掉记号模拟旧档，另放买来的 / 无来源 / 账上定义不符的同款 → 存档 → `continue_run` → 只有配发那只补上记号；商店 `refuse_reason` 拒收配发、买来的能卖；再存再读记号还在；战败结算只回收配发那只。gift 套件 57，entrust 6 套件 261。
- 旧代码对照：4 项不过，[证据](evidence/2026-12-15-qa-entrust/mutation_gift_old_save_2cd706e4e.txt)。
- 待统一验证：真实商店界面拖上秤的提示（服务层已拒，界面沿用 `act.issued` 文案）。
- 全量（`e6117debe`）：通过 60129 项、442 个套件，SCRIPT ERROR 0、非预期 ERROR 0；EXIT 1 仍只来自 bake.gd 的 3 条旧警告（#1364）。
