# QA-Sun-Run · 借明同名装备辨认（修复线）

- 来源：[QA-Sun-Run](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Sun-Run.md)「同名装备辨认 · 待修订」，裁定 [acceptance#sun-live](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#sun-live)（main `7918ce0ce`）。
- 分支：`fix/QA-Sun-Run-Name`，从一线 `collab/p07-l1-05-sun-run-r1` 当前头 `a67b3ada7` 切出，PR 回该分支。不改一线开发分支。之前的 #1549（只读预览补测，基线 `080dbeb15`）照旧，两者不改同一处代码。
- 代码 + 测试：`f4f25460f`。
- 证据：[evidence/2026-12-16-qa-sun-run-name/](evidence/2026-12-16-qa-sun-run-name/)。

## 原因

`P07SunRun.receivers` 每件武器只给 `Names.of_item` 的名字。选择键、「这一场已定：%s」和战前屏「借明：%s」都直接写这个名字。种子 38 的背包里有两把「制式短剑 / Issue Shortsword」，三枚键里两枚完全一样，玩家对不上背包里的哪一把。绑定本身用的是实例编号，没有串件。

## 改动

记录给了两种做法：同名时加所在行列，或选中时高亮原格。这次选了前一种，只动文字，不碰遮罩和棋盘层次。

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
- 一线 `tests/ui/test_p07_sun_run_flow.gd` 一处断言随之改为 `plan_label`。原断言写死名字，种子 38 有两把同名，所以会带格。

## 测试

新增 `tests/ui/test_qa_sun_run_name.gd`，共 22 项：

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

变异：`label_of` 永远只写名字（等于修复前），22 项里 10 项失败，见 [mutation_no_label.txt](evidence/2026-12-16-qa-sun-run-name/mutation_no_label.txt)。

相关套件：

- `sun` 5 个套件 257 项、`prebattle` 109 项通过。`sun` 含一线正式路线和本测试。
- `check_scripts` EXIT 0。
- warnings 本次 0 条，另有 3 条是 bake.gd 旧有的（#1364）。

截图：一线工具种子 38 跑中英大字号，见证据目录。

- 英文第 7 帧三枚键为 Issue Shortsword (row 1, col 1) / Knife / Issue Shortsword (row 3, col 2)。前者对应背包左边竖放的那把，后者对应第 3 行横放的那把。
- 中文第 5 帧已定后，那一句和战前屏的键都写「制式短剑（1 行 1 列）」。

## 留给检验线

记录里的「种子 38、节点 27 选两把中的不同一把」「同名不同攻速」「移位、移出与重进」「双语大字确认」实测。这里只做了单元层的挪位、移出、放回，以及工具路线默认的第一把。

## 请 Codex 定

1. 位置写法「（1 行 1 列）」/ "(row 1, col 1)" 是草稿。行、列按整块背包的格从左上数，背包本身没有标号，玩家要自己数格。
2. 若更想要「选中时高亮原格」，需要把背包提到遮罩之上，或在选择块里画一张小背包。这两种都改布局，这次没做。
3. 战记里「让出 / 取回」等行如果带武器名，同名时同样分不清，不在这次范围内。
