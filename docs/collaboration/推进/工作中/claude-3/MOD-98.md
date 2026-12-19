# MOD-98 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m98) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-98 出发失败后保留食堂备餐 · r1（三线第十一次续单第五单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `1eb5b224`
- 认领时间：2026-12-18T01:42:27Z
- 基线 SHA：`cdf45afab27acacf718c587d548c31f55b5d5f6d`（#1797 MOD-05；`core/meta/mod_05/`、真实食堂与出发主流程只读）
- 配套测试：无外置配件
- 远端分支：`collab/mod-98-meal-depart-r1`，草稿 PR 目标 `collab/mod-05-camp-r1`，候选勿合并
- 前卡：MOD-93（#1966）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-98-evidence/`；新增 `core/run/mod_98/`、`tests/**/test_mod_98_*`、`tools/mod_98_*` 与对应 UID
- 交件点：depart_meal 的操作清单与出发成功回执绑定；出发前只读验证锅内材料与摆位；按趟提交一次；取消或出发失败保留备餐；单独消费食堂结果，不改出发主流程。接线人：一线（出发入口）

## 交付

- 可测提交：`1b0d6c158`（基线 #1797 `cdf45afab`）
- 新增：`core/run/mod_98/` —— `Mod98Meal`（`quote` / `digest` / `verify` / `receipt_of` / `commit`）、`Mod98Run`（存读 `mod98`：已执行的趟与操作单；`HOST_POINTS`）；测试 `tests/run/test_mod_98_meal_depart.gd`；工具 `tools/mod_98_meal_depart.gd`；证据 [table.md](MOD-98-evidence/table.md)
- MOD-05、真实食堂与 `GameFlow.begin` 一行没改（代码与注释避开字库缺字「餐」，写作「饭」）

### 报单与回执

- 出发前 `quote`（只读）：这一趟吃不吃（原 `meal_snapshot`）、本趟效果、照格摆的格子与菜单、教学章、MOD-05 `depart_meal` 操作单、锅的摘要（锅的材料与摆位、照哪份菜单、开过饭标记、上次吃饭、照格摆时仓库能凑出的格、设施、教学、开关）
- `verify`（只读）：摘要不同 = `stale`（报价后换格、换料、设施或开关变了）
- 出发后 `commit(flow, snap, chapter, book, ticket, receipt)`：这一趟已执行 → `done`（回原操作单，不再动）；回执失败 / 没有回执 → `failed`；回执是别的趟 → `trip`；过期 → `stale`；都不动食堂、不记账。通过才经 MOD-05 宿主 `depart_meal` 照单执行一次（照格摆时与原出发一样设 `active`），按趟记账
- 取消：不调 `commit`，什么也不动；关项、设施未开、教学章、无饭：操作单按原规则（空或只清上次吃饭），出发照常

### A2 对照（真实出发 begin，同一摆法；全表见证据）

| 场景 | 操作单 | 候选结果 | 与原出发 |
|---|---|---|---|
| 有饭（开过饭） | record_eaten, clear_pot | 锅 2→0，开过饭清，上次吃饭 free | 锅、仓库、上次吃饭、标记、本趟效果一致 |
| 空饭 | clear_last | 上次吃饭清掉 | 一致 |
| 照格摆 | load_cells, record_eaten, clear_pot | 仓库摆锅再吃 | 一致 |
| 出发失败（付不起收费预设，begin 返回 null） | 同有饭 | `failed`，锅 2→2 | 原失败也不动 |
| 报价后换格 / 换趟回执 | 同有饭 | `stale` / `trip`，不动 | — |
| 关项 / 设施未开 / 教学章 | 空 | 执行（无操作），出发照常 | — |
| 失败 → 重读 → 成功；成功 → 两轮重读 → 同趟重试 | — | 只执行一次；重试 `done`，新放进锅的不被吃 | — |

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_98 test_mod_05 test_canteen`（`1b0d6c158`） | 通过 529 项、4 个套件（本卡 26） | 0 |
| `godot --headless --path . --script res://tools/mod_98_meal_depart.gd -- --out …` | 9 行对照表 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 基线 12 条（`tools/field_kit/` 11、`run_module.gd` 1），本卡 0 | — |
| 字集核对 | 无缺字（「餐」已改「饭」） | — |
| `bash tools/test.sh`（快速层，`1b0d6c158` 独立工作树） | 通过 60799 项断言、442 个套件；实际退出码 1，只来自基线（12 条基线警告（`tools/field_kit` 11 + `run_module.gd` 1） + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式出发入口把 begin 里的食堂段换成 `commit`（一线接）；出发界面的提示；账本放进局外存档的位置

### 想请 Codex 定的四点

1. 报价后锅变了（换格、换料）一律 `stale`，要求重新报单，不自动按当下锅执行 —— 照这样？
2. 趟号由宿主给（例：存档 + 第几次出发），同趟只执行一次 —— 可以？
3. 出发成功但 `commit` 因过期被拒时，这一趟按没吃（锅留着），本趟效果已带进局 —— 宿主应在 begin 前复核，避免出现这种情况；要不要另加「出发前必须 verify 通过才放行」的门？
4. 账本只记趟号与操作单（不记锅的明细）—— 够用？
