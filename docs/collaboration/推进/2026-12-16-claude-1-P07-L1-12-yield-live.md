# P07-L1-12 r1 · A2：让一次还是吃断连收益（claude-1 简报）

- 卡：[P07-L1-12](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-12.md) A2；按[技巧让手](https://github.com/oZlUche/packsoudc/blob/main/docs/plans/2026-12-15-faith-discovery.md)与[六项裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#rush-yield)。
- 分支：`collab/p07-l1-12-skill-yield-run-r1`，PR [#1618](https://github.com/oZlUche/packsoudc/pull/1618) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。A1 可测 `9b77a41f5`（[A1 简报](2026-12-16-claude-1-P07-L1-12-yield-pick.md)）。
- **A2 可测 SHA = `03c23fe82`**（代码、测试、路线核对工具）；截图 `2ebb52e04`。

## 入口

A1 之后：战前屏「让手」定下一对 → 按「开战」。开战这一刻锁定那一对（实物、格位、朝向都还对上才锁），真打时把 L2-06 的让手放上本方（让出方的冷却换成让手副本、账目规则放最后；预览与估算不放）。打完记这一场的账；接手方实付并自主出手 = 本局发现（只记第一次），结算时记进账号（战败也留），万神院出现「已发现【让手】」一行和「奉技巧时在选牌处给出」开关（默认关，只是建议：下一趟第一次普通选牌直接附「选用【让手】」，不自动生效）。计划留着，下一场照用。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 锁定 | `GameFlow.start_battle` → `P07SkillYieldRun.arm`（没开成就 `disarm`）；`_adopt` 收完这一场 `disarm` |
| 编译 | `RunState.compile_player(preview = false)` → `P07SkillYieldRun.attach_armed` → `P07SkillYield.attach`。时间轮、出手排序与支付不动 |
| 账 | `P07SkillYieldRun.account_of`：L2-06 `P07SkillYield.account` 之外，加让出那一刻的耐力与两边需求、让出方下一次就绪、那一刻之后的连击层数、那一刻的追加出手次数；本局 `skill_yield_run.last`（读档按键认回类型） |
| 战记 | `core/battle/faith/p07_skill_yield_run_text.gd`（战斗层只认载荷）：开了「让手：X 让给 Y。」/ 没开「让手没有开：原因。」/ 让出「X让出这一次（耐力 7.35，两件要 4 + 4），下次就绪 2.99 秒。」（裁定 4：两位小数，原始时间留在账里）/ 接手「Y接手出手，实付 4 耐力，剩 3.35。」/ 没接上 / 整场没让「这一场没有让手：原因。」。逐刻的「没让」不写 |
| 战前屏 | 弹窗顶上一句上一场：「上一场：匕首（4, 0）让出这一次，匕首（5, 1）接手出手，实付 4 耐力。」或没让的原因 |
| 账号 | `MetaState.skill_share`；`GameFlow.last_skill_found` / `skill_memory_open` / `skill_memory_prefer`；`_settle_run` 里 `P07SkillYieldRun.commit` 与结算同一次落盘 |
| 万神院 | `pantheon_panel` 「SkillMemory」一行（同借明、接枝） |

## 真实装备同刻是否可达（`tests/ui/test_p07_skill_yield_run_flow.gd` frame_live，冷却一律不动）

种子 38、出生点 7、奉技巧，第一场记下线索后接受，下一处战斗（狂战士）。包里四件武器：制式短剑（0, 0）1 秒 5 耐力、匕首（4, 0）0.6 秒 4 耐力、制式短剑（1, 2）、匕首（5, 1）。

| 一对 | 真实结果 |
|---|---|
| 制式短剑（0, 0）让给 匕首（4, 0） | 整场 0 次同刻（连击的急速让两件的就绪时刻错开），不让 |
| 匕首（4, 0）让给 匕首（5, 1）（满耐力） | 0.6 秒同刻就绪 1 次，耐力够两件 → 不让、不发现；战记两句：开了、「耐力够两件一起出手」 |
| 同上，测试控制耐力上限 10（frame_found，别的不动） | 同刻 5 次：0.6 秒耐力够两件；2.39 秒有 7.35、两件各要 4 → 让出；匕首（5, 1）实付 4、剩 3.35；让出方那一刻没有出手行也没有缺耐行，下次就绪 2.99 秒；之后再遇到写「这一场已经让过一次」。本局发现 → 战败结算记进账号、落盘 → 万神院一行 → 打开偏好 → 下一趟第一次普通选牌写「选用【让手】」，不自动生效 |

真实满耐力下这一档没遇到「单独各付得起、合计不够」的同刻，如实写；只有耐力上限是构造输入。

## 核心（`tests/run/test_p07_skill_yield_run_live.gd`，借 L2-06 演练的真实战斗）

| 项 | 结果 |
|---|---|
| 账 | A1 四个 + A2 九个样本交到本局：开 / 没开、让出那一刻、双方需求、接手实付与剩余、下一次就绪、连击与追加和演练自己的账逐个相同 |
| 费用 2 和 5、耐力 5 | 让出，接手实付 5、剩 0，让出方 2 秒再就绪；只有这一个发现 |
| 耐力 7、1、3 / 第三件 / 零耗 | 都不让，原因 both_afford / short_yielder / short_receiver / third / zero_cost |
| 时间差一步 | 不算同刻，不让 |
| 第二次相遇 | 同时就绪 ≥ 2 次，只让一次 |
| 预备加稳手、预备加残心 | 照记连击与追加 |
| 本局 | 没锁定不记账；耐力 7 记账不发现；耐力 5 发现；同一结果再收不重记；再发现只记第一次；JSON 一轮存读一致；打完锁定作废；账号没发现偏好改不了；结算记一次、再结算不重记；下一趟偏好只建议；没发现的一局不记；改信离开技巧锁不上 |

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_skill_yield`（L2-06 核心 + 本卡核心、实战核心、流程） | 236 / 4 套件通过，退出 0 |
| `/test_p07_skill_yield /test_p07_pantheon /test_p07_sun_run /test_layering /test_mechanic_log /test_fonts /test_battle_narrator /test_faith_skill /test_god_cards_388 /test_p07_1f_memory` | 1047 / 16 套件通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增与改动的非 ASCII 字符都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`03c23fe82`，独立工作区） | 通过 67297 项断言，486 个套件，SCRIPT ERROR 0；EXIT=1 只有基线：5 条独占窗口 ERROR（QA-Earth-Window）+ bake.gd 3 条整数除法警告 |
| 路线核对 `tools/p07/p07_skill_yield_run_route.gd -- 10,20,30 1,3 [keep]` | 见上表 |

## 图形

`tools/p07/p07_skill_yield_run_shot.gd` 续 A1 的 8 张，中英 × 小 / 中 / 大 三档，每档多 3 张：9 战斗屏停在让出那一刻（战记那几句）、10 下一处战前屏弹窗写上一场、11 战败结算后万神院「已发现【让手】」一行。证据 [2026-12-16-p07-l1-12-live/](../../reports/testing/evidence/2026-12-16-p07-l1-12-live/)（18 张，960 宽 JPG）。

## 未覆盖与交检验线

- 战记里同名两件只写名字（「匕首让出这一次」），分不出是哪一把；战前屏与键上已按格位区分。战记的名字由战记统一给，交检验线看是否要带格位。
- 「已停自主」只在战斗里出现：开战时 L2-06 照判定写「让手没有开：已停止自主出手」，本卡没有构造停自主的真实背包。
- 改信与读档：改信离开技巧锁不上、计划作废；读档把账、锁定与发现读回（核心测试）。战斗中途存退不适用（战斗一次结算完）。
- 技巧机制事件在战记里缺字（基线就有）已交修复线，流程测试不放战斗屏绕开；截图工具放战斗屏会报那几条格式错误，不影响让手的字。
- 人工与真机：待统一验证。
