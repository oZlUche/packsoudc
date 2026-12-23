# P07-1R r1 · 质变选牌时拿自己的背包试一试（claude-1 简报）

- 卡：[P07-1R](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-1R.md)。会话 `5f952ef4`。
- 分支：`collab/p07-1r-live-qual-layout-r1`，父版为 1P 的可玩提交 `a26dcbe62`。PR [#1515](https://github.com/oZlUche/packsoudc/pull/1515) → `collab/p07-1p-try-before-pick-r1`，候选，勿合并。
- 认领：`669e0472d`，首提交只加认领文件。
- 引入：`17ab2c761`，只取下面这些文件和 UID，不带对方认领文件和无关演示。
  - 1M（[#1504](https://github.com/oZlUche/packsoudc/pull/1504) 的 `5e472c5ac`，按交件清单）：
    - `core/run/faith/p07_earth_layout.gd`
    - `ui/game/p07_earth_layout_window.gd`
    - `tools/p07/earth_layout.gd`
    - `tests/run/test_p07_earth_layout.gd`、`tests/ui/test_p07_earth_layout.gd`
  - 1I（`136e8e590`）缺的运行依赖，1M 的核心和窗口都要用：
    - `core/run/faith/p07_earth_choices.gd`
    - `ui/game/p07_earth_choices_window.gd`
  - 1I 的测试、工具没带。
  - 1M 依赖的其余文件和本分支相同：`layout_trial.gd`、`layout_trial_window.gd`、`level_pick_panel.gd`、`earth_pool.gd` 工具、P07-0 测试。`level_module.gd` 本分支带着 1D/1E 的改动，1I/1M 没改它。
  - 已接的 1E、1K、1P 保留。
- 代码：`4aea7252f`（入口与测试）、`2ed3cf01e`（截图工具与 30 张截图）。简报、变更记录 v11.98、开发页指针、认领状态在本简报这次提交。

## 做了什么

只改了选牌宿主 `ui/game/level_pick_panel.gd` 和 `ui/game/map_screen.gd`，局部双语放在面板里。抽牌、装备资格、存档结构和 1M 的预览算法都没动。

1. **入口**：三张牌和重选那一排键下面，单列一行。
   - 内容：「用背包试摆 / Try with my pack」，旁边一句「试摆不会选牌或移动本局物品」。按[窗口裁定](../acceptance.md#memory-layout)和重选那排键隔开，不盖牌面。
   - 给入口的条件：
     - 本局出发时开着大地试验，即有 1E 的 `run.earth_trial`，同 1E 的开关做法。
     - 选牌面板就是这一局的等级模块。
     - 1M 的 `P07EarthLayout.why_not(run) == ""`：奉大地、质变位、这一批已经发出、批里有大地牌。甄选、改信重选、兜底通用牌、没发牌、短池、普通选牌，都按 1M 的判断不给。
   - 判断在面板发完牌（`rebuild` 里本来就调 `offer()`）之后才做，不为了决定显示而抽牌。
   - 普通选牌是 1P 的借盾，`why_not` 给的是 `layout.normal`，两者不会同现。
2. **开窗**：`LevelPickPanel.open_layout()` 调 `P07EarthLayoutWindow.open(面板, run, 回调)`，窗挂在面板上，模态。
   - 开着时入口键灰掉，连开返回同一扇。
   - 选牌面板的 `choose`、`reroll`、`skip`、`toggle_remove` 一律不认。
   - 地图的退出键归窗处理：先取消拖动，再按才回选牌，选牌框不收。
3. **返回**：按「返回」、再按退出键或关窗，都回到原批次和原焦点，由 1M 交还焦点。本局什么都没动，存档也没动，回到正式选牌后照常提交。
4. **失效**：回调只认现在开着的那扇窗。
   - 本局有变化（1M 自己监听）：窗关掉，回调带 `layout.stale`。面板在这一帧末再看一次：
     - 还在同一选牌页、同一局、还奉大地：按现在的数据重建，那一行写「牌或物品有变化，请重新试摆」。下次开窗清掉。
     - 页面已经走了（选完、收起、换局、换槽）：这个延后调用随页面作废，不抢焦点，不提示。
     - 不再奉大地：静默。
   - 选牌框收起时，窗跟着页面走（1M 的页面离开处理），不会替玩家选牌。

## 测试（Godot 4.7.1，实际命令与退出码）

环境：`XDG_*` 与 `TMPDIR` 指向临时目录，`godot --headless --path . --import` 后执行。

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_1r_pack_layout` | 通过 40 项，1 套件，EXIT 0 |
| 同上 `-- /test_p07_earth_layout`（1M 引入的两套） | 通过 300 项，2 套件 |
| `bash tools/test.sh --full`（在 `2ed3cf01e`） | 通过 62824 项，452 个套件，SCRIPT ERROR 0，耗时 1234 s。EXIT 1 来自两项：一是 P07-0 试用窗测试的 5 条「exclusive window」基线 ERROR（QA-Earth-Window，#1395 未并入）；二是本卡 `level_pick_panel.gd` 一个局部变量名 `show` 遮住了基类方法，已在本次提交改名 `can_open`，单套件重跑 40 项全过 |
| `bash tools/warnings.sh`（改名后） | 共 3 条，都是 `tools/field_kit/bake.gd` 的旧 INTEGER_DIVISION（#1364），本卡新增 0 条 |

`tests/ui/test_p07_1r_pack_layout.gd` 走真实新局，路线和 `Formal.depart` 一样：自由模式、种子 38、选大地神、把仓库装备拖进包、出发。区别是不跳过开局那次质变选牌，`Formal.depart` 会把它跳掉。

现场：

| 项 | 值 |
|---|---|
| 角色 | andreus |
| 这一批 | `god_earth_stone, god_earth_practice, god_earth_pillar` |
| 背包 | 两只皮包 (0,0) (3,0)；短剑 3 (0,0)、伤药 4 (1,0)、纱布 5 (2,0)、口粮 6 (3,0)、小刀 7 (4,0)、纱布 8 (5,0)、伤药 9 (1,1)、短剑 10 (1,2)、磨刀石 11 (2,1) |

- `frame_try_then_pick`：
  - 入口：有这一行，键上写「用背包试摆」，单列一行，没有 1P 借盾。
  - 开窗：模态，入口灰掉，连开不开第二扇。窗开着时选牌、重选、跳过、禁用都不认，退出键不收选牌框。
  - 试摆：先试第一张，再换第二张；挪一件，撤销后回到原来的摆法。拖动中按退出键先取消拖动，再按才返回。
  - 返回后：回原焦点、同一批牌，入口照旧，没有多余提示。本局的等级状态（扣次、已选、这一批、次数）、背包与地上、编号计数、局内随机都没动。全局随机和存档文件也没动；这一段把按键音效静音，因为它本来就用全局随机。
  - 正常选第二张：本局按自己背包算出的护甲、真实伤害、随机增益层数，与窗里「按原来的摆法」一致。随机增益只核层数。
  - 和同种子、不开试摆、选同一张的对照局比：同一批，下一批一样，本局快照一样。
- `frame_stale_and_gates`：
  - 本局拿走一件东西：窗立刻关（`layout.stale`），同一页刷新并写「请重新试摆」，再进按新现场开，提示清掉。
  - 别的窗的旧回调不理。
  - 选牌框收起：窗随页走，没有替玩家选牌。
  - 不给入口的三种：试验没开、奉蛮神、普通选牌（那里只有 1P 的借盾）。

截图（脚本辅助）：`tools/p07/pack_layout_shot.gd`。中文和英文，小、中、大三档字号，各 5 张，在 [evidence/2026-12-15-p07-1r-pack-layout/](../../reports/testing/evidence/2026-12-15-p07-1r-pack-layout/)：

1. 入口
2. 点【支柱】
3. 挪一件
4. 返回
5. 本局有变化后同页提示

6 次都打印 `SAME true`：开窗前和返回后的本局快照一致。

## 未测与待统一验证

- 真人手点、真机分辨率、手柄：待统一验证。测试和截图都是脚本辅助：按键用 `pressed.emit()`，挪动走窗的 `move_piece`（和放下同一路径），退出键直接交给窗的输入处理。不是自然鼠标路径。
- 甄选、补选、改信重选、兜底通用牌、短池、缺格、锁定：入口直接照 1M 的 `why_not`，这些情形由 1M 的独立测试覆盖（保留在本分支）。本卡在选牌页上只测了试验关、不奉大地、普通选牌三种。
- 读档或切槽时窗开着：窗是模态的，正常操作碰不到。页面离开那一支已测（选牌框收起）。

## 下一步

按看板接 1S。另外，修复线告知 P06-6 整合时要带上 `b07f06e1b`（QA-Entrust-Stack），条件齐了再切回 P06。
