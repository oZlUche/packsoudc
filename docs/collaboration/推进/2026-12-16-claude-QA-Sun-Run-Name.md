# QA-Sun-Run · 借明同名装备辨认（修复线）

- 来源：[QA-Sun-Run](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Sun-Run.md)「同名装备辨认 · 待修订」，裁定 [acceptance#sun-live](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#sun-live)（main `7918ce0ce`）。
- 分支：`fix/QA-Sun-Run-Name`，从一线 `collab/p07-l1-05-sun-run-r1` 当前头 `a67b3ada7` 切出，PR 回该分支。不改一线开发分支。之前的 #1549（只读预览补测，基线 `080dbeb15`）照旧，两者不改同一处代码。
- 代码 + 测试：`f4f25460f`（位置），`e969b04bd`（选中高亮原格）。
- 证据：[evidence/2026-12-16-qa-sun-run-name/](evidence/2026-12-16-qa-sun-run-name/)。

## 原因

`P07SunRun.receivers` 每件武器只给 `Names.of_item` 的名字。选择键、「这一场已定：%s」和战前屏「借明：%s」都直接写这个名字。种子 38 的背包里有两把「制式短剑 / Issue Shortsword」，三枚键里两枚完全一样，玩家对不上背包里的哪一把。绑定本身用的是实例编号，没有串件。

## 改动

记录给了两种做法：同名时加所在行列，或选中时高亮原格。先做了前一种。之后 Codex 在 [acceptance#andreus-opener](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#andreus-opener)「答 P07-L1-05」第 2 条定为两种都要：同名用位置和选中高亮区分，绑定仍取实例。所以第二个提交补上了高亮。

- `core/run/p07/p07_sun_run.gd`：
  - 新 `label_of(board, inst)`：背包里同名的不止一件时，名字后面带上它此刻的格（左上那一格，行、列从 1 数）。只有一件时照旧只写名字。
    - 中文写「制式短剑（1 行 1 列）」，英文写 "Issue Shortsword (row 1, col 1)"，措辞为草稿。
  - `receivers` 每行多给 `label`，`name` 不变。
  - 新 `plan_label(run)`：已定那件此刻的叫法。`plan_now` 为空时返回空串。
  - 存档、核对、绑定全不变，仍按 `uid`。原件拿出背包后 `plan_now` 为空，不会换成同名的另一件。
- `ui/game/p07_sun_run_pick.gd`：选择键和「这一场已定」一句改用 `label`。旧数据没有 `label` 时照旧写名字。
- `ui/game/prebattle_screen.gd`：
  - 「借明：%s」改用 `plan_label`。
  - `_refresh` 跟着棋盘变化（`board.changed`）重写这枚键：挪了位置写新格，拿出背包回到「借明」，放回原件又写回来。
- 选中高亮（`e969b04bd`）：
  - `P07SunRunPick` 新增信号 `looked(uid)`，每次换看的那件都会发出。
  - 战前屏 `_mark_sun` 借背包的选中描边（`InventoryView.set_selection`，沿占格外缘描金边），选择块开着时描出正在看的那件；收起时 `clear_selection`。不改遮罩，也不动背包层次。
  - 测试用接口 `sun_marked()`。
- 一线 `tests/ui/test_p07_sun_run_flow.gd` 一处断言随之改为 `plan_label`。原断言写死名字，种子 38 有两把同名，所以会带格。

## 测试

新增 `tests/ui/test_qa_sun_run_name.gd`，共 31 项：

- `run_labels`：
  - 开局背包放第二把同名武器，中英文两把各自带格、互不相同。
  - `receivers` 的 `name` 照旧，`label` 带格。
  - 第一把挪到别处后写新格。
- `run_plan_binds_uid`：
  - 已定第二把时写第二把的格。
  - 拿出背包后不算已定，也不换成第一把；放回原处还是第二把。
- `frame_pick_keys`（英文）：
  - 三枚键为 Issue Shortsword (row 1, col 1) / Knife / Issue Shortsword (row 4, col 2)。
  - 选第二把交出的是它的编号，已定那一句写它的格。
  - 没有 `label` 的旧数据照旧显示名字。

- `frame_board_mark`（正式出征，种子 38，测试里直接把本趟设为已接受借明，接受路线见一线 `frame_route`）：
  - 走到战前屏打开选择块，正在看的那件在背包上描出来，换一件描边跟着换，收起就收掉。
  - 同名的键带格，只有一件的只写名字。
  - 只看不确认，不会留下已定。

变异：

- `label_of` 永远只写名字（等于修复前）：22 项里 10 项失败，见 [mutation_no_label.txt](evidence/2026-12-16-qa-sun-run-name/mutation_no_label.txt)。
- 战前屏不接 `looked`、收起不清描边：31 项里 2 项失败，见 [mutation_no_mark.txt](evidence/2026-12-16-qa-sun-run-name/mutation_no_mark.txt)。

相关套件：

- `sun` 5 个套件 266 项、`prebattle` 109 项通过。`sun` 含一线正式路线和本测试。
- `check_scripts` EXIT 0。
- warnings 本次 0 条，另有 3 条是 bake.gd 旧有的（#1364）。

截图：一线工具种子 38 跑中英大字号，见证据目录。

- 英文第 7 帧三枚键为 Issue Shortsword (row 1, col 1) / Knife / Issue Shortsword (row 3, col 2)。前者对应背包左边竖放的那把，后者对应第 3 行横放的那把。正在看的竖放那把描了金边。
- 中文第 5 帧已定后，那一句和战前屏的键都写「制式短剑（1 行 1 列）」。

## 留给检验线

记录里的「种子 38、节点 27 选两把中的不同一把」「同名不同攻速」「移位、移出与重进」「双语大字确认」实测。这里只做了单元层的挪位、移出、放回，以及工具路线默认的第一把。

## 请 Codex 定

1. 位置写法「（1 行 1 列）」/ "(row 1, col 1)" 是草稿。行、列按整块背包的格从左上数，背包本身没有标号，玩家要自己数格。
2. 高亮借的是背包原有的框选描边，金色、细线。选择块挡住的格子（背包右半）上的描边会被盖住。若要更醒目，或要把背包提到选择块旁，请定。
3. 战记里「让出 / 取回」等行如果带武器名，同名时同样分不清，不在这次范围内。

## 补：战记同名武器（Codex 裁定 2026-12-16）

裁定见 [QA-Sun-Run](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Sun-Run.md)「2026-12-16 · 同名位置与战记口径」第 3 条：战记里同名武器按开战锁定时各自的位置区分，分别对应实际让出者与取回者；不从战后背包反查；旧战记缺当时位置照原名；只补显示。

代码 `b7d8d01ba`：

- `core/battle/faith/p07_sun_run_text.gd`：
  - 「（1 行 1 列）」的写法移到这里（`where`），选择键和战记共用一份。
  - 新 `twins(board)`：一张棋盘上名字不止一件的，记下实例编号到左上格。
- `core/run/p07/p07_sun_run.gd`：`label_of` 改用上面两个，结果不变。
- `core/battle/battle_narrator.gd`：`lines` 多收一个 `twins`（每方一张表）。借明各句（让出、取回、作废等）写武器名时，若该方的表里有这件，就在名字后带开战时的格。没给表时照原名。
- `ui/battle/battle_view.gd`：`set_board` 拿到的就是编译时那张棋盘（实战取 `CombatantSpec.board`，回放取存下的那张），在这一刻记下 `twins`，之后背包怎么挪都不影响。回放旧战记没有存棋盘时不调 `set_board`，照原名。
- 只改显示：选件、结算、存档、旧战记都不动。伤害统计和「使用 X 造成伤害」这类句子不在本次范围（见下）。

测试 `tests/ui/test_qa_sun_run_name.gd` 新增两段：

- `run_log_twins`：中英各一遍。同名两把一让一取时两边各带格，让出者、取回者不对调；只有一把的照原名；不给表（旧战记）照原名；战后把让出的那把挪到别格，战记仍写开战时的格。
- `frame_view_twins`：战斗界面没放棋盘时照原名，放上开战那张棋盘后两边带格。

变异：

- 战记不看表、永远写原名：41 项里 4 项失败，见 [mutation_log_plain.txt](evidence/2026-12-16-qa-sun-run-name/mutation_log_plain.txt)。
- 战斗界面不记表：41 项里 1 项失败，见 [mutation_log_view.txt](evidence/2026-12-16-qa-sun-run-name/mutation_log_view.txt)。

相关套件见 [suites_log.txt](evidence/2026-12-16-qa-sun-run-name/suites_log.txt)：`qa_sun_run_name` 41、`sun_run` 176、`replay_book_472` 47、`jimie_trial_281` 40、`p04_facts` 77、`narrator` 55、`prebattle` 109，全部通过。`check_scripts` EXIT 0。warnings 本次 0 条，另有 3 条是 bake.gd 旧有的（#1364）。

截图：一线工具种子 38 第 6 帧，中英大字号，战记写「制式短剑（1 行 1 列）在夜里取回 0.6。」/ "Issue Shortsword (row 1, col 1) takes back 0.6 in the night."，见证据目录 `p07_sun_*_large_6_cash_log.jpg`。这一场让出的是匕首，只有一把，照原名。

### 留给 Codex

同一张图里，左侧伤害统计列了两行「制式短剑」，战记的「安德烈乌斯使用制式短剑造成了 9 物理伤害」也分不清是哪一把。这两处不属于借明战记，本次没改。要不要同样带格，请 Codex 定。

## 补：伤害统计与普通命中句（Codex 裁定 damage-labels）

裁定见 [acceptance#damage-labels](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#damage-labels)「#1555 同名显示」（main `d33eeed9a`），答上一段「留给 Codex」那一条。原文：同一场的本方伤害统计逐件行、普通命中句与借明句用相同的开战位置；仅在有可靠来源且同名多件时加行列；汇总行不拆；旧记录缺信息不猜。

代码 `0d47fc2f9`：

- `core/battle/battle_narrator.gd`：`_item` 多一个开关 `at`。普通命中句（「X 使用 Y 造成了 N 伤害」）和借明各句打开它：这一方的同名表里有这件，名字后带开战时的格。法杖晶石那种「法杖·晶石」写成「法杖（r 行 c 列）·晶石」。治疗、获得状态、缺耐力这几句不在裁定里，没动。
- `ui/battle/battle_view.gd`：
  - 同名表只记本方（第 0 方），对方那张棋盘不记。
  - 新 `where_of(side, uid, label)`：同名多件的给名字带格，否则原样返回。
- `ui/battle/damage_meter_window.gd`：
  - 「道具」下的逐件行，同名多件的那行名字后面跟一块位置。
  - 汇总行（「道具」等节标题和总数）照旧。
  - 没放棋盘（旧记录）照原名。
- **统计窗宽度**：统计窗宽 280，名字原来超长就截成「…」。第一版把位置并进名字后，英文大字号截成「Issue Shortswo…」，两行又一样了。见 [p07_sun_en_large_6_meter_clipped_draft.jpg](evidence/2026-12-16-qa-sun-run-name/p07_sun_en_large_6_meter_clipped_draft.jpg)。现在带位置的那行名字和位置都不截断，窗口按需加宽。别的行照旧截断。

测试 `tests/ui/test_qa_sun_run_name.gd` 现为 56 项：

- `run_log_twins` 中英各加：同名两把的普通命中句带开战时的格；只有一件的照原名；不给表（旧战记）照原名。
  - 这个存档的背包里除两把短剑外没有第三件武器，「只有一件」用一件不在棋盘上的代替（`LONE_UID`）。
- `frame_view_twins` 加：
  - 对方那张棋盘不记。
  - 伤害统计逐件行，放棋盘与不放棋盘各一遍：同名两把带格，只有一件照原名，汇总行照旧一行，带位置那行不截断。

变异：

- 普通命中句不带格：54 项里 2 项失败，见 [mutation_hit_plain.txt](evidence/2026-12-16-qa-sun-run-name/mutation_hit_plain.txt)。
- 统计窗不带格：1 项失败，见 [mutation_meter_plain.txt](evidence/2026-12-16-qa-sun-run-name/mutation_meter_plain.txt)。

相关套件见 [suites_labels.txt](evidence/2026-12-16-qa-sun-run-name/suites_labels.txt)：

- 全部通过：`qa_sun_run_name` 56、`sun_run` 191、`narrator` 55、`damage_meter` 55、`replay_book_472` 47、`jimie_trial_281` 40、`p04_facts` 77、`prebattle` 109。
- `check_scripts` EXIT 0。
- warnings 本次 0 条，另有 3 条是 bake.gd 旧有的。
  - 仓库的 `tools/warnings.sh` 这次两回都报「收集器没跑起来」：收集器 3 秒内没开始监听，客户端连不上。
  - 改用等 12 秒的本地副本跑出结果，仓库脚本没改。

截图：一线工具种子 38 第 6 帧中英大字号，见 `p07_sun_*_large_6_cash_log.jpg`（已更新）。

- 英文统计窗两行写 "Issue Shortsword (row 3, col 2)" 和 "Issue Shortsword (row 1, col 1)"。
- 战记写 "Andreus's Issue Shortsword (row 1, col 1) dealt 9 Physical damage"。

### 留给 Codex

统计窗按需加宽后，同名那几行会把窗口撑到约 410 像素（英文大字号），比原来多盖住一点左边的背包。要不要改成固定宽度、只截名字前段，请定。

