# P07-L1-10 r1 · A2：蛮神压怒，用当前强度换晚一击（claude-1 简报）

- 卡：[P07-L1-10](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-10.md) A2；接入标准 [压怒八问](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#brute-rules) 第 1～8 条。A1 见 [2026-12-16-claude-1-P07-L1-10-brute-clue.md](2026-12-16-claude-1-P07-L1-10-brute-clue.md)。
- 分支 `collab/p07-l1-10-brute-delay-run-r1`，PR [#1590](https://github.com/oZlUche/packsoudc/pull/1590)，候选，勿合并。
- **A2 可测 SHA = `b719f56f3`**（代码、测试、截图工具与证据在 `7f9fcf2f7`；`b719f56f3` 只把一处注释里的取整符号 ⌊⌋ 改成文字，全量的字集覆盖查到它们不在字集里）。压怒本身用 L2-04 `39cb66031` 的 `P07BruteDelayEffect` 原样（`836aa9a11` 引入），时钟、拆半、同刻顺序、不重算累计 / 不再出手 / 不续期都不另写。

## 入口

A1 的「压怒」在普通选牌处接受（或账号发现后开着偏好，下一趟直接「选用」）→ 本趟之后每一场真实战斗：怒气规则前后接 L2-04 两条。每战第一笔合格怒气 N 层，先给 N − ⌊N/2⌋，⌊N/2⌋ 层在原持续期一半后进来、再持续一整段。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 编进玩家 | `BruteRagePerk.compile_into` → `P07BruteDelayRun.around_rage`：接受了 = `P07BruteDelay.attach`（不再放线索规则）；改信离开蛮神 = 都不放 |
| 账 | `P07BruteDelayRun.account(result)`：本方压怒战记 → {n, now, later, entered, lapse, found, uid, at, delta}；`receive` 记进 `last`（按战斗键去重） |
| 发现（八问第 7 条） | 只认 L2-04 的发现候选（原到期后、延后层还在、按层多算了伤害、这一击落下且有扣减），并且：多算的是伤害（只有护甲差 = 不算）、这一击没有让对手在同一刻倒下（打倒的那一下去掉延后层也可能一样打倒，证据不足，不算）。只记第一次；取消、零效果、没进来、短战都不算 |
| 账号 | `MetaState.brute_share`（同 `earth_share` 的取法与落盘），结算时 `commit` 与结算同一次落盘；`GameFlow.brute_memory_open / brute_memory_prefer`；万神院 `BruteMemory` 一行「已发现【压怒】」+「奉蛮神时在选牌处给出」开关（默认关，只管下一趟起） |
| 偏好 | 开局拍下；开着偏好的一趟，第一次普通选牌就附「选用【压怒】」，没见过线索时不写「少几层」那句 |
| 战记（八问第 5、8 条） | 压下：「压怒：这一笔 2 层先给 1 层，1 层暂存到 2.6 秒。」生效：「暂存的 1 层怒气生效。」（那一刻怒气规则自己补层的那条不另写获得，也不归给上一件武器）；倒下 / 结束前没进来：「暂存的 N 层怒气没来得及生效：已倒下 / 战斗结束。」改变的那一击：「暂存的怒气让 X 这一下按层多算 0.8。」（计算值，不写成实际损失）；没开始写原因（重新计时 / 散去再给 / 有上限）。逐击对照、散去、暂存分离不写 |

## 正式路线（`tests/ui/test_p07_brute_delay_run_flow.gd` 45 条）

A1 路线接受后打下一场（屠夫）：0.6 秒挨一刀失去 4 → 2 层，先给 1、暂存 1 到 2.6 秒，2.6 秒生效；起手没有按层增伤的牌，没有发现（如实）。账记进本局，战记有压下与生效两句。另一帧：万神院没发现不显示那一行；发现后显示、开关写账号并落盘；开着偏好出发，第一次普通选牌附「选用【压怒】」、键「选用」、没有「少几层」那句，选用即生效。

## 核心（`tests/run/test_p07_brute_delay_run_live.gd` 37 条，L2-04 演练样本 = 真实怒气规则与伤害结算）

| 样本 | 结果 |
|---|---|
| 第 1 秒 8 层、持续 4 秒、快手 2 秒一下（急躁） | 即时 4、延后 4，3 秒进；6 秒那一击按层多算 0.8、对手没倒 = 发现 |
| 慢手 2.6 秒 | 5.2 秒那一击 = 发现 |
| 4.5 秒提前结束 | 进来了，原到期前结束，不算 |
| 2.4 秒倒下 | 没来得及进（已倒下），不算 |
| 对手只剩 40 | 那一击打倒对手，不算 |
| 只 1 层 / 怒意延绵 | 没拆，没有账；延绵写「没有开始」与原因 |
| 裸怒气 | 层数照拆，没有按层增伤，不算发现 |
| 奇数 5 层 | 即时 3、延后 2 |
| 战记 | 压下、生效各一句；3 秒怒气规则补 4 层那条事件在，战记只写「生效」不写获得；1 秒原始获得照写 |
| 本局与账号 | 短战记账不发现 → 接上一击记发现与哪一场 → 同场再交不重记 → 只记第一次；存读一致；没发现开不了偏好；commit 只记发现、不重记；偏好开局拍下 |

八问第 4 条的 3、5、7 秒边界、恨意、重叠、第二笔、到期同刻等由 L2-04 原测试 `tests/run/test_p07_brute_delay.gd`（随引入一起跑）覆盖，本卡没有改规则。

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_brute_delay`（L2-04 原测试 + 本卡三份） | 257 / 4 套件通过，退出 0 |
| `/test_p07_brute_delay /test_layering /test_brute_188b /test_p07_sun_run /test_mechanic_log_keys /test_battle_narrator /test_p07_pantheon_play /test_p07_1f` | 778 通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增与改动的汉字都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`7f9fcf2f7`，独立工作区） | 67319 条断言，2 条未过：本段注释里的 ⌊⌋ 不在字集（`test_fonts_168` 与内容校验各报一次），`b719f56f3` 已改，`/test_fonts_168` 复核 42 通过、退出 0；SCRIPT ERROR 0；退出 1 另含基线 5 条独占窗口 ERROR + 3 条 `bake.gd` 警告；连导入约 28 分钟 |

截图（`tools/p07/p07_brute_delay_run_shot.gd` 第 5～7 帧，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-10-held](../../reports/testing/evidence/2026-12-16-p07-l1-10-held/)：5 压下那一刻、6 暂存的生效那一刻、7 万神院「已发现【压怒】」一行（账号发现为截图工具里的测试控制）。

## 未覆盖 / 交检验线

- 实局发现：正式路线起手没有按层增伤的牌（急躁、破甲），实局里没有走出一次真实发现；发现只在演练样本的真实结算上核过。待统一验证。
- 发现判定是保守的：打倒对手的那一下一律不算（八问第 7 条「两边都只扣剩余 1 点血」的更细对照没有做逐项重算）；只有护甲差不算（[QA-Brute-Delay](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Brute-Delay.md)「破甲来源识别不等于有效额外扣甲」）。若要按留有余量逐项重算，交 Codex 定方案。
- 「按层多算 0.8」是计算值；战记没有另写实际损失差。
- 恨意额外一层、非整拍应到的边界沿用 L2-04 版本；QA-Brute-Delay 第 1 节的「恨意不占机会、非整拍取首个不早于应到的节拍」本卡未改，按差集交检验线。
- 战前屏没有压怒提示（卡没要求）；`last_line` 已备好，是否显示交 Codex。
- 真人 0 人、实机只有云端软件渲染。
