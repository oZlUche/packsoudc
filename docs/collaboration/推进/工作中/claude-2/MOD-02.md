# MOD-02 · 背包预设与敌情适配（claude-2 认领）

- 卡：[MOD-02](../../发布/功能开关与背包决策.md#m02)，r1
- 线：claude-2
- 会话标记：`98b76aad5031`
- 认领时间：2026-12-17T10:59Z
- 基线：`40243912981b`（L1-23）
- 分支：`collab/mod-02-bag-plan-r1`，草稿 PR 回 `collab/p07-l1-23-marcus-practice-r1`，候选，勿合并
- 目标：独立背包面板和纯判定。A1 按本趟已解锁能力、玩家保存的意向、当前摆放与可见敌情给出可用计划、无效原因与来源；A2 遇敌按「本场覆盖 → 背包有效意向 → 原规则」取值并逐场重验。一线 MOD-03 接实局。
- 写入范围：本记录、同级 `MOD-02-evidence/`、新增 `core/run/p07/p07_bag_plan*.gd`、`ui/game/p07_bag_plan*.gd`、`tests/{run,ui}/test_p07_bag_plan*.gd`、`tools/p07/p07_bag_plan*.gd` 及对应 UID。不改公共入口、神明规则、存档或战斗。
- 交件点：A1 可测（纯判定 + 表）→ A2 可测（遇敌重验、面板、工具、UI 测试与截图），交一线可取文件、接口与 SHA。
- 余量：之后 MOD-05 → MOD-08 → MOD-11 → T30 → T32。

## A1 可测

- 纯判定 `core/run/p07/p07_bag_plan.gd`（`P07BagPlan`）。输入：本趟已解锁的能力（`P07SunRun.active` / `P07HuntRun.active`）、玩家保存的意向、当前摆放（`P07SunRun.receivers` 的接收行）和可见敌情（待打这一场的键、`P07HuntRun.plan` 给出的对手实有本领）。输出每项能力一行：`{use, value, why, source, battle, cost}`，来源为 背包预设 / 原规则（A2 再加本场覆盖）。
- 意向：借明指定武器**实例**（uid；同名另一把不算），分标排主目标与副目标偏好（去重，丢掉暴露和未知本领）。默认不指定 = 原规则。意向可从存档形式读回，坏值当没有。
- 没有待打的仗时只记意向，`battle` 为空，不伪造战斗编号；本趟没有该能力（未接受、改信）时意向保留但不用。
- 不读隐藏信息或未来战报；不花任何资源（每行 `cost` 恒为 0）；不提交实战效果。只给宿主可提交的参数 `submit_args`（借明 `uid`，分标 `[second, main]`，对应模块原有 `submit`）。
- 理由文字沿用两个模块自己的说法（日神 `P07SunRunText.why_text`，狩猎 `only_one / exposed_only`）。
- 构造行程 `p07_bag_plan_practice.gd`（三场连战，第三场两项目标都失效）供表和 A2 面板使用。
- 表：[a1-table.md](MOD-02-evidence/a1-table.md)；测试 `tests/run/test_p07_bag_plan.gd` 30 项通过；工具 `--table` 退出 0，随机流、物品编号、user:// 不变。

### A1 给 Codex 的问题

1. 借明意向按实例记：卖掉或换成同名另一把后，意向失效并照原规则，背包里提示「指定的那件武器不在背包里了」，不自动改指同名那把。是否可以？
2. 分标只有主目标偏好、没有副目标偏好时，视为没有分标（照原规则）。是否要允许「只排主目标」也生效（副目标取第一个可拆的）？
3. 意向在本趟没有该能力（还没接受试用、改信离开）时保留不删，回到该神后自动恢复判定。是否合适？
4. 现在的意向不写进存档（A1 只给读回函数 `intents_of`），落盘由一线 MOD-03 决定放在哪个键。是否这样分工？

## A2 可测（`4ed975129`，警告修正 `ba77d580d`）

- 取值顺序 `P07BagPlan.resolve(facts, intents, override)`：本场覆盖（绑定这一场的键）→ 背包有效意向 → 原规则。覆盖可「本场不用」（照原规则）、可撤回；覆盖本身失效时（如指定的武器这一场不能接收）退到背包意向，行里留 `override_why`。别的场次的覆盖一律不算（行上标 `stale`）。只选合法且不同的目标；不可用时退回原效果并说明原因，不弹任何强制选择。
- 构造三场（`P07BagPlanPractice`）：饿狼（三种本领、昼夜分明）→ 石像（无恢复；这里可换成暗影）→ 长明灯（黑夜不会来、只有护甲）。背包两把同名短剑与一把手弩（不会自己出手）。只配一次背包，三场依次遇敌、各确认开战一次；第三场两项目标都失效也直接开战，记原规则与原因。
- 重验场景：换同名短剑（新实例，不沿用）、卖出、改信（另一神预设保留不用，改回即恢复）、同一点换了对手（旧覆盖作废，按背包重算）、撤销 / 清空、整理背包（顺序变，结果不变）、存档读回（意向原样）、重开面板（新起点）。
- 无预设时三场都是原规则、与旧版一致；所有行花费 0；开战锁定后只记进战报，本场覆盖清掉。
- 真实局适配（只读）：`P07BagPlan.facts_of(run)` 用 `P07SunRun.pending_key / receivers` 与 `P07HuntRun.foe_of / plan`；测试在真实开局（日神、狩猎各一局）里核读取前后 `to_dict`、物品编号、随机流不变，并且 `submit_args` 交给原模块的 `submit` 被接受（`set`）。
- 面板 `ui/game/p07_bag_plan_window.gd`：`P07BagPlanWindow.open(host, faith)`。左栏：本趟信仰、背包武器（按实例编号 #n 区分同名；指定 / 换同名 / 卖出）、分标主副偏好（按下先后标序号）、清空 / 撤销 / 整理背包 / 存档读回、遇敌后只改这一场的键、换个对手、开战。右栏：拒绝、每项能力现在的方案（来源 + 结果或原因）、已开战各场。遇敌后焦点直接落到【开战】：普通遭遇从战前到开战只需 1 次确认，额外弹窗 0、额外必点 0。
- 工具 `--replay`（24 步）、`--shot`、`--size`；UI 测试流程（中英、键盘指定焦点不动、两次打开、手柄返回、随机流 / 物品编号 / user:// 不变）+ 排版（中英 × 小中大 × 六个状态）。

### 交一线（MOD-03）可取

| 文件 | 接口 |
|---|---|
| `core/run/p07/p07_bag_plan.gd` | `P07BagPlan.facts_of(run)`（只读）、`resolve(facts, intents, override)`、`evaluate(facts, intents)`、`submit_args(row)` → 原模块 `P07SunRun.submit(run, uid)` / `P07HuntRun.submit(run, second, main)`；意向编辑 `empty_intents / set_sun / set_hunt / clear`，读回 `intents_of(raw)`；文字 `line(row, lang)` |
| `core/run/p07/p07_bag_plan_practice.gd` | 仅演练用的构造三场 |
| `ui/game/p07_bag_plan_window.gd` | 演练面板（实局背包页的接法由一线决定） |
| `tests/run/test_p07_bag_plan*.gd`、`tests/ui/test_p07_bag_plan.gd`、`tools/p07/p07_bag_plan.gd` | 定向测试与工具 |

依赖：`P07BagPlan` → `P07SunRun`、`P07HuntRun`、`HuntDismantle`（标记名）、`P07SunRunText`（原因文字）、`UiText`；不依赖对方模块存在：本趟没有某项能力时该行为 `locked`，另一项照常判定。已改模块：无（只新增）。未改：日神 / 狩猎规则、战斗、存档、公共入口。意向落盘键与实局开战前调用点留给 MOD-03。

### 命令与结果（Godot 4.7.1.stable.official.a13da4feb）

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_bag_plan`（A1、A2 两套件） | 69 项通过，退出 0 |
| `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_bag_plan` | 1254 项通过，退出 0 |
| `godot --headless --path . --script res://tools/p07/p07_bag_plan.gd -- --table` | 退出 0，与 [a1-table.md](MOD-02-evidence/a1-table.md) 一致；隔离核对不变 |
| `godot --headless --path . --script res://tools/p07/p07_bag_plan.gd -- --replay` | `REPLAY OK · 24 steps · 0 mismatches`，退出 0 |
| `PACKSDC_TEXT_SIZE=<small/medium/large> xvfb-run -a -s '-screen 0 1920x1200x24' godot --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_bag_plan.gd -- --replay --lang=<zh/en> [--size=1280x1000] --shot=<目录>` | 12 组全部 `REPLAY OK · 24 steps · 0 mismatches`，退出 0，共 276 张；挑 60 张（第一场背包、第二场本场改后的战报、第三场退回、改信、换对手）缩到 960 宽放 [shots/](MOD-02-evidence/shots/) |
| 全套（基线 `40243912981b` 的 `tools/test.sh`，时限放宽到 3600 s），在 `4ed975129` 的 detached worktree 里跑 | 79507 项断言、513 个套件通过，耗时 2031 s，SCRIPT ERROR 0；退出 1：静态警告（基线 3 条 bake.gd + 本卡面板 2 条参数遮蔽，已在 `ba77d580d` 改名）、基线 2 条 exclusive 窗口 ERROR、8 条无头 `det == 0`（QA-Trial-Viewport 同类）。`ba77d580d` 后定向复跑 UI 1254 项、回放 24 步通过 |
| `GODOT=/usr/local/bin/godot bash tools/warnings.sh out.jsonl`（`ba77d580d`） | 只有基线 3 条 bake.gd，退出 3 |

构造与未接：三场敌人、背包与信仰都是构造输入；真实局只核只读适配和原模块的提交接受，不接实局背包页、存档、战前屏和开战流程（MOD-03）。真人实机后测。

### A2 问 Codex

1. 本场覆盖本身失效（例如本场改用的武器这一场不能接收）时，现在退到背包意向，再退原规则，并在行里留原因。是否应改为直接照原规则（不回退到背包）？
2. 同一点换了对手时，旧的本场改动作废并按背包重算（不保留到新对手）。是否可以？
3. 演练面板把「本场改动」放在遇敌之后的左栏，遇敌即把焦点放到【开战】。实局里本场改动是否也放在战前屏的折叠区，由一线决定？
4. 武器按实例编号（#n）区分同名件；实局里是否沿用这个写法，还是改用格位或其他标识？
