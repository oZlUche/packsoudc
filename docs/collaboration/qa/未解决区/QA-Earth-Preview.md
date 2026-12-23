# QA-Earth-Preview · 练习窗选中态与随机状态补验

待核对 · [#1447](https://github.com/oZlUche/packsoudc/pull/1447) `9a5cf650c84293d6743c3964a06445f5fd71e235` · [主线实测](../../../reports/testing/2026-12-15-earth-preview-bag-ui.md) · [开发截图](https://github.com/oZlUche/packsoudc/tree/b3ca61eb5/docs/collaboration/推进/工作中/claude-2/P07-1H-evidence)

- 1600×900，中文中号步骤 02「驻扎」、英文大号步骤 10「Refine」，选中的样例和牌名为深字深底，辨识主要靠下划线和右栏。核对中英三档选中、悬停、焦点和滚动后仍能辨认当前牌与样例。需要修订时优先局部改善文字反差，勿为演练改动全部正式按钮。
- 交接明确指出音效会用全局随机，现有预览回放静音。请补有声点击与不打开预览的同种子对照，分开记录音效随机、实际选牌结果、局内随机和存档。再对已有待选牌的局核对草稿不会改变已摆出的牌，预览只说明下次范围。未发现改写抽牌的证据，不把未测情形当成已确认缺陷。
- 正常练习交接继续。仅在会改变正式状态时反馈主线，不开放正式禁用。

## 追加 1M 窗口 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-memory-and-layout.md) [#1504](https://github.com/oZlUche/packsoudc/pull/1504) `5e472c5ac`。英文大号 [02 磐石](https://github.com/oZlUche/packsoudc/blob/9689af6d7/docs/collaboration/推进/工作中/claude-2/P07-1M-evidence/p07_1m_en_large_02_look_rock.jpg) 与 07 支柱的选中项仍深字深底，随既有选中态核对。试摆演练静音，样例未含赠物牌。请用合法可达批次补宝石化等赠物副本，若规则排除则记录理由。核对预览关闭前后无赠品、无编号或随机流漂移，实选只发一次。接入带领悟的版本后对照发现与偏好，正式页的有声操作与焦点留给 1R。

## 追加 1L 证据 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-trial-and-draw.md) [#1497](https://github.com/oZlUche/packsoudc/pull/1497) `6751ed841` 对照试抽已核。英文大号 draw_same 的选中项深色字配深色底，随 1H 核对选中态。该样例只用信仰重选，请补已有真实档中科技与信仰重选的组合，核对双侧消耗、拒绝时均不变、演练不写全局与原档。

## 追加 1K 证据 · 2026-12-15

[#1491](https://github.com/oZlUche/packsoudc/pull/1491) `376914564` 的[主线重放](../../../reports/testing/2026-12-15-parcel-join-and-pair.md)用了静音、嵌入式窗口和内存流程。沿用有声核对，比较实际游戏随机结果与界面音效取样。补已有档进出、Tab 顺序、非嵌入窗口交还焦点和关闭。核对单盾原草稿恢复、双盾新开、无进度或奖励写回。暂未证实缺陷。

## 追加 1I 证据 · 2026-12-15

[#1474](https://github.com/oZlUche/packsoudc/pull/1474) `136e8e590` · [主线重放](../../../reports/testing/2026-12-15-earth-choices.md) · [对应开发图](https://github.com/oZlUche/packsoudc/tree/8a862c07b/docs/collaboration/推进/工作中/claude-2/P07-1I-evidence)

中文中号步骤 02 磐石、03 支柱切换，英文大号 09 Bedrock 已确认，样例和选中牌均有深色文字落在深色底上的情况。能从右栏读到结果，按钮上难直接辨认。请与 1H 一起核对，区分预览选中、确认锁定、焦点与禁用，保留大号下合计优先可见。1I 重放同样静音且程序移位，补验范围加有声切牌与实际拖放，未见抽取次数改变。

## 1P 与 1O · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-pick-and-challenge.md)。沿用本单补齐窗口切换，不另开同类票。

- 1P `a26dcbe62` 已挡住旧窗和模拟的局面变化。请核对同局同选牌次数、候选已换或切槽时迟到的关闭事件，旧窗不得抢焦点、发有效信号或改变新邀请。模态正常不可达的情况注明触发条件。
- 1O `690fecb9e` 只覆盖短程切换。请在已有档、有声和多次开合中核对 1C 免费与模拟页、万神院返回，确保标记、提示来源和焦点不串页。合流后按[入口裁定](../../推进/acceptance.md#pick-challenge)核对两种选牌不带题目。以上是覆盖缺口，未确认游戏故障。

## 1R 与 1Q · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-pack-and-pool.md) · 沿用本单。均待核，未确认玩家数据受损。

- 1R `f56dd6229` [选牌对照](https://github.com/oZlUche/packsoudc/blob/f56dd6229/tests/ui/test_p07_1r_pack_layout.gd#L178-L194) 实选后仅在 pending 大于零时取下一批，否则两边可同为 []。现场开局只有一笔欠选。请使两局继续到下一次真正发牌，先证实非空再比 ID、消耗与随机流。角色字段也应与独立输入核对，现断言两侧都来自 run.character_id。补切槽、读回、滚动和同页延迟关闭事件，保留原负例。
- 1Q `713b71b94` [二线简报](https://github.com/oZlUche/packsoudc/blob/fd249c0eb/docs/collaboration/推进/工作中/claude-2/P07-1Q.md) 报告拿过甄选后 RunSave 文本往返使 god_state.gift_n 从 1 变为 1.0，整字典比较可能不同。请区分序列化表示与实际资格、次数或续局变化。仅有类型差异时明确比较口径，不擅改旧档。补大号字滚动、选中牌反差、甄选与初种重选拒绝。正式配置尚未接入，不按正式入口缺陷计。

## 1S · 2026-12-16

[#1518](https://github.com/oZlUche/packsoudc/pull/1518) `e99b51927` · [主线实测](../../../reports/testing/2026-12-16-earth-run.md)。当前候选未含 [1O](https://github.com/oZlUche/packsoudc/pull/1509) 挑战模块，接线由 L1-06 做一次。请在该合流版补核万神院与 1C 免费页开题后退出，模拟、普通借盾和质变试摆均不带题、示例或标记。借盾说明按[原裁定](../../推进/acceptance.md#pick-challenge)缩短。图形工具退出有纹理与 RenderingServer 清理日志，请核对与既有基线的差异，暂未认定为游戏问题。

## 1U · 2026-12-16

[#1523](https://github.com/oZlUche/packsoudc/pull/1523) `8f82ed584`，交件 `f33429e46`。[主线实测](../../../reports/testing/2026-12-16-earth-drag.md) · [英文大号参照](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/docs/reports/testing/evidence/2026-12-16-p07-1u-earth-drag/p07_1u_en_large_3_upright.jpg)。沿用预览条目，以下待核，未确认异常。

- 竖放原因接近属性栏。按[展示逻辑](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/core/run/p07/earth_drag.gd) 对照多来源、同名坐标、超两来源省略及靠屏幕边缘，核对失去和获得对象可辨、拒绝原因优先。有效格挡另显示，不把各层相加。
- 大地格和休眠只验过规则样本。补真实可达布局、拖动中切局、跨容器或顶出直接上手不残留数值。不能构造真实休眠时标明限制。图形工具退出的纹理和 RenderingServer 日志与已有 1S 工具记录一起辨别。只有实际污染状态才暂停相关接线。

## L1-01 · 万神院偏好进入真实出征 · 2026-12-16

[#1525](https://github.com/oZlUche/packsoudc/pull/1525) `083649ef1a431d66248b0fc16e4cb1320955abd7` · [开发简报](https://github.com/oZlUche/packsoudc/blob/8996e5d9f18d0a193391817bc186e2f18b27c389/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-01-earth-avoid.md) · [实测](../../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md) · [裁定](../../推进/acceptance.md#earth-avoid)。续接 1Q，仅以下缺口，常规发牌和续局继续开发。

- 种子 301 两批默认都没有厚实。补一个默认必出目标牌的同状态对照，核过滤、重选、短池只暂停一次及保底。主动移除补牌不额外排除，不耗重选次数，不显示旧暂避说明。补甄选、初种、改信补选真实触发与离开大地后不恢复。
- 补推荐分担、发现和当前选用在保存失败、重试及结算前后保持独立，万神院与科技次数不变。既有档与跨局清空另核。
- 中英三档六次图形运行退出 0 但每次收尾有 4 RID、5,118 项资源和 RenderingServer 空值日志，与上文 1S/1U 同类合查。英文大号失败页左侧导航仍有中文，核对工具切换语言时机和真实英文启动；区分样例构造与游戏缺陷。未证实实局异常。

## L1-02 · 试用和落点补验 · 2026-12-16

[#1528](https://github.com/oZlUche/packsoudc/pull/1528) `d82b3d9e5` · [开发记录](https://github.com/oZlUche/packsoudc/blob/b7a66b2b4909ecebeb9e015376df57bf70cae7f7/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-02-earth-block.md) · [主线实测](../../../reports/testing/2026-12-16-scout-and-block.md)。实际第三盾 9 与采用后并列，补第三层严格高于两者的对照，可用独立受控加成。另核加固或破绽、休眠目标换位后再战、关开关和 1F 合流选用提示。最高值相同只省略落点的最高值，仍解释传递。试用页保留相等对照。图形工具退出的纹理、RID 与 RenderingServer 日志按前项合查，不与玩家战斗结果混计。

### L1-06 · 万神院目录

[#1551](https://github.com/oZlUche/packsoudc/pull/1551) [`0786efbd9`](https://github.com/oZlUche/packsoudc/commit/0786efbd96c02bda27ced4d1540abc42576a0c7b) · [主线实测](../../../reports/testing/2026-12-16-pantheon-and-trip.md)。大号第 5 帧英文狩猎及第 6 帧中文日神的选中按钮深字深底，与已有选中态一并核对。目录定向测试退出 0，有 2 个 CanvasItem RID、27311 个 ObjectDB 实例、5053 个资源残留。图形工具中英各退出 0，各有 5050 个资源、RenderingServer 空值及纹理 RID 退出日志（中 181、英 177）。对照同环境原入口，区分工具清场和多次开关窗口后运行期增长，确认无跨样本状态遗留。未证实影响出发，不阻塞入口开发。

### L1-06 · 第五行增量

[#1551](https://github.com/oZlUche/packsoudc/pull/1551) [`179c4029d`](https://github.com/oZlUche/packsoudc/commit/179c4029d079740755f4b5f7ce33e584f1f3fdab) · [主线目录增补](../../../reports/testing/2026-12-16-hunt-main-brute-delay.md#opener-directory)。新增先手演练后，定向退出 0，2 个 CanvasItem RID、27,397 个实例及 5,132 个资源。大号双语各 9 帧，退出 0，各 5,054 个资源，纹理 RID 中 183、英 177。作为上面目录清场对照的新增样本，套件范围有变化，不据此推断泄漏。选中态归 [QA-Faithless-Scout](QA-Faithless-Scout.md)。

### 12 月 16 日 · 万神院 A2 的退出对照

[#1551](https://github.com/oZlUche/packsoudc/pull/1551) `bfc7766d3` · [本轮范围](../../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md#hunt)。4 套件退出 0，有 2 个 CanvasItem RID、75,292 个 ObjectDB 实例、5,215 个资源。中英大号重放各 10 帧，各有 5,055 个资源，实例分别为 20,975 和 20,959。新套件增加同种子对战和多次存读，勿将不同套件间的总量差直接认作运行期增长。并入原清场对照。

### 12 月 16 日 · L1-07 退出样本

[#1566 定向](../../../reports/testing/2026-12-16-andreus-hide-core.md)。无信者 120 项 `2b54fb293` 退出有 71,180 个 ObjectDB 实例、5,137 个资源。战前流程 56 项 `cc9a8c266` 为 33,396 和 5,192。中英大号四帧各退出 0，分别为 12,296、12,356 个实例，各 6,330 个资源，另见 RenderingServer 空、RID 与分配器退出日志。无音频设备回退 Dummy，V-Sync 不可设。请沿同入口清场对照，不据跨套件数字判断运行期增长。

### 12 月 16 日 · L1-08 退出样本

[#1573](https://github.com/oZlUche/packsoudc/pull/1573) `794735c89` · [定向命令](../../../reports/testing/2026-12-16-andreus-marks.md)。三套件共 88,260 个 ObjectDB 实例与 5,210 个资源残留，单跑流程断点重放 22,205 个实例和 5,196 个资源。中英大号各四帧退出时分别 12,321、12,378 个实例，各 6,350 个资源，另见图形清场日志、RID 和分配器提示。四次退出码均 0，随原单做同入口对照。

### 12 月 16 日 · L1-08 抢先

[#1573](https://github.com/oZlUche/packsoudc/pull/1573) `4b89d7e6c` · [复现](../../../reports/testing/2026-12-16-rush-star-core.md)。无头三套件退出 0，残留 81955 个实例、5211 个资源。单跑抢先断点完成后 15900、5197。截图工具 `31bd4c5e1` 中英大号退出 0，各有 12305、12372 个实例，各 6351 个资源，另有着色器、纹理未释放。并入原清场对照，不能从退出日志推断运行中持续增长。

### 12 月 16 日 · L1-09 先手准备

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) `2515c3375` · [复现](../../../reports/testing/2026-12-16-first-strike-scavenger.md)。四套件退出时 93364 个实例、5207 个资源，流程断点单跑 27309 和 5193。中英大号分别 12297、12348 个实例，各 6330 个资源、2 个着色器，另有垂直同步提示。均退出 0，沿用同入口清场对照，不据退出残留判定局内持续增长。

### 12 月 16 日 · L1-09 A2 退出对照

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) `34bb7febf` · [命令](../../../reports/testing/2026-12-16-feint-scavenger-choices.md)。三套件退出残留 82215 个实例、5206 个资源，流程断点重放 16160、5192。中英大号图形各四帧，分别 12295、12354 个实例，各 6329 个资源，另见各 2 个着色器及纹理清场日志，四次均退出 0。按原单同入口对照，未测连续多局增长。

### 12 月 16 日 · L1-10 两版退出对照

[#1590](https://github.com/oZlUche/packsoudc/pull/1590) · [主线复现](../../../reports/testing/2026-12-16-brute-clue-scavenger-encounter.md)。以下为 ObjectDB 实例数 / 退出仍占用的资源数。A1 `a4416ef5e` 定向 10529 / 5127，中文大号 12135 / 6242，英文中号 12120 / 6242。A2 `7f9fcf2f7` 定向 16337 / 5129，中文大号 12189 / 6264，英文中号 12176 / 6264。六次退出均为 0。图形另有纹理、着色器和分配器清场日志。沿原单核对，不据此判游戏中持续增长。运行中的选牌错误单列在 [QA-Brute-Delay](QA-Brute-Delay.md)。

### 12 月 16 日 · L1-11 A1 退出样本

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `e251d672a9785aacc5da34d5343d87f4be86cb3c` · [命令](../../../reports/testing/2026-12-16-graft-clue-marcus-order.md)。无头两套件退出 0，16115 个 ObjectDB 实例、5127 个资源。图形中英小中大各一遍，退出均 0，中文依次 12102、12119、12132 个实例，英文 12099、12118、12128 个实例，各 6241 个资源，另有着色器、纹理等清场日志。纳入既有同入口清场对照，未测运行中增长。重开选牌时的运行中回调错误另见 [QA-Brute-Delay](QA-Brute-Delay.md)。

### 12 月 16 日 · L1-11 A2 新证据

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `59d9f7595` · [命令和范围](../../../reports/testing/2026-12-16-graft-live-brutus-load.md)。A2 无头 109 项后残留 26819 个 ObjectDB 实例、5130 个资源，图形六组各 12155～12186 个实例、6264 个资源。均退出 0。独立于运行时选牌回调，未推断持续增长。

### 12 月 16 日 · L1-12 退出样本

[#1618](https://github.com/oZlUche/packsoudc/pull/1618) `9ed981605` · [命令](../../../reports/testing/2026-12-16-yield-plan-brutus-window.md)。让手流程无头 21144 个 ObjectDB 实例、5193 个资源残留，独立规则 255 个实例、5 个资源。图形中英三档 12216～12258 个实例、各 6314 个资源。未据此认定持续增长。战记格式与回调各归专单。

<a id="groups-a1"></a>
### 12 月 16 日 · L1-13 A1 两组签

[#1630](https://github.com/oZlUche/packsoudc/pull/1630) `1d0d9738c` · [主线复跑](../../../reports/testing/2026-12-16-pantheon-groups.md) · [开发简报](https://github.com/oZlUche/packsoudc/blob/6f6c87c72212686cba8e2f393043d313256cb813/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-13-groups.md)。中英大号第 1、4 帧在神明和无信角色之间切换，选中组名深字深底，红标可见。开发另提未选中组。并入已有选中态对照，核两档状态及键盘焦点，要求两组名称始终可读且不只靠颜色区分，保留原位返回。

同版图形定向 84 项后退出 0，14714 个 ObjectDB 实例、4243 个资源残留。六组取帧退出均 0，14836～14867 个实例、各 4238 个资源，另有纹理、RID 与 RenderingServer 空值退出日志。纳入已有清场对照，未判运行中增长。

<a id="groups-more"></a>
### 12 月 16 日 · L1-13 A2 十项分组

[#1630](https://github.com/oZlUche/packsoudc/pull/1630) `371016350` · [定向报告](../../../reports/testing/2026-12-16-pantheon-more-appraiser.md) · [任务原约定](../../推进/发布/P07-L1-13.md)。只影响候选目录，沿原单核对，不阻塞财富预览。

- **最近行**。[组内序号](https://github.com/oZlUche/packsoudc/blob/371016350cd70d4f1f04886256c5a2c41d2f2f8f/core/run/p07/p07_pantheon_groups.gd#L29-L31)与[回退函数](https://github.com/oZlUche/packsoudc/blob/371016350cd70d4f1f04886256c5a2c41d2f2f8f/core/run/p07/p07_pantheon_groups.gd#L135-L149)静态比对可见，当前先找完右侧再找左侧。构造日神演练期间日神与压怒同时失效，狩猎和接枝仍可用，当前顺序会先取相距两行的接枝，预期取相距一行的狩猎。请核同组最近、等距向后、整组失效及焦点可见。未在正常存档复现双失效。
- **输入与文案**。[流程用例](https://github.com/oZlUche/packsoudc/blob/371016350cd70d4f1f04886256c5a2c41d2f2f8f/tests/ui/test_p07_pantheon_groups_flow.gd#L181-L211)直接发按钮信号和关闭请求。请补真实按键移动到中段、确认、返回，记录非零滚动值及焦点，核末行和跨档。对照[五行定稿](../../推进/acceptance.md#groups-a1)与[当前旧文案](https://github.com/oZlUche/packsoudc/blob/371016350cd70d4f1f04886256c5a2c41d2f2f8f/core/run/p07/p07_pantheon_groups.gd#L38-L42)同步，接枝词汇见[原单](QA-Nature-Graft.md#groups-more)。
- **可见焦点**。中英大号 [第 1 帧](https://github.com/oZlUche/packsoudc/blob/9b37cb1bfa9b13711249f1ab8714aa448f27f352/docs/reports/testing/evidence/2026-12-16-p07-l1-13-more/p07_groups_more_en_large_1_gods_last.jpg)可见让手按钮。工具由角色组直接触发让手，关闭后日志为 `BACK skill gods true`，但[英文第 8 帧](https://github.com/oZlUche/packsoudc/blob/9b37cb1bfa9b13711249f1ab8714aa448f27f352/docs/reports/testing/evidence/2026-12-16-p07-l1-13-more/p07_groups_more_en_large_8_back_skill.jpg)和[中文第 8 帧](https://github.com/oZlUche/packsoudc/blob/9b37cb1bfa9b13711249f1ab8714aa448f27f352/docs/reports/testing/evidence/2026-12-16-p07-l1-13-more/p07_groups_more_zh_large_8_back_skill.jpg)都看不到让手行。第 1、4 帧末行按钮可见也不保证下方的选择说明完整。请区分强制发信号与实际按键可达路径，返回时优先确保目标按钮可见，再尽量保留滚动。该样本不能直接证明正常键盘操作必现。
- **退出对照**。本次图形三套定向退出 0，27357 个 ObjectDB 实例、5132 个资源残留。六次取帧各退出 0，20606～20639 个实例、各 4860 个资源，伴纹理、RID 等退出日志。沿用原单，不据静态残留数断言运行中增长。

<a id="wealth-a1"></a>
## L1-14 地图收益预览退出样本

[#1640](https://github.com/oZlUche/packsoudc/pull/1640) `f9ba0e0e2`，[独立定向报告](../../../reports/testing/2026-12-16-enemy-wealth-a1.md)。图形定向退出 0，48009 个 ObjectDB 实例、5550 个资源残留。六组取帧各退出 0，11279～11387 个实例、各 5549 个资源，伴随纹理与 RID 日志。沿用本单核退出与生命周期，尚无持续增长结论。

<a id="pin-a2"></a>
## L1-14 A2 · 钉住敌盘退出样本

[#1640](https://github.com/oZlUche/packsoudc/pull/1640) `00ae9b70b`，[定向报告](../../../reports/testing/2026-12-16-action-choice-and-pinned-board.md)。图形定向退出 0，53260 个 ObjectDB 实例、5551 个资源残留。中英三档六组取帧各退出 0，11288～11396 个实例、各 5558 个资源，伴纹理和 RID 等日志。工具本次新增钉住与侧栏两步，不能与旧四步样本直接相减认定新增泄漏。

<a id="receipt-a1"></a>
### 12 月 16 日 · L1-15 A1 退出样本

[#1648](https://github.com/oZlUche/packsoudc/pull/1648) `1f0f8e8aa`，[主线定向](../../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)。图形 /test_p07_battle_receipt 两套 47 项，退出 0。59524 个 ObjectDB 实例、6207 个资源仍在，三条 RenderingServer 空值，伴纹理与 RID 日志。沿本单核退出，未证实战斗中持续增长。L1-14 `098dcef60` 中英三档新样本也见同报告。

<a id="receipt-a2"></a>
### 12 月 16 日 · L1-15 A2 退出样本

[#1648](https://github.com/oZlUche/packsoudc/pull/1648) `36ba07fd2`，[主线定向](../../../reports/testing/2026-12-16-p07-loot-receipt-and-theft-pool.md)。图形定向 78 项，59584 个 ObjectDB 实例、6269 个资源残留。大字号中英取帧分别为 12265、12321 个实例，各 6308 个资源。三次均退出 0。定向与取帧场景不同，不能以差值推断局内增长。

<a id="escape-exit"></a>
### 12 月 16 日 · L1-16 A1 退出样本

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) `13ddbb775`，[定向报告](../../../reports/testing/2026-12-16-p07-escape-and-known-empty.md)。定向、中英大号取帧均退出 0，对象数依次 44309、12259、12274，资源数 6305、6316、6316。各报三次 RenderingServer 空值。沿本单核退出，不据此推断局内增长。

### 12 月 16 日 · L1-16 A2 退出样本

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) `8cb0dd292`，定向退出 1（[菜单断言](QA-Action-Menu.md)），ObjectDB 55391、资源 6305，另有着色器、纹理与 RID 清理日志。中英大号取帧均退出 0，各剩 6316 个资源。沿原项记录，不据退出样本推断局内增长。

<a id="theft-exit"></a>
### 12 月 16 日 · L1-17 首手退出样本

[#1669](https://github.com/oZlUche/packsoudc/pull/1669) `fb06fdf35`，[定向步骤](../../../reports/testing/2026-12-16-p07-theft-and-ten-slots.md)。Godot 4.7.1 无头单套件 38 项通过，退出 0，ObjectDB 27779、仍在用资源 4829。请沿退出项对照基线，核退出清理及重复运行变化。只记退出证据，未证明局内持续增长。

### 12 月 16 日 · #1669 64e7d0f2f 退出对照

两次独立进程同一无头套件各 54 项通过，均退出 0，ObjectDB 44151、资源 4829。较 A1 增加 16 项断言及 16372 个退出对象，资源数相同。重复进程数值稳定，不能据此判断局内持续增长。图形 20 项通过，退出 0，11899 / 6268。

[独立复测报告与证据](../../../reports/testing/2026-12-16-qa-theft-resume.md)

<a id="ten-exit"></a>
### 12 月 16 日 · L1-18 A1 退出对照

[#1677](https://github.com/oZlUche/packsoudc/pull/1677) a0d36933c，[入口与输出](../../../reports/testing/2026-12-16-p07-loan-ten.md)。无头两套件 101 项、退出 0，ObjectDB 60621、资源 5655。中文中号六帧全部写出后退出 0，ObjectDB 11494、资源 5661，另有着色器、纹理、RenderingServer 与 RID 清理日志。沿本单核退出与连续使用，不能由退出数字推出局内增长。取帧脚本直接选出生点后残留选点提示，核演示清理和正常进入的区别。

<a id="honor-exit"></a>
### 12 月 17 日 · L1-21 A1 退出样本

[#1724](https://github.com/oZlUche/packsoudc/pull/1724) `6fa09d786`，无头地图背包换位 30 项通过，退出 0。ObjectDB 11256、资源 5535，另有 PagedAllocator 和 RID 退出日志。[命令和输出](../../../reports/testing/2026-12-17-p07-honor-scout-guard.md)。沿本单核对退出与连续使用，单次退出不能说明局内持续增长，不阻塞 A2。

**L1-21 A2 追加**　[#1724](https://github.com/oZlUche/packsoudc/pull/1724) 56e996166，无头 56 项退出 0，ObjectDB 11282、资源 5548。另开图形进程，中文大字四帧全部输出后退出 0，11346 / 5584，另有纹理、着色器、RenderingServer 与 RID 退出信息。[本轮记录](../../../reports/testing/2026-12-17-p07-honor-packing.md)。与前次覆盖不同，仅作退出样本。

<a id="four-exit"></a>
### 12 月 17 日 · L1-22 A1 退出样本

[#1731](https://github.com/oZlUche/packsoudc/pull/1731) a1bfa29f5 无头四秒套件 83 项退出 0，结束时 ObjectDB 10479、资源 4836。[输出](../../../reports/testing/evidence/2026-12-17-p07-four-return-trip/results.txt)。沿原单核连续使用，单次退出数值不代表局内增长。

**A2 补证**　4f2bbd73f 独立 UI 套件 44 项退出 0，退出时 ObjectDB 17368、资源 6323。Xvfb 第五帧后退出 0，ObjectDB 11497、资源 5667，另有纹理、RenderingServer 和 RID 日志。[输出节选](../../../reports/testing/evidence/2026-12-17-p07-honor-seed/results.txt)。仍沿本单区分工具清理与连续开关，未判定局内增长。

<a id="marcus-exit"></a>
### P07-L1-23 A1 · 协防窗返回后的退出样本

[候选 #1737](https://github.com/oZlUche/packsoudc/pull/1737) · `4d90cabf8ff08716b82ef749d9460fcd52b5dce3` · [步骤与证据](../../../reports/testing/2026-12-17-p07-pantheon-marcus.md)。Godot 4.7.1 无头两套件 96 项通过后报 ObjectDB 11390、资源 5595。中文大字窄版从角色组进入协防，加盾、切人、取盾、Esc 回原行，第九帧后有着色器、纹理、RenderingServer 空引用、ObjectDB 1321 与资源 855 的清理日志。两者均退出 0。预期关窗后正常释放。请随本单区分工具退出顺序与重复开窗时的实际残留，当前样本未证明局内累积，不阻塞其他演练。

<a id="marcus-honor-exit"></a>
### P07-L1-23 A2 · 连开军功牌与协防

[#1737](https://github.com/oZlUche/packsoudc/pull/1737) · `31129cc73c7040a431cd90f81aa7208999cd9e2c` · [独立操作与退出日志](../../../reports/testing/2026-12-17-p07-road-honor.md)。Godot 4.7.1，无头三套件通过后报告 ObjectDB 52125、资源 5573。中文大字窄版开军功牌、换位、越界、Esc，再开协防并返回，第 11 帧后报着色器、RenderingServer 空引用、ObjectDB 9804 和资源 4264。两者退出码均为 0。与 A1 套件数和过程不同，不能按数字差推算每次开窗的泄漏量。请按原单核工具清理与关窗后资源释放。未观察到回焦失败或出征结果变化。

<a id="l123-groups"></a>
### 2026-12-17 · [组签问题](#groups-a1)在 L1-23 的补充样本

[1737 交件](https://github.com/oZlUche/packsoudc/blob/40243912981b89151de3a4504653f99038d65589/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-23-marcus-practice.md)（代码 31129cc73）报告英文大字号分组目录的组键和返回键右侧仍有裁切。请沿 L1-13 原单对照同字号，核对全部组名和返回文字右侧及点击范围。本次引用开发观察，未在叠加 #1740 后重验。

<a id="t07-end"></a>
### T07 · 连续试摆退出样本

[#1749](https://github.com/oZlUche/packsoudc/pull/1749) `28c9b0c30c67155ce08fd03c8f8ba7ad4e56c086`，[定向报告和日志](../../../reports/testing/2026-12-17-p07-picker-ransom.md)。Godot 4.7.1，图形套件 83 项通过后退出报 ObjectDB 19902、资源 4267。中文大字 1280×1000，万神院依次试双盾和狩猎，返回原组、滚动 121、焦点恢复，第 10 帧后退出报 ObjectDB 9851、资源 4266，伴随着色器、纹理和 RenderingServer 空引用。均退出 0。请沿原单区分窗口销毁、工具清理和进程退出，期望完整释放。未证明局内持续增长，不影响上述功能结论。

<a id="t07-a2"></a>
### T07 · A2 退出增量

接 [已有样本](#t07-end)。[#1749](https://github.com/oZlUche/packsoudc/pull/1749) `647349503913ff415dce28b320a5bf41810859ef`，[命令及证据](../../../reports/testing/2026-12-17-p07-rounds-star-headstart.md)。Godot 4.7.1 图形定向 129 项后退出报 ObjectDB 35238、资源 4267。中文中号宽窗键盘及鼠标往返各一轮，功能失败均为 0，退出分别为 9834 / 4266 和 9837 / 4266，并见着色器、纹理、RenderingServer 清理报错及控件锚点警告。三个进程退出码均 0。请沿原单区分退出清理与局内增长，核窗口及工具生命周期，预期无残留。未做连续增长测量。

<a id="t17-host"></a>
### T17 同版退出 · 12 月 17 日

接 [T07](#t07-a2)。以 df24dbea0 为宿主，在临时目录只放入清单所列 T02～05 专属文件。Godot 4.7.1 图形运行四题 8 套件，3718 项通过，退出码 0，退出时仍报 ObjectDB 7239、5 个资源未释放。没有打开公共目录，无法断定与 T07 同因。请核对组件与工具的释放时点，期望退出无残留。未测局内连续增长，六题接线继续。 [本轮证据](../../../reports/testing/2026-12-17-p07-six-trials.md)

### 12 月 17 日 · T17 预检组合内 T03 对象持续增加，P2 待修

[检验线复现与脚本](../../../reports/testing/2026-12-17-qa-star-loss.md)。df24dbea0 加清单原件，T03 d2315147e。延后 20 帧仍留 7239 对象。单独重复开关蛮神演练，窗口已释放，每轮对象仍增 8，带战斗时增 28。临时 LevelModule.install 后回调持有可复现。请先核演练实例释放与 level_gain 回调，复测开关、战斗、经验与退出。不得清空正式局回调。与 T17 接线协调修复目标，待认领、分支、PR 及复测。其他窗口和正式局未归因。

<a id="t17-live"></a>
### T17 六题入口实接后的退出证据 · 12 月 17 日

主线增补 [#1777](https://github.com/oZlUche/packsoudc/pull/1777) 的 [3e8a20343](https://github.com/oZlUche/packsoudc/commit/3e8a203432ef312104db3dcdab88db01a52be733)，目标 `collab/p07-t17-six-trials-r1`，交件头 730d3d39b。[命令与范围](../../../reports/testing/2026-12-17-p07-six-menu.md) · [实测输出](../../../reports/testing/evidence/2026-12-17-p07-six-menu/results.txt)。

Godot 4.7.1 下中文键盘和英文鼠标窄版分别完成四题并返回目录，进程退出码均为 0。退出时 ObjectDB 分别为 25176、25159，仍在使用的资源各 4286，另见纹理和分配器清理错误。无头 11 套件混合运行另见锚点警告和退出残留。仅作新增入口证据，不将进程总数等同每轮增量或归因于单个窗口。沿原单核对窗口和回调释放，预期退出无残留、反复开关不累积。未重复跑增长排查，不另派同因单。仅暂停受影响退出路线的放行。
