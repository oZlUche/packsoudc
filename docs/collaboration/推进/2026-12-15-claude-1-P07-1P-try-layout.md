# P07-1P r1 · 普通选牌时先试摆，再决定是否试用（claude-1 简报）

- 卡：[P07-1P](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-1P.md)。会话 `82cf5f53`。
- 分支：`collab/p07-1p-try-before-pick-r1`，父版为 1E `77cf03179`。PR [#1508](https://github.com/oZlUche/packsoudc/pull/1508) → `collab/p07-1e-earth-trial-r1`，候选，勿合并。
- 认领：`e5d839124`，首提交只加认领文件。
- 引入 1K（[#1491](https://github.com/oZlUche/packsoudc/pull/1491) `376914564`）：`fd443bb4c`。只取下面这些文件和 UID，没有整支合入，不带认领文件、简报和工具样例数据：
  - `core/run/faith/p07_earth_demo.gd`、`core/run/faith/p07_earth_hints.gd`
  - `ui/game/p07_earth_demo_window.gd`、`ui/game/earth_trial_window.gd`（1K 版，带「再借一面盾」）
  - `tests/ui/test_p07_earth_demo.gd`、`test_p07_earth_hints.gd`、`test_p07_earth_paired_trial.gd`
  - `tools/p07/earth_demo.gd`、`tools/p07/earth_paired_trial.gd`
  - 1A `P07EarthShare`、1B `P07EarthDiscovery` 与 1E 里的逐字节相同，保留一份。
- 代码：`5808d514b`（「先试摆」接线与测试）、`9fe081dda`（截图工具与 24 张截图）。简报、变更记录 v11.97、开发页指针、认领状态在本简报这次提交。

## 做了什么

只改了 `ui/game/earth_trial_box.gd`，没动 `map_screen.gd`、战斗、邀请状态机和抽牌。

1. **键**：1E 试用块那一排「试用」「跳过」后面加次要键「先试摆 / Try layout」（`TrialTry`）。这个块只在 1E 原本附试用的普通选牌里出现，所以没有新增时机。开关关、旧局、教程、质变都没有这个块，也就没有这颗键。借用的钢圆盾定义缺了（`P07EarthDemo.available` 为假）时不加这颗键，三张牌和试用照旧。
2. **窗**：按键开 1K 的免费双盾窗，用块内的子类 `PickTry`。
   - 设置：`free_only = true`，只有免费试摆一页，没有演练档和代选。`demo = true`，没有「确认摆放」。收尾键写「返回」。
   - 标题：「大地 · 先试摆（借用示例，不影响本局）」。
   - 右栏开头把 1K 的「回到单盾」换成：「借用示例，不影响本局：……真实收益仍看选牌框里写的当前装备。按「返回」或退出键回到选牌。」这里没有万神院的单盾底窗。
   - 规则开关、试用对照、移动、撤销、按需提示都沿用 1K。
   - 草稿用 1K `P07EarthDemo.new(items, "pick")` 自己的一局，不碰本局的物品、编号、随机流和存档。
3. **输入**：窗是模态的，只接受这扇窗的输入。窗开着时，选牌框的「试用」「跳过」调用一律不认。拖动中按退出键，先取消拖动（1K 原行为）。再按退出键、按「返回」或关窗，都只结束这次试摆，回到同一批牌和打开前的焦点，发一次 `tried(changed)`。连开返回已开的那扇，不开第二扇。重复关闭只回一次。再进是全新草稿。
4. **旧回调**：打开时记下窗和局面（局号、窗口键、第几次普通选牌、信仰），关窗回调带着这两样。
   - 不是现在开着的那扇窗：不理。
   - 局面对不上（换批、换局、改信）：只认窗已关，不回焦点，不发信号。
   - 选牌框收起（选了牌、离开页面、切槽换局）：块离开场景树时把开着的窗一起关，并先断开回调。
   - 试摆不改窗口键，重选不重发邀请。窗开着时选牌框收不到输入，所以旧窗替新批答复走不到。
5. **退出后**：照常可以选牌、试用或跳过。只有原「试用」确认会改本趟状态。真实发现仍要等接受后实战多给格挡（1E 原路径，没改）。

## 测试（Godot 4.7.1，实际命令与退出码）

环境：`XDG_*` 与 `TMPDIR` 指向临时目录，`godot --headless --path . --import` 后执行。

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_1p_try_layout` | 通过 37 项，1 套件，EXIT 0，无 SCRIPT ERROR |
| 同上 `-- /test_p07_earth_demo`、`/test_p07_earth_hints`、`/test_p07_earth_paired_trial`（1K 引入） | 512、552、265 项，全过（1K 的万神院退出行为照旧） |
| `bash tools/test.sh --full`（在 `9fe081dda`） | 通过 62484 项，449 个套件，SCRIPT ERROR 0，耗时 1286 s。EXIT 1 来自两项基线：一是 P07-0 试用窗测试打出的 5 条「exclusive window」ERROR（QA-Earth-Window，修复 PR #1395 未并入），二是本卡测试里一条 lambda 参数同名警告。后者已在本次提交改名，单套件重跑 37 项全过 |
| `bash tools/warnings.sh`（改名后） | 共 3 条，都是 `tools/field_kit/bake.gd` 的旧 INTEGER_DIVISION（#1364），本卡新增 0 条 |

`tests/ui/test_p07_1p_try_layout.gd` 用 1E 正式路线：种子 38，铆接护板 (1,1) + 钢圆盾 (3,1)，打一场普通传递后进入附试用的普通选牌。

- `frame_try_then_decide`：
  - 开窗后是模态，只有免费试摆，标题和开头那句正确，不写「回到单盾」。
  - 连开不重开第二扇。窗开着时「试用」不认。
  - 借用的盾移到 (1,2)，拖动中按退出键先取消拖动，再按退出键才关，`tried == [true]`。重复关闭只回一次。焦点回到打开前的按钮。
  - 本局快照都没动：候选顺序、重选余次、第几次选牌、窗口键、`earth_trial`、棋盘与库存（uid、id、位置、朝向）、编号计数、`run.rng`。全局随机流和存档文件也没动。按键音效本来就用全局随机挑文件，这一段静音，只量试摆本身。
  - 再进是新的一扇，盾在原处。按「返回」也只结束试摆。
  - 随后接受试用、选第一张牌、打一场，和同种子不开试摆、做同样决定的对照局比：下一批候选一样，实战的大地事件数和首次发现一样。
- `frame_close_and_missing`：
  - 选牌框收起时试摆窗一起关。测试里替帧末把排队释放的选牌框释放掉。
  - 重开选牌时是新的试用块。
  - 别的窗的旧回调不动现在开着的这扇。局面对不上的回调不回焦点、不发信号。
  - 跳过照常。
  - 借用定义缺了时没有「先试摆」，「试用」照旧，`open_try()` 返回空。

截图（脚本辅助）：`tools/p07/try_layout_shot.gd`。中文和英文，小、中、大三档字号，各 4 张（选牌框 → 借用窗 → 挪盾开试用 → 退出回选牌），在 [evidence/2026-12-15-p07-1p-try-layout/](../../reports/testing/evidence/2026-12-15-p07-1p-try-layout/)。6 次都打印 `SAME true`：按键前和关窗后的本局快照一致。

## 未测与待统一验证

- 真人手点、真机分辨率、手柄输入：待统一验证。截图走的是脚本辅助：按键用 `pressed.emit()`，拖动直接调窗的 `_begin/_hover/_drop`，退出键直接交给窗的输入处理。不是自然鼠标路径。
- 开关关闭那一侧：试用块本身不出现，键跟着没有。这一点由 1E 的开关测试覆盖，本卡没有另写。
- 切槽、改信时窗还开着：窗是模态的，正常操作碰不到这两步。只测了回调里局面对不上的分支和块离开场景树。

## 请 Codex 看

1. 开头那句「不进背包、不进存档，也不会算作发现」是不是说多了，要不要只留「借用示例，不影响本局」。措辞由你定。
2. 截图里英文大字号的选牌框，标题「Pick a starting point」和「This pick is for level 2」叠在一起。这是 1E 之前就有的排版，不是本卡改的，已转修复区。
