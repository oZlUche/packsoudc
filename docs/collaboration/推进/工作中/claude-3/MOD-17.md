# MOD-17 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m17) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-17 协防与军功牌换位预览独立 · r1（三线，MOD-15 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `e9671748`
- 认领时间：2026-12-17T15:32:03Z
- 基线 SHA：`6c10b052326bd23271088a69682a8977a1e8504e`（L1-20）；对照 L1-21 `4f1d4568bf312d1d2a7e99d9871a2ded363b68f7`（独立副本，只取本卡最小文件）
- 远端分支：`collab/mod-17-marcus-rules-r1`，草稿 PR 目标 `collab/p07-l1-20-marcus-guard-run-r1`，候选勿合并
- 前卡：MOD-15（#1824）代码、记录、证据已交，只差快速层补记（局部暂停点）；T39（#1822）同
- 允许写入范围：本文件与同级 `MOD-17-evidence/`；新增 `core/run/mod_17/`、`tests/**/test_mod_17_*`、`tools/mod_17_*` 与对应 UID。万神院、公共拖放、战斗内核、存档与设置只读
- 交件点：A1 实战协防（marcus_guard 开关，start / active / attach，同一盾组比预览与实战）；A2 背包预测（honor_preview 开关，L1-21 副本 begin / fresh / predict，清旧预测）；两版分别真实验证 + 计数替身四组合与缺服务

## 交付

- 可测提交：`d70319b1c`（基线 L1-20 `6c10b0523`）；L1-21 `4f1d4568b` 临时工作树只拷入 `core/run/mod_17/` 与探针，不入库
- 新增：`core/run/mod_17/` 五个脚本 —— `Mod17Keys`（`combat.marcus_guard`、`items.honor_preview` 两键，旧设置键 `marcus_guard` / `honor_preview`，原默认关，按文件查在不在、取服务）、`Mod17Config`（未配置沿用宿主交来的旧设置值、坏值只停本项、不在 = absent、未知键原样留；规则层不读设置）、`Mod17Guard`（A1）、`Mod17Honor`（A2，拖动现场包装 `Mod17Honor.Drag`）、`Mod17Run`（快照存取、`HOST_POINTS`）；测试 `tests/run/test_mod_17_switches.gd`（66 项）；证据 `MOD-17-evidence/`（`table.md`、`test_mod_17_l121_probe.gd.txt` 24 项）
- 两版同一套：服务一律 `load(文件)`，不写另一版的类名、不读本版可能没有的 RunState 字段；宿主、万神院、公共拖放、战斗内核一行没改

### A1 实战协防（L1-20 真服务）

- 出发时一次：`Mod17Guard.start(run, cfg, tutorial)` 把本表有效值交给原 `start`，服务再判马库斯本人、非教程章；出发后改配置这一趟不变；旧档没有标记 = 原规则
- 编译：`attach` 只在这一局有协防时转给原服务（预览与实战同一条路）；规则全是原服务：主盾全额 + 副盾之和 40%、与独立来源取高、平手归独立
- 关：不挂、回到原格挡 5；不清盾、不动军功、不改敌人与别的角色；改信前后只看角色
- 撤副盾、加回、独立层获胜、无盾、重复编译：只记一个有效来源，一次受击一条事件（见 table.md）

### A2 背包预测（L1-21 真服务）

- 开：`begin` / `predict` / `line` 原样转给 `P07MarcusHonorRun`，同名不同实例按实例算新增 / 保留 / 失去，空格前后原样
- 关：不建现场、不估算；拖着关掉 = 当场清掉并作废，再开也要重拿（新现场）；换局、非法落点（宿主把原拖放判断交进来）、回原位、换角色、换点数、棋盘变了都清旧预测
- 不改放置结果、不记点、不写档、不动随机数；军功点数照读（新累计不归本卡）

### 资格与存档

- 资格：协防 = 本表开 + 马库斯本人 + 非教程章（原服务判）；预测 = 本表开 + 马库斯 + 拿的是军功牌（原服务判）
- 存档：协防标记仍是原服务写的 `marcus_guard`；预测无存档；本层只拥有 `run.module_inputs["mod17"]`。两版 `RunState.to_dict` 不存 `module_inputs` → 宿主带 `save_of` / `load_into`（读档两轮已核）

### 交一线的调用点（`Mod17Run.HOST_POINTS`）

- L1-20：`GameFlow.begin` 的 `P07MarcusGuardRun.start` → `Mod17Guard.start`；`RunState.compile_player` 的 `attach` → `Mod17Guard.attach`；背包 / 战前那一行 `view_of` → `Mod17Guard.view`
- L1-21：背包面板拿起 → `Mod17Honor.begin`；悬停合法 / 不合法落点 → `Mod17Honor.predict(drag, run, at, legal, cfg)`；纸签与同屏几行 → `line`（rows / marks 只在有预测时画）；放下 / 取消 → `finish`；地图入口 `settings.honor_preview` → `Mod17Config.from(raw, {"honor_preview": ...})`
- 两版：出发冻结 `Mod17Run.stamp`，存读带快照

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_17`（L1-20，`d70319b1c`） | 通过 66 项断言 | 0 |
| 同上 `-- test_layering` | 通过 12 项 | 0 |
| 同上 `-- test_mod_17`（L1-21 `4f1d4568b` + 本目录 + 探针） | 通过 24 项断言 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd` INTEGER_DIVISION，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`d70319b1c` 独立工作树） | 通过 67243 项断言、486 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖

- 两项在同一局同时真跑：两版各缺另一项的服务，只能替身核路由，等一线最终组合再验
- 正式窗口的键鼠拖动、中英、窄窗：本卡不改界面，接线版验证

### 想请 Codex 定的四点

1. 两键名 `combat.marcus_guard`、`items.honor_preview`，未配置沿用旧设置 `marcus_guard` / `honor_preview` 的值（原默认关）—— 照这样？
2. 拖着关掉后再开，旧现场不复活、必须松手重拿；非法落点只清预测不作废现场 —— 照这样？
3. 「非法落点」由宿主把原拖放的判断交进来（本层不自己判放置）—— 照这样？
4. 协防出发后改配置这一趟不变（同原候选开关），存档里协防标记仍归原服务、本层只存配置快照 —— 照这样？
