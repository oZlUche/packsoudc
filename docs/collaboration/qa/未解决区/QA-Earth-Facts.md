# QA-Earth-Facts · 双盾战后提示与时间轴

## 1P 借盾入口 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-pick-and-challenge.md) `a26dcbe62` 同样看到[英文大号标题重叠](https://github.com/oZlUche/packsoudc/blob/a26dcbe62/docs/reports/testing/evidence/2026-12-15-p07-1p-try-layout/p07_1p_en_large_1_offer.jpg)。选牌框上沿同时显示 “Pick a starting point” 和 “This pick is for level 2”。与 1E、1F 合并核对自然选点后进选牌、借盾和返回时的标题层级。辅助截图无法区分工具跳步与实际残留，未判为新增缺陷。

## 1F 选用图证 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-memory-and-layout.md) `5a9e80cba` 的[英文大号选用](https://github.com/oZlUche/packsoudc/blob/5a9e80cba/docs/reports/testing/evidence/2026-12-15-p07-1f-earth-memory/p07_1f_en_large_3_again.jpg)主框为 Use it，背景仍有 Try it 和出生点提示。随 1E 区分工具直接选点与自然流程，核对旧按钮不能接收输入。万神院底部已开启状态的文字反差也请一并核对。

## 1E 候选图证 · 2026-12-15

[主线实测](../../../reports/testing/2026-12-15-earth-trial-and-draw.md) `77cf03179` 未含 #1499。[中号中文及大号英文图证](https://github.com/oZlUche/packsoudc/tree/77cf03179/docs/reports/testing/evidence/2026-12-15-p07-1e-earth-trial)中 1_offer 上方仍有出生点提示，右下隐约可见另一组试用和跳过。请对照自然选出生点、完成提示后的真实选牌，确认只有顶层可点，区分截图工具残留与游戏遮挡。2_facts 首次两行挤压时间轴，仍按下节核对合流版。

## 1E 合流时补核 · 2026-12-15

修复线已交 [#1499](https://github.com/oZlUche/packsoudc/pull/1499) `997c51b0c`，独立复测由检验线记录。以下为跨分支静态核对，尚无合流运行结果。

- [1E 的战后界面](https://github.com/oZlUche/packsoudc/blob/74b4f4ad6/ui/game/battle_screen.gd#L119-L121)把首次发现追加到大地反馈。[1E 测试](https://github.com/oZlUche/packsoudc/blob/74b4f4ad6/tests/ui/test_p07_1e_share_route.gd#L223-L228)从左侧 `facts_box()` 找两行。[分栏版](https://github.com/oZlUche/packsoudc/blob/997c51b0c/ui/battle/battle_view.gd#L734-L735)把整组放到右侧 `earth_box()`。原测试若直接沿用会找错位置。
- 按[显示约定](../../推进/acceptance.md#earth-footer)在合流时核对右侧传递数值和首次文案，保留 [EarthFound 标识](https://github.com/oZlUche/packsoudc/blob/74b4f4ad6/ui/battle/battle_facts_box.gd#L38)。已发现后再次触发不重复显示首次行。保留左侧原反馈与点击检查，大字号增加右侧两行同时出现的对照。仅涉及合流版，不要求修改单独的 1D 基线。

### 原交接

修复线已核，版式已定，待修复 · [#1476](https://github.com/oZlUche/packsoudc/pull/1476) · [主线实测](../../../reports/testing/2026-12-15-earth-events.md) · [对应开发截图](https://github.com/oZlUche/packsoudc/blob/545b5f944/docs/reports/testing/evidence/2026-12-15-p07-1d-earth-events/p07_1d_en_large_battle_end.jpg)

[修复线实测](https://github.com/oZlUche/packsoudc/pull/1476#issuecomment-7748197561) 在 `3bb50fcd0` 英文 1777×1000 下，大、中字号分别遮挡时间轴和播放键下沿 15、9 px，已影响点击。[裁定](../../推进/acceptance.md#earth-footer) 采用 A，左右分别以底栏可用区域为限，溢出按 B 在对应侧滚动，命中区域也须限界。右侧为空时不占用输入，不改中央按钮位置。核对两种分辨率、中英三档、传递与无传递、长行换行和原详情点击。保留战记 3～4 行。

- 在 `9fd9331b8` 按报告的英文 large 命令重放，1600×900 战后左下方反馈框上边与时间轴左端及回放图标下沿相交。两面同名盾的坐标和数值可读，未验证对点击的影响。`545b5f944` 未改反馈框，未重拍。
- 请排查线核对大号下时间轴、回放、继续和原有反馈的显示与点击。保留来源、目标、各自增量及原反馈，不删信息、不缩小玩家字体。修复线程按实际影响处理，复测中英文三档及原本无传递的结果页。仅影响战后显示。

## 1S · 2026-12-16

[#1518](https://github.com/oZlUche/packsoudc/pull/1518) `e99b51927` · [主线实测](../../../reports/testing/2026-12-16-earth-run.md)。英文大号快速再出发同样看到[上一局改信条与出生点横幅](https://github.com/oZlUche/packsoudc/blob/e99b51927a662ff51bc5b4f6dbc8a13847262603/docs/reports/testing/evidence/2026-12-15-p07-1s-earth-run/p07_1s_en_large_3_again.jpg)，本轮回放六组均有提议且未激活。请对照真实结算返回基地再出征与工具短间隔，核对是否串局、挡输入。新局不保留旧改信条，选牌期间让出标题，保留有效提示。仅辅助路径可达时修工具并记录差别。

## L1-02 · 有效格挡明细 · 2026-12-16

[#1528](https://github.com/oZlUche/packsoudc/pull/1528) `d82b3d9e5c07f259cf916780f0f5875b5d232c99` · [主线实测](../../../reports/testing/2026-12-16-scout-and-block.md) · [英文大号第 2 帧](https://github.com/oZlUche/packsoudc/blob/b7a66b2b4909ecebeb9e015376df57bf70cae7f7/docs/reports/testing/evidence/2026-12-16-p07-l1-02-earth-block/p07_l1_02_en_large_2_after_battle.jpg)。新证据与原战后遮挡同项处理，勿另起重复修复。

- 种子 38，1600×900，战后展开明细，主线复跑看到反馈框与时间轴、继续卷轴左侧有重叠，未测点击。请核实层级、文字和命中区域，展开与收起时回放、时间轴、继续均应可读可用。保留来源、接收者、次数和点数。
- 对照一场**全场没有抵挡**与有抵挡的真实战斗。当前真实样例是同场两层，一层挡下 51 次，另一层未触发。无受击另有构造记录。补缺失结果、部分命中缺归属和完整零次的区分。缺证据不写未触发或完整合计。

<a id="receipt-spawn"></a>
### 12 月 16 日 · L1-15 战果页也见出生点提示

[开发简报](https://github.com/oZlUche/packsoudc/blob/946767ff8b9695a0c57b49cbc1f16b810b88e855/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-15-row.md)与[主线取帧](../../../reports/testing/2026-12-16-p07-loot-receipt-and-theft-pool.md)均在 `36ba07fd2` 第 6 步观察到。工具另起一局立即选点开战，构造无物可搜，中英大号战果页顶部仍有「挑一个出生点」或「Pick a starting point」。沿本单对照正常选点和工具时序，确认提示会撤下且不挡输入。只确认该帧可见，未定为实局残留。

[检验线复核](../../../reports/testing/2026-12-16-qa-hand-page.md) 36ba07fd2 中英文工具第 6 步提示随后撤下。英文正常选点对照也撤下，告示层及卷轴忽略鼠标，后续移动成功。未见持续残留，未做真实指针操作。

<a id="escape-pick"></a>
### 12 月 16 日 · L1-16 A1 选牌叠层

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) `13ddbb775`，[主线取帧](../../../reports/testing/2026-12-16-p07-escape-and-known-empty.md)。种子 38，出生点 7，战点 26 免费逃跑。第 2 帧待选升级时「再次挑战」仍可见，工具先选普通牌再挑战。第 4～6 帧偷袭后直接结算并加经验，中英大号左下均见物品图像盖在暗色底图上。英文第 1 帧顶部短暂出现中文出生提示，工具在出发之后才切语言。可对照[一线取帧目录](https://github.com/oZlUche/packsoudc/tree/520a09f8dc8403bdd85f3055ea47a9fcb584dc41/docs/reports/testing/evidence/2026-12-16-p07-l1-16-actions)。

沿本单对照自然拾取后升级、正常设置语言后出发与快速取帧。确认选牌时下层不会截获输入、旧物图像不会滞留在上层。若仅工具路径出现则注明时序和范围。未确认真人可触发，未认定第 2 帧按钮可穿透。
