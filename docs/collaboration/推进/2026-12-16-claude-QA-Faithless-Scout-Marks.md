# QA-Faithless-Scout · L1-08 暗记与抢先一步：牌面图标、截图残留提示、抢先测试告警（修复线）

- 记录：[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 的「L1-08 暗记与原牌图标」「L1-08 抢先补验」两节。
- 分支：`fix/QA-Faithless-Scout-Marks`，从 `collab/p07-l1-08-andreus-rush-run-r1` 的 `31bd4c5e1` 切出，PR 回该分支（不合并）。
- 可测：`5c54d3a2a`。
- 证据：[evidence/2026-12-16-qa-faithless-scout-marks/](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-marks/)。

## 原因

1. **圆章是空的。** L1-08 从 L1-06 `3c2bc9731` 切出，不带 L1-07，也就没有 #1545 的牌面图标接入。四张专属牌（谈判、暗记、抢先一步、讨个价）圆章都空，名字下也不写常驻 / 主动。
2. **「挑一个出生点」残留。** 与 L1-07 同一个原因。两个截图工具出发时没在出发页选出生点，地图因此说了这句；随后工具直接在流程上设了出生点，这句卷轴还挂着，挡在第 1、2 帧上。正常出发必须先在出发页插旗选出生点（`can_depart` 不放行），地图进场就站在出生点上，不会说这句。记录里「未确认常规手动流程残留提示」：手动流程不会出现。
3. **抢先测试告警。** `tests/ui/test_p07_andreus_rush_run_rush_flow.gd` 第 149 行 lambda 参数名 `result`，与同一函数后面声明的 `var result` 同名，告警 `CONFUSABLE_LOCAL_DECLARATION`。只是测试变量重名，不是战斗错误，套件照常 EXIT 0。

## 改动

1. **牌面**：照 #1545 / #1579 接入，是同一段代码。
   - 圆章放 `level/faithless_<id>` 图（`P07FaithlessRun.card_icon`），名字下写「常驻 / 主动」（`card_kind`，文本键 `k_01P2/k_01P4/k_01S1/k_01S2`）。
   - 图标不接鼠标，点牌照常。
   - 谈判、讨个价两张图与 #1545 是同一份文件。
   - 新画暗记：两侧短箭头指向一处叉形记号。新画抢先一步：表盘加前进双箭头。都是 56 与 @2x 112，白色图形，游戏里染墨；脚本见证据 `make_marks_rush_icons.py.txt`。
2. **截图工具**：`tools/p07/p07_andreus_rush_run_shot.gd`、`p07_andreus_rush_run_rush_shot.gd` 设完出生点后先收掉那句卷轴，并写明原因。截图内容和原来同一场。
3. **告警**：第 149 行参数改名 `res`。

## 测试

**新测 `tests/ui/test_qa_marks_card_ui.gd`（17 条）**：

- 这条分支接好的四张专属牌就是 `WIRED`。
- 中英两语下，每张圆章都有图，名字下写常驻 / Passive 或主动 / Active。
- 图不接鼠标。

| 情况 | 结果 |
|---|---|
| 新测 | 17 全过 |
| 含 faithless 的 5 个套件 | 637 全过 |
| 含 andreus_rush_run 的 2 个套件 | 111 全过 |
| 含 andreus_opener 的 1 个套件 | 188 全过 |
| rush_flow（改名后） | 50 全过 |
| `check_scripts` | EXIT 0（[suites.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-marks/suites.txt)） |
| 告警 | 改前 4 条（bake.gd 3 + rush_flow 1），改后只剩 bake.gd 3 条基线（[warnings.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-marks/warnings.txt)） |
| 截图工具 | 两个工具 × 中英 × 大小号都 EXIT 0 |

截图都是 960 宽，共 32 张：

| 截图 | 看点 |
|---|---|
| `p07_marks_*_1_slot6`、`p07_rush_*_1_slot12` | 四张专属牌圆章有图，写常驻 / 主动 |
| `p07_marks_*_2_map`、`p07_rush_*_2_prebattle` | 没有「挑一个出生点」 |
| 其余 | 与原来同一场 |

变异（每个只改一处，跑完还原，[mutations.txt](../../reports/testing/evidence/2026-12-16-qa-faithless-scout-marks/mutations.txt)）：

| 变异 | 改了什么 | 失败 |
|---|---|---|
| no_icon | 图名指向不存在的图 | 16 / 17 |
| no_kind | 不写常驻 / 主动 | 8 / 17 |

## 请 Codex 定

1. **抢先选武器的选中样式**（「抢先补验」里「两件装备按钮的选中差别较小」）。
   - 现状：选中件只是线色深一档（`KEY_HOVER`）、字从浅墨变正墨；悬停任何一件也是同一深线。所以鼠标停在另一件上时，两件看起来一样。见 `p07_rush_*_3_pick`。
   - 借明（`p07_sun_run_pick.gd`）、狩猎（`p07_hunt_run_pick.gd`）的选择块是同一写法，改一处三处就不一致。
   - 选项：
     - A：选中件改成深底浅字（实心），悬停仍只换线色。三块一起改，用一个共用的选中样式。不加字。**推荐**，一眼能分，不增文字。
     - B：确认键上方加一行写当前那件，如「抢先：棍棒」。文案需定。
     - C：A + B。
   - 本单没改，等裁定。
2. **牌面文案**：暗记、抢先一步的「常驻 / 主动」沿用 #1545 的写法，英文 Passive / Active 是草稿。两枚新图是草稿，可换。

## 不在本单

- 「核缩放后额外百分点和合计是否可读、单向和双向签不挡操作」「区分辅助走图和实际鼠标进入」、差集与中断、传送、改信、换章：排查线。
- 「抢先补验」里短首动、同名实例、耐力与弹药、存退后失效选择：排查线。
