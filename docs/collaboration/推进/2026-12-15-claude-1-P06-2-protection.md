# P06-2 牺牲匣与旅人的旧背包 · claude-1 简报

2026-12-15 · [P06 并行执行单](P06-parallel.md) · [P06 规则与 C1～C12](P06.md) · 认领记录 [工作中/claude-1/P06-2.md](工作中/claude-1/P06-2.md)

## 交接信息

| 项 | 内容 |
|---|---|
| 任务与轮次 | P06-2 r1，线程 `claude-1`，会话 `88a3ce9b` |
| 分支与父版 | `collab/p06-2-protection`，父版 `cdf7e8a84`（P06-1 可玩交接） |
| 代码 | `5b83712af`（两种包、结算去向、局外入账、拦截、账单、测试、截图工具） |
| PR | [#1403](https://github.com/oZlUche/packsoudc/pull/1403) → `collab/p06-1-entrust`，候选，勿合并 |
| 开关 | 设置 → 开发 →「P06 托付试验」（`GameSettings.p06_entrust`，默认关）；开着时新局发三只试验包 |
| 下一项 | P06-3 一份遗失行囊，从本分支的可玩提交接着做 |

## 玩家能做什么

1. 试验开关开着时，新局开局弹窗给出信使背囊、牺牲匣、旅人的旧背包，都在地上。仓库、包架、这次带进来的已有哪只就不发哪只。
2. **牺牲匣**（`sacrifice_box`，2×2 木匣，稀有（2），说明留空，不进随机来源）：放进棋盘就生效。战败时，完整在匣里的东西送回局外，匣子本身消耗。空匣战败也消耗。悬浮窗写「战败时，完整装在匣里的东西送回仓库，匣子消耗（空着也消耗）；同时只有一只生效」。
3. **旅人的旧背包**（`travelers_old_pack`，2×3 皮包，优良（1），独一，说明留空）：战败或丢在地上没带走，包体回包架。里面的东西不跟着回来，按各自位置另判。
4. 结算账单多两行：「牺牲匣送回 N 件（匣子消耗）」「回到包架 N 只」。没有就不显示。

## 规则落地

- **字段**：`ItemDef.bag_sacrifice`、`ItemDef.bag_homing`。导入器对非包写这两个字段警告；`bag_homing` 必须带 `unique` 标签，否则报错。
- **生效的匣**（`core/run/p06/protection.gd`，`P06Protection`）：棋盘上带 `bag_sacrifice` 的包里编号最小的那只。`boxed(board)` 是它覆盖格上的东西。
- **逐件去向**：仍是 `RunResult.destinations[uid].target`，每件只有一个。判定顺序：
  1. 随身 / 扎根、委托物、商人没卖的货：跳过（原有规则）。
  2. `homed`：旧背包，除非成功撤离且在棋盘上。
  3. `entrusted`：托付格里已封存的（P06-1 不变）。
  4. `carried`：成功撤离且在棋盘上。
  5. `sacrificed`：战败时在生效匣里，且能进局外（`MetaState.keeps`）。
  6. `box_used`：生效的那只匣本身。
  7. 其余 `lost`。
- **清单**：`RunResult.sacrifice_items`、`homed_items`、`box_used`（匣的定义 id）。`to_dict` 有牺牲时写 `"sacrificed": N`，没有不写键，旧历史记录不变。
- **局外入账**（`MetaState.absorb`）：牺牲和归架的先改局外编号，然后包进包架，货进仓库，仓库满了进待置入棋盘。和托付走同一条路，没有另写账本。
- **旧背包拦截**：
  - 独一：不进随机来源，商店、仓库、包架都不收（`MetaState.sell_bag` 补了独一检查，原来只在按钮上灰掉）。
  - 不能分解：`Alchemy.WHY_HOMING`。
  - 不能献祭：`FaithDef.accepts_offering` 为假、`offering_value` 为 0。
  - 不当铁匠材料：独一本来就不进材料格，测试核对了。

## 给 P06-3 的逐件清单

P06-3 读 `RunResult.destinations`：`target == "lost"` 的就是未保护损失清单。托付、牺牲、归架、匣消耗都不会出现在里面。

| 样本 | 测试 | 去向 |
|---|---|---|
| 甲从匣中远程托付、乙留匣、丙在棋盘，战败（C3） | `run_box_defeat` | 甲 `entrusted`，乙 `sacrificed`，丙 `lost`，匣 `box_used`；局外按种类甲乙各多一件，丙和匣没有 |
| 乙在匣里，成功撤离 | `run_box_extract` | 乙、匣都 `carried`；没有牺牲，匣回包架 |
| 空匣战败 | `run_box_edge` | 匣 `box_used`，账单照样写「0 件（匣子消耗）」 |
| 两只匣，各放一件 | `run_box_edge` | 编号小的那只生效：里面的东西 `sacrificed`，另一只里的 `lost`，另一只匣本身 `lost` |
| 拆堆：一摞 3 个在生效匣里 | `run_box_edge` | 整摞一个实例 `sacrificed`，局外数量 3 |
| 旧背包丢地上战败 / 背着战败 / 丢地上撤离（C4） | `run_old_pack` | 包体都 `homed`，里面的东西按位置另判；已有就不再发 |

## 自测

| 范围 | 命令 | 结果 |
|---|---|---|
| 核心 `tests/run/test_p06_protection.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_protection.gd` | 59 项通过 |
| 相邻套件 | `test_sealed_items`、`test_safe`、`test_p06_entrust`(+ui)、`test_fonts_168`、`test_theme`、`test_result*`、`test_alchemy*`、`test_altar`、`test_editor_111`、`test_content_snapshot`、`test_fusion_reform_c`、`test_unique_281`、`test_item_actions_230`、`test_bag_rack`、`test_game_flow`、`test_p04_formal_loop`、`test_score_269`、`test_no_bare_text_226`、`test_settings` | 全部通过（两处旧计数随新包更新：独一 13 → 14，不进随机来源 31 → 32；P06-1 开局弹窗 1 件 → 三只试验包） |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | `5b83712af`：60107 项断言全过，440 个套件，SCRIPT ERROR 0，非预期 ERROR 0；退出 1，唯一原因是静态警告闸门上 main 原有的 `bake.gd` 3 条（#1364） |
| 静态检查 | `bash tools/warnings.sh` | 本分支新代码 0 条（只有 main 原有 `bake.gd` 3 条，修复在 #1364） |

**截图**：中文中号 3 张，在 [evidence/2026-12-15-p06-2-protection](../../reports/testing/evidence/2026-12-15-p06-2-protection/)（960 宽 JPG）：开局弹窗、背包、战败账单（牺牲匣送回 2 件、回到包架 1 只）。重放：`xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/protection_shot.gd -- <目录> zh`（隔离存档 `user://test_shotp06p_*`）。

## 没做和待定

- **空匣的出发前预告**：现在只有悬浮窗写明空匣也消耗。出发屏或撤离前是否要单独提示，请 Codex 定。
- **嵌套**：棋盘上的包不能放进别的包，所以「匣里套包」不会发生；包放在匣覆盖的格上属于棋盘层，不算匣里。没有单独测。
- **正式获取途径**：牺牲匣和旧背包现在只有试验开关会发，来源请 Codex 定。
- **英文与三档字号的图形校验**：只截了中文中号；新增两行账单走原有账单行，按原有布局测试。待统一验证。
- **仓满待领重启后只领一次**：沿用现有入账，没有新增测试。
- 道具图待美术；真人与实机待统一验证。
