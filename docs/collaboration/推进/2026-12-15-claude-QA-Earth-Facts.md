# QA-Earth-Facts · 战后反馈不再压住时间轴（修复线）

记录 [QA-Earth-Facts](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Earth-Facts.md) · 候选 `collab/p07-1d-earth-events-r1` `3bb50fcd0`（一线 P07-1D，[#1476](https://github.com/oZlUche/packsoudc/pull/1476)）· 修复分支 `fix/QA-Earth-Facts` → `collab/p07-1d-earth-events-r1`。版式按[主 Codex 裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#earth-footer)：A 为主、B 兜底。

## 原因

- `BattleView._build_footer` 把战后反馈放在底栏左半、竖向居中。底栏高度只按「继续」键定（88）。
- 大地守护那一行加进同一块后，块比底栏高（英文大号 134），往上压住时间轴和播放键的下沿，往下伸出铜面板。
- 根竖排里给棋盘让位的空白已经是 0，底栏没法长高。

## 改了什么

- `ui/battle/battle_view.gd`
  - 底栏两半各一块 `BattleFactsBox`：左半是原反馈（`facts_box()`），右半是大地守护（新增 `earth_box()`，节点名 `EarthFacts`）。「继续」位置不动。
  - 每块装进本侧的卷框（`ScrollContainer`：横向关，竖向自动）。框的位置由新增的静态函数 `BattleView.facts_rect(half, need, bar, left)` 算：
    - 宽不超过本侧减 `FACTS_GAP`，高不超过底栏，竖着居中。
    - 左块贴「继续」靠右，右块贴「继续」靠左。
    - 内容高出才加卷动条的宽（`FACTS_BAR` 至少 8）。
  - 超出只在本侧卷动。点击也只落在卷框里。没有事实时整块藏起来，不接输入。
  - `_finish` 里原反馈和大地那几对分别交给两块；`play` 重播时两块都清掉。
- `ui/battle/battle_facts_box.gd`：原反馈键（Button）也按 `wrap_width` 折行，和大地那一行同一条规则。英文大号下原反馈「…stopped 961 damage」原来会伸进「继续」的范围。
- 一线的界面测试 `test_p07_earth_events_ui._earth_rows` 和工具 `tools/p07/earth_events_shot.gd`：取大地那一行改从 `earth_box()` 取。
- 字号、战记行数（`LOG_HEIGHT`）、反馈文字都不变。

## 验证

**实机工具** `tools/qa/earth_facts_shot.gd`。和 `earth_events_shot.gd` 走同一条正式开局路线，跳到结尾后：

- 量左右两块：不出底栏，不压时间轴、播放键和「继续」，左块在「继续」左边、右块在右边。
- 右块装不下时，检查有卷动条；大地那一行不比框宽。
- 真点四下（按下和松开，看信号）：时间轴左段下沿、时间轴中段下沿、播放键下沿、原反馈第一行。点原反馈前先跳回结尾。
- 有问题时打印 BAD，退出 1。
- 窗口在游戏开好后再改尺寸：1600×900 对应 16:9（画面 1777×1000），1600×1000 对应 16:10（画面 1600×1000）。

| 组合 | 结果 |
|---|---|
| 中英 × 小中大 × 16:9 / 16:10，有传递（12 组） | 全部退出 0、BAD 0，四下点击都收到 |
| 中英大号 × 16:9 / 16:10，无传递（4 组） | 全部退出 0，右块藏起来，原反馈照常可点 |
| 英文大号有传递 | 右块 3 行，内容 98 高、框 88 高，出现卷动条；左块折成 2 行，72 高 |

明细在 [after_matrix.txt](evidence/2026-12-15-qa-earth-facts/after_matrix.txt)。截图（缩到 960 宽）：[英大 16:9](evidence/2026-12-15-qa-earth-facts/en_large_1600x900_earth.jpg)、[英大 16:10](evidence/2026-12-15-qa-earth-facts/en_large_1600x1000_earth.jpg)、[中小 16:9](evidence/2026-12-15-qa-earth-facts/zh_small_1600x900_earth.jpg)、[中大无传递 16:10](evidence/2026-12-15-qa-earth-facts/zh_large_1600x1000_plain.jpg)。

**对照旧代码**。同一工具在 `3bb50fcd0` 上运行，只把两块都指向原来那一块：

- 英文大号 11 处问题：压住时间轴 15、播放键 15、「继续」30，出底栏；时间轴左段下沿点不到。
- 英文中号 8 处问题。

见 [before_3bb50fcd0.txt](evidence/2026-12-15-qa-earth-facts/before_3bb50fcd0.txt)。

**单元套件** `tests/ui/test_qa_earth_facts.gd`，17 项：`facts_rect` 的边界；原反馈键超宽折行、宽够了不折；大地那一行仍在。

| 命令 | 结果 |
|---|---|
| `-- test_qa_earth_facts` | 17 通过 |
| `-- test_p04_facts` / `-- test_p07_earth_events`（含界面） | 77 / 96 通过 |
| 战斗画面相关 12 个套件（screens_157、replay_controls_167、battle_coach、battle_experience、panels_nine_255、ui_motion_231、damage_meter_435、theme 等） | 全部通过 |
| `tools/check_scripts.gd` / `tools/warnings.sh` | 1366 个脚本 / 除 field_kit 外 0 条 |

未跑全量，未做真人试玩。
