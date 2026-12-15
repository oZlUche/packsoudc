# P06-3 只保留一份遗失行囊 · claude-1 简报

2026-12-15 · [P06 并行执行单](P06-parallel.md) · [P06 规则与 C1～C12](P06.md) · 认领记录 [工作中/claude-1/P06-3.md](工作中/claude-1/P06-3.md)

## 交接信息

| 项 | 内容 |
|---|---|
| 任务与轮次 | P06-3 r1，线程 `claude-1`，会话 `dba74863` |
| 分支与父版 | `collab/p06-3-loss`，父版 `5b83712af`（P06-2 可玩代码） |
| 二线模块 | 按代码 SHA `c4d7c74c5` 引入 `core/run/p06_loss_selector.gd`、`tests/run/test_p06_loss_selector.gd` 与两个 UID（不带认领文件和别的历史）；再按检验线已复测的 QA-Selector-Blank 修复 `f263125d3` 换上这两个文件（纯空白定义 ID 判 `invalid`），没有自己改 |
| 代码 | `b41311ea1` + `e123155b5`（名单去掉不进随机来源件、记录倒下的点与危险度、接入空白 ID 修复） |
| PR | [#1407](https://github.com/oZlUche/packsoudc/pull/1407) → `collab/p06-2-protection`，候选，勿合并 |
| 开关 | 设置 → 开发 →「P06 托付试验」（`GameSettings.p06_entrust`，默认关）。关着时不走选择，结算与 P06-2 相同 |
| 下一项 | P06-4 同章追索，从本分支的可玩提交接着做 |

## 玩家能看到什么

战败结算账单多一行「遗失行囊」：

- 选中：写那件的名字，加「（下次同一章可找回）」。
- 已有一份没找回：写「已有一份没找回，这次没留」。
- 清单对不上：写「清单对不上，这次没留」。
- 没有候选：不加这一行。

## 规则落地

- **候选名单**：`data/authoring/balance/p06_loss.json`，`eligible` 初试为稀有及以上的武器、盾、防具，不含只能打造的「不进随机来源」件（310 规定别处不点名），共 103 个；`chances` 为 3。作者改数不改代码。读不到配置就是空名单：不选，结算照常。`GameFlow.lost_pack_rules` 可以在测试里直接换。
- **投影**（`core/run/p06/lost_pack.gd`，`P06LostPack.attach`）：只在开关开着、战败、这一局没结算过时走。
  - 输入是 `RunResult.lost_items`，也就是 `destinations` 里 `target == "lost"` 的实物（P06-2 起托付、牺牲、归架、匣消耗都不在里面）。
  - 每件一行：`item_key` = 局 id + `#` + 六位局内编号（编号随远征存档走，读档不变）；`value` = `ItemValue.of(def)` 基础价值；`is_equipment` 看 `weapon` / `shield` / `armor` 标签，金币、消耗品不是装备；`unprotected_loss` 按去向。
  - 调二线 `select_loss(rows, eligible, meta.has_lost_pack())`，不另写筛选。
- **选中后**：
  - 先核对归属：那一件只能在未保护损失里出现一次，且不在带出、托付、牺牲、归架任何清单里。对不上就停下这一笔，结果记 `invalid`，那件照旧是损失，不移交。
  - 对得上：那一件去向改成 `lost_pack`，从 `lost_items` 挪到 `lost_pack_item`，每件仍只有一个去向。
  - 记录（`record_of`）：`key`、`def`、`item`（原件 `to_dict`，清掉局内临时层，永久属性如品质、词条、附魔、耐久照旧，位置朝向归零）、`run_id`、`chapter`、`node`（倒下的点）、`danger`（那个点的 `MapNode.danger`，给 4A 选相近危险的落点）、`difficulty`（难度级）、`lost_at`、`chances`、`status: active`。
- **入账**：`MetaState.absorb` 战败分支里写进 `MetaState.lost_pack`，与结算同一次存档。已有一份不覆盖。
- **存读**：`lost_pack` 没有不写键，旧档逐字节不变。读档时整数还原，那件走一遍 `ItemInstance.from_dict` 再写回，往返逐字相同。旧档没有键就是没有行囊，不补物。读不懂的（缺字段、定义没了）原样留着，照样算已有一份，挡住下一份。
- **独有占用**（`UniqueItems.owned_ids`）：行囊里那件算已有，商店、奖励、事件都不会再给第二件独一物。没给定义库、只看局外时也算。顺带补上包架：P06-2 的旧背包在包架上也算已有。
- 历史记录 `RunResult.to_dict` 有行囊时写 `"lost_pack": <def id>`。

## 给 P06-4 的样本

| 样本 | 测试 | 内容 |
|---|---|---|
| 真实可重载记录 | `run_c5_defeat`、`run_save` | 甲托付、乙留匣、丙（地上合格装备，品质 1、带临时层）战败 → 丙 `lost_pack`，局外记录 key 为丙，品质在、临时层无；存读两次逐字相同 |
| 无候选对照 | `run_none` | 名单空 → `none`、无记录、不写键、账单不加行，照常记一次战败；开关关着 → 不选、照常损失 |
| 有效旧记录再败 | `run_again` | 第一败留一份；第二败 `pending`，旧记录原样，这次的照常损失，账单写「这次没留」 |
| 多个候选 | `run_many` | 名单内取基础价值高的；同定义两件取键小的；名单外更贵的照常损失 |

P06-4 读 `MetaState.lost_pack`：`chapter`、`danger` 直接是 4A 的 `loss_chapter`、`loss_danger`，`chances` 给机会，`status` 给状态，`item` 用 `ItemInstance.from_dict` 还原原件。

## 自测

| 范围 | 命令 | 结果 |
|---|---|---|
| 本卡 `tests/run/test_p06_lost_pack.gd` | `godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_lost_pack.gd` | 45 项通过 |
| 二线模块测试 | 同上，`/test_p06_loss_selector.gd` | 通过（含空白 ID 修复的新增用例） |
| 相邻套件 | `/test_p06_`（6 个）、`test_sealed_items`、`test_unique_281`、`test_result*`、`test_game_flow`、`test_fonts_168`、`test_no_bare_text_226`、`test_p04_formal_loop`、`test_jimie*`、`test_safe`、`test_theme` | 19 个套件 1644 项全过 |
| 全量 | `GODOT=/usr/local/bin/godot bash tools/test.sh --full` | `b41311ea1`：60311 项断言，1 项未过，SCRIPT ERROR 0，非预期 ERROR 0，退出 1。未过的是 `test_fusion_reform_c`「不进随机来源件别处没点名」：名单写进了 18 个只能打造的件。`e123155b5` 把它们去掉，并复跑 `/test_p06_`、`test_fusion_reform_c`、`test_unique_281`、`test_sealed_items`、`test_result*`、`test_game_flow` 共 12 个套件 1218 项全过；改完没有再跑全量 |
| 静态检查 | `bash tools/warnings.sh` | 本分支新代码 0 条（只有 main 原有 `bake.gd` 3 条，修复在 #1364） |

**截图**：中英中号战败账单各一张，在 [evidence/2026-12-15-p06-3-lost-pack](../../reports/testing/evidence/2026-12-15-p06-3-lost-pack/)（960 宽 JPG）。重放：`xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/protection_shot.gd -- <目录> zh|en`。

## 没做和待定

- **名单口径**：初试按「稀有及以上的武器、盾、防具」生成，含独一红武。要换口径请 Codex 定。
- **`invalid` 的玩家说明**：账单只写「清单对不上，这次没留」，那件照旧算损失。要不要另给入口或补偿，请 Codex 定。
- **战败页分「已保住」「可追索」「已损失」逐件列原因**：这一版只加账单一行，没有逐件清单页。P06.md 第 21 行的完整战败页留给后续界面卡。
- **三档字号与真人实机**：只截了中英中号，待统一验证。
