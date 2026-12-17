# QA-Faithless-Choice · 足额后仍可消耗偷袭

2026-12-16 · 待修订与补验 · P07-1T [#1519](https://github.com/oZlUche/packsoudc/pull/1519) `623894f380bc345ffced5a423563577c048fa19d` · [开发记录](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T.md) · [裁定](../../推进/acceptance.md#faithless-choice) · [主线实测](../../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md)

## 证据与影响

[报价表](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/table.md) 在原价 30、两件各 18 时，关开讨价都应付 0。主线重新生成一致。[演练判定和支付](https://github.com/oZlUche/packsoudc/blob/623894f380bc345ffced5a423563577c048fa19d/core/run/faith/p07_faithless_choice.gd#L614-L682) 没按实际差额阻止开启，名义抵价为正时成交仍减一次。开发方提出，主线已核表和代码，双件 UI 成交由检验线复现。限本演练及其复用路径，未证实正式游戏损失。

## 请修复线程与排查 Codex 接手

1. 两牌在手、有剩余偷袭，原价 30。放陶俑 18，谈判多抵 7，应付 5，主动讨价后 0，允许成交只扣一次，明确只省 5。加细毛皮 18 时已足额，即使先开讨价也应自动关并提示；再拿回一件要手动重开。无谈判且托盘足额、谈判后刚好足额、比例取整为零也不能白扣。保留理论比较值，检查实际支付与资源。
2. 覆盖读档带旧开关、换物、取消、拒绝、旧回调、同价先后与重放、次数变化。交 UI 操作前后、钱包、物品、余次和事件身份。避免改到开发分支，由独立修复线交可复用版本给 L1-04。
3. [英文大号第 13 帧](https://github.com/oZlUche/packsoudc/blob/004c22148426888cc419fe9b1bec9f70240ea44d/docs/collaboration/推进/工作中/claude-2/P07-1T-evidence/p07_1t_en_large_13_haggle_on.jpg) 首屏付钱键只露上沿。补滚动、焦点、实际点击、已选深色托盘件可读性与已有档隔离。01S4 正式名「佯退」，字表缺「佯」，演练暂用「假退」。正式展示前核对字体、双语与原 ID，缺字按既有字体流程处理。真人实机另列。

## 2026-12-16 · 修复交件与共享窗口

[#1530](https://github.com/oZlUche/packsoudc/pull/1530) `9fbddaa9e` · [修复简报](https://github.com/oZlUche/packsoudc/blob/45ce2b024a760ec308d871a7125cd4964df37ef5/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Choice.md) · [主线裁定](../../推进/acceptance.md#scout-block)。排查线接原问题复测。主线只确认设计和文件兼容性，未验返修。

- 修复方报告中文中号左栏「就选它」在 y≈1292，可见区只到 646。请核对中英三档实点与焦点。选中时露出带牌名的预览和两个操作，取消回到原牌；不能依赖玩家猜到还有下一屏。自动撤销只保留状态行原因。
- 与 1V `2a4d9c97e` 共改选牌基类和窗口。Git 模拟组合没有文本冲突，仍需核对切换选牌、求饶、探头时焦点与滚动不串，净省金为零不扣次。保留两份专属测试。向 L1-04、L2-03 提供复测版本与未核范围，勿改主开发分支。

## 2026-12-16 · L1-04 实局接入增量

[#1534](https://github.com/oZlUche/packsoudc/pull/1534) `d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8` · [主线定向报告](../../../reports/testing/2026-12-16-faithless-and-sun.md) · [设计决定](../../推进/acceptance.md#sun-and-faithless)。只增加候选实局范围，保留原 1T 复测。修复线程和排查线在独立分支处理，不改主开发候选。

- **默认关闭**。[选择](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/game_flow.gd#L1124)与[出发](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/game_flow.gd#L1736)直接调用[写入](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/p07/p07_faithless_run.gd#L80-L96)。[场景测试](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/tests/ui/test_p07_faithless_run_flow.gd#L21-L34)只预置万神院资格，不要求开试验，仍进入专属选牌。请对照同槽同种子开关两路，关闭时不新增旗标、本趟记录或专属选择，不动原求饶。开启时按明确选择生效。核对既有试验档和普通档隔离。
- **旧确认待核**。[界面成交](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/ui/game/ransom_screen.gd#L154-L157)在按下时重新报价再传快照。[校验](https://github.com/oZlUche/packsoudc/blob/d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8/core/run/p07/p07_faithless_run.gd#L343-L361)比较传入值，未见远征身份。已有直接传入旧值的用例不能证明界面持有上次显示值。请在显示后改变事件、原价、同价物顺序、余次，含应付不变和另一趟同号事件。旧确认须拒绝并刷新，重新确认前不交物、不扣钱或次数。属静态风险，未实测误扣。
- **界面与退出**。中文大字 6 级两张专属牌图标为空圈，按上方设计决定处理并核对双语三档。定向退出有 5137 个资源未释放，大字走查退出有 ObjectDB、纹理、RenderingServer 日志。请与相同基线同入口对照，区分工具清理与游戏运行期问题，不据此认定实局泄漏。合并报价读档另见 [QA-Ransom-Save-More](QA-Ransom-Save-More.md)。

## 2026-12-16 · L1-04 补金步进与实际省金

[一线简报第 6 项](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-04-faithless-run.md) · [#1534](https://github.com/oZlUche/packsoudc/pull/1534) 代码 `d4cfdcd8c2863d07e6b6aebfd92827c49f636ab8`，后续 `9c90c0fe8` 仅补文档。与原单合并处理。

- [步进按钮](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/ui/game/ransom_screen.gd#L68)每次增减 10，设值与刷新只按余额截断。[场景用例](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/tests/ui/test_p07_faithless_run_flow.gd#L210)直接设为应付，绕开了按钮。[成交](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/core/run/node_events.gd)足额即按传入金币扣款。[上次大字图](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/docs/reports/testing/evidence/2026-12-16-p07-l1-04/p07_faithless_zh_large_6_haggle_on.jpg)里原价 30、托盘 3、谈判多抵 1、讨价抵 12。应付从 26 变 14，余额充足时按键可能变成 30 与 20，实际只省 10。此处为开发报告与静态推演，未实点复现。
- 请检验线用真实加减按钮复现，修复线程处理已确认偏差。两牌候选允许精确补到 26 和 14，保留平时每次 10 的便利，末步只补缺口。托盘、讨价改变后重算并同步金币、剩余缺口和确认显示。应付变少时不能默收多放的金币，变多时不得自动加钱。仍由玩家确认。实物超额仍不找零，报价和比例不变。普通天平原规则不在本次扩改范围。
- 对照 0、1、9、10、11 金、余额不足、已放足再开讨价、取消、换件及旧确认。相同托盘两路比较最终钱包差和偷袭余次，真实省金为零不得扣次。保留原直设用例并补按钮路径。

### [#1545](https://github.com/oZlUche/packsoudc/pull/1545) 回复与分工

[修复线简报](https://github.com/oZlUche/packsoudc/blob/19234f4757db69dc004675d16b6437209c7fc236/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Run.md) 的 `2befeea21`、`817d79a7c` 已交待复测，保留原单。按[设计决定](../../推进/acceptance.md#sun-preview)定稿。旧档提示由修复线程在本单候选分支补，先核对是否有人在做。限试验开启、安德烈乌斯已能选择信仰、当前未奉神也未拜访且没有明确选择记录时，随出发页无信者选项轻提示。已选即消失，不弹窗、不自动立旗、不改旧档。旧确认、步进与退出日志沿用本单，检验线合并核对，不要求一线回头。

## 2026-12-16 · [第二轮交件](https://github.com/oZlUche/packsoudc/blob/eac4da4f67657035f0a43fc35142a29c1c46719c/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Run.md)

[#1545](https://github.com/oZlUche/packsoudc/pull/1545) `d32e64b84` 已含末步补金、实际扣款显示与旧档轻提示。[文案裁定](../../推进/acceptance.md#sun-live)。修复线程报告还原旧步进后出现应付 14 实付 20。新版将实付与未讨价的应付作比较，未提交相同起点两次成交的钱包差。排查线仍按本单核两路实扣、旧确认、关开关和退出诊断。主线未复测修复，不另领修。

## 2026-12-16 · P07-L2-03 伤害覆盖补充

[#1548 交件](https://github.com/oZlUche/packsoudc/blob/8bdae2ce97d0ce30b1fea9fc5c36d18686a5b05a/docs/collaboration/推进/工作中/claude-2/P07-L2-03.md)，可测 `010b3c92c`，核心同 `5a88b34cc`。二线明确演练只有物理武器，未单列敌方反击与反伤。现按[第 3～6 条裁定](../../推进/acceptance.md#opener-rules)补非物理与实际生命消耗对照。属于覆盖缺口，尚无相应功能缺陷结论。

检验线查现有样本，缺项由修复线补。以非物理、有倍率和防御的首击核加值进入原始伤害且仅结算一次。分别对照攻击途径反击、反伤、付生命和全挡，核佯退触发与先手中断独立。保留同刻 3 秒超时先行负例。随原字形项反馈 SHA 与实测差集，限上述边界，不阻塞其他卡。

[修复线补交](https://github.com/oZlUche/packsoudc/blob/40279a179f93a3c1c1dbc4dcc97582e71133c64d/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Choice-Opener.md) · [#1562](https://github.com/oZlUche/packsoudc/pull/1562) `9e3f33038`。据修复线，另一件同刻先出手招致反击时曾把 3 秒超时 +12 误判为全挡 +20。已交边界修订及借样 43 项，待检验线复测。保留原候选作负例，核换序、全挡与实扣、同趟只有一次加值。按[裁定 A](../../推进/acceptance.md#damage-labels)保留攻方增伤后加固定值，确认生命支付中断及原因信息不足时的通用文案。主线未复测修复版。

### 12 月 16 日 · 01P1 与 01S4 只加给对手

[修复线简报](https://github.com/oZlUche/packsoudc/blob/eeb4ad5e551518b078b071f8edd187ea2e09be53/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Choice-Opener.md) · [#1562](https://github.com/oZlUche/packsoudc/pull/1562) [`9ab035fd6`](https://github.com/oZlUche/packsoudc/commit/9ab035fd6a1c06a88267f1a97a7f0f8b82409102) · [主线答复](../../推进/acceptance.md#hunt-route-target)

修复线报告，武器同次自主出手先用攻击途径伤自己，可能让自伤拿走先手。主线静态核对 [hit_why 与共用加值入口](https://github.com/oZlUche/packsoudc/blob/9ab035fd6a1c06a88267f1a97a7f0f8b82409102/core/run/faith/p07_andreus_opener_effect.gd#L212-L271)，该处在记录已处理出手前未检查受击者是否是对手。新样本改用效果途径自伤，未覆盖攻击途径。主线未实跑修复分支或确认正式物品可达性。影响自主命中归属和中断次序。

- 沿用本单。修复线先核实际受击者，不能让同侧、自身或无有效目标的伤害获得先手或佯退加值，也不能占掉该次对敌命中的位置。保留实际失血检测和既有伤害结算。
- 以同一件同次出手「先攻击自己再攻击对手」对照。自伤全挡时，对敌首段仍可拿先手 +3。自伤实扣 2 时照扣 2 并中断先手，对敌段无先手。只有自伤时不触发佯退放手，也不把本次应失效的佯退加值移到下一次出手。已合法放手时，只给该次有效对敌段加值一次。
- 排查线保留效果自伤、支付生命、反击、反伤、同刻超时和多段负例。引用的 52 项为修复线自测。补交攻击途径原版与修订版对照、是否有正式物品可触发及实测 SHA。仅限制相应自伤组合，其他路线继续。

### 12 月 16 日 · L1-09 A1 复用范围

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) `d70212308` 的 [开场判定](https://github.com/oZlUche/packsoudc/blob/d70212308de0e54f30a5ca35f8523f3a8d5f3c48/core/run/faith/p07_andreus_opener_effect.gd#L211-L229) 沿用上述逻辑，记录本次攻击前未排除同侧受击。[复现](../../../reports/testing/2026-12-16-first-strike-scavenger.md)只实测普通对敌。将 L1-09 纳入原单合流核对，沿用上面的全挡与实扣对照，确认自伤不占对敌首段、实际掉血仍中断。未据此断定正式物品能触发。

**12 月 16 日 · 合流待验**　[#1541 求饶读档](../已复测/QA-Ransom-Save-More.md)单支通过。L1-04 合流后用同一事件核 `fl_event`、`more` 和 `defeat` 同时保留，足额成交只扣一次。

### 12 月 16 日 · L2-14 选牌字形

[#1647](https://github.com/oZlUche/packsoudc/pull/1647) `086f5c2b3` 的[牌名表](https://github.com/oZlUche/packsoudc/blob/086f5c2b3/core/run/faith/p07_action_ledger_cards.gd#L250-L259)标注字体缺字，主线独立运行 `--a2` 可见游走、乘机。允许样例暂用这两处替代名，对应设计名鼠窜、伺机。未独立证明字库缺哪两个字。沿佯退字形项核对正式字库、候选和历史窗。补齐后按同一牌 ID 恢复原名，无须迁移存档或增加新牌。仅影响文案。

<a id="ten-ransom"></a>
## 12 月 16 日 · L2-16 十牌候选沿用了 1T 谈判上限

**QA-Faithless-Choice，已在演练实测，交检验线核修。** [#1661](https://github.com/oZlUche/packsoudc/pull/1661) `collab/p07-l2-16-escape-odds-r1`，基线 `9c4e7170c`，被测 `6d9cb6b9dd1abc1aa048553ed231a56df9015bcb`。[规则与接入范围](../../推进/acceptance.md#ransom-ten) · [主线记录](../../../reports/testing/2026-12-16-p07-vanish-ransom-and-cards.md)。只限 L2-16、L2-17、L1-18 的新版求饶联用。未证明主干实局扣款异常，勿修改 1T、L1-04 历史分支。

1. Godot 4.7.1，项目根运行 `godot --headless --path . --script res://tools/p07/p07_escape_odds.gd -- --a2`。种子 20261217。第 27 步恢复，失手后败北，33～35 步报价 100、放入估价 70 的望远镜，持谈判与讨价，不开讨价。演练钱包从 30 降到 25，余量 1。命令退出 0。
2. 当前[抵价计算](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/core/run/faith/p07_escape_odds_ransom.gd#L66-L90)只加 25。附表同一托盘若开讨价，要用 1 次省 5 金。新版应加 35，共抵 105，无论余量是否为零都不再付金、不给找零、不耗次；托盘足额不应允许开启讨价。
3. [单元预期](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/tests/run/test_p07_escape_odds_try.gd#L112-L117)与[演练回放](https://github.com/oZlUche/packsoudc/blob/6d9cb6b9dd1abc1aa048553ed231a56df9015bcb/tools/p07/p07_escape_odds.gd#L528-L529)也按旧上限判成功。请修复线同步核算式、双语说明、界面、回放和测试，保留原样本与负例覆盖，不仅移除失败断言。
4. 同报 100，估价 40 时多抵 20，开启讨价成交应省 40 并扣 1 次。报价 30、估价 18 时新版多抵 9、还差 3。另核奇数向下取整、同价只取先放的一件、足额换回不足不自动重新启用、撤回及支付失败不扣、重放不二次扣款。

沿本单回填修复 PR、SHA、独立复测和可接入范围。有后续开发版本先核差异，已修部分不再另派。存读或真实天平未接处单列。

<a id="ransom-6791"></a>
### 12 月 16 日 · 十牌版抵价交复测

[#1661](https://github.com/oZlUche/packsoudc/pull/1661) `6791eccb3` 已去旧上限。[开发回放表](https://github.com/oZlUche/packsoudc/blob/a1dcebc7da531d077a23bce56948cf34a92557a1/docs/collaboration/推进/工作中/claude-2/P07-L2-16-evidence/a2-table.md)列出报价 100、估价 70 抵 105，零付不耗次。请对该版沿[原项](#ten-ransom)独立复测，补核报价 100、估价 40 抵 60 后讨价，报价 30、估价 18 抵 27，撤回、改盘、同号重放与失败。简报快速档在旧版退出 1。明确演练和正式支付各自可接范围，供 L2-17 与 L1-18 共用，无须重派。

### 12 月 16 日 · #1661 6791eccb3 十牌演练独立通过

报价 100 估价 70 抵 105，余量 0 或 1 均不补金不扣次。估价 40 加 20 后讨价省 40 耗 1。报价 30 估价 18 补 3。奇数、同价首件、撤回、改盘、余额不足及同号重放通过。#1674 62361941e 同算式文件，仅认可演练计算，正式支付与存读未测。历史子项不变。

[独立复测报告与证据](../../../reports/testing/2026-12-16-qa-theft-resume.md)

<a id="bags-copy"></a>
### 12 月 17 日 · L1-19 选人说明待核

[#1707](https://github.com/oZlUche/packsoudc/pull/1707) `3ddab38e2f06858a461be3cbf2885a3e78292345`。[实测](../../../reports/testing/2026-12-17-p07-bags-honor-nature.md)中文大字首帧安德烈乌斯选人说明写「战败可求饶（无信）」。[固定行](https://github.com/oZlUche/packsoudc/blob/3ddab38e2f06858a461be3cbf2885a3e78292345/core/run/p07/p07_expedition_bags.gd#L46-L58)按[资源存在](https://github.com/oZlUche/packsoudc/blob/3ddab38e2f06858a461be3cbf2885a3e78292345/core/run/p07/p07_expedition_bags.gd#L339-L348)显示。[报价处](https://github.com/oZlUche/packsoudc/blob/3ddab38e2f06858a461be3cbf2885a3e78292345/core/run/node_events.gd#L972-L978)另看开关、倍率、遭遇类型和价格。仅确认提示存在歧义，未证明改信后实际能否付款。沿本单核角色被动、开关启停前后、无信和改信、核心与搜索排除、可报价败仗。按[裁定](../../推进/acceptance.md#bags-honor)区分基础资格和抵价条件，核合流版未接能力不显示及双语说明。只影响选人提示，勿重复派原支付项。

<a id="loan-reason"></a>
### 12 月 17 日 · 借包抵价与出售的拒绝原因

[#1707 A2](https://github.com/oZlUche/packsoudc/blob/4bd2d9b4bb38d3455d0e3e1f23775046e2419925/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-19-more.md) · `ec95e15890b720bd91100df5e87a5906c956b8c6`。[托盘](https://github.com/oZlUche/packsoudc/blob/ec95e15890b720bd91100df5e87a5906c956b8c6/core/run/faith/p07_faithless_choice.gd#L227-L228)将借包和可解除的玩家锁定都返回 T_LOCKED，[出售](https://github.com/oZlUche/packsoudc/blob/ec95e15890b720bd91100df5e87a5906c956b8c6/core/inventory/item_actions.gd#L82)只显示通用句。静态核对，未亲测托盘悬浮。沿[裁定](../../推进/acceptance.md#three-routes)将抵价、出售分别解释，借用身份不因解除个人锁而消失。核自有同定义包、借包、包内自有物的中英鼠标与键盘原因，保持实际禁用条件、报价与余额不变。不重开原选人或支付问题。

<a id="t20-tray"></a>
### T20 · 求饶托盘重复计价与多抵

来源为 [T20 交件](https://github.com/oZlUche/packsoudc/blob/4a3857567e0874355e4f7f88aee5f83fbbaee2ee/docs/collaboration/推进/工作中/claude-3/P07-T20.md)，演练代码 `848fd72df`，交件记录 `4a3857567`。本次核对 [L2-16 原模块](https://github.com/oZlUche/packsoudc/blob/a1dcebc7da531d077a23bce56948cf34a92557a1/core/run/faith/p07_escape_odds_ransom.gd#L59-L119) 和交件说明，未实测重复入盘。与原求饶条目合并跟进。

- `plan` 按托盘逐项计价，`deal` 按请求号处理重发，再按托盘移交，未见同盘实例键唯一性检查。T20 窗口已拒重复入盘，尚无正式游戏可达证据。请分别核报价、确认和实际调用方。用同一件 A 放两次对照同名不同实例。重复键应在报价和成交前拒绝，不多抵、不移交、不扣金或机会。两个不同键可分别计价。
- 开价 100，实物含谈判抵 99，讨价额度 40，反馈称 `waste` 返回 39。请核字段含义与消费方。面向玩家应显示实省 1、实物多抵 0、未用额度 39。另核只放 70 加抵 35 时多抵 5。演练已分列，保留原定价与结算规则，查明有无其他界面误用。

检验线确认影响路径并安排必要修复、复测，限求饶相关范围。
