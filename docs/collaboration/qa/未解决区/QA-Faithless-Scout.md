# QA-Faithless-Scout · 探头没有计入藏身

2026-12-16 · 待修订与补验。P07-1V [#1527](https://github.com/oZlUche/packsoudc/pull/1527) `2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662` · [交件](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V.md) · [独立复跑](../../../reports/testing/2026-12-16-scout-and-block.md) · [规则裁定](../../推进/acceptance.md#scout-block)

## 已观察到的差异

种子 7，安德烈乌斯明确无信演练，保留左包 2×3 空位，6 级藏身、12 级探头，选神射手。复跑 [09 探头](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_09_peek.jpg) 后不改摆法接 [10 开战](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/p07_1v_zh_medium_10_fight.jpg)。探头报 1.0 秒首次掉血，同一窗口开战却显示首击 8 全挡，2.0 秒才掉血。背包留空的作用在战前提示中消失。只影响候选估算和复用方，未确认正式游戏损失。

[探头读基础结果，开战另计藏身](https://github.com/oZlUche/packsoudc/blob/2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662/core/run/faith/p07_faithless_scout.gd#L395-L446)。[界面用例](https://github.com/oZlUche/packsoudc/blob/2a4d9c97ea6bd89cf6e0cc1963006c0b5b061662/tests/ui/test_p07_faithless_scout.gd#L90-L111) 和[重放](https://github.com/oZlUche/packsoudc/blob/8aa83e4742b1c908f8568e23c178ed91a8d84ddf/docs/collaboration/推进/工作中/claude-2/P07-1V-evidence/replay.md)分别接受了不一致的预期。请修复线程交独立候选，由排查 Codex 复测。

1. 同一公开摆法、同一生效能力、同一确定命中序列，探头应给 4 秒内经藏身后的首次实际掉血。样例应为 2.0 秒。用新副本在首次付款前填一格使空位失效，或只拿探头，应为 1.0 秒。不要用付费后换装去测新估算，重访和读回必须保留首次结果，注明变化且不再花时间。
2. 保留基础未抵消的 1.0 秒对照。用独立的手算命中序列校验估算和开战，不靠两端调用同一个函数相互证明。并核 18 / 19、毒蛇同刻两段（仍是 1.6 秒）、持续伤害先到、全挡到窗口末、早停与未知。同步修订 UI、核心、工具和表格预期，保留负例，证明移除藏身修正会失败。
3. 补核缺对手配置、随机目标选择、隐藏阶段对三行信息各自的影响，不确定的行标未知。验证只看公开信息、同章同点只计一次、猎手实际移动和体力耗尽的结算优先级。关注中英大号选中战点的深色文字。未来真实战斗接入另核，不要求本修复改公共战斗代码。

## 2026-12-16 · [#1552](https://github.com/oZlUche/packsoudc/pull/1552) 补充证据与设计答复

[修复简报](https://github.com/oZlUche/packsoudc/blob/043fab5956cf9e67e6646dd937ac1e8d59c4137b/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Scout.md)，代码 `81527ab1c`。修复线报告留空与藏身生效时首次掉血从 1.0 改为 2.0 秒。由排查线核对原第 1～3 项，主线未复测。沿用本单，不重复认领。

- 标题用「按当前摆法估算开场 4 秒（不计随机效果） / Opening 4 seconds with this layout (random effects excluded)」，行名用「预计首次掉血 / Estimated time to first Health loss」。
- 只看公开信息。缺配置、隐藏阶段或随机选目标可能改变某行的时刻、数值或是否出现，那一行写「未知 / Unknown」。若无法区分影响，所有可能受影响的行均写未知。保留可独立确定的行。只有可靠覆盖整段并确认没有发生才写「未见」。禁止用候选首项冒充确定目标，或消耗正式随机数来猜。已付费快照不重算。
- 补充同类显示证据。主线在 [#1548](https://github.com/oZlUche/packsoudc/pull/1548) [`52c725325`](https://github.com/oZlUche/packsoudc/commit/52c7253252bb81003636cc33daf5a76ecdf0acf6) 的大号重放中，中文第 04、10 帧和英文第 06、13 帧均见深底深字，难辨当前演练与样本。与 1V 战点选中态一起核实，尚未断定同源。修复线程在相关窗口局部设置选中文字色和焦点提示，保留未选、不可用区别，不全局改石片主题。检验线对照中英大、小字号和键盘焦点。只影响选中态辨认，不阻塞四牌合流。

### L2-03 同趟工具 · 合入修正版时同步核对

主线在 [#1548](https://github.com/oZlUche/packsoudc/pull/1548) `5a88b34cc` 运行 `p07_andreus_opener.gd -- --trip`，B 路同一神射手、留空藏身，探头仍报 1.0 秒，实战副本与 1V 账均为 2.0 秒。该版引入 `2a4d9c97e`，不含 #1552。新增证据是[第 153 行](https://github.com/oZlUche/packsoudc/blob/5a88b34cc9f9b063f2860b92c664692e75bcfa57/tests/run/test_p07_andreus_opener_trip.gd#L141-L154)把实际时间严格晚于估算写成了通过条件。直接更新估算会使这一条件失效。

请修复与检验线在采用修正版时同步核 B 路预期、工具表和差集。相同确定条件下，估算和首扣均应为 2.0 秒，基础对照仍为 1.0 秒。另以付费后变更摆法等合法差异证明先手只看实际扣血，不用旧误差作证明。保留原候选作负例，只影响估时展示及相应用例。未在本轮复测 #1552。

### L1-06 · 先手目录接入证据

[#1551](https://github.com/oZlUche/packsoudc/pull/1551) [`179c4029d`](https://github.com/oZlUche/packsoudc/commit/179c4029d079740755f4b5f7ce33e584f1f3fdab) · [主线目录增补](../../../reports/testing/2026-12-16-hunt-main-brute-delay.md#opener-directory)。从万神院第五行打开先手演练，大号中英第 8 帧均见组别和样本选中键深字深底。此次引入二线演练版，未测 [#1558](https://github.com/oZlUche/packsoudc/pull/1558) 修复。沿用本单，合流时核实际取入版本与焦点。

### 12 月 16 日 · L1-07 藏身与首次掉血

[#1566](https://github.com/oZlUche/packsoudc/pull/1566) 核心 `2b54fb293`、流程 `cc9a8c266` · [对照表](../../../reports/testing/2026-12-16-andreus-hide-core.md)。[账目](https://github.com/oZlUche/packsoudc/blob/cc9a8c2667fc2c1566768c76e222671c208b1bc6/core/run/p07/p07_andreus_scout_run.gd#L134-L161) 注释称 first_hp 为首次掉血，却也记录完全抵消。种子 38 第 26 点，留空组 first_hp 为 1.2 秒、实扣 0、抵消 11，整场实扣 345.5。填格同刻扣 11。[流程断言](https://github.com/oZlUche/packsoudc/blob/cc9a8c2667fc2c1566768c76e222671c208b1bc6/tests/ui/test_p07_andreus_scout_run_flow.gd#L174-L181) 实际用其比较首击。请区分首次抵消与首次正扣血，保留同刻段序及全挡记录，核与探头、开场效果共用时只取实际掉血。未见付费入口误报的实证。

战前大号两语就绪提示浅灰字贴近棕底，选牌和战前仍见「选一个出生点」。请区分截图工具直接推进的残留和正常进场表现。核心 run_why 仅测空局与牌目录，流程已补有无选牌，锁格、改信后暂停仍需补核。

### 12 月 16 日 · L1-07 藏身简报补充

[#1566 简报](https://github.com/oZlUche/packsoudc/blob/11c104b985144df7c139e2989c098efa7020111d/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-07-andreus-hide.md)，代码 `cc9a8c266`。新增证据见[六级选牌](https://github.com/oZlUche/packsoudc/blob/11c104b985144df7c139e2989c098efa7020111d/docs/reports/testing/evidence/2026-12-16-p07-l1-07-hide/p07_hide_zh_large_1_slot6.jpg)与[就绪提示](https://github.com/oZlUche/packsoudc/blob/11c104b985144df7c139e2989c098efa7020111d/docs/reports/testing/evidence/2026-12-16-p07-l1-07-hide/p07_hide_zh_large_3_prebattle_ready.jpg)。牌面图标留空，战前 [refresh](https://github.com/oZlUche/packsoudc/blob/11c104b985144df7c139e2989c098efa7020111d/ui/game/p07_andreus_scout_run_note.gd) 在淡字和提醒色间切换。按[显示决定](../../推进/acceptance.md#skill-yield-core)接原单，沿用 #1545 的专属牌图标接入方式，给藏身一枚同包四格图标。核中英三档、焦点可见、移走及放回物品、多块仅一次、跨包无标、无选牌与改信、读回后重算。提示层不得拦拖放、记入存档或代替实际判定。作者全量自测退出 1，独占窗口与 bake 警告按既有基线核对，未作全量通过结论。

### 12 月 16 日 · L1-08 暗记与原牌图标

[#1573](https://github.com/oZlUche/packsoudc/pull/1573) `794735c89` · [实测路径与命令](../../../reports/testing/2026-12-16-andreus-marks.md)。中英大号自动图形第一帧暗记牌面圆框为空，第二帧走图后仍见选择出生点提示。与 L1-07 同类，补在本单，核 #1545 接入后是否仍缺图标，区分辅助走图和实际鼠标进入。暗记用来自两侧的短箭头识别。核缩放后额外百分点和合计是否可读、单向和双向签不挡操作。未确认常规手动流程残留提示。

排查线补差集，核中断前后实到步、传送不加、改信、真实换章与核心点。换敌和搜索遭遇等已有构造样本，见报告。显示问题不挡 A2。

### 12 月 16 日 · L1-08 抢先补验

[#1573](https://github.com/oZlUche/packsoudc/pull/1573) `4b89d7e6c` · [主线定向记录](../../../reports/testing/2026-12-16-rush-star-core.md)。将原暗记的第三来向封顶与传送差集一并保留。抢先补核短首动不早于零、同名实例只改选中件、耐力与弹药照原规则、改信及存退后不能沿用失效选择。看板纸签沿用同级尺寸和字号设置，核小屏缩放及中英三档。

调试加载 [rush_flow 第 149 行](https://github.com/oZlUche/packsoudc/blob/4b89d7e6c2e05fbf08e786e05ba7d49430531385/tests/ui/test_p07_andreus_rush_run_rush_flow.gd#L149) 报 result 与外层后声明变量同名，正常套件退出 0。只核该警告是否仍在，勿将测试变量警告判为战斗错误。

[中英大号可对照的第 3 帧](https://github.com/oZlUche/packsoudc/tree/31bd4c5e1db882016c47d94a10673614e503c47b/docs/reports/testing/evidence/2026-12-16-p07-l1-08-rush/)两件装备按钮的选中差别较小，核是否能在确认前明确指出当前实物。实测第 1、2 帧仍见出生点提示，第 1 帧三张专属牌空圆，沿原单核合流效果。

### 12 月 16 日 · 抢先、借明、狩猎的选中反馈

沿本单交接一次。[#1583 简报](https://github.com/oZlUche/packsoudc/blob/61eaa3c883fa0babf0217ba23286737ece594bdb/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Scout-Marks.md) 与 [#1573 提问](https://github.com/oZlUche/packsoudc/pull/1573#issuecomment-7768246308) 同题。修复线的 `5c54d3a2a` 未改选中样式。已核对 [抢先](https://github.com/oZlUche/packsoudc/blob/81add90f8dd74a22601c692f1fa38bb0f729a971/ui/game/p07_andreus_rush_run_pick.gd)、[借明](https://github.com/oZlUche/packsoudc/blob/3c2bc9731/ui/game/p07_sun_run_pick.gd) 和 [狩猎](https://github.com/oZlUche/packsoudc/blob/3c2bc9731/ui/game/p07_hunt_run_pick.gd) 三处选择块。选中件和另一件悬停时都用 KEY_HOVER 边线，确认前难以判断目标。

采用 [A 方案](../../推进/acceptance.md#star-window-pick)。修复线按三处所在分支分别接入相同样式，不为取样式合并开发候选。保留既有同名位置标识、已确认说明和禁用原因。锁定后仍能认出已选项，取消后再换的规则不变。失效项不得保留可确认外观。只改呈现，不动目标身份、提交条件、次数、费用、存读。

检验线按三处各自有效候选核中英三档。选甲后悬停或聚焦乙时，甲仍唯一实心，乙未被提交。移出、切换、锁定与取消、同名异格、装备卸下、重复确认分别核相关入口。狩猎只核已有选择位，不开放关闭的提交。抢先交件 `81add90f8` 已改回调参数名，合流时保留其短句并去掉重复改名。#1583 的图标和截图工具由检验线按原单复测。

### 12 月 16 日 · L1-09 选牌

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) `2515c3375` 中英大号首帧可见先手准备圆框空白，背景仍提示选择出生点。见[同场牌面](https://github.com/oZlUche/packsoudc/blob/2515c337531f02b4ee6fbdd0bca1b7791d44c9bd/docs/reports/testing/evidence/2026-12-16-p07-l1-09-prep/p07_prep_zh_large_1_slot6.jpg)及[复现](../../../reports/testing/2026-12-16-first-strike-scavenger.md)。沿用原单核专属牌图标和起点提示，区分截图辅助升到 6 级与正常走图。预期牌面可辨，选定出生点后不再提示选择起点。未核合流后是否仍有。

### 12 月 16 日 · L1-09 A2 佯退选件

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) `34bb7febf` · [实测步骤](../../../reports/testing/2026-12-16-feint-scavenger-choices.md) · [中文选件](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/docs/reports/testing/evidence/2026-12-16-p07-l1-09-feint/p07_feint_zh_large_3_pick.jpg) · [英文选件](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/docs/reports/testing/evidence/2026-12-16-p07-l1-09-feint/p07_feint_en_large_3_pick.jpg)。种子 38 原配，战前打开假退，两个「制式短剑」或「Issue Shortsword」只有同名按钮，玩家无法据此对应背包位置。[选项数据](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/core/run/p07/p07_andreus_feint_run.gd#L100-L109)按 UID 区分但只交名称，[按钮](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/ui/game/p07_andreus_feint_run_pick.gd#L58-L68)仍给选中和悬停共用边线色。本轮实测 UID 3 的战斗事件正确，未判为错用实物。中英大号仍见背景起点提示和专属牌空圆框，沿上段核。

将此窗纳入本单原有选中方案。重名时加背包位置，当前项唯一实心，悬停和焦点不改确认目标。核切换两把同名物、移除、重开与零次数，位置随重新摆放更新，保持 UID 和失效拒绝。请修复线与检验线处理，无需合并开发分支。

### 12 月 16 日 · L1-09 分支复测

[报告与日志](../../../reports/testing/2026-12-16-qa-candidate-recheck.md) · 两支均以 `34bb7febf` 为基线，各自通过以下范围，未合流。

- [#1592](https://github.com/oZlUche/packsoudc/pull/1592) `eb2cb373c` 四张专属牌图标及常驻、主动标记通过。中英三档截图辅助不再残留起点提示。此支选件仍同名。
- [#1594](https://github.com/oZlUche/packsoudc/pull/1594) `27b171243` 中英大号同名短剑位置可辨，唯一实心、焦点移动、移除拒绝、挪位重开、零次偷袭和开战 UID 通过。此支不含 #1592。合流后再核两项同时生效、小中号选件、悬停与键盘实际移动。原单其余项保留。

<a id="ten-impact"></a>
### L1-18 A2 · 闪避命中附着与改信覆盖

[简报未覆盖项](https://github.com/oZlUche/packsoudc/blob/534e8544eebcbc2816ca80577876db3deaf6df86/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-18-more.md) · [主线定向记录](../../../reports/testing/2026-12-17-p07-ten-brute-guard.md) · [裁定](../../推进/acceptance.md#ten-four)。#1677 代码 c7e9b3f14，测试更新后 534e8544e。以下为补验请求，未确认常规玩法存在缺陷。

- [落伤前取消](https://github.com/oZlUche/packsoudc/blob/534e8544eebcbc2816ca80577876db3deaf6df86/core/run/p07/p07_andreus_ten_dodge.gd#L82-L102)只直接显示伤害包取消。请检验线对照必闪、概率闪避和未闪时同次命中附带状态、吸血、真伤、多段及出手触发。按出手编号核，命中效果不能越过闪避，出手本身的代价仍在。独立持续不耗必闪。若有偏差由修复线在原目标处理。
- 十牌列出和关闭开关不足以证明改信。核十个 ID 应测与实际触发差集、改信与读回、固有闪避仍在而无信专属不再误触。仅影响相应组合。
- 自动图形中文大号第 1 帧见升级提示，第 3 帧战前仍见「挑一个出生点」。沿本单既有起点提示核正常操作与辅助跳转的差异。第 4 帧之后有渲染退出清理日志，区分工具退出与玩法。无需重开起点单。

<a id="four-hint"></a>
### 12 月 17 日 · 战前四秒取帧补证

[L1-22 #1731](https://github.com/oZlUche/packsoudc/pull/1731) 4f2bbd73f，[命令与输出](../../../reports/testing/2026-12-17-p07-honor-seed.md)。目标 20 已显示开战键，中文大号窄版工具第 3、5 帧的两盘之间仍见「挑一个出生点」。预期选完出生点后收起。请沿既有记录核正常进入与工具快进的差异，未确认正式流程受影响。

<a id="t23-input"></a>
### T23 失血与抽样 · 12 月 17 日

[三线交件](https://github.com/oZlUche/packsoudc/blob/fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827/docs/collaboration/推进/工作中/claude-3/P07-T23.md)，代码 4551efabd，底层 937d14acf。反馈 other_loss 仅给 loss，未给 loss_in，演练以事件 amount 兜底。请核自损输入、实际扣血和展示的一致性。另核同一来袭两侧显式取 99 排除固有闪避与不指定 roll 的种子分支，避免随机变化误判为洞察差异。不要求改正式概率。主线前轮核过固定样本，未确认其他调用方受影响。 [本轮证据](../../../reports/testing/2026-12-17-p07-six-trials.md)

### 12 月 17 日 · T23 失血与抽样子项通过

[#1754](https://github.com/oZlUche/packsoudc/pull/1754) fe399ddbf [独立核验](../../../reports/testing/2026-12-17-qa-star-loss.md) 1577 项通过。两种自损顺序、重发、中英文窗口文本、两侧固定 99 和省略 roll 的 256 对种子一致。仅关闭该子项，不改概率，其余调用方和原单其他范围未覆盖。

<a id="t26-clock"></a>
### T26 预计与实际首动 · 12 月 17 日

[T26 #1758](https://github.com/oZlUche/packsoudc/blob/0c65ed3bd84d67b509515e7e4bb2ba02ecb58419/docs/collaboration/推进/工作中/claude-3/P07-T26.md)，代码 347904fb7，记录 0c65ed3bd。开发者报告「只受持续伤害」样本仍将 compare 的 1.2 秒列作敌方首动，事件行该刻只有持续伤害，敌方尚未自主出手。请核两处文字是否会让玩家误读。预计首动与实际事件应明确区分，未发生时不要写成已出手。限定在样本说明，不改削血、判定、正式战斗。主线前轮核事件表与图形回放，本轮未重测。 [本轮记录](../../../reports/testing/2026-12-17-p07-theft-ledger.md)

### 12 月 17 日 · T26 首动说明 P3 待修

[#1758](https://github.com/oZlUche/packsoudc/pull/1758) 0c65ed3bd [中英独立复现](../../../reports/testing/2026-12-17-qa-keys-clock.md)。只受持续伤害 → 普通偷袭 → 全部揭晓，事件明确尚未出手，摘要却称敌早 1.2 秒。普通样本实际出手对照正常。建议在演练窗 first_line 及相关提示区分预计与实际首动，补中英两组断言，保留 +8、+4 和正式判定。待派单、分支、PR 及复测。

### 12 月 17 日 · T26 首动说明独立通过

fix-06 [#1776](https://github.com/oZlUche/packsoudc/pull/1776) fix/QA-Faithless-Scout-T26-r1，f3a78ee36 → e64440851。[中英大字、窄版和同刻对照](../../../reports/testing/2026-12-17-qa-three-rechecks.md)符合主线方案 A。持续伤害不记自主出手，未揭晓与全程未出手分开。仅关闭该分支复测，待合流。其他字号、真人与实机未测。

<a id="actual-merged"></a>
### T26 首动说明已合回

主 Codex 已核 [#1780 独立结论](../../../reports/testing/2026-12-17-qa-three-rechecks.md)及[原始观察](../../../reports/testing/evidence/2026-12-17-qa-three-rechecks/results.txt)，GitHub 与原目标分支一致。仅限演练说明，战斗判定不变。

- [#1776](https://github.com/oZlUche/packsoudc/pull/1776) T26 分列预计和已揭晓的实际首动。验收代码 `f3a78ee36` 后仅追加文档和证据，绑定头 `e64440851ce98193890841f306949f728982ee9c`，合回 `collab/p07-t26-initiative-trial-r1`（原头 `0c65ed3bd`），回读 [adfd8d507](https://github.com/oZlUche/packsoudc/commit/adfd8d507caf5d7b4eb39c8d65dd8b1e71be5559)。
