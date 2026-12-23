# P07-L1-10 r1 · A1：蛮神压怒，看见错过的出手机会（claude-1 简报）

- 卡：[P07-L1-10](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-10.md) A1；接入标准按 [压怒八问](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#brute-rules) 第 1、2、4、8 条，规则案 [领悟方案第四节](https://github.com/oZlUche/packsoudc/blob/main/docs/plans/2026-12-15-faith-discovery.md)。
- 分支：`collab/p07-l1-10-brute-delay-run-r1`（基线 L1-06 固定代码 `3c2bc9731`），认领 `6dbec0662`，PR [#1590](https://github.com/oZlUche/packsoudc/pull/1590) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- 引入：`836aa9a11` 按代码 SHA 取 L2-04 #1559 `39cb66031` 的 `core/run/faith/p07_brute_delay{,_effect,_practice}.gd` 与 `tests/run/test_p07_brute_delay.gd`（新文件，未合分支历史）。A1 只用其中的纯规则（拆半、时间、拒绝原因）；效果 A2 接。
- **A1 可测 SHA = `a4416ef5e`**（代码、测试、截图工具与证据在 `3e974c910`；`a4416ef5e` 只把线索规则里的局部变量 `tr` 改名，消掉全量里 3 条遮蔽 `Object.tr` 的静态警告）。

## 入口

设置里的试验开关（与 1E / L1-05 同一个）开着 → 出发页奉蛮神出征 → 打真实战斗。一场里第一次真实受伤（敌方攻击或持续伤害、实际失去生命）带来至少 2 层怒气，战记多一句线索 → 下一次普通选牌框下附一块「可以试用【压怒】」，可跳过。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 线索规则 | `core/run/p07/p07_brute_delay_run_clue.gd` `P07BruteDelayRunClue`：怒气规则前一条（受伤前记下已有的几笔）、后一条（怒气处理完看多出哪一笔），只看不改。认第一笔：本方受伤、实际掉血、新出的一笔 ≥ 2 层且不是恨意那种不计上限的一层。这一笔还在时本方每次自己出手记一下；散去后第一次出手或战斗结束时写一条，一场一条 |
| 不写 | 全挡（没掉血不积怒）、只得 1 层、怒意延绵（计时被改）、余怒（散去再生）、旧上限：用 L2-04 `P07BruteDelay.refusal` 原样判定 |
| 编进玩家 | `BruteRagePerk.compile_into` 追加怒气规则后调 `P07BruteDelayRun.around_rage`：奉蛮神、本局有状态、还没接受时才放 |
| 战记 | `core/battle/faith/p07_brute_delay_run_text.gd`（战斗层只认载荷）：「敌方攻击：失去 4 生命，得 2 层怒气，4.6 秒散去。期间出手 14 次，最后一下是匕首 4.2 秒。散去后，匕首到 4.8 秒才出手。」没散去就结束、散去后再没出手各有一句 |
| 本局 | `RunState.brute_delay_run`（`P07BruteDelayRun`）：出发建、真实战斗交到 GameFlow 时按战斗键去重记线索、改信离开蛮神作废试用与未答提议、存读与坏档 |
| 选牌附属位 | `ui/game/p07_brute_delay_run_box.gd`：复述那一笔 + 压怒一句 + 「按那一笔算：立即少 1 层（先有 1 层），1 层在 2 秒后回来，再持续 4 秒。」+ 试用 / 跳过；不占三张牌，同 L1-05 的普通选牌时机（质变、初种、改信重选不附） |

接受后本趟有效并存盘，之后不再放线索规则；A1 接受后战斗照原样（压怒实际生效在 A2）。

## 正式路线（`tests/ui/test_p07_brute_delay_run_flow.gd`，25 条）

种子 38、出生点 7、出发页奉蛮神（测试控制：生命上限 10000，只为连打；怒气按失去的生命计层，不受上限影响）。第 1 场普通战斗（屠夫）0.6 秒挨一刀失去 4 生命 → 2 层、4.6 秒散去，期间出手 14 次，散去后匕首 4.8 秒出手。

| 步 | 结果 |
|---|---|
| 出发 | 本局状态建好；编出来的怒气规则前后各一条线索规则 |
| 实战 | 战记那条与本局记下的一致，战记里写出来 |
| 普通选牌 | 附「压怒」，复述那一笔，附属位那句按 2 层算：立即少 1、2 秒后回来 1、再持续 4 秒 |
| 跳过 | 三张牌不变、局内随机流不动、不生效；同一时机重开不再弹 |
| 存读 | 存盘的状态读回一致 |
| 下一次普通选牌 | 再附 → 接受：本趟有效、即存盘、不再放线索规则 |
| 改信日神 | 试用作废、不再附 |

## 核心（`tests/run/test_p07_brute_delay_run.gd`，46 条，借 L2-04 演练样本的真实怒气规则与伤害结算）

| 样本 | 结果 |
|---|---|
| 第 1 秒挨 16（8 层、持续 4 秒）、快手 2 秒一下 | 线索：敌方攻击、失去 16、8 层、5 秒散；期间 2、4 秒；散去后 6 秒。放不放线索规则同一场逐条事件和随机抽取相同（只差线索那条的事件序号） |
| 4.5 秒提前结束 / 2.4 秒倒下 | 「没散去战斗就结束了」 |
| 慢手 2.6 秒 | 期间 1 下，散去后 5.2 秒才出手 |
| 格挡 20 | 1 秒那下全挡不算；1.4 秒掉 20 → 10 层那一笔才记 |
| 先 1 层再 6 层 | 1 层不占机会 |
| 两笔都合格 | 只记第一笔 |
| 怒意延绵 / 余怒 | 不写 |
| 本局 | 去重、没有线索的一场不改已记的、陈旧窗口不认、改信作废且改回不复活、JSON 一轮存读一致、坏档当没有 |

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_brute_delay`（含二线 L2-04 原测试与本卡两份） | 202 / 3 套件通过，退出 0 |
| `/test_p07_brute_delay /test_layering /test_brute_188b /test_p07_sun_run /test_mechanic_log_keys` | 456 通过，退出 0 |
| `tools/warnings.sh`（`a4416ef5e`） | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增与改动的汉字都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`3e974c910`，独立工作区） | 67263 条 / 485 套件通过，SCRIPT ERROR 0，1493 s；退出 1：基线 5 条独占窗口 ERROR + 3 条 `bake.gd` 警告，另 3 条本段 `tr` 遮蔽警告，`a4416ef5e` 已改，`tools/warnings.sh` 复核共 3 条 |

截图（`tools/p07/p07_brute_delay_run_shot.gd`，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-10-clue](../../reports/testing/evidence/2026-12-16-p07-l1-10-clue/)，每组 4 张：1 战斗屏停在线索那一刻、2 选牌附「压怒」、3 跳过后同一时机重开不再附、4 下一次接受后。

## 未覆盖 / 交检验线

- 持续伤害作为来源：规则同 BruteRage 自己的积怒（状态跳的伤害照常积，痛觉残留慢扣那份不算）；正式路线和借用样本都没有自然出现，待统一验证。
- 以血还血的免费出手若在得层那一刻嵌套出手，可能先于这一笔被记下而不算「期间」；样本里没出现，待统一验证。
- 线索句列出手次数与最后一下，不逐下列出（真实战斗 4 秒内可出手十几次）；句子与附属位短句措辞交 Codex 定。
- 与 [QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Brute-Delay.md) 相关的时钟、发现边界在 A2 接入时核对；A1 不写发现。
- 真人 0 人、实机只有云端软件渲染。

## 下一段

A2：接受后每战第一笔合格怒气按 L2-04 `P07BruteDelayEffect` 拆半延后，战记接「暂存的 N 层怒气生效」，发现只在原到期后延后层实际改变一击时记（八问第 7 条），账号发现与偏好同 1F / L1-05。
