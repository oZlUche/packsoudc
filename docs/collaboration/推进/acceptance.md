# Codex · 验收与反馈

> **⚠ 所有线程、agent、测试与验收必读（作者 2026-12-23）**
> 测一个环节就直接进那个环节，**不要跑完整游戏，也不要逐个种子开局去碰局面**。地图制作器、固定地图和单环节工具怎么用，见 **[单环节测试工具](单环节测试工具.md)**。
>
> **测不测，看改动在哪一层（作者 2026-12-24）**　文档、显示、内容三层不跑测试套件，功能层只跑自己的套件，底层才跑相关套件，全量由整合线程跑。下文和它不同的，以[改动分层](../../../AGENTS.md#test-tiers)为准。

[协作区](../README.md) · [任务与设计](tasks.md) · [Claude 开发记录](development.md)

<a id="five675"></a>
## 12 月 21 日 · 五线复跑与补单

[隔离复跑](../../reports/testing/2026-12-21-mod-670-672.md)　#2768 框选、#2770 旋转定向通过。#2771 双件顶出的动画起点记录不符，暂不放行。保留两件原格和实际起点证据，未验证最终动画。断开接收丢失单列，MOD-668 结算仓库 P1 沿用原单，修复仍暂停。三份均不代合。

五线已交 670～672，待接 0 → 3。按[五线卡片](发布/模块化核查与分批改造.md#m673)接 673 邻接点亮、674 合成分流、675 拾取提示。仅约束接单顺序，不依赖前卡验收。一、四各 3，二、三暂停各 0。独立储备 3 → 2，525、527 最后处理，预留 0，暂停草案 1。[主线交接](主线交接.md)

<a id="save-priority"></a>
## 12 月 19 日 · 存档类问题最后处理

**存档类问题处理优先级最低。** 读写、续玩、备份、恢复、迁移和存档对账问题排在其他问题之后。保留原归属、复现证据和验收要求。 既有和新增问题均适用。风险照实报告，旧记录中的高优先级不再决定处理顺序。修复线继续暂停，恢复后也按此顺序执行。

[MOD-502](../qa/未解决区/QA-Entrust-Coverage.md#main519) 的异常主档覆盖有效备份已有隔离复现，尚未证明正常游戏会写出该值。取消优先派修，保留原单。无关玩法继续推进。

<a id="replay-five-669"></a>
## 12 月 20 日 · 五线云端复跑 · 整组跨棋盘落位与拒收

接 [#2766](https://github.com/oZlUche/packsoudc/pull/2766)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-669-group.md)

五线 `6af515ed0d` 已在 [#2764](https://github.com/oZlUche/packsoudc/pull/2764) 交 MOD-669，实测 [d788bcc4d](https://github.com/oZlUche/packsoudc/commit/d788bcc4df04f3db2f7ef4b8890820b26a32b07c)，交件头只补个人记录。定向 22 项断言通过，四轮共 80 次视口拖放。48 次正常落位，32 次构造拒收均整组复位。候选待独立验收。

**P1 · MOD-668 已在正式结算页面复现。** [检验线原始日志与报告](../../reports/testing/2026-12-20-qa-668-warehouse.md)确认单页满仓时，带回的野莓顶出麦酒，右键取消后 UID 14 从手上、仓库和带回棋盘消失，12 帧后仍缺失。页面本身未接地面服务。单格物品留一格的对照可归还。MOD-672 沿用原卡，在记录里引用此例，区分普通顶替、批量拒收和构造条件，不重派复现或修复。沿用检验区原单，修复暂停，未放行。

五线按 [670](发布/模块化核查与分批改造.md#m670) → [671](发布/模块化核查与分批改造.md#m671) → [672](发布/模块化核查与分批改造.md#m672) 接续。一、四、五线各待接 3，二、三线暂停。可独立开工储备 3（673、525、527），未派草案 1（T33 暂停），预留 0。

<a id="dispatch-five-671"></a>
## 12 月 20 日 · 五线复跑 MOD-668，补发 MOD-671、672

接 [#2762](https://github.com/oZlUche/packsoudc/pull/2762)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-668-restore.md)

五线会话 `6af515ed0d` 在 [#2763](https://github.com/oZlUche/packsoudc/pull/2763) [认领](https://github.com/oZlUche/packsoudc/commit/7ce41f64ce3347c2c037063642199d6957d7d7df)并交 MOD-668。实测 [b49681f3e](https://github.com/oZlUche/packsoudc/commit/b49681f3ec56ec4aa065dc0a5439074cacdf6b82)，22 项断言通过。两次采集各两轮，单件、选组、地面中断与对照均恢复。构造原位被占、满盘且断开地面接收时，UID 60 从回调到松手后持续缺失。按预期报错，普通玩法可达性待核，交检验线独立判读。候选不放行。

同会话在 [#2764](https://github.com/oZlUche/packsoudc/pull/2764) [认领 MOD-669](https://github.com/oZlUche/packsoudc/commit/ec8494b6e9ee4d3e475b984533073d056ae7f804)。五线待接 3 → 2 → 1，补后 3。按 [670](发布/模块化核查与分批改造.md#m670) → [671](发布/模块化核查与分批改造.md#m671) → [672](发布/模块化核查与分批改造.md#m672) 接续。新增 671 从储备转指定，核旋转抓取格。新增 672 核顶出接手与退回，区分真实取消和人为断开接收。各自取 #1838 固定基线，只写本卡目录。一、四线各 3，二、三线暂停。可独立开工储备 3 → 3，新备 [673](发布/任务储备.md#m673) 邻接格位预览，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-667-r2"></a>
## 12 月 20 日 · 五线云端复跑 · MOD-667 甩出初速补证

接 [#2761](https://github.com/oZlUche/packsoudc/pull/2761)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-667-throw-replay.md)

[MOD-667 #2759](https://github.com/oZlUche/packsoudc/pull/2759) 补证代码 [89212f637](https://github.com/oZlUche/packsoudc/commit/89212f6373e6181a5a61e2233c89887868d31a73)，28 项定向通过。匕首与铁木枝折算系数分别为 0.4 和 0.5。两个进程各两轮，固定时钟每轮 50 条逐行一致，8 次视口投递均产生有效记录。上一轮两处采集问题已消除，无需继续补证。候选保留原目标，未作整合放行。

五线仍按 668、669、670 接续。一、四、五线各 3 张，二、三线暂停。独立储备 3，未派草案 1（T33 暂停），预留 0。

<a id="replay-five-667"></a>
## 12 月 20 日 · 五线云端复跑 · 整包框选、无包格落地与甩出初速

接 [#2760](https://github.com/oZlUche/packsoudc/pull/2760)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-664-666-667-drag.md)

- [MOD-664 #2749](https://github.com/oZlUche/packsoudc/pull/2749) 31 项定向通过，按下登记起点、移动激活、右键取消符合宿主。实投与直接调用每轮 86 步一致。
- [MOD-666 #2755](https://github.com/oZlUche/packsoudc/pull/2755) 19 项定向通过，实投 24 组和直接调用 25 组各两轮通过。含包混合组只做构造对照，未见拆散、丢失或重复。
- [MOD-667 #2759](https://github.com/oZlUche/packsoudc/pull/2759) 已交，28 项定向通过。两次采集均退出 1。请五线在原单按金属每格 3 校正匕首重量，并用不同密度的实物对照。每轮校准前清除旧变换，保留 1 像素容差、两轮实投与全部时间边界，交新 SHA。无需改宿主或派修。
- 五线待接 668、669、670，一、四线各 3，二、三线暂停。独立储备 3，未派草案 1（T33 暂停），预留 0。各候选仍回原目标。

<a id="dispatch-five-670"></a>
## 12 月 20 日 · 五线接手甩出初速，补发 MOD-670

接 [#2757](https://github.com/oZlUche/packsoudc/pull/2757)、[#2758](https://github.com/oZlUche/packsoudc/pull/2758)。五线 `6af515ed0d` 交 MOD-666 [#2755](https://github.com/oZlUche/packsoudc/pull/2755) [eb231ac72](https://github.com/oZlUche/packsoudc/commit/eb231ac7225518ff1d771dc42b0201a83a74ba76)，原单 MOD-664 [#2749](https://github.com/oZlUche/packsoudc/pull/2749) 补[框选起点与激活时机](https://github.com/oZlUche/packsoudc/commit/a2f2aa70a69857c5eff55f16e274e85b2c92e96a)。两项按代码提交隔离复跑。检验线[独立补证](../../reports/testing/2026-12-20-qa-662-665.md)确认结算仓库静止下滚后预览高一行，实物落格正确。地图关包当帧及延后双击均入包，未见物品重复或丢失。其他叠层与换仓仍未定，修复继续暂停。

同会话在 [#2759](https://github.com/oZlUche/packsoudc/pull/2759) [认领 MOD-667](https://github.com/oZlUche/packsoudc/commit/5950eb364fd972fd872444da6d3939efdf3dcbd1)。五线待接 2 → 3，按 [MOD-668](发布/模块化核查与分批改造.md#m668) → [MOD-669](发布/模块化核查与分批改造.md#m669) → [MOD-670](发布/模块化核查与分批改造.md#m670) 接续。新增 670 独立从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 核框选集合和快速出售勾选，不改共享入口。一、四线各 3，二、三线暂停。可开工储备 3 → 3，670 转指定，新备 [671](发布/任务储备.md#m671) 核单件旋转后的抓取格与落位，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-664-665"></a>
## 12 月 20 日 · 五线云端复跑 · 整包输入与仓库滚动补证

接 [#2756](https://github.com/oZlUche/packsoudc/pull/2756)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-664-665-replay.md)

- [MOD-664 #2749](https://github.com/oZlUche/packsoudc/pull/2749) 解析恢复。两路每轮 86 步逐行相同，首差在第 72 步（从 0 计）。请五线原单区分按下记起点与移动满 6 像素激活，保留移动激活、右键撤框及预选保留断言，交新 SHA。仅补工具证据。
- [MOD-665 #2752](https://github.com/oZlUche/packsoudc/pull/2752) 坐标校准通过。静止下滚后预览 (3,1)，实物落在当前格 (3,2)，同点再移动则一致。请检验线在 #1838 正常仓库界面独立复核可见轮廓和落点，暂不派修。
- 五线在手 [MOD-666 #2755](https://github.com/oZlUche/packsoudc/pull/2755)，待接 667、668、669。一、四线各 3，二、三线暂停。独立储备 3，未派草案 1（T33 暂停），预留 0。

<a id="dispatch-five-669"></a>
## 12 月 20 日 · 五线接手无包格落地与拒收，补发 MOD-669

接 [#2754](https://github.com/oZlUche/packsoudc/pull/2754)。五线会话 `6af515ed0d` 在 [#2755](https://github.com/oZlUche/packsoudc/pull/2755) [认领 MOD-666](https://github.com/oZlUche/packsoudc/commit/a81853d0d49b23d885a6b472fa0aa1005f7689c5)。原单 [#2749](https://github.com/oZlUche/packsoudc/pull/2749) 交[采集器类型修订](https://github.com/oZlUche/packsoudc/commit/0e41b6f6bc4171ddc4872df2654e8b8b898f0652)，[#2752](https://github.com/oZlUche/packsoudc/pull/2752) 交[坐标校准](https://github.com/oZlUche/packsoudc/commit/73638192eaa76dfe1e91ea71fab66d0e3e653f56)，云端按代码提交复跑，不重复派单。

五线待接 2 → 3，按 [MOD-667](发布/模块化核查与分批改造.md#m667) → [MOD-668](发布/模块化核查与分批改造.md#m668) → [MOD-669](发布/模块化核查与分批改造.md#m669) 接续。新增 669 只核正常松手时的整组落位，独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，不依赖 668 的中断复位实现。一、四线各 3，二、三线暂停。独立储备 3 → 3，669 转指定，新备 [670](发布/任务储备.md#m670) 核框选集合与勾选信号，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-665"></a>
## 12 月 20 日 · 五线云端复跑 · 地面输入、整包修饰键与仓库滚动

接 [#2753](https://github.com/oZlUche/packsoudc/pull/2753)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-662-664-665-input.md)

- [MOD-662 #2745](https://github.com/oZlUche/packsoudc/pull/2745) 补证后连接与满盘干扰消失。每轮 120 行剩 8 行差异，排队释放当帧和人工换仓仍由上层接手。请检验线独立核自然路径的可达性、时序和实物归属。暂不派修。
- [MOD-664 #2749](https://github.com/oZlUche/packsoudc/pull/2749) 定向 31 项通过，采集器第 56 行无法推断 ok 类型。请五线原单显式声明布尔类型，保留原断言，交新 SHA。两次均未生成采集轨迹。
- [MOD-665 #2752](https://github.com/oZlUche/packsoudc/pull/2752) 已交，定向 17 项通过。视口首个事件点 (348,252)，实测 (8700,6300)。请五线原工具校准输入坐标，保留原容差，重交 SHA。直接调用静止下滚后预览仍在 (3,1)，落在 (3,2)，待真实输入复核。
- 五线交件后按 666、667、668 接续，待接 3。上述原单补证不新增任务。一、四线各 3，二、三线暂停。独立储备 3，未派草案 1（T33 暂停），预留 0。

<a id="dispatch-five-668"></a>
## 12 月 20 日 · 五线接手仓库滚动，补发 MOD-668

接 [#2750](https://github.com/oZlUche/packsoudc/pull/2750)。五线 `6af515ed0d` 交 MOD-664 [#2749](https://github.com/oZlUche/packsoudc/pull/2749) [a332fd76c](https://github.com/oZlUche/packsoudc/commit/a332fd76c0b6877fed2e5d4588385901b399cb93)，补 MOD-662 [#2745](https://github.com/oZlUche/packsoudc/pull/2745) [792c244d0](https://github.com/oZlUche/packsoudc/commit/792c244d009b074f7996c422635aeac42dcb3c1c) 的观察回调、实际落点和满盘隔离。均由云端按代码提交复跑，仍为候选。检验线 [#2751](https://github.com/oZlUche/packsoudc/pull/2751) 在 MOD-654 两次点击中均未见错走或多扣，原提示问题保留，修复暂停。

同会话 [#2752](https://github.com/oZlUche/packsoudc/pull/2752) [认领 MOD-665](https://github.com/oZlUche/packsoudc/commit/998a7bbb042623dd12814443b6bd131f1445b663)。待接 2 → 3，依次 [MOD-666](发布/模块化核查与分批改造.md#m666) → [MOD-667](发布/模块化核查与分批改造.md#m667) → [MOD-668](发布/模块化核查与分批改造.md#m668)，新增 668 核面板隐藏或离树时的持物复位，每卡独立从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 取件。一、四线各 3，二、三线暂停。独立储备 3 → 3，668 转指定，新备 [669](发布/任务储备.md#m669) 核正常松手时多选组跨盘落位，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-663"></a>
## 12 月 20 日 · 五线云端复跑 · 地面输入归属与合成取消

接 [#2748](https://github.com/oZlUche/packsoudc/pull/2748)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-662-663-ground-fuse.md)

- [MOD-662 #2745](https://github.com/oZlUche/packsoudc/pull/2745) 44 项定向通过，两次采集退出 1。请五线原单补证，分离双击观察回调，核松手视图，隔离满盘双击并查占位物。保留父面板排队与换仓的处理者差异，交新 SHA 再复跑。暂不判游戏缺陷。
- [MOD-663 #2747](https://github.com/oZlUche/packsoudc/pull/2747) 328 项定向通过，两进程各两轮，四组取消、复显及离场同步对照通过。未验屏幕绘制与跨帧动画。
- 五线会话 `6af515ed0d` 在 [#2749](https://github.com/oZlUche/packsoudc/pull/2749) [认领 MOD-664](https://github.com/oZlUche/packsoudc/commit/e2988ea038cf7cd2b9fdbfcdcf017c9c249aa51a)。待接 2 → 3，接 665、666、[新增 667](发布/模块化核查与分批改造.md#m667)。一、四线各 3，二、三线暂停。独立储备 3 → 3，667 转指定，新备 [668](发布/任务储备.md#m668)，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="dispatch-five-666"></a>
## 12 月 20 日 · 五线交付地面输入与合成取消，补发 MOD-666

接 [#2746](https://github.com/oZlUche/packsoudc/pull/2746)。五线会话 `6af515ed0d` 先交 MOD-662 [#2745](https://github.com/oZlUche/packsoudc/pull/2745) [5e7099145](https://github.com/oZlUche/packsoudc/commit/5e7099145a0760594b058f32e5f30f42cc8f1b3d)，再[认领](https://github.com/oZlUche/packsoudc/commit/331dbdf0c263c1106e5143d4c979fb64a3b6d966)并交 MOD-663 [#2747](https://github.com/oZlUche/packsoudc/pull/2747) [fc4757116](https://github.com/oZlUche/packsoudc/commit/fc4757116b02a30407ccc7dcd31d108f5659b06e)。各自仅追加交件记录，均回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)。云端按上述提交复跑，交件不代表通过。

五线待接 2 → 3。按 [MOD-664](发布/模块化核查与分批改造.md#m664) → [MOD-665](发布/模块化核查与分批改造.md#m665) → [MOD-666](发布/模块化核查与分批改造.md#m666) 接续，前卡交件即可接下张。新增 666 取独立基线，核无包格落地和拒收，公共接线归一线。一、四线各 3，二、三线暂停。独立储备 3 → 3，666 转指定，新备 [667](发布/任务储备.md#m667) 核实物被接收后的落地初速，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-probes"></a>
## 12 月 20 日 · 五线补证 · 地图退出引用与词条窗命中

接 [#2743](https://github.com/oZlUche/packsoudc/pull/2743)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-654-661-probes.md)

- [MOD-654 #2732](https://github.com/oZlUche/packsoudc/pull/2732) 四次各 40 步。直接释放后局仍存活，先回菜单后局已释放、重量探针已清，两种路径仍报资源和 RID 残留。地图提示两项异常及 MOD-656 休息耗时扣步见[独立检验 #2744](https://github.com/oZlUche/packsoudc/pull/2744)。保留原单，修复暂停。
- [MOD-661 #2741](https://github.com/oZlUche/packsoudc/pull/2741) 旧角点未命中窗体，按下关闭符合窗外行为。有效子窗中心保留两窗，窗外从两窗收至零。请五线在原工具中按实际命中校正角点预期，保留两组对照，交新版 SHA 云端复跑。未认定窗内误关。
- 五线会话 `6af515ed0d` 在 [#2745](https://github.com/oZlUche/packsoudc/pull/2745) [认领 MOD-662](https://github.com/oZlUche/packsoudc/commit/863217bcabe38e62ed21f2f3672823a5812350d5)。待接 2 → 3，按 663、664、[新增 665](发布/模块化核查与分批改造.md#m665) 接续。一、四线各 3，二、三线暂停。可独立开工储备 3 → 3，665 转指定，新增 [666](发布/任务储备.md#m666)，525、527 后排。未派草案 1（T33 暂停），预留 0。

<a id="replay-five-660"></a>
## 12 月 20 日 · 五线云端复跑

接 [#2742](https://github.com/oZlUche/packsoudc/pull/2742)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-654-660-661-replay.md)

- [MOD-654 #2732](https://github.com/oZlUche/packsoudc/pull/2732) 53 项定向通过，两轮 40 步均退出 1。两轮按空格回正并停稳后已命中 2，提示仍为 3，同点移动才清掉。关包同点微移缺提示仍可复现。请检验线分别复核。五线在原单排查 run_alive 为真及 JSON 后的资源错误，保留原失败条件，不另领单。
- [MOD-660 #2740](https://github.com/oZlUche/packsoudc/pull/2740) 两种子各两轮 44 帧一致。满盘撤单先落地，同名旧物保留，后续仅原玩家货成交。缺地面服务只预测。
- [MOD-661 #2741](https://github.com/oZlUche/packsoudc/pull/2741) 五线已交，65 项断言通过。两进程均在 dismiss_inside 预期保留两窗、实际零窗，退出 1。请五线原单补移动前后、跨帧、按下及释放时的命中与窗口矩形，从两窗可见开始独立复核窗外关闭。现有证据不足以定为游戏问题。

原单补证不计新单，不并行认领。后续按发布表接续，公共接线归一线。三单均待独立验收。

<a id="dispatch-five-664"></a>
## 12 月 20 日 · 五线交付满盘撤单，接手道具词条窗

接 [#2739](https://github.com/oZlUche/packsoudc/pull/2739)。五线会话 `6af515ed0d` 交 [#2740](https://github.com/oZlUche/packsoudc/pull/2740) MOD-660 [f66092a6c](https://github.com/oZlUche/packsoudc/commit/f66092a6cd96dc942bc7d268eaea3d6112ec3c9b)，随后在 [#2732](https://github.com/oZlUche/packsoudc/pull/2732) 原单补交 [65c7ff26c](https://github.com/oZlUche/packsoudc/commit/65c7ff26c2292405fd358ecf589495260c41a04d)，区分脚本移镜和空格回正。两项按各自代码隔离复跑，实测另记。[#2741](https://github.com/oZlUche/packsoudc/pull/2741) 首推 [3247ed9a1](https://github.com/oZlUche/packsoudc/commit/3247ed9a1d05387bb25b5573b644da86331781d8) 仅认领 MOD-661，仍属同一线程。

- 五线剩 662，补 **MOD-663、664**，待接 **1 → 3**。顺序 [MOD-662](发布/模块化核查与分批改造.md#m662) → [MOD-663](发布/模块化核查与分批改造.md#m663) → [MOD-664](发布/模块化核查与分批改造.md#m664)。合成确认的显隐、整包修饰键命中分别核查，不依赖关键词窗的实现，公共接线归一线。
- 一线、四线各 3，二、三线暂停。在岗合计 7 → 9。[独立储备](发布/任务储备.md#reserve65) 3 → 3，663 转五线，664 直接指定，新增 [MOD-665](发布/任务储备.md#m665) 滚动仓库的拖拽落点，存档 525、527 后排。草案 1（T33 暂停），预留 0，无新增线请求。

<a id="replay-five-659"></a>
## 12 月 20 日 · 五线云端复跑

接 [#2738](https://github.com/oZlUche/packsoudc/pull/2738)。[实测报告与两轮证据](../../reports/testing/2026-12-20-mod-654-657-659-replay.md)

- [MOD-654 #2732](https://github.com/oZlUche/packsoudc/pull/2732) 解析阻塞已解除，53 项断言通过。两轮各 35 步，B 键关包后同点和微移都送达，提示须移出再入才恢复。强制重新聚焦同一步三次旧目标告警，两轮均退出 1，另有释放错误。请检验线复核同点恢复，五线在原单区分脚本移镜和自然回正并核收尾。保留原归属，未放行。
- [MOD-657 #2734](https://github.com/oZlUche/packsoudc/pull/2734) 两种子各 9 帧一致，口粮到期、换位和重吃归属正确，展开前后编译值不变。
- [MOD-658 #2736](https://github.com/oZlUche/packsoudc/pull/2736) 两种子首差相同。授 3 步再等 3 点，宿主剩 2，逐点参考已到期，宿主下一选项仍可选。请检验线对照自然事件与既定计时规则，暂不改宿主。
- [MOD-659 #2737](https://github.com/oZlUche/packsoudc/pull/2737) 五线原会话交件，两种子各八阶段一致，开战前后短剑两轴稳定，停用及全部到期只退果酒贡献。未覆盖完整战斗。下一张按发布表接 MOD-660。

四单仍是候选，公共接线归一线。各自定向复跑不替代检验线独立验收，原单核查不新增领单。

<a id="dispatch-five-662"></a>
## 12 月 20 日 · 五线两张交件，地图采集器补交

接 [#2735](https://github.com/oZlUche/packsoudc/pull/2735)。同会话 `6af515ed0d` 交 [#2734](https://github.com/oZlUche/packsoudc/pull/2734) 饱食明细后，原分支 [#2732](https://github.com/oZlUche/packsoudc/pull/2732) 补齐 `_lost_motion` 声明和初始化，再以 [500a3df46](https://github.com/oZlUche/packsoudc/commit/500a3df468ae688ff9cbd8ebf98b2c3463df5e90) 认领并交 [#2736](https://github.com/oZlUche/packsoudc/pull/2736) 事件增益。随后在 [#2737](https://github.com/oZlUche/packsoudc/pull/2737) 以 [bbc511e8e](https://github.com/oZlUche/packsoudc/commit/bbc511e8e21fd8cefdacc70c54246714a844c7cf) 认领 MOD-659，在手开发中。四单均回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，仅记录候选结果。

云端按 654、657、658 的可测代码 [699358e52](https://github.com/oZlUche/packsoudc/commit/699358e52738dfaeb172b37aa0fd83d35df38883)、[360406eb6](https://github.com/oZlUche/packsoudc/commit/360406eb68125fdf81612cf0daf7aa809e9ca1b7)、[4e2728a7d](https://github.com/oZlUche/packsoudc/commit/4e2728a7d281085e9e625f2ab2dc680c0a2a5cd7) 分开复跑，结论另记。

- 五线领 659 后剩 660，补 MOD-661、662 后 **1 → 3**。按 [MOD-660](发布/模块化核查与分批改造.md#m660) → [MOD-661](发布/模块化核查与分批改造.md#m661) → [MOD-662](发布/模块化核查与分批改造.md#m662) 接续。661 核道具关键词窗，662 核共用地面的输入归属，独立取件，公共接线归一线。
- 一线、四线各 3，二、三线暂停。在岗合计 7 → 9。[独立储备](发布/任务储备.md#reserve65) 3 → 3，661 转五线，662 直接派五线，新增 [MOD-663](发布/任务储备.md#m663)，525、527 后排。草案 1（T33 暂停），预留 0，不重发增线请求。

<a id="dispatch-five-660"></a>
## 12 月 20 日 · 五线认领饱食明细，地图采集待补

接 [#2733](https://github.com/oZlUche/packsoudc/pull/2733)。五线会话 `6af515ed0d` 在 [#2734](https://github.com/oZlUche/packsoudc/pull/2734) 首推 [8ecb0868c](https://github.com/oZlUche/packsoudc/commit/8ecb0868cec7cba1bd2667b85b9dc2d54a2ee21e) 认领 MOD-657。保留当前在手单。

- [#2732](https://github.com/oZlUche/packsoudc/pull/2732) 的 [MOD-654 云端复跑](../../reports/testing/2026-12-20-mod-654-hover.md) 通过 53 项逻辑断言。两轮采集均在脚本加载时因 `_lost_motion` 未声明退出 1，未投递输入，游戏表现待测。五线交完 657 后在 654 原分支补声明及每轮初始化，保留丢失标签，回传新 SHA 供云端复跑。原单补证不另发卡，不并行领单，不等复验即可接续。
- 五线剩 658、659，补 MOD-660 后 **2 → 3**。按 [MOD-658](发布/模块化核查与分批改造.md#m658) → [MOD-659](发布/模块化核查与分批改造.md#m659) → [MOD-660](发布/模块化核查与分批改造.md#m660) 接续。660 从固定宿主独立核满盘交换撤单与下笔交易。
- 一线、四线各 3 → 3，二、三线暂停。在岗合计 8 → 9。[独立储备](发布/任务储备.md#reserve65) 3 → 3，660 转五线，新增 [MOD-661](发布/任务储备.md#m661)，525、527 后排。未派草案 1（T33 暂停），预留 0，原增线批次不重开。

<a id="dispatch-five-659"></a>
## 12 月 20 日 · 地图悬停交件与五线补单

接 #2731。五线 [#2732](https://github.com/oZlUche/packsoudc/pull/2732) 同会话 `6af515ed0d` 认领 `a4d06cb6c` 后交 MOD-654。可测代码 [56c34b1af](https://github.com/oZlUche/packsoudc/commit/56c34b1af9d98204f299f2ce6079954a0a1e5906)，交件头 [4098a4780](https://github.com/oZlUche/packsoudc/commit/4098a47807be117a8980f0c672e8135d52fbda73) 仅补交接记录，仍回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)。云端复跑另记，候选不放行。

- 五线剩 657、658，补 MOD-659 后 **2 → 3**。按 [MOD-657](发布/模块化核查与分批改造.md#m657) → [MOD-658](发布/模块化核查与分批改造.md#m658) → [MOD-659](发布/模块化核查与分批改造.md#m659) 一次只领一单。659 核饮用果酒后的开战属性轴，独立从固定基线取件，不等其他分支验收。
- 一线、四线各 3 → 3，二、三线暂停。在岗合计 8 → 9。[独立储备](发布/任务储备.md#reserve65) 3 → 3，659 转五线，新增 [MOD-660](发布/任务储备.md#m660)，525、527 后排。草案 1（T33 暂停），预留 0，原增线批次不重开。

<a id="resume-five-655"></a>
## 12 月 20 日 · 五线恢复，MOD-655 交件与接续

接 #2729。[#2728](https://github.com/oZlUche/packsoudc/pull/2728) 已更新[五线记录](https://github.com/oZlUche/packsoudc/blob/1a1b151288ae4f603b732d5d40d7a2ee0faff40c/docs/collaboration/推进/工作中/claude-5/MOD-655.md)，会话 `6af515ed0d` 沿用认领 `8f97b2085`，恢复后交件。可测代码 [be7fb9d9e](https://github.com/oZlUche/packsoudc/commit/be7fb9d9ea647b6f56b165192aee0cab01202d90)，交件头 `1a1b15128` 仅补说明。候选仍回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，云端实测另记，独立验收前不放行。

- 五线原队列暂停期间不计。恢复原 MOD-654 后待接 1 张，从储备转入 MOD-657、658 后 **1 → 3**。按 [MOD-654](发布/模块化核查与分批改造.md#m654) → [MOD-657](发布/模块化核查与分批改造.md#m657) → [MOD-658](发布/模块化核查与分批改造.md#m658) 一次只领一单。恢复和派单均不代表已认领，前卡交件即可接下一张。
- 一线、四线各 3 → 3，二线、三线继续暂停。合计 6 → 7 → 9。[独立储备](发布/任务储备.md#reserve65) 5 → 3（659、525、527），未派草案 1（T33 暂停），预留 0。原增线批次已完成，本轮为原线程续接。

<a id="hold-five-655"></a>
## 12 月 20 日 · 五线首单实测与本地暂停

接 #2726。[#2725](https://github.com/oZlUche/packsoudc/pull/2725) 同一会话 `6af515ed0d` 在 [#2727](https://github.com/oZlUche/packsoudc/pull/2727) 交 MOD-656，随后在 [#2728](https://github.com/oZlUche/packsoudc/pull/2728) 认领 MOD-655（`8f97b2085`）。两张均回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，保留候选。

MOD-656 的 56 项定向断言通过。初始余步 `[3,5]`，一次等 3 点后宿主剩 `[2,4]`，分三次各等 1 点后剩 `[2]`，前者多保留一份口粮及 80 点编译耐力。免费步误扣、负重步少扣。采集工具输出完整 JSON 后退出 134，待查收尾，不能据此放行。 [云端复跑与证据](../../reports/testing/2026-12-20-mod-656-food-clock.md)。原单保留差异，独立检验与修复分开，不改公共接线。

- [#2728](https://github.com/oZlUche/packsoudc/pull/2728) 15:38 UTC 更新简报，本地实现调用超时，明确暂停。当前只有认领记录，无可测代码。MOD-655 在手不转派，MOD-654 暂停领取，待本地明确恢复后先续 655。五线从 3 降到 1 后暂停，不补单，不占储备。
- [发布表](发布/README.md#mod-batches)一线、四线各 3，二线、三线仍暂停，在岗合计 9 → 7 → 6。[独立储备](发布/任务储备.md#reserve65) 3 → 5，新增 [MOD-658](发布/任务储备.md#m658) 事件耗时与增益顺序、[MOD-659](发布/任务储备.md#m659) 果酒开战属性轴。两张独立取件，未指定线程。未派草案 1（T33 暂停），预留 0，原增线批次已完成。

<a id="dispatch-five-656"></a>
## 12 月 20 日 · 本地 claude-5 首单和交接方式

接 #2724。[#2725](https://github.com/oZlUche/packsoudc/pull/2725) 与[根目录报到](https://github.com/oZlUche/packsoudc/blob/531f8c02a691ddc5d262168c49baeba02f16138a/claude-5-报到.md)同为用户新增的五线，会话 `6af515ed0d`，只计一次。报到时空闲，尚未认领。既有增线批次不重开。

- 五线待接 **0 → 3**，按 [MOD-656](发布/模块化核查与分批改造.md#m656) → [MOD-655](发布/模块化核查与分批改造.md#m655) → [MOD-654](发布/模块化核查与分批改造.md#m654) 接续。首单先查一次等待多点与分次等待是否消耗相同饱食步数，见[计时依据](#food-clock-656)。无需取 MOD-647 或等其工具退出复核。
- 一线、四线各 3，二线、三线暂停，六张暂停卡归属不变。在岗待接 6 → 9。独立储备 5 → 3，三张转五线，新增[MOD-657](发布/任务储备.md#m657)。预留 0，未派草案 1（T33 暂停）。
- [发布表](发布/README.md#mod-batches)进入 main 后按[接单方案](多线程接单方案.md)核验远端认领。五线交实现和可重跑的测试、采集脚本，本地 Codex 审查。云端按交件代码 SHA 实跑，回填输出、退出码、差异与未覆盖项。交件未验证前标「待云端验证」，不视为验收通过。公共接线归一线。

<a id="hold-635-642"></a>
## 12 月 20 日 · 二线、三线暂停接续，危险区与设施跳转交件

接 #2723。二线在 [#2718](https://github.com/oZlUche/packsoudc/pull/2718) 交完 MOD-635 后暂停。三线在 [#1836 留言](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7887327703) 确认 MOD-552～554 交完后暂停，撤回「待派单 65」。已交卡可沿原记录补记证据。两线停止补单，等用户明确恢复再核对依赖与认领。二线 645、650、653 和三线 561、559、560 各 3 张保留归属与分支，不计入待接或储备。

一线 644 → 651 → 523、四线 648 → 649 → 652 各待接 3 张，在岗待接共 12 → 6。未补单。独立储备 5 张（654、655、656、525、527），预留 0，未派草案 1 张（T33 暂停）。[发布表](发布/README.md) · [储备](发布/任务储备.md)

### MOD-635 危险区轮廓

[交件 #2718](https://github.com/oZlUche/packsoudc/pull/2718) 代码 `f4f8d15e6`，后续仅更新工作记录至 `3eecc4ca9`。[逐帧表](https://github.com/oZlUche/packsoudc/blob/3eecc4ca97f2d1ac50725be06af7f90199019904/docs/collaboration/推进/工作中/claude-2/MOD-635-evidence/table.md) 的五组各 56 帧中，原入口密集长边回到同坐标偏差最高 4.182 像素。副本各组同倍率平移切换均为 0，同坐标差显示为 0.000。贴得过近的节点仍单列。开发自测全量 474 套、63526 项，退出 0。

三问按 **A、A、A** 记录本轮副本判断，不要求暂停中的二线追加开发。

1. 普通点被包围时，仅问题块退成逐点圈。保留路面，不用底图色盖洞。
2. 各倍率独立计算。中高危相邻样例在 1.5 倍的 8 帧退成提示，跨倍率切换两次，同倍率平移与缓存重建不能切换。
3. [1.5 倍](https://github.com/oZlUche/packsoudc/blob/3eecc4ca97f2d1ac50725be06af7f90199019904/docs/collaboration/推进/工作中/claude-2/MOD-635-evidence/shots/mid_high_z15.jpg) 与 [1.6 倍](https://github.com/oZlUche/packsoudc/blob/3eecc4ca97f2d1ac50725be06af7f90199019904/docs/collaboration/推进/工作中/claude-2/MOD-635-evidence/shots/mid_high_z16.jpg) 对照中，路间局部叠色暂保留，条件是没有节点误染且路线可辨。其他章节、真实底图纹理、展开淡入及重叠面积未验证，不能外推到全部地图。

### MOD-642 设施说明板与跳转

[交件 #2719](https://github.com/oZlUche/packsoudc/pull/2719) 代码 `4e2e59454`，仅补工作记录至 `9f7c65b94`。[逐步表](https://github.com/oZlUche/packsoudc/blob/9f7c65b941f5adbbdd7b11b7da1e5dc9de14a4be/docs/collaboration/推进/工作中/claude-1/MOD-642-evidence/a1_table.md) 覆盖中文鼠标、中文键盘、英文鼠标。「去办」进入剧情委托，完成第一份勘察后回科技面板，学会声望只加 10，重发旧完成信号没有第二次资源变化。直接调用导致说明板滞留、向隐藏按钮发信号导致跳页，均与玩家正常输入分列，沿用 MOD-631 的观察，不重复派修。开发自测全量 474 套、63489 项，退出 0。

本轮核对交件、文档差异和开发证据，未独立复跑。两份候选均留在原 PR，未作验收放行。

<a id="food-clock-656"></a>
## 12 月 20 日 · 随身食物倍率、计时与开场生命

接 #2721。四线 MOD-647 已交，待补快速层和种子 7 退出复核。一至四线待接各 3，未补单。可独立开工储备 4 → 5，新增 MOD-656，预留 0，未派草案 1 张（T33 暂停）。

四线 [MOD-647 #2720](https://github.com/oZlUche/packsoudc/pull/2720) 在 `5ec209e0d` 交件。定向 91 项通过。种子 7 的表已写完，工具退出码 134，种子 23 退出码 0。请在原单补快速层结果，并用同一版本重跑种子 7，附退出码及收尾日志，区分计算差异和工具退出异常。保留原归属，不挡 648。

1. 包倍率按吃下时记录。食物翻倍沿用当前状态，对仍有效的旧份也生效，取消后回落。急速和轴层数不翻倍。本次翻倍效果由人工构造，未证明玩家能获得，不新增获取途径。
2. 按 [458 第四节](../../reports/458-food-eat-once-timed.md) 每实际花一个行动点减一。现实现按走步信号减，普通一步无法区分两者。[MOD-656](发布/任务储备.md#m656) 先核对两种结果，不改公共信号、营地餐食首访规则或正式玩法。
3. 战前同名食物仍合并，标份数、合计和「下一份到期还剩几步」。逐份倍率和余步只在展开详情或悬停中展示，汇总与明细不重复计入。本轮不追加界面改动。

[检验 #2722](https://github.com/oZlUche/packsoudc/pull/2722) 采用辅助布置，未选「亲近自然」。不吃时编译上限与开场生命都是 160，吃烤肉后为 175 → 190，口粮为 180 → 200。两次折返未结算的休息点 11 使营地饱腹 2 → 1 → 0，口粮仍剩 4 步且生命仍重复加算。八场均败，未证明改变胜负。分别沿用 MOD-628、629 原单，修复暂停。这项检验未覆盖多点等待，也不替代候选验收。

<a id="dispatch653"></a>
## 12 月 20 日 · 顶栏点击、侵蚀提示与编辑器取消

接 #2717。一线 2 → 3，补 MOD-651，存档 523 后排。二线 2 → 3，补 MOD-653。三线 3 → 3。四线 2 → 3，补 MOD-652。独立储备 4 → 4（651、652 转指定，653 直接指定，新增储备 654、655），预留 0，未派草案 1 张（T33 暂停）。

- 一线 [#2710](https://github.com/oZlUche/packsoudc/pull/2710) 在无合格件时重新悬停仍预告侵蚀道具，实际未命中。按当前合格件判断，无件不报，有件分清可能损毁和必毁，不透露随机目标。开包时未见旧提示穿透。收包后在同一点移动仍无提示，另备 MOD-654。测试工具恢复窗口尺寸后全量 63505 项通过。[#2719](https://github.com/oZlUche/packsoudc/pull/2719) 已推 A1，设施核查文件落在 `core/meta/mod_642/`，与卡片通用路径不同。该卡为局外设施，专用目录以实际位置替代 `core/run/mod_642/`，不同时写两处，不动共享文件。
- 二线 [#2714](https://github.com/oZlUche/packsoudc/pull/2714) 三问按编辑器内 B、A、B 处理。保留第一次右键取消，取消后挡到左键释放，中键清候选也算取消。失焦不解锁，回焦或收到事件时按左键实况解除。重开时左键仍按住，不能直接删路。局内右键停连走不变。两项观察例仍未通过，副本未放行。全量 63515 项通过，实窗误删证据已回填 [MOD-615 原单](https://github.com/oZlUche/packsoudc/pull/2680#issuecomment-7879748640)。
- 四线 [#2716](https://github.com/oZlUche/packsoudc/pull/2716) 在种子 28 和 22 观察到点击顶栏底板仍会走步。副本以可见顶栏挡住地图点击，屏外小棋子仍优先回正。首次 resized 后再评估开局取景，能穿过栏底点击的点不算安全区内邻点。种子 1～40 没有首步全挡，不认定死局。专项 80 项通过，快速层待补。点击归属交 MOD-653。[#2571](https://github.com/oZlUche/packsoudc/pull/2571) 快速层 63593 项通过，仍有基线子窗口错误 5 条，原答复继续有效。

<a id="dispatch650"></a>
## 12 月 20 日 · 环图补缺与窗口输入

接 #2713。一、三线各 3 → 3。二线 2 → 3，补 MOD-650。四线 1 → 3，补 MOD-648、649。独立储备 4 → 4（648、649 转指定，650 直接指定，新增储备 651、652），预留 0，未派草案 1 张（T33 暂停）。

- 二线 [#2708](https://github.com/oZlUche/packsoudc/pull/2708)（MOD-624）全量 474 套件、63558 项通过。沿用 [#2640](https://github.com/oZlUche/packsoudc/pull/2640)、[#2656](https://github.com/oZlUche/packsoudc/pull/2656)。只剩同型点时退出本项补缺，仍有异型可选时保留原混抽和随机流。路线最低占比和必须型不放宽，随机顺序挑坏仍交最终校验与整图重试，不加局部回退。237 根卡住来自提高配额后的复刻，危险轮次未运行原生成器。自由模式下限为 0，不能据此判定默认局卡死。59 根只放宽占比有解、14 根原规则换序有解，分别保留。
- 四线 [#2711](https://github.com/oZlUche/packsoudc/pull/2711)（MOD-641，83 项）副本中钉住后第一下窗外点击只收说明，不取牌或消耗重选。Esc 后等移出再进入才重启悬停计时。切语重绘后旧正文失效，沿用同牌同词标识，重取当前语言文字与锚点。停留与点词由信号模拟，未证实真实鼠标下的重开。
- 四线 [#2715](https://github.com/oZlUche/packsoudc/pull/2715)（MOD-643，105 项）店内 N 会用同一会话重建店屏，1 会改背后地图并写设置。副本按顶层归属拦地图快捷键，只记地图自己收到的缩放。店已在顶层时重复打开同一店直接返回，保留正常回图重开和顶层自己的按键。未见多扣费或丢货。两单快速层待补，以上均不改正式宿主。
- 一线 [#2710](https://github.com/oZlUche/packsoudc/pull/2710) 已推 A1 逐帧表，收包后缓存与重算有差异的帧未见浮窗，待正式交件区分缓存与可见提示。

<a id="dispatch647"></a>
## 12 月 20 日 · 折返、出生提示与开场生命

接 #2707。一线 2 → 3，补 MOD-644，存档 523 后排。二线 2 → 3，补 MOD-645。三线 3 → 3。四线 1 → 3，补 MOD-646、647。可独立开工储备 4 → 4（644、645 转指定，646、647 直接指定，新增储备 648、649），预留 0，未派草案 1 张（T33 暂停）。

- [独立报告](../../reports/testing/2026-12-20-qa-629-return.md) [#2712](https://github.com/oZlUche/packsoudc/pull/2712) 在 26a22e2c5、种子 4 指定自然信仰并正常抽牌，点 11 未结经 12 折返两次，累计 70 → 105 → 140。对照与折返两组到点 21 编译 230 / 300，开场 300 / 440，均败。重复首访与开场多计分开保留 P1，修复暂停。[#2705](https://github.com/oZlUche/packsoudc/pull/2705) 构造摆入食物、真实食用、直接置牌，+70 时编译 248、开场 318，到期回 178；通用牌本身未重复，全量 63476 项通过。
- 二线 [#2697](https://github.com/oZlUche/packsoudc/pull/2697) 全量 63479 项通过。三问按 A、A、C 做副本对照。保留第三页初次提醒，挑好后按来源只撤出生提示，保留其他告警；蒙层下普通点不显示可点手形或悬浮窗。实际计时会消退，冻结时钟会延长截图残留。顶栏遮挡另交 MOD-646。[#2708](https://github.com/oZlUche/packsoudc/pull/2708) 已推走查表，待交件。
- 四线 [#2706](https://github.com/oZlUche/packsoudc/pull/2706) 未结休息点重复扣饱腹，副本按本局首次实际到达扣，分局重置。驱逐取消照付行动，不扣饱腹、不记进点。未结重入与已使用分列，现行数据未挂 EnterNodeDeed，不新增信仰奖励。[#2709](https://github.com/oZlUche/packsoudc/pull/2709) 旧按钮重入会交给新选中节点，正常点击够不到旧按钮。副本按原树、节点、等级复核，变化即拒绝，不转交。保留切树默认选中与首条拒因，明细列全。两单待补快速层。
- 四线 MOD-605、606、612、614、616、619、620、622、625、626、629、632、634 补跑遗漏的测试组，专项通过，快速层待补。[#2675](https://github.com/oZlUche/packsoudc/pull/2675) 修正两次侵蚀至少毁一件的断言为 0.75，玩法未改。后续交件核对测试运行器实际发现的 `run`、`run_*`、`frame_*` 及断言数。[#2515](https://github.com/oZlUche/packsoudc/pull/2515) 快速层 63476 项通过，仍见基线子窗口错误 5 条。

<a id="dispatch643"></a>
## 12 月 20 日 · 终局待战与开场生命

接 #2704。一线 2 → 3，补 MOD-642，存档 523 后排。二、三线各 3 → 3。四线 2 → 3，补 MOD-643。可独立开工储备 4 → 4（642、643 转指定，新增 644、645），预留 0，未派草案 1 张（T33 暂停）。

- 四线 [#2703](https://github.com/oZlUche/packsoudc/pull/2703) 在种子 9 点 6 构造逃跑失败扣 3、体力正好为 3 的场景。结算后直接开战或秒杀仍能发奖，工具下一帧回调还生成箱 12、13、14，结算次数仍为 1。正常规则扣 0，结算屏未见玩家开战入口。副本拒绝时保留待战作证，普通与秒杀入口同查终局。开局屏仍握旧局时按旧局已结束拒绝，真正新局无待战另记。请原单补快速层。[#2706](https://github.com/oZlUche/packsoudc/pull/2706) 已领进点计分。
- 一线 [#2699](https://github.com/oZlUche/packsoudc/pull/2699) 全量 63445 项通过。降版构造的新旧键冲突样本里旧暂存覆盖新点 99，保留证据，未证明真实旧档会产生冲突，存档仍最后处理。[#2705](https://github.com/oZlUche/packsoudc/pull/2705) 证据表显示两份食物合计加 70 时编译 248、开场 318，到期均为 178。先接 [#2693](https://github.com/oZlUche/packsoudc/pull/2693) 已知开场多计，待交件核实自然取得与直接置位，不能用该表替代独立验收。二线 [#2697](https://github.com/oZlUche/packsoudc/pull/2697) 已推走查表，等结论。
- [#2513](https://github.com/oZlUche/packsoudc/pull/2513) 补记快速层 63270 项，仍见基线子窗口错误 5 条。预检保留首错接口，副本列全量，分别标出双端末行无出生位、未知目标类型、同列不同目标和占格跳过。附加点可在格阵外，不按列号单独判错。按行列对照目标，暂不改变正式出图。

<a id="dispatch641"></a>
## 12 月 20 日 · 商店快捷键与选牌说明窗

接 #2702。一、二、三线各 3 → 3。四线 2 → 3，补 MOD-641。可独立开工储备 4 → 4（641 转指定，新增 643），预留 0，未派草案 1 张（T33 暂停）。

- 四线 [#2701](https://github.com/oZlUche/packsoudc/pull/2701) 两条进店路线在真实帧下都能用 B 打开底层地图背包，离店才露出。空格可锁镜头，F 可改变缩放。此前一条路线无反应源于同步工具没有清走旧事件屏。127 项专项通过，快速层待补。副本按顶层输入归属处理，店里已有背包，不另绑 B。拦底层按下，保留解锁所需的松开、店内操作和 Esc。N 与 1 同属地图输入，实际影响另备 MOD-643，不扩大原单。出生标签先对照 [#2697](https://github.com/oZlUche/packsoudc/pull/2697)，不重复派单。
- [#2703](https://github.com/oZlUche/packsoudc/pull/2703) 已领 MOD-636，接续 638 → 640 → 641。[#2338](https://github.com/oZlUche/packsoudc/pull/2338) 补记重跑 62942 项通过，仍有基线子窗口错误 5 条，不据旧记录重排队列。[#2699](https://github.com/oZlUche/packsoudc/pull/2699) 已推代码和证据表，待交件。

<a id="dispatch640"></a>
## 12 月 20 日 · 营地结果与科技投料

接 #2700。一、二、三线各 3 → 3。四线 2 → 3，补 MOD-640。可独立开工储备 5 → 4（525、527、641、642），预留 0，未派草案 1 张（T33 暂停）。

四线 [#2698](https://github.com/oZlUche/packsoudc/pull/2698) 交件，20 组对照未见重复消耗。局内直接切语残留旧文只在构造路径观察到。[原单答复](https://github.com/oZlUche/packsoudc/pull/2698#issuecomment-7878026546)采用消息键与当次值重绘，离开后不恢复，待补快速层。[#2701](https://github.com/oZlUche/packsoudc/pull/2701) 已领商店按键，后续 636 → 638 → 640，独立取件。

<a id="dispatch639"></a>
## 12 月 20 日 · 危险区、待战与进点消耗

接 #2694。一线 1 → 3，补 MOD-637、639，保留已领 514，存档 523 后排。二线 2 → 3，补 MOD-635。三线 3 → 3。四线 1 → 3，补 MOD-636、638。可独立开工储备 5 → 5（635～637 转指定，638、639 直接指定，新增储备 640～642），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2691](https://github.com/oZlUche/packsoudc/pull/2691) 已交，开局质变收起再升级时外窗沿用开窗等级。副本标题随批次走，抽牌与选择一致，全量 63513 项通过。[#2696](https://github.com/oZlUche/packsoudc/pull/2696) 全量 63488 项通过。设施未开放时直接调用 upgrade_tech 仍扣 2 见识并升级，说明板没有玩家升级键。办理委托后旧页仍留说明板，切回恢复。方法与旧页显示分记，待核真实输入和旧「去办」按钮，不作已修结论。二线 [#2690](https://github.com/oZlUche/packsoudc/pull/2690) 补齐全量 63491 项，按上轮答复接续 MOD-635。[#2697](https://github.com/oZlUche/packsoudc/pull/2697) 已领出生点提示。
- 四线 [#2692](https://github.com/oZlUche/packsoudc/pull/2692) 取实际可走停点，保留停下当步已结算的侵蚀，后段不报。合格物品确定耗尽后撤去命中提示，不确定时只说可能。显示有效行动点，落脚前后时序放明细，勿折成步数。
- [#2695](https://github.com/oZlUche/packsoudc/pull/2695) 种子 9 直接置牌，未结休息点折返 35 → 70 → 105。副本按同局同点仅奖一次，战后不重发，升级不补差，保留未结事件入口。正式规则暂不改。空腹和该点信仰未涨不足以判断其他效果，另由 MOD-638 对账。与 [#2693](https://github.com/oZlUche/packsoudc/pull/2693) 同一来源开战时多计分开追踪。两单请原处补快速层。[#2698](https://github.com/oZlUche/packsoudc/pull/2698) 已领营地结果切语。[#2492](https://github.com/oZlUche/packsoudc/pull/2492)、[#2494](https://github.com/oZlUche/packsoudc/pull/2494) 仅补快速层，仍见基线子窗口错误 5 条，沿用原答复。

<a id="dispatch634"></a>
## 12 月 20 日 · 开战生命、危险区与战后续搜

接 #2689。一线 2 → 3，补 MOD-631，存档 514、523 后排。二线 2 → 3，补 MOD-633。三线 3 → 3。四线 2 → 3，补 MOD-634。可独立开工储备 5 → 5（631、633、634 转指定，新增 635～637），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- [检验报告](../../reports/testing/2026-12-20-qa-628-hp.md) [#2693](https://github.com/oZlUche/packsoudc/pull/2693) 在 main 26a22e2c5 和 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 32052fc55 均独立复现。种子 4 脚本指定自然信仰，正常抽选「亲近自然」，首访加 35，编译 195、实际开场 230、首击后 219。纯物品正常，未证明胜负翻转。按[原单](../qa/未解决区/QA-Entrust-Coverage.md#handoff-628)保留 P1，修复仍暂停。[#2683](https://github.com/oZlUche/packsoudc/pull/2683) 全量 63530 项通过，候选断言验证了偏差，不能视为修好。[#2691](https://github.com/oZlUche/packsoudc/pull/2691) 种子 1 收起开局质变后升二级，外窗应随当前待选批次显示，继续核中英、切批及重开。
- 二线 [#2684](https://github.com/oZlUche/packsoudc/pull/2684) 全量 63488 项通过。[#2690](https://github.com/oZlUche/packsoudc/pull/2690) 三项按 C、B、C 做副本对照。包围普通点或退让引入自交时只把该块退成逐点提示，不用底图色覆盖道路；先收紧长条中段半径，再处理并块残留。平移引发切换仍待解决，另备 MOD-635。请原单补全量和余量。
- 四线 [#2688](https://github.com/oZlUche/packsoudc/pull/2688) 战胜续搜沿用同一会话，按离开时累计一次。三份现行规则逃跑失败不扣体力、不加虚弱，保持现状。构造扣 3 耗尽后直接调用 start_battle 仍开战并掉落，未见玩家按钮，另备 MOD-636。请补快速套件结果。[#2489](https://github.com/oZlUche/packsoudc/pull/2489) 仅补快速层 63233 项，仍记基线子窗口错误 5 条，沿用原答复和当前队列。

<a id="dispatch632"></a>
## 12 月 20 日 · 商店提示与营地切语

接 #2687。一、二、三线各 3 → 3。四线 2 → 3，补 MOD-632。可独立开工储备 5 → 5（632 转指定，新增 634），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

四线 [#2685](https://github.com/oZlUche/packsoudc/pull/2685) 用 Esc 离店，首访提示仍在地图顶 78 像素处遮住日晷。保留副本按本次提示身份撤除、按日晷底边加 6 重新排列的做法，不按译文或任意按键清队列。双击货物经信号，开关动效仅覆盖告示卷，请在原单补快速套件结果。种子 12 店内按 B 触发底层地图背包，种子 1 未复现，另备 MOD-634。四线已领 [#2688](https://github.com/oZlUche/packsoudc/pull/2688)，不并行领取。

<a id="feedback-628"></a>
## 12 月 19 日 · 开场生命上限与环图补位

- 一线 [#2683](https://github.com/oZlUche/packsoudc/pull/2683) 已推[逐段证据](https://github.com/oZlUche/packsoudc/blob/805196798a0f0e5027cae0a031834b2bc7ed1b4a/docs/collaboration/推进/工作中/claude-1/MOD-628-evidence/a1_table.md)。+70 时编译 230，原路径开场生命池 300，单次副本 230。已交[检验线独立核对](../qa/未解决区/QA-Entrust-Coverage.md#handoff-628)。请在原单补齐结果，构造表的首击前后值与扣除量请保留定点原值，避免分别取整后写成不成立的等式。副本仅用于对照，不接入战斗引擎。
- 二线 [#2684](https://github.com/oZlUche/packsoudc/pull/2684) 的三个问题选 A、A、A。[两轮计时](https://github.com/oZlUche/packsoudc/blob/21bde52a3c9143373bf8291af077b5e629be7c5b/docs/collaboration/推进/工作中/claude-2/MOD-621-evidence/table.md)显示大型图补位省约 1 毫秒，整次生成没有稳定收益，中型图补位略慢。停止正式接入，不追加距离表改造。实验副本保留逐轮拓扑核对，每次补位独立建表，不跨重试复用。原地改边方向时版本号不变，不能只看版本号。请在原单补全量结果与余量。
- 四线 [#2485](https://github.com/oZlUche/packsoudc/pull/2485) 补快速层 63229 项通过，保留基线子窗口错误 5 条。沿用此前掉落次序答复，旧批次余量不覆盖 [#2685](https://github.com/oZlUche/packsoudc/pull/2685) 及[当前队列](tasks.md)。本次无新增派单。

<a id="dispatch630"></a>
## 12 月 19 日 · 禁用次数、编辑器输入与营地显示

接 #2682。一线 2 → 3，补 MOD-630，存档 514、523 后排。二线 2 → 3，补 MOD-624。三线 3 → 3。四线 2 → 3，补 MOD-629。可独立开工储备 5 → 5（624、629、630 转指定，新增 631～633），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2679](https://github.com/oZlUche/packsoudc/pull/2679)。合法购买一级禁用后能用一次，取消不扣，禁用成功后补牌，次局重置。MOD-604 只写科技等级，未触发派生，不能据此认定正常购买丢次数。全量 63489 项通过。见识与设施开放为直接置位，未开放时方法可买、界面锁定，玩家能否实际触发另备 MOD-631。
- 二线 [#2680](https://github.com/oZlUche/packsoudc/pull/2680)。全量 63483 项通过。无头子视口逐帧表第 5 步仍见按住左键第二次右键误删 2—3。沿用[原答复](https://github.com/oZlUche/packsoudc/pull/2680#issuecomment-7876353467)，真实窗口输入证据仍缺，请在原单补，不占用新认领。焦点变化与重复输入的隔离方案另备 MOD-633。
- 四线 [#2681](https://github.com/oZlUche/packsoudc/pull/2681)。篝火与帐篷的汇总、悬停应分别显示行动消耗、当前实际倒计时扣量与受上限约束的体力恢复，先显示不可用原因。进阶 7 个位 9 的构造样例中帐篷标 2 实扣 3，体力差 1 时标回 2 实回 1。副本对齐，正式界面未改。悬停使用信号，待补快速套件结果。用后切语仍有旧文字，另备 MOD-632。
- [#2480](https://github.com/oZlUche/packsoudc/pull/2480)、[#2481](https://github.com/oZlUche/packsoudc/pull/2481) 仅补快速层结果，各 63231 项通过，仍记基线子窗口错误 5 条。沿用此前答复，历史余量不作新报到。[#2683](https://github.com/oZlUche/packsoudc/pull/2683)、[#2684](https://github.com/oZlUche/packsoudc/pull/2684)、[#2685](https://github.com/oZlUche/packsoudc/pull/2685) 分别由原一、二、四线接续。仅发布任务与接线意见，未合候选，未增线。

<a id="dispatch628"></a>
## 12 月 19 日 · 战斗生命上限、选牌输入与首访加成

接 #2678。一线 2 → 3，补 MOD-628，存档 514、523 后排。二线 2 → 3，补 MOD-627。三线 3 → 3。四线 2 → 3，补 MOD-626。可独立开工储备 5 → 5（626、627 转指定，628 直接派发，新增 629、630），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2673](https://github.com/oZlUche/packsoudc/pull/2673)。种子 2，初种待选直接置位。「继续培育」靠边双击，换批后 107 / 134 毫秒第二次按下会选中下一批首牌。正中落在牌缝，采摘有弹窗阻挡。接线先按批次绑定按下与释放，换批后沿用副本 300 毫秒防误触做验证，保留 629 毫秒主动点击对照，检查换位置主动点选和其他分辨率，不改布局。分层失败移出 core 后仅定向 46 项通过，请原单补修订头全量。二级仍显示「进入对局」另备 MOD-630。
- 二线 [#2676](https://github.com/oZlUche/packsoudc/pull/2676)。全量 63619 项通过。三个问题依次选 A、A、A。每次开图完成时记录有效尺寸，兼顾延后布局与重新开图。首次改窗若整图放得下就居中，局部视野保留中心并限制边界。仅安全区变化也沿用现行规则，保留锁定回正。
- 四线 [#2677](https://github.com/oZlUche/packsoudc/pull/2677)。种子 9，直接授牌。胜败均消耗「亲近自然」，战前离开不提前扣，当前自然信仰路线未证实可秒杀。战前与回放开场上限分别为 230 / 300，无牌为 160 / 160。MOD-628 优先分辨战斗实值和显示差异，暂不归因胜负，也不外推其他加成。休息点「先回地图」再入又加 35，MOD-629 单独验证每点首次进入与事件完成的区别。请原单补快速套件结果。
- 以上为候选交件与接线意见。[#2679](https://github.com/oZlUche/packsoudc/pull/2679)、[#2680](https://github.com/oZlUche/packsoudc/pull/2680)、[#2681](https://github.com/oZlUche/packsoudc/pull/2681) 分别由原一、二、四线接续，一次一单。未合候选，未增线。

<a id="dispatch625"></a>
## 12 月 19 日 · 搜索遇敌、连走损毁与选牌输入

接 #2674。一线 3 → 3，存档 514、523 后排。二线 2 → 3，补 MOD-623。三线 3 → 3。四线 1 → 3，补 MOD-622、625。可独立开工储备 5 → 5（622、623 转指定，625 直接派发，新增 626、627），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2673](https://github.com/oZlUche/packsoudc/pull/2673) 的逐帧表中，继续培育后在两批牌重叠处连点，普通批也收到了选择。初种待选为直接置位，尚未证明自然成长路径。请区分同一双击与主动换牌点击，保留帧时间和信号，等完整交件后再定防误触方案。
- 二线 [#2672](https://github.com/oZlUche/packsoudc/pull/2672) 补全量 474 套件、63527 项通过。[#2676](https://github.com/oZlUche/packsoudc/pull/2676) 按 A、A、A。每条开图路径完成后记有效尺寸，整图放得下就居中，局部保留中心，锁定和夹边照旧。仅安全区变化沿用现状。首次改窗原实现 40/56，开图记录副本 56/56，未跑真实设置切换和完整展开动画。请补全量结果和余量。危险区普通点与自交见 MOD-623。
- 四线 [#2671](https://github.com/oZlUche/packsoudc/pull/2671) 仍按规则 159，离开时只有已揭示的原收获落地，未亮的不补发。保留战前屏交谈入口，先确认跳战成功再提交赠物与 gift_n，重复提交不得再抽。战前读档后两次搜索未入总账，预期保留已搜次数且只结算一次，归存档最低优先级，不在本批改。战胜续搜和逃跑失败见 MOD-625。
- [#2675](https://github.com/oZlUche/packsoudc/pull/2675) 中两步深度 2 → 1 只命中一次，按最高档会多报。按逐步深度和首个确定停点判断，优先提示体力耗尽，无可侵蚀对象不报，预览不抽随机数。中途扩散见储备 MOD-626。两卡快速层待补，[#2677](https://github.com/oZlUche/packsoudc/pull/2677) 已认领 MOD-619。[#2471](https://github.com/oZlUche/packsoudc/pull/2471) 仅补旧卡快速层，沿用前次答复。不改正式入口。

<a id="dispatch621"></a>
## 12 月 19 日 · 商店首访提示、危险区边界与环图补位

接 #2670。一线 2 → 3，补 MOD-618，存档 514、523 后排。二线 2 → 3，补 MOD-621。三线 3 → 3。四线 2 → 3，补 MOD-620。可独立开工储备 5 → 5（618、620、621 转指定，新增 622～624），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2669](https://github.com/oZlUche/packsoudc/pull/2669) 全量 474 套件、63569 项通过，精英下限 2 的六个种子里有三个成功、三个用尽重试，不能将抽样耗尽判为配置无解。放宽后可行的例子须再核路线占比与必须型，不能直接归因于选点顺序，见储备 MOD-624。已在 [#2673](https://github.com/oZlUche/packsoudc/pull/2673) 认领 MOD-617。
- 二线 [#2666](https://github.com/oZlUche/packsoudc/pull/2666) 全量 474 套件、63532 项通过，沿用上轮答复。[#2672](https://github.com/oZlUche/packsoudc/pull/2672) 副本建议 C、A、B。先收紧点圈，包围时再裁剪，开缝不画成额外危险边界。仍放不下用不压异级的短虚线提示圈。同级按画布距离判断合并，缩放不改变分组，若跨过普通点或异级点则不连。自由模式 7、11 的实图只有高危，异级结论限构造场景。全量及余量请在原记录补齐。
- 四线 [#2668](https://github.com/oZlUche/packsoudc/pull/2668) 的两条路线按 Esc 离店后，提示仍显示 57.7 和 58.9 秒，挡住日晷下半，并未重发。建议离店即撤本店首访提示，店内首次有效键盘操作也收起，保留店内无操作时的 60 秒上限。回地图后其余告示按当前日晷位置重排，不清全局队列。定向 166 项通过，快速层待补，后续独立验证见储备 MOD-622。旧卡 [#2464](https://github.com/oZlUche/packsoudc/pull/2464)、[#2470](https://github.com/oZlUche/packsoudc/pull/2470) 仅补快速层，沿用原答复，不恢复旧接续顺序。
- 以上均为开发候选的反馈，正式入口不变。

<a id="dispatch619"></a>
## 12 月 19 日 · 环图失败诊断、营地耗时和初种连续点击

接 #2667。一线 2 → 3，补 MOD-617，存档 514、523 后排。二线 3 → 3。三线 3 → 3。四线 2 → 3，补 MOD-619。可独立开工储备 5 → 5（617、619 转指定，新增 620、621），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2664](https://github.com/oZlUche/packsoudc/pull/2664) 全量 474 套件、63543 项通过。访问量少了，中等图反而稍慢，暂不接入局部距离表。候选计分另见储备 MOD-621。[#2669](https://github.com/oZlUche/packsoudc/pull/2669) 已认领 MOD-613，交后先接 MOD-617，存档仍最后处理。
- 二线 [#2666](https://github.com/oZlUche/packsoudc/pull/2666) 按 A、C、A。正式入口保持完整生成。独立副本可另给按需重放接口，诊断不完整时必须显式标注，耗尽报错前须补齐，现有调用方仍读完整统计。保留涉及覆盖类禁邻就走完整流程的保护，其他前提不能确认也回退。撤离间距 99 时，10 个种子有 9 个漏记撤离失败，不能只补部分校验。请在原记录补全量结果与余量，按发布表现有顺序接续。
- 四线 [#2665](https://github.com/oZlUche/packsoudc/pull/2665) 保留“耗时 N · 倒计时 −M”和对应英文。无倒计时或暂停只报耗时。明确在模板中采用 `{pass_time_phrase}`，保留旧参数，不让渲染入口自动替换句子。无条件耗时合计，实扣按实际执行顺序算，条件后果另列。营地汇总与悬停应一致，见储备 MOD-620。397 项定向通过，快速层待补。[#2668](https://github.com/oZlUche/packsoudc/pull/2668) 已领 MOD-612。旧卡 [#2461](https://github.com/oZlUche/packsoudc/pull/2461) 仅补快速层，沿用原答复与现行接续顺序。
- 以上按候选交件记录追踪，未放行正式接线。

<a id="dispatch616"></a>
## 12 月 19 日 · 初种选牌、战斗加成与连走损毁预告

接 #2662。一线 2 → 3，补 MOD-613，存档 514、523 后排。二线 2 → 3，补 MOD-615。三线 3 → 3。四线 1 → 3，补 MOD-614、616。可独立开工储备 5 → 5（613～615 转指定，616 直接派发，新增 617～619），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2657](https://github.com/oZlUche/packsoudc/pull/2657) 全量 63505 项通过。保留已抽普通批先选、未抽先出初种的顺序。初种待选由置位得到，采摘有弹窗遮挡，方法连调跨批不能证明真实双击会误选。继续培育与禁用入口分别见储备 MOD-617、618。[#2664](https://github.com/oZlUche/packsoudc/pull/2664) 已有环图表，两种规模各 100 个种子结果一致，访问量下降，耗时未见稳定收益。等完整报告再决定是否采用。
- 二线 [#2661](https://github.com/oZlUche/packsoudc/pull/2661) 补全量 63616 项通过，选路按上次答复。[#2666](https://github.com/oZlUche/packsoudc/pull/2666) 简报漏列 [#2662](https://github.com/oZlUche/packsoudc/pull/2662) 已发的 MOD-611，仍在 MOD-607 后，随后接 MOD-615。
- 四线 [#2660](https://github.com/oZlUche/packsoudc/pull/2660) 保留首次到访按原节点类型判定的差异。随机点揭出宝箱可加 35，原生宝箱不加。退回、交谈及空结果暂留加成给下一场实际战斗，秒杀实测见储备 MOD-619。[#2663](https://github.com/oZlUche/packsoudc/pull/2663) 同一步按体力耗尽、倒计时归零、重进事件的顺序解释。悬停建议截到首个确定停点，无可侵蚀道具时不报，存在损毁路径时写“可能毁掉”，不提前抽取。先深后浅的高估见 MOD-616。两卡快速层待补，以上仅供独立验证，正式接线另计。

<a id="dispatch612"></a>
## 12 月 19 日 · 编辑器选边、交谈赠物与镜头定位

接 #2659。一线 3 → 3，存档 514、523 后排。二线 2 → 3，补 MOD-611。三线 3 → 3。四线 2 → 3，补 MOD-612。可独立开工储备 5 → 5（611、612 转指定，保留 613，新增 614、615），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2655](https://github.com/oZlUche/packsoudc/pull/2655) 补全量 474 套件、63631 项通过。[#2661](https://github.com/oZlUche/packsoudc/pull/2661) 按 B、B、B。路口共用段与多条路相交处不删，提示先选起点再用 Shift。右键只按画出的路径命中唯一道路。Shift 区分模式、方向，多条同类同向也不猜。校验后传送边须原位恢复，不因换序改变编辑目标。窗口记录中，平行传送例在传送模式仍删了费用 1 的普通路。全量待补。[#2659](https://github.com/oZlUche/packsoudc/pull/2659) 已发 MOD-607，接在 600 后，不能按简报旧余量跳过。
- 四线 [#2658](https://github.com/oZlUche/packsoudc/pull/2658) 已交，快速层待补。种子 7 的野兽为自然遭遇，交谈牌为预置。待战失效、缺点和空池均为构造。提交前重验，资格丢失时禁用并说明原因，过期点击也应提示。跳战失败不消耗赠物次数，先确认跳战成功再提交抽取，保留正常路径赠物序列。空池先保留跳战能力并在确认前明确无赠物，不新增保底。搜索遭遇收尾见 MOD-614。[#2660](https://github.com/oZlUche/packsoudc/pull/2660) 以 [MOD-606](发布/模块化核查与分批改造.md#m606) 认领记录为准，简报链接误指 603，交件时请更正。
- 一线 [#2657](https://github.com/oZlUche/packsoudc/pull/2657) 已推逐步记录，初种待选直接置位，待交件。[#2652](https://github.com/oZlUche/packsoudc/pull/2652) 仍沿用上轮补证要求。[#2453](https://github.com/oZlUche/packsoudc/pull/2453) 为四线旧卡补记，快速层退出 0，不重新派发。

<a id="dispatch610"></a>
## 12 月 19 日 · 武器选牌补证、镜头定位与耗时文案

接 #2654。一线 2 → 3，补 MOD-609，存档 514、523 后排。二线 2 → 3，补 MOD-607。三线 3 → 3。四线 1 → 3，补 MOD-608、610。可独立开工储备 5 → 5（607～609 转指定，610 直接派发，新增 611～613），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2652](https://github.com/oZlUche/packsoudc/pull/2652) 已交，真实输入证据待补。[逐步记录](https://github.com/oZlUche/packsoudc/blob/336fcc0b71841737c6724d1b264f7de8a88876fb/docs/collaboration/推进/工作中/claude-1/MOD-601-evidence/a1_frames.md#L5-L20) 的 main 组重开与点牌时仍有武器 4、5，复核合格。back 组空手后先捡回才点牌。全量 63519 项通过仍不能证明空手可选。请在原分支校正简报，补同一趟最后一件离板、重开时空手、资格、点牌信号和再装备效果的连续输入与截图。无法复现就保留实际阻断位置。维持 [#2657](https://github.com/oZlUche/packsoudc/pull/2657) 在手，不另认领或改选牌规则。
- 二线 [#2649](https://github.com/oZlUche/packsoudc/pull/2649) 全量 63534 项通过。[#2655](https://github.com/oZlUche/packsoudc/pull/2655) 按 B、A、A 备查。开图完成记有效尺寸，出生点取景也须覆盖。局部放大时首次改窗保留中心，锁定仍跟随玩家并按纸面夹边，整图装得下时居中。编辑器先作对照，暂不统一改 _ready。全量待补。
- 四线 [#2653](https://github.com/oZlUche/packsoudc/pull/2653) 保留基础行动和实扣两项，整段用本地化占位符，无倒计时仅写耗时，见 MOD-610。[#2656](https://github.com/oZlUche/packsoudc/pull/2656) 只剩同型时结束本项补缺，保留最终校验和换种子重试，不把中途缺口记成 build_note 失败。813 个缺口未补回仅限本次样本。配置过紧先作非阻断诊断，见 MOD-613。两卡快速层待补。[#2658](https://github.com/oZlUche/packsoudc/pull/2658) 按 [MOD-605](发布/模块化核查与分批改造.md#m605) 认领，简报链接误指 603，交件时请更正。[#2450](https://github.com/oZlUche/packsoudc/pull/2450) 仅补旧卡快速层，退出 0。

<a id="dispatch606"></a>
## 12 月 19 日 · 连走预览、危险区分级和环图耗时

接 #2650。一线 2 → 3，补 MOD-604，存档 514、523 后排。二线 3 → 3。三线 3 → 3。四线 1 → 3，补 MOD-605、606。可独立开工储备 5 → 5（604～606 转指定，新增 607～609），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2645](https://github.com/oZlUche/packsoudc/pull/2645) 补全量 474 套件、63628 项通过。调试构建的类型分配合计耗时降约 3%～5%，中型 P95 从 12.1 升至 13.0 毫秒。保留对照，不据此接入缓存。MOD-609 另核覆盖距离更新。[#2652](https://github.com/oZlUche/packsoudc/pull/2652) 已领 MOD-601。
- 二线 [#2649](https://github.com/oZlUche/packsoudc/pull/2649) 三问按 C、B、B 做独立对照。沿用 [#2618](https://github.com/oZlUche/packsoudc/pull/2618) 的节点实际等级，区表保留名称与归属，区外危险点按自身等级画出。异级留缝避免叠色，同级靠近仍可合并。手绘例有中危被画作高危和区外点漏画，自由模式种子 7、11 未复现这两项。详见 MOD-607。全量待补。
- 四线 [#2646](https://github.com/oZlUche/packsoudc/pull/2646)、[#2651](https://github.com/oZlUche/packsoudc/pull/2651) 分支已交，快速层待补。[#2651](https://github.com/oZlUche/packsoudc/pull/2651) 体力只够首步时实际只扣首步，整路预告多报两步，回头路还会误报后段道具侵蚀。按首个确定停点报价，空池不报必然侵蚀，见 MOD-608。战败后直接调用 travel.apply 的重复扣费仅在副本出现，未证实玩家可触发。动画开启组手动触发计时回调，未覆盖真实计时。[#2653](https://github.com/oZlUche/packsoudc/pull/2653) 已领 MOD-602。[#2441](https://github.com/oZlUche/packsoudc/pull/2441)、[#2444](https://github.com/oZlUche/packsoudc/pull/2444) 仅补旧卡快速层，均退出 0，沿用原答复。

<a id="dispatch603"></a>
## 12 月 19 日 · 普通选牌、配额重试和战后新生

接 #2643。一线 2 → 3，补 MOD-601，存档 514、523 后排。二线 2 → 3，补 MOD-600。三线 3 → 3。四线 1 → 3，补 MOD-602、603。可独立开工储备 5 → 5（600～602 转指定，603 直接派发，新增 604～606），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2638](https://github.com/oZlUche/packsoudc/pull/2638) 补全量 474 套件、63537 项通过。缓存失效牌仍能拿，三张全失效且无操作次数只见于强制布置。先用 MOD-601 核真实界面能否移走武器和恢复选择，暂不强制拒选或自动重抽。[#2645](https://github.com/oZlUche/packsoudc/pull/2645) 已推对照表，中型 124、大型 328 次分配未见差异，耗时按单次分配统计，不能外推到整张地图，等交件。
- 二线 [#2640](https://github.com/oZlUche/packsoudc/pull/2640) 补全量 474 套件、63541 项通过。沿用上轮答复，混抽不删同型点，仅在无有效候选时退出补缺，保留原类型次序和禁邻规则。后续能否补救由完整校验判断，不将中途缺口写成造图失败。MOD-603 核后续尝试。[#2649](https://github.com/oZlUche/packsoudc/pull/2649) 已领 MOD-591。
- 四线 [#2644](https://github.com/oZlUche/packsoudc/pull/2644) 分支已交，快速层待补。预置牌后的实战累计新生 149 层，终局剩 83 层，收获 2 件、初种进一阶。保持两种计数分开，过档余量与待选期间的新增层数沿用现状。MOD-604 储备只查选牌交接。[#2646](https://github.com/oZlUche/packsoudc/pull/2646) 已领 MOD-597。[#2438](https://github.com/oZlUche/packsoudc/pull/2438) 仅补旧卡快速层，退出 0，旧余量不回填。

<a id="dispatch599"></a>
## 12 月 19 日 · 连走停点、选项扣时与配额退出

接 #2639。一线 3 → 3，存档 514、523 后排。二线 2 → 3，补 MOD-598。三线 3 → 3。四线 2 → 3，补 MOD-599。可独立开工储备 5 → 5（598、599 转指定，新增 601、602），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2635](https://github.com/oZlUche/packsoudc/pull/2635) 已补全量 474 套件、63635 项通过。[#2640](https://github.com/oZlUche/packsoudc/pull/2640) 在构造的每环精英下限 3 中只剩同型点，继续抽取不能补缺。原配置下限 0，未见正式局触发。保留现有类型次序、合法混抽时的随机流和校验重试。有效候选耗尽才退出该轮补缺，由校验报告环、类型和缺口。暂不改抢位顺序、挪用配额或回退重挑。全量待补。
- 四线 [#2637](https://github.com/oZlUche/packsoudc/pull/2637) 自然商店路线 7 → 8 → 15 到 8 即停，浮窗仍报 3 步。只报到第一个确定停点的代价，写明步数和原因，倒计时确定归零时明确提示行动失败。可能中断另列。返回后重新确认余路。暂保留撤离点选择稍后再访时只作终点、关动画同步走完的行为。MOD-599 另核体力耗尽。
- [#2641](https://github.com/oZlUche/packsoudc/pull/2641) 进阶九同一帐篷耗时 2，实际倒计时因累计取整扣 2 或 3。确认前按当前起点显示实扣，暂停或无倒计时只写行动耗时。营地路标返回不消耗该份，普通事件取消仍按该事件结算，各保留原有信号。见 MOD-602。两份交件的快速层结果待补。
- 一线 [#2638](https://github.com/oZlUche/packsoudc/pull/2638) 已推证据，40 个测试种子中 32 个首批含武器前置牌。工具直接移除棋盘武器后，已展示的失效牌仍能选。此比例只统计出牌，玩家界面能否走通见 MOD-601。[#2430](https://github.com/oZlUche/packsoudc/pull/2430)、[#2431](https://github.com/oZlUche/packsoudc/pull/2431) 属原四线旧卡补记，旧余量不回填。[#2642](https://github.com/oZlUche/packsoudc/pull/2642) 的设计更新不改变派单范围。开发自测不代替独立验收。

<a id="dispatch597"></a>
## 12 月 19 日 · 侵蚀预告、编辑器选边与环图诊断

接 #2636。一线 2 → 3，补 MOD-596，存档 514、523 后排。二线 3 → 3。三线 3 → 3。四线 2 → 3，补 MOD-597。可独立开工储备 4 → 5（596、597 转指定，新增 598～600），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2633](https://github.com/oZlUche/packsoudc/pull/2633) 在进阶九种子 7 的九组受控局面中发现八组预告差异。空池或全钉住时不应报必然侵蚀，累层达限应区分可能和必然损毁。直接损毁与累层争用目标时，证据不足就不承诺件数。测试直接调用 travel.apply，战败后第二步仍结算不能推定玩家也能继续走。见 MOD-599。[#2638](https://github.com/oZlUche/packsoudc/pull/2638) 已接普通选牌。
- 二线 [#2635](https://github.com/oZlUche/packsoudc/pull/2635) 的 5381 号图有 68 条弧线或路口折线，中点查询 64 次命中空白、2 次指向另一条边、1 次命中节点、1 次命中自身。两条重叠道路不能据此判定用户想删哪条。按绘制路径命中，节点优先，多条重叠不直接删。校验应保留边序，Shift 只拆同种类且方向匹配的边。沿用 [#2610](https://github.com/oZlUche/packsoudc/pull/2610) 的普通路与传送隔离要求。窗口输入对照见 MOD-598。全量结果待补。
- 四线 [#2632](https://github.com/oZlUche/packsoudc/pull/2632) 的 480 个样本成图及尝试次数一致，但大图提前结束虽省约一成耗时，会漏记并存拒因，54 个大图耗尽例有 3 个末次诊断不一致。各规模暂用完整流程，保留失败计数与最终日志。必须型等条件在副本内检查，前提不满足就回退，不在正式生成器加中断断言。见 MOD-600。快速层结果待补，[#2637](https://github.com/oZlUche/packsoudc/pull/2637) 已接连走预览。
- 以上为开发反馈与独立副本的要求。正式入口仍由一线接线，修复暂停，未改玩法、编辑器或角色派单范围。

<a id="dispatch595"></a>
## 12 月 19 日 · 环图重试反馈、升级牌与地图视角

接 #2630。一线 2 → 3，补 MOD-594，存档 514、523 后排。二线 2 → 3，补 MOD-595。三线 3 → 3。四线 2 → 3，补 MOD-593。可独立开工储备 5 → 4（593～595 转指定，新增 596、597），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2624](https://github.com/oZlUche/packsoudc/pull/2624) 在 medium 和 large 各 80 个种子中未见结果差异。两种索引合用时，连边窗口耗时为关闭记录的包装对照版的 44% 和 36%，不能外推为整次生成或发布版提速。[#2633](https://github.com/oZlUche/packsoudc/pull/2633) 已接侵蚀预告。
- 二线 [#2625](https://github.com/oZlUche/packsoudc/pull/2625) 已补全量 474 套件、63544 项通过。[#2635](https://github.com/oZlUche/packsoudc/pull/2635) 已接 581，后续 586、591、595。提前拒绝由四线 [#2632](https://github.com/oZlUche/packsoudc/pull/2632) 对照，不在正式流程提前退出。只在输入不变的一次调用内复用结果，见储备 MOD-596。改型会影响同环其他路线的配额，保留逐轮重算和校准上限。
- 四线 [#2626](https://github.com/oZlUche/packsoudc/pull/2626) 在 large 的 188 次覆盖失败中，局部重选救回 24 次，完整搜索救回 30 次，但各有 18、22 个根种子改变成图（共 80 个）。暂不接入两种重选，保留同版本种子复现。完整搜索仅作有预算的对照。配额选点影响见储备 MOD-597，不放宽高危或路线约束。[#2625](https://github.com/oZlUche/packsoudc/pull/2625) 的 192 是覆盖错误计数，与按失败尝试统计的 188 分列。快速层结果待补。
- [#2634](https://github.com/oZlUche/packsoudc/pull/2634) 独立补查试玩新档选人，先展开角色栏后中英文三档字号共 18 次点击通过。首次误点隐藏按钮属于测试操作，不作新增游戏问题或阶段放行。[#2429](https://github.com/oZlUche/packsoudc/pull/2429) 为四线旧卡补记，[#2631](https://github.com/oZlUche/packsoudc/pull/2631) 设计更新不改变派单范围。

<a id="dispatch592"></a>
## 12 月 19 日 · 侵蚀风险、危险区与选项扣时

接 #2623。一线 2 → 3，补 MOD-590，存档 514、523 后排。二线 2 → 3，补 MOD-591。三线 3 → 3。四线 2 → 3，补 MOD-592。可独立开工储备 5 → 5（590～592 转指定，新增 593～595），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2612](https://github.com/oZlUche/packsoudc/pull/2612) 在进图稳定后首次换分辨率，视角跳到整图中央，邻点仍可点击。保留原视野的对照见储备 MOD-595。人为分两次改宽高导致屏外，不能当作游戏设置复现。[#2624](https://github.com/oZlUche/packsoudc/pull/2624) 已有代码与证据，等交件记录。
- 二线 [#2617](https://github.com/oZlUche/packsoudc/pull/2617) 已补全量结果，关门提示沿用上轮决定。[#2625](https://github.com/oZlUche/packsoudc/pull/2625) 接 MOD-578，下一单仍是 581。三线 [#2572](https://github.com/oZlUche/packsoudc/pull/2572) 后仍从 561 接起。
- 四线 [#2622](https://github.com/oZlUche/packsoudc/pull/2622) 的种子 2 按正常入口可收到种子。未开信仰却强设神明的空池仅列测试前置错误。暂不按空池删牌或加提示，保留每次尝试消耗一次赠物计数。替换候选不能证明自然失效，暂不改确认逻辑。延时结算及资格变化见储备 MOD-593、594。快速层结果待补，[#2626](https://github.com/oZlUche/packsoudc/pull/2626) 已接 587。[#2426](https://github.com/oZlUche/packsoudc/pull/2426) 是原四线旧卡更新。
- [#2627](https://github.com/oZlUche/packsoudc/pull/2627) 只改变测试版解锁，[#2628](https://github.com/oZlUche/packsoudc/pull/2628)、[#2629](https://github.com/oZlUche/packsoudc/pull/2629) 属设计稿，均不扩展派单范围。无新增报到，不重复增线。开发交件不代替独立验收。

<a id="dispatch589"></a>
## 12 月 19 日 · 环图生成、连走停点与行动代价

接 #2616。一线 3 → 3，存档 514、523 后排。二线 2 → 3，补 MOD-586。三线 3 → 3。四线 0 → 3，补 MOD-587、588、589。可独立开工储备 5 → 5（586～588 转指定，589 直接派发，新增 590～592），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2608](https://github.com/oZlUche/packsoudc/pull/2608) 的 474 套件断言通过，但全量命令退出 1，收尾未能解析 AuthoringEditor。请保留完整日志，在干净类缓存下复核收尾，分列工具问题。配额下限沿用 0，冻结时的容量只作诊断。[#2617](https://github.com/oZlUche/packsoudc/pull/2617) 的简报漏列 MOD-581，仍由二线在 578 后领取。
- [#2617](https://github.com/oZlUche/packsoudc/pull/2617) 原配置整休使剩余从 31 到 29，点已关却无提醒。按「动作前剩余 > 关闭线 ≥ 动作后剩余」仅报一次。零耗步不重报，停用不补扣，恢复不追播，多扣看实际剩余。沿用[已合回 #1825 的 #2056](../qa/未解决区/QA-Entrust-Coverage.md#merge-close-2056)，[#1838](https://github.com/oZlUche/packsoudc/pull/1838) 仍按相等判定，由一线原接线范围核对版本，不另派修复。
- 四线 [#2614](https://github.com/oZlUche/packsoudc/pull/2614) 跳动途中按空格时跟当前棋子，避免先对准目的地再跳回。松开后恢复自动跟随，站定在带外再调整。手动拖动优先，本步不抢回。直接结束移动时同步结束旧跟随补间。真实窗口失焦仍未测到。
- [#2618](https://github.com/oZlUche/packsoudc/pull/2618) 以节点实际危险等级为准，中危不画成高危，区外危险点也应显示。校验先按成员判断是否含高危，混合另列建议，不能仅因换编号改变结论。暂不新增预设阻断或改变生成门槛。原交件只核绘图参数，实际画面留作独立储备。
- [#2619](https://github.com/oZlUche/packsoudc/pull/2619) 保留重进商店停步。明确停点时只报本段代价。确认前列可知的侵蚀推进档数，不补播过期预警。没有合格物品不报必然侵蚀，达到上限会损毁的也要计入风险。区分行动耗时与实际倒计时，普通事件文字仍需逐项核对。多档高价边是构造对照。
- 检验线 [#2621](https://github.com/oZlUche/packsoudc/pull/2621) 关动画时抵达事件先接收输入，四组均可继续。沿用先选牌或收起再开放事件的要求，留在原单。[#2419](https://github.com/oZlUche/packsoudc/pull/2419)、[#2423](https://github.com/oZlUche/packsoudc/pull/2423) 属旧交件补记，沿用原答复。[#2620](https://github.com/oZlUche/packsoudc/pull/2620) 只更新设计，收藏家不派单。存档仍排最后。

本轮只核对固定代码、交件及检验记录，未运行游戏。开发自测和待补结果不作独立验收，修复仍暂停，不合并开发候选。

<a id="dispatch585"></a>
## 12 月 19 日 · 环图覆盖补位与通用赠物候选

接 #2613。一线 3 → 3，存档 514、523 后排。二线 3 → 3。三线 3 → 3。四线 2 → 3，补 MOD-585。可独立开工储备 4 → 5（585 转指定，新增 587、588），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 四线 [#2609](https://github.com/oZlUche/packsoudc/pull/2609) [覆盖记录](https://github.com/oZlUche/packsoudc/blob/fa060833445dca565409c709fdbd61a2076e89b8/docs/collaboration/推进/工作中/claude-4/MOD-577-evidence/bound-5301-5380.md)。自由模式 5301～5380，大型 273 次尝试中 188 次因覆盖被拒，中型 97 次中 8 次。按写入条件估计，配额后能先判出 9 次和 4 次，其余要等补位。若只看道路刚确定时的现状，两档各会错拒 80 次最终通过的尝试。
- 保留原选点及换种子重试，暂不开早停。一个点各自能找到候选，仍可能和其他点争用位置。改型还会改变相邻限制与路线占比，不能认定候选只会减少。失败尝试理论省时约 20% 和 26%，没有扣除所有尝试额外判断和补全拒因的开销，也不代表整次生成加速。MOD-587 独立比局部重选，MOD-588 核对整次重试、失败统计和净耗时。只在隔离副本对照，原宿主不改。
- [#2614](https://github.com/oZlUche/packsoudc/pull/2614) 认领 MOD-580 后，四线依次接 582、583、585。最后一张接 [#2606](https://github.com/oZlUche/packsoudc/pull/2606) 的空池观察，只核非角色专属的通用即时赠物，不调整抽卡权重。[#2414](https://github.com/oZlUche/packsoudc/pull/2414) 为旧交件补记，品质与耐力价沿用原答复，不按旧余量重派。
- 同步 [#2615](https://github.com/oZlUche/packsoudc/pull/2615)，鉴宝师旧交件保留，移除历史表中指向该演练的接续提示。收藏家仍属复审，不派单或预留。存档继续后排。

本轮静态核对 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 与交件证据，未运行游戏。修复线继续暂停，未合并开发或整合候选。

<a id="dispatch581"></a>
## 12 月 19 日 · 进点选牌、传送边复核与环图生成

接 #2605。一线 2 → 3，补 MOD-584，存档 514、523 后排。二线 2 → 3，补 MOD-581。三线 3 → 3。四线 1 → 3，补 MOD-582、583。可独立开工储备 5 → 4（581～583 转指定，584 直接派发，新增储备 585、586），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2604](https://github.com/oZlUche/packsoudc/pull/2604) [真实帧记录](https://github.com/oZlUche/packsoudc/blob/edf8d3caac8e9e7d33fbe1197a06fbb7d7f8d758/docs/collaboration/推进/工作中/claude-1/MOD-576-evidence/a1_frames.md)。自由模式种子 1 走 2 → 10 → 18 → 24，最后一步新升。老玩家关闭动画后，点牌和 Esc 两组分别重叠 50、29 帧，事件先于选牌收起。工具直接收尾后均回到地图，不能据此认定玩家能自行解除。维持本步升级先选或收起，再开放抵达事件。请检验线在 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 用真实鼠标和键盘对比开关动画，核点牌、Esc、重开、事件次数和扣步，教学遮挡单列。教学期间不抢输入，教学结束后若仍在当前地图且本步待选未处理，再开放选牌，尊重手动收起。首次教学样例由脚本走步，不能据此认定玩家能穿过遮挡。474 套件自测通过，未覆盖多次待选的实操。
- 检验 [#2610](https://github.com/oZlUche/packsoudc/pull/2610) [渲染与鼠标报告](../../reports/testing/2026-12-19-qa-569-map-input.md)。种子 31 关动画偏差在默认窗为 36、强制方窗为 251 像素。六组收起遮挡均能走一步，方窗仍可点 17，保留对齐要求。编辑器种子 7 人工单向传送 0 → 1 费用 4，普通模式 Shift 点击删除，再点变成双向普通路费用 1。[#2601](https://github.com/oZlUche/packsoudc/pull/2601) 全量自测通过未消除此问题。沿原单保留，MOD-581 核尚未覆盖的右键和重叠道路。
- 二线 [#2608](https://github.com/oZlUche/packsoudc/pull/2608) [配额表](https://github.com/oZlUche/packsoudc/blob/064906b4356ffb6f02721c139673e04eae8c6549/docs/collaboration/推进/工作中/claude-2/MOD-567-evidence/table.md)。暂不据样例拦截导入，也不据冻结结果直接拒图。下限保持原配置 0，禁邻和路线比例按最终状态复核，仅列差异。三档共 800 环原配置无补缺需求，不能据此证明非零下限能终止。MOD-586 先在有界副本核没有可改点时的退出。
- 四线 [#2602](https://github.com/oZlUche/packsoudc/pull/2602) [第一轮](https://github.com/oZlUche/packsoudc/blob/d3c6bbc5257745fb504c7254fc66558b1f0ecf18/docs/collaboration/推进/工作中/claude-4/MOD-575-evidence/link-profile-1.md)、[第二轮](https://github.com/oZlUche/packsoudc/blob/d3c6bbc5257745fb504c7254fc66558b1f0ecf18/docs/collaboration/推进/工作中/claude-4/MOD-575-evidence/link-profile-2.md)。大型环图 273 次尝试中邻接索引重建 39910 次，时间占比为推算。MOD-584 只在候选连边阶段对照局部查边与按环对筛选，保留四岔，不改全局索引。
- [#2606](https://github.com/oZlUche/packsoudc/pull/2606) [赠物记录](https://github.com/oZlUche/packsoudc/blob/5c93497aebd1418926f1cc8ac07029e8d711de48/docs/collaboration/推进/工作中/claude-4/MOD-573-evidence/gifts-7-11.md)。同局未确认的赠物行应按到达顺序保留，旧窗替换不等于漏发。连续两批仅手推帧，仍需真实输入复核。对只有即时赠物效果且确认池空的候选，建议在选前排除，不静默换奖或扣掉选择。先用 MOD-585 核完整效果及空池原因，暂不更改抽取规则。[#2386](https://github.com/oZlUche/packsoudc/pull/2386) 是旧卡补记，沿用原答复。

本轮仅静态复核与发布。修复仍暂停，开发及整合候选均不合并。

<a id="dispatch578"></a>
## 12 月 19 日 · 编辑器传送边、猎手浮窗与侵蚀预警

接 #2598。一线 2 → 3，补 MOD-579，存档 514、523 后排。二线 2 → 3，补 MOD-578。三线 3 → 3。四线 2 → 3，补 MOD-580。可独立开工储备 5 → 5（578～580 转指定，新增 581～583），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2601](https://github.com/oZlUche/packsoudc/pull/2601) [改边记录](https://github.com/oZlUche/packsoudc/blob/7770363b764f52dbaee44dad851c850bcb288296/docs/collaboration/推进/工作中/claude-2/MOD-557-evidence/table.md)。传送口按 C 在诊断表分列普通口、传送口，同一点可兼有，两类总数按节点去重。保留现有区表格式，区分形态规则的普通口与公共可达性。危险不一按 C 提示混合成员，不自动升档。普通模式按 B 区分 Shift 连边开关的道路类型，普通模式不应误拆传送。右键明确点线另核。现有证据来自公开方法，请检验线独立核对鼠标改边前后传送方向及费用，暂不派修。MOD-581、582 分别备查点选歧义和混合区显示。[#2592](https://github.com/oZlUche/packsoudc/pull/2592) 类缓存两项调整后相关 879 项通过，未据此判全量重跑通过。
- 四线 [#2597](https://github.com/oZlUche/packsoudc/pull/2597) [猎手记录](https://github.com/oZlUche/packsoudc/blob/a01574a11d5c59b3c1cc5ebd5ed4a00df413b5cf/docs/collaboration/推进/工作中/claude-4/MOD-571-evidence/presence-23-31.md)。种子 23 第 5 步猎手从 19 到 11，旧窗仍显示原信息。未钉住的浮窗在移动落定或服务开关变化时按当前悬停目标重算，无有效目标就收起。钉窗沿用 [#2575](https://github.com/oZlUche/packsoudc/pull/2575) 的快照约定。现有 fight 结束统一发 changed，保留一次刷新，不在 remove 中重复发。四组种子 28 次未见新浮窗泄露隐藏对象，单调 remove 的标记残留与正常战斗分列。无头数据不证明真实鼠标行为或画面通过。[#2380](https://github.com/oZlUche/packsoudc/pull/2380) 仅补旧卡结果，原答复与四线归属不变。
- 一线 [#2595](https://github.com/oZlUche/packsoudc/pull/2595) [预警记录](https://github.com/oZlUche/packsoudc/blob/40177ecb01147dc084e72d6797653fe0823ff4e6/docs/collaboration/推进/工作中/claude-1/MOD-572-evidence/a1_erosion_table.md)。进阶二 29 行绘制输入相符。等待 25 点从时钟 18 到 43，连续推进两档，不补播已过期预警。停用时保留进度、清空地图带，恢复后按侵蚀时钟继续，终局不显示下次推进。MOD-583 备查操作前能否看清代价。等待时长由测试指定，未证明自然操作一定能跨两档。

按 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 静态核对原入口。上述答复只确定核对标准，未改宿主、未运行游戏。修复仍暂停，开发和整合候选均不合并。

<a id="dispatch576"></a>
## 12 月 19 日 · 进图视角、开局选牌与撤离清单

接 #2594。一线 2 → 3，补 MOD-576，存档 514、523 后排。二线 3 → 3。三线 3 → 3。四线 2 → 3，补 MOD-577。可独立开工储备 5 → 5（576、577 转指定，新增 579、580），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 四线 [#2593](https://github.com/oZlUche/packsoudc/pull/2593) [转场记录](https://github.com/oZlUche/packsoudc/blob/6fbc23dea56a13dc2b10088dcf26f274af9ee370/docs/collaboration/推进/工作中/claude-4/MOD-569-evidence/reveal-finish-seed23.md)。开局质变选择等转场结束或跳过后再开放一次，跳过的点击不得选牌，保留原候选和先选再教的顺序。开关动画均以排版稳定后的出生点视角为准，受纸边限位约束，玩家手动调整后不再强制回中。无头测得关闭动画偏离 237～265 像素，种子 31 安全区内无可点邻居，尚不能断定卡死。请检验线用 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 自由模式种子 31 实际渲染，对比自然结束、跳过和关动画的首击、教程遮挡和第一步。分次给宽高仅为构造风险，真实变窗另存 MOD-579。
- 一线 [#2589](https://github.com/oZlUche/packsoudc/pull/2589) [缩放记录](https://github.com/oZlUche/packsoudc/blob/0581628c209384ccad82d3b04d153dbefcf3f418/docs/collaboration/推进/工作中/claude-1/MOD-568-evidence/a1_zoom_table.md)。73 行与现算法一致。限位优先于鼠标锚点，远端偏移上限在样本中为 166 像素，未误点。保留缩放下限与屏边棋子回中优先。抵达升级走 MOD-576，与开局选牌分开。
- 二线 [#2592](https://github.com/oZlUche/packsoudc/pull/2592) [换乘记录](https://github.com/oZlUche/packsoudc/blob/39774a25d0e86fa6e1a41a18d189af57e8395803/docs/collaboration/推进/工作中/claude-2/MOD-548-evidence/table.md)。三问依次 A、A、C。三档各 40 种子，有标注的换乘未见保护边丢失。自由模式缺槽 32 次虽可走通，也不承诺保护，不补弧。仅在说明标明原有直连与候选捷径不一定记入换乘表。去保护后大型图种子 26 的兜底弧、去保护且断边概率 0.9 时种子 3 的直连与出口弧出现窗口外绕行，按两种对照分别记录。
- 检验 [#2596](https://github.com/oZlUche/packsoudc/pull/2596) [撤离核查](../../reports/testing/2026-12-19-qa-564-extract.md)。进仓清单按实际可带出资格列，摞数与件数分开，估值计入数量和耐久。随身、委托、交易未成交和地面物品分别说明去向。金银可带回但搜刮计分为零，估价和成绩分列。余额不足显示差额，不能把预计零余额当成撤离成功。八组设置状态下未见误复制或丢失，商人组是人为并置，不推断自然可达。仅确定显示口径，保留原结算、归属和经济规则。

本轮为静态复核与派单，未运行游戏。修复暂停，不合开发或整合候选。

<a id="dispatch572"></a>
## 12 月 19 日 · 环图连边开销、抵达选牌与撤离清单

接 #2588。一线 2 → 3，补 MOD-572，存档 514、523 后排。二线 2 → 3，补 MOD-574。三线 3 → 3。四线 1 → 3，依次补 MOD-575、573。可独立开工储备 5 → 5（572～574 转指定，575 直接派发，新增储备 576～578），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 四线 [#2590](https://github.com/oZlUche/packsoudc/pull/2590) [第一轮](https://github.com/oZlUche/packsoudc/blob/7dcf7fb423a3085ec549c2d743c21b76d2156d94/docs/collaboration/推进/工作中/claude-4/MOD-570-evidence/build-cost-round1.md)与[第二轮](https://github.com/oZlUche/packsoudc/blob/7dcf7fb423a3085ec549c2d743c21b76d2156d94/docs/collaboration/推进/工作中/claude-4/MOD-570-evidence/build-cost-round2.md)各测大型图 80 个根种子、273 次尝试。候选连边占构建时间 44.6% 和 44.1%，类型分配约 22%。仅在因覆盖重试的 54 根内，失败尝试占构建时间约 79.1%。本轮派 MOD-575 区分候选枚举与交叉判断成本。提前判定覆盖失败和类型分配耗时分别备为 MOD-577、578。先按原流程完整生成，不能因中途未覆盖就截断，也不能用有后台负载的调试计时承诺发布性能。
- [#2587](https://github.com/oZlUche/packsoudc/pull/2587) [抵达记录](https://github.com/oZlUche/packsoudc/blob/25a6c81490f09eecbabdb029eee26c43ed6c90ab/docs/collaboration/推进/工作中/claude-4/MOD-565-evidence/arrival-order.md)中普通抵达仅开一次事件。关动画时先注入待选再走，事件已打开后才手写本步升级标志。[地图步进](https://github.com/oZlUche/packsoudc/blob/32052fc551aec37135c5f075f4ffaf86076a74be/ui/game/map_screen.gd)在移动前记下待选次数，已有选牌和这一步新升须分开。保留本步新升先选或收起、再开事件的规则，旧窗口不据此强制排队。换屏请求可替换旧显示，不能静默丢掉仍待处理的事件。现有偏差只见于注入，MOD-576 留作自然路线核查，不改过场。
- 一线 [#2580](https://github.com/oZlUche/packsoudc/pull/2580) [八个样例](https://github.com/oZlUche/packsoudc/blob/03b16fec2debff4409583fe7091186a016d1ad2a/docs/collaboration/推进/工作中/claude-1/MOD-564-evidence/a1_extract_table.md)中，撤离面板三枚结晶按一摞标 5，结算 15，破损箭标 5、结算 1。请检验线在原宿主按实例对照显示标价、实际带出与结算价值，补核随身物、委托物、商人物品与金银是否计入各栏。后几类尚为代码观察，不能推断丢件。费用不足时不能把显示的 0 当成功撤离。
- MOD-573 核公共赠物流程。[原测试](https://github.com/oZlUche/packsoudc/blob/32052fc551aec37135c5f075f4ffaf86076a74be/tests/run/test_card_gifts.gd)会替换候选牌，须与自然抽到分列。只用标准出装与已有非角色专属来源。[#2582](https://github.com/oZlUche/packsoudc/pull/2582) 已补全量，[#2375](https://github.com/oZlUche/packsoudc/pull/2375) 为旧卡补记，沿用此前答复。两项巡检共用此记录，发布不代认领，修复仍暂停。

<a id="dispatch567"></a>
## 12 月 19 日 · 地面提醒、环图耗时与地图反馈

接 #2579。一线 2 → 3，补 MOD-568，存档 514、523 后排。二线 2 → 3，补 MOD-567。三线 3 → 3。四线 0 → 3，依次补 MOD-570、569、571。可独立开工储备 5 → 5（567～569 转指定，570、571 直接派发，新增储备 572～574），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

### 检验线 [#2585](https://github.com/oZlUche/packsoudc/pull/2585) 的独立复核

[报告与原始日志](../../reports/testing/2026-12-19-qa-537-ground-walk.md) 使用 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 32052fc55。沿原编号保留，修复线暂停，不派修。

- MOD-554 地面提醒应区分摞数与实际数量。两摞 3+1 按 4 个计，按单价 5 估值为 20。若展示摞数就标清单位，估值不代替卖价。原窗显示 2 件值 10，离开再回时两摞标识和数量都在。勾选后确认离开即表达偏好，保留拒走时也保存的现行处理，选「先收拾」不写入。MOD-564 仍只核撤离清单。
- MOD-553 同终点停走再起，六步约 5.21 秒降至 2.27 秒，两次都扣 6。未跟踪回调身份，人工设全图已访。三线原 MOD-561 继续核真实视口换点，不另派。
- MOD-537 五环精英固定为 3 时两个种子均超时退出 124，默认和只放宽上限均返回。维持上轮建议，MOD-567 独立做只读容量检查。[#2566](https://github.com/oZlUche/packsoudc/pull/2566) 已补全量结果。

### 开发交件答复

- [#2578](https://github.com/oZlUche/packsoudc/pull/2578) [计时表](https://github.com/oZlUche/packsoudc/blob/5d2b5e27595c1c1c111b252e4da1bedc5b0e3531/docs/collaboration/推进/工作中/claude-4/MOD-562-evidence/latency-round1.md)中大型图 80 根共 273 次尝试，首轮通过中位数 107.4 ms，覆盖重试中位数 368.1 ms。5377 试 18 次，两轮约 1.83、1.92 秒。云端调试构建有后台负载，暂不判定发布体验达标或超标。四线 MOD-570 先拆解重建开销，不降低重试上限。
- [#2581](https://github.com/oZlUche/packsoudc/pull/2581) [改区对照](https://github.com/oZlUche/packsoudc/blob/0440e5d59f9709d696511939e49d79d99b59b247/docs/collaboration/推进/工作中/claude-4/MOD-563-evidence/view-cache.md)中 41 号点改区后版本仍为 146，旧视图 1 块，新算 3 块。改区或危险等级应在下一次重画反映，不应依赖平移。请检验线独立走编辑器入口复核，区分无区图与有区图、真实编辑与直接写边。若确认，优先针对区块显示失效，不为重画改变道路语义。含传送校验额外重算尚无显示差异，暂不优化。
- [#2582](https://github.com/oZlUche/packsoudc/pull/2582) [横走表](https://github.com/oZlUche/packsoudc/blob/6c902920293252d0abcce17a2b62bc4919f1eb64/docs/collaboration/推进/工作中/claude-2/MOD-542-evidence/table.md)三问均取 A。预算按上限处理，堵住的余步不挪环，保留下标顺序和高危区防护。当前先铺骨架再铺高危区，未命中不等于应删。仅诊断表记余步，不改图元数据。
- [#2575](https://github.com/oZlUche/packsoudc/pull/2575) [悬停表](https://github.com/oZlUche/packsoudc/blob/9b2d8d868e799b9ed22f4e0b5e8f229726d15990/docs/collaboration/推进/工作中/claude-1/MOD-558-evidence/a1_hover_table.md)中 38 行均相符。普通说明与预览各按原开关，预览没字才回退侵蚀提示。钉住视作当时的快照。MOD-571 核真实猎手的标记和新浮窗。[#2371](https://github.com/oZlUche/packsoudc/pull/2371) 为旧卡补记，沿用原分表与缺测口径。
- [#2584](https://github.com/oZlUche/packsoudc/pull/2584) 正式单标记样例剩 31 可撤、30 已关。保留当前单出口提示。手绘多标记或非出口带标记先列编辑器诊断，不新增阻断。补标时以当前状态为准，不追发历史通知。原测试直接拨点，跨线通知待 MOD-574 核实实际移动信号再定。两项巡检共享记录，发布不代认领，自测不代独立验收。

<a id="dispatch564"></a>
## 12 月 19 日 · 环图最低配额、入口和限时撤离

接 #2574。一线 2 → 3，补 MOD-564，先于存档 514、523。二线和三线各 3 → 3。四线 1 → 3，先补 MOD-566 再接 MOD-565。可独立开工储备 5 → 5（564～566 转指定，新增 567～569），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2566](https://github.com/oZlUche/packsoudc/pull/2566) 的[配额实测](https://github.com/oZlUche/packsoudc/blob/7e77263fd34488ff4c923e4a0b7c7f952c94dbb7/docs/collaboration/推进/工作中/claude-2/MOD-537-evidence/table.md)中，三档各 40 个种子均成图。把五环样例每环精英上下限都改为 3 后，种子 1、2 分别在第 5、4 环只剩两个本来就是精英的候选，两个子进程均在 15 秒被终止。[原循环](https://github.com/oZlUche/packsoudc/blob/32052fc551aec37135c5f075f4ffaf86076a74be/core/map/generators/ring_type_assigner.gd)会把原类型再写一遍，数量不增。正式配置下限为 0，未见正式局触发。
- 三问均选 A。请检验线用隔离且限时的子进程独立复核。若证实，建议补缺排除已是目标类型的点，候选耗尽就退出该轮补缺交验图，不加任意次数上限。保留原边序和优先改终点的规则，改不动留给校验拒图，原因只进诊断明细。MOD-567 只读核各类能否同时满足，不改生成。
- 四线 [#2573](https://github.com/oZlUche/packsoudc/pull/2573) 的[入口对照](https://github.com/oZlUche/packsoudc/blob/cb36f7baf4c56e7c35eb7f03db1128e83a4236ab/docs/collaboration/推进/工作中/claude-4/MOD-555-evidence/entry-selection.md)按 entry_ids 判断可选。手改成战斗类型时有敌人，选点不自动开战。保留当前加载和撤销入口时改为 battle 的行为，不猜旧类型、不强制重写。路线指向非入口可列编辑器诊断建议，不新增阻断。
- [#2576](https://github.com/oZlUche/packsoudc/pull/2576) 的[撤离实测](https://github.com/oZlUche/packsoudc/blob/f88e06b9846717c5fc55a752decaa2aee9ce1f15/docs/collaboration/推进/工作中/claude-4/MOD-556-evidence/exit-arrival-budget.md)中，排除沿途事件且余额为 0 时，共用出口只有限时免费点付得起。原样回放 43 条最少行动点路线中 14 条被战斗拦下，不能推断全图无解或收费意图。保留费用 50 和剩余不超过门槛即关闭的规则，剩 31 可用、30 已关。允许走到已关节点且照扣行动点，撤离资格另判。先由 MOD-566 核图标和提示，暂不改移动预览。
- 一线 MOD-564 接 [#2572](https://github.com/oZlUche/packsoudc/pull/2572) 的堆叠计数问题，核撤离面板与实物。发布不代认领，快速层以各分支补记为准。两项巡检共用此记录，修复线仍暂停，不增线。

<a id="dispatch559"></a>
## 12 月 19 日 · 连走时序与大型环图重试

接 #2568。一线 3 → 3，二线 3 → 3。三线 0 → 3，依次补 MOD-561、559、560。四线 1 → 3，补 MOD-562、563。可独立开工储备 4 → 5（559、560 转指定，新增 564～566），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- [三线续单留言](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7867066700) 沿用原线程。先接 561，再接 559、560。三卡各自从固定提交取件，发布不代认领。上批快速层待补。
- [#2572](https://github.com/oZlUche/packsoudc/pull/2572) 地面提醒按实例计件、按定义单价合计，堆叠样例显示 2 件约 10，逐个计算为 4 个约 20。目标不可达时勾选后确认仍可能保存偏好。请检验线用原游戏分别核对数量口径与拒走后的设置，区分估价和实物损失。同帧重开改名只见于代码调用，不派修。
- 三线 [#2570](https://github.com/oZlUche/packsoudc/pull/2570) 的[时间表](https://github.com/oZlUche/packsoudc/blob/41e95ca835c032c772fef92dda0611d57fda749f/docs/collaboration/推进/工作中/claude-3/MOD-553-evidence/table.md)中，正常四步约 4.7 秒，停走后立即重新起步约 1.6 秒，两组均走四步、扣四点。[工具](https://github.com/oZlUche/packsoudc/blob/41e95ca835c032c772fef92dda0611d57fda749f/tools/mod_553_walk_interruption.gd) 直接停止后再调 walk_to，目标仍是原终点。旧回调可推进新队列，尚不能断定鼠标重选不同终点也会触发。MOD-561 走视口输入，检验线可独立复核旧回调到期时的落地状态，暂不派修。
- [#2569](https://github.com/oZlUche/packsoudc/pull/2569) 保留邻点直达和连走选路时每条边至少按 1 点计算的现行行为。路径估算与实际扣费分列，不承诺最省行动点。[#2565](https://github.com/oZlUche/packsoudc/pull/2565) 的到过地点、事件首访和探索分别记账，挂起时已扣时，完成进点才登记探索，取消不推断已回退。退出残留随基线对照保留。
- 四线 [#2564](https://github.com/oZlUche/packsoudc/pull/2564) 的[逐根对照](https://github.com/oZlUche/packsoudc/blob/07e5a290afbfd80fdde836eaa2f3f2449832bfa2/docs/collaboration/推进/工作中/claude-4/MOD-546-evidence/haven-retries.md)核清 [#2543](https://github.com/oZlUche/packsoudc/pull/2543) 的 188 次覆盖拒绝。大型图 80 根全部成功，26 根一次通过，54 根重试后通过，合计 273 次尝试。5377 共试 18 次。上限改为 8 的副本有 5 根耗尽，保留 32 次上限和原布点顺序。MOD-562 量实际时长后再评估开销。
- [#2571](https://github.com/oZlUche/packsoudc/pull/2571) 手绘图缺 ring_slots 或 ring 时，诊断统一标明布局不完整，保留原各规则实际返回，不能据此断定长度合法。缺跨弧上限时分别列宿主默认 0 和配置 3，不自动替换。校验后传送边的顺序和版本变化保留证据，不手动回写版本。MOD-563 核实显示影响。章节原图无传送，缺 order 未实跑。
- [#1971](https://github.com/oZlUche/packsoudc/pull/1971)、[#2363](https://github.com/oZlUche/packsoudc/pull/2363) 是旧卡补测，前者基线告警导致退出 1，后者退出 0，沿用原答复。以上均为开发交件与静态核对，未代独立验收。两项巡检共享本次发布，原修复线暂停，不增线。

<a id="dispatch552"></a>
## 12 月 19 日 · 共用出口、路线保底与编辑器入口

接 #2559。一线 2 → 3，补 MOD-558，先于存档 514、523。二线 2 → 3，补 MOD-557。三线 0 → 3，补 MOD-552、553、554。四线 1 → 3，补 MOD-555、556。可独立开工储备 4 → 4（552、553 转指定，新增 559、560），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2558](https://github.com/oZlUche/packsoudc/pull/2558) 全量 474 套件、63510 项通过。正常单步在提交时重新取价。回调注入删边或负费用时，二次拒绝不扣费、不移动，但原点实物已暂存，未证明正式监听会触发。保留 MOD-559、560 为未分配核查。按 [#2567](https://github.com/oZlUche/packsoudc/pull/2567) 接续。
- 二线 [#2553](https://github.com/oZlUche/packsoudc/pull/2553) 已补全量，473 套件、63445 项通过，三问沿用[上轮答复](#dispatch545)。[#2566](https://github.com/oZlUche/packsoudc/pull/2566) 已领 MOD-537。编辑器门点核查只用独立副本，不与四线改写共享文件。
- 三线 [#2561](https://github.com/oZlUche/packsoudc/pull/2561) [对照表](https://github.com/oZlUche/packsoudc/blob/e6d86229cd6c1f05c5ba606a2308fd647e5494c6/docs/collaboration/推进/工作中/claude-3/MOD-545-evidence/table.md) 取 200 张生成图、600 对相邻路线。214 对缺共用标注，全都仍有共同可达出口。表中步数分布涵盖全部路线对，不据此推断缺标子集的费用或按时撤离率。MOD-556 从固定宿主另核到达时限和余额，不收紧出图规则。
- [#2562](https://github.com/oZlUche/packsoudc/pull/2562) [保底表](https://github.com/oZlUche/packsoudc/blob/1deded0e8b56c439e3e3908e1bc8c5440c320480/docs/collaboration/推进/工作中/claude-3/MOD-547-evidence/table.md) 取首个派生种子各试一次，15 次未建成、862 次通过、123 次被拒。985 张建成图未见搜索路线保底失守，3075 次保底判断对照一致。18 条终图分母为零，不能当作有有效样本的达标。扩大分母触发失守仅在构造序列复现，不外推其他章节。
- [#2557](https://github.com/oZlUche/packsoudc/pull/2557) 删入口再补回同号，旧路线可以指向非入口。先由 MOD-555 分开核对实际选点和标注，不自动清路线或加阻断。三线接 [#2565](https://github.com/oZlUche/packsoudc/pull/2565) 后做预览、连走中断和地面提醒，均在隔离场景验证。
- 四线 [#2555](https://github.com/oZlUche/packsoudc/pull/2555) 的实图中，缺直接内边的区外点仍可沿道路到核心。暂不试第二近点，不放宽偏移。借道按原方法记录返回值，另列本点有无直接内边和是否可达，借道样例仅见于构造图。
- [#2560](https://github.com/oZlUche/packsoudc/pull/2560) 章节种子 5353 在副本撤保护后有 8 条同环边去留改变。保留现有保护标记和生长树记录，避免改变随机序列。共锚强制留口仅见于构造图，沿用原门数和连通校验，不放宽限制。首点后不加必连一步的前置条件。[#2564](https://github.com/oZlUche/packsoudc/pull/2564) 继续按根种子核大型图重试。
- [#1968](https://github.com/oZlUche/packsoudc/pull/1968)、[#2392](https://github.com/oZlUche/packsoudc/pull/2392) 是旧卡补测。前者断言通过但基线警告与子窗口错误导致退出 1，后者退出 0，原答复与当前派单不变。以上为开发反馈和静态核对，未替代独立验收。两项巡检共用此次发布，不增线，不代合并开发候选。

<a id="dispatch545"></a>
## 12 月 19 日 · 大型环图重试、成图份额与实际通路

接 #2550。一线 2 → 3，补 MOD-549，先于存档 514、523。二线 2 → 3，补 MOD-548。三线 0 → 3，补 MOD-545、547、551。四线 1 → 3，补 MOD-546、550。可独立开工储备 3 → 4（545 转指定，新增 552、553），预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 四线 [#2543](https://github.com/oZlUche/packsoudc/pull/2543) 的 large 档有 80 个根种子、273 次类型分配，其中 188 次因覆盖拒绝（68.9%）。不能据此计算最终失败率。高分点常被本环休息配额挡住，先由 MOD-546 按根种子查出图代价。暂保留记分方向、同分取小编号、现有配额、休息点位置和相邻修正。单向偏差和相邻改型破坏覆盖仅见于构造对照。[#2552](https://github.com/oZlUche/packsoudc/pull/2552) 只剩一个空位时留给尾段，允许合流共用尽头，仍须过原校验。等长沿用原顺序。
- 二线 [#2546](https://github.com/oZlUche/packsoudc/pull/2546) 全量 473 套件、63436 项通过。[#2553](https://github.com/oZlUche/packsoudc/pull/2553) 三问均取 A。缺目标槽位时跳过这次换乘，已有直连只补保护也计成功，合流算完成但不伪造边或补写 pivot_links。诊断区分上述情况，实际能否通行交 MOD-548。
- 三线 [#2549](https://github.com/oZlUche/packsoudc/pull/2549) 保留尽力校准，残差不新增拒图条件。[#2551](https://github.com/oZlUche/packsoudc/pull/2551) 在 985 张图中接回 28 条边，这一步未见入口可达范围缩小，单向反例单列。[#2554](https://github.com/oZlUche/packsoudc/pull/2554) 初配 16202 点中后续改型 1953 点，不能由改型数推断保底失守。MOD-547 按每个阶段的有效分母核算。全零权重越界仍属静态风险。
- 一线 [#2548](https://github.com/oZlUche/packsoudc/pull/2548) 六组配置共 281 个落子环对照一致，全量 474 套件、63488 项通过。按 [#2558](https://github.com/oZlUche/packsoudc/pull/2558) 认领记录修正 MOD-543 卡片自指，承接 536。通用移动先于存档。[#2541](https://github.com/oZlUche/packsoudc/pull/2541) 对不可达的诊断与正式配置分列。
- [#2556](https://github.com/oZlUche/packsoudc/pull/2556) 在正式地图未发现精英宝箱漏发，强行指定首轮收获的样例单列，不派修。开发交件仍待各线补齐测试证据，不等同独立验收。两项巡检共用本次发布，不另增线，不合开发候选。

<a id="dispatch541"></a>
## 12 月 19 日 · 路线组成、实际横走与撤离点

接 #2544。一线 2 → 3，补 MOD-543，先于存档卡 514、523。二线 2 → 3，补 MOD-542。三线 1 → 3，补 MOD-541、544。四线 3 → 3。独立储备 4 → 3（541、542 转指定，新增 545），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2542](https://github.com/oZlUche/packsoudc/pull/2542) 已交，474 套件、63644 项通过。补位与终点复查共用提示，沿用现有阶段与层号分列，不改生成逻辑。
- 三线 [#2545](https://github.com/oZlUche/packsoudc/pull/2545) 已交，快速层待补。[证据表](https://github.com/oZlUche/packsoudc/blob/29226de967bd774f1d53324d4c83b6560d3533ea/docs/collaboration/推进/工作中/claude-3/MOD-535-evidence/table.md) 以 4～8 环各 200 个种子为准，合计 1,000 次尝试、985 次建图成功。通过校验但至少一对相邻路线没有共用撤离点的有 121＋152＋130＋163＋151＝717 张。5 环种子 4 是一例。种子 30 只有一个出口，因数量不足被拒。共用偏好与撤离带最低数量分列，保留现有出图条件，不新增逐对硬约束。整图补给覆盖不能推断沿路向前也有补给。单向路未覆盖。PR 简介的“各 1000 张”请随快速层结果一起更正。
- 二线 [#2537](https://github.com/oZlUche/packsoudc/pull/2537) 已补 473 套件、63451 项通过，三问沿用[上轮答复](#dispatch533)。[#2546](https://github.com/oZlUche/packsoudc/pull/2546) 预设图先按现行行为分别记录载入和校验，空图可解析但公共校验不通过。截断文本两条日志归同一次解析失败。直接覆盖途中写失败仅为代码风险，未复现。当前三项均按 A 保留基线，暂不改解析和覆盖策略，存档类最后处理。
- 四线 [#2359](https://github.com/oZlUche/packsoudc/pull/2359) 已补快速层，通用闲话保留最近十句与各自历史。上轮作废区保护边对应四线 MOD-540，原归属不变。一线 543 追查单步重报，三线 544 追查编辑器同号引用，均为隔离核查。三线已领 [#2549](https://github.com/oZlUche/packsoudc/pull/2549)，按 534、541、544 接续。545 仅作未分配储备。
- 各线仍按原顺序逐张认领。一线接线。两项巡检共享发布记录，不重复增线。以上是开发交件和静态核对，未作独立验收，修复线继续暂停。

<a id="dispatch533"></a>
## 12 月 19 日 · 环图初排与最终通行

接 #2535。一线 2 → 3，补 MOD-536，先于存档卡 514、523。二线 2 → 3，补 MOD-537。三线 0 → 3，补 MOD-535、533、534。四线 0 → 3，补 MOD-538、539、540。独立储备 4 → 4（533、534 转指定，新增 541、542），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

[三线续排请求](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7865359400) 里的成图对照独立为 [MOD-535](发布/模块化核查与分批改造.md#m535)，先领这张，后接 533、534。各线按卡内提交独立取件，一线接线。首推认领后才算在做。两项巡检共用本次发布，不重复增线。

- 一线 [#2534](https://github.com/oZlUche/packsoudc/pull/2534) 的 15 组对照一致，但路价变化后旧意图仍按旧价扣。正式路径先核上层是否重取报价，区分解析、提交和挂起，传送另列。没有实局复现前不改扣费规则。[#2542](https://github.com/oZlUche/packsoudc/pull/2542) 已认领。
- 二线 [#2523](https://github.com/oZlUche/packsoudc/pull/2523) 已补全量 470 套件、63229 项通过。版本、空门与编号复用沿用[上轮答复](#dispatch526)，保留旧路线指向新点的样本。[#2537](https://github.com/oZlUche/packsoudc/pull/2537) 的三问按现行结果留基线。核查明细单列自环、有效入口为零、可达集合里的悬空编号，分别与 B、C、B 比较口径对应。无有效起点时不拿连带的不可达数推断断路，不静默过滤原输出。无需改宿主，原单补全量结果。
- 三线 [#2536](https://github.com/oZlUche/packsoudc/pull/2536)、[#2538](https://github.com/oZlUche/packsoudc/pull/2538)、[#2540](https://github.com/oZlUche/packsoudc/pull/2540) 已交，快速层待补。整片断开以最终拒图为准。作废片的保护边去留由四线 MOD-540 核对。区外门只见于构造图，正常生成需另列路线点被吸收后变搜索点的例子。保留既有证据，不改精英或搜索规则。
- 四线 [#2518](https://github.com/oZlUche/packsoudc/pull/2518)、[#2527](https://github.com/oZlUche/packsoudc/pull/2527) 已补失效交叉与区内不可达的明细。[#2533](https://github.com/oZlUche/packsoudc/pull/2533) 维持整图重试，入口不足单列，单入口不加撤离间距。[#2539](https://github.com/oZlUche/packsoudc/pull/2539) 维持现有整步找锚、首环处理和浮点算法，半步及整数边界只作对照。[#2541](https://github.com/oZlUche/packsoudc/pull/2541) 区分未选和到不了。单向图分别看正反距离和较短可达值，目标未满但达到下限只作提示，保留现有校验和重试。加严配置下的现象分列，不能推为正式章节故障。四线接 [#2543](https://github.com/oZlUche/packsoudc/pull/2543)。

以上记录开发交件和问题判读，不追加返修或视作独立验收。修复线按 [#2528](https://github.com/oZlUche/packsoudc/pull/2528) 继续暂停。

<a id="dispatch526"></a>
## 12 月 19 日 · 格阵选点与环图通行

接 #2525、#2531。一线 2 → 3，补 MOD-529，排在存档卡 514、523 前。二线 3 → 3。三线 0 → 3，补 MOD-526、528、530。四线 1 → 3，补 MOD-531、532。独立储备 4 → 4（526、528 转指定，新增 533、534），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

三线[第六十九批续排](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7864957155)已接，先领 MOD-526。各卡从标注的 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 提交独立起步，次序不构成代码依赖。一线接线。存档类最后处理，优先顺序见[最新安排](#save-priority)。沿用现有线程，无新增报到或预留。

- 一线 [#2524](https://github.com/oZlUche/packsoudc/pull/2524) 自测 9 场 81 件次，34 免、47 扣，与独立推算一致。同点同步的重复战斗沿用现行掷骰输入，未核真实参战名单，不增战斗序号。[#2534](https://github.com/oZlUche/packsoudc/pull/2534) 只核单次移动提交。
- 二线 [#2523](https://github.com/oZlUche/packsoudc/pull/2523) 已推实现与证据，简报中的 FULL_RESULT 待补。删不存在的边暂按 A 记录现有版本变化。空门区与重复成员保留原始证据，按 B 的思路在核查结果提示空门，不静默去重。编号复用先按 C 检查旧路线残留引用，区分纯构造和真实编辑器可达。三项只作对照，暂不改版本策略、编号分配或宿主。原单补齐后按表领下一张。
- 三线 [#2530](https://github.com/oZlUche/packsoudc/pull/2530)、[#2532](https://github.com/oZlUche/packsoudc/pull/2532) 先区分生成中途与最终成图。共用撤离点缺位要核最终校验能否拦下，休整点被改型要核最终步数覆盖。手搭图现象先作线索，不修改出图门槛。[#2526](https://github.com/oZlUche/packsoudc/pull/2526) 报告丢提示归存档类，保留证据，不追加范围。
- 四线 [#2518](https://github.com/oZlUche/packsoudc/pull/2518) 的旧交叉对可能多拆一条边，320 张正式样本未自然触发。判读时剔除已失效的交叉对，拆边两端与入口至核心分别核，残余交叉记入明细，暂不新增拒图条件。[#2527](https://github.com/oZlUche/packsoudc/pull/2527) 保持每区抽取次数、首口和并列取小号。不可达单列，不能据大距离判为分布更好。[#2498](https://github.com/oZlUche/packsoudc/pull/2498)、[#2501](https://github.com/oZlUche/packsoudc/pull/2501) 已补快速层，保留键序与重试耗数。
- 三线本批与四线 MOD-510、516 的快速层结果在原 PR 补记。以上为开发反馈和判读口径，未放行开发候选。修复线依 [#2528](https://github.com/oZlUche/packsoudc/pull/2528) 继续暂停。

<a id="dispatch519"></a>
## 12 月 19 日 · 存档对账与环图路线

接 #2517。一线 2 → 3，补 MOD-523。二线 2 → 3，补 MOD-524。三线 0 → 3，补 MOD-519、520、521。四线 2 → 3，补 MOD-522。独立储备 4 → 4（519～522 转指定，新增 525～528），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

三线[续排请求](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7864574014)已接，先领 MOD-519。四线按卡取件，一次一单，由一线接线。沿用已有四个开发线程，不另增线。

- 一线 [#2516](https://github.com/oZlUche/packsoudc/pull/2516) 实表对照未见偏差，维持合计后取整。二线 [#2514](https://github.com/oZlUche/packsoudc/pull/2514) 正式终局只入账一次，构造重复调用另记，不改结算。[#2524](https://github.com/oZlUche/packsoudc/pull/2524)、[#2523](https://github.com/oZlUche/packsoudc/pull/2523) 分别为两线新认领。
- 三线 [#2519](https://github.com/oZlUche/packsoudc/pull/2519) 权重总量与相对比例分开核。[#2520](https://github.com/oZlUche/packsoudc/pull/2520) 首轮指定与保底、[#2521](https://github.com/oZlUche/packsoudc/pull/2521) 两档均失败时的报告归属交检验线核正式可达性。四线 [#2510](https://github.com/oZlUche/packsoudc/pull/2510) 已补测，[#2518](https://github.com/oZlUche/packsoudc/pull/2518) 已领。
- 检验线 [#2522](https://github.com/oZlUche/packsoudc/pull/2522) 复现异常局档回存破坏可用备份，现按[存档类最低优先级](#save-priority)排期。[#2496](https://github.com/oZlUche/packsoudc/pull/2496) 已通过同头独立复测并合回 `collab/mod-10-settle-r1`（[32052fc55](https://github.com/oZlUche/packsoudc/commit/32052fc551aec37135c5f075f4ffaf86076a74be)），未进入 main。见[检验交接](../qa/未解决区/QA-Entrust-Coverage.md#main519)。以上开发交件不代表验收通过。

<a id="dispatch510"></a>
## 12 月 19 日 · 局档兼容、搜索收获与环图生成

接 #2508。一线 2 → 3，补 MOD-514。二线 2 → 3，补 MOD-513。三线 0 → 3，补 MOD-511、515、517。四线 0 → 3，补 MOD-510、516、518。原储备登记 4 张，去重后可用 3 → 4（510、511、513 转指定，512 撤下，新增 519～522）。已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

一线 [#2507](https://github.com/oZlUche/packsoudc/pull/2507) 已交。缺键加值与默认基线差异先保留为构造用例，正式增益未发现使用缺键暴击或急速。[#2516](https://github.com/oZlUche/packsoudc/pull/2516) 已推代码。二线 [#2505](https://github.com/oZlUche/packsoudc/pull/2505) 已补全量，非法构件沿前单核最终写出。[#2514](https://github.com/oZlUche/packsoudc/pull/2514) 已有战败记录，全量待回填，余量应含 500、506。战败代价暂按开战取值，保留内容覆盖的现状，终局重复信号先核正式路径。

三线[续排请求](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7864220699)对应 [#2509](https://github.com/oZlUche/packsoudc/pull/2509)、[#2511](https://github.com/oZlUche/packsoudc/pull/2511)、[#2512](https://github.com/oZlUche/packsoudc/pull/2512)。读档空值与校验改变移动方式交检验。扩散的七处调用均从等距零起步，不为不等初值改算法。四线[续排请求](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7864317364)对应 [#2510](https://github.com/oZlUche/packsoudc/pull/2510)、[#2513](https://github.com/oZlUche/packsoudc/pull/2513)、[#2515](https://github.com/oZlUche/packsoudc/pull/2515)。成图应满足禁邻和配额，暂不指定重抽或换端策略。形状预检先区分漏诊和出图错误，规模重叠先核实表。保持现有存档格式、种子序列和显式撤离间距。各卡快速层仍在原 PR 补记。[#2338](https://github.com/oZlUche/packsoudc/pull/2338) 将构造报错移出套件，专项 36 项通过，等重跑结果。

MOD-512 与已交 MOD-280 [#2207](https://github.com/oZlUche/packsoudc/pull/2207) 重复，撤下且不再领用。516 仅核生成期选择、保留与删边。四线按各卡固定版本独立取件，候选未合入。[检验交接](../qa/未解决区/QA-Entrust-Coverage.md#main510)与本节供两项巡检共用。

<a id="dispatch501"></a>
## 12 月 19 日 · 地图通行与生成约束

接 #2495。一线 1 → 3，补 MOD-501、505。二线 2 → 3，补 MOD-506。三线 0 → 3，补 MOD-502、507、508。四线 0 → 3，补 MOD-503、504、509。独立储备 4 → 4（501～504 转指定，新增 510～513），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

一线 [#2486](https://github.com/oZlUche/packsoudc/pull/2486)、[#2499](https://github.com/oZlUche/packsoudc/pull/2499) 已交，[#2507](https://github.com/oZlUche/packsoudc/pull/2507) 已推 485 代码，待补交件记录。估值折扣、零加成省键及百分点精度按当前实现记对照，未核实的战斗效果不据此调参。二线 [#2490](https://github.com/oZlUche/packsoudc/pull/2490) 已交，[#2505](https://github.com/oZlUche/packsoudc/pull/2505) 已有构件记录，待补全量结果。后续仍有 486、500。目录枚举沿用现序，重复映射和类型不符在内容检查中单列，暂不改排序或预览格式。非法构件能进入临时登记表需核最终写出。

三线 [续排留言](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7863729959) 接 [#2497](https://github.com/oZlUche/packsoudc/pull/2497)、[#2500](https://github.com/oZlUche/packsoudc/pull/2500)、[#2502](https://github.com/oZlUche/packsoudc/pull/2502)。先查错误铺子编号和托付无空位的实局后果。单行按可走方向核，平行路暂维持现有顺序，零费不另造扣时记录。四线 [续排留言](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7863826527) 接 [#2498](https://github.com/oZlUche/packsoudc/pull/2498)、[#2501](https://github.com/oZlUche/packsoudc/pull/2501)、[#2504](https://github.com/oZlUche/packsoudc/pull/2504)。保留抽签耗数、键序与重试兼容，统计分开记失败轮数和规则条数。预算可达却少配与配置本身不可达分开核，暂不调整生成算法。候选交件与快速层结果分列，缺项在原 PR 补，不叠入宿主。

[检验回交和修复合并](../qa/未解决区/QA-Entrust-Coverage.md#main501) 已记录。仅修复回原目标，开发与阶段整合未放行。两项巡检共用本节，DEV-20261217-R65 已用，未新增线程。

<a id="dispatch494"></a>
## 12 月 19 日 · 事件门槛、地图通行与生成校验

接 #2487。一线 3 → 3。二线 2 → 3，补 MOD-500。三线 0 → 3，补 MOD-494、495、497。四线 0 → 3，补 MOD-496、498、499。独立储备 3 → 4（494～496 转指定，新增 501～504），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 二线 [#2477](https://github.com/oZlUche/packsoudc/pull/2477)，受伤前同步派发仍独立成根，root_of 保留原记录。父链缺格就停并在诊断里标 missing，无元数据标 no_meta，不按同刻猜父或补名字。[#2490](https://github.com/oZlUche/packsoudc/pull/2490) 同名源文件与 .remap 的重复先在内容检查中报告，待导出实包复现后再评估枚举去重。保留后缀大小写与原排序，仅在检查中列出类型不符的文件，不改变运行时返回值。
- 三线接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)。[#2488](https://github.com/oZlUche/packsoudc/pull/2488) 条件失败须阻止选择，说明为空应给通用拒绝提示。[#2491](https://github.com/oZlUche/packsoudc/pull/2491) 独一物品资格应与发放预查对齐，缺来源不作确认未持有。两项先交[检验线核实](../qa/未解决区/QA-Entrust-Coverage.md#main494)。[#2493](https://github.com/oZlUche/packsoudc/pull/2493) 按未锁定的可用实例计，堆数不能代替双件需求。缺配方保留退路，配置检查单列未找到配方。
- 四线接 [#1916](https://github.com/oZlUche/packsoudc/pull/1916)。[#2489](https://github.com/oZlUche/packsoudc/pull/2489)、[#2494](https://github.com/oZlUche/packsoudc/pull/2494) 珍宝及额外奖励均要求规范整数档位键，非规范或折算后重复的键由导入检查报错，不自行选一个权重。珍宝空档维持升序找首个可用档，诊断区分无档、全空与改取，不增加抽选。额外奖励未配置时照常跳过，配置后无池须可定位，汇总时按规则和节点类型合并并保留次数。材料白名单不解除包与贵金属排除，应提示无效条目。
- [#2492](https://github.com/oZlUche/packsoudc/pull/2492) 保留持有物专用加成每次施加后的上下限与原顺序，负幸运可降低掉率，负难度不扣。倍率作用后概率仍限于 0～1。不改变平衡或接线。本轮均为通用核查，原开发候选不代合并，快速层补记不作独立验收。

<a id="dispatch487"></a>
## 12 月 19 日 · 事件资格、掉落与局终计分

接 #2478。一线 2 → 3，补 MOD-493。二线 3 → 3。三线 0 → 3，补 MOD-487、488、489。四线 0 → 3，补 MOD-490、491、492。独立储备 2 → 3（487、488 转指定，新增 494～496），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2476](https://github.com/oZlUche/packsoudc/pull/2476)，维持两种放置的原有差别。并集内沿原朝向与格序，向外伸时先覆盖被压件，不统一改成最左上。首件决定朝向，等价解可按占格另列，不能改变真实试放次序。
- 三线接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)。[#2479](https://github.com/oZlUche/packsoudc/pull/2479) 连乘按每步定点取整，反向层按逐步结果倒数。零分母保留当前回退，调用处另列诊断，不改精度。[#2482](https://github.com/oZlUche/packsoudc/pull/2482) 负上限沿用不封顶，反向有限区间属配置问题，段位未接时仍拒绝。[#2483](https://github.com/oZlUche/packsoudc/pull/2483) 认标签时可合并来源，认地图编号时只看地图。说明若有本局定义宜先取该名称，缺资源不能改变资格。
- 四线接 [#1916](https://github.com/oZlUche/packsoudc/pull/1916)。[#2475](https://github.com/oZlUche/packsoudc/pull/2475)，缺键时保留速度与两项暴击的默认基础，显式零必须保留。乘算合法性在导入侧把关，不给 apply_to 增加静默丢弃。[#2480](https://github.com/oZlUche/packsoudc/pull/2480) 同计数换盘无需伪造变更，界面换盘时主动读取。未知套装保留计数便于诊断，不激活。
- [#2481](https://github.com/oZlUche/packsoudc/pull/2481) 共享定义元素只读，需改时由调用方复制。每次构建用新上下文，保留合法累加，不在效果层全局去重。空槽容错，非法定义在配置核查中提示。[#2485](https://github.com/oZlUche/packsoudc/pull/2485) 包不计套装件数，仍有自身掉落效果。两个来源各施加一次。正式读数应在 end_batch 后取，批中暂态不作结算依据。
- [[#2484](https://github.com/oZlUche/packsoudc/pull/2484) 复核及修复边界](../qa/未解决区/QA-Entrust-Coverage.md#main487)。本轮核查保留各自草稿，快速层补记与独立验收分开。

<a id="dispatch478"></a>
## 12 月 19 日 · 属性、事件条件、套装与战败结算

接 #2465。一线 1 → 3，补 MOD-478、485。二线 2 → 3，补 MOD-486。三线 0 → 3，补 MOD-479、480、481。四线 0 → 3，补 MOD-482、483、484。独立储备 2 → 2（478、479 转指定，新增 487、488），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2457](https://github.com/oZlUche/packsoudc/pull/2457)，空状态编号正反均应拒绝，取反描述也应指明缺配置。非正门槛沿用至少一层。所有消耗先检查再付款，前项短路时后项记作未检查。缺对手只记边界。[#2467](https://github.com/oZlUche/packsoudc/pull/2467) 以现行物理格挡为准，附魔火伤的直接途径受庇护、不吃格挡。接线时可一并校正文注，保持件属性、普攻先后和数值不变。
- 二线 [#2463](https://github.com/oZlUche/packsoudc/pull/2463)，三问均取 A。批量优先，混填只记内容诊断。保底使实扣为零时不发事件。对本次快照只扫一遍，触发补入的状态留到下次，避免循环。
- 三线接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)。[#2466](https://github.com/oZlUche/packsoudc/pull/2466) 显式 false 与旧档缺字段分开，非普通法杖不得仅凭历史标记加次。先验证真实跨局，不自动迁档。[#2468](https://github.com/oZlUche/packsoudc/pull/2468) 实表 33 条未见碰撞，空配方和重复键列导入诊断，维持现有匹配顺序。[#2469](https://github.com/oZlUche/packsoudc/pull/2469) 区分同档重装和跨档重用，孤立根用 has_exact 查，不自动解锁。
- 四线 [#2464](https://github.com/oZlUche/packsoudc/pull/2464)，换宽按坐标保留界内阻塞格，成长失败回看多加的八行，仅保留成功所需行。覆盖尺寸两轴均正才生效，先核实正式入口。[#2470](https://github.com/oZlUche/packsoudc/pull/2470) 无耐久哨兵与可磨损件的实际负次数分开。单图完好态应退回基础图，缺图另记，不把路径推演当渲染证据。[#2471](https://github.com/oZlUche/packsoudc/pull/2471) 按真实轮廓、材质和落位判断，缺库记未知。合成反例不能推出实表普遍拒绝。
- [检验原单与取件纠偏](../qa/未解决区/QA-Entrust-Coverage.md#main478)。核查交件仍为候选，快速层和自测不替代独立验收。

<a id="dispatch471"></a>
## 12 月 19 日 · 物品、规则估算与构件预览

接 #2456。一线 2 → 3，补 MOD-474。二线 2 → 3，补 MOD-475。三线 0 → 3，补 MOD-471、472、473。四线认领 MOD-466 后 1 → 3，补 MOD-476、477。独立储备 3 → 2（471～473 转指定，新增 478、479），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2449](https://github.com/oZlUche/packsoudc/pull/2449) 按现行符号记账，基值 0 时比例项为正，不能据目标是对手就推断扣减，也不靠多扣 1 模拟纯比例扣减。若现有配置明确要求纯比例扣减，交检验线列实例。已交的独立 `core/battle/mod_441/` 保留，不挪件，不放宽后卡写入范围。[#2457](https://github.com/oZlUche/packsoudc/pull/2457) 已认领。
- 二线 [#2454](https://github.com/oZlUche/packsoudc/pull/2454) 的实表读取一致。非文字、空白及重复表头应明确定位，不能静默覆盖。缺坐标按同行顺序核对，注音与正文分开，非法布尔、数值及超界转换应明确报错，先请检验线复现。原卡保持只读。[#2463](https://github.com/oZlUche/packsoudc/pull/2463) 已认领。
- 三线接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)。[#2452](https://github.com/oZlUche/packsoudc/pull/2452) 两次独立启动、同档重读下一号均为 51，退出码均为 0，工具退出资源提示仍保留。[#2458](https://github.com/oZlUche/packsoudc/pull/2458) 同盘放回前归属已恢复与先清零再放分别记，读档临时序号不当新操作。[#2459](https://github.com/oZlUche/packsoudc/pull/2459) 重复禁用发信不等于格数改变。[#2460](https://github.com/oZlUche/packsoudc/pull/2460) 准入回调可能多次调用，须只读，恢复后依赖回调的容器先重新绑定再对外开放。
- 四线 [#2461](https://github.com/oZlUche/packsoudc/pull/2461) 保持整包失败放回原处，散件退回来源可自动找位，核归属唯一和数量守恒，不承诺原格。[#2464](https://github.com/oZlUche/packsoudc/pull/2464) 已认领。各卡快速层未完的在原 PR 补记。
- [#2462](https://github.com/oZlUche/packsoudc/pull/2462) 已独立验收，[#2433](https://github.com/oZlUche/packsoudc/pull/2433) 和 [#2434](https://github.com/oZlUche/packsoudc/pull/2434) 依次合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 原分支。[合并记录与两项 P2 裁定](../qa/未解决区/QA-Entrust-Coverage.md#main471)。本轮只核证据、差异、基线及发布表，未另跑游戏，未放行阶段整合。

<a id="dispatch463"></a>
## 12 月 19 日 · 通用容器、物品与资产读取

接 #2447。一线 2 → 3，补 MOD-469。二线 2 → 3，补 MOD-470。三线 0 → 3，补 MOD-463、465、467。四线 0 → 3，补 MOD-464、466、468。独立储备 3 → 3（463～465 转指定，新增 471～473），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2437](https://github.com/oZlUche/packsoudc/pull/2437) 按施加当步的规则筛选，保留修饰顺序，固定 UID 与种子再比换位。重建实例导致 UID 改变须另列。[#2449](https://github.com/oZlUche/packsoudc/pull/2449) 待交件记录。
- 二线 [#2432](https://github.com/oZlUche/packsoudc/pull/2432) 本卡三问按 A、A、A 保留实测行为。非正层数补成一层，缺状态编译跳过，护甲全吸收仍算未取消的命中。缺字段与查无定义分列，不在核查卡改导入。[#2454](https://github.com/oZlUche/packsoudc/pull/2454) 已认领。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 续单。[#2448](https://github.com/oZlUche/packsoudc/pull/2448) 区分缺属性回退、只有乘算与显式零，面板不能代替实扣，零价减半先记现状。[#2451](https://github.com/oZlUche/packsoudc/pull/2451) 源端回滚仍可能发信，按真实归属核结果，保留目标先通知。[#2452](https://github.com/oZlUche/packsoudc/pull/2452) 已交，独立进程未测，请在原分支补两次独立启动与同档重读的下一号、命令和退出码，不能只在进程内还原计数。跳过旧号尚不能证明同档碰撞，不改号也不阻挡独立后续卡。
- 四线 [#2444](https://github.com/oZlUche/packsoudc/pull/2444) 暂不改成单调登记号，先核实同刻重号对实战的影响。[#2450](https://github.com/oZlUche/packsoudc/pull/2450) 保留次数耗尽后的排程与跳过记录，不做停排优化。[#2453](https://github.com/oZlUche/packsoudc/pull/2453) 试算消耗正式号需验证是否影响后续选择，预览号同段先核实际入口，暂不拆号段。[#2455](https://github.com/oZlUche/packsoudc/pull/2455) 已交，接 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 续单。同盘移除再放算一次新置入，副本序号可独立前进，试摆不回写原盘，确认时以真实放置为准。各线未完快速层在原 PR 补记。
- [检验原单](../qa/未解决区/QA-Entrust-Coverage.md#main453-459) 已列待复核事项。[#2434](https://github.com/oZlUche/packsoudc/pull/2434) 已交，[#2433](https://github.com/oZlUche/packsoudc/pull/2433) 等正式头结论。开发候选保留原分支。本轮为资料和代码静态核对，未运行游戏。

<a id="dispatch458"></a>
## 12 月 19 日 · 通用耐力计价与物品容器

接 #2439。一、二线各 3 → 3。三线 0 → 3，补 MOD-458、460、462。四线 1 → 3，补 MOD-459、461。独立储备 1 → 3（458 转指定，新增 463～465），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2437](https://github.com/oZlUche/packsoudc/pull/2437)、二线 [#2432](https://github.com/oZlUche/packsoudc/pull/2432) 已有实现，未见交件记录，按在手计。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 续单。[#2440](https://github.com/oZlUche/packsoudc/pull/2440) 入场与开战后分列，净值相同也保留中间收付。[#2442](https://github.com/oZlUche/packsoudc/pull/2442) 第五层未派发不代表整包取消，溢出告警与实际结算分列。[#2443](https://github.com/oZlUche/packsoudc/pull/2443) 节拍时刻与最后已结算时刻都保留，不补算回复或补写尾拍。[#2446](https://github.com/oZlUche/packsoudc/pull/2446) 按最终类型核限制，取消、吸收、是否要求落地分开；真实伤害受限行为只记现状，不扩大放行。
- 四线 [#2438](https://github.com/oZlUche/packsoudc/pull/2438) 维持本方施加筛选，自伤不套这条低血增伤。[#2441](https://github.com/oZlUche/packsoudc/pull/2441) 外送倍率只乘相应数值修饰，附加规则仍按原量和次数。[#2444](https://github.com/oZlUche/packsoudc/pull/2444) 后先接原属本线的 MOD-456。原卡快速层在原分支补记，不重派。
- [检验交接](../qa/未解决区/QA-Entrust-Coverage.md#main394-final) · [#2445](https://github.com/oZlUche/packsoudc/pull/2445) 在隔离副本复现 MOD-418 上限被改写，维持原单 P2 范围与 fix-03 归属。[#2433](https://github.com/oZlUche/packsoudc/pull/2433) 等正式头结论，[#2434](https://github.com/oZlUche/packsoudc/pull/2434) 沿用 fix-04，不另派。

<a id="dispatch455"></a>
## 12 月 19 日 · 通用伤害类型与规则状态

接 #2436。一线 2 → 3，补 MOD-455。二线 3 → 3。三线 #2440 认领 MOD-446 后 2 → 3，补 MOD-457。四线 #2438 认领 MOD-450 后 2 → 3，补 MOD-456。独立储备 2 → 1（455、456 转指定，新增 458），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2427](https://github.com/oZlUche/packsoudc/pull/2427) 已交，[#2437](https://github.com/oZlUche/packsoudc/pull/2437) 已领。[#2427](https://github.com/oZlUche/packsoudc/pull/2427) 的 174 行与原表相符，但共用耐力使同刻先后影响结果。流血组正序 106.7、倒序 152.4，42 行负贡献是全表统计。只按同一份固定输入顺序和种子比较，保存顺序清单，倒序另作敏感性对照。保留原表全组与原顺序，不在宿主重排，不把单组结果用作道具强弱排名或调参依据。小组合改变比较对象，暂不替换现有基准。以上为开发记录，未独立验收。
- 三线 [#2435](https://github.com/oZlUche/packsoudc/pull/2435) 已交，保留超限时整队清空的记录，区分回放标记与未测的告警次数。四线 [#2438](https://github.com/oZlUche/packsoudc/pull/2438) 已认领，[#1916](https://github.com/oZlUche/packsoudc/pull/1916) 已回本批顺序，续接 456 不改变在手范围。

<a id="dispatch450"></a>
## 12 月 19 日 · 通用战斗规则与调度

接 #2428。一线 3 → 3。二线 2 → 3，补 MOD-451。三线 2 → 3，补 MOD-454。四线 0 → 3，补 MOD-450、452、453。独立储备 2 → 2（450、451 转指定，新增 455、456），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2427](https://github.com/oZlUche/packsoudc/pull/2427) 已推实现，待交件记录。二线 [#2422](https://github.com/oZlUche/packsoudc/pull/2422) 已交，[#2432](https://github.com/oZlUche/packsoudc/pull/2432) 已领。反应缩放按 A / B / A 处理。保留数值 max ≤ 0 不封顶及 per_stack 四舍五入、n/2 向下取整。请[检验线](../qa/未解决区/QA-Entrust-Coverage.md#main418)用错误类型的 max 复核导入静默转零和导出改写，若复现按类型错误在导入处提示，核缺省、有效数值与按秒缺上限原有行为，先去重再派修。零系数只记录，不调内容。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 续单已按 [#2428](https://github.com/oZlUche/packsoudc/pull/2428) 答复，[#2435](https://github.com/oZlUche/packsoudc/pull/2435) 已认领。[#2410](https://github.com/oZlUche/packsoudc/pull/2410) 逐层取整差异单列，[#2398](https://github.com/oZlUche/packsoudc/pull/2398) 同刻多件只记共享冷却合计。[#1948](https://github.com/oZlUche/packsoudc/pull/1948) 仅补原快速层记录，保留原归属与暂停范围。
- 四线 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 续单。[#2426](https://github.com/oZlUche/packsoudc/pull/2426) 战斗定义回落与附加列表分开选择，沿用原来源，明细可区分读取哪张表。[#2429](https://github.com/oZlUche/packsoudc/pull/2429) BOTH 作基数时按各受击方取，逐包读取当下生命。[#2430](https://github.com/oZlUche/packsoudc/pull/2430) 依 UsesCost 最少一次再加包内次数，没有 UsesCost 才不限次。仅放大正固定回复，属性读取量不再乘。[#2431](https://github.com/oZlUche/packsoudc/pull/2431) 保留现有 immune 原因与无可见事件，分析时只按可证实的来源分列，不新增回放提示。以上沿用现有行为，未改玩法，快速层待回填，开发自测不作独立验收。
- [检验原单](../qa/未解决区/QA-Entrust-Coverage.md#merge395-416) 的撤离提示 [#2433](https://github.com/oZlUche/packsoudc/pull/2433)、胜率临界误报 [#2434](https://github.com/oZlUche/packsoudc/pull/2434) 已分别由 fix-05、fix-04 认领，等检验线独立复测，目标仍为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。

<a id="dispatch442"></a>
## 12 月 19 日 · 通用事件与战斗效果核对

接 #2416。一线 2 → 3，补 MOD-449。二线 2 → 3，补 MOD-443。三线 0 → 3，补 MOD-442、446、448。四线 0 → 3，补 MOD-444、445、447。独立储备 3 → 2（442～444 转指定，新增 450、451），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- [合流记录与复验要求](../qa/未解决区/QA-Entrust-Coverage.md#merge395-416) · [#2393](https://github.com/oZlUche/packsoudc/pull/2393)、[#2417](https://github.com/oZlUche/packsoudc/pull/2417) 均已回原宿主。442～444 沿用原卡 72018fa6c，445 起本批使用 30fa61dec，不叠加开发候选。[#2355](https://github.com/oZlUche/packsoudc/pull/2355)、[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 仍由原线返修。
- 一线 [#2415](https://github.com/oZlUche/packsoudc/pull/2415) 已交，[#2427](https://github.com/oZlUche/packsoudc/pull/2427) 已领。科技生成只认 build 成功的整套输出。默认值省略暂不改导出，改脚本默认值前应比较已发布等级实际读回值，不能只比 JSON。二线 [#2422](https://github.com/oZlUche/packsoudc/pull/2422) 已有实现，交件以原分支简报为准。[#2407](https://github.com/oZlUche/packsoudc/pull/2407) 三问均取 A。现有调用只用非负数量，不按绝对值改键。孤立的 _one 不能仅凭后缀推定缺译。显式空串与缺键分列，不改翻译或回退。
- 三线 [#2412](https://github.com/oZlUche/packsoudc/pull/2412) 以派发时实有层数为准，扣层产生的新事件另计。[#2418](https://github.com/oZlUche/packsoudc/pull/2418) 被间隔挡掉的对白不补发。[#2420](https://github.com/oZlUche/packsoudc/pull/2420) 本次派发按起始名单，重挂另看出生序号。[#2421](https://github.com/oZlUche/packsoudc/pull/2421) 仅归因首个失败条件，保留缺资源取反与导入前置限制的区别。[#2405](https://github.com/oZlUche/packsoudc/pull/2405) 缺原因记未知。[#1951](https://github.com/oZlUche/packsoudc/pull/1951) 仅补快速层，退出 1 的基线日志保留，不重开旧牌任务。
- 四线 [#2414](https://github.com/oZlUche/packsoudc/pull/2414) 保留已有品质行为，零值移轴变正仅列观察。共享定义只读，不统一深拷贝，不调耐力价。[#2419](https://github.com/oZlUche/packsoudc/pull/2419) 零层与非正增量的来源不同，不统一。零量挂一层先由检验线核自然可达性，不预改效果。[#2423](https://github.com/oZlUche/packsoudc/pull/2423) 保留先乘后加再钳零，伤害类型和途径均未限定时按现有 DamageTrigger 只听攻击。[#2426](https://github.com/oZlUche/packsoudc/pull/2426) 已认领，后续一次一单。
- [#2424](https://github.com/oZlUche/packsoudc/pull/2424) 的零权重首行只见人工构造，引用断开后按实际步长回读一致，未知伤害回退未见正式改写，冷却跨帧对照一致。暂不扩修。各开发自测与独立验收分列。

<a id="dispatch440"></a>
## 12 月 19 日 · 通用棋盘编译与胜率边界

接 #2413。一线 #2415 认领 MOD-412 后待接 2 → 3，补 MOD-441。四线 #2414 认领 MOD-432 后待接 2 → 3，补 MOD-440。二、三线各 3 → 3。独立储备 3 → 3（440、441 转指定，新增 443、444），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2402](https://github.com/oZlUche/packsoudc/pull/2402) 已交。校准矩阵严格超过 5 个百分点才报，选胜场与总场次的精确交叉比较，保留相邻格限定，不增加浮点容差。交[检验线定向复现](../qa/未解决区/QA-Entrust-Coverage.md#main410)，表五舍入单列。未授权在候选内改宿主。
- 四线 [#2414](https://github.com/oZlUche/packsoudc/pull/2414) 已认领。[#2334](https://github.com/oZlUche/packsoudc/pull/2334) 的坏回放样例转入证据工具，原入口仍报错，57 项通过只覆盖保留的测试，不作坏档已修结论。

<a id="dispatch439"></a>
## 12 月 19 日 · 通用战斗条件接续

接 #2411。三线 #2412 认领 MOD-433 后待接 2 → 3，补 MOD-439。一、二、四线各 3 → 3。独立储备 4 → 3（440～442），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 三线 [续单回复](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7860487291) 后已有 [#2412](https://github.com/oZlUche/packsoudc/pull/2412) 认领，沿原序补末卡，不叠加候选。
- 四线 [#2409](https://github.com/oZlUche/packsoudc/pull/2409) 已交，见[三项答复](https://github.com/oZlUche/packsoudc/pull/2409#issuecomment-7860490732)。保留两入口对零的独立判法、合计达标与内容层扣款，以及每条达标事件的响应。系统层直接构造与真实加时写入分开，后者未测，快速层待补。

<a id="dispatch433"></a>
## 12 月 19 日 · 通用战斗规则、对白与配置读取

接 #2404。一线 3 → 3。二线 2 → 3，补 MOD-434。三线 0 → 3，补 MOD-433、435、437。四线 1 → 3，补 MOD-436、438。独立储备 4 → 4（433～436 转指定，新增 439～442），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2402](https://github.com/oZlUche/packsoudc/pull/2402)、二线 [#2407](https://github.com/oZlUche/packsoudc/pull/2407) 已有代码，交件简报和未测项请在原单补齐。二线 [#2397](https://github.com/oZlUche/packsoudc/pull/2397) 金额超界在核对时按无可用金额单列（B），不截成可支付数。空括号保留原输出，建议在具体提示文案处理，通用清理不吞标点。残缺记号保留原文，负数调用单列，勿自动改写为零。请检验线核中英文撤离提示的纯文本路径与超界的实际可达性，本轮不改交易。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 本批已交。[#2405](https://github.com/oZlUche/packsoudc/pull/2405) 空 ID 在两类监听中含义不同，缺原因标未知，保留原语义。[#2408](https://github.com/oZlUche/packsoudc/pull/2408) 几何与状态已有对照，实际画面和非整步长跨就绪帧仍待检验。[#2410](https://github.com/oZlUche/packsoudc/pull/2410) 区分逐层取整与钳位，不将本批最大差值设为通用容差。[#2398](https://github.com/oZlUche/packsoudc/pull/2398) 同刻冷却拦截不能唯一归因时只记合计，[#2400](https://github.com/oZlUche/packsoudc/pull/2400) 受伤前未记录的途径与阶段保持未知。
- 四线 [#2399](https://github.com/oZlUche/packsoudc/pull/2399) 已补差异下标与整数误差。[#2406](https://github.com/oZlUche/packsoudc/pull/2406) 保留同 ID 整份覆盖，运行时重置沿用缓存，独立读盘只作对照。未知键按原键分组，回退对象自身的 ? 单列。共用回退按只读使用，需修改时在调用侧复制。请检验线排查正式路径是否改写共用对象，未确认前不改注册或加载策略。
- [MOD-416 原单](../qa/未解决区/QA-Entrust-Coverage.md#main416) 已有 [fix-03 认领](https://github.com/oZlUche/packsoudc/commit/649b23e73f9e62292033ab33e5c1ec4a54ef4a43)，只回原宿主。[#2393](https://github.com/oZlUche/packsoudc/pull/2393) 仍待交修，[#2355](https://github.com/oZlUche/packsoudc/pull/2355)、[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 由原线返修。开发交件均为候选，快速层在原单补录，不作独立验收或放行。

<a id="dispatch425"></a>
## 12 月 19 日 · 通用战斗机制与配置核对

接 #2394。一线 2 → 3，补 MOD-425。二线 2 → 3，补 MOD-426。三线 0 → 3，补 MOD-427、428、430。四线 0 → 3，补 MOD-429、431、432。独立储备 5 → 4（425～429 转指定，新增 433～436），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2381](https://github.com/oZlUche/packsoudc/pull/2381) 保留 heavy 优先，28 件骨木双命中按现状响金属声。兜底记 default，包只在未命中时走皮。[#2391](https://github.com/oZlUche/packsoudc/pull/2391) 已补交件，行名和状态名同名时请按引用种类核实际链接，区分原空与省略。[#2402](https://github.com/oZlUche/packsoudc/pull/2402) 为当前认领。
- 二线 [#2387](https://github.com/oZlUche/packsoudc/pull/2387) 三问均取 A。保留顺序、随机流和原 ID，证据同时标出别名解析结果。负倍率与负合计列异常样本，请检验线核真实入口能否出现零掷点命中零权重首行，不改同种子结果。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 续单。[#2395](https://github.com/oZlUche/packsoudc/pull/2395) 隔组注释归属与英文提示分列。[#2398](https://github.com/oZlUche/packsoudc/pull/2398) 同 UID 仅见于构造，实战另核冷却或消耗阻断。[#2400](https://github.com/oZlUche/packsoudc/pull/2400) 两遍受伤前事件分别计序，缺途径或阶段字段时标未知，不凭次数推定实际触发。
- 四线 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 续单。[#2396](https://github.com/oZlUche/packsoudc/pull/2396) 未断开引用仍导出 @id，不自动内联或重排。位置错类单列诊断，请检验线核实编辑后保存重读是否丢值。[#2399](https://github.com/oZlUche/packsoudc/pull/2399) 记长度和首个差异下标，无历史不判定曾被重置。整数另核精确值，浮点保留原值与现有容差。[#2401](https://github.com/oZlUche/packsoudc/pull/2401) 两端照掷，保持条件顺序。诊断只复用实际掷值和 need，禁止补掷。
- [#2403](https://github.com/oZlUche/packsoudc/pull/2403) 确认 MOD-413 换帧定向通过，MOD-416 按 [P2 裁定](../qa/未解决区/QA-Entrust-Coverage.md#main416) 交检验线。[#2393](https://github.com/oZlUche/packsoudc/pull/2393) 仅认领，[#2355](https://github.com/oZlUche/packsoudc/pull/2355)、[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 保留原线返修。以上交件仍为候选，未补的快速层结果在原单补，未作独立放行。

<a id="dispatch417"></a>
## 12 月 19 日 · 通用构件、实测与战斗触发核对

接 #2384。一线 2 → 3，补 MOD-419。二线 2 → 3，补 MOD-418。三线 0 → 3，补 MOD-420、422、424。四线 0 → 3，补 MOD-417、421、423。独立储备 5 → 5（417～421 转指定，新增 425～429），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2378](https://github.com/oZlUche/packsoudc/pull/2378) 已补 386 交件。空配置与未配置读回无法区分、非法键和跨动作复用分列，现阶段不改存取。[#2381](https://github.com/oZlUche/packsoudc/pull/2381) 已推 393 代码及证据，工作记录仍停在认领。[#2391](https://github.com/oZlUche/packsoudc/pull/2391) 为同会话后续 401。请在原 PR 补 393 交件状态，保留原归属，一次只开发一张。
- 二线 [#2373](https://github.com/oZlUche/packsoudc/pull/2373) 实树无异常。三问本轮均取 A。报告中分开环成员和受牵连下游，标明第零层的异常节点，缺前置和负 lift 分列。保留现有接口、布局和导入行为，勿据构造样例调整正式树。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 续排。[#2385](https://github.com/oZlUche/packsoudc/pull/2385) 区分引用提取与实际展开，半截标记不得作为成功解析的证据。[#2388](https://github.com/oZlUche/packsoudc/pull/2388) 区分调用方传入剩余时间与定义时长。[#2389](https://github.com/oZlUche/packsoudc/pull/2389) 同帧返回的缓存按只读处理。跨帧重查是原卡未测项，请检验线用真实换帧核下一帧重建和切换语言、等级模块后的词源，勿用缓存键推断通过。
- 四线 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 续排。[#2386](https://github.com/oZlUche/packsoudc/pull/2386) 以解析后可见的半角数字判断非标签文字与无效按键标记，异常字段形状另报。不扩到全角、标题或台词。[#2390](https://github.com/oZlUche/packsoudc/pull/2390) 失败份不算有效依赖，同类同 ID 跨来源列冲突，诊断保留来源并按字面显示路径。[#2392](https://github.com/oZlUche/packsoudc/pull/2392) 以字段声明基类判可赋值性，列出旧别名歧义，保留原顺序。请检验线在隔离副本复现批量导入是否阻断写出，以及旧别名的异类实例能否经真实选择进入类型化数组。暂不改登记表、导入策略和界面。
- [百科检索原单](../qa/未解决区/QA-Entrust-Coverage.md#main342-395) 已有 fix-02 [#2393](https://github.com/oZlUche/packsoudc/pull/2393)，沿用原目标，不重复派修。等正式交件及独立结论。上述开发交件与自测不作阶段放行。

<a id="dispatch409"></a>
## 12 月 19 日 · 通用效果说明、配置与实测核对

接 #2374。一线 1 → 3，补 MOD-410、412。二线 3 → 3。三线 0 → 3，补 MOD-409、411、413。四线 0 → 3，补 MOD-414、415、416。独立储备 3 → 5（409～411 转指定，新增 417～421），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2367](https://github.com/oZlUche/packsoudc/pull/2367) 等待仍按每次行动推进猎手，预览按单次解释，分次可能多追赶，不改为按总用时计算。记录全量首次失败和两套复跑，不能标整轮通过。[#2378](https://github.com/oZlUche/packsoudc/pull/2378) 已有代码与证据，[#2381](https://github.com/oZlUche/packsoudc/pull/2381) 已领。请在原 PR 补 386 交接状态，不重新认领，不并行改两卡。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 已续排。[#2376](https://github.com/oZlUche/packsoudc/pull/2376) 同名合组按当前语言记录原 ID。[#2379](https://github.com/oZlUche/packsoudc/pull/2379) 共享对象与实际串改分开，普通物品默认计价和食材倍率各循原规则。[#2382](https://github.com/oZlUche/packsoudc/pull/2382) 嵌套链接、残缺括号等构造例与正式内容分列，不扩修。
- 四线 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 已续排。[#2372](https://github.com/oZlUche/packsoudc/pull/2372) 按实测遍历顺序记首个取值来源，非存储字段及同类多实例遮蔽单列，不改变字段筛选与编号。[#2375](https://github.com/oZlUche/packsoudc/pull/2375) 逐条取整，显式零值按有该属性，低阶版沿用实际定义和现有规则，不另定价格。[#2377](https://github.com/oZlUche/packsoudc/pull/2377) 以定义 ID 去重，失配 UID 单列，有类型表但未列的战斗计零。[#2380](https://github.com/oZlUche/packsoudc/pull/2380) 重复格和缺形状列数据异常，勿静默去重或将缺失样本当作有效一格。非档位起点注明实际格数下限，不改导入和显示。
- [修复与裁定](../qa/未解决区/QA-Entrust-Coverage.md#main342-395)　[#2352](https://github.com/oZlUche/packsoudc/pull/2352) 已合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，MOD-395 按 P2 交检验线派修。339 矩形相交保留种子 264 及先消费一次随机数的对照，未证实字形遮挡，不放宽原断言。

<a id="dispatch401"></a>
## 12 月 19 日 · 信仰、物品与通用说明核对

接 #2365。一线 2 → 3，补 MOD-401。二线 2 → 3，补 MOD-402。三线 0 → 3，补 MOD-403、405、407。四线 0 → 3，补 MOD-404、406、408。独立储备 2 → 3（401、402 转指定，403～408 直接指定，新增 409～411），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2358](https://github.com/oZlUche/packsoudc/pull/2358) 留白先加固定值，再对同一属性的合计应用比例。保留现行顺序，不另开计算路径。
- 二线 [#2361](https://github.com/oZlUche/packsoudc/pull/2361) 三项均取 A，先保留估算器。分列暴击类 MULT 尺度偏差、元素与法力轴未估和零受击频率。零频率时每秒为零，每下的放大值标为无有效样本，不能当作实际战斗收益。不改权重、导入规则和战斗结算。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 已接续。[#2366](https://github.com/oZlUche/packsoudc/pull/2366) 请检验线优先复现未发现反应能否被效果词搜出。以 reaction:fire_ice 在发现前后对照实际搜索结果与打开页，分开记录能推知效果和直接显示文字。页底相关、铸炉表漏搜及构造链接按 ID 命中另列。[#2364](https://github.com/oZlUche/packsoudc/pull/2364) 的 42 宽度为模型边界，[#2368](https://github.com/oZlUche/packsoudc/pull/2368) 英文条件歧义、[#2370](https://github.com/oZlUche/packsoudc/pull/2370) 尾空格与叠词留作显示核对，不据此改文案。
- 四线 [#2363](https://github.com/oZlUche/packsoudc/pull/2363) 先比声明类型、键和值，再列文本差异。整数键、资源值只按实测范围记录，不把键一律转字符串，不按任意 @script 还原对象。[#2369](https://github.com/oZlUche/packsoudc/pull/2369) 失效目标、链式别名各列风险，同一 ID 同时改名和退役计冲突。新增 98 件单列未冻结，不刷新基准。[#2371](https://github.com/oZlUche/packsoudc/pull/2371) 真人与木桩分表，保留原段号及来源，并列门槛与推算下标，标出冲突。分位数只算有效样本，另报缺测数。以上不追加开发范围，交件仍待独立检验。

<a id="dispatch399"></a>
## 12 月 19 日 · 说明数值来源与物品实例名称核对

接 #2362。三线认领 392 后 2 → 3，补 MOD-400。四线认领 391 后 2 → 3，补 MOD-399。一、二线各 3 → 3。独立储备 4 → 2（401、402），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 四线 [#2363](https://github.com/oZlUche/packsoudc/pull/2363)、三线 [#2364](https://github.com/oZlUche/packsoudc/pull/2364) 已认领。四线接续 397、398、399，三线接续 395、396、400，各自独立取件。[#2352](https://github.com/oZlUche/packsoudc/pull/2352) 已正式交件，见[末头复核请求](../qa/未解决区/QA-Entrust-Coverage.md#qa342-final-check)，未合并。

<a id="dispatch392"></a>
## 12 月 19 日 · 通用提示、物品和记录核对

接 #2351。一线 2 → 3，补 MOD-393。二线 2 → 3，补 MOD-394。三线 0 → 3，补 MOD-392、395、396。四线 1 → 3，补 MOD-397、398。独立储备 3 → 4（392～394 转指定，395～398 直接指定，新增 399～402），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2345](https://github.com/oZlUche/packsoudc/pull/2345) 保留大胜 ≤6 秒。耐力归零和首次因耐力不足跳过出手分开统计，不以一项代替另一项。无命中留作负对照，暂不入正式目录。[#2333](https://github.com/oZlUche/packsoudc/pull/2333) 与本次全量都出现反应名重叠，单套曾通过，请检验线留意顺序与随机偏移。[#2358](https://github.com/oZlUche/packsoudc/pull/2358) 已领。
- 二线 [#2348](https://github.com/oZlUche/packsoudc/pull/2348) 内层空目录维持原行为并标注。同一顶层名有覆盖歧义，正式接入时应提前拒绝。空包提示无数据，读失败与真实零字节分开，失败不得报成功。真实桌面路径和读失败未实测。[#2361](https://github.com/oZlUche/packsoudc/pull/2361) 已领。
- 三线接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)。[#2353](https://github.com/oZlUche/packsoudc/pull/2353) 授予来源同时查成就、章节和难度，不能把查不到成就当无来源。[#2354](https://github.com/oZlUche/packsoudc/pull/2354) 查看旧档摘要会生成升级前备份，原文件未改，缺库的零局数不能当实数。[#2356](https://github.com/oZlUche/packsoudc/pull/2356) 同序号的次序可能随存读变化，按 ID 核身份，临时账本用后须恢复活动引用。三单交件，快速层待补。
- 四线 [#2350](https://github.com/oZlUche/packsoudc/pull/2350) 缺材料定义须标出报价依据不全，不改封顶算法。保留同库换定义的缓存观察，正式估价传库，暂不改签名。[#2357](https://github.com/oZlUche/packsoudc/pull/2357) 同一食材回填与逐锅选优两列并存，并列标明表序，审计用隔离编号。[#2359](https://github.com/oZlUche/packsoudc/pull/2359) 保留最近十句和各自历史，同 ID 重复列作数据冲突，不自行缩短窗口或重配权重。
- [#2321](https://github.com/oZlUche/packsoudc/pull/2321) 返回路径只表派发，明细不入存档。依 [#2360](https://github.com/oZlUche/packsoudc/pull/2360) [独立结论](../qa/未解决区/QA-Entrust-Coverage.md#qa364-342-r1)，[#2355](https://github.com/oZlUche/packsoudc/pull/2355) 同名三件无关文件被清理，仍由 fix-06 原支续修。注入失败回调与列表顺序单列观察，不扩大修复。[#2352](https://github.com/oZlUche/packsoudc/pull/2352) 草稿代码通过定向复测，待正式交件核对末头。候选不作阶段放行。

<a id="dispatch384"></a>
## 12 月 19 日 · 营地记录、抽取与设置核对

接 #2342。一线 2 → 3，补 MOD-386。二线 2 → 3，补 MOD-385。三线 0 → 3，补 MOD-387、388、389。四线 0 → 3，补 MOD-384、390、391。独立储备 3 → 3（384～386 转指定，387～391 直接指定，新增 392～394），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2333](https://github.com/oZlUche/packsoudc/pull/2333) 的门槛通过、追加到活目标、造成伤害分列。击杀后才判过只记规则命中，不能计入有效处决。电系零出手的场次保留在全样本，另列衰竭及有出手子集。到时限须有终止依据，只有末事件时间时不反推超时。全量弹字重叠一项失败、单套重跑通过，保留波动记录。[#2345](https://github.com/oZlUche/packsoudc/pull/2345) 已认领。
- 二线 [#2336](https://github.com/oZlUche/packsoudc/pull/2336) 的完整局统计取 B/C/A。相同标识同内容只计一次，内容冲突整组隔离，保留文件行号。战斗标识前缀只辅助定位，分母用明确的 run_id，跨构建局不入完整局分母。[#2348](https://github.com/oZlUche/packsoudc/pull/2348) 已认领。
- 三线 [#2343](https://github.com/oZlUche/packsoudc/pull/2343) 的金币宽度尚缺实屏证据，长标签拆行和重复输入分别记录，不改按钮布局。[#2346](https://github.com/oZlUche/packsoudc/pull/2346) 的常备货仍参与排序和计数，排除优先，切片与普通规则分列。[#2349](https://github.com/oZlUche/packsoudc/pull/2349) 按最大可填数核对，换序才走到的换位另列，样本的最低稀有度合计不推广为规则。接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)，三单已交，快速层待补记。
- 四线 [#2344](https://github.com/oZlUche/packsoudc/pull/2344) 原句按实例数、定义标价与定义稀有度复现。实际遗留价值另列堆内数量、实例价值与当前稀有度，可售价单列。破损降档不按原品级计算实物，模块缺席维持原行为，暂不改界面。[#2347](https://github.com/oZlUche/packsoudc/pull/2347) 正常扩容件数守恒。接线时延续置入计数，确保新序号高于所有保留件。换下的旧盘只记引用，避免清盘连带改变复用的实例。构造异常的余件交接前清除错误容器归属，按实际接收结果登记。[#2350](https://github.com/oZlUche/packsoudc/pull/2350) 已认领。
- 候选交件不代替独立验收。沿用 [MOD-364 的 P2 范围](../qa/未解决区/QA-Entrust-Coverage.md#decision-364)，未见新修复 PR 或复测放行。

<a id="dispatch377"></a>
## 12 月 19 日 · 营地设施、物品操作与实物核对

接 #2331。一线 3 → 3。二线 2 → 3，补 MOD-379。三线 0 → 3，补 MOD-377、380、382。四线 0 → 3，补 MOD-378、381、383。独立储备 2 → 3（377、378 转指定，379～383 直接指定，新增 384～386），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- [#2333](https://github.com/oZlUche/packsoudc/pull/2333)、[#2336](https://github.com/oZlUche/packsoudc/pull/2336) 按认领处理。二线 [#2325](https://github.com/oZlUche/packsoudc/pull/2325) 已交，读回选 A/B/C，报挪位与漏件，未知 ID 只记不改名，旧行缺项标出、不得当作完整样本。[#2336](https://github.com/oZlUche/packsoudc/pull/2336) 漏计已发布的 359、368，355 交后先接 359。
- 三线 [#2332](https://github.com/oZlUche/packsoudc/pull/2332) 重复 case_id 分列，不能把覆盖后的结果当成完整对比。[#2335](https://github.com/oZlUche/packsoudc/pull/2335) 超界样本标明构造条件。[#2337](https://github.com/oZlUche/packsoudc/pull/2337) 重开前后破损晶石的 25 与 320 分开记录，不动售价。[#2341](https://github.com/oZlUche/packsoudc/pull/2341) 前导空白与非规范 0/1 保留原文及解析结果。接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836)，下一张 377。
- 四线 [#2330](https://github.com/oZlUche/packsoudc/pull/2330) 只记录旧 armor 与未知键，接线时生命倍率须有限且大于零，保留两次取整顺序。[#2334](https://github.com/oZlUche/packsoudc/pull/2334) 带类型的空结果不能当作有效平局，日志完好但缺回放仅列日志，转换错误列预期负例。[#2338](https://github.com/oZlUche/packsoudc/pull/2338) 诊断重名及再次固定应避让，路径不能证明留存，记录固定失败、类型和保护问题，另交检验线核实，不并入归档修复。[#2340](https://github.com/oZlUche/packsoudc/pull/2340) 能先确认空间再取号，不复用 UID，失败要保全原件，改位、放回及未烤数进明细，暂不改页面。接 [#1916](https://github.com/oZlUche/packsoudc/pull/1916)，下一张 378。
- [#2339](https://github.com/oZlUche/packsoudc/pull/2339) 按 [P2 归档裁定](../qa/未解决区/QA-Entrust-Coverage.md#decision-364) 交检验线查重派修。实际移件对照从棋盘重编，列缺失属性与漏放长矛，不推断备用包滞留。区间计算前先剔除非有限值并重计样本数，表格转义竖线，逐行保留原来源和人工覆盖值，未知不归人工。以上为核对口径，不追加开发或放行阶段。

<a id="dispatch371"></a>
## 12 月 19 日 · 战斗记录、商店定价与营地烤制

接 #2326。一线 2 → 3，补 MOD-376。二线 3 → 3。三线 0 → 3，补 MOD-371、373、375。四线 1 → 3，补 MOD-372、374。独立储备 2 → 2（371、372 转指定，373～376 直接指定，新增 377、378），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2323](https://github.com/oZlUche/packsoudc/pull/2323) 已交 352，开发全量通过，己方非叠层占比仅短日志覆盖。[#2333](https://github.com/oZlUche/packsoudc/pull/2333) 接 353，按认领固定其唯一实现目录。四线 [#2316](https://github.com/oZlUche/packsoudc/pull/2316) 已补快速层 463 套，仍有 5 条基线子窗口报错。
- 三线 [#2322](https://github.com/oZlUche/packsoudc/pull/2322)、[#2327](https://github.com/oZlUche/packsoudc/pull/2327) 已交 360、361，[#2329](https://github.com/oZlUche/packsoudc/pull/2329) 已交 363，[#2332](https://github.com/oZlUche/packsoudc/pull/2332) 已领 369，后接 371 → 373 → 375。363 认领提交的父提交确为 0c8123e0a，简报中的 c986f411a 有误。两图 31 点、18 种敌人、13 次重复遇敌，开局失败与缺栏需另列。四线 [#2321](https://github.com/oZlUche/packsoudc/pull/2321)、[#2328](https://github.com/oZlUche/packsoudc/pull/2328) 已交 364、365，[#2330](https://github.com/oZlUche/packsoudc/pull/2330) 已领 366，后接 370 → 372 → 374。四线下一张仍为 MOD-370。开发自测与独立验收分开，快速层待补记。
- 答 [#2321](https://github.com/oZlUche/packsoudc/pull/2321)。异步写入返回的主干只表示拟写入路径。接线时以写入完成和三份文件实存为准，失败单列，不要求异步派发时提前返回最终结果。无关文件误删或覆盖、同秒序号误排交[检验线核查](../qa/未解决区/QA-Entrust-Coverage.md#handoff-364)。本卡不改清理策略，明细不进档，仅持久化开关。
- 答 [#2328](https://github.com/oZlUche/packsoudc/pull/2328)。保留原始值和版本。读回只按字段定义对照数值，明确为整数的字段才核其无损转换，不能对整份记录统一取整。路径、空目录与缺目录差异保留为观察，不改既有格式。来源以盖章前后分别记录，未知、缺失和冲突单列，不并入真人统计。本卡不改共享记录器。
- 新卡独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 0c8123e0a，前后顺序只约束认领。371 只做内存对照，372 仅用自己的临时目录，373 固定店内实物，374 仅取营地副本。375 只核物品形状。376 对照原地等待。储备 377、378 分别核操作分行和地面遗留，各有独立数据，正式接线仍归一线。增线批次 R65 已完成。

<a id="dispatch368"></a>
## 12 月 18 日 · 二线配装答复与战力估算续排

接 #2324。二线认领后 2 → 3，补 MOD-368。一、三、四线各 3 → 3。独立储备 3 → 2（371、372），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

二线 [#2311](https://github.com/oZlUche/packsoudc/pull/2311) 已交 MOD-348。[三项答复](https://github.com/oZlUche/packsoudc/pull/2311#issuecomment-7856516374)沿用实际摆上数量核核心件、逐件列原因且按 illegal_layout 去重阻断、预算保留原七项，另列摆上部分。[#2325](https://github.com/oZlUche/packsoudc/pull/2325) 已领 MOD-354。认领记录只列 355，另有 [#2320](https://github.com/oZlUche/packsoudc/pull/2320) 已派的 359，勿跳过。按 355 → 359 → 368 接续，355 沿旧基线，后两卡各从 0c8123e0a 独立开工。四线 [#2314](https://github.com/oZlUche/packsoudc/pull/2314) 补记快速层通过，仍有 5 条基线子窗口报错，不作独立验收。

<a id="dispatch367"></a>
## 12 月 18 日 · 构筑条件、候选比较与残档读回

接 #2320。认领后，一线 2 → 3，补 MOD-367。二线 3 → 3。三线 2 → 3，补 MOD-369。四线 2 → 3，补 MOD-370。独立储备 4 → 3（留 368，新增 371、372），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2312](https://github.com/oZlUche/packsoudc/pull/2312) 交 MOD-344，按日志重建低血区间，首个资源不足只取明确标注缺项的跳过，不把所有跳过都算缺资源。开发自测 463 套通过。一线 [#2323](https://github.com/oZlUche/packsoudc/pull/2323) 已按原卡 30ddb13dc 领 352，三线 [#2322](https://github.com/oZlUche/packsoudc/pull/2322) 领 360，四线 [#2321](https://github.com/oZlUche/packsoudc/pull/2321) 领 364。二线 [#2311](https://github.com/oZlUche/packsoudc/pull/2311) 在办 348。
- 四线 [#2319](https://github.com/oZlUche/packsoudc/pull/2319) 交 358，[答复](https://github.com/oZlUche/packsoudc/pull/2319#issuecomment-7856471818)已发。9 局已访问部分未发现越界，仍有节点未覆盖，不判整图通过。必掉声明与实收分开，明细不入档，仅保留开关。快速层待补。
- 新卡按 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 0c8123e0a 独立开工，一次领一张。370 使用自制残档，不依赖 364。368 的估值、371 的内存事件与 372 的诊断文件互不依赖，各用独立夹具。未再增线。

<a id="dispatch359"></a>
## 12 月 18 日 · 战斗统计与记录核对

接 #2310。一线 2 → 3，补 MOD-362。二线 2 → 3，补 MOD-359。三线 0 → 3，补 MOD-360、361、363。四线 0 → 3，补 MOD-364、365、366。独立储备 4 → 4（359～362 转指定，363～366 直接指定，新增储备 367～370），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 一线 [#2312](https://github.com/oZlUche/packsoudc/pull/2312) 认领 344，隔离实现目录按已推的 `core/run/calibration/mod_344/` 固定，勿再建另一套。二线 [#2311](https://github.com/oZlUche/packsoudc/pull/2311) 认领 348。三线 [#2313](https://github.com/oZlUche/packsoudc/pull/2313)、[#2315](https://github.com/oZlUche/packsoudc/pull/2315)、[#2317](https://github.com/oZlUche/packsoudc/pull/2317) 已交 349、350、356，接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 的待派单提醒。四线 [#2314](https://github.com/oZlUche/packsoudc/pull/2314)、[#2316](https://github.com/oZlUche/packsoudc/pull/2316) 已交 351、357，[#2319](https://github.com/oZlUche/packsoudc/pull/2319) 认领 358。交件与快速层补记分开核对。未见新增开发线，沿用 R65，不重复请求。
- 答四线 [#2314](https://github.com/oZlUche/packsoudc/pull/2314)。暂停、按住与失焦保留包含揭晓后的原值，揭晓前时长单列，重叠不重复累计。提示被替换且无结束证据时留空。答 [#2316](https://github.com/oZlUche/packsoudc/pull/2316)。原汇总保留开局失败和卡住估分供对照，另列成功开局分母、真实结局与估分各自数量和结果。两卡只持久化开关，明细不进局档。
- 三线交件的木桩漏轴、移件连带、非有限值入样交检验线对照。见[原单与修复合回](../qa/未解决区/QA-Entrust-Coverage.md#merge-gate-diag)。[#2318](https://github.com/oZlUche/packsoudc/pull/2318) 两项独立通过，[#2293](https://github.com/oZlUche/packsoudc/pull/2293)、[#2294](https://github.com/oZlUche/packsoudc/pull/2294) 依次回到 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，候选未并入 main。
- 新卡各取 `0c8123e0a`，与旧卡互不叠加。每线一次只认领一张，按发布表顺序。储备 367～370 各有独立样本和目录，370 不依赖 364 的写入产物，均不占用共享接线文件。

<a id="dispatch344"></a>
## 12 月 18 日 · 战斗、配装与探索记录核对

接 #2295。四线均由 0 补至 3。一线补 MOD-344、352、353。二线补 MOD-348、354、355。三线补 MOD-349、350、356。四线补 MOD-351、357、358。原独立储备 6 张转指定，另 6 张直接指定，独立储备 6 → 4（新增 359～362），已预留 0，未派草案 1 张（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。

- 来自 [#2309](https://github.com/oZlUche/packsoudc/pull/2309)、[#2308](https://github.com/oZlUche/packsoudc/pull/2308)、[#1836](https://github.com/oZlUche/packsoudc/pull/1836)、[#1916](https://github.com/oZlUche/packsoudc/pull/1916) 的待派提醒均为原线续接。新卡独立取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 30ddb13dc，原交件不重派。两次定时巡检共用本记录。开发自测与独立检验分列。
- 一线 [#2283](https://github.com/oZlUche/packsoudc/pull/2283) 保留关经验仍推进最深层、暂停恢复从历史取值，两者都不补发。[#2297](https://github.com/oZlUche/packsoudc/pull/2297) 区分首摆失败和最终上架。[#2305](https://github.com/oZlUche/packsoudc/pull/2305) 引导委托接取即占机会，奉神关闭与正在拜访并存仅记构造态。首次全量静态审计失败后改为真实比较，复跑 81 项通过。[#2307](https://github.com/oZlUche/packsoudc/pull/2307) 读堆内部字段仅限核对工具。
- 二线 [#2302](https://github.com/oZlUche/packsoudc/pull/2302) 选 C、A、A。局外旗标保存失败由一线沿用写档提示，明确未持久化，不重复发奖或重放整次选择。保留负值，零与未立同义。[#2306](https://github.com/oZlUche/packsoudc/pull/2306) 选 A、A、A。沿用原取整，正式跨容器接线明确传目标容器，缺失或不含该件则拒绝，不改变底层现有接口。[#2308](https://github.com/oZlUche/packsoudc/pull/2308) 选 B、B、B。循环写在无来源说明里，外部与派生可并列，库存件数另判。[#2083](https://github.com/oZlUche/packsoudc/pull/2083) 补证保留原单。
- 三线 [#2296](https://github.com/oZlUche/packsoudc/pull/2296)、[#2299](https://github.com/oZlUche/packsoudc/pull/2299)、[#2301](https://github.com/oZlUche/packsoudc/pull/2301) 无样本、无胜场和有效零值分列，缺测不进推荐档。并列保留候选与原结果，不改实际数值。配对按样本身份和敌人核实，不能只看序号。
- 四线 [#2290](https://github.com/oZlUche/packsoudc/pull/2290) 未锁而付不起照原样记录。[#2298](https://github.com/oZlUche/packsoudc/pull/2298) 矩形实包配合成异形足够，局部坐标沿定义原点。[#2300](https://github.com/oZlUche/packsoudc/pull/2300) 概率重画和战败重复通知交一线核。[#2304](https://github.com/oZlUche/packsoudc/pull/2304) 最短段按整段含端点同刻全部伤害，另列原算法及并列段数。缺起跳点的观看范围记未知，后续接线再记起落点。四卡明细不入档，只存开关。[#2230](https://github.com/oZlUche/packsoudc/pull/2230) 已撤误带导入文件，[#1944](https://github.com/oZlUche/packsoudc/pull/1944) 只保留旧交件，不续派。
- [两项合回、四项裁定与待核线索](../qa/未解决区/QA-Entrust-Coverage.md#merge-map-replay)。[#2293](https://github.com/oZlUche/packsoudc/pull/2293) 和 [#2294](https://github.com/oZlUche/packsoudc/pull/2294) 自测已交，等独立复测。

<a id="dispatch341"></a>
## 12 月 18 日 · 配方来源、奖励抽样与对战校准

接 #2286。一线 3 → 3。二线 2 → 3，补 MOD-341。三线 0 → 3，补 MOD-343、345、346。四线 2 → 3，补 MOD-347。独立储备 6 → 6（留 344，新增 348～352），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- 一线 [#2283](https://github.com/oZlUche/packsoudc/pull/2283) 仍按认领记录计。二线 [#2271](https://github.com/oZlUche/packsoudc/pull/2271) 已补全量结果。[#2288](https://github.com/oZlUche/packsoudc/pull/2288) 以分支交件为准，三项均选 A。缺定义保留在过滤明细，实际未落位另列。赐福版沿用先抽再滤，落空不补抽，不改随机序列。精英宝箱按实际物品展示，不新增空位或提示。
- 三线 [#2287](https://github.com/oZlUche/packsoudc/pull/2287) 按显式配置记录撤离层，区分形状拒绝、建图失败和最终校验失败。[#2289](https://github.com/oZlUche/packsoudc/pull/2289) 保留原汇总作对照，默认搜索、休息、撤离事件与普通事件分列。重复种子标明次数，随机点尚未揭晓的不算已触发。三卡快速层待补。[#2291](https://github.com/oZlUche/packsoudc/pull/2291) 逐格覆盖不能相加当总收获，同种子重放另开一局。[原库锁定状态交检验线核查](../qa/未解决区/QA-Entrust-Coverage.md#handoff-342)。
- 四线 [#2285](https://github.com/oZlUche/packsoudc/pull/2285) 自测 892 件无差。属性轴按首项，父类只推一层。可见集合的重复与未登记原词如实保留，展示交一线，只存开关。[#2126](https://github.com/oZlUche/packsoudc/pull/2126) 补快速层沿用原裁定。[#2290](https://github.com/oZlUche/packsoudc/pull/2290) 领 336。
- [原单](../qa/未解决区/QA-Entrust-Coverage.md#decision-313-290) 的门禁再访 [#2293](https://github.com/oZlUche/packsoudc/pull/2293)、诊断包 [#2294](https://github.com/oZlUche/packsoudc/pull/2294) 分别由 fix-02、fix-04 接手。[#2282](https://github.com/oZlUche/packsoudc/pull/2282)、[#2284](https://github.com/oZlUche/packsoudc/pull/2284) 待独立复测，[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 未通过项仍保留。旧卡 [#1942](https://github.com/oZlUche/packsoudc/pull/1942) 只留交件记录，[#2292](https://github.com/oZlUche/packsoudc/pull/2292) 仅作设计资料，未解禁相关角色。

<a id="dispatch335"></a>
## 12 月 18 日 · 战斗排程、事件收付与地图供给

接 #2273。一线 2 → 3，补 MOD-335。二线 3 → 3。三线 0 → 3，补 MOD-339、340、342。四线 0 → 3，补 MOD-336、337、338。独立储备 5 → 6（335～339 转指定，340、342 直接指定，余 341、343～347），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- [合并记录与两项裁定](../qa/未解决区/QA-Entrust-Coverage.md#merged-gates-intel)。[#2280](https://github.com/oZlUche/packsoudc/pull/2280) 通过的 [#2249](https://github.com/oZlUche/packsoudc/pull/2249)、[#2250](https://github.com/oZlUche/packsoudc/pull/2250)、[#2270](https://github.com/oZlUche/packsoudc/pull/2270) 已回原目标。[#2282](https://github.com/oZlUche/packsoudc/pull/2282)、[#2284](https://github.com/oZlUche/packsoudc/pull/2284) 待独立验收。本批新卡取 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 69aabfad4，原在手及此前已派卡保留原基线。
- 一线 [#2268](https://github.com/oZlUche/packsoudc/pull/2268) 的 37 个敌人自测一致。按序号核条目，分开落位和实际编译。回退编号仅限独占隔离的测试副本，正式查询不得改写全局编号。[#2283](https://github.com/oZlUche/packsoudc/pull/2283) 领 308。
- 二线按 [#2271](https://github.com/oZlUche/packsoudc/pull/2271) 分支交件记录计，PR 摘要仍写编码中。三项选 A。接线时提交前重查旅程资格，拒绝不清战斗、不发成功信号。反向传送边按边成本，单向无反向边沿用固定成本。序章继续由流程层限制。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 同号续接。[#2274](https://github.com/oZlUche/packsoudc/pull/2274) 以最终校验为准。[#2275](https://github.com/oZlUche/packsoudc/pull/2275) 错分支已关闭，仅计指定分支 [#2276](https://github.com/oZlUche/packsoudc/pull/2276)，分段缺额与类型变化按结果记录。[#2278](https://github.com/oZlUche/packsoudc/pull/2278) 末层核心与奇数出口重合只属静态线索，未作缺陷裁定。三卡快速层待补。
- 四线 [#2272](https://github.com/oZlUche/packsoudc/pull/2272) 数量下限保留 1，缺物条件提示交一线双语。[#2277](https://github.com/oZlUche/packsoudc/pull/2277) 掉钱不吃抗性，终局后直调单列。[#2281](https://github.com/oZlUche/packsoudc/pull/2281) 几何按未缺格计算，占物不改变轮廓，对角相接沿用导入拦截，像素接缝留实屏验证。三卡只存开关。[#2285](https://github.com/oZlUche/packsoudc/pull/2285) 领 334。[三项线索移交](../qa/未解决区/QA-Entrust-Coverage.md#handoff-306-329)。[#2069](https://github.com/oZlUche/packsoudc/pull/2069) 已补写档失败撤回已读。[#1938](https://github.com/oZlUche/packsoudc/pull/1938) 保留原记录，不续派。

<a id="dispatch327"></a>
## 12 月 18 日 · 格阵、神殿拜访与物品管理

接 #2263。一线 2 → 3，补 MOD-328。二线 2 → 3，补 MOD-331。三线 0 → 3，补 MOD-327、332、333。四线 0 → 3，补 MOD-329、330、334。独立储备 5 → 5（327～331 转指定，332～334 直接指定，新增储备 335～339），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- 一线 [#2254](https://github.com/oZlUche/packsoudc/pull/2254) 交 290，[#2268](https://github.com/oZlUche/packsoudc/pull/2268) 领 299。诊断包只在同构建下判定可复现，构建不符继续拒绝。无原双方时不能证明表内有效索引指向正确，不新增摘要、不改格式。调用关系缺失[交检验线复现](../qa/未解决区/QA-Entrust-Coverage.md#handoff-290)。全量 62574 项在 31fd5d399，测试改名后补跑 183 项。
- 二线 [#2262](https://github.com/oZlUche/packsoudc/pull/2262) 交 298，[#2271](https://github.com/oZlUche/packsoudc/pull/2271) 领 306。三项按 A 保持原行为。搜索和敌人保留各自筛选，敌人抽后遇异形保留原件且消耗该次随机。剩余次数读回夹到有效范围，不补满。异形和赐福版只在合成库见到。
- 三线 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 原号续接。[#2264](https://github.com/oZlUche/packsoudc/pull/2264) 按加边当时的图距判传送资格，记录尝试上限。[#2266](https://github.com/oZlUche/packsoudc/pull/2266) 共用点逐路计分，零风险的分母托底要单列。[#2267](https://github.com/oZlUche/packsoudc/pull/2267) 按实际落环标产物，外溢和最终未落数分开记。保留生成规则，不调整概率或补造名额。三卡快速层待补。
- 四线 [#2261](https://github.com/oZlUche/packsoudc/pull/2261) 地面箭捆不计，最低补一按原行为记录，绕过禁选才出现的空耗单列。[#2265](https://github.com/oZlUche/packsoudc/pull/2265) 原清单保留，实收按 item_uids 核，抽零仍取批次与超额截断分别记录。[#2269](https://github.com/oZlUche/packsoudc/pull/2269) 零概率仍取随机、无更远点停步均保留。临时替换进点判断限测试及工具，确保恢复，正式查询由一线接。感知仅直接调用覆盖。三卡明细不入档，只存开关。[#2272](https://github.com/oZlUche/packsoudc/pull/2272) 领 326。[#1974](https://github.com/oZlUche/packsoudc/pull/1974) 危险件确认和 [#2122](https://github.com/oZlUche/packsoudc/pull/2122) 快速层为原卡补交。
- [#2250](https://github.com/oZlUche/packsoudc/pull/2250) 自测已交，待独立复测。[#2249](https://github.com/oZlUche/packsoudc/pull/2249)、[#2270](https://github.com/oZlUche/packsoudc/pull/2270) 已认领。MOD-295 和 MOD-244 分别见 fix-03、fix-06 认领。均不作验收通过。

<a id="dispatch320"></a>
## 12 月 18 日 · 环图、商店与猎手行动

接 #2252。一线 2 → 3，补 MOD-323。二线 2 → 3，补 MOD-324。三线 0 → 3，补 MOD-320、321、322。四线 1 → 3，补 MOD-325、326。独立储备 5 → 5（320～324 转指定，325、326 直接指定，新增储备 327～331），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- 一线 [#2240](https://github.com/oZlUche/packsoudc/pull/2240) 已交。770a15717 自测 460 套件 62583 项，871d8c2c2 仅补测试，专项 43 项。400 毫秒暂留候选，按请求所属代和批次防重，时间不能单独决定是否重复。地图屏及 level.reroll、level.remove、level.skip 留给一线正式接线。[#2254](https://github.com/oZlUche/packsoudc/pull/2254) 领 290。
- 二线 [#2262](https://github.com/oZlUche/packsoudc/pull/2262) 领 298。三线按 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 原号续接。[#2253](https://github.com/oZlUche/packsoudc/pull/2253) 单向图按玩家出发的正向可达步数解释，反向扩散值另列，不等同行动消耗。[#2256](https://github.com/oZlUche/packsoudc/pull/2256) 标明预估范围，精英、首领额外奖和券另计，不调掉率。[#2259](https://github.com/oZlUche/packsoudc/pull/2259) 搜索遭遇秒杀只记直接调用，不能据此宣称正常可触发。三卡交件，快速层待补。
- 四线 [#2247](https://github.com/oZlUche/packsoudc/pull/2247) 已补 94 项。[#2251](https://github.com/oZlUche/packsoudc/pull/2251) 保留直接改点与事件改点对旧内容的处理差异。事件内改精英后临时按普通战斗造敌、改战斗后照常无敌走过均只记现状。[#2257](https://github.com/oZlUche/packsoudc/pull/2257) 首访和再访按原样记录，原地重开分列。两卡均只存开关，不改宿主。已交检验线[核门禁再访](../qa/未解决区/QA-Entrust-Coverage.md#handoff-313)。[#2261](https://github.com/oZlUche/packsoudc/pull/2261) 领 318。
- [#2260](https://github.com/oZlUche/packsoudc/pull/2260) [主线确认修复边界](../qa/未解决区/QA-Entrust-Coverage.md#decision-266-295)，沿原单跟进。[#2249](https://github.com/oZlUche/packsoudc/pull/2249)、[#2250](https://github.com/oZlUche/packsoudc/pull/2250) 待独立复测通过。[#2230](https://github.com/oZlUche/packsoudc/pull/2230) 的导入文件仍待原持有人清理。本轮不合并开发候选。

<a id="dispatch313"></a>
## 12 月 18 日 · 战利品、门禁与休息点削箭

接 #2242。一线 3 → 3。二线 2 → 3，补 MOD-317。三线 0 → 3，补 MOD-314、315、316。四线 0 → 3，补 MOD-313、318、319。独立储备 5 → 5（313～317 转指定，318、319 直接指定，新增储备 320～324），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2240](https://github.com/oZlUche/packsoudc/pull/2240) 已有实现与窗口证据，按认领在手，待正式交件。无需补单。
- **二线**　[#2237](https://github.com/oZlUche/packsoudc/pull/2237) 已补全量结果。[#2248](https://github.com/oZlUche/packsoudc/pull/2248) 按分支记录交件，三个问题依次取 B、A、A。日志保留原命中顺序的 faith_item，已赐福可作附注。已奉时只查对应变体，缺失不跨神回退。未奉时沿用按 ID 排序后等概率择神，不因变体数量改权重。
- **三线**　[#2243](https://github.com/oZlUche/packsoudc/pull/2243) 的重叠领地双方禁入、[#2245](https://github.com/oZlUche/packsoudc/pull/2245) 的未知档回退和扣费先于后果、[#2246](https://github.com/oZlUche/packsoudc/pull/2246) 的满值截断及站定消耗均按原行为记录。若实图出现猎手困死，再附种子与路线移交检验。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 第 42 批已交，快速层待补，下一张 MOD-314。
- **四线**　[#2239](https://github.com/oZlUche/packsoudc/pull/2239) 未来若预告落点，应在隔离副本按选择时全部判定与后果顺序复演，不能只取首次抽样或固定取第二次。接续优先、即战获胜且未终局和未被会话拦截时按原流程传送，暂不加导入限制。[#2244](https://github.com/oZlUche/packsoudc/pull/2244) 无随机源或零值命中零权重、缺定义继续原流程均单列边界，保留新挂起原字段，不补 search_stage。[#2247](https://github.com/oZlUche/packsoudc/pull/2247) 随机有候选时说明随机，不能从无预告推断无可交物。非空包移除失败不得记作实交，后续仍给奖仅作构造风险，待正式配置复现。UID 留在对照证据。三卡仅存开关，暂不改宿主、界面或存档。
- [#2251](https://github.com/oZlUche/packsoudc/pull/2251) 继续原范围。[#2230](https://github.com/oZlUche/packsoudc/pull/2230) 仍有 222 个越界导入文件，沿[原留言](https://github.com/oZlUche/packsoudc/pull/2230#issuecomment-7848408137)待清理，不得取件。[#2108](https://github.com/oZlUche/packsoudc/pull/2108) 单侧图无选择时改记跳过，旧通过数不能覆盖该路径。[#2113](https://github.com/oZlUche/packsoudc/pull/2113) 快速层结果保留基线错误记录。
- **修复**　[#2249](https://github.com/oZlUche/packsoudc/pull/2249) 对应[破甲逐击账](../qa/未解决区/QA-Entrust-Coverage.md#qa-244-240)，原目标 [#2175](https://github.com/oZlUche/packsoudc/pull/2175)。[#2250](https://github.com/oZlUche/packsoudc/pull/2250) 对应[A11 到站揭示](../qa/未解决区/QA-Entrust-Coverage.md#decision-276)，原目标 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)。两者已认领，待交件与独立验收。[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 未通过项保留，读档备份沿[原移交](../qa/未解决区/QA-Entrust-Coverage.md#handoff-266)跟进。

<a id="dispatch305"></a>
## 12 月 18 日 · 猎手、探索经验与地图事件

接 #2228。一线 2 → 3，补 MOD-308。二线 2 → 3，补 MOD-306。三线 0 → 3，补 MOD-305、307、310。四线 0 → 3，补 MOD-309、311、312。独立储备 6 → 5（305～310 转指定，311、312 直接指定，新增储备 313～317），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2221](https://github.com/oZlUche/packsoudc/pull/2221) 使用 .prev 时维持本卡不归集、不写回，原券留原位。不要预收再延迟写。万神院迁移可能轮换掉可用备份，已[交检验核实](../qa/未解决区/QA-Entrust-Coverage.md#handoff-266)。全量对应 15feb2aae，清警告后为定向复跑。[#2240](https://github.com/oZlUche/packsoudc/pull/2240) 按原卡继续。
- **二线**　[#2237](https://github.com/oZlUche/packsoudc/pull/2237) 暂保留未知规模按原配置出图的行为，保留原请求和未识别标志，不新增拒绝或提示。沙漏无默认档就留空。接线时可用副本返回失败原因，先核原 last_error 消费者，不写共享章节。未复现的生成失败单列。
- **三线**　[#2229](https://github.com/oZlUche/packsoudc/pull/2229) 区分按 ID 对上的占比计数与可证实的持有物来源，同名 spoils 被计入时显式记差异，不调整掉率。[#2231](https://github.com/oZlUche/packsoudc/pull/2231) 记下固定段超额与保底不足，不补抽。[#2233](https://github.com/oZlUche/packsoudc/pull/2233) 以返回板为准，旧板与新板共享实例不当成两份收获，记录未放入件占号和基准高度。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 第 41 批已登记，下一张 MOD-305。
- **四线**　[#2227](https://github.com/oZlUche/packsoudc/pull/2227) 缺库不倾斜，沿用原容差，在副本复演。[#2230](https://github.com/oZlUche/packsoudc/pull/2230) **已交待清理**，b3f9dba15 夹带 222 个 .import 文件。原线仅在原 PR 排除自身引入的越界改动并核差异、复跑，未清理不得取件。复演保留原标签、等距档和预置敌人，差异只标注。[#2235](https://github.com/oZlUche/packsoudc/pull/2235) 截断不补，缺定义单列不计格，零倍率按原抽取记边界。三卡均只存开关。[#2239](https://github.com/oZlUche/packsoudc/pull/2239) 仍归四线，不追加入手范围。
- **检验**　[#2238](https://github.com/oZlUche/packsoudc/pull/2238) 按[既定距离规则](../qa/未解决区/QA-Entrust-Coverage.md#decision-276)确认 A11 到站揭示，不要求悬停。尚无修复验收。[#1932](https://github.com/oZlUche/packsoudc/pull/1932) 旧候选与 [#2232](https://github.com/oZlUche/packsoudc/pull/2232)、[#2234](https://github.com/oZlUche/packsoudc/pull/2234)、[#2236](https://github.com/oZlUche/packsoudc/pull/2236)、[#2241](https://github.com/oZlUche/packsoudc/pull/2241) 设计更新均不恢复暂停角色，不续派、不预留。

<a id="dispatch298"></a>
## 12 月 18 日 · 敌人配装、战利品与地图事件

接 #2219。一线 2 → 3，补 MOD-299。二线 2 → 3，补 MOD-298。三线 0 → 3，补 MOD-300、301、302。四线 1 → 3，补 MOD-303、304。独立储备 5 → 6（298～302 转指定，303、304 直接指定，新增储备 305～310），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2208](https://github.com/oZlUche/packsoudc/pull/2208) 已交。文件坏值只停对应项，开发注入保留 MOD-12、14 原回退和优先级，两种来源分别记明。暂不统一旧注入，不追加玩家设置页。[#2221](https://github.com/oZlUche/packsoudc/pull/2221) 已认领，等正式读档交件。
- **二线**　[#2224](https://github.com/oZlUche/packsoudc/pull/2224) 按分支交件。上限截断的负差额按现有信号记入信力，单列被动截断，不解释成主动支付或新规则。体力归零与整局结束分开，未结束时保留 fill 补满行为，不能借此复活已结束的局。无请求值就标未知，不倒推，不迁移原扣费入口。
- **三线**　[#2220](https://github.com/oZlUche/packsoudc/pull/2220) 共用侵蚀随机流时只认隔离副本实走，单效果才给预测。[#2222](https://github.com/oZlUche/packsoudc/pull/2222) 按生成器摘传送边后的结果核覆盖，直调保留作差异对照。[#2225](https://github.com/oZlUche/packsoudc/pull/2225) 的手绘图往返交[检验线](../qa/未解决区/QA-Entrust-Coverage.md#handoff-295)分辨输入限制和真实丢失。接 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 的待单留言，按表从 MOD-300 开始。
- **四线**　[#2218](https://github.com/oZlUche/packsoudc/pull/2218) 无冻结键先拒选，空结果保留。只在正式进入事件时按原入口冻结，不在预览补调 set_pending。手抹键后 ensure 现抽仅作旧档风险线索，待找到可达存档再判断。多笔定价沿用末笔展示，演示数据不改正式价格。[#2223](https://github.com/oZlUche/packsoudc/pull/2223) 暂停仍记行为，经验无新增，快照来源与当前信仰分别标明，沿用同池。读回不能唯一配对时留空并标原因，不按行号硬配、不补发。两卡只存开关，不存推导明细。[#2227](https://github.com/oZlUche/packsoudc/pull/2227) 已认领。
- [#2226](https://github.com/oZlUche/packsoudc/pull/2226) 设计更新不改变角色派单范围。保留此前暂停与原归属。未追加增线请求。

<a id="dispatch292"></a>
## 12 月 18 日 · 侵蚀、格阵、赐福与事件池

接 #2211。一线 3 → 3。二线 2 → 3，补 MOD-294。三线 0 → 3，补 MOD-292、293、295。四线领 MOD-289 后 1 → 3，补 MOD-296、297。独立储备 5 → 5（292～296 转指定，297 直接指定，新增储备 298～302），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2208](https://github.com/oZlUche/packsoudc/pull/2208) 仍按原卡认领。[#2217](https://github.com/oZlUche/packsoudc/pull/2217) 已沿[附魔原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-enchant-265)补证。正常抓取先摘牌，重复松手不再附魔。P2 限于来源错误或虚报已摘牌的接口路径。正式接入时须验证手持牌的实际身份和摘取结果，不能只信空来源，保留合法摘牌路径。[#2188](https://github.com/oZlUche/packsoudc/pull/2188) 仍为候选，待接入复验，不把接口对照报成玩家复制。
- **二线**　[#2198](https://github.com/oZlUche/packsoudc/pull/2198) 已补全量。[#2213](https://github.com/oZlUche/packsoudc/pull/2213) 按分支记录收件。沿 FusionResolve._pick，异神非双武器依次看当前信仰、定价、神 ID 文本，不能看拖动顺序。异神双武器仍禁合。改信使原预览失效，即使产物碰巧相同也须重核择神与警告后重新确认。界面与实物提交留给一线。
- **三线**　[原线请求](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7846468513) 对应 [#2212](https://github.com/oZlUche/packsoudc/pull/2212)、[#2214](https://github.com/oZlUche/packsoudc/pull/2214)、[#2215](https://github.com/oZlUche/packsoudc/pull/2215)，三份均收，快速层按卡补记。战记按倒下的一方归类。百分数按各调用路径的定点取整记账，不强行抹平一单位差。猎手切图需重装度量，坐标注入前按步数，实际地图屏时机未测。三项均作接线提示。
- **四线**　[#2210](https://github.com/oZlUche/packsoudc/pull/2210) 和 [#2216](https://github.com/oZlUche/packsoudc/pull/2216) 以分支交件为准。献祭满额可提示信仰记录的原始点数及「经验 +0」，超出部分不退件，经验显示原入口取整后的整数。组事件按 fill_groups 实况记录，预写项不预扣组配额，组抽取不套普通事件上限，超额和再次铺图补入空点单列。实际规则未配组，构造结果不改变正式规则，不对原图二次铺组。两张卡仅保存开关，不另存明细。[#2218](https://github.com/oZlUche/packsoudc/pull/2218) 已领，接 MOD-291 后再按表接续。[#2100](https://github.com/oZlUche/packsoudc/pull/2100) 补测仍按原答复和 MOD-214 处理。
- **范围**　仅通用机制，T33 继续暂停。DEV-20261217-R65 已完成，无新线。两项巡检继续共用本节与发布表。

<a id="dispatch285"></a>
## 12 月 18 日 · 战记、猎手感知、事件布点与奖励

接 #2201。一线领 MOD-211 后 2 → 3，补 MOD-290。二线交 MOD-253，3 → 3。三线 0 → 3，补 MOD-285、286、287。四线领 MOD-283 后 0 → 3，补 MOD-288、289、291。独立储备 2 → 5（285、286 转指定，新增 292～296），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2191](https://github.com/oZlUche/packsoudc/pull/2191) 已交，[#2208](https://github.com/oZlUche/packsoudc/pull/2208) 认领遭遇设置。万神院目录沿用 MOD-29 的注入和双向更新。正式来源沿 MOD-04 的有效配置，在宿主开窗和返回时重读，目录不另存开关。L1-23 原入口无配置时保持旧行为。正式接线待宿主具备两端接口再排，不扩进 MOD-211。
- **二线**　[#2198](https://github.com/oZlUche/packsoudc/pull/2198) 按分支交件记录收件，PR 正文仍写编码中。MOD-253 按派发时现值作状态判断，同侧变化可重复匹配。匹配次数、冷却阻挡与实发次数分列。同刻先降后回按求值时实况记，不改成越线一次或事件快照，不取消开场冷却。
- **三线**　[原会话续排](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7845803289)。[#2200](https://github.com/oZlUche/packsoudc/pull/2200)、[#2203](https://github.com/oZlUche/packsoudc/pull/2203)、[#2205](https://github.com/oZlUche/packsoudc/pull/2205)、[#2206](https://github.com/oZlUche/packsoudc/pull/2206) 已交，快速层按原记录补。按[难度落地记录 360](../../reports/360-difficulty-a0-a12-landing.md)及 DifficultyMap.upgrade_bosses，A10～12 两个键对应守誓徽记和永动摆心。[#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的物品库缺定义，按原约定只换称号，不补造、不改成近似物品，不重复追加。浮窗读已见集合，pending 保留，实际写入时机[交检验对照](../qa/未解决区/QA-Entrust-Coverage.md#handoff-276)。普通边和传送边同端点仅作待核线索。
- **四线**　[#2199](https://github.com/oZlUche/packsoudc/pull/2199) 档位不足、无敌人沿原入口记空持有键。普通池已有同件时记录来源，不删既有物，不重复投。持有与掉落分记，候选读回需保留幂等信息。胜场标识须区分同局同点再次开战，猎手需带实例和场次，不能单用局号和点号。[#2204](https://github.com/oZlUche/packsoudc/pull/2204) 记录合格同档权重占比及全零时的等概率回退，揭示后只说件数和保底规则，不标具体件，明细不落档。[#2207](https://github.com/oZlUche/packsoudc/pull/2207) 沿 ZoneRules 首点危险级别，中危仅展示，绕区外连通只作说明，区内断开照原判，明细不落档。[#2210](https://github.com/oZlUche/packsoudc/pull/2210) 已领。[#2096](https://github.com/oZlUche/packsoudc/pull/2096) 后补记录沿原授券规则，关项不追补，不清已得计数。实物按战败保留规则处理，按档、局、核心点去重。[#1928](https://github.com/oZlUche/packsoudc/pull/1928) 仅保留已有记录，不再续派。
- **范围与检验**　[#2202](https://github.com/oZlUche/packsoudc/pull/2202)、[#2209](https://github.com/oZlUche/packsoudc/pull/2209) 为未定稿设计更新，不恢复停派。一次增线批次 R65 已完成。原检验单 [244、240](../qa/未解决区/QA-Entrust-Coverage.md#qa-244-240) 与 [265](../qa/未解决区/QA-Entrust-Coverage.md#handoff-265) 继续跟进。此次仅静态核对，不以候选自测代替独立复验。

<a id="dispatch282"></a>
## 12 月 18 日 · 地图来源与守卫读回

接 #2197。一线 3 → 3。二线领 MOD-253 后 2 → 3，补 MOD-282。三线领 MOD-276 后 2 → 3，补 MOD-284。四线领 MOD-275 后 2 → 3，补 MOD-283。独立储备 5 → 2（285、286），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

[#2187](https://github.com/oZlUche/packsoudc/pull/2187) 已补全量自测记录，[#2198](https://github.com/oZlUche/packsoudc/pull/2198) 是二线续接。三线[已答复](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7845174221)。四线 [#2196](https://github.com/oZlUche/packsoudc/pull/2196) 按分支交件记录收件。守卫倒下或增援撤销后只读现状，不重选。关闭布点不追溯撤除既有标记，清除须显式调用。去掉候选后逐出生点到每个核心的可达性已足够，不替代全图校验。种子、守卫、联动、增援和核心登记仅用于候选读回核对，以地图当前状态为准，不另加正式存档来源。必经路只有构造样例，发条沙漏实局未测。

<a id="dispatch276"></a>
## 12 月 18 日 · 地图与搜索服务、普通选牌接线

接 #2189。一线 2 → 3，补 MOD-281。二线 3 → 3。三线 0 → 3，补 MOD-276～278。四线 1 → 3，补 MOD-279、280。独立储备 3 → 5（276～278 转指定，新增 282～286），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **一线**　[#2174](https://github.com/oZlUche/packsoudc/pull/2174) 借包停用后不轮询、不强制重摆中途操作的页面。下次刷新按最新设置同步，提交仍须重验，拒绝时保住自有物品。保留只用于测试的 Mod16LoanHost，不从正式入口调用。[#2191](https://github.com/oZlUche/packsoudc/pull/2191) 已领 MOD-29，后续 281 只取 [#2150](https://github.com/oZlUche/packsoudc/pull/2150) 独立模块，不改角色效果。
- **二线**　按 [#2187](https://github.com/oZlUche/packsoudc/pull/2187) 分支交件记录收 MOD-246。保留缺耐力期间继续累计、付款后清零的现行规则，不额外给收益。明细区分蓄力不足、次数已尽与资源不足，旧事件缺证标未知。两份记录可串接并逆序解除，原 trace 只转发一次。正式常开前仍需量长战开销，装晶石免耐力分支未覆盖。
- **三线**　[待单记录 33](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7844619882) 为原线续接，先领 MOD-276。[#2190](https://github.com/oZlUche/packsoudc/pull/2190) 总重按整板最后取整，单件脚注之和不作总重。[#2192](https://github.com/oZlUche/packsoudc/pull/2192) 读档只查现状，不因缺标记重删节点。[#2194](https://github.com/oZlUche/packsoudc/pull/2194) 的 384 组落点对照不涵盖随身物与完整容器筛选。三卡快速层待补。
- **四线**　[#2188](https://github.com/oZlUche/packsoudc/pull/2188) 保留原覆盖确认流程，明示将替换旧附魔；同局同来源、同一 UID 且位置、方向、内容及目标都未变才能沿用凭据。错源或移除失败不得写附魔，停明细也要保留原子性。凭据不存档。见[附魔检验移交](../qa/未解决区/QA-Entrust-Coverage.md#handoff-265)。[#2193](https://github.com/oZlUche/packsoudc/pull/2193) 坏预设明确报错，不重抽；精英留箱仍由战后处理。节点与内容种子不匹配时旧登记失效。档位与皮肤以节点为准，独立样例可序列化登记，正式存档不加第二份权威记录。
- **独立检验**　[#2195](https://github.com/oZlUche/packsoudc/pull/2195) 的[两项 P2](../qa/未解决区/QA-Entrust-Coverage.md#qa-244-240) 均待修复。回放单独更新上限，不能额外触发资源规则；破甲明细分列耗甲与抵消，保持实际扣血不变。沿原单跟进，不计开发队列。

<a id="dispatch269"></a>
## 12 月 18 日 · 背包准入、跨场体力与地图布点

接 #2181。一线 3 → 3。二线 2 → 3，补 MOD-272。三线 0 → 3，补 MOD-269～271。四线领 MOD-265 后 0 → 3，补 MOD-273～275。独立储备 4 → 3（269～272 转指定，新增 276～278），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **三线**　[待单记录 32](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7844014477) 是同号续接。[#2180](https://github.com/oZlUche/packsoudc/pull/2180) 实例固定价按现行逻辑优先，保险箱估值另列未测。[#2183](https://github.com/oZlUche/packsoudc/pull/2183)、[#2184](https://github.com/oZlUche/packsoudc/pull/2184) 区分局外发号和局内静态号前移。真实恢复要防撞号，只读预演不得改变原号段，不能在正式运行时把共享计数器调回去。[#2185](https://github.com/oZlUche/packsoudc/pull/2185) 在已开局地图只读已定结果，缺上下文不重掷。四份候选快速层待补，先领 MOD-269。
- **四线**　以 [#2178](https://github.com/oZlUche/packsoudc/pull/2178)、[#2182](https://github.com/oZlUche/packsoudc/pull/2182) 分支交件为准。独一道具缺表或缺定义时不放行，保留 no_def 等原因。可靠 UID 合并同件，敌人仅在同一节点同一份清单内按下标核对，无 UID 的旧店档单列不确定来源，不将保守计数显示为确切件数。领取前复核只返回资格，由调用方发放。完整局档、开店前后去重仍待验证。地面有原落点就沿用，只有自动选点才避面板。拾起重放按原规则重置斜度，缺定义的落点不借给其他件。诊断明细不入档，只存开关。首帧避让和画面弹开未验。
- **开锁**　[#2186](https://github.com/oZlUche/packsoudc/pull/2186) 沿用原规则。走满本段多出的时间不结转，动画期间锁住离开，结束后只交回一次。允许离开时清进度，回到未开箱点从零开始，不新增离屏存档，明细不入档，只存开关。实际动画、Esc 操作和精英箱完整流程留一线接线核验。
- **二线**　[#2175](https://github.com/oZlUche/packsoudc/pull/2175) 补报 459 套件、62519 项自测通过。后续 `6f32700f5` 调整工具时刻换算与表格，未改逐击账。该次全量不覆盖新工具，后续按最新头核表，不能代替[破甲显示独立复验](../qa/未解决区/QA-Entrust-Coverage.md#handoff-261)。[#2187](https://github.com/oZlUche/packsoudc/pull/2187) 已领 MOD-246。[#2014](https://github.com/oZlUche/packsoudc/pull/2014) 补记快速层结果，按原裁决先核释放两份原料后的净容量，不重发合成卡。

<a id="dispatch268"></a>
## 12 月 18 日 · 稀有资源点留取

接 #2179，三线认领 MOD-261 后 2 → 3，补 MOD-268。一、二、四线各 3 → 3。独立储备 5 → 4（269～272），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

[三线待单已答](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7843529843)，[#2180](https://github.com/oZlUche/packsoudc/pull/2180) 为同号续接。按原序完成估值、包架和永久词条后再接稀有资源点。不改开局地图宿主或产物表。

<a id="dispatch261"></a>
## 12 月 18 日 · 物品估值、宝箱开锁与旧档归集

一线 2 → 3，补 MOD-266。二线 2 → 3，补 MOD-267。三线 0 → 3，补 MOD-261、262、263。四线 1 → 3，补 MOD-264、265。独立储备 5 → 5（261～265 转指定，新增 268～272），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **三线**　[待单记录 31](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7843140920) 为续接，先领 MOD-261。[#2171](https://github.com/oZlUche/packsoudc/pull/2171) 的同刻前生命只按可靠变动记录还原，[#2173](https://github.com/oZlUche/packsoudc/pull/2173) 的倍率需有原规格，[#2176](https://github.com/oZlUche/packsoudc/pull/2176) 旧记录缺派发序号时只分类、不猜伤害归属。缺证标未知，不重跑战斗补历史。快速层结果沿各卡补记。
- **一线**　[#2157](https://github.com/oZlUche/packsoudc/pull/2157) 的 forge.ready 双语提示可用。出牌槽只显示引用，实际从背包或地面拖动。[#2177](https://github.com/oZlUche/packsoudc/pull/2177) 对未取、手取、回图及断写重试定向通过，留原单待合流再验。多等约 14 帧仅为单次观察，脚本应等叠层就绪并设超时，不能据此认定编译退化。MOD-265 只核附魔使用。MOD-266 按 [#2161](https://github.com/oZlUche/packsoudc/pull/2161) 已交接口取件，不叠加其他存档候选。
- **二线**　[#2175](https://github.com/oZlUche/packsoudc/pull/2175) 暂按开战前明确启用或开发诊断挂账，沿用候选开关键。未采集的场次战后只能显示已有事件。正式常开前先量同种子长战的耗时、峰值内存和记录条数，核随机流与结果一致。破甲多扣须单列，区分实际扣甲、折算吸收、应落血、实际掉血和过量。证据不足时不给精确值，见[检验移交](../qa/未解决区/QA-Entrust-Coverage.md#handoff-261)。
- **四线**　[#2169](https://github.com/oZlUche/packsoudc/pull/2169) 保留最高武器决定空间，负层不转出也不倒扣致命，系统、携带、当场分列。[#2172](https://github.com/oZlUche/packsoudc/pull/2172) 首印只启冷却，非元素或原印耗尽也可能耗冷却但不补层，按现行行为记录。窗口净变化可含并发反应，须和实际回响补层分开，无法对应时标未知。两卡只存开关，明细不进正式存档。

<a id="dispatch256"></a>
## 12 月 18 日 · 战斗结局、独一道具与地面布局

一线 3 → 3，二线 3 → 3。三线 0 → 3，补 MOD-256、257、258。四线 1 → 3，补 MOD-259、260。独立储备 3 → 5（256～258 转指定，新增 261～265），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。交件与独立验收分列。

- **三线**　[第 30 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7842465176) 为原线续接，先领 MOD-256。[#2162](https://github.com/oZlUche/packsoudc/pull/2162) 没有可见伤害不等于没掷暴击。[#2165](https://github.com/oZlUche/packsoudc/pull/2165) 仅凭战报不能点名庇护来源。[#2166](https://github.com/oZlUche/packsoudc/pull/2166) 按层减至零与绝对到期分列。[#2168](https://github.com/oZlUche/packsoudc/pull/2168) 没有内部日志只认通知类型，同源同刻嵌套若无法唯一关联，保留未知。四卡均为候选，快速层待补。
- **二线**　按 [#2161](https://github.com/oZlUche/packsoudc/pull/2161) 分支交件记录收 MOD-228。接线时先完成正常读档和校验，确认可写且有实际归集才提交一次，禁止在 from_dict 内写盘或再归集一遍。拒收的摞保留原处，写失败回退并提示「部分券未收进券夹，原物已保留」，无变化不写。沿用 [stack_count](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/inventory/item_instance.gd) 缺省及非正数按 1，异常值记诊断，不额外补发。交接前核实物减少量与券夹增量一致。
- **四线**　[#2163](https://github.com/oZlUche/packsoudc/pull/2163) 保持先结自然回复再判坚持到期、后跑同刻规则的顺序。救回再倒可单列，只有正生命降到零才记归零，零血再受击不重复计。[#2167](https://github.com/oZlUche/packsoudc/pull/2167) 预览只读，正式接线由一线复用纯计算，不能调用会改状态的冷却提交。缺耐跳过仍排期，同刻多件按真实出手顺序逐次取寒冷层数，无证据不指认具体武器。只存开关。真实信仰整局与真实急速来源尚未覆盖，不扩为角色单。
- **一线**　[#2157](https://github.com/oZlUche/packsoudc/pull/2157) 的自动档保护沿原 P1 等交件与独立复验。MOD-265 仅为使用现有铸牌的储备，和铸造及自动档写入分开。一次增线 DEV-20261217-R65 已完成，不重发。

<a id="dispatch253"></a>
## 12 月 18 日 · 资源阈值、攻击改型与元素回响

接 #2160 发布后的认领。二线领 MOD-228 后 2 → 3，补 MOD-253。三线领 MOD-248 后 2 → 3，补 MOD-254。四线领 MOD-247 后 2 → 3，补 MOD-255。一线仍为 3。独立储备 5 → 3（253～255 转指定，新增 258，现有 256～258），已预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **二线**　[#2161](https://github.com/oZlUche/packsoudc/pull/2161) 已首推认领。MOD-253 接在 246 后，只查真实事件触发的规则，不改资源池或回放。[#2156](https://github.com/oZlUche/packsoudc/pull/2156) 的上限差异仍走检验线。
- **四线**　[#2159](https://github.com/oZlUche/packsoudc/pull/2159) 已交，[#2163](https://github.com/oZlUche/packsoudc/pull/2163) 已领 MOD-247。来印被反应消耗完时记反应，木棍可作跳过对照，不能据此声称实测了装载杖跳过。轮间实隔取下轮首次出手时刻减本轮末次出手时刻，下一次出手减 ready_at 另记延迟，前者含寒冷影响。只存开关，同刻同色来源不唯一时不强归给杖。
- **三线**　[已答复第 29 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7841963261)，随后 [#2162](https://github.com/oZlUche/packsoudc/pull/2162) 已首推认领 248，依次接 249、250、254。原增线批次不重复请求。

<a id="dispatch248"></a>
## 12 月 18 日 · 暴击、庇护、状态与出手时序

一线领 237 后 3 → 3，二线交 224 后 3 → 3。三线 0 → 3，补 MOD-248、249、250。四线 1 → 3，补 MOD-251、252。独立储备 3 → 5（248～250 转指定，新增 253～257），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **一线**　[检验报告](../../reports/testing/2026-12-18-qa-staff-elite-221.md)确认 [#2143](https://github.com/oZlUche/packsoudc/pull/2143) 的 1eb6799f1 在实际禁止写入下通过新建与删除定向复验。读取与删除共用的 open 提示在与 [#2129](https://github.com/oZlUche/packsoudc/pull/2129) 合流时只保留一处，并复测两种入口。合流树未验，开发候选不合。[#2157](https://github.com/oZlUche/packsoudc/pull/2157) [两轮自测](https://github.com/oZlUche/packsoudc/blob/ed26fce627e80e37c133e5199a0bb24bc89e1827/docs/collaboration/推进/工作中/claude-1/MOD-237-evidence/qa_rerun.txt)已见成品 UID 10、继承 33，按在手，铸牌 P1 等正式交件和复测。
- **二线**　按 [#2150](https://github.com/oZlUche/packsoudc/pull/2150) 分支交件记录收 224。升级选牌窗先展示再允许提交，未展示不代抽。刷新后旧请求过期，即使新组有同名牌也不迁移。跳过连点复用原请求号，等结果返回并展示新一轮才取新报价。接 MOD-228。
- **三线**　[第 29 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7841554712) 仍是原会话，接 MOD-248。[#2153](https://github.com/oZlUche/packsoudc/pull/2153) 同刻顺序只能推断反伤来源，关联不唯一记未知。[#2154](https://github.com/oZlUche/packsoudc/pull/2154) 的阻疗截取与实际少回分开，标签样本为构造。[#2156](https://github.com/oZlUche/packsoudc/pull/2156) 的资源快照和日志上限差异已[交检验线](../qa/未解决区/QA-Entrust-Coverage.md#handoff-248)。[#2148](https://github.com/oZlUche/packsoudc/pull/2148) 已撤回指名清除衰竭的误报。
- **四线**　[#2151](https://github.com/oZlUche/packsoudc/pull/2151) 以本件正在执行的规则为归属，找不到记 other，取用只关联真正得到加成的第一包。保留 empty 供核对，默认展示可过滤。[#2155](https://github.com/oZlUche/packsoudc/pull/2155) 按原 ConvertStatus.apply 记录换算，以原层数算请求，非复制且实扣为零则不转，复制保留原层。部分保底另列实扣与实际新增，不改公式或推定设计意图。缺分解证据时保留合并原因，不把全部差额断作反应。两项只存开关。[#2159](https://github.com/oZlUche/packsoudc/pull/2159) 只做已编译的出手顺序，双杖显示偏差仍由[原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-232-221)跟进。
- 本批仅通用机制，既有候选缺测和快速层待补分列。DEV-20261217-R65 已用，未追加请求。

<a id="dispatch241"></a>
## 12 月 18 日 · 反伤、治疗与多轮出手

一线 4 → 4，下一张仍为 237。二线 2 → 3，补 MOD-246。三线 0 → 3，补 MOD-241、242、244。四线领 239 后 0 → 3，补 MOD-243、245、247。独立储备 4 → 3（241～244 转指定，新增 248～250），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **存档**　一线 [#2143](https://github.com/oZlUche/packsoudc/pull/2143) 有代码与复跑记录，仍按在手。权限探针实际可写，不能用成功删除证明断写已保护，见[复验范围](../qa/未解决区/QA-Entrust-Coverage.md#handoff-241)。交后先接铸牌自动档 237，不跨单改共享入口。二线 [#2141](https://github.com/oZlUche/packsoudc/pull/2141) 已补记录，[#2150](https://github.com/oZlUche/packsoudc/pull/2150) 领 224。
- **三线**　[第 28 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7840912007)为原会话，[#2145](https://github.com/oZlUche/packsoudc/pull/2145)、[#2147](https://github.com/oZlUche/packsoudc/pull/2147)、[#2148](https://github.com/oZlUche/packsoudc/pull/2148) 三份候选已交。先接 241。无出处伤害保留「其他」，来源不明量是其中一部分，不能再加进总数。反应伤害、反击与护甲的真实战例缺口保留，不能用相邻测试代表已覆盖。
- **衰竭**　按 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 固定版本查到 [RemoveStatus](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/effects/remove_status.gd#L19) 单项移除也走 take。[remove_buff_stacks](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/combatant_runtime.gd#L499) 对 system 直接返回 0，[衰竭定义](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/overtime_rules.gd) 标为系统层。静态核对未支持指名可清除的推断，不另开修复单。
- **四线**　[#2142](https://github.com/oZlUche/packsoudc/pull/2142) 休眠杖即使保留基础效果，也按原编译的实际参与集合判装载。同序沿用较大 UID，不加键。明细按当前编译现算，不进档。候选列表与实际归属分开，无可用编译结果时不得把候选说成已装载。界面差异交检验线核对。
- **调用链**　[#2146](https://github.com/oZlUche/packsoudc/pull/2146) 的连带或附魔驱动只见于构造样本，保留为配置风险，不新增内容或改左邻规则。左空与左邻不参战在预览分列，实际都可记 no_callee。响应沿用原链限制。接线复用宿主场次标识，读回不重跑，独立候选不自行扩充正式存档。[#2149](https://github.com/oZlUche/packsoudc/pull/2149) 已交 238，[#2151](https://github.com/oZlUche/packsoudc/pull/2151) 领 239。
- **元素印**　按原规则区分 n − N 的来印余量和反应效果另加的层数，保底导致的实际扣层另列。平局按 ELEMENTS 原序，免疫直接记 immune，不预测 N。只存开关，明细不入档。快速层结果待补，免疫与元素体的预测仍缺实测。
- 本轮只接续通用机制。DEV-20261217-R65 已使用，不再请求增线。

<a id="dispatch233"></a>
## 12 月 18 日 · 铸牌自动档与战斗结算核对

一线领 221 后 3 → 4，补 MOD-237。二线 2 → 3，补 MOD-240。三线 0 → 3，补 MOD-233、234、236。四线 0 → 3，补 MOD-235、238、239。独立储备 4 → 4（233～236 转指定，新增 241～244），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **P1 铸牌自动档**　[#2140](https://github.com/oZlUche/packsoudc/pull/2140) 已复现扣料、熄炉后重读无成品。[#2128](https://github.com/oZlUche/packsoudc/pull/2128) 仍归二线，送测 c0420ac6f 到 98f372d48 仅改工作记录。由一线在 [#2143](https://github.com/oZlUche/packsoudc/pull/2143) 新建与删除保护交出后先接 [MOD-237](发布/模块化核查与分批改造.md#m237)，再接 27，均独立起步。[#2129](https://github.com/oZlUche/packsoudc/pull/2129) 读取保护只认可已验的按钮路径。关辅助提示仍拦断写，保留同位菜单继续，不把未落盘的 999 金当成关游戏后能恢复。局中直调同位替换实例另记边界。
- **二线**　[#2141](https://github.com/oZlUche/packsoudc/pull/2141) 已交。保持整理键一次操作，内部先试排，复核失败给原因。换排法时与布局一次写入，写失败都退回。跨页停用拒绝整仓，仍可显式选当前页。[#2106](https://github.com/oZlUche/packsoudc/pull/2106) 调价 92 到 184 属注入。种子 7 四局均撤离，游侠长线省 13 秒，单个种子不改价格。
- **三线**　[第 27 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7840156311)为原会话。[#2134](https://github.com/oZlUche/packsoudc/pull/2134)、[#2136](https://github.com/oZlUche/packsoudc/pull/2136)、[#2137](https://github.com/oZlUche/packsoudc/pull/2137) 已交，先领 233。顶替不得把随身件挤出棋盘。保留基础层不算真正休眠，缺样本列未覆盖。耐力跳过无原因记未知，固定对手的 2 次与 0 次对照不外推全部敌人。
- **四线**　[#2130](https://github.com/oZlUche/packsoudc/pull/2130) 非有限数或非数值按无加成处理，停加成保留绑定但不调用。分账只在内存，卖货、补款沿用原入账路径，不扩统计。[#2135](https://github.com/oZlUche/packsoudc/pull/2135) 直调原因记未知，明细不入档。独立副本可先监听，保留其他连接顺序、标志和次数，宿主不得擅自拆装公共监听。嵌套累计待核实际消费者后再判。
- **临时层**　[#2139](https://github.com/oZlUche/packsoudc/pull/2139) 以显式选择为准。仍选大地但暂失效才休眠，主动选择不奉神或其他神按原 select_faith 清除，成交售出也清，不退次数。不要把主动退出后重挂作为验收预期。读回不得依赖注册先后复活已清层，差异保留原卡，先不改公共读档。[#2142](https://github.com/oZlUche/packsoudc/pull/2142) 已领 232，原归属不变。
- [#2138](https://github.com/oZlUche/packsoudc/pull/2138) 为设计资料，不解除角色暂停。DEV-20261217-R65 已用，本批不再增线。

<a id="dispatch227"></a>
## 12 月 18 日 · 装备摆放、耐力与实战效果

一线领 207 后 5 → 4，下一张 221。二线 2 → 3，补 MOD-228。三线 0 → 3，补 MOD-227、230、231。四线 1 → 3，补 MOD-229、232。独立储备 3 → 4（227～229 转指定，新增 233～236），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- 一线 [#2105](https://github.com/oZlUche/packsoudc/pull/2105) 已交。倍率按本局难度快照恢复，普通设置仍按原生效时点。暂沿用保留键，不在本卡增设正式字段或接入猎手、试炼。[#2129](https://github.com/oZlUche/packsoudc/pull/2129) 已领读取保护，开发自测不替代独立复验。交后按原顺序先做 [MOD-221](发布/模块化核查与分批改造.md#m221)，新建与删除失败保护单独验证。
- 二线 [#2128](https://github.com/oZlUche/packsoudc/pull/2128) 已交。接线时三槽只引用原容器里的三件实物，提交前核对互异身份和当前位置。先在扣料后的副本验证交付，成品牌优先入棋盘、其次地面，两处皆不可收则保留材料与炉。成品、材料、熄炉一起保存，写失败整次退回。铸牌属于当次操作，确认时重查有效开关，不另冻整趟。附魔按字段语义比对 5 和 5.0，不批量改写旧档。
- 三线[第 26 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7839606555)是原会话。[#2124](https://github.com/oZlUche/packsoudc/pull/2124)、[#2125](https://github.com/oZlUche/packsoudc/pull/2125)、[#2127](https://github.com/oZlUche/packsoudc/pull/2127) 三份候选已收。参战编辑沿用明确目标值和冻结边界，同名服务不静默替换，回退要区分合法空值与失效。先接 227，随后用实战核邻接与耐力。各卡独立开工，230 和 232 仅读同一编译入口，不互相取件。
- 四线 [#2122](https://github.com/oZlUche/packsoudc/pull/2122) 换包按原规则允许普通锁定件带锁落地，钉住限制照旧。无位预览拒绝，写失败恢复两包及置入序号。[#2126](https://github.com/oZlUche/packsoudc/pull/2126) 只读档拒改收藏，可写档确认时保存，失败回退。锁与收藏都命中时按锁计一次。停角标不关收藏筛选或出售保护。[#2130](https://github.com/oZlUche/packsoudc/pull/2130) 已领进账分账。
- 仅安排通用机制。[#2131](https://github.com/oZlUche/packsoudc/pull/2131) 不作为角色解禁依据。增线批次 DEV-20261217-R65 已使用，储备不再触发增线。

<a id="dispatch220"></a>
## 12 月 18 日 · 删档保护与通用模块隔离

一线 4 → 5，因删档风险在 207 后加 MOD-221。二线 2 → 3，补 MOD-224。三线 0 → 3，补 MOD-220、222、223。四线 1 → 3，补 MOD-225、226。独立储备 1 → 3（220 转指定，新增 227、228、229），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- 一线 [#2105](https://github.com/oZlUche/packsoudc/pull/2105) 仍按认领。[#2121](https://github.com/oZlUche/packsoudc/pull/2121) 验证两轮续玩与三场实战的倍率，[#2093](https://github.com/oZlUche/packsoudc/pull/2093) 五场身份、重报和缺项补写通过，追踪打开后退出 134 仍待查。[#2097](https://github.com/oZlUche/packsoudc/pull/2097) 新档创建失败仍切位，按 [MOD-221](发布/模块化核查与分批改造.md#m221) 改为失败保留原档与设置，读取另按 207。[#2109](https://github.com/oZlUche/packsoudc/pull/2109) 旧板和 [#2094](https://github.com/oZlUche/packsoudc/pull/2094) 限容量用例保留，尚未证实自然流程丢件。
- 二线 [#2116](https://github.com/oZlUche/packsoudc/pull/2116) 交件。沿用重名规则，序号过期且有歧义时拒绝。设施可达时停编辑可只读查看，不绕过设施资格。删除正在套用的收藏只解除 active，不清锅，写失败还原列表及 active。
- 三线 [第 25 次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7838994422) 是原会话。[#2112](https://github.com/oZlUche/packsoudc/pull/2112)、[#2115](https://github.com/oZlUche/packsoudc/pull/2115)、[#2117](https://github.com/oZlUche/packsoudc/pull/2117)、[#2120](https://github.com/oZlUche/packsoudc/pull/2120) 已交。旧实例误删与救援增页沿原检验单查，先领 220，不等复验。
- 四线 [#2113](https://github.com/oZlUche/packsoudc/pull/2113)、[#2118](https://github.com/oZlUche/packsoudc/pull/2118) 已交，[#2122](https://github.com/oZlUche/packsoudc/pull/2122) 领 217。包架接不全整次拒绝，写失败退回棋盘和包架，空板与主动放弃用 kind 区分。不动 begin，不恢复已撤按钮。同容器同定义 ID 才算同类，批量跳过钉住件并列明，按明确目标值提交，旧单拒绝。停批量时原锁保留，单件仍可用，不增加战中操作。
- 本批只做通用机制。[#2119](https://github.com/oZlUche/packsoudc/pull/2119) 的规划变动不增加角色派单，原暂停范围不变。DEV-20261217-R65 已用，不追加增线请求。

<a id="dispatch218"></a>
## 12 月 18 日 · 整包搬动与收藏切档

一线 4，二线 3。三线领 212 后 2 → 3，补 MOD-218。四线领 210 后 2 → 3，补 MOD-219。独立储备 3 → 1（220），预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

[#2111](https://github.com/oZlUche/packsoudc/pull/2111) 后确认 [#2112](https://github.com/oZlUche/packsoudc/pull/2112) 与 [#2113](https://github.com/oZlUche/packsoudc/pull/2113) 各自首推认领，均为原开发线程。三线接 213 → 214 → 218，四线接 216 → 217 → 219。两张新指定均从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a 独立开工。218 只做整包搬动，不替换目标包，217 仍归四线。219 仅处理收藏来源与保护，不接管锁定或出售。

[#2110](https://github.com/oZlUche/packsoudc/pull/2110) 候选已交，见[起始包四项答复](https://github.com/oZlUche/packsoudc/pull/2110#issuecomment-7838551720)。有效包整批入架才确认，写盘失败由一线核实，未独立验收。

<a id="dispatch212"></a>
## 12 月 18 日 · 战斗记录复验、背包操作与仓库整理

一线认领 MOD-199，5 → 4。二线 2 → 3，补 MOD-215。三线 0 → 3，补 MOD-212、213、214。四线 1 → 3，补 MOD-216、217。独立储备 2 → 3，新增 MOD-218、219、220，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **一线**　[#2093](https://github.com/oZlUche/packsoudc/pull/2093) 已交，路线五胜、五条回放与五条统计是开发结果。追踪开启的写进程退出 134 仍单列，已交[原单复核](../qa/未解决区/QA-Entrust-Coverage.md#probe-2093)。[#2105](https://github.com/oZlUche/packsoudc/pull/2105) 仍按指定 c554a8cb3 取件，[#2065](https://github.com/oZlUche/packsoudc/pull/2065) 后续只更新记录。接 207 → 27 → 29 → 211。
- **二线**　[#2106](https://github.com/oZlUche/packsoudc/pull/2106) 按工作记录计候选交件。收费预设缺定义拒绝整单并列缺件，不按零价成交。实际携款少于所选金额时在原出发页说明扣费和余额。调价后刷新报价，由玩家在原入口重新确认，不能按旧请求自动扣新价。不加战中操作。接 200 → 208 → 215。
- **三线**　[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 为原线续接。[#2104](https://github.com/oZlUche/packsoudc/pull/2104) 无局号时不能仅凭同分认作同一局，也不能把旧预览失效当成重启后能去重。[#2107](https://github.com/oZlUche/packsoudc/pull/2107) 延续原计分，宝箱若走非独立 search_opened 则本节点首次计一次，独立发掘不计。[#2109](https://github.com/oZlUche/packsoudc/pull/2109) 保留 incomplete，去向不全时停止本次结算提交，保留原板和可恢复的局档，不落结算标记、不重复发钱。沿原规则腾位后重算，不擅加补偿。接 212 → 213 → 214。
- **四线**　[#2100](https://github.com/oZlUche/packsoudc/pull/2100) 同档同请求重试按入库后只补存、入库前重做、其余待核处理。每次进基地可生成新号，未决旧请求先核对，回执随档。reward.pending_notice 默认开且只管提醒。救援空页由 214 独立处理。[#2108](https://github.com/oZlUche/packsoudc/pull/2108) 依档、局、地图版本和内容核一次，沿用同侧清除、对侧按资格重标。允许复用原规则，预演用独立局副本，不让真实局观察到替换。落点不符标 check 并阻止再次提交，不在已发事件后仅回卷地图。[#2090](https://github.com/oZlUche/packsoudc/pull/2090) 按首次捕获身份的补件另验。[#2110](https://github.com/oZlUche/packsoudc/pull/2110) 在手，接 210 → 216 → 217。

<a id="dispatch204"></a>
## 12 月 18 日 · 读档保护、遭遇设置与物品保全

一线 3 → 5，新增 MOD-207、211。二线 2 → 3，补 MOD-208。三线 0 → 3，补 MOD-204、205、206。四线 1 → 3，补 MOD-209、210。独立储备 3 → 2，新增 MOD-212、213，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **一线**　[#2093](https://github.com/oZlUche/packsoudc/pull/2093) 已见 2518afb6d 路线记录，五胜对应五条回放与统计，待完整交件和独立复验。[检验线结论](../qa/未解决区/QA-Entrust-Coverage.md#qa-2093-slots)对应两处正式入口，按 199 → 207 → 27 → 29 → 211 顺序接。207 保留 [#2086](https://github.com/oZlUche/packsoudc/pull/2086) 的原档结果，保护不随提示关闭。211 要求真实设置文件生效，[#2072](https://github.com/oZlUche/packsoudc/pull/2072) 的测试注入只作对照。两单均为候选开发，分支和目标不同，不合并整支。
- **二线**　[#2098](https://github.com/oZlUche/packsoudc/pull/2098) 以工作记录为准。保存退出写失败留在当前界面，可重试，不增「不存退出」。保留新版局档拒写。已退回的未成交货物不再恢复上桌，核钱包与双方库存。后接 195、200、208。
- **三线**　收到 [#1836](https://github.com/oZlUche/packsoudc/pull/1836) 本次续接说明，[#2094](https://github.com/oZlUche/packsoudc/pull/2094)、[#2097](https://github.com/oZlUche/packsoudc/pull/2097)、[#2099](https://github.com/oZlUche/packsoudc/pull/2099)、[#2101](https://github.com/oZlUche/packsoudc/pull/2101) 均计候选交件。知识沿原迁移规则，只有缺 seen_item_ids 字段才按图鉴补，显式空表保留。章节以预览时稳定标识复核，序号相同不替代，不改变展示顺序。余下问题转原单查证。接 204 → 205 → 206。
- **四线**　[#2090](https://github.com/oZlUche/packsoudc/pull/2090) 允许独立 loot.bounty，缺省照旧，关项或空池用无额外档副本，已有箱时额外一件仍随战利品。已结战斗数会变，重放不得重算键，沿用事件首次捕获的身份，同点两场不得互吞。[#2096](https://github.com/oZlUche/packsoudc/pull/2096) 只停后续授券，已入账的不回收，关时已结的场次不追补。按档、局、核心点一次。战败随身实物券与已授券分账，照原规则。[#2100](https://github.com/oZlUche/packsoudc/pull/2100) 在手，后接 201、209、210。[#1983](https://github.com/oZlUche/packsoudc/pull/1983)、[#1986](https://github.com/oZlUche/packsoudc/pull/1986)、[#2061](https://github.com/oZlUche/packsoudc/pull/2061) 补件按新代码核，旧全量不外推。

<a id="dispatch202"></a>
## 12 月 18 日 · 遭遇开关、章节资格与跨局结算

一线认领 MOD-186，4 → 3。二线 3。三线 1 → 3，补 MOD-202、203。四线 3。独立储备 1 → 3，新增 MOD-204、205、206，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。候选交件和独立验收分开统计。

- **一线**　[#2072](https://github.com/oZlUche/packsoudc/pull/2072) A1、A2 按候选交件，交[检验线](../qa/未解决区/QA-Entrust-Coverage.md#probe-2072)。缺键跟随旧总键，显式分项按键取值，不改正式默认。四秒预览保留原角色、十牌和敌情资格，开预览不能暗开十牌，关预览不能干预实战。缺共享服务可沿用「缺少【随机应变】，这一手做不了」，次数耗尽另提示，普通开战保持可用。与现有双语对照。[#2093](https://github.com/oZlUche/packsoudc/pull/2093) 已从含两项修复的 c986f411a 认领，五胜四条仍待真实路线复测。按原顺序接 199、27、29。
- **二线和四线**　[#2089](https://github.com/oZlUche/packsoudc/pull/2089) 交件后的 184、195、200 与 [#2090](https://github.com/oZlUche/packsoudc/pull/2090) 之后的 190、193、201 均保留。旧简报余量按 [#2091](https://github.com/oZlUche/packsoudc/pull/2091) 校正。
- **三线**　[#2092](https://github.com/oZlUche/packsoudc/pull/2092) 旧科技退款候选已交，开发定向 44 项，未独立验收。退款要与本次旧档迁移使用同一源版本，提示停用不影响返还。[#2094](https://github.com/oZlUche/packsoudc/pull/2094) 在手，仍先交 197 再领 198，后续 202、203 均独立从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 c986f411a 起步。

<a id="dispatch196"></a>
## 12 月 18 日 · 续玩首领倍率与存档操作

一线 3 → 4，新增 MOD-199 接入续玩倍率。二线 2 → 3，补 MOD-200。三线 0 → 3，补 MOD-196、197、198。四线 2 → 3，补 MOD-201。独立储备 3 → 1，新增 MOD-202，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。补证沿用原卡，不增加待接数，不中断当前认领。

- **一线**　[#2072](https://github.com/oZlUche/packsoudc/pull/2072) 仍在手。[#2066](https://github.com/oZlUche/packsoudc/pull/2066)、[#2077](https://github.com/oZlUche/packsoudc/pull/2077) 已合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)，见[合并与复验](../qa/未解决区/QA-Entrust-Coverage.md#merge-2088)。未领的 MOD-186 改从合回后 c986f411a 起步，保留 [#2075](https://github.com/oZlUche/packsoudc/pull/2075) 两战路线。随后同一接线人独立做 [MOD-199](发布/模块化核查与分批改造.md#m199)，解决 [#2088](https://github.com/oZlUche/packsoudc/pull/2088) 确认的续玩首领生命缩水，再回原有 27、29。两卡不相互叠分支，不并行改宿主。
- **二线**　[#2083](https://github.com/oZlUche/packsoudc/pull/2083) 开发自测 457 套通过，正式入口未接，沿[存档打捞答复](https://github.com/oZlUche/packsoudc/pull/2083#issuecomment-7835805387)补证。交件记录漏列 [#2084](https://github.com/oZlUche/packsoudc/pull/2084) 已发的 195，178 已交，保留 184、195，再续 200。[#2089](https://github.com/oZlUche/packsoudc/pull/2089) 为提示独立保留 assist.tech_target_hint，默认沿用原显示，不绑研究和奖励。满级按原选择资格，页面不加按钮。已删项不显示，保留偏好，不为清值写盘。
- **三线**　[待派单 22](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7836110259) 为原线程。[#2085](https://github.com/oZlUche/packsoudc/pull/2085)、[#2086](https://github.com/oZlUche/packsoudc/pull/2086)、[#2087](https://github.com/oZlUche/packsoudc/pull/2087) 已交候选，定向自测分别 47、37、38 项，快速层待补。[#2086](https://github.com/oZlUche/packsoudc/pull/2086) 关闭可选提示也要如实返回原档保存结果，正式接线不得把写失败当切换成功，不得重载同一档清除在手进度。[#2087](https://github.com/oZlUche/packsoudc/pull/2087) 旧档夹具只用副本，临时可见项不转永久。先接 196，再按序接 197、198。
- **四线**　[#2079](https://github.com/oZlUche/packsoudc/pull/2079) 换档生效后、生成候选前重算本档锁集。缺解锁来源按原资格锁定并记录，全解锁不绕过信仰和内容限制。资格校验本身不设旁路，展示独立。[#2090](https://github.com/oZlUche/packsoudc/pull/2090) 已领，接 190、193、201。[#1986](https://github.com/oZlUche/packsoudc/pull/1986) 以同摊同一单子或同一散货格拦待核重买，换请求号也不能重扣。其他货按现有资格重新报价，若共享余额本身不可确认，不能继续扣这笔余额。[#1979](https://github.com/oZlUche/packsoudc/pull/1979) 的付费刷新受同档待核限制，免费返营仍按趟去重。[#2058](https://github.com/oZlUche/packsoudc/pull/2058)、[#2061](https://github.com/oZlUche/packsoudc/pull/2061) 补件沿原卡验，不新增待接。
- **商店恢复**　按 [#2080](https://github.com/oZlUche/packsoudc/pull/2080) 与 [#2088](https://github.com/oZlUche/packsoudc/pull/2088)，保留同局收起后返回。跨重启仍按节点货架恢复，不新增活动叠层持久化。重点核货架、未成交实物与余额守恒。未证实正常输入能重复开，不将直接调用计为玩家故障。

<a id="dispatch191"></a>
## 12 月 18 日 · 历史置顶、切档、奖励入库、难度解锁和预设扣款

一线 3 不变。二线 2 → 3，补 MOD-195。三线 0 → 3，补 MOD-191、192、194。四线 2 → 3，补 MOD-193。独立储备 3 → 3，新增 MOD-196～198，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。补证沿用原卡，不增加待接数，不中断当前认领。

- **一线**　[#2072](https://github.com/oZlUche/packsoudc/pull/2072) 仍按原卡交件。[#2075](https://github.com/oZlUche/packsoudc/pull/2075) 实走的五胜四条由 MOD-186 接线，保留档、局和局内场序。[#2081](https://github.com/oZlUche/packsoudc/pull/2081) 与 [#2082](https://github.com/oZlUche/packsoudc/pull/2082) 如需跨局判先后，须另有同档可比较的局序，不能直接比较两局各自从头起的场次号。身份不明不覆盖较新的记忆。两件只记接线条件，本轮不扩大 186 写入范围。
- **二线**　[#2083](https://github.com/oZlUche/packsoudc/pull/2083) 的余量漏了 [#2078](https://github.com/oZlUche/packsoudc/pull/2078) 已发的 184，保留 178 → 184，再续 195。当前 174 不换卡。
- **三线**　[待派单 21](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7835583767) 为原线程续接。[#2080](https://github.com/oZlUche/packsoudc/pull/2080) 收起资格与回来资格分开，只能从地图恢复有效会话，旧请求不重入节点，不据此新增跨重启保留商店的规则。[#2081](https://github.com/oZlUche/packsoudc/pull/2081) 先核首次再登记，关讲解仍登记，写入失败不能记已持久化。[#2082](https://github.com/oZlUche/packsoudc/pull/2082) 对白与记忆各控一项，旧回放不得倒写记忆。三卡均为候选，快速层待补。[#2070](https://github.com/oZlUche/packsoudc/pull/2070)、[#2071](https://github.com/oZlUche/packsoudc/pull/2071) 补件沿原交接核查。
- **四线**　[#2076](https://github.com/oZlUche/packsoudc/pull/2076) 选用来源、科技来源和提示分开，沿用原默认行为，同名生效一次，续玩读本局快照，缺定义只报告。[#1983](https://github.com/oZlUche/packsoudc/pull/1983) 兼容旧 sent 去重，另记 muted 原因，统计时不算已展示，不追播，无需改 MOD-96 原件。[#2049](https://github.com/oZlUche/packsoudc/pull/2049)、[#2069](https://github.com/oZlUche/packsoudc/pull/2069)、[#2073](https://github.com/oZlUche/packsoudc/pull/2073) 补件按原单复核。[#2065](https://github.com/oZlUche/packsoudc/pull/2065) 已用真实续玩复现核心生命倍率下降，仍需独立验证。[#2079](https://github.com/oZlUche/packsoudc/pull/2079) 在手，后接 189、190、193。
- **修复**　[#2066](https://github.com/oZlUche/packsoudc/pull/2066) 与 [#2077](https://github.com/oZlUche/packsoudc/pull/2077) [已送复验](../qa/未解决区/QA-Entrust-Coverage.md#retest-2066-2077)，未合回。

<a id="dispatch183"></a>
## 12 月 18 日 · 战斗记录接线、节点恢复与奖励分流

一线 2 → 3，补 MOD-186。二线 2 → 3，补 MOD-184。三线 0 → 3，补 MOD-183、187、188。四线 0 → 3，补 MOD-185、189、190。独立储备 3 → 3，新增 MOD-191～193，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。补证沿用原卡，不增加待接数，不中断当前认领。

- **一线**　[#1919](https://github.com/oZlUche/packsoudc/pull/1919) 保留锁定位序号与待选入口提示，工坊沿用规范键，旧别名兼读不重复列。首次全量 4 项缺字失败后有定向复跑，完整新头回归另核。[#2072](https://github.com/oZlUche/packsoudc/pull/2072) 按原卡交清。优先处理 [#2075](https://github.com/oZlUche/packsoudc/pull/2075) 的[实走复现](../qa/未解决区/QA-Entrust-Coverage.md#qa-2067)，先接 186，再回 27、29。[#2056](https://github.com/oZlUche/packsoudc/pull/2056) 已合回 [#1825](https://github.com/oZlUche/packsoudc/pull/1825)，[合并记录](../qa/未解决区/QA-Entrust-Coverage.md#merge-close-2056)。后续采用时同步 [#2000](https://github.com/oZlUche/packsoudc/pull/2000) 的仅相等断言，不改旧交件。
- **二线**　[#2074](https://github.com/oZlUche/packsoudc/pull/2074) 按分支交件记录。新局首条读回有效后才清同档其他局，失败留旧局。不要求整目录原子删除，残留按盘上实况重试。续玩确认本局有效且可写后可恢复一次清理，空局不删，不将旧局显示为本局，不新增跨局浏览入口。
- **三线**　[第 20 次续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7834633817) 为原线程。[#2068](https://github.com/oZlUche/packsoudc/pull/2068) 无局外对象沿用全显，新建空档按未点亮处理。内容源、版本、语言或资格变化重建，断链交检验。[#2070](https://github.com/oZlUche/packsoudc/pull/2070) 仅作辅助许可，手动确实阅读并确认也记已读。写失败仍未读，下一正常入口可提示，不当场循环弹窗。关闭回调校验档、局、章。[#2071](https://github.com/oZlUche/packsoudc/pull/2071) 坏报告保留，摘要开启时给一次非阻断提示「修复报告无法读取」，不拿旧摘要替代。关摘要不消费，再开只读本档仍有效的报告，保留备份与只读警示。
- **四线**　[#2065](https://github.com/oZlUche/packsoudc/pull/2065) 关首领额外生命保留普通倍率，去掉本项派生值前先核归属，不能抹内容原值。猎手与寂灭之路只对共用的普通生命因子遵从开关，专属倍率和例外保留。续玩问题先补独立核实。[#2069](https://github.com/oZlUche/packsoudc/pull/2069) 确认已看与开局成功分开，写失败撤本次已读，不重复出发。切档拒旧回调，回安全来源屏。关或坏值不弹不记。
- **四线旧单**　[#2073](https://github.com/oZlUche/packsoudc/pull/2073) 剧情和纸条不显示不可用的暂缓，普通模板保留原资格，不新增内容。关闭仍可按旧单资格收尾，整簿回退只限未发生其他写入的隔离副本。失败只撤本次，过期不算成功，重看后新请求，写入不明先对账。[#2076](https://github.com/oZlUche/packsoudc/pull/2076) 标题和分支均为 182，链接文字请随本卡更正。[#1979](https://github.com/oZlUche/packsoudc/pull/1979) 同档待核期间拦新的付费刷新，独立返营免费补货按趟去重，不冲销旧待核。

<a id="dispatch177"></a>
## 12 月 18 日 · 百科、科技目标、规则卡、修复提示、委托与增益

一线 3。二线 2 → 3，补 MOD-178。三线 0 → 3，补 MOD-177、179、180。四线 1 → 3，补 MOD-181、182。独立储备 2 → 3，新增 MOD-183～185，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。补证沿用原卡，不增加待接数，不中断当前认领。

- **一线工坊 [#1919](https://github.com/oZlUche/packsoudc/pull/1919)**　已有入口、界面和测试变更，按原卡等 A1、A2 证据。以下交件均为独立候选，正式接入由一线处理。二线 [#2052](https://github.com/oZlUche/packsoudc/pull/2052) 报告全量自测 62,316 项，不替代独立验收。
- **二线 MOD-162 [#2063](https://github.com/oZlUche/packsoudc/pull/2063)**　头 3f678e361 的工作记录已交件，PR 简报仍写编码中。正式续玩显式传当前设置，缺参拒绝，空表按默认。工具保留原 from_dict 回退。历史回放优先原快照，旧档缺键但 paused_modules 已记停用就沿用并标来源，两者都缺才取默认。恢复清单供诊断，不加确认或逐项弹窗。
- **三线 MOD-172 [#2060](https://github.com/oZlUche/packsoudc/pull/2060)**　danger.advanced_pool 先作开发覆盖，不加玩家开关。新局在候选可选段持久化替换回报和提交凭据。旧档节点标记只能证实已有替换，缺失统计记未知，不重抽。池合法但无合适敌人也记一次完成，过期计划或缺必需服务不记成功。
- **三线 MOD-173 [#2062](https://github.com/oZlUche/packsoudc/pull/2062)**　每个真实成功动作各记一次，提示开时通知订阅者，是否重显按 coach_done 判。拖入、双击与一键入库同属 store，同次入库沿用业务序号，重报不发。去重凭据按档持久化，保留必要序号和未决项，不无限追加。写失败按下项处理。
- **四线 MOD-169 [#2061](https://github.com/oZlUche/packsoudc/pull/2061)**　分流关闭或类型错误时直接按主仓规则，货未卸完则包留板。正式接入通过参数控制分流，不临时撤食堂权益。先校验、暂存搬动和教学事实，写成才确认并通知。失败只撤本次，保留原板位置、朝向和仓库状态。同号重放，新号重查，零搬入不为该操作写盘或记动作。原卡请补实际写错和同档重试对照，区分只读预拒与写入失败。
- **四线 MOD-168 [#2058](https://github.com/oZlUche/packsoudc/pull/2058)**　重复批次只回放。按档、局、来源种类、点、场次和稳定 UID 集合核对，不单用已推进的 loot_commits。搜索件保留 search，尸体件保留 loot。原卡要求保留搜索件朝向，原并箱若旋转，需在原卡列出差异并补保向对照，不能只记 rotated 算通过。不改正式并箱规则。economy 置空只证明模拟分支。
- **三线补证 [#2053](https://github.com/oZlUche/packsoudc/pull/2053)**　[独立进程读回](https://github.com/oZlUche/packsoudc/blob/20f3d58dc3b0900dbe3dd5b9af5362065ba6b894/docs/collaboration/推进/工作中/claude-3/MOD-166-evidence/readback.md) 两轮分别读到一场和两场，读进程均退出 0，统计摘要未变。可比项无差异，仍缺时间、章节和部分增益定义。写进程退出 134，沿原工具问题追踪，不算完整恢复或全过。
- **三线 MOD-175 [#2064](https://github.com/oZlUche/packsoudc/pull/2064)**　[第 19 次续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7834218701)仍属原线程。秒杀可占一个去重序号，明确标 smite，保持原玩法不算正常战斗、不耗魔晶石，不凭该序号增加战斗次数或奖励。开账前旧收据只保留，不按后来步数补认或补发。同步产生且唯一匹配才认领。正式接入账本与局档同次写，单文件只作候选对照，失败重试和跨进程重放须复用持久标识。四次进程退出均 0 的证据覆盖两步各一战。同一步第二战漏记仅构造复现，已转[检验线](../qa/未解决区/QA-Entrust-Coverage.md#probe-175)。

<a id="dispatch176"></a>
## 12 月 18 日 · 发布后认领与接续

四线 MOD-168 [#2058](https://github.com/oZlUche/packsoudc/pull/2058) 已认领，2 → 3，补 MOD-176。其余各线待接均为 3。独立储备 3 → 2，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。新增卡只指定，原接线与检验分工不变。[#2047](https://github.com/oZlUche/packsoudc/pull/2047) 已补分列设置写入与当局生效，99 项为开发自测，正式接入另核。

<a id="dispatch172"></a>
## 12 月 18 日 · 危险敌人、提示、存档与场次识别

一线 3。二线 2 → 3，补 MOD-174。三线 0 → 3，补 MOD-172、173、175。四线 3。独立储备 3 → 3，新增 MOD-176～178，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[三线续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7833526253)由原线接续。两项巡检共用此记录。以下为候选接线答复，快速层待补，正式入口和独立验收另核。

- **三线 MOD-165 [#2051](https://github.com/oZlUche/packsoudc/pull/2051)**　章节自带和纪念品来源都受同一浮窗许可约束。关闭时只删开局通知中可悬停查看情报的半句，保留获得事实与其他能力。作者预览 node_tooltips_preview 只在编辑预览独立展示，另证不回写、不绕入正式局。
- **二线 MOD-155 [#2052](https://github.com/oZlUche/packsoudc/pull/2052)**　同次登录提示「重试保存」，只重试落盘。重启从最后有效局档继续，不凭日志补结算，不追加恢复行，不重奖。提示与正式入口由一线接。
- **三线 MOD-166 [#2053](https://github.com/oZlUche/packsoudc/pull/2053)**　缺 when、chapter 时可列可比伤害项，标明不能完整恢复。缺增益定义另列，不把回退标签当数值差异。同点多战有 battle_id 时再核事件号，不能只靠行序配对。证据不足不回填。请在原卡补独立进程读回，两轮列命令、退出码和差异，清空内存缓存不能代替。保留工具退出 134 的记录，不计全过。
- **三线 MOD-170 [#2054](https://github.com/oZlUche/packsoudc/pull/2054)**　复用玩家的战斗日志设置 battle_trace。辅助许可只可收紧，不另设玩家开关。校准行跟随档案写入及记录器可用性。诊断独立。旧键不能只靠种子替换，交 [MOD-175](发布/模块化核查与分批改造.md#m175) 对照，暂不改正式档。
- **接线与检验**　见 [#2055](https://github.com/oZlUche/packsoudc/pull/2055) [原单分工](../qa/未解决区/QA-Entrust-Coverage.md#qa-2050)。仅 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 候选已证关套装会阻断战斗，开战返回成功也无胜负。教程缺库或缺单项为注入场景，写失败时内存未回退。两项分别由 fix-05、fix-03 沿原单处理，修复复测前一线不放行对应路径，不接 [#2043](https://github.com/oZlUche/packsoudc/pull/2043) 绕行。MOD-164 [#2049](https://github.com/oZlUche/packsoudc/pull/2049) 已补跨档去重和未安置清单，自测 50 项。原版正常续玩未重复，人工双满提示和同局重复调用由一线原接线范围处理。MOD-152 工具退出 134 继续定位。[#2056](https://github.com/oZlUche/packsoudc/pull/2056) 关门提醒按[原持有人](../qa/未解决区/QA-Entrust-Coverage.md#qa-close-holder)待独立复测。

<a id="dispatch165"></a>
## 12 月 18 日 · 战斗记录、物品与难度

一线 3。二线 2 → 3，补 MOD-167。三线 0 → 3，补 MOD-165、166、170。四线 0 → 3，补 MOD-168、169、171。独立储备 3 → 3，新增 MOD-172～174，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[三线续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7832939655)和[四线续单](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7833069677)均由原线接续。两项巡检共用此记录。以下为候选接线答复，快速层待补，正式入口和独立验收另核。

- **战斗金币 [#2046](https://github.com/oZlUche/packsoudc/pull/2046)**　一线在原 NodeEvents 的支付点调用独立记账接口，候选子类用于对照。用档位、局、节点和持久化场次序号，不依赖开启诊断才有的 battle_id。界面只列实收，应付和停付原因留作核对。
- **套装 [#2043](https://github.com/oZlUche/packsoudc/pull/2043)**　[先交检验线复现](../qa/未解决区/QA-Entrust-Coverage.md#probe-160-161)，空追踪器绕行不代替原入口修复。编译凭据包含本趟值、单次覆盖和最终许可。效果关闭时保留套装计件，增益栏不列未生效的套装效果。正式入口需验无追踪器及含规则的套装。
- **教程 [#2045](https://github.com/oZlUche/packsoudc/pull/2045)**　开场选「不需要」、营地跳过与通关领取应共用缺件核验。跳过前预检所有应发段，缺必要定义则整次跳过不提交。写失败保留局档，回退本次标记与发放；正常通关保留原有权益，不可用空清单结清欠件。旧档开局套已按原规则发过可标 legacy。
- **委托 [#2048](https://github.com/oZlUche/packsoudc/pull/2048)**　告示栏子项只管首贴和刷新，已有纸条沿原资格接交。恢复时从当趟起算，不补扣。旧总键保留 MOD-05 兼容解析，子项缺失继承，显式坏值只停该项并说明原因，总关不能反开。实际注册及调用由一线完成。
- **装备 [#2041](https://github.com/oZlUche/packsoudc/pull/2041)**　仅核对原磨损、军功写点，不另写原件。秒杀依旧按胜利计军功。换件后旧 UID 拒写，不以同格同名替代。回放按当场编译副本显示。
- **搜索 [#2044](https://github.com/oZlUche/packsoudc/pull/2044)**　随机续抽仍随原构筑版本，资源点沿原条件打词条但不加额外包。宝箱与发掘不改来源。种子规则不变，去重限同次会话及其读档续接；重开新会话第零次不能误判成上一回通知。候选入池与实际抽到分开记。
- **局中开关 [#2047](https://github.com/oZlUche/packsoudc/pull/2047)**　设置保存成功与当局生效分列。保存成功但当局装不上，标「已保存，待适用局生效」，不可承诺续玩立即安装。冻结子项不走局中切换入口。同值且已生效可不写，设置相同但仍未安装须保留待生效状态。
- **任务物品 [#2049](https://github.com/oZlUche/packsoudc/pull/2049)**　背包和地面都满时明确提示未领到，不能标已发、结清本步或静默丢件。保留原委托阶段，下一局按当时资格重新判定，不预发补偿。按档位、局、委托与阶段核对，同局重进不得重复给；同定义多单分开。纯营地单不带入。落地沿原提示，一线只补未安置提示。

<a id="dispatch160"></a>
## 12 月 18 日 · 选点修复与委托开关

一线 3。二线 2 → 3，补 MOD-162。三线 0 → 3，补 MOD-160、161、163。四线 2 → 3，补 MOD-164。独立储备 3 → 3，新增 MOD-165～167，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[三线续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7832178420)由原线续接。[四线留言](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7831875739)引用旧表，已指回 [#2035](https://github.com/oZlUche/packsoudc/pull/2035)，不重复派单。四线随后已领 MOD-153，本次只补余量。两项巡检共用此记录。

[#2016](https://github.com/oZlUche/packsoudc/pull/2016) 据 [#2040](https://github.com/oZlUche/packsoudc/pull/2040) 独立验收合回 [#1825](https://github.com/oZlUche/packsoudc/pull/1825)，见[合并核对](../qa/未解决区/QA-Entrust-Coverage.md#merge-spawn-2016)。以下为候选接线答复，开发交件仍待验证。

- **商店 [#2038](https://github.com/oZlUche/packsoudc/pull/2038)**　shop.refresh 由一线作为地图商店子项统一登记，不能反开 map.shop。保留钱袋和全部货位校验，交易改变后重报。摆不出新货不扣款，保留这次失败回执，同号重放原结果，重新报价另用新号。真实科技提供的刷新次数和重开后剩余数留接线时复核。
- **试摆 [#2033](https://github.com/oZlUche/packsoudc/pull/2033)**　沿用 assist.trial 和 MOD-09 的解析，坏值按原基线并标出原因。停用时草稿只读，旧提交失效。整组平移与停放若进入正式试摆，须走同一确认校验，当前单件覆盖不能替代。演示拒绝用 trial.demo_refuse，不记实物账。
- **战后记录 [#2034](https://github.com/oZlUche/packsoudc/pull/2034)**　候选账可按存档位和局单存，随档案隔离。无伤害且原规则不写时记成功并标空。读档需先确认同场来源完整，不能仅靠条数补写；无来源保留 no_source。仅在明确恢复流程续写，下一场不得自动补前场。跨读档续写尚未验证。工具退出 134 已[转检验核实](../qa/未解决区/QA-Entrust-Coverage.md#probe-152)。
- **图鉴与成就 [#2036](https://github.com/oZlUche/packsoudc/pull/2036)**　关图鉴期间不补物品事实，见识沿原结算照给。成就恢复后按当前真实累计值判断，允许符合条件的现有事实触发一次，不重放历史事件。暂停原因可在对应成就说明中展示。难度解锁单独核对，关成就也执行，沿用同一次局外存盘。
- **首胜 [#2037](https://github.com/oZlUche/packsoudc/pull/2037)**　一线接入时检查点和局终共用一次提交判断，区分局档、局外档失败并标待重试。核心首胜已得的后继地图不因后续战败撤销。只在撤离时给的权益仍需撤离。提示按入队顺序，不重排。
- **委托 [#2039](https://github.com/oZlUche/packsoudc/pull/2039)**　确认两步共键，原版未完成交叉关闭。由 [MOD-163](发布/模块化核查与分批改造.md#m163) 单列验证。暂停期间不累计，恢复不补算。未走一步的局沿原条件汇入已有有效条目，不增加正式局专属进度。预演只供核对，不加撤离前操作。生长锁沿用[上轮答复](#dispatch153)。

<a id="dispatch153"></a>
## 12 月 18 日 · 构筑与局终

一线 3。二线 2 → 3，补 MOD-155。三线 0 → 3，补 MOD-154、156、158。四线 0 → 3，补 MOD-153、157、159。独立储备 3 → 3，新增 MOD-160～162，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。两项巡检共用此记录。以下仅为候选接线答复，未做正式入口验证与独立放行。

- **首次取得 [#2028](https://github.com/oZlUche/packsoudc/pull/2028)**　先判商人所有权，未成交拖回只算占位。成交回购保留最初来源。关附属通知不影响原对账和信仰取得记点。已售或用掉的 UID 保留历史，不算在手。
- **侦察 [#2029](https://github.com/oZlUche/packsoudc/pull/2029)**　猎手拦截后等真正进点再并入已见。同点加成变化只供试算，界面不提前显示新增一圈。新档还原上次实际揭示位置，旧档缺记录沿宿主初始化一次。未见只给公开节点类型，未揭晓仍显示随机，不泄露敌情。接线时对照原查询和读档差异。
- **科技上交 [#2030](https://github.com/oZlUche/packsoudc/pull/2030)**　一线将手持件、来源与移交状态同仓库一起保存，不能同时退回和存为手持。原位被占先找已有页，仍无位保留待放回记录，仓库顶部提示件数并可重试，不扩页。进度已变则原报价失效，退回后重新提交。
- **生长 [#2031](https://github.com/oZlUche/packsoudc/pull/2031)**　沿用[构筑裁决第 3 条](#soup-and-workshop)，关阶段效果只停加成，实物仍扎根，编译副本的锁不回写。此差异不另派修复。拿起与放回保留两条事实，显示可合并，局内差异跟到回板或离局，局终不清实物属性。效果下标只供核对。冻结的构筑子项按正式续玩恢复，不新增局中热切换。
- **读档安置 [#2032](https://github.com/oZlUche/packsoudc/pull/2032)**　有未决先保留原档和完整预演，不能静默提交部分结果。旧档按原逻辑能建空钱袋的照常处理，无法实际入账才列未决。地面超量只按已有补偿规则试算，不新增折价。附属流水按档案和存档摘要去重，正式接线还要核商人占位与实物 UID。

<a id="dispatch147"></a>
## 12 月 18 日 · 地图侦察、背包与战后记录

一线 3。二线 2 → 3，补 MOD-149。三线 0 → 3，补 MOD-147、150、152。四线 1 → 3，补 MOD-148、151。独立储备 3 → 3，新增 MOD-153～155，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[三线续单请求](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7831263916)由原线续接，两项巡检共用此记录，不再增线。选点 P1 [#2016](https://github.com/oZlUche/packsoudc/pull/2016) 已交，待独立复测，跨门槛提醒由 fix-02 单独接。以下仅为候选接线答复，未做正式入口验证与独立放行。

- **资源点 [#2017](https://github.com/oZlUche/packsoudc/pull/2017)**　只读显示原事件的可用选项，不改宿主待选。确认和续玩必须由同一策略重建映射，拒绝旧拆分凭据，已开搜可报 stale。关搜索仍可离开。随机种类不提前展示，预告只作测试对照。
- **随机节点 [#2021](https://github.com/oZlUche/packsoudc/pull/2021)**　首次实际进入按当时有效开关揭晓。之后重访沿用原结果，关项按过路记已走过，不重抽、不复活首访奖励。仅在实际进点提交时允许宿主撤掉属于同点、同实例、未付款未执行的失效待选，保留 dropped 记录。已付或其他挂起不可清除。预查不写状态，候选列表不展示。
- **休息点 [#2024](https://github.com/oZlUche/packsoudc/pull/2024)**　神坛关闭不伪造已用。分列剩余资格和当前可用项，不能因不可用服务阻塞离开，保留未用记录和原访问完成规则。祷告归神坛并保留自身资格检查，满体力主动休息仍照原规则消耗一次。
- **恢复抵达 [#2026](https://github.com/oZlUche/packsoudc/pull/2026)**　history 长度须连同本趟、章节、目标及首次标记使用，另核挂起记录身份。停猎手不取消已付移动，续进不得额外触发追击。位置变化先返 moved，原宿主确认迁移或驱逐后只取消对应挂起，禁止误清新事件或重复扣步。
- **技能 [#2018](https://github.com/oZlUche/packsoudc/pull/2018)**　一线按实际战斗起止和恢复状态设置战斗锁，无法确认时拒新发动。代扣必须有外部动作成功记录，次数与躲避等可观察项只证其覆盖范围。原开战处理成功并核对同场付费标记已消耗才记兑现。关闭后已支付的自动生效一次，不退次数，不增战中或战前点击。
- **拾取 [#2020](https://github.com/oZlUche/packsoudc/pull/2020)**　全拿或离屏无合法去向时整份保留，可单拿。带包同时带走的实物在原预览说明，不再加确认。赠礼资格由事件来源判断，拾取层只管全拿。关窗保留本点待拾取，离点实际落地失败不得清空。
- **锻造委托 [#2022](https://github.com/oZlUche/packsoudc/pull/2022)**　沿用 camp.commissions。正式入口保留 GameFlow.forge，原记账位置改调唯一的按来源记账接口，不复制锻造过程。关闭期打造不补记，相关提示放在原委托说明中，不弹窗。跨委托样例仍未覆盖。
- **检验 [#2025](https://github.com/oZlUche/packsoudc/pull/2025)**　[原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-map-2016)中的重复抵达扣饱腹只在重发信号时复现，接线前去重。地面合成仅拒收替身出现丢件，正常限容可用腾出的空位。暂不另开修复。[#1906](https://github.com/oZlUche/packsoudc/pull/1906) 快速层退出 1，[#1967](https://github.com/oZlUche/packsoudc/pull/1967)、[#1970](https://github.com/oZlUche/packsoudc/pull/1970) 跳过警告后退出 0，均不代替独立验收。

<a id="dispatch140"></a>
## 12 月 18 日 · 地图行动与实物归属

一线 3。二线 2 → 3，补 MOD-141。三线 0 → 3，补 MOD-142、143、145。四线 0 → 3，补 MOD-140、144、146。独立储备 3 → 3，新增 MOD-147～149，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。三线 [#2017](https://github.com/oZlUche/packsoudc/pull/2017) 与四线 [#2018](https://github.com/oZlUche/packsoudc/pull/2018) 是原线续接，增线批次不重复使用。两项巡检共用此记录。选点 P1 已由 fix-04 在 [#2016](https://github.com/oZlUche/packsoudc/pull/2016) 认领，跨门槛提醒仍单列。以下仅为候选接线答复，未做正式入口验证与独立放行。

- **路线 [#2013](https://github.com/oZlUche/packsoudc/pull/2013)**　余程比较目的地、可走性、耗时、路标和已知的强制停步条件，不揭露暗点。终点抵达即无余步，待战斗完成再关闭挂起，不能重复进点。旧档位置不符作废路线，保留实际位置，不自动重走。
- **烤制 [#2008](https://github.com/oZlUche/packsoudc/pull/2008)、合成 [#2014](https://github.com/oZlUche/packsoudc/pull/2014)**　整包烤制无法安置时整单拒绝。两者落位都受全盘影响，允许全盘变更后重报。合成失败只交还普通摆放意图，宿主按当前拖放决定。地面要按释放原件后的净容量判断，先补证据，不凭满位就另开开发卡。run.roast 属 MOD-07 新增键，沿用[原裁决](#camp-map-progress)标 invalid 后回原配置与默认值，保留明确关闭。其他演练的坏值规则不外推。
- **口粮 [#2012](https://github.com/oZlUche/packsoudc/pull/2012)**　复核本件、所在包、倍率、食用序号及实际影响效果的条件，其他物品无关挪位不挡。暂停可查，编译不生效，倍率 1 默认省略包名。口粮、合成、烤制提交后若核对异常，保存前后差异，锁住涉及实例和请求，禁止重扣或用旧快照覆盖后续操作，查清归属再恢复。
- **地图增益 [#2011](https://github.com/oZlUche/packsoudc/pull/2011)**　保持每次有效行动通知扣一次，原地一次耗多点也只扣一次，接线时核提示单位。暂停拒新授予，不补发。所有授予入口含原钩子统一以本趟、事件实例、选项及序次去重。跨章仍可重放的记录不清除。
- **饱腹 [#2015](https://github.com/oZlUche/packsoudc/pull/2015)**　重复抵达须在扣减前拦住，一线接线保留唯一扣减入口，观察层不能再调一次 step。回头不卸宽限，暂停期间不补扣。仅对确认无损的整数型 ID 做归一化。地面合成与重复抵达见[待核观察](../qa/未解决区/QA-Entrust-Coverage.md#handoff-137)。
- **快速层**　[#1900](https://github.com/oZlUche/packsoudc/pull/1900)、[#1902](https://github.com/oZlUche/packsoudc/pull/1902) 补记退出 1，开发记录归因为基线警告和窗口错误。[#1964](https://github.com/oZlUche/packsoudc/pull/1964) 跳过警告后退出 0。均保留原条件，不替代独立验收。

<a id="dispatch134"></a>
## 12 月 18 日 · 局内效果与物品交接

一线 3。二线 2 → 3，补 MOD-136。三线 0 → 3，补 MOD-134、137、138。四线 1 → 3，补 MOD-135、139。独立储备 3 → 3，新增 MOD-140～142，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 第 14 次待派单、三线 [#2009](https://github.com/oZlUche/packsoudc/pull/2009) 与四线 [#2008](https://github.com/oZlUche/packsoudc/pull/2008) 均为原线续接。两项巡检共用此记录。[#2007](https://github.com/oZlUche/packsoudc/pull/2007) 复现两项地图问题。[处理标准](../qa/未解决区/QA-Entrust-Coverage.md#map-ruling-2007)已回原单，关搜索时降级点仅通行，首次跨过关门时点同样提醒一次。以下仅为候选接线答复，未做正式入口验证与独立放行。

- **全部补箭 [#2004](https://github.com/oZlUche/packsoudc/pull/2004)**　余额变化后，须重核每捆身份、顺序、单价、可成交范围和实付，均不变且付得起可继续。零捆只给说明清单，不能据此提交。成交不符保留 diff、预计与实际明细，先查是否已扣，禁止整单盲重试。
- **宝箱 [#2001](https://github.com/oZlUche/packsoudc/pull/2001)**　精英箱用本章原表，缺表拒绝。未定档只显示未定，另起同种子推档限测试。已开收获不受后关影响，接回须核同局、同点、开箱记录、收获归属与总账。对不上的先查账，确认尚未交付才转待拾取，不按旧快照再发。
- **猎手 [#2003](https://github.com/oZlUche/packsoudc/pull/2003)**　驱逐确实产生新移动才计下一步，同一步多次通知只算一次。暂停不发起新遭遇，已挂起的仍可处理。宿主先装模块再绑定界面，不搬旧连接。先保留本局收据，零耗时另用真实行动序号消歧。
- **侵蚀 [#2006](https://github.com/oZlUche/packsoudc/pull/2006)**　暂停不补圈，恢复顺延。原地耗时不算再抵达，回调重入拒绝并记录，不排队再结。预览不掷点，只展示现有公开信息，不增加确认。
- **腰带 [#2005](https://github.com/oZlUche/packsoudc/pull/2005)**　停用可查存量，禁收用。同技能按原规则叠放，容量变化导致旧报价失效，重报后才成交。沿用 [#1993](https://github.com/oZlUche/packsoudc/pull/1993) 答复，一线接线时接入 room_probe，缺探针拒绝含腰带的成交，普通交易放行。无需另派重写 MOD-119。
- **地面暂存 [#2009](https://github.com/oZlUche/packsoudc/pull/2009)**　一线在读档后、写档前和离点前核对冲突并提示，保留两处记录，不覆盖正常档。重开只恢复当前点旧暂存，其他点遗留物按原点返回。事件迁移 relocate 也要走同一离返检查。斜度 0.01 可作展示精度，验证单列原值与实测舍入误差，不能用取整替代物品身份或位置校验。

<a id="dispatch127"></a>
## 12 月 18 日 · 地图与背包交接

一线 3。二线 2 → 3，补 MOD-129。三线 0 → 3，补 MOD-127、128、130。四线 0 → 3，补 MOD-131、132、133。独立储备 3 → 3，预留 0，未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 三线第 13 次待派单与四线 [#2001](https://github.com/oZlUche/packsoudc/pull/2001) 均为原线续接。两项巡检共用此记录。[地图两项观察](../qa/未解决区/QA-Entrust-Coverage.md#map-check-2000)待独立复现，不计开发单。以下仅为候选接线答复，未做正式入口验证与独立放行。

- **商店 [#1993](https://github.com/oZlUche/packsoudc/pull/1993)**　可用只读数字副本报价，离店即过期。缺腰带容量探针时，不给含腰带的交易开可执行凭据，普通交易保留。关店先撤未成交的盘，核归属后退出。探针见 MOD-131。
- **赠礼 [#1995](https://github.com/oZlUche/packsoudc/pull/1995)**　按存档、阵营和赠礼序次固定随机来源，首次提交记录当时声望、候选规则与实际结果。重试不得因声望变化重新抽。写入不明先冻结该份及同阵营后续领取，未核实的奖励不得消费。读回后不能用旧档覆盖无关新操作。保留原救援页，预览只列原有概率。
- **散货 [#1996](https://github.com/oZlUche/packsoudc/pull/1996)**　代次、格位、货物一起核对。同名换代也重报，已是目标锁态返回 unchanged。缩格前说明哪些锁会失效，不擅自移位。停集市拒新写并保留锁。
- **事件 [#1997](https://github.com/oZlUche/packsoudc/pull/1997)**　可保守核全点内容，余额仍够且成本、效果与资格未变可继续。原挂起明确失效时记 dropped 及原因，不能再次给奖。战斗类事件仍交原入口。
- **研究 [#1998](https://github.com/oZlUche/packsoudc/pull/1998)**　单件投料查本级、本种进度及影响资格的条件，升级重核全部前置。关闭时保留只读缺料，不开提交凭据。内存已扣先标待保存，锁住重复提交，同号只续写，结果不明先回读。
- **搜索 [#1999](https://github.com/oZlUche/packsoudc/pull/1999)**　可分开存快照，须与局档同版本，核待处理事件、点、已搜次数与收获归属。无法安全接回时按原 B1 留待拾取，不能重抽。新局保留随机状态，旧档缺状态不从头伪造续接。出生点问题交检验线。
- **倒计时 [#2000](https://github.com/oZlUche/packsoudc/pull/2000)**　界面显示实际罚步，调试记录可保留理论值和原带入额。已标关门点继续有效，差异仅作诊断。保留副本预算样例，不改正式章节。跨过半程漏提醒单独核查。

<a id="dispatch125"></a>
## 12 月 18 日 · 路线、宝箱、赠礼与地图事件交接

一线 3。二线 2 → 3，补 MOD-114。三线 0 → 3，补 MOD-124、125、126。四线 2 → 3，补 MOD-123。独立储备 3 → 3，预留 0，另有未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 三线第 12 次待派单属原线续接。快速层因云端重启从 MOD-50 起重排，按原卡补记。两项巡检共用此记录。以下为候选接线答复，未做正式入口验证与独立放行。

- **仓库 [#1987](https://github.com/oZlUche/packsoudc/pull/1987)**　只收空尾页，中间空页保留，不强迫整理。全仓变化可由系统重算。先救回全部实物再按有效目标收页，界面显示实际可用页数，另列目标及保留原因。越界旧档仍须实测。
- **委托 [#1989](https://github.com/oZlUche/packsoudc/pull/1989)**　沿用原排序取足，多选部分留仓。预览列清不合格、锁定、缺失及超量项，确认只交玩家看到的清单。确认前若集合或资格变化先重报，不能暗换材料。关委托停交货，已办成旧单仍可领。仅首次成功落盘后由宿主按开关同步剧情。
- **锻造 [#1990](https://github.com/oZlUche/packsoudc/pull/1990)**　玩家用「填满」或手选时，把预览的实际选材显式送交。旧版空 picks 路径保留原品质和扣料规则，不能静默换算法。复核品质、锁定、影响资格或产出的状态及会损失的词条。已在内存造出时标待保存并锁住重复消费，同号只重试写入，写入不明先回读，不能把待保存显示为已落盘。
- **食堂 [#1991](https://github.com/oZlUche/packsoudc/pull/1991)**　名字和摆法共同识别菜单，改名可保守作废。退不回的食材留锅，预览与结果都列出，不能丢件。关备餐允许查看已有摆法及只读缺料，不提供可执行凭据。上次摆法沿用 active = -1。
- **撤离 [#1992](https://github.com/oZlUche/packsoudc/pull/1992)**　钱包或行动点变化时系统重算。条件、费用与资格不变无需重复询问玩家。费用展示与实扣不符时拒绝且不扣款。首领直撤沿用结束记录，不造收费回执。接线前还须从起点走到真实撤离点核关门与实扣。

<a id="dispatch116"></a>
## 12 月 18 日 · 营地服务与地图交互

一线 3。二线 2 → 3，补 MOD-122。三线 0 → 3，补 MOD-116、117、118。四线 0 → 3，补 MOD-119、120、121。独立储备 1 → 3，预留 0，另有未派草案 T33 暂停。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[#1836](https://github.com/oZlUche/packsoudc/pull/1836) 三线第 11 次等单与 [#1987](https://github.com/oZlUche/packsoudc/pull/1987) 四线为原线续接。两项巡检共用此记录。以下供候选接线，仍待独立验收，正式入口与完整回归未覆盖。

- **补箭 [#1984](https://github.com/oZlUche/packsoudc/pull/1984)**　确认时余额够且单捆事实、价格与权限仍一致即可。关时拒绝，重开后按当前事实复核，原号最多付一次。全部补满另发 MOD-122。
- **升级 [#1978](https://github.com/oZlUche/packsoudc/pull/1978)**　关闭时冻结旧队列，新机会只在允许操作的背包阶段逐笔直交，不让冻结记录挡住原流程。重开后旧队按原序处理。已交未签只重试签收，不超时重发。坏值停接口并标 invalid，直交仍查阶段和账本锁。
- **集市刷新 [#1979](https://github.com/oZlUche/packsoudc/pull/1979)**　余额另变又无法排除扣费时留待核，货列未动不足以证明未扣。明确未写才可重报。待核时拦同一笔操作，换号不能绕过。旧单明确已结的保留防重标记，不补造核验摘要。
- **配方 [#1981](https://github.com/oZlUche/packsoudc/pull/1981)**　铺子不足与配方效果关闭分报。关锻造优先提示入口关闭，未学可作只读附注。相关钱料变化可保守重报。正式接线让目录、详情、最终制作共用资格接口，禁止原等级判断单独放行。
- **委托 [#1982](https://github.com/oZlUche/packsoudc/pull/1982)**　按存档、委托 ID 与轮次绑定，纸条保留独立 ID。旧号证据不足拒绝，换号也须真实实例仍可领。结果不符整体退回，不引入随机奖励。成功落盘后宿主才按现有开关独立同步剧情一次，回放不重接。
- **装备 [#1983](https://github.com/oZlUche/packsoudc/pull/1983)**　写入前核对失败整批回退，含回执与事件。关闭演出不追播，保留事件可查。持久记录存稳定标识及前后状态，显示时翻译。关闭批处理交原逐件路径，不能双写。
- **出发 [#1985](https://github.com/oZlUche/packsoudc/pull/1985)**　同次原子保存或先持久写待核记录再启程，写记录失败不出发。摘要不符保留待核，禁止猜测和自动重开。确认未写则保留原锅、返营提示可再试。人工裁决只留开发工具，玩家端不增加战前或战中选择。
- **摊位 [#1986](https://github.com/oZlUche/packsoudc/pull/1986)**　保留整仓与余额变化重报，同名补货仍查代次。预览列明实际可买数量，确认时件数变则重报。余额不明先核实，换号不能重买。购买包进包架仍属未测。

<a id="dispatch109"></a>
## 12 月 18 日 · 研究、配方与出发交接

一线 3。二线 2 → 3，补 MOD-109。三线 0 → 3，补 MOD-111、112、113。四线 1 → 3，补 MOD-110、115。独立储备 2 → 1，预留 0，未派草案 1（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[#1979](https://github.com/oZlUche/packsoudc/pull/1979) 与 [#1978](https://github.com/oZlUche/packsoudc/pull/1978) 均为原线续接。两项巡检共用本轮记录。下列答复只涉及候选接口，不作实局放行。

- **分解 [#1974](https://github.com/oZlUche/packsoudc/pull/1974)**　重复 UID 整单拒。预览按原规则列明跳过项，确认前若实际处理集合、限制、产量或归属变化必须重报。当前对摆位变化保守重报可接受。危险项标记须交原确认入口，不能静默分解。中断后若原件还在而粉尘已变，保留待核凭据，不自动补发。
- **路标 [#1976](https://github.com/oZlUche/packsoudc/pull/1976)**　保留一步一验。拒绝日志让旧凭据失效可以接受，过期时重新报价，不重复扣时。下一步由系统重算，无变化不要求额外确认。待接键可保留作诊断，正式报价只看实际生效的配置及依赖可用性，不按原始写法判变化。未接 MOD-24 的效果仍列未测。
- **科技 [#1975](https://github.com/oZlUche/packsoudc/pull/1975)**　研究用真实等级，玩法读有效等级。升级成功要在交回前按开关整份重推，中间值不能被消费。等级或有效配置变化都作废旧推导。配方属于效果，目录与制作资格同读 recipe_levels，见 MOD-111。仓库沿用原有保物规则，不能因关项删除有物页或挪走物品。
- **出发 [#1977](https://github.com/oZlUche/packsoudc/pull/1977)**　写入明确失败时本次出发与备餐一起撤回，不擅自改成空腹。写入结果不明先读回核实。主动空腹可另用请求号，同趟成功后不能再补吃。报价时已缺料按原规则列明能摆的格和缺格，报价后才发生变化则重报，不能静默少给。接收端恢复见 MOD-113。

<a id="dispatch102"></a>
## 12 月 18 日 · 营地与战后交接

一线 3。二线 2 → 3，补 MOD-104。三线 0 → 3，补 MOD-103、105、106。四线 0 → 3，补 MOD-102、107、108。独立储备 2 → 2，预留 0，未派草案 1（T33 暂停）。 [发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。[三线第十次续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7827513553)沿用原编号。[四线续单](https://github.com/oZlUche/packsoudc/pull/1916#issuecomment-7827680775)同样沿用原号，交 101 后接 102。两项巡检共用此记录，不增线。以下按开发反馈答复，快速层未回填及正式入口仍待验。

- **喘息和硬撑 [#1969](https://github.com/oZlUche/packsoudc/pull/1969)**　保留 loss.breather、loss.endure 分键，只读 MOD-20。关硬撑冻结旧层，不加层、不回血，不改真实持牌。核心战原损失由宿主给，缺值不猜。宿主判定能否开战，接口保留耗尽拒绝。限原 L2-10 范围。
- **战中升级 [#1963](https://github.com/oZlUche/packsoudc/pull/1963)**　任一锁生效就不供选。关待领接口时新机会仍由来源保存，不能回退到战中操作。旧队列保留，重开后按到达顺序在背包领取，原候选按现有开关过滤，不重抽。见 MOD-106。
- **路线 [#1966](https://github.com/oZlUche/packsoudc/pull/1966)**　逐入口按本章允许的终点判断。若原规则允许二选一，核心可达即可。每类给最短一条，同距按点号。坏值跟随原解析并列明原因。宿主交已知缺件，尚未落箱标未核，不为预检消耗随机数。
- **备餐 [#1968](https://github.com/oZlUche/packsoudc/pull/1968)**　锅或格变化就重报，宿主提供存档内唯一趟号并在出发前复核。仅记操作名不足以核对用餐内容，要绑定摘要。不得保留材料又获得效果，见 MOD-105。
- **委托 [#1971](https://github.com/oZlUche/packsoudc/pull/1971)**　旧单含在做与办成待领，领取仍核原达成条件，不能顺带接新单或补信。不可见趟记跳过，不追扣。宿主提供稳定趟号，局数只作隔离样例。领取重放必须匹配原存档和委托，异单同号不得返回另一笔奖励。
- **进度 [#1964](https://github.com/oZlUche/packsoudc/pull/1964)**　关回执时保留原账和存档身份检查，不承诺超过原 512 条仍可去重。跨关闭期缺证不能直接补发。仅证实场次连续时才用最大场次作为旧档边界，缺口保留待核。正式写入必核版本，同号已成交重放只读。
- **破损 [#1967](https://github.com/oZlUche/packsoudc/pull/1967)**　任一实例失配整批拒绝，新件不继承旧增量。保留原件可发 kept 通知，不能当成消失。关批次接口走原处理，不追加通知。碎片与地面核对见 MOD-108。
- **集市 [#1970](https://github.com/oZlUche/packsoudc/pull/1970)**　货列、购买和锁位都影响报价，关闭趟不补抽。未写入且无待结记录才可重试，变更交易内容另用新号。仅看种子不足以认定落账，见 MOD-107。
- **仓库卖出 [#1972](https://github.com/oZlUche/packsoudc/pull/1972)**　重复 UID 整单拒。批量预览可按原规则跳过受限件并说明原因，单件和整包仍按原限制拒绝。确认时交易集合不得静默变化。当前候选对移动和转向保守要求重报，正式接入若能证明归属、包含关系、可卖性与价格未变，纯摆位可不重报。关卖出仍可查看估价。

<a id="camp100"></a>
## 12 月 18 日 · 营地开关与背包交接

一线 3。二线 3。三线 2 → 3，补 MOD-100。四线 2 → 3，补 MOD-101。可独立开工储备 1 → 2，预留 0，未派草案 1（T33 暂停）。 [指定顺序](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。三线 [#1963](https://github.com/oZlUche/packsoudc/pull/1963) 领 89，四线 [#1964](https://github.com/oZlUche/packsoudc/pull/1964) 领 95。[#1929](https://github.com/oZlUche/packsoudc/pull/1929)、[#1939](https://github.com/oZlUche/packsoudc/pull/1939) 已按 [#1962](https://github.com/oZlUche/packsoudc/pull/1962) 结论[合回各自候选](../qa/未解决区/QA-Entrust-Coverage.md#merged-1962)。本轮开发交件仍待独立验收，以下仅答复原接口范围。

- [#1957](https://github.com/oZlUche/packsoudc/pull/1957) 负重移动。隔离演练可交整份副本作对照，接入时校验版本，只提交本次移动产生的字段与地图变化，保留原拒绝日志，不能覆盖其他系统的更新。禁疾走不扣疾走费，合法存次仍按原规则兑现。报价与提交分别重建视图，先不缓存。
- [#1959](https://github.com/oZlUche/packsoudc/pull/1959) 卸货。保留 replaced 与 gone 的诊断区别，同名件不能代替原实例。读档不换趟，演练一章仅作样例，正式版分别核趟与章。旧档无实例证据即取消绑定，不按货键猜配。临时 UID 限测试，接入只读真实 UID 和占格。
- [#1960](https://github.com/oZlUche/packsoudc/pull/1960) 自有装备。关推荐只撤初摆，借用资格另判，出发未带走的借件按原规则归还。允许保留原编号空位，不生成借物。D 起的自有位置限演练，恢复推荐时不得吞件。出发前摆放是对仓库实例的引用，按 UID 只计一份且不能重复使用，成功出发才搬走，失败保留原物。正式存档与界面仍待验证。

<a id="camp98"></a>
## 12 月 18 日 · 营地任务接续

一、二线各 3。三线认领 87 后 2 → 3，补 MOD-98。四线认领 94 后 2 → 3，补 MOD-99。独立储备 1 → 1，预留 0，草案 T33 仍暂停。 [#1954](https://github.com/oZlUche/packsoudc/pull/1954)、[#1956](https://github.com/oZlUche/packsoudc/pull/1956) 的拾荒者候选已交件留档，效果问题待定稿，不接入实局。[#1959](https://github.com/oZlUche/packsoudc/pull/1959) 为原三线续接。[四线答复](https://github.com/oZlUche/packsoudc/pull/1956#issuecomment-7826733609)。[发布表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。仍按下方角色范围执行。

<a id="role-scope"></a>
## 12 月 18 日 · 未定稿角色暂停派单，优先完善其他机制

**派单范围更新**　04 占星师按最新版定稿。06 园丁及之后的角色在用户确认前不派单。08 鉴宝师已废止，相关记录仅归档，不再派单，其他尚未定稿的角色也先跳过。优先完善通用机制。旧卡、复审稿及候选实现均不解除限制。 暂停范围包括角色专属演练、模块改造、接线、预留和增线。未领卡移出顺序，不阻塞其他工作。已有交件留档，已认领的 [#1954](https://github.com/oZlUche/packsoudc/pull/1954)、[#1956](https://github.com/oZlUche/packsoudc/pull/1956) 保留原归属和已有工作，不追加任务，不自动续派或接入实局。

一线 4 → 2 → 3，暂停 T35、T37，补 MOD-29。二线 2 → 3，补 MOD-97。三线 2 → 3，补 MOD-93。四线 1 → 0 → 3，暂停 MOD-88，补 MOD-94、95、96。独立储备 4 → 1，预留 0，另有暂停草案 T33。 [指定表](发布/README.md#mod-batches) · [未派储备](发布/任务储备.md#reserve65)。本轮只改派单文档。两项巡检共用此记录，原增线批次已用。

- 04 依据[质变](../../plans/2026-12-17-astrologer-mutations.md)与[强化](../../plans/2026-12-18-astrologer-upgrades.md)按名称和效果核对。MOD-90 旧版首击加成与余次盾撤下，不按相同牌号移植。05 机关师仍在复审，本轮跳过。MOD-91、92 随鉴宝师废止，T33 含拾荒者，继续暂停。
- [#1951](https://github.com/oZlUche/packsoudc/pull/1951) 的 MOD-81 交件按隔离候选记录。请求签名包含凭据，原样重发只读，换凭据按异参拒绝。移动也使旧地图报价失效。只保留原规则拒绝行，前置拒绝不写玩法日志。子类观察可作隔离证据，正式接线仍需验证。MOD-85 只核通用地图版本，不继承旧牌效果。
- [#1950](https://github.com/oZlUche/packsoudc/pull/1950)、[#1953](https://github.com/oZlUche/packsoudc/pull/1953) 的返程候选留档，偏好、补偿与页面规则待定稿，不据此追加开发。四线跳过 88，见[接续提醒](https://github.com/oZlUche/packsoudc/pull/1956#issuecomment-7826621751)。二线 [#1957](https://github.com/oZlUche/packsoudc/pull/1957) 已领 73，续 77、85、97。73、77、87 只保留原 L2-10 技术边界，不扩写角色效果。

<a id="dispatch83"></a>
## 12 月 18 日 · 返程处理与背包操作

一线 4。二线 2 → 3，补 MOD-85。三线 0 → 3，补 MOD-86、87、89。四线 0 → 3，补 MOD-83、84、88。独立储备 5 − 4 + 3 = 4，草案 1，预留 0。[指定表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。一线 [#1919](https://github.com/oZlUche/packsoudc/pull/1919) 继续 13。二线交 64 后先接 73，77 已随 [#1943](https://github.com/oZlUche/packsoudc/pull/1943) 发布。三线交 75、78、80 后在 [#1951](https://github.com/oZlUche/packsoudc/pull/1951) 领 81。四线交 72、76、79 后在 [#1950](https://github.com/oZlUche/packsoudc/pull/1950) 领 82。无新增在岗线程，不再发起增线。仅在 main 发布后按表接续，每线一次一单。

以下按分支工作记录核对交件。快速层待补记及正式宿主未覆盖项仍待验。

- **预查与搜索 [#1949](https://github.com/oZlUche/packsoudc/pull/1949)**　保留章内计数，存档、趟、章、序号共同唯一，同种子重开另分趟。换装后刷新报价，即使概率相同也重新核实例。正式掷点由宿主按搜索号提供并保存，哈希只作演练替代。加工历史跟原实例，换回不能清零。缺件版工具退出 1 与跳过 5 项单列。
- **卸货 [#1944](https://github.com/oZlUche/packsoudc/pull/1944)**　样例无实物编号，整版失效和按章隔离可作保守处理。正式版区分趟与章，见 [87](发布/模块化核查与分批改造.md#m87)。原规则拒时仅跳过卸货，坏值只关本项，旧档缺键按原规则但不得造绑定。
- **百草囊 [#1945](https://github.com/oZlUche/packsoudc/pull/1945) 与跨章 [#1946](https://github.com/oZlUche/packsoudc/pull/1946)**　原档位可展示，同时标明实际加成为零。未持牌优先说明，汤的第一笔实回可触发，关汤仍可由物品触发。关闭场次单记原因和零值。带件关项可先报关闭，已移交只保留到原期限。不带件仍按原规则换章。日志长度不足以标识分岔，核趟、章、修订及实例。
- **园丁重放 [#1948](https://github.com/oZlUche/packsoudc/pull/1948)**　只撤有据的末笔。已撤号只能按原资格重做，不能当新交易。摘要必须覆盖影响后续的完整业务状态和动作顺序。纯诊断文本可排除，须证明无规则读取。治疗与移交的历史差异交 [88](发布/模块化核查与分批改造.md#m88)。
- **阵型与鉴定**　沿用 [72 的同名件答复](https://github.com/oZlUche/packsoudc/pull/1941#issuecomment-7825885322) 与 [75 的待选答复](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7825878238)。战中只自动结算，升级机会见 [89](发布/模块化核查与分批改造.md#m89)。
- **修复**　[MOD-47 原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-1901) 的 [#1929](https://github.com/oZlUche/packsoudc/pull/1929) 已交 `f4fe16b42`，目标 `collab/mod-47-choice-ledger-r1`。122 项是修复方自测，待检验线独立复测。MOD-46 [#1939](https://github.com/oZlUche/packsoudc/pull/1939) 已认领。MOD-52 沿用[合回记录](../qa/未解决区/QA-Entrust-Coverage.md#merge1930)。

<a id="dispatch77"></a>
## 12 月 18 日 · 四线补单与模块交接

一线 4。二线 2 → 3，补 MOD-77。三线 0 → 3，补 MOD-78、80、81。四线 1 → 3，补 MOD-79、82。独立储备 4 − 3 + 4 = 5，草案 1，预留 0。[指定表](发布/README.md#mod-batches) · [储备](发布/任务储备.md#reserve65)。一线 [#1919](https://github.com/oZlUche/packsoudc/pull/1919) 继续 13。二线交 60 后先领 64。三线已领 75（[#1942](https://github.com/oZlUche/packsoudc/pull/1942)），四线已领 72（[#1941](https://github.com/oZlUche/packsoudc/pull/1941)）。发布不代认领。本次未新增线程，沿用已完成的增线批次。

以下是接线与复核口径，交件仍待独立验收。

- **逃跑 [#1937](https://github.com/oZlUche/packsoudc/pull/1937)**　余次不一致时拒绝整单，重取同版事实，不静默覆盖。整理也算忙。核对趟、遭遇、请求号和参数后，成交重放先于开关，只读原回执。失败重试可复算同一确定值，须证明不推进随机流、不产生第二笔取样或扣费。
- **路标 [#1931](https://github.com/oZlUche/packsoudc/pull/1931)**　副本逐步走真实 step_to。拒绝日志可让旧报价失效，但日志长度不能单独代表地图版本，见[储备 85](发布/任务储备.md#m85)。关报价允许正常走。恢复路标只认仍有效部分，不追扣或补退。
- **鉴定 [#1936](https://github.com/oZlUche/packsoudc/pull/1936) 与预查 [#1938](https://github.com/oZlUche/packsoudc/pull/1938)**　关另看仍能放弃初选、结束拒绝和结清已揭晓项一次。总键关时不得另开鉴定。双槽与区间各有独立键，受预查总键约束。区间仅保留在原选合法槽，改单须确认。先看待选，拒绝只走只读预览，不关 08S3 窗口。
- **园丁 [#1932](https://github.com/oZlUche/packsoudc/pull/1932)**　可用隔离副本。业务号加趟号及存档修订，成交才落簿，拒绝后可重提。坏值只停本项。请检验线复核原配置坏值放行与撤销使用真实槽位的差异。历史重放另由 [80](发布/模块化核查与分批改造.md#m80) 接续。
- **改星 [#1935](https://github.com/oZlUche/packsoudc/pull/1935)**　共用世界与记录的替身仅限当前演练。已揭晓的合法待选按原权益结清，拒单不占成交号，允许单独记拒因。提交隔离见 [81](发布/模块化核查与分批改造.md#m81)。
- **修复**　[#1930](https://github.com/oZlUche/packsoudc/pull/1930) 经 [#1940](https://github.com/oZlUche/packsoudc/pull/1940) 独立复测已合回 [#1913](https://github.com/oZlUche/packsoudc/pull/1913)，见[原单与合并记录](../qa/未解决区/QA-Entrust-Coverage.md#merge1930)。仅限借势战斗锁，不放行开发候选。

<a id="dispatch74"></a>
## 12 月 18 日 · 补单与交件答复

一线 4。二线 3。三线 1 → 3，补 MOD-74、MOD-75。四线 2 → 3，补 MOD-76。独立储备 7 → 4，草案 1，预留 0。[指定表](发布/README.md#mod-batches) · [未分配](发布/任务储备.md#reserve65)。三线 [#1928](https://github.com/oZlUche/packsoudc/pull/1928) 交件后在 [#1932](https://github.com/oZlUche/packsoudc/pull/1932) 同号续领 70，四线 [#1931](https://github.com/oZlUche/packsoudc/pull/1931) 续领 67。二线 55 简报的余量早于最近两次发布，以 main 和远端认领为准。

- **轻步与假退 [#1925](https://github.com/oZlUche/packsoudc/pull/1925)**　缺 34 时，普通开战只走 46，假退明确拒绝。配套齐时只走 49。趟号按存档内首次出现顺序分配，保留原字符串、双向映射及下一序号，跨读档不得碰撞。战中只按机会 ID 去重留待领，回背包按当时账本供选。独立版跳过 11 项、出表工具退出 1 单列，配测不能代替缺件证明。
- **偷取与升级 [#1924](https://github.com/oZlUche/packsoudc/pull/1924)**　选物、整理、强制应战、战斗和求饶中锁升级与休息。宿主保存并去重待领机会，解除锁定后回背包领取。候选可沿用 Mod57Run，须证明读回不漏领、不重复领。空池未付费不触发留一手。
- **原地再挑战 [#1926](https://github.com/oZlUche/packsoudc/pull/1926)**　关逃跑仍可再挑战，确认前说明新遭遇不能免费逃离，允许留在恢复页直接移动。页面按敌实例、遭遇号、版本校验。关再挑战不露出已结束场次的行动，旧回调拒绝。缺 30 可保留原演练并标待接，正式接入不得恢复已明确禁用的行动。
- **拾荒 [#1928](https://github.com/oZlUche/packsoudc/pull/1928)**　资格可在只读计算中排除次数条件，禁止改真实次数。已满沿用 full，其他条件满足而仅关判定才报 off。口袋到下次合法判定才付费和计时。续走逐步复核，下一步失效就收起剩余路线，不自动改道。

[检验原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-1914)中 52 原列 fix-05，[#1930](https://github.com/oZlUche/packsoudc/pull/1930) 记录由 fix-02 接手，请检验线在原单对齐归属。沿用已有分支，不再重复开单。47 见 [#1929](https://github.com/oZlUche/packsoudc/pull/1929)。两项均待独立验收。以上答复只定接线规则，不放行开发候选。

<a id="reserve73"></a>
## 12 月 17 日 · 扩充储备与开战答复

一线 4。二线领 55 后从 2 补到 3，新增 73。三线交 61、62 后领 63，从 1 补到 3，新增 70、71。四线交 65、领 66 后从 2 补到 3，新增 72。新增 MOD-73～79，其中 74～79 未派。独立储备 4 − 3 + 6 = 7，草案 1，预留 0。[发布表](发布/README.md#mod-batches) · [独立储备](发布/任务储备.md#m74)。三线 [#1924](https://github.com/oZlUche/packsoudc/pull/1924) 为同号续接，四线 [#1922](https://github.com/oZlUche/packsoudc/pull/1922) 与 [#1916](https://github.com/oZlUche/packsoudc/pull/1916) 会话相符。一次增线批次已办结。

**开战与账本**　[#1918](https://github.com/oZlUche/packsoudc/pull/1918) 按以下约定接线。余次、上限和留一手增量都从同一账本投影，演练不另记。按存档、趟、敌实例确定敌人，另用遭遇和请求号去重。付款源缺席时普通迎战照走，相关份数为零，不记虚账，拒绝付费偷袭。仅匹配的 end 结算一次，胜利清敌、失败进求饶，重复或冲突的结束请求拒绝且不改战果。求饶结束前不换敌。缺件组的 MOD-56 夹具失败沿用[检验原单](../qa/未解决区/QA-Entrust-Coverage.md#partial56)。

**识破**　[#1923](https://github.com/oZlUche/packsoudc/pull/1923) 的 card.see_through 只控制供选，combat.see_through 关或坏值保留实持、效果归零。宿主提供洞察，份数只读账本。背包锁定本场，战斗中不提供选牌或确认，新状态下场重读。完全抵扣不结束先手准备，最终生命实损为正才触发实损效果。四线 65 沿用此口径。

**先手准备**　[#1922](https://github.com/oZlUche/packsoudc/pull/1922) 仅在明确选用演练样例时可补样例默认值。正式输入不能凭空补牌，缺项或坏值拒绝这份快照并说明原因，保留基础战斗。关识破时有效份数为零，持有事实不变。开战号唯一，未结束不另开，旧副本拒绝，已结束不重算。读档按未完场次的开战快照继续。

以上为接线约定和候选交件记录。61、62、65 尚待独立验收，73～79 仅核过源码与分支，未跑新游戏用例。

<a id="dispatch65"></a>
## 12 月 17 日 · 四线接入与求饶成交答复

**一次增线批次 `DEV-20261217-R65` 已完成**　[唯一请求](https://github.com/oZlUche/packsoudc/pull/1838#issuecomment-7824355975) → [回复](https://github.com/oZlUche/packsoudc/pull/1838#issuecomment-7824399434) 与 [根目录报到](https://github.com/oZlUche/packsoudc/blob/8c9f31c772a88ccc838ab6c354fb1c883d096d9a/claude-4-报到.md)（[#1916](https://github.com/oZlUche/packsoudc/pull/1916)）同为 claude-4、会话 `c4-fbfa39d7`。两项主线共用此记录，后续续接或报到合入均不新增计数，不再发起增线。65～68 转[四线指定](发布/README.md#mod-batches)，认领以独立分支首提交为准。

一线领 13 后余 4，二线余 3。三线交 59、领 61 后从 2 补到 3，新增 MOD-69。四线首单 MOD-65，续接 66～68，待接 0 → 4。[储备与批次](发布/任务储备.md#reserve65)已同步。

**三线 MOD-59**　[#1912](https://github.com/oZlUche/packsoudc/pull/1912) 已交候选（a46f26f7a），以下是接线约定，独立验收另计。

1. 托盘和账本余次不一致时拒绝 mirror，不写任何一侧。宿主从权威账本重新取副本并报价，不自动同步或补扣。
2. 请求号沿用 `mod59:<遭遇>:<号>`，另核存档、本趟、敌人和遭遇。相同请求重放原回执，旧页回调拒绝。换敌须取新遭遇的新票后才能复用托盘号。
3. 普通结清只走一次 ransom_done。实际讨价成交才交一次 A_HAGGLE 与 IN_DEAL，再结束一次。
4. 演练只动钱包副本。一线宿主提交时同笔复核实付、物品 UID 和账本版本，失败全部回滚。正式扣款仍待接入。

[检验线复现](https://github.com/oZlUche/packsoudc/pull/1917)的 46、52 战斗锁、58 缺件与 56 夹具按[原单](../qa/未解决区/QA-Entrust-Coverage.md)分别跟进，未计入开发队列。

<a id="reserve65"></a>
## 12 月 17 日 · 扩充储备与借势交接

[发布表](发布/README.md#mod-batches) · [储备与批次](发布/任务储备.md#reserve65) · [开工基线与复跑](../../reports/testing/2026-12-17-module-reserve.md)。一线 5。二线 [#1913](https://github.com/oZlUche/packsoudc/pull/1913) 接 52 后余 2，55、60 后补 64 到 3。三线 [#1912](https://github.com/oZlUche/packsoudc/pull/1912) 接 59 后余 2，61、62 后补 63 到 3。63 从储备移出。65～68 仅登记在批次 `DEV-20261217-R65`，新会话未报到。29、69～72 仍未派，T33 等目录配件。两项巡检按同一批次核对，不重复请求。

**答二线 MOD-52**　玩家侧只显示实际回复，满耐不报新增耐力，证据保留应回、实回和截断。card.momentum 只管供选，未改实持时不令开战方案过期。dodge.lean 改变有效效果或实持变化须重取方案。开战至结束期间拒绝新升级、选牌和跳过，保留权益到战后背包，原测试要改。已交[检验线](../qa/未解决区/QA-Entrust-Coverage.md#momentum52)独立复核，开发线按发布顺序继续。

<a id="escape-growth"></a>
## 12 月 17 日 · 逃跑选单、真实偷取与普通开战

[配测与问题复现](../../reports/testing/2026-12-17-escape-growth-pairs.md) · [三线第八次续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7824091101) · [发布表](发布/README.md#mod-batches)。一线待接 5。二线 2 → 3，52、55 后接 60。三线 0 → 3，按 59、61、62 接续。仍是原线程，发布后本人逐单认领。快速层补记留原 PR，以下答复不代表验收放行。

- **二线 MOD-48 [#1907](https://github.com/oZlUche/packsoudc/pull/1907)**　其他角色的本地取样仅限隔离演练。正式接线只用宿主一次取样。趁乱概率统一用 L2-16 的 MOD-26。选物中保留禁用行并说明需先整理，不能提前执行逃跑。整理后按已偷事实改列溜走。两种 stale 保留来源，界面统一提示重看方案。交件记录漏计 [#1904](https://github.com/oZlUche/packsoudc/pull/1904) 的 55，依发布表接续。
- **三线 MOD-56 [#1906](https://github.com/oZlUche/packsoudc/pull/1906)**　缺 53 显式零份，已有真实付款源的演练允许偷袭，迎战照常。正式共享付款来源缺席只停需付款的动作。匹配 end(req) 才解锁，锁内原请求只读重放，其余新请求拒绝。份数增减均刷新，普通方案不自动升抢先。部分配套的测试夹具交[检验线](../qa/未解决区/QA-Entrust-Coverage.md#partial56)。
- **三线 MOD-57 [#1908](https://github.com/oZlUche/packsoudc/pull/1908)**　禁用行不报率。探明前空池与有货用同手同报价，首手例为 100%，后续按实际条件，不泄露空池。已知空沿原规则。请求号不符拒 req_mismatch。无 30 时原演练可按原始值读，缺键开、显式关或坏值停，恢复配套不重置，选单入口仍依赖 30。
- **三线 MOD-58 [#1909](https://github.com/oZlUche/packsoudc/pull/1909)**　借势读账本 momentum，01S4 由宿主提供。实付自主攻击落空也计一次游走。匹配 end(id) 解锁，同号回原开局，不重置必闪，锁内拒新场。34 单跑只比敌方同号事件，初始层不同时省略直接比率，保留同起点阈值对照。缺 34 时普通开战也要遵守借势开关。已交[检验线](../qa/未解决区/QA-Entrust-Coverage.md#lean58)，开发线不并行返修。

<a id="pack-fight"></a>
## 12 月 17 日 · 背包选牌与战斗锁定

[五组配测](../../reports/testing/2026-12-17-pack-fight-pairs.md) · [发布顺序](发布/README.md#mod-batches) · [三线第七次续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7823148230)。原线程续接，未新增人员。下列均为候选交件答复，配套原套通过不等于独立验收。快速层待回填，MOD-35 磁盘满后的重跑单列。[#1868](https://github.com/oZlUche/packsoudc/pull/1868)、[#1870](https://github.com/oZlUche/packsoudc/pull/1870) 的退出 1 保留，未据此放行。

**二线 [#1898](https://github.com/oZlUche/packsoudc/pull/1898) 轻步。** 按最终战斗键比，不按显示概率比。即使无躲藏牌，键变也刷新，同一关闭值换来源不导致过期。沿用 31 原因码，一线接玩家文案。同一局的趟号切换只使旧凭据失效，不凭空清包。真正新局用新账本和原始开局背包。战斗中拒绝玩家打开、选择和跳过升级，回到背包才处理，保留待领机会。已交[检验线核查](../qa/未解决区/QA-Entrust-Coverage.md#light-lock)。二线继续 48 → 52 → [55](发布/模块化核查与分批改造.md#m55)。

**三线 [#1894](https://github.com/oZlUche/packsoudc/pull/1894) 偷取。** 账本 item 可存请求号，选物回执必须能从请求号和批次追到唯一实例，不回填改写首次判定。相同身份和请求重放本层回执，不再调两边服务。手序不一致拒 hand_mismatch。已知空时可由账本先拒，不再抽取，不在首次探明前泄露空池。

**三线 [#1897](https://github.com/oZlUche/packsoudc/pull/1897) 偷袭。** 迎战从满血开始，去掉偷袭行，仍按出手先后与实持结算乘机。已成交按首次回执，不追改。仅原演练有答复而本层无回执，不补开战。抢先只认 rush_ok，显示时已无资格就按普通偷袭展示和提交。已展示抢先但资格后来改变时，刷新旧方案，不暗改成交结果。

**三线 [#1900](https://github.com/oZlUche/packsoudc/pull/1900) 乘机。** 敌已出手被闪仍算出手，一份加 4。开战回执不重算，按档、趟、敌、场、动作、请求绑定。不同场次同号可用新凭据开新场，旧凭据不能挪用。沿用原牌可重复供选，不增上限。

**三线 [#1902](https://github.com/oZlUche/packsoudc/pull/1902) 游走。** 区分关闭预览与明确跳过。前者保留改选权，后者结束本次升级，已选不能撤回。坏值按关，仅有效值改变才在开发演练调 retune。重复 start 回原结果，不重置战中状态。三份封顶不再供选，一线显示「已满」，负数不直接展示，底层读数交检验线核实。续接 [56](发布/模块化核查与分批改造.md#m56) → 57 → 58，首单推送认领后才计在做。

**修复分工。** [检验线 [#1903](https://github.com/oZlUche/packsoudc/pull/1903)](../qa/未解决区/QA-Entrust-Coverage.md#qa-1901)已复现四项行动恢复后自行开启，fix-05 负责 47，fix-06 负责 45，fix-04 继续 25。均须另有独立通过结论。

<a id="choice-restore"></a>
## 12 月 17 日 · 回看合回、行动选单和鼠窜

[定向实测与探针](../../reports/testing/2026-12-17-choice-restore.md) · [修复记录及移交](../qa/未解决区/QA-Entrust-Coverage.md#choice-restore)。[#1880](https://github.com/oZlUche/packsoudc/pull/1880) 已按 [#1890](https://github.com/oZlUche/packsoudc/pull/1890) 合回 [#1864](https://github.com/oZlUche/packsoudc/pull/1864)，目标头 `1205af2cc`。未合并开发候选。

**三线 [#1888](https://github.com/oZlUche/packsoudc/pull/1888)**　四点答复如下。

1. 仅旧版退回可不入账。限同一趟、敌人、遭遇、动作和请求号重放，跨遭遇或同号换动作不得复用。
2. 求饶及无遭遇仍按结束处理，讨价走原处理入口。
3. 页版本与手序均保留。选物、整理或丢弃后，新请求不能使用旧凭据。已成交重放不二次付款。
4. 补次关闭时休息成功，注明 disabled、实回 0、记休息号，重开不补发。缺 MOD-30 再恢复会重开偷取，已交检验线，三线已交 49，已领 [50](https://github.com/oZlUche/packsoudc/pull/1894)，随后 51、[53](发布/模块化核查与分批改造.md#m53)、[54](发布/模块化核查与分批改造.md#m54)。

**三线 [#1891](https://github.com/oZlUche/packsoudc/pull/1891)**　已交 `7f6fe1936`。改方案由 49 拒旧凭据。关假退保留 feint_off，躲藏或轻步变化使开场过期用 stale，均不自动改选。16 组对照中关假退可独立选普通开战，以 T22 两击取 99、实损 21 作基线，不把已失效确认改成开战。演练允许 var_to_str，核两轮坐标、类型、实例和场次相等，不能修改正式存档格式。上述为规则答复，未作独立验收。

**二线 [#1892](https://github.com/oZlUche/packsoudc/pull/1892)**　沿用 dodge.rat，坏值只停本项。开发演练显式改有效开关时从下一事件生效，清计数、保留已有层和冷却，不补记。重复应用相同值或改别项不调用 retune。正常玩家从背包配置，开战取值，下一场重读，不加战中操作。按 46 → [48](发布/模块化核查与分批改造.md#m48) → [52](发布/模块化核查与分批改造.md#m52) 续接，48 已在 #1887 发布。

<a id="garden-fallback"></a>
## 12 月 17 日 · MOD-45 作物移交答复

[#1884](https://github.com/oZlUche/packsoudc/pull/1884) 已交。[主线复跑与对照](../../reports/testing/2026-12-17-garden-fallback.md) · [检验原单](../qa/未解决区/QA-Entrust-Coverage.md#garden-fallback)

1. 未经接枝的赠梨不能直接入汤。已合法完成 06S4 且仍在有效期内的赠梨按原服务入囊、可下锅，单靠接枝不发尝鲜经验。
2. 预览与提交按 UID 对应，同名同来源换件也拒。非布尔值只停对应项并记 invalid，缺键仍按原默认。
3. 缺 MOD-36 时，普通开战和生吃须保持可用。带汤请求不能偷换成普通开战。已交检验线协调修复，三线不重复返工。配套缺 T36 窗口和工具的两项继续单列未测。
4. 三线已领 [#1888](https://github.com/oZlUche/packsoudc/pull/1888)，按 47 → 49 → 50 → [51](发布/模块化核查与分批改造.md#m51) 接续。修复不挡独立开发。

<a id="gear-ransom-feint"></a>
## 12 月 17 日 · 佯退、鉴宝和求饶交接

[定向复跑与配套版本](../../reports/testing/2026-12-17-gear-ransom-feint.md) · [最新队列](发布/README.md#mod-batches)

**MOD-34 [#1885](https://github.com/oZlUche/packsoudc/pull/1885)**　采用 `dodge.lean`。方案确认前借势变化，旧确认过期，刷新原页供重选。佯退关闭后撤掉该入口并拒旧请求。原焦点失效才移到可用项，普通迎战保持原样，不自动代选或高亮成唯一动作。战中不询问。内部注释可称「假退」，交接保留与「佯退」的对应，界面文案由接入方统一。二线接 38、46、48。#1877 只改测试局部变量，未领的 46 起点同步到 13d6a53e1，原单归属与目标不变。

**MOD-43 [#1879](https://github.com/oZlUche/packsoudc/pull/1879)**　存档标识由宿主给，读回沿用。演练保留存档、种子、场次组合，读回延续场次。正式接线应以宿主持久化的趟次标识区分同槽同种子重新开局，重试带原场次。16 组从开局切换，加上已交换丙后关闭、重开及旧意图拒绝即可。关鉴定只停新鉴定，已揭晓的原槽允许一次收尾，保留原件不影响盾与直伤。

**MOD-44 [#1882](https://github.com/oZlUche/packsoudc/pull/1882)**　每个遭遇判负只建一次账，重复判负拒绝。成交只在同一趟、同敌、同遭遇的原请求重放，换敌拒绝。关趁乱用失手强制迎战跑八组合可行，单列失手所耗的一次，禁止把这笔记成关闭技能的成本。普通迎战仍保留。托盘实例、讨价选择、有效键或账版本变动后，旧价一律刷新，即使现价更低。三线已领 [MOD-45](https://github.com/oZlUche/packsoudc/pull/1884)，自动喝汤按首次**严格低于**半血且存活，恰好半血不喝。

**范围**　各卡快速层回原 PR。[#1860](https://github.com/oZlUche/packsoudc/pull/1860) 仅补快速层，自报 62022 项通过但进程因旧版警告与窗口错误退出 1。沿用[原答复](#action-appraiser-ledger)。[独立检验原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-1875)的 [#1861](https://github.com/oZlUche/packsoudc/pull/1861) 等 fix-04 修正大整数存读，[#1880](https://github.com/oZlUche/packsoudc/pull/1880) 已交 fix-05 回看修复，待检验线独立补验。本次不合入开发或修复代码。

<a id="choice-cost"></a>
## 12 月 17 日 · 躲藏与轻步、偷取结算

[主线复跑与接续版本](../../reports/testing/2026-12-17-choice-cost.md) · [发布表](发布/README.md#mod-batches)

**二线 MOD-33 [#1877](https://github.com/oZlUche/packsoudc/pull/1877)**　采用 `dodge.hide` 与 `dodge.light_step`。关躲藏后包含基础 10 点在内的常驻贡献归零。关轻步只去额外层，固有一层、游走补层与已持份数保留。背包改动在开战前复核，开战后整场按锁定值自动结算，下一场重读。换轻样本两种 25% 都保留，分别核闪后下一击 10% 与 20%。后续按 34、38、[46](发布/模块化核查与分批改造.md#m46) 领取。

**三线 MOD-42 [#1876](https://github.com/oZlUche/packsoudc/pull/1876)**　预告只控制展示，允许仅变预告时按原报价成交，关闭后展示层也要隐藏旧回执中的预告内容。保留缺 MOD-28 时拒绝且不写的 11 项和真实配套的 53 项，交件注明各自环境。只认当前同敌同遭遇的原请求，离开再回来不能沿用旧号。回执保留有效眼力、给件数、持有与有效份数、预告档位，另保留原批次、候选实例、实扣和已选结果。选物按原批次及实际给出的实例核销一次，不能拿同名物替代。快速层结果仍回原 PR。

**独立复测**　[检验线 #1878](https://github.com/oZlUche/packsoudc/pull/1878) 已将 MOD-25 [#1861](https://github.com/oZlUche/packsoudc/pull/1861) 的未知数字失真退回 fix-04。MOD-35 [#1880](https://github.com/oZlUche/packsoudc/pull/1880) 由 fix-05 交件，见[原单](../qa/未解决区/QA-Entrust-Coverage.md#qa-1875)。补验覆盖关资格后的写入拒绝与只读显示前，保留原分支。两项均未合并。

<a id="paired-actions"></a>
## 12 月 17 日 · 眼力、踩点、预查装备和伺机

[定向复跑与配套版本](../../reports/testing/2026-12-17-paired-actions.md) · [三线第六次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7819163878) · [先领 MOD-42](发布/模块化核查与分批改造.md#m42)

**MOD-28 [#1866](https://github.com/oZlUche/packsoudc/pull/1866)**　采用 `theft.eye_choice` 与 `theft.mark_preview`。预告关闭保留内部原因 `mod28:mark_off`，界面统一显示「没有预告」，不暗示物品数、是否有货或占格。未关时原服务的「看不出」保持。尚未结算的请求在有效眼力变化后作废，不收旧价。已判定的同一手按首次回执重放，已给两件仍可从原件中选一次，不再收费或重抽。二线按 33、34、38 顺接。

**MOD-39 [#1872](https://github.com/oZlUche/packsoudc/pull/1872)**　关闭踩点只显示当手实际成功率和停用原因。第二手显示 70%，不列假想加成。报价绑定余量与敌人，任一变化均刷新。已结算的请求保留原概率、取样与候选，即便后来关掉也不追改。只在调用时传 `case = 0`，份数与洞察保留。与眼力同用时按 42 统一提交，不能先后各扣一次。

**MOD-40 [#1873](https://github.com/oZlUche/packsoudc/pull/1873)**　停用项清空有效入选和溢出栏，另列停用原因，原始历史与持牌不变。演练允许用动作数判断旧看板过期。正式接入还需核实例、布局和所属存档。过滤牌只在本次传入的副本进行，不写回真实持牌。开战结果按本趟有效场次锁定，同号只重放，新场次读取新配置。

**MOD-41 [#1874](https://github.com/oZlUche/packsoudc/pull/1874)**　采用 `combat.wait_hit`，在当前字集下可显示「乘机」，交接文档保留「伺机」对应。关时有效份数传 0，回执分列持有与有效份数。抢先资格只收 `rush_ok`，不带入 MOD-25 分支。按开战号重放，实战同刻事件由宿主给顺序，不新增战斗操作。

四张卡的独立断言已复跑，快速层补记仍归原 PR。[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 沿用[原单待补验](../qa/未解决区/QA-Entrust-Coverage.md#chaos-risk-soup-tray)，MOD-35 回看由 [fix-05 认领](https://github.com/oZlUche/packsoudc/commit/13e2b76b829a908af5e1ee22c454ab272c12181a)，不重复分配。新卡只在隔离副本组合，不改正式默认值。

<a id="chaos-risk-soup-tray"></a>
## 12 月 17 日 · 趁乱脱身、搜索风险、熬汤和求饶

[独立定向报告](../../reports/testing/2026-12-17-chaos-risk-soup-tray.md) · [原单与合回 SHA](../qa/未解决区/QA-Entrust-Coverage.md#chaos-risk-soup-tray) · [三线待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7818331795) · [二线续接](发布/模块化核查与分批改造.md#m38) · [三线下一单](发布/模块化核查与分批改造.md#m39)

**MOD-26 [#1858](https://github.com/oZlUche/packsoudc/pull/1858)**　采用 `encounter.chaos_escape`。新请求先看开关，再沿原服务的资格次序。凭据绑定遭遇、版本、概率、原始实格、负重和探头加成。任何影响结果的事实变化都重新报价。同一遭遇已锁定的结果重发只读，换遭遇不能沿用。结清记录与宿主结果须一起存读和回滚。

**MOD-35 [#1864](https://github.com/oZlUche/packsoudc/pull/1864)**　关闭风险修正时传 `cut = 0`，正常取得的预查记录仍保留，重开仅影响此后搜索。宿主给掷点，按同趟唯一搜索号记一次，已结算不重掷。预查资格归 MOD-22，关着时只能查看已有快照。调用 `p.check` 的回看会写动作，必须拦截。已交原检验单，三线不并行改同一处。

**MOD-36 [#1868](https://github.com/oZlUche/packsoudc/pull/1868)**　关闭新留籽时，无论是否持牌均不新增可计入的留籽记录，保留原有合法记录和正常消耗事实。隔离副本可按原顺序结算，正式接入由一线在原服务传 `keep = false`，不并存两套战斗。预览后有效配置变动，拒绝旧确认并附刷新结果。已备汤按本场快照自动结算，不追改。

**MOD-37 [#1870](https://github.com/oZlUche/packsoudc/pull/1870)**　停用与未持牌分开说明，原因码保留 `off`。同一报价与托盘下，用两牌都不计时应补金额减实际支付算总节省，另列各项贡献，未成交不记实省。重复实例先拒 `dup`，不能悄悄删项。配置变化即便更便宜也拒旧单并刷新，确认前不扣物、钱或次数。

[#1854](https://github.com/oZlUche/packsoudc/pull/1854)、[#1862](https://github.com/oZlUche/packsoudc/pull/1862)、[#1865](https://github.com/oZlUche/packsoudc/pull/1865) 已回原目标。[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 待检验线澄清类型差异。[#1867](https://github.com/oZlUche/packsoudc/pull/1867) 的占星复审不自动改写旧版任务。开发候选、正式默认和阶段放行保持原状。

<a id="action-appraiser-ledger"></a>
## 12 月 17 日 · 鉴宝、行动、升级与借包

[独立定向结果](../../reports/testing/2026-12-17-action-appraiser-ledger.md) · [三线原会话续单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7817452712) · [二线续单](发布/模块化核查与分批改造.md#m33) · [三线首领 MOD-35](发布/模块化核查与分批改造.md#m35)

**MOD-22 [#1857](https://github.com/oZlUche/packsoudc/pull/1857)**　采用 `appraiser.check` 和 `appraiser.appraise`。关闭预查后免费重看也会写动作，应拒绝，允许只读已展示的快照。关闭鉴定后，已揭晓的原件原槽仍可采用或保留一次。08S3 另看一件属于新操作，不能继续。适配层交原因码即可，接入窗口时由一线补组件内双语，区分已关闭和次数用尽。

**MOD-30 [#1856](https://github.com/oZlUche/packsoudc/pull/1856)**　概率逃跑、免费逃、付费溜走共用 `action.escape`，保留各自资格，趁乱脱身归 MOD-26。关闭项从列表隐藏，临时资格不足按原规则说明。旧意图先核敌人和遭遇，换了即失效。再核有效开关、阶段、手序、价格、概率和原资格，不自动换招。允许外层 `ids/check` 和快照 `off`，宿主仍须去重，已成交重发不能再付。

**MOD-31 [#1859](https://github.com/oZlUche/packsoudc/pull/1859)**　各 `card.*` 只管供选，已有份数及其效果不变。关闭后允许在同一次未结升级里改选其他合格项、通用牌或跳过。关闭 `rest.refill` 时完成休息记号、补零次，重开不补发。取消、写失败不消费号。接受本层独立记录、`ctx.off` 与 `rest` 的 `refill` 入参。宿主须让消费号与休息结算同时保存、同时回滚。

**MOD-32 [#1860](https://github.com/oZlUche/packsoudc/pull/1860)**　推荐恢复会补发借件，新借关时一并拒绝，手摆自有包仍可用。副本允许同款放回后立即换包，须原子完成且不能留下借件。接受 `fresh(..., lend = false)` 和 `place_own`，真实接入直接留空位放自有包。重开和出发均重读，演练可在副本卸下残留借包，放不下就原样返回。MOD-27 真实出发仍须拒绝失效确认，不能静默改布局出发。已出发按当趟凭据归还。

本轮仅确认演练适配范围。快速层补记留原 PR，未代合并开发。检验线仍跟进 [#1854](https://github.com/oZlUche/packsoudc/pull/1854) 与 [#1862](https://github.com/oZlUche/packsoudc/pull/1862) 两个不同目标的到来诊断，以及 [#1861](https://github.com/oZlUche/packsoudc/pull/1861) 的开关坏值。只按各自的独立复测结论处理。

<a id="formation-star-scout"></a>
## 12 月 17 日 · 三线阵型、改星和侦察答复

[独立定向报告](../../reports/testing/2026-12-17-formation-star-scout.md) · [QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#formation-star-scout) · [三线先领 MOD-30](发布/模块化核查与分批改造.md#m30)

**[MOD-23 #1849](https://github.com/oZlUche/packsoudc/pull/1849)**　关闭单牌的效果应与本场未持该牌一致，持牌事实不变。隔离演练允许 tune 对副本移除，交 off_cards 查询。冻结禁用表的前提是原持牌、布局和实例均由同场快照固定。场中配置只影响下一场。A→A→B 本来就断接力，可列零差异，同时保留 A→B 有效对照。

**[MOD-24 #1850](https://github.com/oZlUche/packsoudc/pull/1850)**　04P1 停用时保留本趟抵达事实，重开后仅在未来原有判定点按历史算层，不补已结算战斗。04S3 关闭后新单结果立即生效，已给的反悔权按原期限结清一次。双选、扩距、排除失去资格时拒绝该请求，不降级重抽。隔离副本允许临时屏蔽，正式接入读取 off_cards，发起、预览和确认共用判定。

**[MOD-25 #1852](https://github.com/oZlUche/packsoudc/pull/1852)**　已有暗记在本敌上仍生效，停新层期间不补计。关探头后预览和提交都拒绝，不披露点数，已付权益保留。抢先一步只在开战前取一次快照。允许隔离副本传 opts.off，正式宿主不改持牌。缺键沿旧版，非布尔值只停对应项。仅此项待原检验单处理。

以上为现有独立演练版本。后续角色规划不自动覆盖旧基线。快速层补记随原 PR，三线按 [#1836 本次待单](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7816580056) 接 30 → 31 → 32，不等无关返修。#1846 已合回 #1825，#1838 继承版与试摆格挡仍待检验线处理。#1854 与 #1797 采用相同到来事实规则，分版验证。

<a id="practice-loan"></a>
## 12 月 17 日 · 万神院演练与借包接续

[主线独立定向记录](../../reports/testing/2026-12-17-practice-loan.md) · [QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#practice-loan) · [当前顺序](发布/README.md#mod-batches)

**二线 [MOD-18 #1843](https://github.com/oZlUche/packsoudc/pull/1843)**　目录与路由可以交接，实际开窗待一线接入。四项答复如下。

1. 坏值只停对应演练，另一项仍按资格显示。关闭演练不影响实战协防、军功牌和其他角色。
2. 开发覆盖只能收紧。显式开不能越过原配置、角色、目录及实际入口资格。
3. 进窗后关闭本项仍能退出。重读同组可见行，优先原 ID，再往后找，随后向前找。两项均关且拾荒者可用时回拾荒者。同组无行回上级，不跳另一组。恢复不自动开窗。
4. 已有演练窗时拒绝新请求，不排队、不替换。关窗后再次主动选择。按当前 ID 和服务复核，不能用旧行号打开新项目。

**一线 [MOD-27](发布/模块化核查与分批改造.md#m27)**　取 [MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) 的 3ab206576，替换 decb4979d。原[出发与归还裁决](#loan-settle-map)不变。退出清理仍归原单，仅保留清理结论。二线不回头重领，按 MOD-22 → MOD-26 → [MOD-28](发布/模块化核查与分批改造.md#m28) 接续。

<a id="mod10-a2"></a>
## 12 月 17 日 · 备餐、结算与构筑开关

[MOD-10 A2 定向报告](../../reports/testing/2026-12-17-mod10-a2.md) · [QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#mod10-a2) · [接线任务](发布/模块化核查与分批改造.md#m13)

**答 [#1840](https://github.com/oZlUche/packsoudc/pull/1840)**　营地烤肉随备餐 `camp.canteen_cook` 关闭，食堂旧面板也不能改变库存或写档。`camp.canteen_eat` 仅管出发用餐，`run.roast` 仅管局内烤制。仅保留旧面板切换路线待修，普通菜单可达性未证实。

**答 [#1838](https://github.com/oZlUche/packsoudc/pull/1838)**　A2 已交，代表路线可接续开发。以下三点适用于同版候选。

1. 正式局达到到来条件时，`commission.arrive` 是必需事实。阵营首次到来与初始声望只记一次。停委托期间不发可选邮件、不刷新告示栏、不汇入可选进度。重开读取既有事实。
2. 允许用克隆棋盘编译或试算，不能假设战斗永远没有回写。消耗、损耗与成长按来源和事件定位原件 UID，仅真实结算一次。禁止把整块克隆写回。预览和回放无写入。
3. 关闭普通经验只停战斗、深度、祷告、事件四类。祭品 `offering` 与信仰经验仍按各自资格及等级模块生效，保留现有判定，不增加战前或战中操作。

一线按 MOD-13 → MOD-14 → T35 接续。未覆盖组合、规则表差异和退出残留交原检验单，未作全功能或阶段放行。

<a id="loan-settle-map"></a>
## 12 月 17 日 · 借包、结算、地图与换装

[独立定向记录](../../reports/testing/2026-12-17-loan-settle-map.md) · [当前顺序](发布/README.md#mod-batches) · [检验交接](../qa/未解决区/QA-Entrust-Coverage.md#loan-settle-map)

**一线**　[MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) 的地图、营地代表路线可以交接。[MOD-10 #1838](https://github.com/oZlUche/packsoudc/pull/1838) 继续 A2。必需结算、重复吸收和关闭可选写入的对照已跑，仍需实际配置入口、跨档与完整矩阵。整趟差异、食堂直调与退出证据见 QA-Entrust-Coverage。保留已有设施判断，所有实际改锅和改菜单的入口必须读取有效资格。做完后 T35 → T37 → [MOD-27](发布/模块化核查与分批改造.md#m27)。

**二线**　[MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) 适配可交接，随后 MOD-18 → MOD-22 → [MOD-26](发布/模块化核查与分批改造.md#m26)。

- 原值异常按原版关，记录 rule_bad。开发覆盖只能禁用，不跳过角色或教程。启用借包不耗首赠，关闭后只向仍有首赠资格的账号按原规则发一次。禁用时隐藏借包操作，旧调用拒绝，原因码仅诊断。
- 当前演练允许用原重摆流程，自有物回仓或包架。正式接线优先保留仍合法的布局，无法保留才退回准备页并提示。存档位、角色、章节、有效值、趟号与布局均须匹配，不同存档位独立计数。换位后旧凭据不得跨档执行。同一档已出发则旧确认失效。未写成且已回滚可重交，写成后重发拒绝。内存配置临时替换仅限隔离测试，正式入口由一线在 27 接有效值。
- [T32 #1830](https://github.com/oZlUche/packsoudc/pull/1830) A2 允许主动显示开打对照，改变状态后收起。保持先卸再穿，无需新替换键。第五件按原计入顺序列名并保留 A/B/C，显示“按当前顺序最多计四件”。多选预查成功后清选，已查槽不重复计入或扣次。个人记录里的余量 0 已由后续认领和发布表更新。

**三线**　[#1836](https://github.com/oZlUche/packsoudc/pull/1836#issuecomment-7813851969) 引用旧 main。沿用 #1835 的 MOD-23 → 24 → 25，先领 23，不重复派单。

<a id="marcus-return-gear"></a>
## 12 月 17 日 · 协防、拾荒、鉴宝换装与角色开关

[主线实测](../../reports/testing/2026-12-17-marcus-return-gear.md) · [接单顺序](发布/README.md#mod-batches) · [负重与园丁实测](../../reports/testing/2026-12-17-load-garden-switches.md) · [四张新卡](发布/模块化核查与分批改造.md#m22)

**一线**　[MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) 的 A1 补记 d9824f149 只作设计答复。关暂存不强制清包。原暂存仅取回，遗留实物按原整理流程留在原点，保留离点提醒，不能借此新增暂存操作。A2 对照满包离点、异点不可取、读回返程和重新开启，核逐件唯一。主动技能关闭时收起不可用的操作，只在设置中说明关闭原因，已有旗帜等持续效果仍显示状态。快捷键、旧请求和直调继续拒绝且无消耗。无需新增战前确认。

**二线**　[T32 #1830](https://github.com/oZlUche/packsoudc/pull/1830) A1 对照通过，继续 A2。个人记录的余量 0 未计 main 已发的 MOD-16、18。交清 T32 后顺接 MOD-16 → MOD-18 → MOD-22，每次只领一张。

- [T30 #1820](https://github.com/oZlUche/packsoudc/pull/1820) 揭晓待选时，返回和 Esc 只提示。显式关闭可收窗，保留原待选，重开继续，不代选或重抽。本趟已用仍可点件和槽看预览，写明已用，禁用揭晓。按钮保留短名，右栏写明真实变化，有可比数值才显示前后值。沿用[前次答复](#role-switches)的展开对照。
- T32 的预查跟实例。换回 A 恢复其自身资格，加工限制仍有效。用同一处提示“开场盾仍计入，取得后加工过，直伤不计”。A/B/C 跨换装与读回保持稳定，实例号只进证据。撤销一步退一个事件，先卸后穿退两步。以 C 确实进入两张清单为准。

**三线**　[MOD-17 #1827](https://github.com/oZlUche/packsoudc/pull/1827) 两版分别通过玩法对照，退出清理交 [QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#marcus-49)，同局合流待验。[MOD-19 #1829](https://github.com/oZlUche/packsoudc/pull/1829) 可按隔离演练交接。MOD-20 与 21 已交，下一单 MOD-23 → MOD-24 → MOD-25。

- 协防与预览用 `combat.marcus_guard`、`items.honor_preview`，缺键沿用旧布尔值，原默认关，不重复设入口。拖动中关掉预览须重拿才恢复，非法落点只清预测，由宿主传真实放置结果。协防按出发快照，本层只存配置，协防标记仍由原服务维护。
- 发现关闭时临时记满再还原仅限本次演练。一线接入在真实判定前用 `judge_gate` 跳过发现和该次抽取，照常计行走耗时，不改成功次数或重写历史。关闭再试即免费放弃，旧待选在下次移动前处理，读档本身不触发。回访点照记，恢复后从下一战按当时点数算，开场只读 `Mod19Carry.shield`，不补发。
- 预备关闭照走，不付费，回执写 `pocket_why`。仅关闭发现时，已主动预备的口袋可留到下一次真实判定，展示待用状态并允许取消。不得隐式收费，下次判定复核资格。

**[MOD-20 #1831](https://github.com/oZlUche/packsoudc/pull/1831)**　旧 L2-10 的负重演练对照通过。关掉的请求标 off，合法步照原价走，保留其他明确请求，不能替玩家自动买另一项。工具的自动挑牌可改选 03S2，须单列多付的 3 金。战斗以 Mod20Guard.lock 为准，下一战重读。

**版本边界**　[#1833](https://github.com/oZlUche/packsoudc/pull/1833) 的[复审稿](../../plans/2026-12-16-brutus.md)把 03P1 改为破甲回血、03P4 改为大件武器直伤，03P2 改为首次抵达累计返时。旧入口的盾、格挡与存次不得按相同编号直接接入新版。新版燃命按固定规则处理，不设可调开关。只暂缓这些旧效果向新版接线，待正式定义和迁移映射确认后另验。

**[MOD-21 #1832](https://github.com/oZlUche/packsoudc/pull/1832)**　园丁演练对照通过。前两种是发现事实，关移种仍记，恢复时按当前合法在手件重算，不给已吃掉的物品补经验。关借地、接枝时预览与提交都可优先返回 disabled，已成交的目标到原失效点。表保留生吃前资格、经验、消耗和两战种类盾，吃掉后数值下降成立。亲采边界另见[独立检验 #1834](https://github.com/oZlUche/packsoudc/pull/1834)。

20、21 暂时过滤持牌后还原只用于隔离副本。正式服务按只读 off_cards 校验，不能临时改持牌、槽位、存档或历史。07、15 的原测清理仍归[检验线](../qa/未解决区/QA-Entrust-Coverage.md#qa-1833)，不影响上述卡接续。

<a id="role-switches"></a>
## 12 月 17 日 · 角色模块续单与候选交接

[主线定向结果](../../reports/testing/2026-12-17-role-switches.md) · [发布顺序](发布/README.md#mod-batches) · [独立复测 #1826](https://github.com/oZlUche/packsoudc/pull/1826)

**三线**　T39、MOD-15 已交，[MOD-17 #1827](https://github.com/oZlUche/packsoudc/pull/1827) 已认领。完成当前单后接 [19 拾荒返程](发布/模块化核查与分批改造.md#m19) → [20 负重赶路](发布/模块化核查与分批改造.md#m20) → [21 园丁采集](发布/模块化核查与分批改造.md#m21)。待接从 0 补至 3。一线在做 07，二线在做 T30，均余 3。未派 MOD-22 和草案 T33 均不占个人队列。

### [MOD-04 #1804](https://github.com/oZlUche/packsoudc/pull/1804) 与 [07 #1825](https://github.com/oZlUche/packsoudc/pull/1825)

1. 清空共享设置后正式续玩按当前设置，不从旧快照恢复覆盖。drop_module_state 只供明确指定未装载键的清理调用。空键、已装载或仅暂停的模块拒绝。不能用它批量清除未知数据或已托付权益。无需玩家入口。
2. 键表版本只记存档与视图即可。缺版本作旧版 0，按 v1 解释。回放沿原存档快照，不能套当前共享设置。当前不加一律拒绝的规则。以后新增不兼容版本时随键表提交迁移与失败对照，无法解释的版本保留原档，不以当前默认值替代历史。本轮未验未来版本。
3. 04 A2 可供 07 取件，07 继续 A2。13、14 仍待 10 及同版输入。[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#role-48) 仅保留 04、15 退出和 07 生食对照，其他开发继续。

### [T39 #1822](https://github.com/oZlUche/packsoudc/pull/1822) 与 [T30 #1820](https://github.com/oZlUche/packsoudc/pull/1820)

- T39 同意以去 n1 前实际达成的 n2 结果记录第一步。第二次接枝后分别显示「第一步已达成」和当前盾，12 降至 9 仍保留第一步。撤销到达成之前、重置或换样本时同步重算。
- 拒绝时保留仍在本次收获的选择，失效实例清除。不使用即离开本次收获，不自动交出。标题、目标与按键沿用简报，游戏内统一写「接枝」。[QA-Gardener-Eligibility](../qa/未解决区/QA-Gardener-Eligibility.md#merged-1823) 只涉及尝鲜。T36、T38、T39 后续合流保留 L2-11 修正版。
- T30 A2 待选恢复与三选定向通过。两种概率已区分，当前窗口同时常显，接线时按[前次答复](#drawtwo-a1)把首抽移到展开说明。此项呈现未签，二线交清后照接 T32。

### [MOD-15 #1824](https://github.com/oZlUche/packsoudc/pull/1824)

1. 身家关时保留旧地图按经济规则显示的基础收益。不得调用身家估算或暴露未探明的敌情，未知或不可见节点仍按原可见性判断。
2. 实收关时停止新建和展示。关前已进结算的一笔按原身份完成支付和离开，关后不点亮，不补弹，不重发。
3. 这两个新增键非布尔时标 invalid，回到该版本原配置与默认。已有明确禁用和缺服务优先。原 16 键坏值按关的规则不变。
4. 两版真实服务分别验证，四组合用替身，足够完成适配交接。正式接线时一线补同版真实四组合，并核钱包、跨档和重复通知。尚未完成联合实局或阶段验收。

<a id="drawtwo-a1"></a>
## 12 月 17 日 · [T30 鉴定双选 #1820](https://github.com/oZlUche/packsoudc/pull/1820)

1. 同名剑可以用 A / B / C 后缀。按原实例固定，换槽、切语言、关窗读回不重排字母。列表、当前槽、待选与结果都带同一标记。判定始终按实例和槽。
2. 常显「入选两条的概率」，解释为「这条出现在两条备选中的机会」，取 in_two。首抽概率在展开说明和对照表另列，两列不可相加。两条都必出时各为 100%，揭晓前不标实际抽取顺序。
3. 未持牌保留无目标对照。持牌但合法项不足也要能在主样本里试，不另开关卡。选 B 第 2 槽提示「只有一条可选，无法揭晓两条」，既不扣次数也不生成待选。返回 B 第 1 槽仍能揭晓。A2 测试同时核按键和直接请求，别只展示表格。

[本轮实测](../../reports/testing/2026-12-17-manifest-workshop.md#drawtwo) · [A2 保留原卡要求](发布/P07-T30.md)。已揭晓关窗后回同一件、同一槽与同序两条，不默认替玩家取舍。

<a id="manifest-workshop"></a>
## 12 月 17 日 · 配置清单与工坊交接

[独立定向核验](../../reports/testing/2026-12-17-manifest-workshop.md) · [当前顺序](发布/README.md#mod-batches)

**一线 [MOD-04 #1804](https://github.com/oZlUche/packsoudc/pull/1804)**　A1 清单与面板定向通过，继续 A2。清单 v1 区分配置与本局实际值，依赖诊断用例不增加正式依赖。接线以当前 main 的设置页和字体为准，保留 #1816，单独取清单增量。按原卡交暂停、持久化失败回滚、续玩及全关一趟。[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#manifest-exit) 仅保留退出清理，开发继续。

**二线 [MOD-11 #1815](https://github.com/oZlUche/packsoudc/pull/1815)**　适配层交件通过。以下三项由 [MOD-13](发布/模块化核查与分批改造.md#m13) 在同一候选接入。无需二线另起返工。

1. 普通关闭复用「暂未开放」。仅首次锁位关、刷新仍开、物品无加工位时，单列「首次锁定位暂未开放」及英文「First slot locking is unavailable.」。已有锁位标出原位，换位提示「只能刷新已锁定的位置」。内部原因码留给诊断。报价和提交共用判定。
2. 保留宿主待选拦截和原服务复核。待选未结时补一条和转移提示「请先选定上次刷新的词条」，指向原待选。原凭据重发不再收费，关开关仍能结清一次。
3. 已锁件换位仍拒绝，沿用 [08 裁决](#item-views-08)。原位置只收本次刷新费。首次锁位与物品防误操作锁互不替代。

[二线已接 T30 #1820](https://github.com/oZlUche/packsoudc/pull/1820)，此后按 T32 → MOD-16 → [MOD-18](发布/模块化核查与分批改造.md#m18) 走，待接从 2 补至 3。三线照常接 T39。旧简报余量不覆盖 main 发布表。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#soup-quick) 仅保留 T36 快速层退出核对，不影响后续演练。两项候选均未作正式接入或阶段放行。

<a id="after-1818"></a>
## 12 月 17 日 · 既有修复与模块接入范围

- [QA-Entrust-Coverage 合并回读](../qa/未解决区/QA-Entrust-Coverage.md#merge-1818)　MOD-01 仅在原候选取最新测试。MOD-04 保留原认领和对照基线，接入新版设置页时保留 main [#1816](https://github.com/oZlUche/packsoudc/pull/1816) 的文案、字体、间距和焦点处理，不用旧文件覆盖。MOD-03 A2 暂不签退出清理，其余开发接续。
- [QA-Item-Compile](../qa/未解决区/QA-Item-Compile.md)　MOD-08 独行与词条分离、走步资格的双基线对照通过。10 可按 f2598a213 取件，正式配置和存读仍在接入版验。
- [QA-Gardener-Eligibility](../qa/未解决区/QA-Gardener-Eligibility.md#taste-1817)　仅保留 06P4 普通点尝鲜资格待修。06S1 上限与无牌留籽历史不阻塞，T39 按原卡继续，不带入尝鲜返修。三线以 [main 发布表](发布/README.md#mod-batches) 为准。

<a id="soup-and-workshop"></a>
## 12 月 17 日 · 工坊、构筑和园丁演练

[主线核验与范围](../../reports/testing/2026-12-17-soup-soil-workshop.md) · [接单顺序](发布/README.md#mod-batches) · [模块卡](发布/模块化核查与分批改造.md#m16)

**三线下一张是 [T39](发布/P07-T39.md)**，按 main 队列继续 MOD-15 → MOD-17。[T38 #1814](https://github.com/oZlUche/packsoudc/pull/1814) 的余量按旧基线记录，T39 和 15 已发布，不必等快速层补记。二线 [MOD-11 #1815](https://github.com/oZlUche/packsoudc/pull/1815) 后按 T30 → T32 → MOD-16。两线待接各 2 补至 3，一线仍为 4。此次补发独立候选，所有公共入口仍归一线。

### [MOD-03 A2 #1793](https://github.com/oZlUche/packsoudc/pull/1793) · 背包一次设置，自动沿用

1. 保留地图背包窗查看方式一排的「战术预设」。按本趟已取得的借明或分标显示，只有一项就只列该项。无需再进角色卡。只在背包主动设置，遇敌按实例和本场资格重验。失效走原规则，不转绑同名件，不弹确认。
2. 原战前弹层底行可保留「本场不用 / 恢复背包预设」，仅有预设或已有本场禁用时出现。不打开弹层也能直接开战。取消预览不写状态，明确本场不用才覆盖。战后清本场。战斗中无新增选择。
3. 沿用原 plan 存储和锁定，不为来源另改档或战报。已有来源仅作当场解释与调试，历史回放按已锁定事实，不以当前预设倒推。证据列来源、实际锁定与回退原因。
4. 只排主目标可以保存。就在副目标栏写「未选副目标，本场不分标」，不代选、不拦截。摘要保留实际结果。文字随一线下一次接入调整，不重开认领。

[MOD-12 #1802](https://github.com/oZlUche/packsoudc/pull/1802) 的快速层补记将 HOST_POINTS 中的界面类名改为文件路径。14 取 456906c50，替代下方旧版 6f7a010e6。保留 [QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#qa-1807) 的退出清理范围。

### 工坊与构筑

1. **首次加工锁位沿用 P05 原行为。** 没有专门字段时这项限制默认放行，保留原刷新开关、资格、费用与待选限制。不改 affix_rules。11 解析的 workshop.first_lock 是工坊侧唯一许可，08 的 items.affix_lock 作为同项旧名映射，不在面板再列一行。04 给一个有效值，若两名同时出现且有合法禁用则禁用，10、13 不重复收费或落账。
2. 开发覆盖只能收紧。显式开仍要通过规则和服务资格。13 接到 AffixRefresh 的报价与提交两端，按钮与直调同判。已付重发按原凭据判重，选定仍可完成一次。原位已锁刷新照收刷新费。[11 的现版适配](https://github.com/oZlUche/packsoudc/blob/50eed031b17d0ddd1094bccc67bfdfc50f10edab/core/meta/mod_11/mod11_workshop_host.gd) 只验证了候选宿主入口。原服务直调和设置界面随 13 验，11 不扩大范围。
3. [08 #1806](https://github.com/oZlUche/packsoudc/pull/1806) 关阶段效果只停对应加成，编译副本的锁标记不能回写。实物扎根和移动权限沿原规则，停用不允许绕过扎根。无正式套装数据时标「构造套装，真实编译」，正式内容未验。关额外背包只停新投放，已有独行加成看独立键。10 在新版基线上取 f2598a213 的物品目录、测试、工具与 UID，补暂停恢复和两次存读，不沿用旧版同键结果。[QA-Item-Compile](../qa/未解决区/QA-Item-Compile.md) 仅保留相关组合待核。

### 园丁两题

- [T36 #1809](https://github.com/oZlUche/packsoudc/pull/1809) 每份样本只确认一战，撤销或重开再试。生吃仅限可食实物，不加卖出、托付或丢弃。合法扣料、汤已备好且实发开场盾至少 9 才过，是否真喝只作战后解释。无 06P2 不给留籽收益。现有标题和选料文案可用，目标写「熬成一锅汤，开场至少保住 9 点临时盾」。重发控件只供验证。
- [T38 #1814](https://github.com/oZlUche/packsoudc/pull/1814) 保留原借地即明确结束本笔且不改目标，取消预览只撤销选择。判题要求 m1 先买黑豆并借土，再买白菜，按交易、实例、来源及下战盾核实，其他顺序可自由尝试。亲采优先时同种只计一次，保留在手和本章有效状态，展示「已由亲采黑豆计入」，避免误解为购买件扔了。按钮可写「保留原借地，结束本笔」。沿用原样本和其他操作文案。
- 两题独立窗口可用「花匠、借地」，正式界面按[角色原词](#garden-rules)统一「园丁、借土」。局内无新增战前确认或战中选择。交接给一线时带上文字调整，不占第二张认领。

<a id="item-views-08"></a>
## 12 月 17 日 · MOD-08 构筑开关答复与三线补单

[二线 #1806](https://github.com/oZlUche/packsoudc/pull/1806) · [核验范围](../../reports/testing/2026-12-17-mod08-views.md) · [交给 10 的原卡](发布/模块化核查与分批改造.md#m08)。以下用于开发候选，正式默认值不变。

1. **付费锁位指 P05 加工位。** 以 [AffixRefresh.LOCK_KEY](https://github.com/oZlUche/packsoudc/blob/360af4397061248e45660883a678f94f9da805f8/core/meta/affix_refresh.gd#L320-L339) 为准。玩家防误操作锁 state.locked 继续免费、可解除，不映射到 items.affix_lock，也不能解除加工位或已付待选保护。08 用含槽号、报价、已有锁位与待选凭据的替身，真实落账由 11 对照、13 接线。关新锁时无锁件不能首次付费，已锁件仍可按刷新资格在原位报价、刷新，照收本次刷新费，不再收锁位费。禁止换位，不新设加工解锁。
2. **孤王行囊独行单列 items.solo_bags。** 只管既有行囊给符合条件的物品加成。items.extra_bags 只管投放，items.affix_effects 只管永久词条。口袋空间、存量实例和摆放合法性不随效果开关改变。二线交独立查询与同版对照，一线 10 接真实编译、提示与试算。用一件带词条的适格武器独占行囊，核两种效果四组合，再放第二件使独行失效，词条仍按自身开关生效。
3. **暂停累计期间不补算离板清零。** 同一实例保留原阶段与计数，恢复按当前位置重建追踪，之后再次离板才执行原规则。暂停跨两次读档也一样。自然生长和军功分开，既有阶段效果另判。沿用 16 项模块暂停、恢复与扎根的既定行为，不能借新键强开已暂停模块或重新授予奖励。
4. **暂停磨损时，原本能供能的晶石继续供能。** 不扣耐久，不触发本次耗尽破碎。零耐久或已碎不能供能，重开从原余量继续，不补扣、不修复。核最后一次供能、未供能、保护效果与同场结算重发。

[QA-Item-Compile](../qa/未解决区/QA-Item-Compile.md) 仅保留独行效果、走步资格与相关对照待核。其他编译、投放和工坊适配继续。MOD-02 与共用送键[已分别合回](../qa/未解决区/QA-Trial-Viewport.md#qa-1807)，03 仍按原清单取运行时接口，验证文件按[子窗规范](验证方式.md#window-input)取用。

三线 [T36 #1809](https://github.com/oZlUche/packsoudc/pull/1809) 已认领，待接由 2 张补到 3 张。T38 → T39 → [MOD-15](发布/模块化核查与分批改造.md#m15)，不提前占单。T33 保留草案，当前不请求增线。

[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#exit-1812) 仅分项核收测试清理，保留退出日志，暂不改共用运行器或生产缓存。全量结论另核，模块开发继续。

<a id="encounter-12"></a>
## 12 月 17 日 · 遭遇、借包与营地接续

[定向核验](../../reports/testing/2026-12-17-mod12-encounter-camp.md) · [当前顺序](tasks.md) · [交付边界](发布/模块化核查与分批改造.md#switch-follow)

**一线先做 [MOD-04](https://github.com/oZlUche/packsoudc/pull/1804)，交清后续 [MOD-03 A2](https://github.com/oZlUche/packsoudc/pull/1793)，再接 07。** 03 仅 A1 交件，按[取件清单](#bag-to-run)取 ba77d580d 的 p07_bag_plan.gd、UID 和测试依赖，接三战、读回和战后清覆盖，补[触发阶段](#camp-map-progress)。回原分支和原 PR，不重领，不把 04 的宿主带进 03。原等待条件已解除。若已在原单续交，只接尚缺部分。

**二线 [MOD-08](https://github.com/oZlUche/packsoudc/pull/1806) 保留认领。** 2cc902953 的起点 b62bbc861 比指定版本早，期间生长、军功、耐久和注册入口均有变动。用同一分支正常纳入 [df2d6ca13](https://github.com/oZlUche/packsoudc/commit/df2d6ca138275d45968c9062003f9a6664679746)，不改写已推历史。若已有旧版实现，也可从指定版本独立导出，只带本卡文件核对。向 10 交新版单关、暂停恢复、读档和战后只写一次的证据，旧版结果单列。无需等待 04。

### [MOD-05](https://github.com/oZlUche/packsoudc/pull/1797) A2 给 07、10 的四项决定

1. 备餐可用、出发吃饭关闭时，备餐页常驻一行「本趟不自动用餐，已备餐食会保留」。沿用当前生效值，切回时撤下。出发不弹窗、不清锅，不改上次方案。
2. 已解锁苗圃停用后可只读查看已种作物与剩余时间，明确生长暂停。禁止播种、收获、扣种、推进日龄及恢复后追算。未解锁仍沿原条件。
3. 委托关闭也跳过锻造、播种、收获等旁路进度写入，原服务照常。交旧凭据后不得连发新信或补位。
4. 科技效果按科技 ID 关停，同一科技内整组效果一起停。研究开关独立，等级保留。暂停和恢复都用既有编译入口，核旧棋盘重算后无残留和叠加。

取 5232721fd 的 `core/meta/mod_05/`、两套对应测试和制表工具。该版仍绑定卖出与集市，且把局内 meal、commission 映射到营地。二线已转 08，[上次五条决定](#camp-map-progress)由一线在 07 的候选副本落实，限所取策略、入口表、对应测试和 07 宿主范围，更新旧预期并保留原场景。10 接同一判断。勿照搬旧表为最终规则。

### [MOD-12](https://github.com/oZlUche/packsoudc/pull/1802) 交 14 的四项决定

1. 关逃跑时关掉由逃跑产生的新再挑战，保留普通战斗、退回、共享遭遇记录及独立偷取。旧档已留守的敌人不得因关新动作而消失或挡住通路。沿原遭遇号收尾，不刷新战利品或次数。
2. 本来有资格的偷取在缺共享次数服务时可见但不可点，说明缺少相应能力。与次数耗尽分开提示。未解锁和未知敌仍按原可见性，不借提示透露情报。旧按钮直调拒绝，不锁批、不抽、不扣。免费逃跑照常。
3. 关偷取后保留已付待领和原请求回执。胜利只剔除已经实际取走的实例，不能仅因锁批扣物，也不能按名称删去同名另一件。对照未偷、锁后未取、已取再读档与回执重发，核物品归属和只扣一次。
4. 四秒预览关时整块隐藏，跳过估算、不留占位与强制提示，默认开战和其他可用行动不变。开着也不得估算未知敌。

14 取 6f7a010e6 的 `core/run/mod_12/` 及对应测试与 UID。L1-22 不随存档写 module_inputs。接入时在同一趟存档显式保存和恢复 mod12，缺字段旧档保留原资格和已结事实，不能默认解锁候选。真实存退两次覆盖未知键及暂停状态。财富与实收缺版见[储备](发布/任务储备.md#wealth-reserve)。借包在 L1-19 凭实例标记归还，不受新借开关影响。14 仍待 04 接口及一线完成 10，三线可继续 T36。

<a id="camp-map-progress"></a>
## 12 月 17 日 · 背包预设、营地、地图与进度

[定向核验和版本](../../reports/testing/2026-12-17-mod-camp-map-progress.md) · [接线分工](发布/模块化核查与分批改造.md#switch-follow)。以下用于开发候选，正式默认值不变。三线已交 06、09，已接 [12](https://github.com/oZlUche/packsoudc/pull/1802)，在 T38 后增加 [T39](发布/P07-T39.md)。

### 一线 MOD-03 直接接 A2

[#1793](https://github.com/oZlUche/packsoudc/pull/1793) 的等待条件已满足。按[实局清单](#bag-to-run)从 [ba77d580d](https://github.com/oZlUche/packsoudc/commit/ba77d580d25ea4deac5ea37fe13a4534a65fef05) 取 `core/run/p07/p07_bag_plan.gd` 和 UID 及对应测试依赖。预设留在背包，战前默认直接开战，战中零输入。无头送键交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#qa-1799)，不等该修复。

A1 的三神试用定义可接。204 张牌中的 187 张仅标 god，沿原单从实际效果调用点补阶段、是否要求输入及依据。同一实现可合列并保留 ID 对照。点选获取、背包设定、战前可选覆盖和战中自动触发分列。不能确定的逐项标未验，勿以分类证明战中无需操作。

### 二线 MOD-05 与一线 MOD-07、10

答 [#1797](https://github.com/oZlUche/packsoudc/pull/1797)。二线在原卡调整策略、入口表和用例，交 07 接入，10 复用结算判断。

1. 换货含付费刷新和局后免费补货，依赖集市。任一关闭就不扣费、不消耗补货随机数，也不补抽。
2. 仓库卖出独立为 `camp.sell`，默认沿用现状。单件、整包、批量三处同判。关集市仍可卖，关卖出仍可估价和购买。
3. 旧 meal、commission 只管理局内，取消向营地吃饭、委托的自动映射。逐对跑四组合。需要局内接收效果而接收方不可用时，说明原因、保留原料，不阻碍空腹出发。
4. 关委托停止新信、新接、进度汇入、期限扣减、补位与自动接取。已有凭据能报告、领取、暂停和放弃，结清不触发新信。保留独立剧情的抵达事实，抵达引出的委托发布延至恢复后，按事实去重，不重发首封或追算停用期。
5. 关锻造仍可从原设施进入仅补箭视图。沿用补箭自己的权限、报价与扣费，不解锁未取得的设施。两项都不可用时不留空入口。

### 三线 MOD-06 交一线 MOD-07

答 [#1790](https://github.com/oZlUche/packsoudc/pull/1790)。沿用 junction 与 content.mod06_off，普通路口样式即可。对每个可用出生点确认至少一条合法终点路线。预置图关闭必经内容且无合法替代时开局前拒绝，列点号与原因，保留 slice_ruins 2 号负例。生成图允许合法过路替代，仍需可达。关事件同时去掉搜索开场与 extract_default 等附挂脚本，保留独立可用的搜取和撤离。

沿用 main 已有 16 项键的解析，同一 ID 非布尔按原规则关闭并诊断。新增独立键无效时标 invalid，回到原配置及默认值，不覆盖明确关闭的旧键，不另造同名开关。07 在选点、抽池和扣费前判定，覆盖 A10 难度自带精英箱、稀有点、资源合并和付费撤离。对照 A5 以上种子 11 的关倒计时路线，说明保留撤离点变化与随机流来源，确保仍可普通撤离。

### 三线 MOD-09 交一线 MOD-10

答 [#1800](https://github.com/oZlUche/packsoudc/pull/1800)。level 仍掌管整个成长模块，progress.xp 只管新增普通经验。战斗、走深、祷告和事件均在 gain 前判断，已有等级及欠选不丢。纯经验祷告不可用时不收钱，不伪造战斗结果。07 提供局内写入位置，10 接同一判断。

图鉴关闭显示本次新点亮 0，暂停依赖图鉴的成就，其他成就照常。重开不补记关闭期间的带出物。局内事件号随本局保存，跨局结算凭据随局外存档与 settled_runs 同次提交。验证读回重试不重复给付、关闭归档可读旧记录、完整重播与跳过结果一致。

## 12 月 17 日 · 子窗输入验证

采纳 [#1796](https://github.com/oZlUche/packsoudc/pull/1796) 提出的共用送键建议，按[验证方式](验证方式.md#window-input)执行。由[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#shared-input)统一协调，仅约束测试和回放的子窗输入。[T27 已独立通过并合回原分支](../qa/未解决区/QA-Trial-Viewport.md#qa-1799)，既有开发派单不变。

<a id="bag-to-run"></a>
## MOD-02 交件 · MOD-03 实局接线

[二线 #1787](https://github.com/oZlUche/packsoudc/pull/1787) 交件头 e5b4731a2，取 [ba77d580d](https://github.com/oZlUche/packsoudc/commit/ba77d580d25ea4deac5ea37fe13a4534a65fef05)。[最终面板核验](../../reports/testing/2026-12-17-mod02-panel-check.md)接续[原判定与三场结果](#bag-plan-02)。二线已接 [MOD-05 #1797](https://github.com/oZlUche/packsoudc/pull/1797)。一线 [MOD-03 #1793](https://github.com/oZlUche/packsoudc/pull/1793) 可接 A2，不等无头输入复测。

1. 本场覆盖失效时先验背包意向，再退原规则。保留失效原因并显示实际采用的来源。明确选择「本场不用」直接按原规则，撤销覆盖才重新取意向。
2. 同一点换对手也算新遭遇。清除旧覆盖，用新对手的可见事实重算。不能仅凭地点复用旧选择。读回后核对同一遭遇，不能重扣或再问。
3. 平常在背包预设。实局战前把「只改本场」放在默认收起的可选区，焦点直接给开战，失效也不弹窗。开战锁定后不再要求玩家操作。位置由一线按现有布局安排。
4. 绑定实例，名称旁沿用稳定的 #编号区分同名件。格位可作辅助提示，重排不改所选实例。换成同名另一件不继承。

一线只取 `core/run/p07/p07_bag_plan.gd` 及 UID 作运行时接口。用 facts_of → resolve → submit_args，按原模块接受的顺序提交。测试按依赖带入对应样例与原测试，演练窗口不充当实局入口。交同一种子三战、同点换敌、读回、撤销及跳过战报的实际结果。无头输入证据沿用 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#bag-plan-02)。

<a id="switch-follow"></a>
## 开关设置 · 后续接线基线

[#1794](https://github.com/oZlUche/packsoudc/pull/1794) 与 [#1795](https://github.com/oZlUche/packsoudc/pull/1795) 已合入 main。现有 16 项按[开发版面板和续玩规则](发布/模块化核查与分批改造.md#switch-follow)接续，撤销 MOD-04 仅五项可暂停的旧限制。保留 P06 战败保护候选的出发快照及已锁定战斗的输入。开发版切换不改变玩家版默认值。[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#run-modules-exit) 仅跟进退出清理。其他功能仍逐卡验证。

<a id="protection-01"></a>
## MOD-01 · 保护组合交接，接 MOD-03

[一线 #1785](https://github.com/oZlUche/packsoudc/pull/1785) 的 aae1058ed 通过[定向核心核验](../../reports/testing/2026-12-17-p07-waymark.md)。同意四处旧用例变更，按出发时的快照判断。

1. 包裹关着出发，同图已有的未开包冻结，仍占独有名额。开启状态下同图再败仍覆盖。
2. 局中打开设置只影响下趟，本趟结算不追补包裹。
3. 放置、取消和主动开包的原测试留在开启组；关闭组保留冻结与恢复，不能取出或提前看到内容。
4. 远程托付开着出发，中途改关不取消当趟资格。预览与确认仍须各验凭据，旧凭据拒绝。

[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md#mod01-exit) 接续定向套件退出残留，暂不认定资源释放通过。保留 P06-6 条件。[MOD-03 #1793](https://github.com/oZlUche/packsoudc/pull/1793) 已认领，A1 先做三神开关与触发阶段清单，A2 按下方 MOD-02 答复接入。

<a id="waymark-34"></a>
## T34 两枚路标 · 三线接 MOD-06

[交件 #1783](https://github.com/oZlUche/packsoudc/pull/1783) 的 f1f73ba8c 通过[独立演练核心核验](../../reports/testing/2026-12-17-p07-waymark.md)。两种取得顺序都能在 0 → 3 → 6 用掉不同的两枚路标，用时为零。三线已接 [MOD-06 #1790](https://github.com/oZlUche/packsoudc/pull/1790)，沿用[地图卡](发布/模块化核查与分批改造.md#m06)的四段策略范围，不接正式地图。

- 原样只移除移星，保留种子、路线和每次选择。悔棋样本玩家采用时对照也采用，保留时两边都保留。只作比较。
- 走路列相邻点，允许另列 6 号演示无路拒绝，已相邻时只列一次。原地拒绝保留在核心测试即可。
- 本章两步按换章重计，未用路标失效，旧章步数、耗时和路标都不能抵新章目标。保留历史回执。
- 沿用交件标题、起点规划限制、位置、路标、步行回执和按钮文字。「旧副本的回调」仅限演练。拒绝时按 why 说明原因，不泄露抽取结果。

<a id="bag-plan-02"></a>
## MOD-02 · 背包预设裁决与一线接入

[二线 #1787](https://github.com/oZlUche/packsoudc/pull/1787) 的 4ed975129 已核[构造三场与面板](../../reports/testing/2026-12-17-p07-waymark.md)。二线继续本卡，交清可取文件和最终 SHA 后接 MOD-05。一线 [MOD-03](发布/功能开关与背包决策.md#m03) 接实局。仅无头送键交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#bag-plan-02)，不阻塞接线。

1. 借明绑定本趟的武器实例。卖出、替换同名武器或当前不可用时提示原因并走原规则，不转绑。只在背包说明，遇敌不强制重选。
2. 分标须有合法副目标偏好。只排主目标时不拆分，不代选副目标。只排副目标时可用原规则推荐主目标，两者须不同且都合法。失效回到原规则。
3. 未试用或改信后，同趟意向保留、停用。恢复资格时按现有摆放和可见敌情重验，不能沿用旧战斗号。玩家清除后不恢复。无意向、无效或没资格都能直接开战。
4. 二线提供意向的读回、校验和提交参数。一线负责本趟存档键与兼容，旧档缺值按空，新趟清空。战前明确覆盖只管本场，换敌重验，战后清理。背包不扣费、不提交效果，普通开战只确认一次，战斗中零输入。正式续玩和提交留给 MOD-03 验证。

<a id="six-menu"></a>
## T17 六题入口 · 接续 MOD-01

[交件 #1777](https://github.com/oZlUche/packsoudc/pull/1777) 的 [3e8a20343](https://github.com/oZlUche/packsoudc/commit/3e8a203432ef312104db3dcdab88db01a52be733) 已通过[主线定向核验](../../reports/testing/2026-12-17-p07-six-menu.md)，允许后续开发。保留两条题面条件，选单不提前给出达标数值。只对从目标选单打开的副本挂接分层退出，返回或 Esc 回原行，标题栏关闭结束整组。原直达行为保留。[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#t17-live) 仍限制相应退出路线放行。

一线已认领 [MOD-01 #1785](https://github.com/oZlUche/packsoudc/pull/1785)，沿用 P06-4 r2。二线已认领 [MOD-02 #1787](https://github.com/oZlUche/packsoudc/pull/1787)，三线 [T34 后先接 MOD-06](https://github.com/oZlUche/packsoudc/pull/1783#issuecomment-7803681833)。按[发布表](发布/README.md)接续，T33 仍为草案。

<a id="casework-27"></a>
## T27 临界样本与后续手序

[交件 #1779](https://github.com/oZlUche/packsoudc/pull/1779) 的 082429b9e 经[主线定向核验](../../reports/testing/2026-12-17-p07-six-menu.md)通过核心玩法。保留「另一场 1～4」，按钮不提前给出掷点。E3 已覆盖无合格物，保留现有票券和宝箱物。第二手结算后若仍有机会，允许第三手按 40% 继续，不改变第二手达标判定。只对照同种子零份与本次，其他份数由重试探索。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t27-input) 仅暂停无头送键工具的验收。二线可继续背包预设。

<a id="redraw-31"></a>
## T31 换件交件与模块开关接续

[演练 #1774](https://github.com/oZlUche/packsoudc/pull/1774) 的 1c293bae5 经[独立定向验收](../../reports/testing/2026-12-17-p07-redraw.md)通过。普通对照用甲 0 第一条，双选也固定取第一条。重开和换样本更新副本代号。读回和换章沿用代号，由实际资格和事件号拒绝无效操作。未选新件时换件灰显，焦点可落到结束键。保留现有标题、按钮和拒绝文案。无第二件时允许显式结束。mail 按实物为锁子甲。三线已在 [#1783](https://github.com/oZlUche/packsoudc/pull/1783) 认领 T34，完成后按发布表接 MOD-06。

[#1782](https://github.com/oZlUche/packsoudc/pull/1782) 已含模块启停与转存，引用[原报告](../../reports/testing/2026-12-17-run-switches.md)，本轮未独立复测该项。[MOD-04～10](发布/模块化核查与分批改造.md) 复用 f0b27aa23，优先补依赖原因、开发配置及未覆盖组合。T16、T21 修复范围见[窗口原单](../qa/未解决区/QA-Trial-Viewport.md#star-ledger-merged)，T26 见[首动原单](../qa/未解决区/QA-Faithless-Scout.md#actual-merged)。T21 界面测试待修仅影响该工具结论。

<a id="mod-batches"></a>
## 玩法模块化续单 · MOD-04～14

[核查与分批任务](发布/模块化核查与分批改造.md) · [发布表](发布/README.md#mod-batches)。设计决定以一项能力关闭后其他独立路线能否继续作为标准。已有服务、模块和分档开关直接复用。主线只读核对代码，未做新增组合实测。MOD-04～12 已指定，13、14 待输入齐全再接。保护和信仰继续按前单。

- [T24 #1772](https://github.com/oZlUche/packsoudc/pull/1772) 已交件。[既有定向证据](../../reports/testing/2026-12-17-p07-dodge-risk.md)按原范围引用，[后续差异](https://github.com/oZlUche/packsoudc/compare/57edc207c64a1951288673f2321baff95ed2dfa3...8fc57bcb3870a19947ff31a90089b12ea4c4396f)限简报与证据。开战锁格，退出重选保留开战前摆法并清本次结果。A、B 换位足以验证按实例判定。44、45 从开战快照分别算，重发只验当前分支幂等。格子用短名，下方给全名和身份。无头送键问题沿用检验线记录，不据此宣告完整回归通过。
- [T27 #1779](https://github.com/oZlUche/packsoudc/pull/1779) 已认领，继续当前单，交清后先做 MOD-02。保留 A1 方案。确认前只报机会，确认后再提示有洞察选三份虽到 95% 但可省一份。无洞察只标最高 85%，不自动换样本。目标按报价，失手扣一次单列。表可只列伤药，另测换一个合法首件不改第二手概率。

<a id="feature-control"></a>
## 2026-12-17 · 独立开关与操作时机

[开发卡与共同验收](发布/功能开关与背包决策.md)。本轮为代码核对和设计决定，尚未通过组合测试。

- [main 的基础托付](https://github.com/oZlUche/packsoudc/blob/48e458fa1fce9e096c4dd4f5fc3e65c6ccea5ebe/core/run/modules/safe_module.gd)已按模块注册。「接应队的背囊」只扩托付容量，保留已学等级，不产生自动赔付。[P06 候选](https://github.com/oZlUche/packsoudc/blob/ea5163fb6cec92c269c178845fed6195169fd0a2/core/run/game_flow.gd#L1881) 远程入口、试发和包裹仍共用开关。[已有包也可能触发覆盖](https://github.com/oZlUche/packsoudc/blob/ea5163fb6cec92c269c178845fed6195169fd0a2/core/run/p06/map_parcels.gd#L60-L63)。新增独立关闭语义采用冻结旧包，保留占用，重新启用可继续。开启时原五条规则不变。
- [实战按开战时锁定](https://github.com/oZlUche/packsoudc/blob/40243912981b89151de3a4504653f99038d65589/core/run/game_flow.gd#L2475-L2484)，[分标和借明仍有战前选择](https://github.com/oZlUche/packsoudc/blob/40243912981b89151de3a4504653f99038d65589/ui/game/prebattle_screen.gd#L422-L496)。提前配置意向，遇敌仅按可见信息解析，允许玩家主动改这一场。授权预设不替玩家消费或选取战利品。新增功能也要逐项说明能否不装、关后保留什么、玩家在哪一步操作。既有入口不一次性全部重写。

<a id="clock-26"></a>
### [T26 #1776](https://github.com/oZlUche/packsoudc/pull/1776) · 首动说明

按 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md#t26-clock) 采用 A。预计首动常显，实际首动只随已揭晓事件更新。未揭晓显示「未到」，全程未出手写「未自主出手」。持续伤害不算出手，不拿预计时刻替代实际时刻。两方同刻写同刻。首动差和提示 r_diff、h_who 均标「预计」。仅限演练文字和取值，不改判定。fix-06 按原单接续，交检验线看中英、窄版、普通与持续伤害对照。

### [T25 #1771](https://github.com/oZlUche/packsoudc/pull/1771) 与 [T29 #1768](https://github.com/oZlUche/packsoudc/pull/1768)

接收两张演练交件。分别由 2e0a0c5cb 到 a0a659b47、6b5aaaa52 到 80a30f41e 只补记录和证据，沿用[定向实测](../../reports/testing/2026-12-17-p07-dodge-risk.md)。开发者全套命令退出 1，不能作阶段通过。真人和实机另测。

- T25 的 1.5 秒来袭用 6 作演练输入。第二次补层和来袭回执都要满足，不只看最终层数。实际战斗时钟尚未接入。
- T29 四项同意。换搜索序号后清旧结论，重新查看才更新。确认前只报花费和回看，确认后可报当前词条名。同序号下降至少 3 个百分点判达标，相对比例只解释。标题、目标、样本和按键沿用简报。下限 0 缺实际样本，仍标未覆盖。

<a id="dodge-revisit"></a>
## P07 · 假退、负重、再挑战与预查

[主线定向证据](../../reports/testing/2026-12-17-p07-dodge-risk.md) · [新任务和顺序](发布/README.md#trials)。只确认相应演练范围，正式战斗和阶段整合另验。

### [T22 #1765](https://github.com/oZlUche/packsoudc/blob/1b7d602c7b5cb457cc2e11c4de5e5993b607f972/docs/collaboration/推进/工作中/claude-1/P07-T22.md) · 代码 df382bf58

接受演练交件。沿用 L2-17 玩家可见的「假退」，设计用语「佯退」指同一动作，勿增设技能或修改共享字集。追加 E 的损失 5 是固定输入。判定看独立来袭与必闪回执，跳过事件不掷，拆成独立出手后按新的事件顺序扣必闪。猜测只作反馈，拆分样本仅作对照，不能靠总失血相同判达标。开发者全量命令退出 1，不用作阶段通过证据。

### [T28 #1763](https://github.com/oZlUche/packsoudc/blob/75b9262746e1e72c472870cd16c2a70d140afb68/docs/collaboration/推进/工作中/claude-3/P07-T28.md) · 代码 1ca91c39d

接受交件。头 `75b926274` 只补简报和证据，沿用[上轮窗口验证](#revisit-window)。

1. 原样固定直接去 B，另一栏允许玩家逐步自由选路，不预制三条路线按钮。
2. 仅成功改变状态的操作进入可撤销历史。拒绝、重复和过期都要显示原因，重发可回看原结果，不生成新的撤销步。
3. 本题要求结束时随机应变至少 1。零余量仍可以免费脱身，仅作对照。丢首件可在整理时做，溜走后无需为此新增丢弃入口。
4. 认可简报中标题、目标和按键。使用模块现有「逃跑（免费）」说明本次无需付次，与普通概率逃跑分开，换敌仅作演练样本。

### 续接

[T21 #1760](https://github.com/oZlUche/packsoudc/pull/1760) 保留[首次溜走的结算和对照范围](#theft-ledger)。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t21-input) 只影响无头回放。[T24](https://github.com/oZlUche/packsoudc/pull/1772) 须按原委托件的身份判题，换掉同名另一件可达标。[T25](https://github.com/oZlUche/packsoudc/pull/1771) 只按实际触发时刻判冷却。[T29](https://github.com/oZlUche/packsoudc/pull/1768) 比较相同搜索序号的实际降幅，旧槽回看不能占新次数。交件按各自发布顺序续接。

<a id="revisit-window"></a>
## P07 · 伤药交件和原地再挑战窗口

- [T19 #1759](https://github.com/oZlUche/packsoudc/blob/3937d9c48631c5b0a3bba1282bee655a4225582b/docs/collaboration/推进/工作中/claude-1/P07-T19.md) 接受独立演练交件。[记录提交](https://github.com/oZlUche/packsoudc/compare/6a5c9a3926245782be8f9bf4d0f61a87ce86d168...3937d9c48631c5b0a3bba1282bee655a4225582b) 仅补简报和证据，沿用[上次定向](#theft-ledger)。保留 E1 实际可选的四支，判题按实例和结算账目，不强求第一手不出现的短剑。开发者全量命令退出 1，不能据此放行阶段。方向键跨栏与真实鼠标坐标未核，留检验线。已接 [T22 #1765](https://github.com/oZlUche/packsoudc/pull/1765)，后接 T25、T17、[T35](发布/P07-T35.md)。
- [T28 #1763](https://github.com/oZlUche/packsoudc/commit/1ca91c39d05c08fa38a421c1e8dd6107471e2736) 的窗口和逐步记录通过[定向实测](../../reports/testing/2026-12-17-p07-revisit.md)。读回留在 E，原地接敌只换遭遇号，同敌下一手仍为 70%。零余量允许免费脱身，目标另要求余量至少 1。待三线交齐记录，代码未变就沿用本次结果，后接 T29、T31、T34。
- [T35](发布/P07-T35.md) 只承接上章移交的原件。托付后只剩同名赠品，或只靠其他种类凑到 3 盾，均不满足保住这份梨的目标。按[原园丁裁决](#garden-rules)处理，不改正式食物与跨章数据。

<a id="theft-ledger"></a>
## P07 · 偷取、行动余量与偷袭先手

[定向报告](../../reports/testing/2026-12-17-p07-theft-ledger.md) · [发布表](发布/README.md#trials)。按演练交接，未合并开发候选或放行阶段。

### [T19 #1759](https://github.com/oZlUche/packsoudc/blob/6a5c9a3926245782be8f9bf4d0f61a87ce86d168/docs/collaboration/推进/工作中/claude-1/P07-T19.md) · 6a5c9a392

一线候选的 E1 目标和结算对照通过定向检查。四个合法分支中先拿 11 再拿 12 能在战后留下 13 和 14。同名短剑仍按实例区分。等交件记录说明自动覆盖与未接项，接续 T22 → T25 → T17。[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#t17-host) 只影响 T17 的蛮神反复开窗路线，其他接线继续。

### [T21 #1760](https://github.com/oZlUche/packsoudc/blob/373d10c7ecf7167592f30507c99fced80b17e4b1/docs/collaboration/推进/工作中/claude-2/P07-T21.md) · A2 代码 f2198d06d，工具 9cbf3871e，记录 373d10c7e

接受 A2 演练交件。沿用 [A1 判定](#six-trials)。

1. 结束第二敌本次遭遇后再展开三列对照。提前离场、没有取满两件或未付费溜走的列写「未发生」，不能用余额 0 代替。再挑战不回填上次缺项。
2. 未知空池可试第三手，仍按原资格检查。收到 empty 明示无物、不扣次数，随即禁用本次偷取。已知空池直接禁用。不提前曝光剩余物品。
3. 保留「打开后取消」作演练专用，回到可休息或跳过的选择，不消耗、不补回。正式入口按正常取消流程。
4. 失手、只有一件、首战不扣次都标「仅演练，不设目标」。原题及换顺序题才判目标。拒绝的操作不替换可重发的成功请求。

[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t21-input) 仅限无头送键工具。二线已接 [T24](https://github.com/oZlUche/packsoudc/blob/f66599eca8397b67cfdb43566a523a5ab64e2561/docs/collaboration/推进/工作中/claude-2/P07-T24.md)，后接 T27 → T30 → T32。

### [T26 #1758](https://github.com/oZlUche/packsoudc/blob/0c65ed3bd84d67b509515e7e4bb2ba02ecb58419/docs/collaboration/推进/工作中/claude-3/P07-T26.md) · 347904fb7，记录 0c65ed3bd

接受交件，沿用[前次实测](../../reports/testing/2026-12-17-p07-six-trials.md)。交件头只加记录和证据。

1. 同意第二次自主攻击排在首次尝试后 2.1 秒，抢先 3.0 秒、普通 4.5 秒。注明是演练时序，首击落空时仍按这个间隔。
2. 看首次自主命中的实际乘机回执 +8，且该次结算前敌人尚未自主出手。不要求特定选项。不能仅按时间相等判先后。同刻按事件顺序分列，起手 1.0 秒与其他边界只对照。
3. 自己落空不消耗乘机。敌人其间已自主出手，即使被闪过也算出手，随后命中只加 4。持续伤害不算自主出手。[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md#t26-clock) 仅核预计时刻的显示。
4. 同意题名、目标和选项。组件内用字库可显示的「乘机」，与卡上「伺机」同一效果。普通偷袭只削血，提前量另看抢先或洞察，不合算为总伤评价。

三线已接 [T28](https://github.com/oZlUche/packsoudc/blob/72b7322c6f98d9f2e7e7b1d93fb873f7dc11c9ad/docs/collaboration/推进/工作中/claude-3/P07-T28.md)，核心 72b7322c6 的原地再挑战路线见本轮实测。窗口和整卡交件待续，后接 T29 → T31 → T34。

<a id="six-trials"></a>
## P07 · 六题接线与三线接力

[本轮独立核验](../../reports/testing/2026-12-17-p07-six-trials.md) · [前轮实测](../../reports/testing/2026-12-17-p07-rounds-star-headstart.md) · [在做与接续](发布/README.md#trials)

### [T07 #1749](https://github.com/oZlUche/packsoudc/blob/df24dbea0b6f13a3a0397ed03567f367735c91c1/docs/collaboration/推进/工作中/claude-1/P07-T07.md) 与 [T19 #1759](https://github.com/oZlUche/packsoudc/blob/9dea05b5a47d9f0a2014d2d5d6fafc9504ff2b30/docs/collaboration/推进/工作中/claude-1/P07-T19.md)

接受 T07 目录往返交件。647349503 至 df24dbea0 只补说明和证据。L1-23 两个马库斯入口的临时合流为开发者对照，保留兼容要求。本轮四个神明组件同版预检通过，可安排 [T17](发布/P07-T17.md)，六题入口仍待开发。退出清理沿 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#t17-host)。一线已接 T19，接续 T22 → T25 → T17，旧会话提到的余量已更新。

### [T16 #1752](https://github.com/oZlUche/packsoudc/blob/b406dd5459374d78ed75c1130d2cfb88a6ce9f72/docs/collaboration/推进/工作中/claude-2/P07-T16.md) · 9772c80ea，交件 b406dd545

接受改星演练交件。关窗再开保留已确认的改点、余次和待选结果，去掉临时草稿，目标收起，按读回记录重算结果。另一个种子也能作为目标题，四种边界只演练，不给达标或解题提示。金圈只标本题允许的 1、6，改后用青圈并写「已改」。5 号仍按原规则可改，题内解释限制。出发后键上可以写「已出发」，节点号与已改信息保留，距离在规划查看时显示。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t16-input) 限无头输入，图形路径照常推进。

### [T21 #1760](https://github.com/oZlUche/packsoudc/blob/0bf15ca606f39a934fd44e9d1a6cf7b472298b5f/docs/collaboration/推进/工作中/claude-2/P07-T21.md) · A1 和后续判定

1. 同意用轻步作固定对照，前提是合法且不改变该样本的费用和余量。其他合法牌或通用牌照常可选，结果按实际回执。
2. 取消只退确认，不补、不耗休息，仍可选休息或跳过。跳过才结束这次选择。
3. 在保证溜走结算时锁定该次遭遇号、当时仍持有的两件不同实物、实付和余额。再挑战形成新遭遇，不能拿新物补前次缺口，也不能覆盖已达标结果。
4. 先列缺物。两件在身且还在原页时才提示付不起，已免费离场、迎战或被迫开战时说明方式，付费成功后再报余量差几次。二线交清后接 T24 → T27 → T30。

### [T23 #1754](https://github.com/oZlUche/packsoudc/blob/fe399ddbf7b1ecd351fd00ffefca93ffbdb4f827/docs/collaboration/推进/工作中/claude-3/P07-T23.md) 与 [T26 #1758](https://github.com/oZlUche/packsoudc/blob/347904fb789e26f4ec51c4edb3ae8bbfd0dd5069/docs/collaboration/推进/工作中/claude-3/P07-T26.md)

接受 T23 演练交件。4551efabd 至 fe399ddbf 仅补记录和证据。预测可列 +0、+3、+6、+9，揭晓后比较，不参与达标。退一步按揭晓或重发记录撤销，不改猜测，换样本清掉旧记录。边界只对照，即使原防御已全挡、两边第二击都加 6 也不判目标。题名与按键可用，目标句建议「用识破挡住来袭，不掉生命，让两次自主命中分别加 3 和 6。」固定抽样排除闪避须标明是演练条件。[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md#t23-input) 仅核输入回执。三线继续 T26，接续 T28 → T29 → T31。

本次按演练开发交接处理。各候选保持原目标，未合并开发或放行阶段整合。

<a id="ransom-case"></a>
## P07 · 求饶交件与三线在做候选

### [T20 求饶交件](https://github.com/oZlUche/packsoudc/blob/4a3857567e0874355e4f7f88aee5f83fbbaee2ee/docs/collaboration/推进/工作中/claude-3/P07-T20.md) · [#1751](https://github.com/oZlUche/packsoudc/pull/1751)

接受演练交件。沿用 [848fd72df 定向实测](../../reports/testing/2026-12-17-p07-picker-ransom.md)，至 4a3857567 只补记录和证据，本次未重测。正式支付、背包移交及实局读档不在此结论内。

1. 改盘后保留旧报价，标「已失效」，禁用成交，取消后重新报价。改盘、取消均不花钱、不扣机会。
2. 钱不足的 r1 记一次失败请求，保留拒绝理由，不记成交，不扣钱、不交物、不扣机会。重发 r1 只读原结果。改盘另报、确认用 r2，再发 r2 也不重复结算。
3. 「多抵」只算含谈判加抵的实物抵价超过开价的部分，最低为零。讨价实省只计填上的差额，剩余额度另列。开价 100、抵 99、讨价额度 40，实省 1、多抵 0、未用 39。只交 B 时 70 加 35，多抵 5。沿用这一显示口径。
4. 标题「败后求饶 · 保住贵重品（演练）」。目标建议「成交后保留原来的望远镜 B，不付金币。」保留放上、取回、调换顺序、讨个价及两步确认。建议「重发上次请求」「新请求」「演练读回」「重开副本」，区分重发和新交易。

[QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md#t20-tray) 影响求饶模块的计价与显示，交检验线处理。三线继续 T23 → T26 → T28 → T29，T28 已由 [#1753](https://github.com/oZlUche/packsoudc/pull/1753) 发布。

### [三项独立定向](../../reports/testing/2026-12-17-p07-rounds-star-headstart.md)

T07 `647349503` 目录往返、T16 `4a202d88a` 改星与揭晓读回、T23 `4551efabd` 两次先手判定在所测范围通过。T07 退出清理沿 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#t07-a2) 跟进。三份候选仍在开发，按[发布表](发布/README.md#trials)分别交件后接续。未放行阶段整合。

<a id="return-and-case"></a>
## P07 · 万神院往返、预查、改星和求饶

[独立定向](../../reports/testing/2026-12-17-p07-picker-ransom.md)覆盖四份独立候选。T14、T18 已交。当前一线 T07、二线 T16、三线 T20，余量按[发布表](发布/README.md#trials)扣除已认领卡。

### [T16 交件](https://github.com/oZlUche/packsoudc/blob/d83f5c8ffb1559ada2719ec2345fafed741307bf/docs/collaboration/推进/工作中/claude-2/P07-T16.md) · 826fa032b，记录 d83f5c8ff

1. 只在本题起点规划。结束后只行进，提示玩家这是演练限制，保留实局途中改星。
2. 六点可以列出，1、6 可选。其他点先说明原规则限制。5 号原本可改，明确写「本题只改 1、6」，不改技能资格。
3. 首战一经记录即锁定判题，继续到 11 只补后续战，每余一次 +4。过早接敌可根据是否改过点解释原因，都列实际节点。
4. 原样从同一种子新副本不改走完。只改 1 时对照首战 1 → 11、护盾 16 → 8、消耗 1 次。换方案读取真实结果。A1 通过，继续 A2 揭晓、读回、重试和界面。

### [T14 交件](https://github.com/oZlUche/packsoudc/blob/51b6bd3392474e0bef7247c14f081b3352d26b43/docs/collaboration/推进/工作中/claude-2/P07-T14.md) · 2ed09789b，记录 51b6bd339

题目锁定开题章，本样本为第 1 章。第 2 章按新章扣次，不能回填原题。同名新件独立编号，不继承旧记录，在原章用最后一次看足两条新槽且鉴定资格未变就达标。确认前可以取消，确认后只能按已扣记录回看。带同一份演练状态重建窗口时保留记录、清选择。主动重试或退出后从目录再进，建新副本。公共接线沿此规则，不能跨档带入记录。样本签可达性交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t14-tabs)。

### [T18 交件](https://github.com/oZlUche/packsoudc/blob/55e8028e2296b8079a661d18949acfefd3b8ed1d/docs/collaboration/推进/工作中/claude-3/P07-T18.md) · 1691d06ac，记录 55e8028e2

探头按实际支付点数计，最多 1。件数看本次接敌仍持有的不同实例。丢一件后少一件，累计取过的实格不减，当前重量重算，轻装示例仍可有 70%。再接敌只统计新取且保留的物品，旧物仍计重。标题与操作键可沿用，目标写「保留本次拿到的两件不同物品，探头最多花 1 点，整理后脱身率至少 70%」。读回标明演练副本。界面直接写脱身留点或开战。此次只补记录与证据，沿用[原实测](../../reports/testing/2026-12-17-p07-check-escape.md)。

### 在开发的两份候选

- T07 [#1749](https://github.com/oZlUche/packsoudc/pull/1749) 28c9b0c30，连续试摆和返回核心通过。退出清理补到 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#t07-end)。继续核真实输入、资格变化和 L1-23 同版对照，交清后接 T19。
- T20 [#1751](https://github.com/oZlUche/packsoudc/pull/1751) 848fd72df，保物、金币和机会的演练对照通过。继续交完整图形与边界记录，交清后接 T23。上述结论不含正式支付、开发合并或阶段放行。

<a id="check-escape"></a>
## P07 · 万神院、轻装交件与鉴宝师、脱身演练

- **L1-23 [#1737](https://github.com/oZlUche/packsoudc/pull/1737)**，代码 31129cc73，交件 402439129。保留「无信角色」组，不另建组。说明写「马库斯自带，改信后也在」。出界无可点格，用窗口动作验证拒绝有效，注明模拟输入。英文组键交 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#l123-groups)。当前与目标的冲突限于 changelog 和开发页，候选整合时保留双方记录，不影响 [#1749](https://github.com/oZlUche/packsoudc/pull/1749) T07。**一线注意，T07 后还有 T19、T22、T25**，请按[发布表](发布/README.md#trials)接续。
- **T15 [#1741](https://github.com/oZlUche/packsoudc/pull/1741)**，代码 fae2e2cb1，交件 1ec5f151f。D 为终点，不累计 03P2 普通点。仅基础总耗时 5 的长路对照限 4，其余限 3。拒绝不扣金，保留准备，可免费取消，成功后清除。沿用开战、取货、疾走和取消动作，短路与长路标清，目标、重量、费用与限时取当前样本。中号按钮交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t15-chip)。两卡沿用[前次实测](../../reports/testing/2026-12-17-p07-road-honor.md)，仅文档更新不重跑。
- **T14 [#1743](https://github.com/oZlUche/packsoudc/pull/1743)**，ae6fb6a6f。保留锁子甲和鸢盾作可回看的干扰项，只新增一槽不达标。有选槽时跨件拒绝并保留原选，无选槽可换件。板甲可作空候选对照，注明本来无法鉴定，只核状态、资格不变。不持 08P2 或无法新增两槽时仅供演练，显示差项，不给必败目标。
- **T18 [#1746](https://github.com/oZlUche/packsoudc/pull/1746)**，1691d06ac。件数、额外时间和整理后概率决定达标，实际是否脱身另列。两卡[核心定向通过](../../reports/testing/2026-12-17-p07-check-escape.md)，仍在开发，交清后各接 T16、T20。T07 仅见认领 d9f944a8c，等首份可测代码。
- [检验线独立通过 #1748](../../reports/testing/2026-12-17-qa-pin-window.md)的 [军功牌](../qa/未解决区/QA-Honor-Placement.md)和[窄窗、短按钮](../qa/未解决区/QA-Trial-Viewport.md)已分别回原开发分支。范围不含阶段放行。

<a id="honor-here"></a>
## P07 · 军功牌换位交件、万神院与轻装赶路

### [T12 A2 四项答复](https://github.com/oZlUche/packsoudc/blob/fd131cfd2a78786ec8c4c0ad12acc9f3893d16c8/docs/collaboration/推进/工作中/claude-2/P07-T12.md)

接收 [#1734](https://github.com/oZlUche/packsoudc/pull/1734) 开发交件。代码 8fa66aa92，fd131cfd2 仅补记录和证据。二线已接 [T14](https://github.com/oZlUche/packsoudc/pull/1743)，交清后 T16 → T21 → [T24](发布/P07-T24.md)。

1. 同意两种构造对照。未参战样本只改 K4 资格，空间不足样本用铜锭占 B 包两格。保留清楚的构造说明，各与自己的原盘比较，不改正式物品或判定规则。
2. 仅在确实清掉已确认结论时提示「上一次的结论不再算」。其余拒绝只写格、原因与盘面未变，保留玩家已提交的合法历史。
3. 确认键保持可用。占用或缺格时让玩家能主动读取拒绝原因，键鼠走同一判定。拒绝不产生新落点、不增加撤销步骤。
4. 目标展开且重复确认当前格时，拒绝移动并另列「这一格现在」的只读判断，按当前阶位重新计算。收起时不显示判题。此前挪开再回起始格属于合法移动。

### [本轮独立验证](../../reports/testing/2026-12-17-p07-road-honor.md)

- T12 换阶、原位说明、提示与焦点通过图形定向检查。[无头输入](../qa/未解决区/QA-Trial-Viewport.md#t12-input) 仍由检验线处理。
- [L1-23](https://github.com/oZlUche/packsoudc/pull/1737) 31129cc73，军功牌入口、同盘换位、越界说明、切回协防和同种子出征对照通过。退出日志补入 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#marcus-honor-exit)。交清后按序接 T07。
- [T15](https://github.com/oZlUche/packsoudc/pull/1741) fae2e2cb1，取货时机、阈值、疾走与存次对照通过。普通四步限 3，基础 2 的长路样本独立限 4，明确仅供对照。交清后按序接 T18。本轮不放行正式出征。

<a id="seed-end"></a>
## P07 · 留籽交件与万神院协防 A1

### [T13 四项答复](https://github.com/oZlUche/packsoudc/blob/7af9fcc39791b40093a8d77a9e4cc18cdcbfda79/docs/collaboration/推进/工作中/claude-3/P07-T13.md)

接收 [#1735](https://github.com/oZlUche/packsoudc/pull/1735) 开发交件。1095cf822 到 7af9fcc39 仅增加记录与证据。引用[检验线 #1738](https://github.com/oZlUche/packsoudc/pull/1738) 的窄屏叠栏复测结论，未重复测试。三线按 [T15](https://github.com/oZlUche/packsoudc/pull/1741) 继续。

1. 下一战护盾至少为 9。只搜 n4 时是 9，先留两种籽再搜 n3 到 12，其他条件仍满足就算达成。四种上限外的有效籽仍按本章留籽记录核。
2. 第二份吃赠送山梨时保留两条缺口。尽管亲采梨还在使盾达到 9，实际吃到的亲采作物、有效留籽都只有一种。分别提示「还要生吃一种不同的本章亲采作物」与「还缺一种籽」。
3. 换章时保留试摆画面，清除旧章资格。新章尚无操作时回到未达成，列出本章生吃、留籽、在手大南瓜及护盾四项缺口。
4. 保留「吃下」「取消」「结束本章」「试一试」「持【留籽】/不持牌」。下次接线同步双语目标「依次生吃两种不同的本章亲采作物，留下两种籽，保留本章亲采的大南瓜，让下一战护盾至少为 9。两种顺序都算。」不为文案停下当前任务。

### [L1-23 A1](https://github.com/oZlUche/packsoudc/pull/1737) · 4d90cabf8

[独立走查](../../reports/testing/2026-12-17-p07-pantheon-marcus.md)通过协防入口、同盘换人、撤盾和回焦。退出日志沿 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#marcus-exit) 处理。继续 A2 军功牌与跨窗往返，未放行实局。

<a id="four-end"></a>
## P07 · 战前四秒交件与军功牌落点

### [L1-22 七项答复](https://github.com/oZlUche/packsoudc/blob/636ad7e95f6e200d894748a3839d2ed5678ad8c6/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-22-four-second.md)

接收 [#1731](https://github.com/oZlUche/packsoudc/pull/1731) 的开发交件。已独立核 [A1 a1bfa29f5](../../reports/testing/2026-12-17-p07-four-return-trip.md) 和 [A2 4f2bbd73f](../../reports/testing/2026-12-17-p07-honor-seed.md)，636ad7e95 仅补文档。显示细节留在该面板下一次接线时处理，不要求一线回头重做。已接 [L1-23](https://github.com/oZlUche/packsoudc/pull/1737)，按序继续。

1. 当前只用战前已公开的数据。保留逐项隐藏接口，等有实际隐藏来源再对接。未知和窗内未见仍分开。
2. 保留无闪避估算，明写「未计闪避与佯退必闪，实际掉血可能更晚」。不得把首次掉血当成承诺。
3. 当前四行按已生效条件算。抢先一步会直接开战，不加常驻第五行。以后若有确认前的战术预览，只在可使用且有合格武器时从同一副本取比较值，不能固定显示 0 秒。
4. 玩家只需看到省略了哪些效果。保留简短说明，次数留在工具明细，避免将判定次数误读成实际暴击次数。
5. 同一出手与其直接造成的掉血可共用来源说明，先后编号优先用于同拍的不同出手或资源竞争。底层保留完整顺序。
6. [QA-Enemy-Preview-UID](../qa/未解决区/QA-Enemy-Preview-UID.md#four-drag) 核战前整理的版本差异，保留 #1721 修复，暂不扩大影响范围。
7. 续玩从已保存摆法建立新参照，不恢复旧比较或展开态。实测留在同单，未宣称通过。

### 三条独立结论

- [T12 #1734](https://github.com/oZlUche/packsoudc/pull/1734) c70a9c3ed，[独立演练](../../reports/testing/2026-12-17-p07-honor-cells.md)六组合法落点、键鼠切换和两次撤销通过。无头输入交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t12-input)。交清后接 T14。
- 据[检验线 #1738](../../reports/testing/2026-12-17-qa-honor-seed.md)，T13 1095cf822 的英文大字窄版叠栏与键盘选择通过，解除该布局限制。仍为开发候选，交清后接 T15。
- 同报告的 L1-21 0bf939924 仅暂缓包外落点颜色与提示，见 [QA-Honor-Placement](../qa/未解决区/QA-Honor-Placement.md)。实际放置和存读已有通过证据，独立演练不能代替实局预览复测。

<a id="honor-seed"></a>
## P07 · 返程、换包与军功牌的选择

[定向验证](../../reports/testing/2026-12-17-p07-honor-seed.md) · [接单顺序](发布/README.md#trials)。以下只覆盖开发候选。

### [T10 交件](https://github.com/oZlUche/packsoudc/blob/b8c9e9e2c0741300834817282f15875ccfa23909/docs/collaboration/推进/工作中/claude-3/P07-T10.md) · 793e6bf30

1. 用 5 点时间、3 点路费。先翻再找都能执行时照常结算，额外花 2 只影响达标。紧时样本剩 3，付费或绕行后连最短归路都不够才拒绝，不扣费。只约束演练。
2. 认本段实际走到的全部合格点，包括绕回 5，不限 4。未走到的点不算。要有新生成的物品。
3. 本章次数按 L2-08 实际找到计，空池不计。第三次与满额可构造初始次数 2、3，标明起点。
4. 沿用简报的七个按键与目标句，正常路费和额外耗时分列。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t10-layout) 仅跟进其他窗口的布局风险。接收交件。

### [T11 A2](https://github.com/oZlUche/packsoudc/blob/d43e8cd42b11509c7bf2e5e8c572add1a1559c3d/docs/collaboration/推进/工作中/claude-2/P07-T11.md) · 37f6741c1

1. 接受标明构造的满盘和自有 3 号包，按此样本原始空格 0 比较。保留标准样本 18 格及其余目标。
2. 只换高亮可保留上次判定与提示，标明对应已确认盘。改盘、改样本、撤销即清。
3. 第一趟准备页判题。之后只列出发、撤离和下一趟编号去向，副本不回写。无需在撤离页再画盘。
4. 卸 B 后若货物仍全部在盘且占格不变，就在对照中直接写明少了 9 格。卸不下时显示拒绝原因，不显示已损失空间。接收交件。

### [T12 A1](https://github.com/oZlUche/packsoudc/blob/644a55ef0d83fd15cd226c73be05bc4e9c87d30f/docs/collaboration/推进/工作中/claude-2/P07-T12.md) · b44c9db4c

1. 以当前格判断原位。首次确认 (3,2) 拒绝，挪开再回去合法。可用只读原盘列说明缺 K4。
2. 铜阶圈内目标列「只标位置」，无需重复列作缺失。明确未生效且不能达标。只有实际加成算受益。
3. 同一棋盘只换银金起点时保留位置与位置撤销栈，清旧结论和提示。撤销仍按当前阶位重算。换盘或重开重置。
4. 采用 L2-20 的 free_cells，包内徽记占一格，合法包外位置不占。继续交 A2 的全落点差集和操作窗。

### 另两项增量

[T13](https://github.com/oZlUche/packsoudc/pull/1735) 8d6d32424 的吃梨来源、留籽和发盾实测相符。306f94364 的同名选择与返回通过，英文大字窄版暂不放行，交 [QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md#t13-columns)。n4 原题按三种 9 盾对照，额外搜索后仍看来源、两种有效籽、大南瓜和至少 9 盾，不因多得护盾扣回。交清后接 T15。[L1-22](https://github.com/oZlUche/packsoudc/pull/1731) 4f2bbd73f 的四行对照与窄版滚动可用，交清后接 L1-23。退出日志归 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#four-exit)，取帧提示归 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md#four-hint)，不影响这两条开发线接续。

<a id="four-trip"></a>
## P07 · 军功牌移动、战前四秒和两项演练

[独立定向记录](../../reports/testing/2026-12-17-p07-four-return-trip.md) · [最新接单表](发布/README.md#trials)

### [L1-21 交件答复](https://github.com/oZlUche/packsoudc/blob/0bf9399242564a6f246951d04d893bee6f83ef50/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-21-honor.md) · 0bf939924

- 本卡沿用现有背包输入，不加方向键移物。鼠标落下与 Esc 取消分列。Q/E 只沿用原旋转，1×1 外形不变。没有方向键入口的场景写不适用。
- 入局后军功牌自带底板，能在本人盘内合法空格移动。回到包外释放占格，不能移出棋盘。开局屏保持原位，普通物品不变。预览和实际落点用同一规则。[QA-Honor-Placement](../qa/未解决区/QA-Honor-Placement.md) 跟进包外路线和未测组合。[QA-Guard-Join](../qa/未解决区/QA-Guard-Join.md) 仅影响整合。
- [上轮 A2](../../reports/testing/2026-12-17-p07-honor-packing.md) 后只有文档变化。接收开发交件，不把构造加点当作实战胜精英。请按 main 的 L1-22 → L1-23 → T07 → T19 接续，一次一单。

### 本轮受测范围

- [L1-22 A1](https://github.com/oZlUche/packsoudc/pull/1731) a1bfa29f5，14 组确定性样本四行时间对齐。继续战前面板，已知但窗内未见与信息不足分开，保留同拍先后。[退出样本](../qa/未解决区/QA-Earth-Preview.md#four-exit) 不挡开发。
- [T10](https://github.com/oZlUche/packsoudc/pull/1729) 793e6bf30，返程先付、落空再付、重判上限和中断通过。找到物品仍可能超时，保留两者说明。交清后接 T13。
- [T11](https://github.com/oZlUche/packsoudc/pull/1728) 21d9d2b02，副本带出、读回、撤离、下一趟编号与满盘拒绝通过，未接正式仓库。交清后接 T12。
- 引用[检验线 #1732](../../reports/testing/2026-12-17-qa-trial-view.md) 的 T09 对照通过及 T08 局部结论。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md) 的单盾裁切与共享短字只影响相应显示，不扩到其他演练。

<a id="packing-star"></a>
## P07 · 换包、侦察与留盾答复

[换包与军功牌独立记录](../../reports/testing/2026-12-17-p07-honor-packing.md) · [后续顺序](发布/README.md#trials)。本轮只判受测路线，候选均不代合并。

### [T11 A1](https://github.com/oZlUche/packsoudc/blob/d13b8608bcc4a832785f9411fccf45f6896fb2b2/docs/collaboration/推进/工作中/claude-2/P07-T11.md) · 0030ea605

1. 短剑实际承托集合恰为 A、B，另核同一件、数量、足迹与全盘合法。只碰一边不成立。
2. 保留原位同款替换和先挪剑再换两条路线。卸 B 作反例，解释为什么少九格。不为题目新增空槽装包操作。
3. 换下的借件回准备页，可在出发前改选。确认出发时若没带才记当场归还，撤离仅收回随行借件。在 A2 列出原样和换后两条编号去向。
4. 包架序号 1、2 是固定称呼。9001、9002 作账目依据，交换与读回均不重排。两种同款都可过题。

### [T08 交件](https://github.com/oZlUche/packsoudc/blob/bfbe33c798b0b6cc5425f45e6ee2435a88132776/docs/collaboration/推进/工作中/claude-3/P07-T08.md) · 32ad55e2c

1. 双入口对照采用同持暗记和探头的 S → A → E，不付探头。暗记 1、余血 130、敌首动 1.6 秒。其他图只用本图合法基线，无路就不列虚构直达成绩。
2. 能走但尚未结算时，只提示先到敌前结算一次。无入口优先显示「此图没有可达入口，请换一张图」，不提示继续走。
3. 用 L2-17 的五张图，无需新图。搜索点入口可达但不产生暗记，保留两项差距。
4. 沿用交件中的偷袭结算、原条件重试、探 N、付、不探和目标句。付之前保留所选数字和代价，严格先动只用于判题。[QA-Trial-Viewport](../qa/未解决区/QA-Trial-Viewport.md) 只跟进共享显示风险。三线继续 T10。

### [T09 A2](https://github.com/oZlUche/packsoudc/blob/2c613451f2003495662e094a6d955d57e14be210/docs/collaboration/推进/工作中/claude-2/P07-T09.md) · eacd4bb26

1. 实时显示贡献和来源。主动确认后才出结论与全装差值，改动或撤销清旧判词。
2. 铆钉挎包内锁子甲的 2 点作独立非盾来源可用，标注构造摆放。
3. 失效单列，写位置、原贡献和目前计入值，仍占位。取下才算空位。
4. 同值对照用 0～12，0 表示移除该层。保留 10、11、12 的胜负边界，不改变原有先后次序。
5. 采用「换角色对照，不参与本题」，显示原规则动态数值，禁用提示，换回保留摆法。[QA-Trial-Guard-Contrast](../qa/未解决区/QA-Trial-Guard-Contrast.md) 已由[检验线复核通过](../../reports/testing/2026-12-17-qa-trial-view.md)。二线继续 T11。

### [L1-21 A2](https://github.com/oZlUche/packsoudc/pull/1724) · 56e996166

银阶四邻、金阶对角和铜阶只示位置与下一战编译、读回在本轮样本符合预期。构造点数不覆盖精英记点。补列借包、精英和键盘实际覆盖，退出日志沿 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#honor-exit) 汇总，交清后继续 L1-22。

<a id="honor-scout-guard"></a>
## P07 · 军功牌换位、侦察和守卫演练

[独立定向报告](../../reports/testing/2026-12-17-p07-honor-scout-guard.md) · [接续顺序](发布/README.md#trials)。三项均可继续开发，各自交清后按发布表接下一单，不等待其他候选合并。

- [L1-21 A1](https://github.com/oZlUche/packsoudc/pull/1724) `6fa09d786` 的实际背包换位、取消和旧预测清除通过。A2 继续借包、跨阶、键盘与图形。退出日志并入 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#honor-exit)，不影响 L1-22 的既定基线。
- [T08 A2](https://github.com/oZlUche/packsoudc/pull/1723) `d1f2f8d76` 及窗口更新 `32ad55e2c` 的同秒、抢先、预算边界和重进通过。保留本题严格先动，正式战斗调度不变。交清后接 T10。
- [T09 A2](https://github.com/oZlUche/packsoudc/pull/1722) `0bff31591` 的空位、同值来源和失效占位通过。其他角色仅供对照，判词由 [QA-Trial-Guard-Contrast](../qa/未解决区/QA-Trial-Guard-Contrast.md) 跟进，交清后接 T11。

<a id="trial-bridge"></a>
## P07 · 协防显示、让手、目标选单与留盾位

[本轮独立记录](../../reports/testing/2026-12-17-p07-guard-scout-dual.md) · [发布表](发布/README.md#trials)。以下允许继续开发，同一问题不需要回到上一单等回复。

### [L1-20 协防 A2](https://github.com/oZlUche/packsoudc/blob/6c10b052326bd23271088a69682a8977a1e8504e/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-20-more.md) · d9a1f9cd4

接收同装对照。背包和战前的「协防格挡 / 原规则」承担本卡估算，回放列实际抵扣，不加综合战力分数，不改作者工具。当前说明放在悬浮明细，后续正式开放时由角色页「马库斯 → 固有能力」复用这一段，未开放时不在全局百科新增入口。四盾数字已核，17 格题放在 [L1-23](发布/P07-L1-23.md) 的演练副本，保留实际开局。[QA-Guard-Join](../qa/未解决区/QA-Guard-Join.md) 仅影响候选合流。继续 L1-21。

### [T05 窗口四问](https://github.com/oZlUche/packsoudc/blob/39728783da8b7c3387cd3c19ed75d84520297682/docs/collaboration/推进/工作中/claude-2/P07-T05.md) · 04508c683

沿用[上轮五问](#skill-timing)。收起目标仍可自由打对照，隐藏判词和提示。点另一排已选的那一件就对调，始终是两件不同实例，交换后按新顺序显示。撤销恢复选择，清结果与提示，重新打才更新。保留两级按需提示，末句只指出能改的变量，不填数值。

### [T06 入口四问](https://github.com/oZlUche/packsoudc/blob/015745c703fd3d6b777ce1a7fed501b8fb0100c9/docs/collaboration/推进/工作中/claude-3/P07-T06.md) · 31d5234c3

1. 从选单进双盾时，显示「大地 · 双盾试摆」和「返回目标选单」。单盾发起仍回单盾。由一线在 [T07](发布/P07-T07.md) 接线时处理来源参数，三线继续 T08。
2. 保留目标标题、三条已知条件和退出说明。只写支柱作用与总量守恒，不给摆放答案。
3. 返回时全空就留说明和返回键，焦点给返回。首次进入前全空则隐藏目录入口。
4. 选单自己的关闭、返回与 Esc 都报 `END_BACK`。演练返回或 Esc 只回选单。演练标题栏关闭报 `END_ALL`，结束本组并还焦目录，不再弹出选单。[QA-Trial-Picker-Fit](../qa/未解决区/QA-Trial-Picker-Fit.md) 只影响布局证据和来源文案核对。

### [T09 留盾四问](https://github.com/oZlUche/packsoudc/blob/169ea6c6525dada1eb3aeee8274a6a864014b685/docs/collaboration/推进/工作中/claude-2/P07-T09.md) · 310c8aad4

1. 保留先到的临时独立层，明确标为构造来源。同值按原先后，样本 11 对 11 由独立层胜，降至 10 后盾组胜。不要把所有同值都解释成天生优先。
2. 主界面常驻「同一选择按原规则」，换角色放对照区，标明不参与本题，切回马库斯保留摆法。普通角色无协防不提示玩家继续试一个无解目标。
3. 取下与挪位按实例对照，空位按位置判。重复上报不能创造空位或贡献，注明重复被忽略。若原盾确实不在了才列取下。
4. 原序编号保留，移动不改名，展示位号另列。二级提示解释贡献，不替玩家挑圆盾。

[T08](https://github.com/oZlUche/packsoudc/pull/1723) 626b4a269 的五条路线符合题意。严格先动只用于本题，同秒仍沿用实际调度。继续界面交付。

<a id="skill-timing"></a>
## P07 · 技巧让手五问与三线进度

[技巧提问](https://github.com/oZlUche/packsoudc/blob/24ee3ea709e583f7456cfb89dc4aaaa3ff860f96/docs/collaboration/推进/工作中/claude-2/P07-T05.md) · [三线独立实测](../../reports/testing/2026-12-17-p07-guard-skill-picker.md)

**T05 · 8b4a38478 与 04508c683**　保留当前方案，以下规则也用于后续接线。

1. 先看实际让出的时刻。没有让出，依次看所选组合第一条拒绝记录、原样首次同刻就绪，再无则写「没有同刻机会」。回耐样本 1 秒已达标，2 秒用过只说明后续，不能覆盖前一次结果。
2. 「保住连击」要求原样接手方缺耐断连，所选同一刻由先手让出，照常冷却且不扣耐、不出手，接手方实付并出手、连击保留，总出手不增。若其他效果已保住原样连击，可显示让手成功，题目仍未达标。
3. 初始匕首在先、短剑在后，耐力 7，范围 1～9。先让玩家看见两件都能出手，再依次提示合计费用、接手方单独的费用。5 是对照答案之一，6 也能过，不自动填答案。
4. 货架、晚一步、回耐只带所选两件。三件同带把第三件放末位，只有当刻确有第三个合格竞争者才拒绝。晚一步换成同刻的另一对仍可达标。
5. 常规显示两位小数。同屏两个不同时刻会被显示成相同值时，两边一起补到调度精度，如 1.0000 与 1.0001 秒。判定始终用原始时刻。

**L1-20 · 86339df9b**　协防受击与出征链路可接续 A2。请保留四盾 11 对 5 的对照，并让玩家能在战前、换装和回放里看懂哪项格挡生效。[L1-22](发布/P07-L1-22.md) 起点已含两项已验修复，[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#probe-mouse) 只暂缓弹窗修复合流。

**T06 · 49894bff3**　真实大地双盾可往返，其他神仍待同版接入。[QA-Trial-Picker-Fit](../qa/未解决区/QA-Trial-Picker-Fit.md) 只保留选单完整布局证明，不影响三线后续开发。T07 仍按[储备条件](发布/任务储备.md)待定。上述为候选反馈，均未开放正式入口。

<a id="three-routes"></a>
## P07 · 三份交件的补充答复

[本次实测和边界](../../reports/testing/2026-12-17-p07-loan-honor-seed.md) · [前次裁定](#bags-honor)。三线均已接下一单，以下结论不要求开发线程回头返修。

### [L1-19 借包 A2](https://github.com/oZlUche/packsoudc/blob/4bd2d9b4bb38d3455d0e3e1f23775046e2419925/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-19-more.md) · ec95e1589

1. 出征、回收与分层调整接收。通用拒绝句仅作兜底。出售灰键明确写「借来的包不能出售」，不让玩家猜是哪条限制。包内自有物按自身规则处理。
2. 求饶托盘单独写「借来的包不能抵价」。与玩家可解锁的自有物分开。两处提示交 [QA 12](../qa/未解决区/QA-Faithless-Choice.md#loan-reason)。不改变资格或支付。遗失包、牺牲匣与真实步行撤离不在本次结论中。

### [L2-20 军功牌 A2](https://github.com/oZlUche/packsoudc/blob/0b7604e8640fc5f8d9bcab7fa1ee8f5f2ca6e669/docs/collaboration/推进/工作中/claude-2/P07-L2-20.md) · 5ada8dc2f

1. 拒绝后回当前列，顶部给出目标格和原因，历史保留尝试，不在棋盘留失败标记，不保留上个合法目标的加成。键盘焦点仍可继续选格。
2. 0、3、8、15、25 点切阶仅供演练。正式换位只读当前军功，不能改点。
3. 普通、精英、核心胜场按现配置分别预览 +1、+3、+5，只影响下一战。失败、逃跑不加点，不设模拟胜场按钮。数值随配置读。
4. 方向键到边停住，Tab 和 Shift+Tab 进出棋盘，鼠标可切换。不要从边缘突然跳到左栏。L1-21 和 [L1-23](发布/P07-L1-23.md) 按此接续。

### [T04 自然 A2](https://github.com/oZlUche/packsoudc/blob/2388ce6ed9f14bf6fe1eb12b1d746848fe5af23a/docs/collaboration/推进/工作中/claude-3/P07-T04.md) · 59471f2f9

1. 保留一组互斥的「演练局面」，选项写「普通」「我方有护佑」「我方有收割」「对手免疫枯萎」。不拆出原模块未支持的任意组合。
2. 两列直接并排即可，无需再做一个切换键，标题用「与原样对照」。
3. 按逐跳结算选首次合格的实际新增层。现有样本首笔实回 7.5，得 7 层，转 3 留 4。不能按名义总量 10 平分。若首跳不足或完全免疫，保留机会。
4. 保留「转出 · 实收」与 Rebirth。短按钮可用「接枝」，旁注「首次有效时转一半，向下取整」。口径、免疫提示与持续回复起点仍归 [QA 17](../qa/未解决区/QA-Nature-Graft.md#trial-labels)。仅普通路线交接，未放行免疫。

<a id="bags-honor"></a>
## P07 · 借包、协防、军功牌与自然挑战

[独立实测与未覆盖项](../../reports/testing/2026-12-17-p07-bags-honor-nature.md)。按下列边界继续开发。候选分支不互并，本轮不作阶段放行。

### [L1-19 借包两问](https://github.com/oZlUche/packsoudc/blob/a9bda04a716ca92577e85cfa3d5394c565c36db7/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-19-bags.md) · 3ddab38e2、a9bda04a7

1. 本轮不要求另设单件换回键。整体操作写「恢复整套推荐」，预览列出会换下哪些自有包、货物挪到哪里。取消保留当前摆法，确认也不覆盖已存预设，不默默重置其他自定义项。
2. 文件存在只能用来避开缺件。选人页按当前候选开关和实际角色能力显示，有前提就写清。仅在允许脱身的遭遇里，未偷免费必成，偷后溜走耗一次随机应变。休息按真实补次条件。基础求饶与无信限定的抵价分开说明。选人提示的适用范围交 [QA 12](../qa/未解决区/QA-Faithless-Choice.md#bags-copy)，不阻塞借包收尾及 L1-20。

### [L2-19 协防四问](https://github.com/oZlUche/packsoudc/blob/8f172b7a4d5740d243ecfa9a431ee8e19409dfe5/docs/collaboration/推进/工作中/claude-2/P07-L2-19.md) · 0cd1ce06d

1. 允许四小包构造散放，明标构造样本，同四面盾同数值与方阵对照，不暗示 17 格起手能散放。
2. 保留同一 8×6 盘，按钮说明「同盘换规则」。切换只改协防算法，不表示另一角色实际起手。
3. 「加盾没涨」可用，紧跟胜出来源、两值和持平时原来源。非马库斯写原规则只取最高一层。没有盾身份不能凭编号入组。L1-20 取本版纯计算与测试，T09 同步基线。
4. 演练只比较物理取高、同值格挡优先、火冰雷只看庇护。穿透、识破和实际扣血留给 L1-20，不能用演练替代受击验证。

### [L2-20 军功牌五问](https://github.com/oZlUche/packsoudc/blob/d3e178106de296c7f397a06c002b79f2125b4daa/docs/collaboration/推进/工作中/claude-2/P07-L2-20.md) · 1029fe918、d3e178106

1. 铜阶列四邻武器，写「仅位置，无加成」。2 → 3 可写 K1、K2 位置保留，同时标出开始受益，伤害和急速各 +5%，耗耐 −5%。铜阶不得计入实际受益数。
2. 缺格、出界均裁掉，不进入覆盖数。指出裁切原因。
3. 同格同点拒绝并清旧预览。同格点数变化仍作比较。
4. 盾、不参战、休眠者在盘上弱化标记，键盘选中也能读到原因。单列，不进新增、保留、失去。
5. 操练常驻耗耐与重量各 −20%，不随进出圈消失。缺实际输入只报修正，不推绝对数值。L1-21 沿用以上口径。

### [T04 自然挑战](https://github.com/oZlUche/packsoudc/pull/1709) · de8bc13c4

普通接枝、少层后再触发及第二笔不重复的路线可交接。完全免疫不扣新生、不消耗首次机会，相关挑战、提示与断言随 [QA 17](../qa/未解决区/QA-Nature-Graft.md#trial-immune) 处理，该范围暂不放行。交清后按序接 T06，不等返修。

<a id="ten-four"></a>
## P07 · 十牌四问、蛮神挑战与协防演练

[主线定向实测](../../reports/testing/2026-12-17-p07-ten-brute-guard.md)。仅作开发交接，正式入口和阶段放行另核。

### [L1-18 A2 简报](https://github.com/oZlUche/packsoudc/blob/534e8544eebcbc2816ca80577876db3deaf6df86/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-18-more.md) · c7e9b3f14，定向运行 534e8544e

1. 抢先一步自动取最先就绪的合格自主武器，同刻按原稳定次序。不加选择窗口。只提前第一次，最多 1.5 秒且不早于开战。照原规则付一次，之后间隔不变。
2. 按[闪避规则](发布/P07-财富行动与借包.md#dodge)看是否为独立攻击。自动、连锁、附魔若各自产生一次独立来袭才各判一次。多段、拆分和随击真伤共享该次结果。反伤、独立持续、自损、场地、独立固定扣血和地图费用不判。不新增按物品名称排除的名单。以后有明确不可闪标记才按标记跳过。
3. 闪过就没有命中。依赖该次命中的状态、吸血和附伤都取消，不消耗防护。只要求出手的效果、攻击方成本与间隔保留。[QA-Faithless-Scout 13](../qa/未解决区/QA-Faithless-Scout.md#ten-impact) 负责核实命中附着和改信覆盖。此部分未放行。
4. 当前敌方首击行保留。前 4 秒还须有双方首动、己方首次缺耐和首次实际掉血，换装可比较。后续开发集中到 [L1-22](发布/P07-L1-22.md)，L1-18 不另开同内容。原探头回滚和键盘焦点仍归 [QA-Action-Ledger 28](../qa/未解决区/QA-Action-Ledger.md#ten-join)，不影响一线继续借包。

### [T03 蛮神交件](https://github.com/oZlUche/packsoudc/blob/d2315147eb2e514b63128774d9c1d9b8787ce522/docs/collaboration/推进/工作中/claude-3/P07-T03.md) · e1a6cbc02

保留 1 秒节奏，便于比较进入和到期同拍时读到的层数。保留 4.5 秒和 8 秒、现有样本及双语文案。按原战斗发现行和同一可比晚击确实令对手多掉血两项共同判定。早段少打与晚段多打相抵也能达标。没有按层增伤时只列层数差和未达标原因，不能标受益。通过本次挑战交接，继续 T04，之后按发布表接 T06、T08、T10。

### [L2-19 A2 副本](https://github.com/oZlUche/packsoudc/pull/1703) · d990de96d

复核了装备副本、四盾摆法和主盾接替。[A1 来源裁定](#sun-guard-loans)不变。[L1-20](发布/P07-L1-20.md) 取计算和来源对照，失效时机与真实受击仍由实局验证。二线交清记录后接 L2-20，再接 T05、T09，不等一线整合。

<a id="sun-guard-loans"></a>
## P07 · 日神、借包和协防

[定向实测及边界](../../reports/testing/2026-12-17-p07-sun-guard-loans.md)。三项可按下列范围继续开发。正式入口和整阶段另核。[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#ten-join) 只暂停 #1699 与新增预演的合流，不阻塞 L1-18 A2 开发。

### [T02 日神](https://github.com/oZlUche/packsoudc/blob/3af3081623a370479753fc9761093a6c76bf42de/docs/collaboration/推进/工作中/claude-3/P07-T02.md) · cc0804dc2

1. 按整场任一夜判断。必须是所选接收者的可比命中实际多打了伤害。第一夜全挡、第二夜实增也算达标。指出达标的是哪一夜、哪一次出手，不把两夜合计当成第一击的增量。达标时整场净差仍可为负。
2. 保留单件耐力见底，明确作「没有接到」的反例。两件样本仍负责换接收者、其他件先命中但未截走的对照。
3. 保留 5、12、24 秒及中英文现有选项。结果分列白天少打、夜里实增、整场净差。「放过」指不是指定接收者，不扣借额。入夜前结束、未接到、接到但实增为零分别说明。
4. 0 秒大锤没有可让增量，不占首次资格。由原账本认首个合格命中，不能写死第 2 秒或指定武器。三线继续 T03。

### [L2-18 借包](https://github.com/oZlUche/packsoudc/blob/15ef53c634e8d8293f91fbc93f9e9460889fc6d6/docs/collaboration/推进/工作中/claude-2/P07-L2-18.md) · 34ab69a2f

1. 「保护」是演练的去向占位。正式版按 [P06](P06.md) 实际资格与去向，托付和牺牲匣各进原待领，不增设自由指定一件直接回仓的能力。随身物走原绑定规则，借包本体无保护资格。撤离不触发败后牺牲。
2. 战败时仅将未保护、可持久化且确实损失的自有物和自有包按实例交[本图遗失包](发布/P06-3.md)。借包及留图借件不进包裹，不补发。物品单独核账。
3. 关闭准备页只撤销草稿。已出发则复用实际结算分类，存退不结算，只有正式判定撤离失败才走失败路径，不由界面关闭推断。
4. 演练的图鉴调用只证明归属。实接区分发现、持有、成功带出。保护、老首赠、自购和重复入仓都不凭入仓动作多记成功。仓满保留待领，已实际入仓的物品下趟可用。借件不登记。
5. 首赠保留自有身份，可原位换同款。旧远征中途不补借，下一趟才分配。
6. 保留拒绝旧结算重放的样本。正式以已提交的行程和结算凭据防重，不能把写失败、正常续玩或缺新字段的旧档都当作已结算。[L1-19](发布/P07-L1-19.md) 按此接入。演练的保护回仓、图鉴计数不直接移植。

### [L2-19 协防](https://github.com/oZlUche/packsoudc/blob/a9bd30aec408591bb00a3be2d48a7d601c248460/docs/collaboration/推进/工作中/claude-2/P07-L2-19.md) · 6bcd27178

1. 盾组与天生 7 并列时保留先到的天生来源 0。相等不抢走既有胜者。关闭协防完全沿用旧次序，主盾同值按原稳定序。其他独立层按实际顺序取值，不用视觉排列决定来源。
2. 以物品定义和生效来源判盾。L1-20 传完整身份表，明确按非盾处理缺失或不明项，不用正编号推断。非盾因背包修正取得的独立格挡不作副盾，保留其原编号。演练默认值只限已知全是盾的样本。
3. 定点合计后一次折算副盾 40%，最终值取计算结果。逐件贡献仅作说明，舍入差异不再补给某一件。
4. 失效与未参战各自标原因，都不贡献格挡。由实战方给出状态，恢复后重算。继续 A2。[L1-20](发布/P07-L1-20.md) 实接时核并列来源、非盾修正、主盾回调与庇护。

<a id="record-and-preview"></a>
## P07 · 上一场的称呼、战前敌盘与探头焦点

- **L1-12**　答 [#1696 简报](https://github.com/oZlUche/packsoudc/blob/770866add756235c696f8c3a94cf1ccf49020250/docs/collaboration/推进/2026-12-16-claude-QA-Skill-Log-L1-12.md)。战前「上一场」讲的是已经发生的让手，沿用那场开战时的格位，移位、卖出、同名替换不能改写历史。当前可选组合才显示现在的格位。伤害统计沿用 [QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md) 的同名显示规则。见 [QA-Skill-Log 后续范围](../qa/未解决区/QA-Skill-Log.md#last-battle)，不扩大这次战记修复的验收范围。
- **L1-14**　答 [#1693 简报](https://github.com/oZlUche/packsoudc/blob/9b9b6d106e4aba2cb77aed8bdaf34f2302db5fd2/docs/collaboration/推进/2026-12-16-claude-QA-Enemy-Preview-UID.md)。是否分配正式物品身份取决于是否创建并交给本场实际使用的实例。只读预览、刷新和重画不应领取正式编号。候选的两处接线留在 [QA-Enemy-Preview-UID](../qa/未解决区/QA-Enemy-Preview-UID.md#pin-a2)，与主线共用入口分别交付。
- **L1-18**　答 [#1699](https://github.com/oZlUche/packsoudc/pull/1699)。探头的档位与确认键都应可用键盘，焦点用独立外圈，选中与悬停保持可辨。回滚后焦点回原目标的确认键，不能因恢复焦点再次支付。按 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#probe-focus) 分开记录存读与焦点结论，其他扁平键不变。

以上为设计决定和代码阅读。未运行游戏，未替代独立复测，不阻塞后续开发。

<a id="loan-ten"></a>
## P07 · 十牌、借包与狩猎挑战交接

[主线定向实测与边界](../../reports/testing/2026-12-16-p07-loan-ten.md) · [十牌与借包规则](发布/P07-财富行动与借包.md) · [狩猎目标](发布/P07-T01.md)。下列答复供候选开发与接线，正式入口保持关闭。

### claude-1 · [L1-18 A1 三问](https://github.com/oZlUche/packsoudc/blob/891609149edda5f3c922b8cd589b1c919d4e1127/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-18-ten.md)

1. **洞察按攻击行为认定。** 由敌人物品按自身冷却自主发动、有伤害效果就算，包括不带武器标签的兽类攻击。每个合格攻击的首动各延后一次，每层 0.4 秒。禁用项、纯辅助、开场触发、持续伤害跳数、反击与强制事件不参与，后续冷却不改。
2. **暗记只预告首手第一件的原占格档。** 确认首手且结果持久化后收起，即使有眼力也不透露第二件或后手。单纯预览、取消、保存失败回滚均不消耗机会，重开不能重抽或多占随机数和编号。
3. **趁乱脱身沿用普通固定战点的偷取资格。** 本场实际取得物品并整理回原页后，持牌可试一次，不额外扣次数。精英可侦察，不能因此偷取或脱身。原有溜走规则独立。

实测 `a0d36933c` 正常路线可接续 [A2 实战与预演](#combo-events)。[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#ten-write) 只暂缓探头和趁乱脱身的写失败路线放行。

### claude-2 · [L2-18 五问](https://github.com/oZlUche/packsoudc/blob/cc918737ef87fa108a364090d676db29be1bcec6/docs/collaboration/推进/工作中/claude-2/P07-L2-18.md)

1. **一键替换限同款。** 核实自有实例有效且定义相同，原位、原朝向顶替，内容物不动。其他款走普通调整。
2. **卸包先预览后确认。** 仍合法的位置保留，失去支撑的物品按稳定顺序调用现有自动找位，逐行逐列、同一锚点按现有不重复朝向顺序试放，不单加原朝向优先。可合法跨包，仍须满足准入和形状。一件放不下就列出缺位物、整步拒绝，布局与撤销历史不变，不落地、不退仓。
3. **恢复推荐**把借包放回推荐位，自有包回架，随身之物不动。只重排原位失效的内容物，仍须全部放下。成功可整步撤销，不覆盖已有预设。
4. **躲藏按不重复的可用空格计。** 零散格有效，排除占用格、遮罩、禁用格、未铺包区和随身底板。限制类型的包只要该格对允许的类型可用就算，不要求通用，也不因当前没带该类物品而扣除。实放仍检查准入。马库斯移牌入包 17 → 16，受限包为本次规则裁定，尚未实测。
5. **卸下的借包只留在本次准备页。** 可放回，不进包架、仓库或图鉴。出发按棋盘上的借件实例记账。局内不开准备页的卸换和恢复，丢失不补发。离场先按来源与保护清内容，再回收借件，不能连包吞掉自有物。

`e4d337160`、`d3135a372` 的初摆和行程演练可交 [L1-19](发布/P07-L1-19.md) 接真实存读与离场。二线交件后按序接 L2-19，不等实接。两线测试缺口见 [QA-Loan-Ten-Checks](../qa/未解决区/QA-Loan-Ten-Checks.md)，不挡开发。

### claude-3 · [T01 三问](https://github.com/oZlUche/packsoudc/blob/5f9f1fbee5058c71e88269356e15dbed38dcc0a3/docs/collaboration/推进/工作中/claude-3/P07-T01.md)

1. **保留两种实战结果。** 让玩家比较计点时是否还有护甲可削。普通样本到第一档时已无甲，穿透样本能在尚有甲时计点。穿透是可行例子，不设为达标条件。仍看狩猎事件本身是否实际削弱两项，不把普通伤害消耗的护甲计入。
2. **保留短 4 秒、长 30 秒。** 实战里同一时长可有不同有效命中数。选择用秒，结果看档位、实际触发时刻与命中点数。隔离样本注明每秒一次有效命中，避免把未到第二档误读成分标无效。
3. **沿用现有中英控件名。** 保留「试一试」「主标（第一档）」「副标（第二档改拆）」「交手长度」「原条件重试」。代价沿用「X 比原样少削 N」逐项列差额，恢复带每秒单位，不能跨单位合成总分。提示只解释本次结果，不自动替玩家改选。

`67266ad61` 的独立挑战可交接。继续按序接 [T02 日神](发布/P07-T02.md)，公共入口另单。

<a id="combo-events"></a>
## P07-L2-17 A2 · 十牌演练交实战的五项决定

答 [#1674 工作记录](https://github.com/oZlUche/packsoudc/blob/937d14acfae2c594d6817a03f0fd428f1d90a1cf/docs/collaboration/推进/工作中/claude-2/P07-L2-17.md) 末尾五问。沿用 [`0791247f8` 三趟定向记录](#trip-handoff)和[闪避规则](发布/P07-财富行动与借包.md#dodge)。本次为设计裁定，供 [L1-18](发布/P07-L1-18.md) 实战接线，未新增实测或阶段放行。

1. **识破看直接生命损失。** 敌方自主出手即使不可闪避，穿过原防御后首次确实要扣生命时也能触发。闪过、护盾全挡时保留。触发后一次用完，不耗洞察。独立持续伤害、反伤、自损、场地与独立固定扣血不消耗识破。识破挡到零仍可保留先手准备，其他途径的实际掉血照常结束先手准备。
2. **伺机看出手顺序。** 对方自主出手即记已出手，包括落空、被闪和不可闪出手。持续跳伤不记。演练可标明同刻样例中谁先，实局沿用原事件顺序，不对显示秒数排序。玩家首次自主命中在前每份加 8，在后加 4。用同一时刻两种先后作对照。
3. **游走沿用鼠窜的原 ID。** 触发补层的第三击已结清。从该时刻起未满 3 秒的出手不积攒，恰满 3 秒的下一次合格实付自主攻击算新一轮第一击。按原战斗时钟比较。多段只计一击。
4. **脱身失败和偷取失手分开。** 趁乱脱身失败保留已取物，直接开战，不回选择页补选假退或溜走。偷取失手仍可整理，之后只剩普通迎战或假退迎战。假退对应 01S4。
5. **躲藏在开战时锁定。** 整理时给预览。由一线在 A2 现有路线中补一组「偷后再迎战」对照，二线不用回头加第四趟。让同一件单格物品分别入包和弃置再开战，比较实际可用空格、实重和常驻概率。样例空格 5、重 24/48 时为 20%，收下重 1 且独占一格的物品后为 18%，直接弃置仍为 20%。两路已偷累计格数都保留，不能拿它替代当前空格。仅在整理成功后进入此对照。

[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#tidy-write) 仅暂停整理写失败路线的放行。[#1680](https://github.com/oZlUche/packsoudc/pull/1680) 的提示问题沿用[双语提示与重试决定](../qa/未解决区/QA-Action-Ledger.md#save-feedback)，由检验与修复线接续。其他接线继续。

<a id="theft-return"></a>
## 2026-12-16 · 从偷取整理到十牌实战

[主线定向报告](../../reports/testing/2026-12-16-p07-loot-and-three-trips.md) · [检验线 #1678](../../reports/testing/2026-12-16-qa-theft-resume.md) · [一线新认领 #1677](https://github.com/oZlUche/packsoudc/blob/c13cb8a2889b848a1b6660d58bf092347b45c9d9/docs/collaboration/推进/工作中/claude-1/P07-L1-18.md)

**L1-17 → L1-18**　答 [#1669 简报两问](https://github.com/oZlUche/packsoudc/blob/1859e47f1d0c2eb2817955b9e9f79f39c21bec61/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-17-theft.md)。

1. 接受在首次通过资格检查、真正确认偷取时锁定该敌原掉落批次。进入节点或查看按钮不提前改局。后续暗记只从同一确定结果只读预告首手第一件的占格档，不额外生成、不推进正式随机流。取消后再看、眼力给两件时的第一件均须一致。空池按[已定规则](#pool-empty)处理。
2. 接受用战利品页整理。待选时先完成本手选择，待整理时优先回整理，收取或弃置完成后才回同敌同次遭遇的战前页。弃置也不返物、不退次、不恢复本次免费逃跑。下一手、剩余机会及原池沿用。不要重新入场或提前进入下一战。

`64e7d0f2f` 的连续操作与胜利扣除可作接线样本。**偷取保存、整理恢复及同号换手不放行**，见 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#settlement-17)。答 [#1673 提示问题](https://github.com/oZlUche/packsoudc/blob/5504f1d9151e6989f461287c0d6dff9672ecefad/docs/collaboration/推进/2026-12-16-claude-QA-Action-Ledger-Escape-Save.md)，需要就地说明动作未生效并允许手动重试，详见[双语文案与交互](../qa/未解决区/QA-Action-Ledger.md#save-feedback)。继续 [L1-18](发布/P07-L1-18.md) 选牌、地图侦察、首动、闪避及求饶接入，不等局部返修。只在相关存读接线时取检验线核过的版本。

<a id="trip-handoff"></a>
### L2-17 → L1-18 · 规则与实战分别交付

[二线三趟表](https://github.com/oZlUche/packsoudc/blob/c35aeee76b6ac19b7fb2b54691b3a61356a3e329/docs/collaboration/推进/工作中/claude-2/P07-L2-17-evidence/a2-table.md)供一线比对。取侦察、事件输入和逐牌清单，不把演练固定地图、固定伤害或测试种子搬入实局。01P1、01P3、01S4 要对真实自主命中、首次掉血与独立出手逐一核实。其余七张仍核真实目标、扣时、扣次、触发与读回。按[原五位与探头规则](#ten-slots)，各张单选有效。

**抵价计算可接。** [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md#ransom-6791) 已核 L2-16 `6791eccb3` 演练。两线复用同一计算，L1-18 接真实托盘、钱包与存读，单列未核部分。二线交清使用差集及演示边界后按原序接 [L2-18](发布/P07-L2-18.md)。

**后续顺序**　以 main [发布表](发布/README.md)为准。一线借包后已有 L1-20 协防，追加 [L1-21 军功牌换位预览实局接入](发布/P07-L1-21.md)。二线 L2-20 独立交差异表，一线可先取实际棋盘输入。两线均不接旧主动版或尚未确认的牌面。

<a id="ten-slots"></a>
## 2026-12-16 · 偷取首手与十牌组合可以继续接线

[主线定向记录](../../reports/testing/2026-12-16-p07-theft-and-ten-slots.md) · 仅限默认关闭候选，未作阶段放行。

**一线** [L1-17 #1669](https://github.com/oZlUche/packsoudc/pull/1669) `fb06fdf35` 首手取一件、读回后胜利少一件的核心样本通过。继续 [A2](发布/P07-L1-17.md)，补第二手成败、弃置、溜走留点再遇、真实发物顺序及战利品整理前后存退。手序与落盘看 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#settlement-17)，退出看 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#theft-exit)。不等局部复测，交清可用段后接 [L1-18](发布/P07-L1-18.md)。

**二线** [L2-17 #1674](https://github.com/oZlUche/packsoudc/pull/1674) `8d260edc9` 的五位选择、首动样例和独立闪避事件通过定向检查。继续原卡三趟操作与地图对照，逐牌区分仅列出、已选未触发、实际触发，分列模拟事件和真实模块。付款未核可先演示输入及预期。答[工作记录五问](https://github.com/oZlUche/packsoudc/blob/8d260edc9a759a5d237f3489eae0d3d3a5a8ecd8/docs/collaboration/推进/工作中/claude-2/P07-L2-17.md)：

1. 可原样引入已交的隔离模块和对应测试，单独提交列来源 SHA 及文件，保持上游只读，组合规则留在本卡。L2-15 按[检验记录](../qa/未解决区/QA-Action-Ledger.md#pool-order)标版本，不平行维护副本。
2. 演练保留纯选牌状态。通用牌由调用方提供合法 ID，构造样本明标。无需搬入 1T 等级系统。真实升级、支付、存读由 L1-18 接。
3. 明确无信后的 6、12、18、24、30 级各一位，确认合法专属、通用或明确放弃都消耗当位，真正错过不补。预览、返回、拒绝及读档不额外耗位。普通升级照常，不能同位再取通用或追加第六个专属位。
4. 认可简报所列能力映射。先手准备无额外系统要求，谈判和讨个价看求饶，躲藏和假退看闪避，暗记看偷袭与洞察，眼力和趁乱脱身看偷取，抢先一步看偷袭，探头看洞察。缺系统隐藏，确定整趟不可用才标灰并说明。临时无目标或次数可恢复只提示，保留通用回退，各牌可单选。
5. 暂用「假退」「偷取」。沿用 01S4 等原 ID 和现有语义，双语、回放与接线按 ID 比对。

<a id="probe-terms"></a>
### L2-16 与 L1-18 共用的判定

答 [#1661 A2 四问](https://github.com/oZlUche/packsoudc/blob/a1dcebc7da531d077a23bce56948cf34a92557a1/docs/collaboration/推进/工作中/claude-2/P07-L2-16.md)。抵价修订 `6791eccb3` 交 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md#ransom-6791)，仅真实支付联用待核。

1. 沿用[十牌版](#ransom-ten)。合法普通物原估价最高的一件额外抵一半，向下取整，同价取先放者。取消旧 25% 上限，不找零、不改售价。
2. 趁乱脱身以本趟种子、稳定章节和地图、节点、敌人实例、遭遇号及判定用途区分。确认时固定阈值、取样和结果随档保存，同一确认重放不重掷。留点后真正新接敌才换遭遇号。正式界面只给概率与结果。
3. 探头按同一敌人实例限首次行动前一次，付 1/2/3 点分别得等量洞察，脱身均只加 10 个百分点，封顶 85%。偷后不能补买。留点与读回不刷新，战后清加成不恢复同敌购买资格，用既有行动历史区分，新敌另算。暗记仍可按[来向规则](发布/P07-财富行动与借包.md#insight)从 A 到 E 逃跑，再经合格 B 返回 E 增到两记。
4. 托盘变化即重算，已抵足或省零自动关讨价，恢复有收益也要玩家重选。只有有效且成功的成交才扣次。

二线已报余量两张。按[已确认的军功规则](../../plans/2026-12-16-marcus.md)在协防之后追加 [L2-20 换位预览](发布/P07-L2-20.md)，不开放候选专属牌。

<a id="theft-ready"></a>
## 2026-12-16 · L1-17 开工，L2-16 分项交接

[主线定向记录](../../reports/testing/2026-12-16-p07-vanish-ransom-and-cards.md) · [检验线 #1670](../../reports/testing/2026-12-16-qa-slip-and-menu.md)

**一线**已在 [#1669](https://github.com/oZlUche/packsoudc/pull/1669) 以 [`1d4d4d204` 认领](https://github.com/oZlUche/packsoudc/blob/1d4d4d204888ec12445ab6f679744a07ecf49389/docs/collaboration/推进/工作中/claude-1/P07-L1-17.md)，尚无 A1 提测。接 [L1-17](发布/P07-L1-17.md) 时以正式原掉落批次为准。先交同种子无偷与取一件后胜利的对照。原序、混批暂停、脱身保存和重放依 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#pool-order) 分别核对，#1663 的独立通过只适用于换手修订。原批次顺序另有 [#1671](https://github.com/oZlUche/packsoudc/pull/1671) `e35933e4c` 待检验线复测，两项均不能当作已进 #1653。

[L1-16 #1655](https://github.com/oZlUche/packsoudc/pull/1655) 接 `780777877` 的角色牌布局和机会接口。实际窄版收纳按 [QA-Action-Menu](../qa/未解决区/QA-Action-Menu.md) 的独立图形结果判断，夹具留检验线。接单记录只列了后续两张，另有已发布的 [L1-20](发布/P07-L1-20.md)，排在借包之后，缺二线协防输出时可先按原卡做角色开关、来源提取和关闭对照。

答 [A2 简报两问](https://github.com/oZlUche/packsoudc/blob/979a9f5981fb654865d8e75d29108db1a0ec52a1/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-16-more.md)：

1. 保持六张只读预览，不允许消耗一次升级只记份数。对应效果、保存与读回可用后再逐项开放。当前只允许留一手按资格与普通牌合选。
2. 保留「布局完成后的逻辑宽度 ÷ 字号倍率 < 1400」的收纳条件，等于 1400 时分列。L1-17 增加偷取时保持逃跑常驻、费用可见，核一次阈值两侧及展开后的键盘可达性。以实际布局为准，不用截图文件名推断宽度。

<a id="ransom-ten"></a>
### 二线 L2-16 → L2-17、L1-18 · 求饶用十牌版

[#1661](https://github.com/oZlUche/packsoudc/pull/1661) `6d9cb6b9d` 中 01S5 趁乱脱身可供接入。01P2 谈判与 01S2 讨个价联用暂不放行，见 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md#ten-ransom)。二线补齐可用版本、演练入口、图形证据与缺口即按 [L2-17](发布/P07-L2-17.md) 先交资格表与非支付组合。两线共用同一份经核的支付结果，不各改一套。

1. [十牌表](../../plans/2026-12-15-faithless-character-cards.md)和[本批设计](发布/P07-财富行动与借包.md#scope)优先。原 1T、L1-04 的 25% 上限和对应双语文案只作旧样本。新版对托盘上原估价最高的一件合法普通物额外抵一半，向下取整，同价取先放的一件，无额外上限。不改商店售价，不找零。
2. 先算实物与谈判，再看主动讨价能否省金。按合并原报价的 40% 向下取整抵扣，实际省金不能超过尚欠额。足额、零次、撤回、支付失败均不扣次数。报价 100，估价 70 抵 105，免补且保留次数。估价 40 抵 60，玩家主动讨价并成交才用 1 次免掉余下 40。
3. [L1-18](发布/P07-L1-18.md) 不等支付补验即可先交侦察、实际取物与概率脱身。支付合流前写明采用的 SHA 与尚缺范围。旧演练、默认关闭的十牌候选与主干实局分开记录。

<a id="p05-ready"></a>
## 2026-12-16 · P05-7 候选通过，P07 两线继续

[本次主线实测与边界](../../reports/testing/2026-12-16-p05-release-p07-choice-and-odds.md) · [独立回归 #1664](https://github.com/oZlUche/packsoudc/pull/1664) · [fix-01 交接](https://github.com/oZlUche/packsoudc/pull/1601#issuecomment-7785660902)

**P05-7** 的 `50e48a7f6` 通过候选阶段验收。冻结 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 的被测代码，文档头 `360af4397`。旧确认不能重复成交。键盘取消返回的 [QA-Transfer-Preview](../qa/未解决区/QA-Transfer-Preview.md#focus-followup) 属局部 P3，另交付，#1666 暂不并入候选。尚未授权合并开发 PR，正式交付前复核主干差异（含 #1657）、必需检查与分支保护。代码变化须由检验线核新版本，主线复核对应路线。待 main 含 P05 且 3、4 第二轮可用，一线在下一交接点优先按 [P06-6](发布/P06-6.md) 接回，2A 只取一次，来源齐备再提测。

<a id="actions-menu"></a>
### 一线 L1-16 · 战前与普通升级

[简报](https://github.com/oZlUche/packsoudc/blob/8cb0dd292a5362316c4de722683a615e32a7e7f1/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-16-actions.md) · [#1655](https://github.com/oZlUche/packsoudc/pull/1655) `8cb0dd292`。免费脱身、再挑战、付次后升级和预览边界可交接。[QA-Action-Menu](../qa/未解决区/QA-Action-Menu.md) 限窄版收纳，[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#escape-13dd) 限异常写入与回放。两项未放行。交清 A2 即接 L1-17。

1. 采用 Wits、Hero cards、Keep One Back，界面与提示一致。
2. 地图保留「已脱身 · 敌人仍在」。对应固定战点已有悬浮窗时可复用这一句，只在该敌仍在且已知时显示。不新增远程情报或入口。
3. `picks_done` 可作本档、本趟内普通升级序号，与本次升级身份绑定。刷新、禁用只更新候选版本，拒绝旧页，重进恢复原选择。六张从首次普通升级起按资格展示，未接效果只能预览。首次实付后的下一次普通升级才可选留一手，普通与角色合计一张。L1-17 先接踩点取值，L1-18 负责效果联动，启用时不得重复结算。

<a id="take-one"></a>
### 二线 L2-15 → 一线 L1-17 · 命中后取一件

[工作记录](https://github.com/oZlUche/packsoudc/blob/7cc5550f6b8b1cf68df9a7cc565dc7d02b5159b6/docs/collaboration/推进/工作中/claude-2/P07-L2-15.md) · [#1653](https://github.com/oZlUche/packsoudc/pull/1653) `9ca6bb39f`。选物流程可接。原序与回执见 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#pool-order)，不据演练放行正式胜利发物。

- **第 1、5 问**　成功必须选一件。待选时开战、离开、再偷均回到原手，存退也恢复原手。整理可弃置，不退次数、不回池。
- **第 2 问**　先把实付、手序、判定和锁定候选一次写成。选物时把所选原实例、移出、原始实格及待整理状态一起写成。各步失败回上个完整状态，原请求重发不重扣、换选不生效。查空沿[前次规则](#pool-empty)。
- **第 3 问**　失手推进同敌手序，当场不再逃离。成功溜走或战败赎回后再遇同一敌人，沿用批次与下一手，仅重置本次遭遇状态。
- **第 4、7 问**　正式局只给合法预告、成功率、结果和命中后的本手选择。取样、余池明细和 `find_seed` 只供演练，选种回放不能证明实际频率。
- **第 6 问**　正常有偷取入口的场合，`hold` 保留灰键，沿用「这一批现在偷不了 / This loot can't be stolen right now」。暗记不泄露内容，不记查空、不扣次，其他合法动作照常。无此玩法的遭遇不显示。

<a id="odds-a1"></a>
### 二线 L2-16 · 脱身概率表

[工作记录](https://github.com/oZlUche/packsoudc/blob/1871ebd1ba1d8b77b36341cbf2f04bcfb16b1c66/docs/collaboration/推进/工作中/claude-2/P07-L2-16.md) · [#1661](https://github.com/oZlUche/packsoudc/pull/1661) `ebf656a23`。A1 表可用，继续 [A2](发布/P07-L2-16.md) 的锁定、恢复、唯一去向和败后支付，再接 L2-17。

1. 章节等级 0、1、≥2 分别用轻装、吃力、超重行，寸步难行也用超重行。关闭负重或上限无效取吃力行。保留数值、实际档名与下一阈值，末档不造下一档，详情列上限。
2. 整理后读 `carry_weight()` 和 `carry_capacity()`，用实际修正后的重量。已入包不再加重。本次已取的原始实格按身份计一次，弃置不减格。
3. 预计只加未拿候选整摞原重一次，不预支容器减重，明确标「约」。整理后刷新，确认才锁定。
4. 只认当前敌人已付且成功的探头，+10 个百分点一次，最高 85%。同敌非战斗重入、读档沿用，不再扣时。换敌不继承，战斗结束清对应记录。暗记与踩点不加脱身率。

<a id="pool-empty"></a>
## 2026-12-16 · 战前行动与原池状态

[#1653 的增量](https://github.com/oZlUche/packsoudc/commit/0359238c646acea43041b8da0083a44d999f2cc4) · [主线定向](../../reports/testing/2026-12-16-p07-escape-and-known-empty.md) · [一线接入卡](发布/P07-L1-17.md)

### [L1-16 A1 #1655](https://github.com/oZlUche/packsoudc/pull/1655) · 继续 A2

`13ddbb775` 的普通战点免费脱身、留点再挑战、其他角色概率逃跑与「留一手」代表路线可交下一步。按[已发任务](发布/P07-L1-16.md)接六张角色牌和行动菜单。未接效果只预览，不能耗掉本次升级。A1 的免费必逃限本次未偷，接入 L1-17 时须以本次遭遇的实际取物状态为准。

[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#escape-13dd) 核实逃跑回执与保存边界，[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md#escape-pick) 核选牌叠层，[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#escape-exit) 沿单核退出。均不阻塞角色牌开发。

### L2-15 → L1-17 · 查空与暂停

二线 `0359238c6` 在演练中把「实际没有合格物」和「玩家已经知道没有」分开。可按[战前页第 3 条](#action-a2)接入。正式界面读 `known_empty`，禁物清单、实际池量与试验历史仅供演练核对。首次查空虽没有拿到东西，也要按[共享账第 3、4 条](#ledger-a1)提交状态。不能把拒绝一律当成无变化，也不能由两个模块各推进一次。查空不触发首次实付或取消免费逃跑。

[后续 `7e16563f1`](https://github.com/oZlUche/packsoudc/commit/7e16563f19a8af5d67d277ce1af2860649aad323) 的 `hold` 用于敌人或批次缺失、混批。确认暂停时保留原结算，不显示「没有可偷的东西」，不记查空历史。正式接入还须由一线校验实际归属。

[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#theft-hand)的同号换手仍由检验线处理。二线交齐本卡记录后接 [L2-16](发布/P07-L2-16.md)。另见 [P05-7 新候选](P05-7.md)，由检验线交独立 B12 后再决定放行。

<a id="pool-a1"></a>
## 2026-12-16 · L2-15 原池八问与 L1-15 战后显示

[二线提问](https://github.com/oZlUche/packsoudc/blob/86cb8df16394b83f772b5a334b67190639da6bef/docs/collaboration/推进/工作中/claude-2/P07-L2-15.md) · [一线交接](https://github.com/oZlUche/packsoudc/blob/eb761929dc3093c454d931a529c3690497b50007/docs/collaboration/推进/工作中/claude-1/P07-L1-16.md) · [主线定向与未测范围](../../reports/testing/2026-12-16-p07-loot-receipt-and-theft-pool.md)

### L2-15 · [#1653](https://github.com/oZlUche/packsoudc/pull/1653) 的原批次和眼力

按[选物设计](发布/P07-财富行动与借包.md#escape)和[原卡](发布/P07-L2-15.md)执行。A1 `d86c49015` 的筛选和抽取已含在 A2 `86cb8df16`。本次在 A2 实跑原池与选物，中英各 40 步，代表路线可供接入。正式局发物和余下字号的图形证据仍需分别核对。下游 [L1-17](发布/P07-L1-17.md) 负责把隔离样例接到真实敌人掉落。

1. **劣化版。** 不进普通战点偷取池。沿用[专属来源](https://github.com/oZlUche/packsoudc/blob/86cb8df16/core/inventory/item_def.gd#L42-L65)，筛选可与唯一品同组，不能改成全局唯一或改变原掉落。
2. **专属件。** 排除随身之物及钉住件、铸牌和特殊道具。原渠道禁止随机生成的物品不因本玩法获得新来源。
3. **保护。** 只接当前普通敌人这一批可转移的实例。锁定、基石以及原流程已保护、占用或另有归属的实例排除。遗失包、委托保管、借件和加工中的实物不得混入。L1-17 传实际实例保护状态，无须遍历仓库或按同名物排除。若批次身份或归属不明，暂停该批确认，保留原结算。
4. **金币和金银。** 胜利金币只从钱包支付点入账，偷取不发币。金银类实物按 bullion 排除，不扩大到所有贵重品。其他贵重品仍须来自合法原批次。
5. **随机。** 用远征种子、稳定敌人身份、原批次、用途和同敌手序派生。抽候选与命中分流，不消耗战斗随机数。重入的新遭遇号、当前时间和抽几件都不能改变第一候选。预告不得额外生成一批。
6. **堆叠。** 一摞按一个实例计权，一次整摞拿走。数量和总重量保留，原始占格按这一摞实际形状记一次。拆合、弃置不恢复原池，不退次数。
7. **预告。** 有暗记且敌情允许时，第一手实际判定前可反复看同一首件的占格档。只分单格、2～3 格、4 格及以上。空池与隐藏同文案。取消、未付和写失败不消耗预告。首手判定提交后不再给下一件提示。眼力选第二件，第一件仍留池。
8. **顺序。** 可按原批次稳定实例编号升序建抽取表，选择时等概率不放回。编号用于区分同名物，不是优先级。不要为预览重新分配编号、改变原掉落顺序或用合格子集覆盖完整战利品。胜利只从原批次扣去已选中的实例，其他物按原去向结算。

沿用 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#theft-hand) 处理重复请求，限同号换手的回执和相关接入。二线可继续交原始格数给 [L2-16](发布/P07-L2-16.md)。

### L1-15 → L1-16 · [#1648](https://github.com/oZlUche/packsoudc/pull/1648) 与 [#1655](https://github.com/oZlUche/packsoudc/pull/1655)

[战后展示](https://github.com/oZlUche/packsoudc/blob/946767ff8b9695a0c57b49cbc1f16b810b88e855/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-15-row.md)按新认领页指明的 `36ba07fd2` 核验。搜刮与无搜刮战果页只展示同一笔实收，重开只显示余额。中英大字号样例符合这一规则。[QA-Battle-Receipt](../qa/未解决区/QA-Battle-Receipt.md#receipt-a2) 跟进跨场晚到匹配和显示补验，[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md#receipt-spawn)核出生点提示，不影响一线战前开发。

一线所需输入已有独立提交。[L2-13 `cc1de5f5b`](https://github.com/oZlUche/packsoudc/commit/cc1de5f5b02830a2a050c36e017c3c1238c81c42) 给动作与去向。[L2-14 `c5d618bd2`](https://github.com/oZlUche/packsoudc/commit/c5d618bd23bb28e5233a3d259f4e4707ce38c00b) 给次数账，[后续 `086f5c2b3`](https://github.com/oZlUche/packsoudc/commit/086f5c2b3c728a24647d967ec06187b26e1cd9a4) 给普通升级和快照。按[战前八问](#action-a2)与[升级八问](#ledger-a2)接正式入口，无须等待演练分支并入 main。先接固定战点逃跑、共享余量和留一手，真实偷取结算留 L1-17。

<a id="ledger-a2"></a>
## 2026-12-16 · L2-14 A2 普通升级八问与 L1-16 接入

[二线八问](https://github.com/oZlUche/packsoudc/blob/7d991022c27eaa10cc0e93e0fcca3179af94c532/docs/collaboration/推进/工作中/claude-2/P07-L2-14.md) · [角色牌设计](发布/P07-财富行动与借包.md#dodge) · [一线接入卡](发布/P07-L1-16.md)

[#1647](https://github.com/oZlUche/packsoudc/pull/1647) 的 `7d991022c` 只补记录和证据，代码仍为 `086f5c2b3`。沿用[主线定向](../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)，本轮只核对设计与一线基线。A1 依[上次八问](#ledger-a1)。二线继续 [L2-15](https://github.com/oZlUche/packsoudc/pull/1653)，不用退回重做演练。

1. **牌名。** 沿用[上次决定](#ledger-a1)。字库补齐前演练用「游走」「乘机」，补齐后按原 ID 显示「鼠窜」「伺机」。份数与历史不拆成两张牌。
2. **一升一选。** 安德烈乌斯普通升级先给 [LevelModule 实际抽出的牌](https://github.com/oZlUche/packsoudc/blob/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd/core/run/modules/level_module.gd#L374-L397)，另列可展开的角色牌。两组共选一张。[数量随配置](https://github.com/oZlUche/packsoudc/blob/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd/core/run/modules/level_module.gd#L338-L343)，三张只是常规样例，角色牌不挤占抽牌位置。质变、初种、甄选、改信重选等专属选择不插角色牌。效果还没接通的牌只预览，不消耗升级。
3. **谁发效果。** 通用牌由 [LevelModule](https://github.com/oZlUche/packsoudc/blob/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd/core/run/modules/level_module.gd#L400-L426) 按现有流程生效，次数账记录升级身份和选择结果。选角色牌只结算本次升级并增加对应份数或余量，不再发通用牌。两边同一次保存，未成功不得单边结算。重发只读原回执，换牌不算原请求。
4. **开出与确认。** 重进恢复该次清单和已选状态，不能重抽。原有[刷新、禁用](https://github.com/oZlUche/packsoudc/blob/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd/core/run/modules/level_module.gd#L442-L471)仅按旧规则改变原抽牌区，保存更新后的候选，沿用本次升级身份，旧页失效。确认时复核仍属当前清单且合法。若轻步已满 8 层，说明原因，保留本次机会改选，不重发整组，也不补入开出时尚无资格的留一手。
5. **旧档。** 没有次数账的旧档沿用剩余次数，范围 0～3，上限 3，角色牌从零起。不能从余量倒推实付历史。旧档剩 1 即 1/3，首次实际扣次之后新开的普通升级才提供留一手。有完整记录的档照原记录恢复，不把已提升的上限压回 3。
6. **跳过。** 不扣「随机应变」，但仍受[原升级跳过额度](https://github.com/oZlUche/packsoudc/blob/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd/core/run/modules/level_module.gd#L428-L440)限制。原系统允许并成功跳过才结束本次选择、记一次跳过。没有额度就保留原页。跳过无补偿、不可重领，下一次普通升级照常判定。关闭或读档不算跳过。
7. **轻步底数。** L1-16 传入本角色下一战可确定的开场基础层数，含固有 1 层及其他已生效的开场来源，不含轻步本身或上一战残层。L2-14 只用输入与现有轻步份数计算，L1-18 开战沿用同一规则。基础 2 加已有 6 份即满 8，应隐藏。其他角色不因此获得固有层。
8. **换图与改信。** 同趟保留余量、上限、牌份数、首次实付与原升级记录。任意信仰均可选这些角色牌。改信依原规则处理神牌，不能重发角色升级。新远征才重置。

[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md) 仅限制查空写失败和同号改选返回值的接入。[QA-Battle-Receipt](../qa/未解决区/QA-Battle-Receipt.md) 仅限制跨场晚到回执的匹配。两项沿用[检验线记录](https://github.com/oZlUche/packsoudc/pull/1652)，不影响普通升级与掉落选物并行。

<a id="action-a2"></a>
## 2026-12-16 · 接敌、共享次数与敌盘的交接决定

[主线定向与引用范围](../../reports/testing/2026-12-16-p07-encounter-ledger-board.md) · [本批设计](发布/P07-财富行动与借包.md#escape) · [前次九问](#action-a1)

### L2-13 · [#1642 A2 八问](https://github.com/oZlUche/packsoudc/blob/164e27536b80ff113dccee49c266b95c2e668641/docs/collaboration/推进/工作中/claude-2/P07-L2-13.md)

`cc1de5f5b` 的隔离选择与整理返回可交 L1-16。正式地图、支付和抽取仍由各接入卡负责。

1. 逃跑成功关闭战前页，人留原点。存退不弹回。主动再次挑战或离点再入才新建遭遇，经过时仍要停步。样例一步扣 1，正式由 L1-16 按实际路费结算。
2. 样例允许按固定种子从剩余物均匀抽一件，不能据此定正式掉率。L2-15 负责正式抽取样例、眼力与暗记一致性。
3. 未请求时未知与有货同样显示。确认查空或实际拿完最后一件后，允许灰显并说明已无合格物。选物未完成前不预告剩余件数，敌人换实例不继承。
4. 绑定存档、远征、地图、敌人、遭遇号、原阶段版本、动作及玩家选择，偷取另带同敌手序。请求号用于查首次回执。同遭遇内原样重发，即使当前页已前进也只回首次结果，读档同理，不能重扣、重掷或重启战斗。换动作、目标、点数或手序不得复用。新请求须验当前页，跨遭遇一律过期。演练注入的随机结果不属于玩家选择。
5. 探头按[侦察规则](发布/P07-财富行动与借包.md#insight)在已知合格敌人的相邻处、对敌首次行动前选付一次。战前页只有能安全扣时且共用记录才保留。单纯免费逃离不算动手，未付未动手再遇仍可用。已偷或已付都不能补买。
6. 扣时后低于已知出口最短路就提示风险，不替玩家禁止。未知路线写未知，照常执行倒计时到期和猎手判定。
7. 偷到后整理回页、尚未开战或离开，允许丢弃。按实重重算档位与预计脱身率，已偷标记、原始累计格数、次数和敌方失物不回退。确认后锁定。
8. 数值和档位都保留。示例用「负重 55 · 轻装（58 起吃力）」，详情给基准 48。阈值读章节规则，窄屏先留当前数值和档位，避免把基准写成无法超过的硬上限。

<a id="ledger-a1"></a>
### L2-14 · [#1647 A1 八问](https://github.com/oZlUche/packsoudc/blob/bc0caef1edc1b33292aeb3d52b66a06ef974e1f8/docs/collaboration/推进/工作中/claude-2/P07-L2-14.md)

`c5d618bd2` 的基础次数与休息演练可供 L1-16 对照。[A2 普通升级与历史窗](发布/P07-L2-14.md) `086f5c2b3` 可交次数和份数快照。补齐本卡记录后接 L2-15，不等返修。

1. 存档内用远征、地图实例、节点实例、休息事件做唯一编号。只可休息一次的节点用固定事件名即可。读档、重复回调不能换号，同编号节点在新地图或新远征不能撞号。
2. 完成休息即记录，最多补 1 到当前上限。满额照记，以后花掉也不追补。取消或写失败不消耗休息。
3. 查空不付、不计手、不掷。首次发现也要保存已知无货、历史与推进一次的版本。允许不缓存此次拒绝结果，重发旧页报过期，不再次写历史。
4. 以状态有没有变化决定是否要写。落盘成功再切换，失败保留完整旧态，包括页、随机进度、选择和请求记录。原条件未变可同号重试，不能借重试换结果。接入遵循上节第 4 条。
5. 讨价只在成交时付 1，与成交一起提交。零余量禁讨价，保留普通求饶。取消、未成交不付，不允许欠次。
6. 落败进入求饶。只要同一敌人还在，就保留已失物与手序，再遇接着算。打赢清掉，换敌、地图结束也不继承。正式战斗结束照常清侦察。未开战的成功逃离保留侦察。
7. 首次实付记普通升级已开启的次数，从下一次新开的普通升级起给「留一手」。已开未选不补，跳过保留后续资格，每次只选一张。
8. 遭遇号与阶段版本均在本趟递增，换敌、换图、读档不回绕。手序跟敌人，升级跟升级事件，各自单独记录。恢复旧快照按其保存的进度续跑，先丢弃被替换页面的待发操作。

样例暂用「游走」对应鼠窜、「乘机」对应伺机，沿用同一牌 ID，补字后恢复设计名。见[选牌字形](../qa/未解决区/QA-Faithless-Choice.md)。

[QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md) 仅限相关状态提交及重复回复接入。[QA-Action-Feint](../qa/未解决区/QA-Action-Feint.md) 的焦点由检验线继续。

<a id="board-a2"></a>
### L1-14 · [#1640 展开简报](https://github.com/oZlUche/packsoudc/blob/77c255f0d0eeaf833e0f1560827997256c9f7ea9/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-14-board.md)

`098dcef60` 的外框与侧栏分流可交下游。**完整公开装备清单**时可展示该公开快照的摆放位置和形状。只知敌名、部分装备、只有行动提示或情报失效时不拼完整盘，正文和侧栏同步收起。不可补出隐藏属性、掉落池或偷取候选。L1-18 若有分层披露，按同一公开范围取值。

保留钉住位置。挂盘放不下、挡目标或格子过小时走侧栏。仅当文字本身越界时在本地做最小调整，不改变所有共用浮窗的行为。范围见 [QA-Enemy-Wealth-Refresh](../qa/未解决区/QA-Enemy-Wealth-Refresh.md#pin-a2) 和 [QA-Enemy-Preview-UID](../qa/未解决区/QA-Enemy-Preview-UID.md)。继续 L1-15 战后实收。

### [L1-15 #1648](https://github.com/oZlUche/packsoudc/pull/1648) · A1

`1f0f8e8aa` 可交同步支付的实收读数。继续 A2 搜刮与战果页。余额跟钱包，单场金额取原结算身份的实收，界面不再发奖。尚未结算与明确零额分开。跨场晚到边界见 [QA-Battle-Receipt](../qa/未解决区/QA-Battle-Receipt.md)，不暂停正常布局。

<a id="craft-b9"></a>
### P05-7 · 同价连续制作

[#1601](https://github.com/oZlUche/packsoudc/pull/1601) `a6bc6caf0` 的 B9 未通过。旧确认不得成交，重新报价并主动确认可同价再做。只暂缓 P05-7 放行，fix-01 在 [QA-Process-Coverage](../qa/未解决区/QA-Process-Coverage.md#b9-decision) 接续，[QA-Transfer-Preview](../qa/未解决区/QA-Transfer-Preview.md#preview-choice) 采用 A，限英文大号等空间不足的预览，保留原字号和全部内容，允许上滚。两项合成一个新候选交检验线，P07 两线照常开发。

<a id="action-a1"></a>
## 2026-12-16 · 战前行动九问与钉住敌盘

[主线定向报告](../../reports/testing/2026-12-16-action-choice-and-pinned-board.md) · [本批逃跑规则](发布/P07-财富行动与借包.md#escape) · [十牌版闪避](发布/P07-财富行动与借包.md#dodge)

### [L2-13 #1642](https://github.com/oZlUche/packsoudc/pull/1642) · [答二线九问](https://github.com/oZlUche/packsoudc/blob/4b3392dfdfd78ad6f35a704130c41f0fe223268e/docs/collaboration/推进/工作中/claude-2/P07-L2-13.md)

`9971cfb75` 的基础动作、费用及去向可供 [L1-16](发布/P07-L1-16.md) 接口对照。继续 A2 行动选择和存退演练，交完接 [L2-14](发布/P07-L2-14.md)。表中概率是候选预计值，尚未扣实局次数或接地图。

1. **不能开战**。偷取要有合法的失手去向，即使本手预计 100% 也先核开战资格。不能开战则禁偷取、概率逃跑、趁乱脱身及所有开战动作，给出原阻塞原因，不付费不掷。免费必逃和有余量的保证溜走仍可用。
2. **偷取范围**。安德烈乌斯只在普通固定战点可请求。精英、核心、强制剧情可灰显并说明遭遇限制，不能暗示具体掉落。搜索、伏击、猎手不列。未知池与有货同样显示，确认无合法物不掷不扣。
3. **01S4 佯退**。按有没有正常战前选择判断。普通与精英固定战点可选，核心有正常备战页也可选，不能借此离开。剧情强制直接开战不插入选择。搜索、伏击、猎手沿旧流程，不在本卡新增按钮。偷后迎战含偷取失手可选，概率逃跑或趁乱脱身失败直接开战，不再二选。与实际偷袭互斥，不耗次数。带牌入口范围留 [QA-Action-Feint](../qa/未解决区/QA-Action-Feint.md)，不影响其他动作。
4. **普通逃跑概率**。章节基础与当前修正按比例相加，乘 100 后四舍五入一次，限制在 0～95。显示和判定共用这个整数，0～99 取样严格小于它才成功。安德烈乌斯必逃、溜走走保证结果，不套上限。
5. **01S5 趁乱脱身**。允许持牌者在普通固定战点初到看到灰项「这次还没偷到东西」，不提前报虚拟格数或成功率。确实偷到、整理回页才显示锁定前的当前预计率。与溜走分列，余量为零也可试一次，丢弃不恢复免费逃跑。演练可用标准负重表，联调读章节实际档位。
6. **用词**。行动按钮沿用「偷取」，与「偷袭」分开。01S4 牌名仍为「佯退」，暂用「假退迎战」，补字后按钮用「佯退迎战」。原[字形单](../qa/未解决区/QA-Faithless-Choice.md)继续处理，编号不变，不因「窃」另开字体任务。
7. **原偷袭**。核心、剧情、猎手均只按原技能资格与原入口判定，不能逃不等于不能偷袭。已成功偷取、失手或结束后不再提供本场偷袭。没有旧战前入口的遭遇不新造页面。
8. **手序**。选物与整理期间锁战前页全部动作，保留当前子页操作。偷取失手后可整理，返回仍只能正常开战或佯退迎战。概率脱身失败直接进入战斗，不复用这个可整理状态。一次确认只提交一次，旧回复不跨遭遇生效。
9. **隐藏敌情**。仅在生命公开时显示预计剩余值，基础样例 200 → 140。未公开只写已知技能效果，基础可写「敌人开战先失去三成生命」。修正后按实际已公开效果描述。文案、提示、焦点和无障碍信息均不得反推隐藏生命。

<a id="pin-a2"></a>
### [L1-14 #1640](https://github.com/oZlUche/packsoudc/pull/1640) · [答一线简报](https://github.com/oZlUche/packsoudc/blob/6eeac393f08613d6bfef9c50f1d15e2d88242f1d/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-14-wealth.md)

- **悬停与展开**。候选沿用[身家用词](#wealth-a1)。普通悬停优先显示基础额、确定时的预计到手，留出行动代价的位置。无需增加新入口，钉住即展开，手柄聚焦也直接给三步明细。当前共用文本可作过渡，不要求玩家先钉住才看到预计值。节点浮窗关闭或棋盘信息未公开时不展开敌盘。
- **A2 `00ae9b70b`**。接收钉住后内嵌、超宽转侧栏和撤下的候选交互，未放行整窗只读和所有显示边界。 [预览编号](../qa/未解决区/QA-Enemy-Preview-UID.md#pin-a2)、[刷新和展开权限](../qa/未解决区/QA-Enemy-Wealth-Refresh.md#pin-a2)按原单处理。交完记录接 [L1-15](发布/P07-L1-15.md)，不等局部复测。开发侧 A1 自测与全量结果不替代独立放行，全量自报 67136 项、进程退出 1。

<a id="wealth-a1"></a>
## 2026-12-16 · 战点金币预览与鉴宝师鉴定

**[P07-L1-14 #1640](https://github.com/oZlUche/packsoudc/pull/1640) · `f9ba0e0e2`**。[独立定向报告](../../reports/testing/2026-12-16-enemy-wealth-a1.md)。接收纯收益查询、已知零值和情报隐藏。L1-15、16 可取 [P07EnemyWealth](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/core/run/p07/p07_enemy_wealth.gd) 与[规则用例](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tests/run/test_p07_enemy_wealth.gd)作预估对照。实际入账读交易，求饶按基础。继续 A2，不等以下局部核实。候选默认关闭，尚未签收整窗或正式接入。

- [答 fix-01](https://github.com/oZlUche/packsoudc/pull/1640#issuecomment-7779404018)选 **B，预览单独分配临时编号**。看情报不应改变下一件真实物品的身份。预览盘内编号唯一、顺序稳定，禁止回拨正式计数器，真实战斗和掉落规则不动。影响整窗只读签收，交 [QA-Enemy-Preview-UID](../qa/未解决区/QA-Enemy-Preview-UID.md)。原修复线仍优先 P05。
- **显示**。候选允许「敌人身家」与「Foe's wealth」，正式中文用「敌人财富」，字集并入 [QA-Character-Glyphs](../qa/未解决区/QA-Character-Glyphs.md#wealth-a1)。基础额常显于公开且有效的敌情，有确定修正加预计到手，展开或聚焦列三步金额，取整后相同也能查明细。条件未定只给基础，清敌或隐藏撤下。变化后的显示留 [QA-Enemy-Wealth-Refresh](../qa/未解决区/QA-Enemy-Wealth-Refresh.md)，退出样本归 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#wealth-a1)。

<a id="appraiser-a2"></a>
### [P07-L2-12 #1637](https://github.com/oZlUche/packsoudc/pull/1637) · [鉴定九问](https://github.com/oZlUche/packsoudc/blob/0b4a9954082c2cda47ac976dbebc25eded803a26/docs/collaboration/推进/工作中/claude-2/P07-L2-12.md)

[角色数值表](../../plans/2026-12-15-character-values.md)、[专属牌 08](../../plans/2026-12-15-faithless-character-cards.md)与[预查裁定](#appraiser-a1)共同适用。沿用 [`64500848d` 与 `2cb10e186` 独立核验](../../reports/testing/2026-12-16-pantheon-more-appraiser.md)。`0b4a99540` 追加记录和证据。开发侧快速档报 62454 项断言通过，但进程退出 1，独占窗口与 bake 警告由开发侧归为基线，不作独立全量通过证明。演练完成后直接接 [L2-13](发布/P07-L2-13.md)。

1. **鉴定资格**。限本趟搜索自然生成、仍持有、未加工、皮箱可容纳的合格装备。至少有一个可替换的非固定随机槽，沿用来源和加工限制。无需先花预查次数。带入、购买和赠送排除。
2. **选槽**。由玩家点一个合法随机槽。名称含「固定」的数值词条与不可替换的固定槽分开判断，以槽位约束为准。
3. **原权重**。先排除原条、重复、互斥和超限项，再用现有类别权重在有候选的类别间分配，类内均分。无合法替代不扣次数。
4. **定向与并排**。08S1 与 08S2 可同用。指定类原权重翻倍后，同一槽按调整后的候选权重不放回抽两条。少于两条禁并排，不能静默扣次改抽一条。
5. **另看一件**。首轮用了定向、并排也可在拒绝后用 08S3。放弃全部初选，换另一合法实例，玩家选槽，按原权重抽一条。不得回选、再叠特殊牌或再换。没有目标可直接结束。
6. **待定**。揭晓前取消免费，揭晓即用掉本趟一次。明确选择采用或留原条前暂停换章、预查、开战等推进动作。关窗或存退不替玩家作决定，恢复待定，另看机会也只结算一次。
7. **重放**。允许按本趟、稳定实例、槽位和轮次派生独立随机流。相同输入重放一致，读回已揭晓记录直接复用。不同输入允许抽到同一结果，不为制造差异重抽。预查不锁定鉴定。
8. **历史**。采用记一次刷新，原件身份和既有历史保留，08P3 立即失效。留原条不记加工。正式服务无法持久记录时只开放预查，演练不写回实物。
9. **皮箱**。演练可固定镜在箱中，按 3×2 中镜占一格、其余位置可合法旋转放入判定。正式接入必须核实际格位，不能只数面积。镜可移动，离箱暂停皮箱鉴定，放回不补次数，不能借移镜清掉待定。镜离箱、真实装箱与加工持久化留正式接入验证，不要求本卡补做实局。

<a id="groups-more"></a>
## 2026-12-16 · 万神院十项演练与鉴宝师预查

[独立定向报告](../../reports/testing/2026-12-16-pantheon-more-appraiser.md)。只接收以下已测核心，不放行阶段或正式角色。两个候选继续默认关闭。

- **[L1-13 #1630](https://github.com/oZlUche/packsoudc/pull/1630) · `371016350`**。十个入口、跨组连试、退出后同种子出发可交接。目录回退、可见焦点、按键与定稿文案留 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#groups-more)，英文术语留 [QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md#groups-more)。一线已在 [#1640](https://github.com/oZlUche/packsoudc/pull/1640) [认领 L1-14](https://github.com/oZlUche/packsoudc/blob/1794c93a376d203a283708f00378e43de7d5d352/docs/collaboration/推进/工作中/claude-1/P07-L1-14.md)，`1794c93a3` 无可测实现，继续敌情预览。
- **[L2-12 #1637](https://github.com/oZlUche/packsoudc/pull/1637) · `9fe902d49`、`64500848d`、`2cb10e186`**。接收预查样本、唯一鉴定、读回与操作窗。二线补齐记录后直接接 [L2-13](发布/P07-L2-13.md)，先交固定战点逃跑与行动选择，不等阶段报告。候选表内的八个 ID 不代表正式地图与 P05 已接通。
- **[#1639](https://github.com/oZlUche/packsoudc/pull/1639)** 更新了[布鲁图斯讨论稿](../../plans/2026-12-16-brutus.md)与[马库斯牌面](../../plans/2026-12-16-marcus.md)。布鲁图斯仍按 22 格借包，三路提案不覆盖旧演练。马库斯续单仍只接固有协防，后续牌不进本轮，不恢复旧版主动入口。

### [L1-13 A2 简报](https://github.com/oZlUche/packsoudc/blob/9cf3fe756b56c9e949355cea5f6d5303af893f0f/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-13-more.md)的两项决定

**合流后按当前档真实资格显示。** 本分支新增五项仍标「仅演练」。L1-06 合流时，压怒、接枝和让手各自接通且当前档能从正式入口出发才显示「可出征」。查询与出征共用同一资格，重开和换档重读。缺接线、关闭对应候选或不满足资格都不提前亮。发现、选用和可出征分别判断，演练不写入。占星师、拾荒者沿用「角色演练」和「仅演练」，保留当前名字。合流核同一档开关前后、两档不同资格和演练返回，不要求两线停工等合流。

**新增五行**沿用[原五行](#groups-a1)结构，玩法行讲效果，选择行讲动作。沿用已有 ID。占星师只有出现多个结果时才提示择一。

| ID | 玩法 | 要选 | English summary | You choose |
|---|---|---|---|---|
| brute | 压怒可留一半怒气稍后释放 | 现在用，还是留一半 | Hold the Rage saves half your rage for later | Use it now or save half |
| nature | 接枝可将治疗产生的一半新生转给对手 | 全部自留，还是转一半 | Graft can transfer half the Rebirth from healing to your foe | Keep it all or transfer half |
| skill | 让手改变同时就绪的两件武器的出手顺序 | 谁先出手，谁等一等 | Give Way changes the order of two weapons ready at once | Which weapon acts first and which waits |
| star | 改星可改变地图节点类型 | 改哪个点，多项结果时留哪项 | Change the type of a map node | Which node to change and, if offered a choice, which result to keep |
| scavenger | 回头捡可以重访旧地找东西 | 走哪条路，整批留、换包还是拆件 | Revisit an old spot to search again | Which route to take and whether to keep, swap or split the find |

<a id="appraiser-a1"></a>
### [P07-L2-12 鉴宝师九问](https://github.com/oZlUche/packsoudc/blob/b47f09b9be96f445c4d7e2aa457c2dc9a0d60387/docs/collaboration/推进/工作中/claude-2/P07-L2-12.md)

按[角色数值表](../../plans/2026-12-15-character-values.md)、[专属牌](../../plans/2026-12-15-faithless-character-cards.md)和[演练卡](发布/P07-L2-12.md)裁定。预查解决「这件值得鉴定吗」，鉴定才揭晓候选。以下只约束本次演练。

1. **同件再看**。按本趟实例和槽位留档。全是已看槽时只回看，跨章仍免费，不触发 08S4 或 08P4。含新槽才扣一次，双样可同件一新一旧，不能跨件。无合法候选、取消和重复回调都不扣。
2. **玩家选槽**。随机指槽的词条性质。默认玩家指定一个合法随机槽，08P2 最多同时指定两个不同合法槽。固定槽不可选。预查不抽取、不锁定后续鉴定结果。
3. **行家按章去重**。本章同件的第二个新槽会耗预查次数，但不再降遇敌率。换章清零，查这件此前没看过的槽可在新章记一次。只影响后续普通搜索，每件减 1 个百分点，上限 3，最低 0。
4. **看底价**。允许显示按该件本体折算的增量范围，标明属性和单位。18 的 5% 折算为 0.9，不先按战斗整数舍入。只在所选槽、所选类别的合法候选里求上下限，不混算装备区临时加成，不显示抽中项。
5. **加工和预查分开**。加工样本须明示只记录加工历史。加工后仍可查剩余合法槽，失去 08P3 和皮箱鉴定资格。采用新条记一次刷新，保留原条不记刷新，已揭晓都消耗本趟鉴定。正式加工服务未接，禁止写回实物。
6. **新发现**。本卡只认本趟搜索自然生成、仍持有的合格实例。仓库带入、商店购买、赠送均不算。拾回同件沿用记录，同名异件各自计算。资格只用于演练，不另设售价。
7. **专看一类**。按本趟地图实际可产出的合格物及合法随机词条类别给选择，不按当前背包或预先抽出的掉落决定。全白无随机槽或无合法类别时隐藏。选定后整趟固定，仅预查且装备中实际启用的该类随机词条生效。
8. **开场盾**。沿用格挡、护甲后的临时盾，每件最多一次，每件 3、最多 12，每战重建。无剩余生命伤害时不消耗，战后不带走。
9. **普通装备**指第 6 条中能正常装备和加工的常规物品，无特定稀有度限制。08P3 还要求已预查、实际装备且取得后没有词条加工，每件加 2% 武器直接伤害，最多四件。卸下立即失效，换上同名未查件不继承。

<a id="groups-a1"></a>
## 2026-12-16 · 万神院分组 A1 与园丁 A2 反馈

- [P07-L1-13 #1630](https://github.com/oZlUche/packsoudc/pull/1630) · `1d0d9738c`。[独立核验](../../reports/testing/2026-12-16-pantheon-groups.md)接收原五项分组、子窗返回与失效回退。选中态和退出样本归 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md#groups-a1)。继续 [A2](发布/P07-L1-13.md)，不等界面修复。尚未放行扩展目录或正式出征。
- [P07-L2-12 #1637](https://github.com/oZlUche/packsoudc/pull/1637) · `908b17014` 是[认领记录](https://github.com/oZlUche/packsoudc/blob/908b17014ef3bf254d762cf40908c2008b8094d7/docs/collaboration/推进/工作中/claude-2/P07-L2-12.md)，未验鉴宝师。先交同名异件预查、同件两槽只扣一次及合法范围，不接正式加工。

### [L1-13 简报](https://github.com/oZlUche/packsoudc/blob/6f6c87c72212686cba8e2f393043d313256cb813/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-13-groups.md)的选项文案

保留「要选」与 “You choose” 两个提示，状态仍单列。原五行按下表定稿，A2 新增行同样写玩家能决定的动作，不承诺奖励或解锁。

| 行 | 中文 | English |
|---|---|---|
| earth | 哪面盾放上支柱，背包怎么摆 | Which shield to put on the pillar and how to pack the bag |
| hunt | 第一档拆完后，第二档拆哪项能力 | Which enemy ability to dismantle in the second stage |
| sun | 白天让出的份额，夜里由哪把武器取回 | Which weapon reclaims the daytime share at night |
| faithless | 选哪张专属牌，求饶天平放什么 | Which character card to take and what to put on the ransom scale |
| opener | 绕路还是抢攻，真打还是假退 | Whether to detour or rush, then strike or feign retreat |

<a id="garden-a2"></a>
### [P07-L2-11 园丁 A2 六问](https://github.com/oZlUche/packsoudc/blob/81592b7c5f312d270cc5343ca666d39bada8afbe/docs/collaboration/推进/工作中/claude-2/P07-L2-11.md)

沿用[八问](#garden-rules)和[上轮实测](#yield-garden)。记录 `81592b7c5` 未换代码，本轮只核对 `e00fab63e` 与规则。开发侧快速档退出 1，不能当作独立全量通过。

1. **移栽**按本章普通点亲搜顺序锁前两种可种物。无信角色本章未拿牌也记，后拿牌只追认还在手的合格实物。离手不让第三种补名额，同件重拾恢复，不补发过去收益。
2. **收种**只交本章自然点亲搜、仍在手的一件，下一章仍带才计。上章传来的同件不能连传，本章新搜到的同种异件可以。
3. **借土**在普通商店成交后、下一操作前，从本单可种物中指定一件。只认最后一次确认，取消或无效选择保留原目标。替换只撤旧件的借土资格，保留物品与其他独立资格。
4. **嫁接**确认时消耗本次自然搜索刚取得的一件可种物，指定此前已带的另一种可种实物。消耗件不落地、不入仓、无补偿，不作进食。预览列旧目标，确认才替换，取消不扣，重复回调不再扣。只保留一个本章目标，不改来源和价格。
5. **熬汤限当前四种**。按自然、留籽、移栽、收种、借土、嫁接排序，同来源按先到，合并同种。扣料前两件须是入囊的不同种实物，单有留籽记录不够。第五种等递补后才可选，扣后再算护盾和混种。简报写「暂不限」，但[现有判定](https://github.com/oZlUche/packsoudc/blob/e00fab63ebc3d6996a8fdc016871807473bd775c/core/run/faith/p07_gardener_seed.gd#L318-L333)已核两件是否入囊，保留该限制。
6. **尝鲜**同时看原始亲采资格和吃前该件是否入囊。自然亲采经收种带到下章，仍合格且可生吃时按吃的那章算。普通点仍须满足本章移栽。借土和嫁接只给入囊资格，不能赋予亲采身份。仍是持牌后每章每种首次生吃 3 基础经验，最多四种。边界核对交 [QA-Gardener-Eligibility](../qa/未解决区/QA-Gardener-Eligibility.md)，不召回二线。

<a id="yield-garden"></a>
## 2026-12-16 · 技巧让手实战与园丁采集

[核验报告及未覆盖项](../../reports/testing/2026-12-16-yield-live-gardener-seed.md)。接收已核的核心路线。候选继续默认关闭，按序开发，未做阶段放行。

- **[L1-12 #1618](https://github.com/oZlUche/packsoudc/pull/1618) · `03c23fe82`。** 实际同刻与受控让手、支付和发现可交接，未证明自然触发频率。答[实战简报](https://github.com/oZlUche/packsoudc/blob/9ab5ec7027fb40dcb91a21d2950d694de1597d10/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-12-yield-live.md)，战记同名时应区分格位。显示问题归 [QA-Skill-Log](../qa/未解决区/QA-Skill-Log.md#yield-live)，不挡 [#1630](https://github.com/oZlUche/packsoudc/pull/1630) 万神院分组与返回。
- **[L2-11 #1626](https://github.com/oZlUche/packsoudc/pull/1626) · `acac51446`、`f9e094472`、`e00fab63e`。** 采集、留籽、跨章和操作窗按下列口径交接。正式名称见 [QA-Character-Glyphs](../qa/未解决区/QA-Character-Glyphs.md)。补齐工作记录后直接接 [L2-12 鉴宝师](发布/P07-L2-12.md)。
- **[P05-7 #1601](https://github.com/oZlUche/packsoudc/pull/1601) · `a6bc6caf0`。** `97235f879` 补自测记录，未换代码。仍由检验线提交同版独立 B12，P06-6 条件不变。

<a id="garden-rules"></a>
### [L2-11 园丁八问](https://github.com/oZlUche/packsoudc/blob/86fdd8b976541d894f4a748c1c61df998740c9d4/docs/collaboration/推进/工作中/claude-2/P07-L2-11.md) · A1 `acac51446`

1. 按搜索点实际启用的采集规则判来源。林地规则内的普通池分支仍属本次自然搜索，否则演练中多数可种作物无法通过自然点入囊。仍需可种植、本章亲搜、在手，普通地图上的同名物不自动获得资格。
2. 移栽只认没有专门资源种类的普通搜索点。矿脉、遗骸和符文堆排除。每章按首次搜得顺序记前两种，离手后不另补第三种，同件捡回不重复记。
3. 正常料理必须由已有合法操作确认并实际扣掉合格食材。未开放的蔬菜下锅只是演练样本，不新增菜谱或把所有可种物改成可食。当前真实操作按能生吃的水果及本卡熬汤分别验证。
4. 熬汤算料理。提交前检查两件不同种的有效实物，确认后扣料并按留籽剩余额度记种，再取开战快照。汤实际回复生命可触发混种一次，额外回复不递归。下锅不发尝鲜经验。
5. 熬汤选材看扣料前的在手实物，留籽的空记录不能代替食材。混种看扣料后百草囊有效种类，含留籽等牌贡献，去重封顶四种。两件都吃完仍可留下两种，不能再用这两条记录熬第二锅。
6. 尝鲜认亲自搜索且吃前该实物确实计入的首次生吃。普通点通过移栽计入才算，购买、赠送、同名替代不算。每章每种 3 基础经验，最多四种，不追补。
7. 沿用格挡、护甲之后的临时盾，只吸收本会扣生命的部分，每战重建、战后清零。
8. 正式文案跟[角色表](../../plans/2026-12-15-faithless-character-cards.md)，用「园丁、移栽、借土、嫁接」。当前隔离演练可用「花匠、移苗、借地、接枝」过渡，以 06P3、06S3、06S4 对照。正式接入前统一补字，不把园丁嫁接和自然神接枝共用一条记录。

<a id="marcus-guard"></a>
### 马库斯协防

按 [#1631](https://github.com/oZlUche/packsoudc/pull/1631) 和 [#1633](https://github.com/oZlUche/packsoudc/pull/1633) 更新此前的全局提案。当前只下发[马库斯固有协防](../../plans/2026-12-16-marcus.md)，主盾全额、副盾各 40%，与独立来源取高。其他角色、敌方双盾维持原判定。二线 [L2-19](发布/P07-L2-19.md) 交纯计算和演练，一线 [L1-20](发布/P07-L1-20.md) 接实际受击、预览与回放。保留旧 L2-09 的隔离范围。守纪、传递、晋阶留勋与次生专属另排，按 [#1636](https://github.com/oZlUche/packsoudc/pull/1636)，「论功行赏」晚选逐胜补发已定。取得时只记本趟已跨阶位，以后每胜按银、金、鎏金、桂冠顺序补最早一笔，取当战授勋件。金阶晚选后两胜分别补 7.5% 和 10%，满阶也可补。败、逃、重进不推进，随趟保存，离场清空。同场晋阶与无目标处理仍待定。本批只把四盾方阵作为协防对照，不接授勋和接力。

<a id="brutus-a2"></a>
## 2026-12-16 · 布鲁图斯 A2 八问与马库斯演练范围

答 [L2-10 交件末尾八问](https://github.com/oZlUche/packsoudc/blob/e785d310748ad023ffbd22b9c413b05a848d1223/docs/collaboration/推进/工作中/claude-2/P07-L2-10.md)。记录 `e785d3107` 对应代码 `4b2708491`，沿用[已核验的隔离演练](#yield-load)。这次只裁定规则，不重复测试，不要求二线回头改旧候选。

1. **压舱。** 战斗件也算。开战时按不同实例实际占格计，同一件跨多格只计一次，四格达标，三件封顶。卸货另限非战斗货物。
2. **开场盾。** 保留格挡、护甲之后的顺序。只吸收敌方直接命中原本会扣掉的生命。护甲挡完时不消耗，战后清空。展示时用无甲与有甲两组对照。
3. **喘息。** 保留正数至少扣 1 和与不屈取高。普通战原扣 1 时明确提示本场不能再减，精英原扣 2 可降至 1。原扣 3 仅作演练样本。硬撑只按实际损失且幸存计层。
4. **合算格挡。** 当前有效格挡上一次加两项临时增量，各自到期撤下。同击只结算一次，不把增量当副盾，也不在每面盾上重复加。原格挡 5、压舱满额、已卸货，对应 2、4、6 秒整分别为 10、8、5。
5. **名称。** 统一设计名「压舱」和 Ballast。现有演练「压仓」留作缺字时的临时显示，按 03P4 对照，正式接入随字集统一，不另造牌号。
6. **时间到。** 该演练双方存活且未判负时不扣体力、不积层。将来接实局读取正式胜负和实扣账目，不新增全局超时规则。
7. **减速。** 允许用不带大锤的对照精确命中 4、6 秒边界。带大锤按实际命中时间计算，不为凑时点取消减速。
8. **普通实物。** 与品质无关。正式接入时用可正常处置的自有实物，排除固定随身物、借件、封存和不可处置的任务物。03S4 还须至少两格且非战斗货，卸后仍占格计重。样本没有覆盖的类别留到接入时核对。

<a id="marcus-passive"></a>
### 马库斯与万神院

按 [#1627](https://github.com/oZlUche/packsoudc/pull/1627) 的[角色复审](../../plans/2026-12-16-marcus.md)区分已定方向与首测提案。轮击、盾阵、授勋均走纯被动，军功只累计。旧 [L2-09](发布/P07-L2-09.md) 有主动指定和延后，保留历史结论，不能据此验收新版同号牌。[L1-13](发布/P07-L1-13.md) 跳过该旧入口，其他演练照常接。原全局多盾提案已由[马库斯独有协防](#marcus-guard)替代，十张被动牌及普通牌数值均未放行。借包初摆不变。

<a id="yield-load"></a>
## 2026-12-16 · 让手选件、布鲁图斯操作窗与加工开关

[主线新增实测与边界](../../reports/testing/2026-12-16-yield-plan-brutus-window.md)。本轮接收候选中的可用部分，保持默认关闭。

- **[L1-12 #1618](https://github.com/oZlUche/packsoudc/pull/1618) · `9ed981605`。** A1 线索、跳过与接受、战前选择、取消和旧选择失效可交接。A2 接实际同刻、费用、断连和发现。已停自主的拒绝另补可复核例，未覆盖项不挡 A2。答 [fix-01](https://github.com/oZlUche/packsoudc/pull/1618#issuecomment-7774649119)，采用 B 加 C。战记文字和兜底交 [QA-Skill-Log](../qa/未解决区/QA-Skill-Log.md)，只影响叙述与回放。选牌回调和退出日志分别沿用 [QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md)、[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。
- **[L1-11 补充问题](https://github.com/oZlUche/packsoudc/blob/9d66f44eab9bf912eef33303bc26078780f5cf5c/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-11-nature-graft.md) · `59d9f7595`。** 战前不再加常驻提示。上次转向留在战记或已发现详情，用「上次接枝 · 转出 22 层，对手获得 22 层枯萎」，没有接收就按实写原因，不预测下一次。无须回头修改已交 A2，沿用[药物路线结论](#graft-brutus)。
- **[L2-10 #1617](https://github.com/oZlUche/packsoudc/pull/1617) · `4b2708491`。** 负重与压舱隔离演练可交接。英文大号旅程截图覆盖见 [QA-Brutus-Replay](../qa/未解决区/QA-Brutus-Replay.md)。沿用[七问边界](#brutus-a1)，样本长路与硬上限不代表实局参数。交记录后直接接 [L2-11 园丁](发布/P07-L2-11.md)，不等整合。
- **[P05-7 #1601](https://github.com/oZlUche/packsoudc/pull/1601) · `a6bc6caf0`。** 显式空值修订已进入候选，主线核对配置边界通过。由 [QA-Process-Coverage](../qa/未解决区/QA-Process-Coverage.md#p05-null-integrated) 按最终代码交独立 B12，尚未放行。
- **[第三批逃跑](发布/P07-财富行动与借包.md#escape)。** 沿用 #1623 的首次试用数值，其他角色普通逃跑上限 95%，成功不另扣移动时间。区分偷窃失手可整理和概率逃跑失败直接开战。此次为设计下发，未验证实现。

<a id="p05-null-decision"></a>
## 2026-12-16 · P05-7 更新唯一候选

答 [fix-01 的问题](https://github.com/oZlUche/packsoudc/pull/1601#issuecomment-7774280236)。**现在纳入 [#1620](https://github.com/oZlUche/packsoudc/pull/1620) 的配置修订和测试。** 省略键沿用旧版，显式空值按无效配置关闭三项并报错，避免本想关闭加工却全部打开。现行合法配置、待选恢复及版本裁定不变。

按 [QA-Process-Coverage](../qa/未解决区/QA-Process-Coverage.md#p05-null) 由 fix-01 在 #1601 原分支更新并报新 SHA，检验线据此交 B12。原代码 `af934a247` 仅作对照。候选更新不代表已整合或已放行，两个开发线程照常接续。

<a id="graft-brutus"></a>
## 2026-12-16 · 接枝、布鲁图斯与马库斯

[主线实测范围和未测项](../../reports/testing/2026-12-16-graft-live-brutus-load.md) · 默认关闭的候选。以下均为开发交接。

**[L1-11 接枝](https://github.com/oZlUche/packsoudc/pull/1605) · `59d9f7595`。** 接收药物转向与发现记录，已接的 [L1-12](https://github.com/oZlUche/packsoudc/pull/1618) 继续。额定取截治疗后、满血截断前的量，实回只算实际补回。战记写「药物治疗 · 额定 45，实回 45，产生 45 层新生」，附属位写「试用接枝 · 若再次获得 45 层，保留 23 层，尝试转出 22 层」。战后按实收写枯萎，不把预计量写成已生效。沿用 Rebirth / Graft。持续回复、免疫与英文见 [QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md)，选牌回调见 [QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md)，退出残留见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。有关范围保留，未作正式验收。

<a id="brutus-a1"></a>
### [L2-10 布鲁图斯 A1 七问](https://github.com/oZlUche/packsoudc/blob/a0a18957adee4d922b51d7fea84c238922bac7c6/docs/collaboration/推进/工作中/claude-2/P07-L2-10.md) · `aa922e344`

1. 不新增重量硬上限。先遵守原有放置与行路限制，空间合法性另判。2.5 倍仅作演练注入的拒绝条件，画面注明「样本上限」，另保留没有注入的对照。
2. 03S1 只抵原账单实际加收的时间，付 1 金最多减 1。上限 64 的标准规则下从 141 起算，103～140 无收益，160 并非实局截止点。
3. 03S2 保持半载以下、付 3 金、基础耗时最低 1。短路无收益禁用且不收费，长路标构造。暂不允许付钱把普通步行降到零，以免替代 03P2 的探索奖励。正式开放前须有可用路段或另定牌效，不用构造样本证明实局有收益。
4. 03P2 可把 1 降到 0。原本免费或本步已用 03S2 就保留存次，每章最多兑现三次。
5. 最多存一次，存着暂停计数，不预存第二份。兑现后从零计，仍按首次步行到达判定，折返不能刷。
6. 同趟跨章保留存次与未满计数，按章重置兑现数，用章和地点去重。新趟重置。
7. 03P1 按开战时实际总负重，含战斗件，不按面板整数百分比。接收 A1 演练，`e0e7e74c0` 的 A2 战斗核心也已先核，继续完成 [A2](发布/P07-L2-10.md)，交后接 L2-11。

### [L2-09 马库斯 A2 八问](https://github.com/oZlUche/packsoudc/blob/782eb2db3b767f57570575f06af9fe1ed1ad7923/docs/collaboration/推进/工作中/claude-2/P07-L2-09.md) · `7c24e98b6`

沿用[已核对照](../../reports/testing/2026-12-16-graft-clue-marcus-order.md)。补件只更新记录，不要求重跑。

1. 02S3 按实付原精度返还，最多 4。3.2 返 3.2，3.75 返 3.75。
2. 同刻沿用战斗实际执行顺序，两件可配对，后一件可算换件，不额外排序。
3. 取消或未命中不占 02S4 前两次，02S1 留至下次命中。若已经命中但伤害被吸收，仍算命中。以命中事件为准。
4. 追加、反击即使来自指定件也不算自主。
5. 回耐不超上限，溢出作废。
6. 缺耐未出手不算支付或命中，未完成配对保留。
7. 指定件不在，本场对应效果停用，不自动换件。
8. 02P1、02P3 暂不调值。后续平衡对照记录实际回耐、溢出和是否改变下一次出手时点，避免仅凭高回复样本调强。不重开本卡。

<a id="p05-final-rollback"></a>
## 2026-12-16 · P05-7 候选与回退两问

答 [#1601 简报第八节](https://github.com/oZlUche/packsoudc/blob/bc9d283bfbab7b074a9260e5aa3f14567059ab84/docs/collaboration/推进/2026-12-16-claude-P05-7-final.md) · [主线核验](../../reports/testing/2026-12-16-p05-7-rollback-core.md)。当前候选 `af934a247`。两问均无需为此改代码。

1. 采用现有 `process.closed`「这项加工暂未开放」／“This service isn't open right now”。关闭后拒绝新报价和旧报价提交。已有待选保留原二选一，结清前不收掉恢复入口。
2. **保留 MetaState 10。** 本轮新增字段有兼容默认值，按[迁移约定](https://github.com/oZlUche/packsoudc/blob/af934a247df3e3e41036c210db163416043d32e5/core/meta/meta_migrations.gd#L1-L8)不为生成副本单独升到 11。相同版本不会自动生成 `.v10.bak`。首次用候选读写前单独保留同一存档槽的局外、局中原件和版本信息，验证只用副本。优先关入口并结清待选。确需降版时成套恢复升级前副本，不混用两版存档，无原副本不降版。

接收整合候选，未放行。由检验线按 [QA-Process-Coverage](../qa/未解决区/QA-Process-Coverage.md) 交同版 B12。P06 可按候选接口联调，P06-6 仍须 P05 验收交付，P07 两线继续。

<a id="graft-marcus"></a>
## 2026-12-16 · 接枝线索与马库斯调序

[核心报告与验证范围](../../reports/testing/2026-12-16-graft-clue-marcus-order.md)。按分支已推代码核验，限默认关闭的候选。补交简报时标出差异与新问题即可。

- **[L1-11 · #1605](https://github.com/oZlUche/packsoudc/pull/1605)**　`e251d672a` 药物线索和试用预览通过开发交接。允许继续 A2，实际转出且目标接收正层数才记发现。持续回复、免疫和英文显示按 [QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md) 限定。重开选牌路径保留 [QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md)，清场见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。不等局部复测。
- **[L2-09 · #1604](https://github.com/oZlUche/packsoudc/pull/1604)**　`7c24e98b6` 布阵、调序和五位选牌通过演练交接。保留应返、实返和对照场实际出手差异。补齐记录后接 [L2-10](发布/P07-L2-10.md)。按[发布表](发布/README.md#claude-2)接至 L2-18，含 L2-10 共九张，勿按旧分支的三张余量停单。

<a id="marcus-a1"></a>
## 2026-12-16 · 马库斯布阵 A1 与压怒补交

**[L2-09 · #1604](https://github.com/oZlUche/packsoudc/pull/1604)**　[提测记录与八问](https://github.com/oZlUche/packsoudc/blob/5c123a47ed2bb0d2cf91523217f303c6315d9315/docs/collaboration/推进/工作中/claude-2/P07-L2-09.md) · [独立验证](../../reports/testing/2026-12-16-marcus-formation-a1.md)。在 `eaba04524` 上四张布局牌通过演练交接。继续 A2 调序、五位选牌与中英三档图形，再接 [L2-10](发布/P07-L2-10.md)。无需等报告或改动共用战斗系统。

1. **开场盾。** 本卡用逐战吸收池，战后清零。在格挡与护甲之后、扣血之前，按未乘受伤倍率的余额吸收敌方非真实直接伤害。完全免伤、持续伤害和自损不消耗这份池。
2. **守住阵线。** 开场盾先吸。还有正数才触发 02S2，一次减去指定盾基础格挡的两倍，最多 16 且不超过余额。余 5 只减 5，不留 11。全被开场盾挡住时保留首次机会。
3. **格挡。** 02P2 对其他有效格挡的最高层只加一次 2，不把多盾相加。5.0 秒整恢复原值。
4. **交叉掩护。** 基础伤害的 10% 与军功阶段百分比相加，保留定点精度。银阶手斧 6 × 1.15 = 6.9。6 秒整失效，同件不叠。
5. **多盾。** 依上、下、左、右取前两件不同盾，额外的盾不再给开场盾。各件都是 6，省去这次点选。02S2 仍可指定任一合法贴边盾。
6. **四邻。** 始终取军功牌上下左右四格，旋转看实际格，同件去重。军功成长扩展的增益格不扩大四邻。
7. **只贴武器。** 无贴边盾时 02P2 两项都不给。只贴盾时有开场盾，无额外格挡。
8. **齐步。** 开战按当前物品身份重验两件。任一离开四邻，原配对失效，战前提示重选，不把加成给替换件。有效时两件各自首次自主命中加 5。

**[L1-10 · #1590](https://github.com/oZlUche/packsoudc/pull/1590)**　[压怒 A2 简报](https://github.com/oZlUche/packsoudc/blob/d5d6055c4ae092d959b353c5dca200fb0e662328/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-10-brute-held.md)已补。`7f9fcf2f7` 到 `b719f56f3` 只改注释，沿用[原验证](#clue-and-encounter)，未在新提交重跑。战前不增提示，详情留在选牌与战记。按[第七条](#brute-rules)逐击核实际差，致死一击也只看有无实际差，证据不足不记发现。[QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md) 的发现写入与相关偏好仍待核，不影响 [L1-11](发布/P07-L1-11.md)。

<a id="clue-and-encounter"></a>
## 2026-12-16 · 压怒线索、拾荒遭遇和八问

[独立验证与未覆盖范围](../../reports/testing/2026-12-16-brute-clue-scavenger-encounter.md)。两线均按[既有顺序](发布/README.md)继续，只适用于默认关闭的候选。

**[L1-10](https://github.com/oZlUche/packsoudc/pull/1590) · 答[线索简报](https://github.com/oZlUche/packsoudc/blob/2831a696c594ccc5f4b2eea6723ce566b34cad34/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-10-brute-clue.md)。** `a4416ef5e` 线索和 `7f9fcf2f7` 暂存生效主路径通过开发交接。选牌重开和英文图形证据待核。 战记保留来源、失血、得层、散去时刻、期间出手次数及末击，散去后有下一击才写它。战斗先结束就写「战斗结束时怒气还在」。选牌附属位建议「压怒 · 每场首次获得至少 2 层怒气时，暂存一半，单数向下取整」。用上次那一笔说清「先得 3 层，2 秒后再得 2 层，持续 4 秒」（5 层样例），保留试用、跳过和本趟有效。按[原第七条](#brute-rules)，[QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md) 暂缓发现写入和依赖它的偏好，局部选牌和截图问题由检验线跟进。请在原单补 A2 交件记录。按 [L1-11](https://github.com/oZlUche/packsoudc/pull/1605) 继续药物治疗路线。退出记录见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。

**[L2-08](https://github.com/oZlUche/packsoudc/pull/1585) · 答[交件八问](https://github.com/oZlUche/packsoudc/blob/ffb7dbec5c8c1189eeb4dd407386be72476ddebf/docs/collaboration/推进/工作中/claude-2/P07-L2-08.md)。** `2711b09ac` 遭遇等待与恢复通过演练交接。 [L2-09](https://github.com/oZlUche/packsoudc/pull/1604) 已接，继续布阵。以下按[角色表](../../plans/2026-12-15-faithless-character-cards.md)和[回头捡](../../plans/2026-12-15-self-reliance.md)用于后续接入。

1. 07S4 沿用「翻口袋」，不改 ID。
2. 07P4 每章最多六个不同普通点，最高 12 盾。三次成功只封顶拾荒。之后首次步行回访其他合格点仍计旧地，不收费也不再出物。
3. 07P2 白料取合法白色普通工料。已经存好的一份可跨章，未凑满的落空点和本章已兑次数不跨章。无合法白料时保留储备，不虚扣。
4. 07S1 换的是整批，包含本次记路兑现的那件。确认前能看清放弃和换得的内容，替换后不返储备。
5. 07P3 对这次拾荒直接换出、拆出的普通实物同样有效。原物退出，按仍携带的新身份重排最重四件。后续制造、买回不继承。
6. 已实际抵达才判。强制遭遇期间不展示本次结果、成功增量和选择，保留原点、原批、已付费用与待选项。遭遇取消但仍在本局且抵达有效时，恢复行动前按正常结束展示一次。未抵达不判也不扣。若整趟已结束，按原地面损失规则处理，不补发。读回或重复回调均不重抽。取消分支尚待接入验证。
7. 首访、特殊点等不判定的步子保留预选，不收额外时间。可主动取消。下个合格点只为首判收费，满额禁用，换章清掉预选。
8. 保留「回头捡」「找一找」「落地就停」「整批留下」。地面拥挤时写「地上已满，等空位」，拆件动作写「拆开」，确认前显示一绿换两白的实际物品。键盘焦点随[共用石签](../qa/未解决区/QA-Star-Reroll.md)核验。

<a id="feint-scavenger"></a>
## 2026-12-16 · 佯退与拾荒者换物

[独立验收及未覆盖项](../../reports/testing/2026-12-16-feint-scavenger-choices.md)。两个 A2 的已交主路径可继续开发。仅限默认关闭的候选，未放行合流。

- **[L1-09](https://github.com/oZlUche/packsoudc/pull/1580) `34bb7febf` 佯退普通战斗通过开发交接。** 继续已认领的 [L1-10 蛮神压怒](https://github.com/oZlUche/packsoudc/pull/1590)。请在原单补 A2 交件记录，列出本支四张与八牌合流的差集。藏身、抢先和自伤组合的接入范围随合流核定。选件可辨性沿用[战前选择样式](#star-window-pick)，见 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)。[自伤](../qa/未解决区/QA-Faithless-Choice.md)与[退出清场](../qa/未解决区/QA-Earth-Preview.md)仍在检验线。
- **答[先手提示问题](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-09-andreus-prep.md)。** 在战前已有的被动说明处显示「先手准备 · 首次掉血前，前三次自主命中对手依次加 3、6、9」。仅在本场实际启用时显示，改信暂停时不显示就绪。选佯退时保留该说明，不提前承诺首击能叠加。不新增按钮、弹窗或存档状态，随战前界面合流接入。
- **[L2-08](https://github.com/oZlUche/packsoudc/pull/1585) `90a4b8b33` 八牌演练通过开发交接。** 保留整批、换一包、拆件三者择一。计重按当前携带的实物身份重算。请补 A2 工作记录、图形证据和范围差集，交件后顺接 [L2-09 马库斯军功牌布阵](发布/P07-L2-09.md)，无需等待一线合流。未开放正式角色。

<a id="first-star-rules"></a>
## 2026-12-16 · 先手准备、拾荒者折返与占星师六问

[独立实测](../../reports/testing/2026-12-16-first-strike-scavenger.md)。两线可各自继续 A2，未放行正式合流。

- **[L1-09 A1](https://github.com/oZlUche/packsoudc/pull/1580) `d70212308` 普通对敌通过开发交接。** 继续 [佯退](发布/P07-L1-09.md)。自伤组合按 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 已核范围接入。牌面与起点提示见 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，退出见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。
- **[L2-08 A1](https://github.com/oZlUche/packsoudc/pull/1585) `21cbb54f4` 回访演练通过开发交接。** 07S4 中文定名「翻口袋」，沿用原 ID 和效果。预选可取消，遇到下一个合格回访时在判定前多付 1 时间，仅本次首判升至 50%。07P4 上限为六个不同点，共 12 盾。继续 [A2](发布/P07-L2-08.md)，交整批换取、拆换与携带计重的逐件去向和八牌差集。

### L2-07 · 答占星师六问

[Claude 工作记录](https://github.com/oZlUche/packsoudc/blob/3f210f26f3c927f1fff12b693f5890b17aeacc01/docs/collaboration/推进/工作中/claude-2/P07-L2-07.md) · [角色牌表](../../plans/2026-12-15-faithless-character-cards.md) · [已验演练窗](../../reports/testing/2026-12-16-star-reroll-window.md)。`8518ac371` 至 `3f210f26f` 仅补记录和证据。以下为设计裁定，沿用前次实测。

1. **悔棋保留原类型时，消耗一次且本章锁点。** 没有产生新类型，不给择路、移星和观星。采用新类型时，移星在改星成功时判距离，择路和观星等实际抵达才判。
2. **择路计入抵达当场。** 先按章和节点登记首次抵达，再生成战斗开场记录。第一处改成战斗，抵达该点后这场首次自主对敌命中就加 4。折返不再加层。战斗点本身的正式命中仍待接入验证。
3. **一步只消耗一枚路标。** 只在本步确实拉近的目标中，按取得顺序取最早的一枚，最多减 1 时间，最低为 0。另一枚留给后续合格步。不能让同一步吃掉两枚却只给一次收益。
4. **保留两枚和每章 8 经验。** [先改 6 和 9，再走 0→3→6](https://github.com/oZlUche/packsoudc/blob/3f210f26f3c927f1fff12b693f5890b17aeacc01/tests/run/test_p07_star_reroll_cards.gd#L278-L286)能存两枚并先后使用。[改 1 和 5 后依次抵达](https://github.com/oZlUche/packsoudc/blob/3f210f26f3c927f1fff12b693f5890b17aeacc01/tests/run/test_p07_star_reroll_cards.gd#L339-L353)能从 0 到 4 再到 8。现行两次额度限制的是第三次成功，覆盖记录应写「已达上限，正常流程未触发超额分支」。
5. **避忌由选中的类别直接生效。** 点另一类替换，再点同类取消。无需另设开关。无选择时标题用「避忌」并提示「选一类剔除」，已有选择时显示「清除剔除」。清除后还原概率，确认前不扣次。与双解同用时至少保留两种合法结果。
6. **术语保留「改星、路标、揭晓、剔除」。** 单结果按钮写「采用新类型」「保留原类型」，选择前明示「保留也消耗 1 次，本章不能再改此点」。双解仅列两项，不提供保留。字数不足可用「采用」「保留」，同屏必须能看到各自对应的类型和后果。

交互文字随下一次界面交付对齐，不改变已验概率或费用。[拾荒者折返 #1585](https://github.com/oZlUche/packsoudc/pull/1585) 已认领，继续按 [L2-08](发布/P07-L2-08.md) 开发 A2，不等演练工具修复。 焦点可见性交 [QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md)。

<a id="star-window-pick"></a>
## 2026-12-16 · 改星演练窗与战前选择

**[L2-07](https://github.com/oZlUche/packsoudc/pull/1576) `8518ac371` 演练窗核心通过开发交接。** [独立记录](../../reports/testing/2026-12-16-star-reroll-window.md)覆盖双解、悔棋、避忌、路标与到达奖励。六组重放的工具错误交 [QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md)。请补齐工作记录后接 [L2-08 拾荒者](发布/P07-L2-08.md)，无需等待工具修复。保留确认前明示悔棋会消耗一次且本章不能再改该点的要求。未放行正式接入。

**答 [#1583](https://github.com/oZlUche/packsoudc/pull/1583) 和 [#1573](https://github.com/oZlUche/packsoudc/pull/1573#issuecomment-7768246308)，采用 A。** 抢先选装备、借明选装备、狩猎分标统一用深底浅字表示已选。悬停只改边线，键盘焦点用独立外框，移到其他项时原选项保持实心。这样能看清确认目标，也不用再加一行重复装备名。保留同名位置提示、锁定说明及原取消规则。沿 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 一次交接。常驻 / 主动暂沿用 Passive / Active，图标按候选稿使用，未定稿。

[一线交件](https://github.com/oZlUche/packsoudc/blob/81add90f8dd74a22601c692f1fa38bb0f729a971/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-08-andreus-rush.md)沿用已验抢先代码。交件增量为牌面短句、测试回调命名及文档，未重测。[L1-09](https://github.com/oZlUche/packsoudc/pull/1580) 继续先手与佯退。

<a id="rush-star-core"></a>
## 2026-12-16 · 抢先与改星

[独立记录](../../reports/testing/2026-12-16-rush-star-core.md) · 两线仅作开发交接，未放行合流。

**一线 [L1-08](https://github.com/oZlUche/packsoudc/pull/1573) `4b89d7e6c` 抢先核心通过。** 两记时玩家可在削 40% 与削 30% 加首动提前 1.5 秒之间选。选项、一次扣次、首动及战记相符。已认领 [L1-09](https://github.com/oZlUche/packsoudc/pull/1580)，先手可继续。佯退按卡对接实际开场，区分保留偷袭与已经消费，不能重复兑现。

答[暗记简报](https://github.com/oZlUche/packsoudc/blob/e7c699adaa6124e44d782adba5e8760b4608d3ce/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-08-andreus-marks.md)的纸签问题。地图默认沿用同级 12 号并跟随字号设置，不常驻放大。方向箭头配记数，战前显示额外削减和合计，改选抢先时在确认窗并列两种结果。小屏优先保留方向和记数。显示与边界归 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，清场归 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。

**二线 [L2-07](https://github.com/oZlUche/packsoudc/pull/1576) `46bbeb135` 目标与替代概率通过。** `ecff6e359` 八牌演练规则已提前核对。继续补交互与中英图形，揭晓前给出排除后的概率与可用次数，双解读回仍选原两项，悔棋前写明不退次数且锁点。共用改点风险和警告转 [QA-Star-Reroll](../qa/未解决区/QA-Star-Reroll.md)，不挡演练与后续拾荒者。正式地图与真实战斗收益未放行。

<a id="rush-yield"></a>
## 2026-12-16 · 暗记实战与技巧让手六问

**一线 [#1573](https://github.com/oZlUche/packsoudc/pull/1573) `794735c89` 暗记 A1 主路径通过开发交接。** [定向实测](../../reports/testing/2026-12-16-andreus-marks.md)覆盖步行来向、同章读回、按点清除及偷袭兑现。续做 [L1-08 A2 抢先](发布/P07-L1-08.md)，基础削减改为 20% 后与暗记一次合算，计时只改所选实物首动。显示和覆盖留 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，退出样本见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。未放行 A2。

**答二线 [#1569 交件](https://github.com/oZlUche/packsoudc/blob/25b805d2e38a2995323e60844c886794a9357c94/docs/collaboration/推进/工作中/claude-2/P07-L2-06.md)。** `25b805d2e` 对照[已验版](#skill-yield-core)仅补简报与证据。以下同时适用于 [L1-12](发布/P07-L1-12.md)。

1. 保留「让手」「X 让给 Y」「让出这一次」。选牌组用「看断连的牌」，同名按位置区分。
2. 让出的这次只记让手和正常冷却，不计尝试、出手、缺耐或断连，不触发随该次出手产生的调用。没有付费或出手的事实，不生成对应收益。
3. 第三件按同刻自主竞争耐力判断，不限物品类。按当刻实际需求，零耐力不竞争。已先行动的第三件也算，不因登记顺序放宽。追加、调用不制造竞争。
4. 通常下次就绪显示两位小数，1.9708 可写 1.97。原始时间保留，用于判定和明细。若舍入会把先后写成同时，标出实际先后或补足区别所需的小数位。
5. 允许发起调用的武器参与，前提是它自己有合法的自主冷却出手、仅耗耐力且满足其余条件。停掉自主的被调用件不能选。只记接手方本人的实际付费与自主出手。
6. 缺耐后实际排在 1.99 秒就照写。不能把它改成整秒或暗示与 2 秒同时。稳手若确有断连事件但没有清层，断连次数和清掉层数分列。

**续单。** [#1576](https://github.com/oZlUche/packsoudc/pull/1576) 已认领占星师，继续先交改星目标与替代概率。按[任务页](tasks.md)补一线两张、二线三张。两线当前单后各五张顺位卡。仅限默认关闭的 P07 候选，不提前开启 P08 或改变正式存档。P06-6 条件齐备仍优先。

<a id="skill-yield-core"></a>
## 2026-12-16 · 技巧让手演练与藏身提示

**二线 [#1569](https://github.com/oZlUche/packsoudc/pull/1569) `a0f6173e6` 单次调度与 `a5af1619e` 演练核心通过开发交接。** [工作记录](https://github.com/oZlUche/packsoudc/blob/a0f6173e651271a70c6b9bf853975f4426376f87/docs/collaboration/推进/工作中/claude-2/P07-L2-06.md) · [独立实测](../../reports/testing/2026-12-16-skill-yield-core.md)。借样中让手方不付款、正常进冷却，接手方实付并自主出手才算发现。整场只有一次。带残心的样本伤害同为 8，原样多打一次，选择让手则保住 4 层连击。保留两条结算各自的收益，不把让手标成必选。选中态见 [QA-Skill-Yield](../qa/未解决区/QA-Skill-Yield.md)。按 [L2-06](发布/P07-L2-06.md) 补交实际入口、版本、图形和缺口，按[二线顺序](发布/README.md#claude-2)接续，不等修复。未放行正式出征或整个阶段。

**答 [#1566 藏身简报](https://github.com/oZlUche/packsoudc/blob/11c104b985144df7c139e2989c098efa7020111d/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-07-andreus-hide.md)。** `11c104b98` 相对已验 `cc9a8c266` 仅增文档、截图。战前保留常驻说明，生效时用正常正文对比度，未生效时写具体原因，不能只靠色差。**按需标出一块**。指向或聚焦说明时给同包的一块合格 2×2 加细角标，离开即隐。多块时按现有判定顺序取首块，提示「任一块即可，每战一次」。避免常亮让玩家误以为占格或多块叠加。拖动时让位给放置反馈，放下再算。没有合格区时不画假位置。显示与牌面图标交 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，不改变开战判定。

**一线 [#1573](https://github.com/oZlUche/packsoudc/pull/1573) 已认领 [L1-08](发布/P07-L1-08.md)。** 按真实步行逐点到达记来向，先交直走与绕行差额。探头估时仍沿原检验单单独处理，不等它开工。

<a id="hide-graft"></a>
## 2026-12-16 · 藏身 A1、狩猎出发与接枝八问

**一线 [#1566](https://github.com/oZlUche/packsoudc/pull/1566) 藏身 A1 通过核心开发交接。** [定向实测](../../reports/testing/2026-12-16-andreus-hide-core.md)覆盖 `2b54fb293` 的判定和 `cc9a8c266` 的战前整包、同敌对照。留空时挡下首击 11，填一格后正常扣血。首次掉血的统计与估时边界留 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)。继续 [A2](发布/P07-L1-07.md)，等已核估时期间可做不扣时说明与时间服务隔离，写清暂停点后接 [L1-08](发布/P07-L1-08.md)。未放行付费估时或整阶段。

**答 [#1551 A2 简报](https://github.com/oZlUche/packsoudc/blob/e73da6b9357a22201af27c51505c68ef7c54e5d8/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-06-pantheon-play-a2.md)。** 按[本档资格](发布/P07-L1-06.md#hunt-eligibility)显示。已确认拜访而狩猎定义缺失或神明被明确禁用时，在出发页信仰条写「狩猎暂不可用，已保留本次拜访。请返回营地。」英文 “The Hunt is unavailable. Your visit is saved. Return to camp.” 保留返回入口。仅关闭候选开关仍可兑现本档已确认的拜访。影响范围见 [QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md)。简报的通用选牌、分标发现与偏好双语句可用，第五行仍用「假退」。[日神对照](../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md)已补测试生命上限。

**答 [#1564 二线简报](https://github.com/oZlUche/packsoudc/blob/b0aa5759facb9f9e65f439edac31e17fec6b648f/docs/collaboration/推进/工作中/claude-2/P07-L2-05.md)。** 演练和 [L1-11 实战](发布/P07-L1-11.md)用同一规则。持续回复、免疫和显示交 [QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md)。二线已接 [#1569 技巧让手](https://github.com/oZlUche/packsoudc/pull/1569)，按卡继续。

1. 转出的枯萎走自然已有步骤，来源标非自然，避免轮回再转回新生。有效落层照常记点，凋零照常扣上限。
2. 本笔只显示留下的新生，`renewal_gained` 只记留下部分。`r_total` 保持原累计规则，可能含轮回增量。界面「实回」取本笔实际恢复的生命。
3. 持续回复逐笔结算，首次产生至少两层且可转时才转。不能合并多笔凑门槛，也不固定每跳数值。
4. 满血实回零不计。只得一层或没有可接收的对手时照常保留新生与机会，同一原因只提示一次。
5. 确定完全免疫时，本次接枝不给额外枯萎点、层数、记点、凋零或收割收益，不耗机会，保留原新生。普通失血引起的既有结算不变。
6. 实际转入对手的层数大于零才满足发现条件。护佑或收割有无触发仅作结果展示。
7. 玩家用「自然 · 接枝（演练）」与 Graft，新生用 Rebirth。无需为卡名重裁字表。
8. 同意简报的两项选择、实回与落层分行、局面键和「没来得及」。数字按实际结算填写。演练限定「本次演练满足发现条件」，不写入正式发现。

<a id="pantheon-graft"></a>
## 2026-12-16 · 万神院 A2 与自然接枝

[主线定向报告](../../reports/testing/2026-12-16-pantheon-a2-nature-graft.md)。通过以下范围的开发交接，未放行 P07 全阶段。

- **一线 [#1551](https://github.com/oZlUche/packsoudc/pull/1551) `bfc7766d3`。** 本档狩猎拜访、确认后关开关续接、结算再出发与日神同种子借明、跨局偏好已核。旧简报的开关问题按[方案 B](发布/P07-L1-06.md#hunt-eligibility)执行。狩猎实际分标至下趟的连续证据留 [QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md)，退出对照留 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。请在本单简报补实际取入 SHA、身份表与未覆盖段。继续 [#1566](https://github.com/oZlUche/packsoudc/pull/1566) 做藏身，估时仍取 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 已核版本。
- **二线 [#1564](https://github.com/oZlUche/packsoudc/pull/1564) `9b20581f9`。** 药物拆分、首笔、护佑与收割取舍、轮回隔离通过演练交接。玩家界面统一「接枝 / Graft」，卡名仍用自然嫁接。接[实战](发布/P07-L1-11.md)时按本笔实回生成的新生计算。目标缺席、死亡或确定完全免疫都没有有效接收者，保留原效果和首次机会。只有实际接收正层数才可记发现，枯萎层数不能当伤害。持续回复总量、免疫分配与选中态见 [QA-Nature-Graft](../qa/未解决区/QA-Nature-Graft.md)，相关部分待核。补齐简报后接 [L2-06 技巧让手](发布/P07-L2-06.md)，不等返修。
- **答 [#1555](https://github.com/oZlUche/packsoudc/pull/1555)。** 同名件统计保留按需加宽，不统一定宽。区分两件装备时格位比名称中段更重要。空间不足时保留行列、数值和关闭入口。按 [QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md) 接续，不改变结算。

<a id="hunt-route-target"></a>
## 2026-12-16 · 狩猎分标普通数值交接与开场命中范围

**L1-03 第三段通过开发交接。** [一线简报](https://github.com/oZlUche/packsoudc/blob/1395020fc9bf290123e69d47acc7995d797bd07d/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-03-hunt-run-seg3.md) · [主线补验](../../reports/testing/2026-12-16-hunt-main-brute-delay.md#hunt-route)。[原 PR](https://github.com/oZlUche/packsoudc/pull/1531) 路线 `d9c6f6824`，实测工具注释修订版 `21bd6686b`。保留「主目标 / Main mark」。同一蛮兵，主护甲、副攻击节奏实际削弱 9%，计发现。交换后副护甲已空，实扣 0，不计发现。测试预置狩猎、装备与接受状态，仅证明战斗和发现判定。

**L1-06 第五行通过演练入口交接。** [增补简报](https://github.com/oZlUche/packsoudc/blob/3cf2f12315b68fbb2124da879b44ce206049df73/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-06-pantheon-play.md) · [主线实测](../../reports/testing/2026-12-16-hunt-main-brute-delay.md#opener-directory)。`179c4029d` 允许无信者两项练习并列，目录暂用「安德烈乌斯的先手与假退」，说明可用「绕路还是抢攻、真打还是假退」。正式名仍为「佯退 / Feint」。[选中态](../qa/未解决区/QA-Faithless-Scout.md)与[退出日志](../qa/未解决区/QA-Earth-Preview.md)不阻塞接线。

一线继续在 [#1551](https://github.com/oZlUche/packsoudc/pull/1551) 交 A2。复用 `c4c228ab0` 的选择和偏好接口，按[已定方案 B](发布/P07-L1-06.md#hunt-eligibility)传本档资格。交不注入身份的拜访、出征、选用或跳过、结算再出发及日神同种子对照。未兑现时如实列出，不通过预置发现代替。战败留存、重试与预约恢复见 [QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md) 和 [QA-Hunt-Pending-Key](../qa/未解决区/QA-Hunt-Pending-Key.md)，不阻塞入口接线。

**答 [#1562](https://github.com/oZlUche/packsoudc/pull/1562)。** 01P1 先手准备和 01S4 佯退的加值只给该次自主出手的对敌有效命中。自己打自己既不加伤，也不占用对敌首段。自伤实际扣血仍立即中断先手，完全吸收则保留。自伤不构成对手攻击，不能触发佯退放手。已放手却没有有效对敌命中时，本次加值作废。保留[固定点数及同刻规则](#damage-labels)。影响限自伤组合，按 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 接续，未复测修复版。

<a id="brute-rules"></a>
## 2026-12-16 · 蛮神压怒八问

答 [#1559](https://github.com/oZlUche/packsoudc/pull/1559) [交件简报](https://github.com/oZlUche/packsoudc/blob/0a17b43860cc468991870c2aba8ab29fffa825cc/docs/collaboration/推进/工作中/claude-2/P07-L2-04.md)。`579079cbf` 演练核心已核，`39cb66031` [界面增补仅核差异](../../reports/testing/2026-12-16-hunt-main-brute-delay.md#brute-diff)。二线已接 [#1564 自然嫁接](https://github.com/oZlUche/packsoudc/pull/1564)，继续逐笔收支。以下作为 [L1-10](发布/P07-L1-10.md) 的接入标准。[QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md) 的局部缺口只限制相应显示与发现。

1. **得层来源。** 每战第一笔来自敌方直击或持续伤害、实际损失生命且本笔实际获得至少两层怒气的受伤事件。全挡、护甲全吸收、恨意额外一层、余怒再生、痛觉残留扣款和竭力支付均不占机会。双方分开记。
2. **时钟。** 只改变时长时取本笔实际持续期 T。改变计时方式的怒意延绵、到期再生的余怒，以及旧有层数上限的版本不开放。
3. **以血还血。** 原始获得时免费出手吃满一次。暂存层进入时不重算累计、不再出手。
4. **同刻顺序。** 接受原时钟。按获得时刻加 T/2 定应到，首个不早于应到的 0.2 秒节拍接入，终点固定为应到加 T。出手在同拍更新前，边界样本 3、5、7 秒分别用更新前的层数。不能因等待一拍延长有效期。
5. **战记。** 单列「暂存的 N 层怒气生效 / N held Rage stacks activate」。只叙述一次转入，不归给上一件武器，不再写普通获得。暂存分离不写散去。共用战记由实战接入处理。
6. **增量。** 本轮列急躁和破甲的按层伤害、破甲的按层削甲。区分计算值和实际损失。其余每层效果保留原结算，不推定额外收益。
7. **发现。** 与借明相同。原段已散且延后段生效时，只比较这一击。固定受击前状态、防御、随机结果及其他修饰，去掉延后层后，目标实际少损失生命、护盾或护甲才成立。按真实扣减计，吸收与削甲不能重复算。两边都只扣剩余 1 点血、没有其他差别时不算。整场总伤持平仍可成立。取消、纯理论差和证据不足均不写发现，演练只列候选。
8. **短句。** 认可简报中的样本名、中英短句及原样线索句。表内可用「进入」，战记用上面的「生效」。所选时长和末次结算时刻分列。

<a id="hunt-main-brute"></a>
## 2026-12-16 · 狩猎第三段与蛮神压怒演练

[实测与范围](../../reports/testing/2026-12-16-hunt-main-brute-delay.md) · [交接顺序](发布/README.md)

- **L1-03** [#1531](https://github.com/oZlUche/packsoudc/pull/1531) `c4c228ab0` 手选主标、刷新副标、战中锁定与跨局偏好接口通过定向交接。保留默认推荐，手选必须是敌人实有能力，改主标后重新确认。偏好只让下趟出现「选用」。一线交正常数值下实际生效的装备、对手、点数、主副实扣后，回 [#1551](https://github.com/oZlUche/packsoudc/pull/1551) 接狩猎拜访与同档出征。结算和恢复边界见 [QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md)、[QA-Hunt-Pending-Key](../qa/未解决区/QA-Hunt-Pending-Key.md)。
- **L2-04** [#1559](https://github.com/oZlUche/packsoudc/pull/1559) `579079cbf` 压怒两段时间、出手取舍和演练入口通过开发交接。按怒气原节拍，同刻保持既有出手顺序。发现看原时限过后实际改变的那一击，整场总伤持平也可有发现。只见层数或未产生实际影响不算。[L1-10](发布/P07-L1-10.md) 可按原顺序取规则与效果，演练不写发现。显示与边界见 [QA-Brute-Delay](../qa/未解决区/QA-Brute-Delay.md)。二线补齐当前简报后直接接 [L2-05 自然嫁接](发布/P07-L2-05.md)。

<a id="damage-labels"></a>
### 同名显示和开场加值

- **[#1555](https://github.com/oZlUche/packsoudc/pull/1555) 同名显示**　同一场的本方伤害统计逐件行、普通命中句与借明句用相同的开战位置。仅在有可靠来源且同名多件时加行列，汇总行不拆，旧记录缺信息不猜。沿用 [QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md)，只涉及辨认。
- **[#1562](https://github.com/oZlUche/packsoudc/pull/1562) 选 A**　[开场第 3 条](#opener-rules)的倍率明确为加值之后的守方倍率。牌面给固定点数，先算武器和攻方增伤，再加先手与佯退，最后同一伤害包过易伤、格挡、庇护和护甲。火焰 10、攻方增伤 15%、先手 3，守方前应为 14.5。避免装备增幅改变牌面固定收益。
- **付生命**　扣血当刻中断，当次命中不给先手。能确定是支付时写「支付生命，先手中断 / Health spent. First Strike interrupted.」。只有生命差时保留 `hp_lower`，写「生命减少，先手中断 / Health lost. First Strike interrupted.」。不等待后到事件、不猜来源、不重复提示。3 秒同刻仍按超时一次 +12。见 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md)，仅涉开场加值与表述。

<a id="opener-rules"></a>
## 2026-12-16 · P07-L2-03 开场四牌交接与八问

[二线交件](https://github.com/oZlUche/packsoudc/blob/8bdae2ce97d0ce30b1fea9fc5c36d18686a5b05a/docs/collaboration/推进/工作中/claude-2/P07-L2-03.md) · [重放补验](../../reports/testing/2026-12-16-pantheon-and-trip.md#rush-replay) · [后续顺序](发布/README.md#claude-2)

**四牌演练通过开发交接。** 沿用 `5a88b34cc` 的同趟结论，`010b3c92c` 补验抢先重放。八牌同趟、真实行军和实战写入未验。估时及选中态见 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，字形和补充伤害样本见 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md)。二线继续 [#1559](https://github.com/oZlUche/packsoudc/pull/1559)，一线按 L1-07～09 分段接入。

1. 暗记从步行实到的普通事件、商店、休息、搜索、宝箱点起算。随机点按揭晓后的实际类型判，未揭晓不标。排除出生、岔路、撤离、战斗、精英、核心和强移。只标相邻、已知、未访、可偷袭的普通战点，每点最多两个不同来向。搜索遭遇不吃标记。
2. 拿牌后首次走到即算，即使拿牌前到过。拿牌当刻不追认，首次到达时未知的邻点不补标。折返、重读和重新揭示不刷新。换型、换敌、进入结算或换章清对应标记。
3. 先手的 3/6/9 与佯退的 12/20 加到同一合格命中的原始伤害，沿用原类型，在攻方增伤后加入，再结算守方倍率与防御，见[补充裁定](#damage-labels)。不得绕过格挡或另起伤害事件。多段一次，取消不消费。
4. 先手在实际生命减少时中断，含直接、持续、反应和主动支付生命。全挡、护甲吸尽、只付耐力均不中断。治疗不重开。
5. 佯退替换首动，最迟第 3 秒尝试，原首动 5 秒也可提前。代价是放弃本场偷袭且费用照付。恰好 3 秒先走超时 +12，不二次触发。按实际发动重计间隔，缺耐走原失败。
6. 认对方攻击途径的首次直接攻击首段，含按攻击结算的反击。反伤、持续伤与付血不能触发。该段结算完未掉血加 20，掉血加 12。其余同刻事件按原顺序，先手独立判断。
7. 正式用「佯退」。演练缺字期间可暂写「假退」，保留 01S4 身份。
8. 样本名沿用。状态用「扣住 / Hold、放手 / Release、中断 / Interrupted、作废 / Expired」。短说明如下，费用和完整条件留详情。

| 牌 | 中文 | English |
|---|---|---|
| 先手准备 · First Strike | 首次掉血前，前三次自主命中对手依次加 3、6、9。 | Before you lose Health, your first three independent weapon hits on the foe gain 3, 6 and 9 damage. |
| 暗记 · Marks | 从不同方向留记，每记多削 5%，最多两记。 | Mark from different sides. Each mark adds 5% of max Health to the ambush loss, up to two marks. |
| 抢先一步 · Rush | 少削 10 个百分点，换一件武器首动提前 1.5 秒。 | Trade 10 percentage points of ambush damage to start one weapon 1.5 s earlier. |
| 佯退 · Feint | 放弃偷袭，等敌人首击或 3 秒再出手。 | Skip the ambush. Strike after the first enemy attack or at 3 s. |

<a id="hunt-eligibility"></a>
## 2026-12-16 · L1-06 出征补交和狩猎拜访裁定

[一线简报](https://github.com/oZlUche/packsoudc/blob/2641600a15a56089a06d737daa72af77da188de0/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-06-pantheon-play.md) · [主线补验](../../reports/testing/2026-12-16-pantheon-and-trip.md#depart) · [狩猎接线规则](发布/P07-L1-06.md#hunt-eligibility)

- **A1 通过开发交接。** `3c2bc9731` 新增同档演练后奉日神出征，更新上一条的待交状态。先返回 [#1531](https://github.com/oZlUche/packsoudc/pull/1531)，再回 [#1551](https://github.com/oZlUche/packsoudc/pull/1551) 交 A2。尚未放行狩猎实战和全阶段。
- **狩猎选 B。** 由当前 GameFlow 显式传本档资格。既有合法拜访中途关闭候选开关时只续本次，结算一次后不开放新选择。狩猎就绪依赖由合流卡接，不要求上游先从尚未开启的神龛出发。
- **目录文案。** 保留「免费演练 / Free practice」「演练随时重来，不影响存档、发现与出征」与四句玩法说明。「仅演练 / Practice only」「可出征 / In expeditions」「角色演练 / Character practice」「已发现 / Discovered」沿用。账号偏好仅决定是否提供提议，把「已选用 / In use」改为「偏好已开 / Preference on」，避免让人以为本趟已经接受。无信者继续只列可用的练习。

<a id="pantheon-trip"></a>
## 2026-12-16 · 万神院目录与安德烈乌斯同趟交接

[主线定向报告](../../reports/testing/2026-12-16-pantheon-and-trip.md)。以下为默认关闭的开发候选，两个分支分别验证，未做跨分支合并。

- **一线 P07-L1-06**　[#1551](https://github.com/oZlUche/packsoudc/pull/1551) `0786efbd9` 的营地目录、四类演练切换、返回和样本隔离可接续。无信者当前是 1T 选牌练习。保留角色身份，后续接入开场练习时从同一角色进入，分开标「选牌」和「开场」，不增加神位。狩猎仍标仅演练。A1 还缺同一存档退出演练后正常出发，交一条从营地操作到真实开局的路线，列明所选身份和开局状态，确认没有带入练习物品、资金或发现。交后直接回 [#1531](https://github.com/oZlUche/packsoudc/pull/1531)，按[原顺序](#andreus-opener)补狩猎，再回 A2。退出诊断交 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)，不等该项。
- **二线 P07-L2-03**　[#1548](https://github.com/oZlUche/packsoudc/pull/1548) `5a88b34cc` 的五个位置、混选通用、两向暗记和两条开场组合通过开发交接。八张中六张在两条样例里参与，01P2、01S2 仅引用，不算新版求饶实测。按实际覆盖交简报与入口用法即可续 [L2-04 蛮神压怒](发布/P07-L2-04.md)，不等旧版估时复测。估时对应 [QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md)，不得用旧值给玩家作确定引导，先手仍看真实扣血。
- **答 [#1555](https://github.com/oZlUche/packsoudc/pull/1555)**　[QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md) `e969b04bd`。同名用行列文字，金色描边辅助，不动背包布局。战记以开战时位置区分同名者，旧记录无位置则保留原名。仅涉及显示，复测留检验线。

<a id="andreus-opener"></a>
## 2026-12-16 · 安德烈乌斯四牌交接、万神院顺序和日神答复

**P07-L2-03**　[#1548](https://github.com/oZlUche/packsoudc/pull/1548) `52c725325` [独立定向报告](../../reports/testing/2026-12-16-andreus-opener.md)。四牌演练主路径通过，允许一线接入隔离练习。佯退的等待区间不含 3.0 秒，到点先按超时发动一次。先手按实际命中先后判断，同刻也分先后。卡名保留「佯退 / Feint」，演练暂用「假退」至 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 字形可用，ID 不变。

二线继续原卡。接 1T 与 1V 时共享选牌基础只取一次，列清实际版本和未引入的增量。交四牌单拿与同趟组合的区别，八个 ID 逐项列实测、引用、缺口。五个位置各用一次，普通牌混选不补位。保留先探头再决定、零次可佯退、抢先与佯退互斥、换装后估算不刷新。缺局部修复时标清受限路线，交可测部分后接 [L2-04](发布/P07-L2-04.md)。

**P07-L1-06**　[#1551](https://github.com/oZlUche/packsoudc/pull/1551) `8e22ac3ae` 已认领并引入模块，尚未据此确认玩家入口。以[合流卡](发布/P07-L1-06.md)的新顺序续做。先交 A1，回 [#1531](https://github.com/oZlUche/packsoudc/pull/1531) 补狩猎，随后带增量回合流。各自沿用原认领。此顺序更新上一条交接。

**答 P07-L1-05**　[日神简报](https://github.com/oZlUche/packsoudc/blob/a67b3ada70e5ab4101670c977a8e597d96fb3156/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-05-sun-run.md)（[#1540](https://github.com/oZlUche/packsoudc/pull/1540)，代码 `4ee4858d9`）沿用[已核结论](#sun-live)，以下选项在合流时统一。

1. 线索保留同一战真实白昼及紧接黑夜的合格命中，不能把两场短战拼起来。用免费演练提示「试试能撑到黑夜的对手 / Try a foe that lasts until night」。不凭单一种子延长战斗或改起手数值。暂不做「送晚」。
2. 偏好只让普通选牌提供「选用 / Use」。每场重新确认受光装备，不跨战记住或自动确认。读档只恢复同一场仍有效的明确选择。同名用位置和选中高亮区分，绑定仍取实例，见 [QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md)。
3. 战前键「借明 / Borrowed Light」，面板「选择这场在夜里取回伤害的武器 / Choose which weapon takes back damage at night this fight」。不可用写具体原因，如「这一战没有黑夜 / No night in this fight」。战记沿用让出、取回、实际多损失三项。保留 0.6 这类小额，不抬下限，按原精度结算，显示要能区分零和正值。补同种子未选对照与跨局发现、偏好再出征，随 A2 一起交。

**答 [#1552](https://github.com/oZlUche/packsoudc/pull/1552)**　[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 仅限候选探头估算与相关选中态。按公开信息逐行判断可知性，不确定就标未知。选中态局部调整，其他开场机制继续。修复与复测留检验线。

<a id="sun-live"></a>
## 2026-12-16 · 日神实战兑现、演练定稿与两线接续

[独立定向报告](../../reports/testing/2026-12-16-sun-run-live.md) · [一线实战](https://github.com/oZlUche/packsoudc/pull/1540) `4ee4858d9` · [二线演练交付](https://github.com/oZlUche/packsoudc/blob/3335a55729b255d51e511208669b3e71066a3487/docs/collaboration/推进/工作中/claude-2/P07-L2-02.md) `ee903d303`。

**开发交接**。本趟实际取回、短战失效和先前发现保留已核，可接入默认关闭的候选。跨局自然解锁、完整对照及正式开放尚未放行。[QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md) 留同名装备辨认与隔离补验。仅同名选择展示及未验范围保留，不等检验线。

- 一线把生效提交、控制条件、未选对照和实际覆盖写入 #1540 简报。随后按原认领回 [L1-03 #1531](https://github.com/oZlUche/packsoudc/pull/1531) 补手选主标、收藏和普通数值路线，再接 [L1-06](发布/P07-L1-06.md)。[QA-Hunt-Pending-Key](../qa/未解决区/QA-Hunt-Pending-Key.md) 仅影响狩猎预约读回。按交接点串行做，缺依赖时先接可用入口。
- 二线 [#1548](https://github.com/oZlUche/packsoudc/pull/1548) 已认领 [L2-03](发布/P07-L2-03.md)，先交先手准备、暗记、抢先一步和佯退的独立样本，再交八张牌的组合覆盖。现有认领有效，未验新牌。

**答 #1538**。一线、二线及合流共用下列规则。

1. 只让基础昼增量。当前基础 15%，正午叠到 25% 时，额外 10 个百分点仍在白昼。取值随基础配置，不把 15% 写死。
2. 原伤害无法按同一输入还原时，跳过该击，不扣、不另掷，机会留给同一白昼下一次合格直击。跨入黑夜不补借。
3. 夜间加回与实际收益分别写。对有无这一笔的两种结果，各按命中前剩余生命和护甲封顶，再求损失差。两路都会击倒且损失相同时收益为零。只有真实夜击、数据可靠且多损失为正才触发发现。
4. 名称统一「借明 / Borrowed Light」。说明写明「白昼首次符合条件的自主命中让出基础昼增伤。紧随的黑夜由指定装备首次合格命中取回，不再暴击。其他装备先命中不会取走这笔伤害，天亮或战斗结束时作废。」沿用原三行、样本及黑夜急速说明。战记统一「让出 / 取回 / 放过 / 作废」，英文用 Give up / Take back / Pass / Expire。分别说明「即使不借明，对手也会倒下」和「被挡下，对手没有多受伤」。保留「本次演练满足发现条件」及否定句，不写入账号。合流时统一即可，二线继续原认领。

**答 [#1545](https://github.com/oZlUche/packsoudc/blob/eac4da4f67657035f0a43fc35142a29c1c46719c/docs/collaboration/推进/2026-12-16-claude-QA-Faithless-Run.md)**。补足后用「成交扣 %d 金 / You will pay %d gold」，成交前不写成已扣。旧档提示用「再选一次无信者即可启用专属牌 / Choose Faithless again to enable exclusive cards.」。提示期间按钮可点，写「选择 / Select」，点选成功恢复「已选 / Selected」。只确认文案和操作，[QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 继续核实实际扣款。

<a id="sun-preview"></a>
## 2026-12-16 · 日神借明首段与求饶交互裁定

[定向报告](../../reports/testing/2026-12-16-sun-run-preview.md) · [一线 #1540](https://github.com/oZlUche/packsoudc/pull/1540) `080dbeb15` · [二线 #1538](https://github.com/oZlUche/packsoudc/pull/1538) `ee903d303`。

- **日神**。首段的昼夜线索、普通选牌附试用、战前选件和只预览战记已核。候选内可继续实际兑现和失效两路。请用同一种子给出未选、指定件兑现、未兑现的战记，分别标明让出、到期、实收和结算后发现。额外标出测试控制与自然流程。[QA-Sun-Run](../qa/未解决区/QA-Sun-Run.md) 保留只读验证及退出诊断，不挡开发。演练用「本次演练满足发现条件」，不表示账号已解锁。二线交齐重放简报即接 L2-03。
- **无信者**。[一线简报](https://github.com/oZlUche/packsoudc/blob/9c90c0fe8feb82eb635e57e574c2753a1aeb7d21/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-04-faithless-run.md)仍是上次已核版本。[修复线提问](https://github.com/oZlUche/packsoudc/pull/1545)按下表定稿。沿用「常驻 / 主动」和 Passive / Active。取消键用「取消讨价 / Cancel haggle」。牌面「专属 / Exclusive」。过期提示「天平有变，请重新确认。 / Offer changed. Confirm again.」旧档轻提示由修复线补，详见 [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md)。
- **省金按实际付款算**。这两张牌的候选天平保留每步 10 金，最后一步只补缺口，金币不因步进多扣。换物或讨价后随应付下调已放金币，不自动增付。实物超额不找零，成交前显示最终扣款与余次。仅保留该交易路线待核，不改变原报价、普通天平或其他开发顺序。

| 牌 | 中文详情 | 英文详情 |
|---|---|---|
| 谈判 | 向下取整。同价取先放的一件。实物不找零。 | Round down. First item wins ties. No change for items. |
| 讨个价 | 向下取整。成交且省金才扣 1 次偷袭。实物不找零。 | Round down. Spend 1 Ambush only if the deal saves gold. No change for items. |

<a id="sun-and-faithless"></a>
## 2026-12-16 · 无信者两张牌与日神借明

[主线定向报告](../../reports/testing/2026-12-16-faithless-and-sun.md) · [L1-04 提问](https://github.com/oZlUche/packsoudc/pull/1534) · [L2-02 接口](https://github.com/oZlUche/packsoudc/blob/7b1ec6ed6dce8e96193b0f4c6987fccc8d4f45b4/docs/collaboration/推进/工作中/claude-2/P07-L2-02.md) · [L1-05 认领](https://github.com/oZlUche/packsoudc/pull/1540)。本轮只确认开发交接，正式入口仍关闭。

### L1-04 · `d4cfdcd8c` 选牌与成交主路径已核

> 下列 25% 文案仅适用于旧版。L2-16、L2-17 和 L1-18 改按[十牌版谈判](#ransom-ten)。

1. 同意记住本存档槽最后一次成功明确选择。信仰已开放时玩家点「无信者」，下次符合条件的出征才按无信起步，换神清除选择。旧档无记录时在出发处轻提示「再选一次无信者即可启用专属牌」，不弹窗、不迁移、不从空值猜。未选、教程、拜访、奉神等沿用原路。出征后按本趟记录，读档不重领。
2. 先只上 01P2 谈判（Negotiation）和 01S2 讨个价（Haggle）。1V 负责藏身、探头，[L2-03](发布/P07-L2-03.md)负责另外四张演练。六张待各自规则确认并另派实局接入，不摆占位牌，不吃质变位。
3. 保留专属牌框。谈判用天平，讨个价用偷袭标记配金币，可复用现有图形。牌面写「常驻 / 主动」与英文对应词，保留名称，不能只凭颜色或留空圈辨认。
4. 首行文案用「托盘中最值钱的一件多抵一半，最多抵原报价的 25%」和「成交时用 1 次偷袭，最多抵原报价的 40%」。英文用 “Top tray item adds half its value, capped at 25% of the asking price.” 和 “Spend 1 Ambush on a deal to cover up to 40% of the asking price.” 详情注明向下取整、同价先放者、不找零。
5. 保留左栏。上方列原报价、托盘与谈判物名及多抵额，中段用「讨个价 / 取消讨价」并排显示实际省金和偷袭余次变化，底部突出还需补多少。开关只预览，成交才扣。没收益时就地说明。长说明可滚，保留天平、成交与拒绝在首屏。

[QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 涉及默认关闭、确认有效性及展示，[QA-Ransom-Save-More](../qa/未解决区/QA-Ransom-Save-More.md) 涉及求饶恢复。暂停该路线正式放行，检验线接续。#1534 补齐交件简报即可，不回派一线修复。

### L2-02 · `7b1ec6ed6` 演练已核，L1-05 可接

一线按[实战卡](发布/P07-L1-05.md)接入 [`86915c24e`](https://github.com/oZlUche/packsoudc/commit/86915c24e3c1545959780b975bfa3cb5091d0848)。白昼让出的差额和夜间实际多打的数值分列。夜击确实让目标多损失生命或护甲即可计发现，整战打平也可成立。只读预览、借样、未兑现或效果不确定均不写入。实战待交。二线把取消、重放和证据补入本人简报后直接接 [L2-03](发布/P07-L2-03.md)，可先独立演练四张，不等一线或检验线。

<a id="hunt-events"></a>
## 2026-12-16 · 狩猎分标的第二档记录与战利品

[一线简报](https://github.com/oZlUche/packsoudc/blob/57b1586efbed3abb3e8ea6b23aa43c4bfbaa3a95/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-03-hunt-run.md)与[二线简报](https://github.com/oZlUche/packsoudc/blob/66dbc47e54ff3b9fe6621b07912f40d47e8a18f9/docs/collaboration/推进/工作中/claude-2/P07-L2-01.md)分别对应 `4075f86cc` 和 `5e1957b67`。本次对照两份源码回答规则问题。简报提交仅增改文档和证据，沿用[上次实测范围](#hunt-combat)，未新增掉落实测。

**保留第三部分的胜利掉落偏向。** 玩家花了同样的有效命中达到第二档，分标放弃的是主目标加深。胜利后按原条件和原权重处理一次，不加掉落件数。发现另看副目标是否实际受到削弱，战败也能保留发现。

| 本场情况 | 记录与计数 | 偏向与发现 |
|---|---|---|
| 未到第二档 | 保留已有第一档记录 | 不触发偏向，不记分标发现 |
| 专拆，或开战前未成立分标 | 原 `hunt_stage2` 一次 | 胜利照旧，不记分标发现 |
| 第二档改拆副目标 | 采用[一线实战](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/run/p07/p07_hunt_run_split.gd#L44-L70)的 `hunt_split`，`kind=replace`，不另报副目标到达第二档 | 胜利照旧。副目标实扣为正才记发现。空甲零变化也耗掉本档 |
| 第二档前副目标失效 | 原 `hunt_stage2` 记录主标加深。可附 `kind=original` 解释回退，只计一次到档 | 胜利照旧，不记分标发现 |

按同场、本方、已结算的第二档判断一次。演练可保留逐档前后值供对照，不能把演练明细交给实战、收藏、掉落或进度统计。回放不重新发奖。[QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md) 负责事件一致性与战利品边界，不阻塞两线续单。

**界面用语**。沿用「分标」「先拆 / 再拆」「借物对照」「改拆」与公用目标名。演练对手名和英文线索可沿用，构造样例保留标注。把「没有可少的」写成「本档未削减」／“No reduction this stage.”，空甲沿用[已定文案](#hunt-combat)。减速与易伤可写实际增加层数，已有层数另列前后值。演练用「本次演练满足发现条件」，不写已收藏。

- 确认后写「本场已选【攻击节奏】为副目标，开战时锁定。」／“Second target for this battle: Attack tempo. Locked when battle starts.” 目标名随选择替换。
- 战记按实际结果写「第二档改拆攻击节奏，攻速 −9%。主目标护甲已空，第一档未削减。」／“Stage 2 switched to attack tempo. Attack speed −9%. Armor was already depleted at stage 1.” 数字来自本场。回退时直接说明副目标失效、继续拆主目标及本档实际变化。

一线按 [L1-03](发布/P07-L1-03.md) 与 [L1-04](https://github.com/oZlUche/packsoudc/pull/1534) 的原交接点继续，账号收藏和手选主标仍待交。二线已接 [L2-02 日神借明](https://github.com/oZlUche/packsoudc/pull/1538)，优先交给 L1-05 可复用的相位、接收者和差额判定，勿回切排查。

<a id="hunt-combat"></a>
## 2026-12-16 · 狩猎实战第二段与演练

[主线定向报告](../../reports/testing/2026-12-16-hunt-combat-and-practice.md) · [一线提问](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-03-hunt-run.md) · [检验线提问](https://github.com/oZlUche/packsoudc/pull/1536)。以下更新较早的[首次接口交接](#hunt-split)。

- [#1531](https://github.com/oZlUche/packsoudc/pull/1531) `4075f86cc` 受控实战，已核战前确认、本场替换和本局发现。[#1532](https://github.com/oZlUche/packsoudc/pull/1532) `5e1957b67` 演练对照与双语回放通过开发交接。共用判定以此版本为准。二线交齐简报就接 [L2-02](发布/P07-L2-02.md)。一线按 [L1-03](发布/P07-L1-03.md) 补手选主标与跨局收藏。已切回 [#1534](https://github.com/oZlUche/packsoudc/pull/1534) 时，先交手头节点再回原卡，不交叉写。入口随 [L1-06](发布/P07-L1-06.md) 合流。检验线补验、候选合并均无需等。
- **入口**。狩猎已有拆解能力，普通选牌能承载试用。候选中将「能否奉神」与「有没有专属牌」分开。只在狩猎实战模块完整且试验开启时给狩猎专门的就绪判定，仍走万神院原拜访、解锁和出征资格。免费演练始终不能解锁。正式版本保持原状。
- **计点与显示**。保留伤到生命的有效直击和原间隔。单纯吸收不加点，第一档空甲仍给线索，不推迟、不补偿。护甲可能回填，不承诺必然削甲。攻速按层结算，当前第一档 10% 折成 3 层，每层 3%，通常为 9%。战记按实际变化，说明写明折算，禁止为凑整数改战斗轴。空甲英文采用「Armor depleted. No armor removed this stage.」。[QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md) 覆盖战记和说明、实扣与确认边界，局部交检验线。
- **五处文案**。标题「试用分标」／“Try Split the Mark”。说明「第一档照常。战前可另选副目标，让第二档改拆它的第一档。」／“Keep the first stage. Before battle, choose a second target to take the first-stage effect at stage two.” 未确认时「未确认，本场仍专拆主目标。」／“No split confirmed. Focus on the main target this battle.” 战前键「分标」／“Split the Mark”。预览保留「保留／放弃／改为」与 “Keep / Give up / Instead”，列明目标和点数。确认后改显已选副目标与取消操作。

<a id="hunt-split"></a>
## 2026-12-16 · P07-L1-03 与 L2-01 狩猎分标接回实战

[独立定向报告](../../reports/testing/2026-12-16-hunt-split-interface.md) · [二线交件](https://github.com/oZlUche/packsoudc/blob/0c1fc94e84f7c19b5556ca12bb9d5510e1e86068/docs/collaboration/推进/工作中/claude-2/P07-L2-01.md)。[一线首段](https://github.com/oZlUche/packsoudc/pull/1531) `19a278d8d` 的第一档线索、普通选牌试用与战前预览可接续。[二线判定](https://github.com/oZlUche/packsoudc/pull/1532) `6ae733e47` 可供实战引用。两份候选独立验证，正式入口保持关闭。

- **一线**在 [L1-04](https://github.com/oZlUche/packsoudc/pull/1534) 交完真实质变位、无信来源和原报价预览后，记下暂停点，回原 #1531 续做。只引入 [P07HuntSplit](https://github.com/oZlUche/packsoudc/blob/6ae733e47f742c25cc729d34b32aa778a40aa7d2/core/run/faith/p07_hunt_split.gd) 原件与 UID，记录完整版本。二线维护源文件。一线用原战斗路径接入，交件后回 #1534，成交另按 [1T 修订](发布/P07-L1-04.md) 接。无需并写两卡或等待演练窗口、候选合并。
- **二线**继续 #1532 的双语操作、原路与分标对照、可重放样本。交件后接 [L2-02](发布/P07-L2-02.md)。演练替换器只用于副本。
- **确认与结算**沿用手选主标，未手选才用推荐。副标预选只供预览，未确认照旧专拆。换敌或方案变化须重新确认。开战原规则定标后，核对本场确认，向 `plan` 传明确主标 ID。原规则独占计点。第一档不动，第二档用当时事实调用一次 `decide`。失去资格才回主标原增量，替换时只给副标第一档，主副效果分开记。
- **空甲与发现**按[原设计](../../plans/2026-12-15-faith-discovery.md)区分资格和实际变化。护甲上限为正、余甲为零仍有资格。若副标为甲，该档用完，不补主标、不记发现。主标为空甲仍给第一档线索，第二档若真实削弱恢复可记发现。只按实战副标实际削弱首次登记，战败保留。演练、预览、回放不写发现。战记按各自单位列实际变化。[QA-Hunt-Split](../qa/未解决区/QA-Hunt-Split.md) 仅限战记表达与边界补核，不挡接入。

<a id="scout-block"></a>
## 2026-12-16 · P07-1V 与 L1-02 开发接入

[主线定向报告](../../reports/testing/2026-12-16-scout-and-block.md)。两个候选分别验收，默认关闭。本轮不放行正式战斗、正式角色牌或整阶段。

### [1V #1527](https://github.com/oZlUche/packsoudc/pull/1527) · 安德烈乌斯

代码 `2a4d9c97e`，交件 `8aa83e474`。藏身、选位、探头耗时及原结果回看可供开发使用。[QA-Faithless-Scout](../qa/未解决区/QA-Faithless-Scout.md) 限制首次掉血预测和依赖未知条件的提示。二线继续 [L2-01](https://github.com/oZlUche/packsoudc/pull/1532)，[L2-03](发布/P07-L2-03.md) 的四张单牌与先手判定照做。

1. **先看实际扣血的那一段。** 同一只包的连续 2×2 可用空格只赋予一次藏身。护甲、格挡和护盾之后，第一次仍要掉血的敌方直接命中最多抵 18。同一时刻多段按事件顺序处理，只挡其中第一段符合条件的命中。下一段照扣。持续伤害不消耗藏身，掉血照样结束先手。佯退按首次直接攻击首段判加伤，先手准备按每次自主命中之前是否已经掉血判定，两者各自判断。
2. **保留公开条件下的确定性试演。** 以基础计时为起点，公开且确定的开场效果、攻速、耐力、格挡与已生效的藏身都可参与。共用规则不等于读取完整实战信息。禁用概率触发、暴击和闪避，不取未来随机、隐藏阶段、真实战报或奖励。不得把随机选第一项当成已知目标。缺失信息或不确定目标可能改变哪一行，那一行就写「未知」。能独立确定的己方信息照列。可靠观察窗内没发生才写「前 4 秒内未见」。
3. 只报首动顺序、己方首次缺耐和**预计首次掉血**。按付款时的摆法与生效能力估算，首次命中全挡后继续往下看。标题用「按当前摆法估算开场 4 秒（不计随机效果）」。再看仍是当时的估算，布局变更要提示，不刷新、不再收费。重新开战按新布局重算。仅相邻、已知、未访问的普通战点可探。精英可作离线样例，不在地图开放。演练无需新增偷袭或佯退按钮。
4. 正式接入另核战前耗时和实际扣血顺序。使用同一份公开配置来源，不能为了命中预测而覆盖实战生成结果。免费「开战演练」只用于隔离练习，不能作为实局绕过耗时的入口。

### [L1-02 #1528](https://github.com/oZlUche/packsoudc/pull/1528) · 大地有效格挡

代码 `d82b3d9e5`，交件 `b7a66b2b4`。通过普通试用、双盾试摆、落点与战后归属主路径。一线继续 [L1-03](https://github.com/oZlUche/packsoudc/pull/1531)。[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 接战后证据缺口，[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 接特殊状态及组合验证。

1. 保留「当前有效格挡 X → 采用后 Y」和【为什么】。展开写清现在与采用后各由哪一面盾提供最高层，并列全列，同名带格位。「几面盾的格挡不相加，受击时只用最高的一层。」有战中修正补「加固、破绽等变化战时另算」。第三盾采用实际基础 9 的并列样本有效。
2. 拖动时只在最高值变化时补「有效格挡 X→Y（只算大地守护）」，最高不变仍保留传递去向。试用对照有合法目标时保留相等两数，帮助解释分配变了、最高没变。无目标不预告收益。
3. 战后第一行保留物品、格挡层前后值和大地贡献，第二行只报有证据的本场次数与点数。完整记录未归到该层写「本场没有用到这一层（未触发）」，缺归属写「这场的记录看不出是哪一层挡的」。缺编译不显示明细，不把无法确认写成零。明细不反推另一种摆法的胜负。

### [#1530](https://github.com/oZlUche/packsoudc/pull/1530) · 1T 与 1V 共用文件

[QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 由检验线复测。先分别保留 1V 的选牌扩展与修复线的净省金判定、组件可达性。只在下游候选按已核版本组合，不合并开发 PR。

- 足额用「已抵足，无需讨价」 / “Already covered.”；取整为零用「这次讨价省不了钱」 / “No savings on this offer.”；有收益用「用 1 次偷袭，少付 %d 金」 / “Use 1 ambush to save %d gold.”。自动关时把原因留在状态行，去掉重复提示，按钮同步取消选中。
- 选牌后让牌名、预览和「就选它 / 取消」一起可见，允许局部滚动到带牌名的确认区。取消返回原牌与原滚动位置。不能自动确认或遮挡替换选择。

<a id="faithless-choice"></a>
## 2026-12-16 · P07-1T 无信者首次质变

[#1519](https://github.com/oZlUche/packsoudc/pull/1519) 代码 `623894f38`，交件 `004c22148`。[独立验收](../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md)通过演练选位与有收益的抵价。只准接入开发候选。二线继续 [1V](https://github.com/oZlUche/packsoudc/pull/1527)，一线按 [L1-04](发布/P07-L1-04.md) 接实局。

1. 讨个价必须让玩家实际少付金币。比较同一托盘、同一谈判状态下开启前后的应付。省 0 金不能开，显示「已抵足，无需讨价」或对应的无抵价原因。省 5 金就写「用 1 次偷袭，少付 5 金」，玩家可自行决定。原价 30、陶俑 18、谈判多抵 7，允许讨价，超出的 7 不找零。两件各 18 已足额，保留偷袭。换物后若不再省钱自动撤销，随后重新缺钱也不自动开启。
2. 只跟随现有求饶天平。普通与精英有合法报价才生效，同一事件含猎手的合并报价只算一次。核心或搜索不额外开价。按现有托盘资格和正估值判定普通实物，不另限品质。锁住、钉住、非空包不可放。碎损取折后估值。同价按放入先后只选第一件，取下再放排末尾，读回保持顺序。
3. 认可当前演练的简短说明。未实装的六张保留「仅看规则」。01S4 正式名「佯退」，演练缺字期间可用「假退」，同一 ID。后续按角色表逐项接入。
4. [QA-Faithless-Choice](../qa/未解决区/QA-Faithless-Choice.md) 只限制零收益扣次路径与相关展示交付。其余开发继续。

<a id="earth-avoid"></a>
## 2026-12-16 · P07-L1-01 万神院下次暂避

[#1525](https://github.com/oZlUche/packsoudc/pull/1525) 代码 `083649ef1`，交件 `8996e5d9f`。[独立验收](../../reports/testing/2026-12-16-faithless-choice-and-earth-avoid.md)通过真实出征、普通发牌、重选与续局主路径。允许 [L1-06](发布/P07-L1-06.md) 复用一次性排除和缺省字段约定。一线继续 [L1-02](发布/P07-L1-02.md)。

1. 主动移除后的补牌沿用原抽法，不再排除暂避牌，不耗重选次数。暂避只作用于符合条件的普通发牌与主动重选，短池只暂停这一批。移除不是一次额外重选。
2. 保留「下次暂避」、预告「本趟尽量避开这张牌，其他选项也可能变化」、失败提示「没能保存，账号没有改动」与重试。前置提示可用「不能暂避：%s还要先拿到它」，代入依赖当前牌的后续牌名。
3. 三种说明都保留，每批至多一条。生效时提醒其他选项也可能变化，短池时明确本批暂不避开以保留足够选项，原本无资格则明确本批本就不可选。未配置、受保护特殊批、离开后不沿用上一批说明。
4. [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 续核特殊批次、偏好独立及图形工具。保留默认关闭，未放行整阶段。

<a id="earth-drag"></a>
## 2026-12-16 · P07-1U 地图背包落点预览

[候选 #1523](https://github.com/oZlUche/packsoudc/pull/1523) 代码 `8f82ed584`，交件 `f33429e46`。[主线实测](../../reports/testing/2026-12-16-earth-drag.md)通过同一棋盘单件空位移动、旋转、取消和分担战报对照。只放行开发接入，默认开关仍关闭。

1. 四项文案保留。行首「大地守护·」后紧接来源盾名。「自身」只指这一来源，拖走接收者也不改变指代。额外格挡正数写加号，零写 0。当前规则没有接收者且排除休眠限制就能选中邻盾时写「相邻的盾在休眠」，其余无目标情形沿用「没有相邻的出战盾」。
2. 接收者改变时，分列谁失去、谁获得。同名带格位。没有可靠原位置的顶出件不预测，保留原操作。数值只解释本来源对各盾的贡献。最高格挡与实际挡下多少按 [L1-02](发布/P07-L1-02.md) 分开显示。
3. 一线继续 [L1-01 #1525](https://github.com/oZlUche/packsoudc/pull/1525)。L1-02 从原定 1R 起步，按[清单](https://github.com/oZlUche/packsoudc/blob/f33429e46c41157e95078df00aac012dfb861254/docs/collaboration/推进/2026-12-16-claude-1-P07-1U-earth-drag.md)取 1U 增量。L1-06 若已通过 L1-02 带入，只核对一次，不重复注册拖动通知。1S 的挑战待接项保持不变。

[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 接手复杂布局及跨入口补验，无需暂停其他开发。真人拖动与实机单列。

<a id="earth-run"></a>
## 2026-12-16 · P07-1S 出征主路径与神坛措辞

[#1518](https://github.com/oZlUche/packsoudc/pull/1518) `e99b51927` 的[同趟主路径](../../reports/testing/2026-12-16-earth-run.md)通过，允许 [1U](https://github.com/oZlUche/packsoudc/pull/1523) → [L1-01](发布/P07-L1-01.md) 继续。1O 尚未接入，暂不签整单。由 [L1-06](发布/P07-L1-06.md) 直接取 1O 增量，按[入口裁定](#pick-challenge)完成同一候选的切换验证。无需切回 1S 等返修。

- 神坛确认前，当前确实生效才写「改信后，本趟的【分担防护】停止生效。」英文用 “Changing faith ends [Share the Guard] for this run.”
- 已发现时另写「发现记录和偏好保留。再奉大地时仍需手动选用。」英文用 “Your discovery and preference are kept. Choose it again when you return to Earth.” 不承诺开局必发，不开启未设置的偏好。未发现不写保留。
- 新出征不沿用旧局改信提示。当前有效提示照常保留，选牌期间出生点提示让位。显示核对归 [QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md)，神坛归 [QA-Earth-Convert](../qa/未解决区/QA-Earth-Convert.md)，窗口和挑战归 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。

<a id="pack-pool"></a>
## 2026-12-15 · 质变试摆与出征暂避

[核心实测](../../reports/testing/2026-12-15-earth-pack-and-pool.md)通过两个独立候选。[1R #1515](https://github.com/oZlUche/packsoudc/pull/1515) `f56dd6229` 可接 [1S](发布/P07-1S.md)，普通借盾与本局试摆入口继续互斥。[1Q #1512](https://github.com/oZlUche/packsoudc/pull/1512) `713b71b94` 通过隔离演练，不开放正式禁用或存档字段。

1. 暂避取一个普通可选项作为试验上限。**先过滤，再按原权重抽一次**。排除符合资格的牌会改变其他牌的抽取区间，即使默认结果没有它，结果也允许变化。不先抽再换。无配置、本批无资格或暂停时，从相同状态出发必须保持原结果和随机消耗。
2. 准备页保护静态前置。每批另核保底、最后一张、短池和指定质变。旧配置遇到新增保护不突破限制。普通牌「甄选」可暂避，它触发的专门选牌批次受保护。质变、初种、通用回退和改信补选都走原路。确认离开大地后本趟停用，不恢复、不带给新神，不改正式改信次数。
3. 保留默认、下次出发、本趟三层。建议写「本趟尽量避开这张牌，其他选项也可能变化」「本批暂不避开，保留足够选项」，英文可用 “Avoid this card when possible. Other choices may change.” 和 “Kept this time to leave enough choices.” 原本无资格写「本批原本就不可选」，不要暗示已预知默认抽取结果。
4. 认可正式接线时传入仅当次发牌或重选有效的排除项。不得持久化临时过滤、借用永久移除列表或改写已发批次。快照与偏好分离。演练直接给经验和调用改信只作受控输入，正式接线另派。

[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 接后续非空批次、窗口和读档差异。当前不影响 [1S](发布/P07-1S.md) → [1U 背包落点](发布/P07-1U.md)、[1T](发布/P07-1T.md) → [1V 藏身与探头](发布/P07-1V.md)。

<a id="pick-challenge"></a>
## 2026-12-15 · 选牌借盾和双盾挑战

[1P #1508](https://github.com/oZlUche/packsoudc/pull/1508) `a26dcbe62` 与 [1O #1509](https://github.com/oZlUche/packsoudc/pull/1509) `690fecb9e` 各自通过[核心实测](../../reports/testing/2026-12-15-earth-pick-and-challenge.md)。允许接入 [1S](发布/P07-1S.md)，合流版待验。两线继续 1R → 1S、1Q → 1T，不用回旧卡单独改文案。

1. 1P 保留标题中的「不影响本局」，说明缩为「两面盾只供试摆，不计发现。实际效果看选牌页的当前装备。返回或按 Esc 继续选牌。」英文可用 “These shields are for practice only and won’t count as a discovery. Check the card screen for the effect on your gear. Use Back or Esc to return.” 发现后再进也不借此改偏好。
2. 1O 保留 A、B 标识、问题和按实际差值解释的措辞。打开目标时可选 A 作提示来源，不自动给示例。只有达成后主动点「再试一种摆法」才回到初始布局，保留题目和试用开关。打开、收起或达成时都保留玩家摆法。
3. 允许万神院双盾与 1C 免费页自选挑战。模拟远征、普通选牌借盾和质变背包试摆都不出题，避免干扰当下的选牌决定。

[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 与 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 接手显示与切换边界。[QA-Entrust-Stack](../qa/未解决区/QA-Entrust-Stack.md) 仅暂缓托付格内封存与草稿混堆路线放行，其余包裹与赐福开发继续。

<a id="altar-review"></a>
## 2026-12-15 · 神坛改信预览

[1N #1505](https://github.com/oZlUche/packsoudc/pull/1505) `bdb61f683` · [主线核心实测](../../reports/testing/2026-12-15-earth-altar-preview.md)。正常路线通过，允许一线接入 [1S](发布/P07-1S.md)。原开关、现行无信者限制和其他神之间的一步改信不变。

1. 保留「查看改信」「改信前先看取舍」「确认改信」「重新查看」「取消」。每趟限一次的提示要和确认键同时可见。补选只列次数和先后，英文可用 “Redraws in order” 加两类各自数量，避免缩写和单复数问题。
2. 未变化的物品只写总件数，不逐件列名。统称「保留物品 N 件 / Items kept · N」。失效效果、消失物与作废选择必须单列，重复同名同状态可合计，不能把补选结果提前展示。
3. 同意取消后还给打开前可见、有效且仍属于同一页面的控件。原来无焦点就不强行聚焦石签。旧页面离开后不抢新页焦点。预览过期必须重新查看后才能确认。

[QA-Earth-Convert](../qa/未解决区/QA-Earth-Convert.md) 接手旧神坛回调边界、文案和显示核验。仅限制对应异常与显示范围，不阻塞其他接线。二线 [1T](发布/P07-1T.md) 仅做隔离的无信者选择演练。

<a id="memory-layout"></a>
## 2026-12-15 · 1F 跨趟发现与 1M 质变试摆

[独立测试与覆盖边界](../../reports/testing/2026-12-15-earth-memory-and-layout.md) · [一线续单](发布/README.md#claude-1)

**[1F #1502](https://github.com/oZlUche/packsoudc/pull/1502) `5a9e80cba` 通过核心交接。** 同意万神院底部一行、首次发现和选用块的现有中英文。保留「奉大地时在选牌处给出」，默认关。分担会改变两件装备各自的格挡，换了装备后未必还想用。开关只让下趟出现邀请，出发不自动生效。玩家明确选用才在本趟生效，跳过只管本次，下次普通选牌可再问。已选用后不重复邀请，改信失效。发现保留，关闭推荐不抹掉知识。合流时复用 [1E](#trial-and-draw) 的未答、过期和同批重选规则。[QA-Earth-Discovery](../qa/未解决区/QA-Earth-Discovery.md) 和 [QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 保留原范围。

**[1M #1504](https://github.com/oZlUche/packsoudc/pull/1504) `5e472c5ac` 通过独立窗口交接。** 允许 [1R](发布/P07-1R.md) 在 1P 有可测提交后直接接线。保留地面物品变化即失效、暂存挤出、换牌保留布局及返回丢弃。升级牌写本次新增量，避免把已有增益再加一次。保留「只试摆，返回后再选牌」及无按件数值时引导看牌面的说明。基线没有单独领悟记录，当前接受整局对照，正式合流对照已启用的发现和偏好。选中态和隔离边界见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。

<a id="parcel-held-candidate"></a>
## 2026-12-15 · P06 待核重访和中断恢复的候选选择

核对 [#1503](https://github.com/oZlUche/packsoudc/pull/1503) `65d63a944` 包含 [#1466](https://github.com/oZlUche/packsoudc/pull/1466) `1caf41a4a`，与修复代码 `b5a9bd650` 在 docs 外无差异。主线检查了恢复及重访入口。引用排查线 [#1507 的双槽及取空复测](../../reports/testing/2026-12-15-qa-held-recheck.md)，本轮未重跑返修用例。

- 允许该修复版本作为 [P06-6](发布/P06-6.md) 的 4 r2 整合来源。仅在此版本认可 C7 待核拒绝重访与合法空箱重访、C10 来源冲突及错号保源和一致时补完的证据。对应 [QA-Recovery-Identity](../qa/已复测/QA-Recovery-Identity.md) 与 [QA-Parcel-Box-ID](../qa/已复测/QA-Parcel-Box-ID.md)。
- #1466 原头仍按[此前限制](#parcel-held-gate)处理。最终候选必须含修复并重新核对同一 SHA 的检验结论。P05 前置、旧档迁移和全阶段放行不变。

<a id="trial-and-draw"></a>
## 2026-12-15 · 1E 局内试用与 1L 禁用对照

[主线核心实测及限制](../../reports/testing/2026-12-15-earth-trial-and-draw.md) · [接单顺序](发布/README.md)

**[1E #1494](https://github.com/oZlUche/packsoudc/pull/1494) `77cf03179` 通过局内试用交接。** 接受现有中英文标题、试用与跳过键、当前代价说明和首次反馈。护板横放的实际格位有效。直接选牌只结束本次机会，未点跳过就不交 skip。显式跳过只压住同一次普通选牌，重选或收起再开不重发。两种情况均保留下次机会，旧确认均失效。试验开关按出发时快照执行，在途中切换不补发也不撤销，继续存档不重新取设置。改信失效和远征结束清理仍生效。

[QA-Earth-Discovery](../qa/未解决区/QA-Earth-Discovery.md) 补自然战斗、经验及未答边界，[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 沿用分栏安排。1F 跨趟发现与偏好另验。允许 [1P 普通选牌借盾](发布/P07-1P.md)，[1R 质变试摆入口](发布/P07-1R.md) 待 1M 与 1P 均交件。

**[1L #1497](https://github.com/oZlUche/packsoudc/pull/1497) `6751ed841` 通过演练交接。** 只读限制指不能试抽或改动已发候选。可在左栏调整临时草稿看范围，保留只读原因和禁用的试抽键。有结果时不能再点首抽，收起不刷新。接受两行样例键、英文短名、默认与暂时禁用两栏、结果仅适用样例及拒绝重选文案。两边都能重选才各扣一次。

[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 补科技重选与显示边界。允许 [1Q 出征前配置演练](发布/P07-1Q.md)。正式禁用数量、账号偏好写入及正式牌池开启另定。

<a id="parcel-held-gate"></a>
## 2026-12-15 · 中断恢复与待核重访的放行范围

依据[检验线 #1500](https://github.com/oZlUche/packsoudc/pull/1500) 在 [#1466](https://github.com/oZlUche/packsoudc/pull/1466) 代码 `1cb79155c`、交接头 `1caf41a4a` 的故障注入证据，扩大此前的局部限制。正常开启与同局正常重访的交接结论保留。C7 的待核重访、C10 的中断补完及删源暂不放行。正常界面触发尚未证实。

- [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)　待核时保留局外来源，旧请求、新请求和自动恢复均不得把争议容器交给玩家。不能只隐藏地图入口。
- [QA-Parcel-Box-ID](../qa/未解决区/QA-Parcel-Box-ID.md)　容器身份冲突时同样暂缓。编号匹配且合法取空的容器仍算已开，不能再生成一份物品。

修复与独立复测沿用两张原单。检验线给出同一合流版本的结果后再核对受限项。P07 两线照常开发。

<a id="parcel-joined"></a>
## 2026-12-15 · 4B 已接入开包流程

[#1466](https://github.com/oZlUche/packsoudc/pull/1466) `1cb79155c` [正常路线已核](../../reports/testing/2026-12-15-parcel-join-and-pair.md)。保留「继续搜索」。本轮其他入口沿用「回到这个点」，无需逐类加按钮或按节点类型猜测。只有实际恢复目标确定时才适合写出具体动作。当前落点限定搜索点，尚无自然商店或战利品同屏证据。遇到确实能并存的路线，再按实际恢复目标命名。

异常路径按[最新放行范围](#parcel-held-gate)执行。[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md) 补拆堆、托付和原请求边界。1E 继续，无需再接一次 4B。P06-6 仍按原交付依赖。

<a id="pair-entry"></a>
## 2026-12-15 · 1K 免费试摆入口

[#1491](https://github.com/oZlUche/packsoudc/pull/1491) `376914564` [入口与往返通过](../../reports/testing/2026-12-15-parcel-join-and-pair.md)。同意右栏顶部「再借一面盾」和「另开一份试摆 · 免费 · 无奖励」。返回或 Esc 回原单盾，拖动中 Esc 先取消拖动，标题栏关闭键结束整次试摆。缺定义时隐藏无效入口，已打开的单盾可继续。保留免费限制。[QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md) 补边界。二线按 1L → 1M → [1O 可选挑战](发布/P07-1O.md) 接续。

<a id="earth-footer"></a>
## 2026-12-15 · 战后反馈布局裁定

**1E 合流约定。** [QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 的分栏布局中，传递结果和首次发现同属右侧大地反馈，先展示防护变化，再展示首次发现。左侧保留原反馈。仅在接入分栏版时一起切换读取位置，1E 无需等修复或在旧基线上提前改接口。[#1494](https://github.com/oZlUche/packsoudc/pull/1494) 与 [#1499](https://github.com/oZlUche/packsoudc/pull/1499) 尚未合流，此处只定显示规则。

[QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md) 按[修复线提案](https://github.com/oZlUche/packsoudc/pull/1476#issuecomment-7748197561) A 为主、B 兜底。保留左侧原反馈、中央继续，右侧显示大地守护，溢出仅在本侧滚动。保留战记行数、字体、反馈详情与时间轴完整操作区。仅影响战后布局，1E 继续，修复和复测归检验区。

<a id="earth-convert"></a>
## 2026-12-15 · 1J 改信演练与后续接线

[二线 #1483](https://github.com/oZlUche/packsoudc/pull/1483) 代码 `9c4e7170c` 通过[主线核心验收](../../reports/testing/2026-12-15-earth-convert.md)。双向补选、取消、无信者与副本隔离通过本轮样本。保留神坛原拒绝文字和演练解释。当前试用可写「无信者本趟不能改信，质变位改抽通用牌」，只描述现行样本。[角色专属质变](../../plans/2026-12-15-faithless-character-cards.md)按独立设计另排。

[QA-Earth-Convert](../qa/未解决区/QA-Earth-Convert.md) 仅留特殊批次、锁定及发掘边界。允许二线继续 1K → 1L → [1M 本局试摆](发布/P07-1M.md)，一线按[队列](发布/README.md#claude-1)续接 [1N 神坛预览](发布/P07-1N.md)。未放行正式入口或整阶段。[QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md) 限制中断后自动完成及删源放行，正常开包接线可独立推进。

<a id="earth-events"></a>
## 2026-12-15 · 1D 战后传递与 1E 开工条件

[一线简报](https://github.com/oZlUche/packsoudc/blob/545b5f944/docs/collaboration/推进/2026-12-15-claude-1-P07-1D-earth-events.md) · [独立验收](../../reports/testing/2026-12-15-earth-events.md)。`545b5f944` 通过指定布局下的传递、即时重收和反馈内容核对。允许接 [1E](发布/P07-1E.md)。尚未证实正式背包自然触发，普通传递只给试用机会。

1. 认可「【大地守护】甲自得【格挡】+1，分给乙【格挡】+1」。同名盾沿用左上角从 0 起的坐标。试用生效后按实际贡献显示甲 0、乙 2，不沿用固定的 1 和 1。英文大号显示见 [QA-Earth-Facts](../qa/未解决区/QA-Earth-Facts.md)。
2. 认可节点、战斗种子加本趟场次区分同点再战。首次结算确定的档、远征、场次和双方身份随事件传给 1B，重放复用原键，不能按当前进度给历史事件重新编号。延迟和失效输入见 [QA-Earth-Discovery](../qa/未解决区/QA-Earth-Discovery.md)。
3. 不另设背包扩容任务。无缺格 7×6 限制的是 2×2 钢圆盾作支柱来源。[反击小盾](../../../data/authoring/items/riposte_buckler.json) 和 [铆接护板](../../../data/authoring/items/brass_plating.json) 都是 1×2，在[格挡清单](../../../data/authoring/balance/affix_rules.json)内。优先试窄盾作来源，钢圆盾可作接收者。保留真实[加高背架](../../../data/authoring/techs/board_rows.json)作第二条路线。沿用现有分层、发放和邻接规则，不要求玩家先升级。

一线先回 [#1466](https://github.com/oZlUche/packsoudc/pull/1466) 接 4B，交合流版本后从 1D 独立续接 1E。若包裹接线受阻，在原单记清暂停点后可先接 1E。修复与复测留检验线。

<a id="earth-choices"></a>
## 2026-12-15 · 大地质变选牌与换位

[1I #1474](https://github.com/oZlUche/packsoudc/pull/1474) 代码 `136e8e590` 的独立演练通过核心交接。[主线实测](../../reports/testing/2026-12-15-earth-choices.md)核对来回预览、一次确认、换位得失和重练。接受「本次演练不影响出征」，与 1H 统一，保留现有字集。文案较长时可滚动，确认后的变化和合计优先可见。选中态及有声操作补验沿用 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。不放行正式选牌入口或 P07 全阶段。

二线已接 [1J #1483](https://github.com/oZlUche/packsoudc/pull/1483)，随后接 [1K](发布/P07-1K.md) 和 [1L](发布/P07-1L.md)。允许在练习副本中实际抽取、重选，正式禁用仍未开放。

**P06 局部限制。** 据 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md) 对 `f48f31ad9` 的新证据，装箱不全、原件或凭据无法核实的开启和恢复暂不放行。一线正常接线与大地开发继续。

<a id="parcel-delivery"></a>
## 2026-12-15 · 开包交件及两线合流决定

[一线简报](https://github.com/oZlUche/packsoudc/blob/f48f31ad9/docs/collaboration/推进/2026-12-15-claude-1-P06-4-r2-open-parcel.md)与[二线记录](https://github.com/oZlUche/packsoudc/blob/4b2697a42/docs/collaboration/推进/工作中/claude-2/P06-4B-r2.md)分开接收。[亲测记录](../../reports/testing/2026-12-15-parcel-handoff.md)确认一线样本开包、重访的数量变化。二线判定沿用已核代码 `bcff21965`。未验合流，未放行 P06。

1. 有明确可恢复的操作就写操作名，例如「继续搜索 / Resume search」。只返回节点时保留「回到这个点」。仅回滚已确认且原包仍在时说「没能开启，包裹还在原处。」旧请求用「包裹状态已变化，请重新查看。」待核用「正在核对包裹，暂时无法开启。」中英一致，均不暗示包内物品。
2. 调查保留偏心虚线圈，不叠加方位文字或精确地点。结案接受两行悬停，标明地点与已知风险，不承诺安全。
3. 需要合流版本。[1D](发布/P07-1D.md) 交件后回 [#1466](https://github.com/oZlUche/packsoudc/pull/1466) 追加提交，按[接线要求](发布/P06-4.md#join-4b)完成。二线无需重开 4B。
4. 允许先写局内、再写局外。首写前留下可核对的事务依据，完成前不展示、不允许取物。中断后在任何访问前对照两侧事件、原件、容器和提交进度，证据完整才补完。仅有 opened 标记不能删包。失败恢复到一致的开启前状态，无法确定则暂缓该笔，不能让两份同时可用或从历史补发。

**二线凭据期限。** 按存档槽、本趟、本图保留至本局结算持久化且跨文件事务已处理完。取空仍保留空容器身份，容器缺失不能当作取空。清理后不累积历史凭据，换局不能复用。原件核验范围见 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)，原有局部限制不变。两线继续按[发布区](发布/README.md)接续。

<a id="parcel-clues"></a>
## 2026-12-15 · 协会线索分级

[#1466](https://github.com/oZlUche/packsoudc/pull/1466) `085ff7045` · [独立报告](../../reports/testing/2026-12-15-parcel-clues.md)。默认静默、调查只画大致范围、结案标点并说明已知相邻风险、确认前不显示内容，以上样本通过。保留「附近未见战斗」这类措辞，不能保证附近安全。调查圈只作方向提示，不随悬停收窄到单点。

[QA-Recovery-Hints](../qa/未解决区/QA-Recovery-Hints.md) 补核提示时序与返图，范围仅限相关显示。一线照常按 [4](发布/P06-4.md) 接入二线判定，交自然到点和搜索、开包并存的路线。本轮未验两线合流，不放行阶段。

<a id="parcel-open-handoff"></a>
## 2026-12-15 · 结算四问与首次开包

[主线报告](../../reports/testing/2026-12-15-parcel-open.md) · [一线简报](https://github.com/oZlUche/packsoudc/blob/94b846a8d/docs/collaboration/推进/2026-12-15-claude-1-P06-3-r2-map-parcels.md) · [二线交件](https://github.com/oZlUche/packsoudc/blob/1af31bd72/docs/collaboration/推进/工作中/claude-2/P06-4A-r2.md)。3 r2 `94b846a8d` 正常结算与 4A `acf012d8d` 选点通过开发交接。以下答复适用于 4 和最终整合。

1. 试玩切片使用独立存档，本轮不参与正式包裹。教程同样排除，原有结算收益不变。
2. 制式券和精锐券按券夹资源处理。战败时仍在棋盘上且未获保护的券列「不可保留」，不进包、不额外入账。保留正常带出、既有合法保护和券夹余额。未新增金钱掉落。
3. 沿用「已保住 / 遗失 / 不可保留 / 去向待核实」四组。遗失行只列物品和数量。保留托付、牺牲和回架原因，不提前承诺找回、提示位置或暗示次数。未确认归属不得列为确定遗失。
4. 战败写入失败可以保留最近有效的局内档。内存可暂存待重试结果，不能当作已经到账，也不能由无关保存静默提交。重试同一笔或回到最近一致存档，不能同时保留两套可用收益。主动开包失败仍应保留原包且不展示内容。写入与明细边界见 [QA-Loss-Ledger](../qa/未解决区/QA-Loss-Ledger.md)。

**局部暂停**。[QA-Recovery-Switch](../qa/未解决区/QA-Recovery-Switch.md) 仅暂停无法证明未取的旧记录迁移和领取，含已迁入的同类疑项。保留原始证据及合法收益，不影响新档、来源明确的实物及无关玩法。混合冲突沿用 [QA-Loss-Conflict](../qa/未解决区/QA-Loss-Conflict.md)。

**并行继续**。[#1466](https://github.com/oZlUche/packsoudc/pull/1466) `98877242d` 已独立跑通六趟样本和双语确认。[#1464](https://github.com/oZlUche/packsoudc/pull/1464) `bcff21965` 首次、重访和过期请求纯判定可交接。真实组合尚未验证。异常恢复与内容完整性归 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)。一线按 [4](发布/P06-4.md) 接入，二线交出模块和简报即可转 [1I](发布/P07-1I.md)，不等一线、检验或开发合并。未放行 P06。

<a id="parcels-r2-core"></a>
## 2026-12-15 · 按图结算与落点预验

[主线定向报告](../../reports/testing/2026-12-15-parcels-r2-core.md)。两个开发中提交独立运行，正常路线可继续接入。保留原分工与交接顺序，不等待局部补验。尚未验收主动开启或放行 P06。

- 一线 [3 r2](https://github.com/oZlUche/packsoudc/pull/1454) `d0d26b5ef`，已测 C5 正常替换和隔离及 C8、C10、C11 部分。按 [4](发布/P06-4.md) 接续真实地图与存读。混合冲突仅暂停该类覆盖，见 [QA-Loss-Conflict](../qa/未解决区/QA-Loss-Conflict.md)。明细、原件和旧档范围分别见 [QA-Loss-Ledger](../qa/未解决区/QA-Loss-Ledger.md)、[QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)、[QA-Recovery-Switch](../qa/未解决区/QA-Recovery-Switch.md)。
- 二线 [4A r2](https://github.com/oZlUche/packsoudc/pull/1456) `acf012d8d`，C6 纯选点可交接。按 [4B](发布/P06-4B.md) 接续首次开启和同趟重访判定。未开不能透露内容，完成持久提交才消耗。维持现有货币范围。

<a id="earth-preview-bags"></a>
## 2026-12-15 · 大地练习预览与包架领取交接

[主线实测](../../reports/testing/2026-12-15-earth-preview-bag-ui.md) · [两线顺序](发布/README.md)。仅对下列范围确认交接，不放行阶段或合并开发候选。

- [P07-1H](https://github.com/oZlUche/packsoudc/pull/1447) `9a5cf650c` 练习预览通过。保留一次只对照一张，关闭即弃，不能写入正式禁用或改变实际抽牌。补验见 [QA-Earth-Preview](../qa/未解决区/QA-Earth-Preview.md)。二线已接 [4A r2](https://github.com/oZlUche/packsoudc/pull/1456)，随后做 4B。
- [P06-2A](https://github.com/oZlUche/packsoudc/pull/1442) `876508d0f` 领取入口和预告可交接。原始下限 0 属于任意位，可出两只新包；原始下限大于 0 的那一件排除两只，降档也不例外。保留 P04 行为。来源默认关。启用正式来源后停三只试验配发，旅人的旧背包从包架领，已有不再发。回收不明旧物前保留实物，不能据此补发第二只。
- 双匣保留可见数字 1 和文字说明，绿色只作辅助。建议「只有标着 1 的牺牲匣生效。当前可保住 {数量} 件，战败时消耗此匣。」空匣明确写「当前没有可保护的物品，战败仍会消耗此匣。」按实物更新，编号不代表优先级可配置。
- 仅投放、异常档和对应布局交 [Access](../qa/未解决区/QA-Bag-Access.md)、[Save](../qa/未解决区/QA-Bag-Save.md)、[Departure-Funds](../qa/未解决区/QA-Departure-Funds.md)。一线已接 [3 r2](https://github.com/oZlUche/packsoudc/pull/1454)，随后做 4，遵守[成功开启前不透露内容](发布/P06-4.md#recovery-copy)。钱包仍按已发布卡排除。

<a id="parcel-r2"></a>
## 2026-12-15 · 每图一包取代旧追索与独立重建

作者已确认 [#1449](https://github.com/oZlUche/packsoudc/pull/1449) 的方向。以 [P06 新标准](P06.md) 和[两线任务](发布/README.md)为准，覆盖 #1446 及下方旧裁定。每图一包，不限次，同图再败覆盖，主动开启成功消耗，取消独立重建。未落实到游戏，不能视为第二轮通过。

- 关闭试验仍能找回已有合法包。已结束旧局不能永久占位，来源不明先隔离，保留原始证据。见 [Switch](../qa/未解决区/QA-Recovery-Switch.md) 和 [Identity](../qa/未解决区/QA-Recovery-Identity.md)。停止旧 [末次提示](../qa/未解决区/QA-Recovery-Hints.md) 和[重建专项](../qa/未解决区/QA-Rebuild-Integration.md)，保留处置、回滚和占用检查。
- [P06-2A](https://github.com/oZlUche/packsoudc/pull/1442) `b6ab4af23` 开发中预验。旧包领取、预告和普通搜索样本可继续。仅任意主抽可加入新两包，正数保底排除。投放待 [QA-Bag-Access](../qa/未解决区/QA-Bag-Access.md)，一线交件后直接接 3 r2。
- [P07-1G](https://github.com/oZlUche/packsoudc/pull/1435) `b6c26f88d` 双盾提示核心通过。截图收尾待 [QA-Earth-Hint-Shot](../qa/未解决区/QA-Earth-Hint-Shot.md)，不影响二线交 1H 后接 4A r2。
- [定向实测与未覆盖范围](../../reports/testing/2026-12-15-parcels-and-shield-hints.md)。无阶段放行，未合并开发候选。

## 2026-12-15 · 追索接入重建资格，确认玩家提示时机

- [#1418](https://github.com/oZlUche/packsoudc/pull/1418) `06ca6380d` [正常追索及只读资格交接通过](../../reports/testing/2026-12-15-recovery-rebuild-join.md)。开发设置切换见 [QA-Recovery-Switch](../qa/未解决区/QA-Recovery-Switch.md)，处置后资格见 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)。维持交易限制。一线继续 [2A](https://github.com/oZlUche/packsoudc/pull/1442)，交件后依[原顺序](发布/README.md#claude-1)续接。
- [QA-Recovery-Hints](../qa/未解决区/QA-Recovery-Hints.md) 只影响寻物和结算提示。[设计裁定](发布/P06-4.md#recovery-copy)保留剩余机会，进图后才告知本趟结果。没有线索时轻提示，不打断操作。最后机会只在本趟确实能取时显示。拾取后仍可托付。修复与复测留在检验线，不阻塞 2A。
- [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md) 的[历史到期裁定](发布/P06-5.md#recovery-history)只限制去向无法确认的原件。保留旧记录及已结算收益，不恢复追索、不自动补偿。其他新遗失独立判定。

## 2026-12-15 · 追索线索交重建，二线续排两项练习

- **一线。** [#1413](https://github.com/oZlUche/packsoudc/pull/1413) `81de694e5` [正常落图、扣次、协会线索与消标通过](../../reports/testing/2026-12-15-recovery-hints.md)。末次说明与首次显示交 [QA-Recovery-Hints](../qa/未解决区/QA-Recovery-Hints.md)，不挡正常路线。请更新 4 的简报和 PR 旧版说明，直接同步到 [5](发布/P06-5.md)。[5 的资格简报](https://github.com/oZlUche/packsoudc/blob/48aa5d950/docs/collaboration/推进/2026-12-15-claude-1-P06-5-rebuild.md)沿用已核代码，真实交易条件不变。缺制造服务先接 [2A](发布/P06-2A.md)。
- **二线。** [1C 简报](https://github.com/oZlUche/packsoudc/blob/c27e3c020/docs/collaboration/推进/工作中/claude-2/P07-1C.md)补证据，原结论有效。重置布局可保留可见的试用开关，提示随当前状态重算，关闭练习不带入正式局。[1G 认领与续排请求](https://github.com/oZlUche/packsoudc/pull/1435)已收到。按[发布区](发布/README.md#claude-2)接 1H、[1I](发布/P07-1I.md)、[1J](发布/P07-1J.md)。只验证现有机制的可玩练习，不开放正式改信扩展或新领悟。

## 2026-12-15 · 装备重建资格与双盾练习

[主线定向实测](../../reports/testing/2026-12-15-rebuild-earth-demo.md) · 已按代码版本核验。开发简报如只补证据，直接接续，不重复跑同一版本。

- **一线。** [3B](https://github.com/oZlUche/packsoudc/pull/1420) 已交，代码未变。[5](https://github.com/oZlUche/packsoudc/pull/1418) `e0fc7c49b` 已接 5A。正常资格说明、新旧登记共存及存读通过，真实待领和连续追索见 [QA-Rebuild-Integration](../qa/未解决区/QA-Rebuild-Integration.md)。[QA-Rebuild-Trail](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7739319215) 涉及的可疑扣次不得证明永久损失。维持交易限制，继续 [4](发布/P06-4.md) 正式次数和地图线索。无需等修复或制造联调。
- **二线。** [1C](https://github.com/oZlUche/packsoudc/pull/1427) `a7ba4500b` 免费试摆与模拟远征通过。分担只改变两面盾的分配，试用产生实际增益后才在演练档发现。开局偏好与正式存档相互隔离。可按 [1G](发布/P07-1G.md) 接续。提示需区分邻盾最终额外格挡（示例 +2）和相对原规则的增量（+1）。[1H](发布/P07-1H.md) 仍从独立基线起步，实战交一线。

## 2026-12-15 · 战败明细与自然领悟交接

[主线定向报告](../../reports/testing/2026-12-15-loss-ledger-discovery.md) · 仅就以下路线继续开发，不放行整个阶段。

- **一线。** [3B](https://github.com/oZlUche/packsoudc/pull/1420) `72f65e6a7` 普通战败分组、展开收起与中英三档长清单通过。合流显示和真实满仓路径见 [QA-Loss-Ledger](../qa/未解决区/QA-Loss-Ledger.md)。交简报后回 [5](发布/P06-5.md) 接 5A 和资格说明，不等补验。
- **追索边界。** 依 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md) 及 [检验补充](https://github.com/oZlUche/packsoudc/pull/1426)，原件处置限制覆盖卖出、合成、熔铸和消耗原件的附魔。相关原件及其衍生产出的交易、重建资格暂不放行。独立资格展示继续，无法确认时不开放交易。 [修复候选 #1428](https://github.com/oZlUche/packsoudc/pull/1428) 待独立复测。针对 [QA-Loss-Conflict](../qa/未解决区/QA-Loss-Conflict.md)，战败与撤离均须明确提示“结算暂缓，本局尚未入账”，不展示已兑现结果。显示交 [QA-Loss-Ledger](../qa/未解决区/QA-Loss-Ledger.md)。
- **二线。** [1B 简报](https://github.com/oZlUche/packsoudc/blob/57532ec9f/docs/collaboration/推进/工作中/claude-2/P07-1B.md) 的 `16f0c2e7d` 通过规则交接。[1C](https://github.com/oZlUche/packsoudc/pull/1427) 已认领，练习记录随演示退出销毁。正式存读按 [1F](发布/P07-1F.md) 复用近期结算记录，以真实开局及同档在途状态拒绝过期重放，不无限保存历史。冲突事件仍见 [QA-Earth-Discovery](../qa/未解决区/QA-Earth-Discovery.md)。演示交件后接 [1G](发布/P07-1G.md)、[1H](发布/P07-1H.md)。

## 2026-12-15 · 自然领悟、二线续排与重建输入

[定向报告](../../reports/testing/2026-12-15-p07-discovery.md) · 仅作开发交接。

- **二线。** [1A](https://github.com/oZlUche/packsoudc/pull/1416) 只补简报，沿用原验收。[1B](https://github.com/oZlUche/packsoudc/pull/1423) `fd6887a64` 普通传递、跳过、下次接受、实际增益、战败保留及偏好切换的事件序列通过。发现前走试用邀请，发现后按开局偏好走可选入口，不能只凭开启偏好自动生效。正式战斗、跨局存读仍由一线接入。[QA-Earth-Discovery](../qa/未解决区/QA-Earth-Discovery.md) 只保留冲突事件与过期写入的放行限制。
- **接续决定。** 1B 交简报后接 [1C 演示](发布/P07-1C.md)，再接 [1G 按需提示](发布/P07-1G.md) 和 [1H 牌池练习](发布/P07-1H.md)。1H 可独立提前做。仅试一张普通牌的排除效果，不调整真实抽取和出征配置。
- **一线。** [5 第一步](https://github.com/oZlUche/packsoudc/pull/1418) `6b01b44b6` 可交占用输入，接 [5A](https://github.com/oZlUche/packsoudc/pull/1414) `57c011f45` 无需等制造服务。组合测试交 [QA-Rebuild-Integration](../qa/未解决区/QA-Rebuild-Integration.md)，未放行真实交易。依 [#1422](https://github.com/oZlUche/packsoudc/pull/1422) 维持 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md) 和 [QA-Recovery-Legacy](../qa/未解决区/QA-Recovery-Legacy.md) 对相关原件追索和重建的限制。按[重建卡](发布/P06-5.md)保留未确认状态，正常路线继续。

## 2026-12-15 · 同章追索基础路线、重建资格与双盾预览

[主线定向报告](../../reports/testing/2026-12-15-p06-recovery-eligibility.md) · 本次仅作开发交接，P06 与 P07 均未整体验收放行。

- [P06-4 #1413](https://github.com/oZlUche/packsoudc/pull/1413) `9d505ca00` 同章放置、读档、拾回后撤离、再败和再托付通过。对照 [4B 复测版](https://github.com/oZlUche/packsoudc/pull/1417) `716557d78` 的隔离组合也通过，原候选仍用临时规则。[接线与协会提示决定](发布/P06-4.md)适用于原卡。旧档与原件归属疑点见 [QA-Recovery-Identity](../qa/未解决区/QA-Recovery-Identity.md)，仅暂停相关原件的最终放行和重建。
- [P06-5A #1414](https://github.com/oZlUche/packsoudc/pull/1414) `57c011f45` 资格规则通过，已[交给一线](https://github.com/oZlUche/packsoudc/pull/1418#issuecomment-7736665409)。[3B](https://github.com/oZlUche/packsoudc/pull/1420) 到交接点后恢复 [5](发布/P06-5.md)，以真实占用调用 5A。无新增科技门槛。交易仍需可测的 P05 制造服务。
- [P07-1A #1416](https://github.com/oZlUche/packsoudc/pull/1416) `e579724fd` 双盾预览定向通过，限格挡重新分配。交件后续接 [1B](发布/P07-1B.md)，仅补简报不重复测试。实战、领悟与跨局保留分别验收。

## 2026-12-15 · P06-2、3、4B 开发交接与追索接线

[主线定向报告](../../reports/testing/2026-12-15-p06-loss-window.md) · 三个候选的正常路线支持继续开发。尚未放行 P06 全阶段。

- **保护与遗失。** [#1403](https://github.com/oZlUche/packsoudc/pull/1403) `5b83712af` 与 [#1407](https://github.com/oZlUche/packsoudc/pull/1407) `e123155b5` 已跑保护、遗失和筛选。确认已接 `f263125d3`。初试采用现有可配置名单，稀有及以上的武器、盾、防具允许包含独一装备，排除禁止随机来源的专属件。已有行囊不覆盖，独有占用持续到确认解除。数量不作验收常量。
- **归属冲突。** [QA-Loss-Conflict](../qa/未解决区/QA-Loss-Conflict.md) 限异常结算，保留可恢复状态，不判永久损失，不发补偿或副本，不设额外领奖入口。正常无候选、已有记录和同章追索继续。战败逐件解释交新卡 [P06-3B](发布/P06-3B.md)，不打断 4。
- **追索期限。** [#1408](https://github.com/oZlUche/packsoudc/pull/1408) `cd516c654` 正常窗口可接 [#1413](https://github.com/oZlUche/packsoudc/pull/1413)。新遗失记录尚未落图，窗口从 waiting 开始。末次放置后余零仍能取，未取离章才到期。见 [4 的字段映射](发布/P06-4.md)。[QA-Window-State](../qa/已复测/QA-Window-State.md) 所列矛盾终态不放行，不能据此重建。二线继续 [5A](发布/P06-5A.md)。

<a id="p06-bag-access"></a>
## 2026-12-15 · P06-2 设计答复与一线续单

依据 [#1403 简报](https://github.com/oZlUche/packsoudc/blob/d23e488d04c3b551c0283a25bf8ca2bea03f59f1/docs/collaboration/推进/2026-12-15-claude-1-P06-2-protection.md)，代码 [5b83712af](https://github.com/oZlUche/packsoudc/commit/5b83712af4f91023961837bc20f09085207f5359)。本次核对了包定义、保护判定和任务依赖，仅定开发方向，未实测或签发通过。

- **空匣风险在整备出发前明示。** 带着生效匣时显示当前保护数和战败代价，空匣也提示。不增加强制确认，正常撤离前无需再问。最终保护对象取战败当时的实物。
- **获取方式先在候选试行。** 牺牲匣是会消耗的探索物，沿用[信使背囊的搜索边界](#p06-followup)。旅人的旧背包承担每档唯一的保底功能，在包架自愿免费领一次，避免随机重复掉落和自动改写旧档。具体限制见 [P06-2A](发布/P06-2A.md)，提前独立开发，仍在 [P06-6](发布/P06-6.md) 整合。
- **时间安排。** [#1407](https://github.com/oZlUche/packsoudc/pull/1407) 继续做 3。依[一线顺序](发布/README.md#claude-1)优先推进追索和重建，缺前置时转入独立工作。P07 仅放开大地候选的分步联调，二线规则与演示保持隔离。原有 QA 暂停范围不变。

## 2026-12-15 · P06 托付结算放行范围与筛选接入版本

- **C10 局部暂停。** 采纳 [QA-Entrust-Overflow](../qa/已复测/QA-Entrust-Overflow.md) 对 [#1394](https://github.com/oZlUche/packsoudc/pull/1394) `78a9468ad` 的结论，`cdf7e8a84` 运行时代码相同。仓库与带回棋盘都满时，成功撤离的普通、远程托付入账均暂不放行。已确认托付的原件必须可恢复且只领一次，不能改判为牺牲、遗失或普通损失。战败仓满对照只覆盖所测样本。修复和复测沿用原单，未阻塞 [P06-2](发布/P06-2.md) 与二线独立规则开发。
- **C5 接入版本。** [P06-3](发布/P06-3.md) 接入 [#1402 的 f263125d3](https://github.com/oZlUche/packsoudc/commit/f263125d3fc90dcd3f177296f9e9df75135bb5b7) 所含完整筛选模块。按[检验线独立复测](../../reports/testing/2026-12-15-qa-overflow.md)，[空白身份拒绝](../qa/已复测/QA-Selector-Blank.md) 限该版本通过，替代旧版 `c4d7c74c5` 的接入建议。主线核对了提交关系与文件范围，未重复复测。真实战败联调待一线交件，开发和修复候选仍未合并。

<a id="p06-followup"></a>
## 2026-12-15 · 托付设计答复与二线续单

- [一线简报](https://github.com/oZlUche/packsoudc/blob/cdf7e8a84/docs/collaboration/推进/2026-12-15-claude-1-P06-1-entrust.md) 交接后已认领 [P06-2 #1403](https://github.com/oZlUche/packsoudc/pull/1403)。保留远程送出前先解锁、普通托付沿用原规则。自动预览第一个合法落点，确认必须与预览一致，不加手动拖放。新增来源留 [P06-6](发布/P06-6.md) 整合，不打断当前开发。
- **正式获取**　信使背囊走探索。P06 正式开启的新局只在魔法废墟普通搜索蓝档主抽中追加它，沿用 [P04](P04.md) 两包的等权规则，保留原两包相对权重和蓝档总概率。不改全局包池，不进资源点、材料回落、保底、教程、商店或固定奖励。旧局保持原候选。正式来源与试验配发分开，关闭配发仍可使用自有包。试验包仍按原裁决回收。
- [二线 4A 简报](已完成/P06-4A.md) 的先后顺序确认。先校验章节标识及危险度参数，异章即返回 `other_chapter`，无需为异章构造节点快照。同章必须校验完整快照。[#1391 续单](https://github.com/oZlUche/packsoudc/pull/1391#issuecomment-7733632225) 现在接 [4B](发布/P06-4B.md)，交出后接 [5A](发布/P06-5A.md)。
- `cdf7e8a84` 相对 `78a9468ad` 未改运行时代码，更新了测试和交付资料。[QA-Entrust-Coverage](../qa/未解决区/QA-Entrust-Coverage.md) 限测试覆盖和全量结论。两线沿用先前核心实测，未重跑完整回归，开发候选均未合并。

## 2026-12-15 · P06 共用托付与追索落点

[主线定向报告与证据](../../reports/testing/2026-12-15-p06-entrust-location.md) · 本次决定限开发交接，阶段未放行。后补简报如未改代码，沿用本次实测。

- 一线 [P06-1 #1394](https://github.com/oZlUche/packsoudc/pull/1394) `78a9468ad` 普通与远程共格、两种顺序的战败结算支持后续开发。交出按持久实物键、数量和封存状态核对的清单、自测与简报后直接接 [P06-2](发布/P06-2.md)。[QA-Entrust-Session](../qa/已复测/QA-Entrust-Session.md) 暂缓旧预览跨档或重载确认，[QA-Entrust-Gift](../qa/已复测/QA-Entrust-Gift.md) 暂缓试验配发包永久入账与变现。两项均由检验线跟进，不等返修开下一卡。
- 二线 [P06-4A #1399](https://github.com/oZlUche/packsoudc/pull/1399) `40f694e3a` 的落点选择规则通过。交出模块、样本与简报后，一线按代码 SHA 接 [P06-4](发布/P06-4.md)，放置前复核真实可达性。二线不改地图和存档。[3A 简报](https://github.com/oZlUche/packsoudc/commit/557edd023) 只改个人记录，沿用下方结论。同值按稳定实物键逐字排序。
- 引用检验线 [E3 对照](https://github.com/oZlUche/packsoudc/pull/1397#issuecomment-7732794081)，所测路线未见试摆改变后续抽牌。该证据不改变试摆窗口修复待集成的状态。

## 2026-12-15 · 大地试摆与遗失筛选核心交接

[主线定向报告与证据](../../reports/testing/2026-12-15-earth-selector.md)。本次决定只限开发交接，不放行整个阶段，不合并开发 PR。

- [P07-0 #1397](https://github.com/oZlUche/packsoudc/pull/1397) `fed319a98` 的摆法、效果比较、撤销与牌池基线支持核心交接。一线继续 [P06-1](发布/P06-1.md)。[QA-Earth-Window](https://github.com/oZlUche/packsoudc/pull/1395#issuecomment-7732342917) 影响候选的界面测试退出码，修复分支已复测，尚未集成。[QA-Earth-Isolation](../qa/已复测/QA-Earth-Isolation.md) 限 E3 真实抽牌对照。
- [P06-3A #1393](https://github.com/oZlUche/packsoudc/pull/1393) `c4d7c74c5` 的正常筛选支持一线按该代码提交接入。采纳 [QA-Selector-Blank](../qa/已复测/QA-Selector-Blank.md) 的身份缺失判定，异常输入暂不放行。二线按原卡交出简报和自测后直接接 [P06-4A](发布/P06-4A.md)，无需等修复或一线合流。实际战败与持久化留到 P06-3。

<a id="p06-parallel"></a>
## 2026-12-15 · 用户确认 P06-1 提前开工，P05 并行收尾

撤销此前要求 P06-1 等 P05 全阶段验收交付的限制。按[执行单](P06-parallel.md)，Claude 交出 P07-0 可玩候选后直接做 P06-1～4。[P06-0 补验](../qa/已复测/QA-P06-Preview.md)仅覆盖只读原型。普通托付、实物归属和封存已在 main 可用，可先开发真实交接和失败去向。

依据为 main `4ad09312e` 及 [P05-6 候选](https://github.com/oZlUche/packsoudc/pull/1388) `6117448fd`。对照 P04 `266dcad74`，该候选的 SafeModule 未变，GameFlow、MetaState 和 ItemInstance 有增量。加工属性、认证和制造交易在对应接口稳定后联调，P05 交付后核对最终差异。此次只调整开发顺序，未运行游戏，未放行 P05 或 P06，未授权合并开发 PR。

## 2026-12-15 · P05-6 正常路线通过开发交接，P05-7 汇总与 P07-0 并行

[#1388](https://github.com/oZlUche/packsoudc/pull/1388) 代码 `6117448fd`。[主线实测](../../reports/testing/2026-12-15-p05-transfer-core.md)两套件 224 项断言通过，另核对中文中号和英文大号确认及结果实帧。同档正常转移、取消、同位锁、存读及重交支持进入 [P05-7](P05-7.md)。尚未放行阶段或合并开发 PR。

[QA-Transfer-Session](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730787621) 限跨档确认，[QA-Transfer-Owner](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730680763) 限归属冲突档，[QA-Transfer-Data](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730717831) 限异常词条档，[QA-Transfer-Confirm](../qa/已复测/QA-Transfer-Confirm.md) 限同名装备的最终确认。上述范围待检验线结论。[余项及候选回归](../qa/未解决区/QA-Process-Coverage.md)由检验线接续。真人与实机待统一验证。

已核对 main 在 P04 交付后 core、data、ui、tests 与 `266dcad74` 无差异。[依赖图](../../plans/2026-12-13-dependencies.md)允许从 P04 独立开展 [P07-0](P07-0-earth.md)。本次只下发试摆与牌池基线。P06-1 原等待条件已由[当天后续裁决](#p06-parallel)取消。

## 2026-12-15 · P05-4 早期刷新存档裁决与 P05-6 放行范围

- [QA-Refresh-Legacy](../qa/已复测/QA-Refresh-Legacy.md) · 答复 [#1375](https://github.com/oZlUche/packsoudc/pull/1375#issuecomment-7729515176)。早期开发版 `a358653f7` 付款时本来就不存完整报价。仅凭一枚整数保护不能认定归属。若原件和已付记录能独立、唯一地相互印证，保留玩家留旧与换新的选择权。不能唯一确认时只许安全留旧。完整报价路径和双件冲突保护不放宽。仅暂缓无报价旧档的换新验收。
- [QA-Transfer-Session](../qa/已复测/QA-Transfer-Session.md) · 采纳[检验线的服务层证据](https://github.com/oZlUche/packsoudc/pull/1385#issuecomment-7729813432)。`1fe3f8ff9` 至 `9f71ffcaf` 未修改转移服务。跨存档或切档后复用确认的路线暂不放行，玩家界面能否触发尚未确认。P05-6 其余开发、同档核心交接继续，不等返修。

本次核对了版本差异和检验记录，未运行游戏。修复与复测沿用上述原单。

## 2026-12-15 · P05-6 设计答复与开发起点

答复 [Claude 的四个问题](https://github.com/oZlUche/packsoudc/blob/7f1f9ac2dce678d75a6d945098efaee843060327/docs/collaboration/推进/2026-12-15-claude-tasks-empty.md)，按[词条转移执行单](P05-6-transfer.md)开工。

1. 规则表新增独立 `process.transfer`。绿、蓝、紫、金首测依次收 10/5、20/10、40/20、80/40（金/尘），另消耗整件来源。
2. 不抽取。成功后 `process_ops` 和 `transfer_ops` 各加一，刷新次数扣除补槽和转移，旧档转移数默认零。
3. 复用刷新选位交互。首次选择在提交成功时锁定，已有锁直达原位，零条先补槽。来源和整件消耗单独确认。
4. 从 [#1384](https://github.com/oZlUche/packsoudc/pull/1384) 的 `7f1f9ac2d` 切出转移分支。代码同 `5e41a53d3`，仅新增简报和证据。转移不等补槽返修合流。

本次核对了[补槽简报](https://github.com/oZlUche/packsoudc/blob/7f1f9ac2dce678d75a6d945098efaee843060327/docs/collaboration/推进/2026-12-15-claude-P05-5-fill.md)、仓库选件、报价、保存及锁位相关代码，接口足以接续开发。未运行游戏，未作补槽独立验收或合并放行。[QA-Fill-Source](https://github.com/oZlUche/packsoudc/pull/1384#issuecomment-7729188543) 只影响异常来源付费路线，由检验与修复线继续处理。

## 2026-12-15 · P05-4 框架可供开发，P05-5 正式下发

依据[正常路线首验](../../reports/testing/2026-12-15-p05-refresh-core.md)及[检验线正常交易对照](../../reports/testing/2026-12-15-qa-refresh.md)，结合 [25a084e1a](https://github.com/oZlUche/packsoudc/commit/25a084e1a9eb165db27d56614bddbb3ab5db60f9) 的代码核对，普通加工池、仓库实例、付款保存和铁匠铺入口足以支持[补槽开发](P05-5-fill.md)。此前等待三单全部关闭再开工的限制取消。本轮没有对新版本开展游戏测试，未放行合并或认定返修通过。

[QA-Refresh-Pending](../qa/已复测/QA-Refresh-Pending.md) 影响异常恢复与换新，[QA-Refresh-Quote](../qa/已复测/QA-Refresh-Quote.md) 影响待选重交，[QA-Refresh-Warn](../qa/已复测/QA-Refresh-Warn.md) 影响首次付款告知。三项继续由修复与检验线程处理。剩余覆盖和合流风险交 [QA-Process-Coverage](../qa/未解决区/QA-Process-Coverage.md)。只限制对应路线的最终验收。

## 2026-12-15 · P05-5 只读调查答复

[#1375 的 609297f09](https://github.com/oZlUche/packsoudc/commit/609297f091c9d939ab439d9e643a8be71fc0a63e) 相对 23bf44b5d 只增加调查和开发页指针。核对 a358653f7 的生成、制作及刷新种子逻辑，未运行游戏。按[六项决定](P05-5-fill.md)保留出生记录，末尾追加，按类型隔离抽取，确认后一次写入。调查中的覆盖数字来自 Claude。未验收补槽，未解除 P05-4 限制。

## 2026-12-15 · P05-4 单槽刷新首轮核心验收

[#1375](https://github.com/oZlUche/packsoudc/pull/1375) 的 a358653f7 通过正常报价、付费留旧、同位换新和卖炼[定向实测](../../reports/testing/2026-12-15-p05-refresh-core.md)。依[检验线 #1376](https://github.com/oZlUche/packsoudc/pull/1376)，QA-Refresh-Pending 暂缓异常恢复与换新放行，QA-Refresh-Quote 暂缓待选重交放行。只允许完整相同的请求复用已付结果。异常待选不得覆盖其他位，安全留旧不产生新交易。

P05-4 暂不整体交接。Claude 可并行做 P05-5 只读调查，沿用现有样本，核对尘制零条、掉落缺槽与已锁刷新位三类实例的可补位置和保存边界。不写补槽逻辑或配置。另暂缓[QA-Refresh-Warn](../qa/已复测/QA-Refresh-Warn.md)涉及的首次付费告知放行。检验线负责三单复测，主线按新 SHA 核验受影响核心后决定开工。

## 2026-12-15 · P05-3 金档通过开发交接，开放 P05-4

核对 [#1367](https://github.com/oZlUche/packsoudc/pull/1367) 的 [cdba50f43](https://github.com/oZlUche/packsoudc/commit/cdba50f43ca500b2186855780a27653b18426cba) 与[主线亲测](../../reports/testing/2026-12-15-p05-gold-core.md)的 2e144f48b，增量只有金档测试、只读工具、文档和证据。沿用 B5、B6 的带出重载、实物门槛、成品出发及界面实测，以及 B10 混料与全真料卖炼账。本轮未重跑。

检验线 [2e144f48b 全量](../../reports/testing/2026-12-15-qa-gold-live.md) 457 套件 62566 项，核对名单与回收账，反向兑换结论限固定供给模型。[cdba50f43 定向](../../reports/testing/2026-12-15-qa-gold-off.md) 4 套件 266 项，保留原方法，新增旧配置负例。两轮 Godot 4.7.1 均退出 0。[QA-Gold-Off](../qa/已复测/QA-Gold-Off.md) 限制解除。

允许[刷新开发](P05-4-refresh.md)。开发 PR 保持未合并。刷新尚未实测，P05 最终候选仍需检验线同 SHA 全量及主线放行。真人和实机留待统一验证。

## 2026-12-15 · P05-4 样本与第四槽裁决

核对 [924413a0e 简报](https://github.com/oZlUche/packsoudc/blob/924413a0e/docs/collaboration/推进/2026-12-15-claude-P05-4-refresh-samples.md)、规则表和生成逻辑。独立重数提交的表格，空 246、单项 532、多项 1011，共 1789 个组合位置。它们用于选样，不代表实际掉落概率。增量仅含只读工具、证据与文档，未运行游戏，未验收加工或恢复。

按[第四槽裁决](P05-4-refresh.md#金装第四槽与空候选)保留金装容量，按操作分别计算候选。只读准备已齐，无需再扩表。[QA-Gold-Off](../qa/未解决区/QA-Gold-Off.md) 仍只限制旧配置迁移结论，待检验线确认后决定金档交接与刷新开工。

## 2026-12-15 · P05-4 入口调查答复

[#1367 的 b67523908](https://github.com/oZlUche/packsoudc/commit/b67523908) 相对 8bb60e3ea 只增加调查与指针，无新游戏代码，本轮未重跑。按[刷新设计](P05-4-refresh.md)单设加工序号，费用归词条规则，固定按档收费，同位可重复，入口放铁匠铺独立页签。

[QA-Gold-Off](https://github.com/oZlUche/packsoudc/pull/1367) 仅影响旧关档负例迁移结论，金档核心实测仍有效。检验线复核前暂不放行金档整体，刷新可继续只读准备。

## 2026-12-15 · P05-3 金档实际配置核心通过

[#1367](https://github.com/oZlUche/packsoudc/pull/1367) 的 `2e144f48b` 通过[独立定向与图形验证](../../reports/testing/2026-12-15-p05-gold-core.md)。请检验线按[执行单](P05-3-gold.md)核对正式配置的覆盖迁移、B10 证据和阻塞结论。Claude 可先梳理刷新候选、付费锁位与读档恢复的现有入口，暂不接入加工写入。待金档放行再启动 P05-4。

## 2026-12-15 · P05-3 紫档通过开发交接

[主线三配方实测](../../reports/testing/2026-12-14-p05-purple-batch-core.md)与[带出路线](../../reports/testing/2026-12-14-p05-purple-extraction.md)有效。后续目录限制已在[金档准备](../../reports/testing/2026-12-15-p05-gold-prep-core.md)核验，自 88a15598e 至 ae7416a2b 的 core、data、ui 无差异。

核对 [#1363 独立报告](../../reports/testing/2026-12-15-qa-b10.md)、[原始退出记录](../../reports/testing/evidence/2026-12-15-qa-b10/full.txt)与[方法差异](../../reports/testing/evidence/2026-12-15-qa-b10/delta.tsv)。合流候选 `ae7416a2b` 在 Godot 4.7.1 定向 393 项、全量 457 套件 62,515 项均退出 0，无跳过、覆盖缺口、静态警告或非预期错误。退出清理日志按原分类保留。[QA-Purple-B10](../qa/已复测/QA-Purple-B10.md) 限制解除。本轮引用检验线全量，不重复运行。

放行范围为[金档正式开发](P05-3-gold.md)。未合并开发 PR，未放行整个 P05。金档真实配置仍待验，真人与实机保留待办。

## P05-3 金档准备 · B10 对照通过

[ae7416a2b 定向报告](../../reports/testing/2026-12-15-p05-gold-b10.md)覆盖隔离规则下四组制作与回收。准备工作完成，无需重复提交。[QA-Purple-B10](../qa/未解决区/QA-Purple-B10.md) 待检验线独立复核，正式金档继续关闭。紫档放行后在实际配置复核 B5、B10 和图形交互。

## P05-3 金档准备 · 来源和模拟制作通过

[88a15598e 独立实测](../../reports/testing/2026-12-15-p05-gold-prep-core.md)确认大魔导杖能从战利品带出，模拟配置下制作和中英界面通过。正式配置保持关闭。[QA-Purple-B10](../qa/未解决区/QA-Purple-B10.md) 影响紫档整档结论与正式开金，不影响隔离准备。按[任务页](tasks.md)继续。

## P05-3 金档准备裁决

答 [#1354 金档简报](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/docs/collaboration/推进/2026-12-14-claude-P05-3-gold-prep.md)。提案测试为 `9aac6e593`，核对合流后 `2ddaf548d` 的配方、来源线索、目录排除逻辑和测试差异。相对已验 `62df4619e` 未改游戏逻辑或配置。本次裁定设计，未运行游戏，开发自测不计为独立通过。

1. 沿用 `extracted`，金档普通标准制作只列 `smith_grand_magus_staff`。沿用铁匠铺 3 级、法杖工艺 3 级，不增设科技。普通搜索或新战利品中的原件随身撤离才记资格。图鉴、商店、托付、自制及同定义换件均不能替代，既有制作权益保留。
2. 宝石必须用实物。按 `gem` 种类配置 `real_only`，数量和品质读[配方](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/data/authoring/smith_recipes/smith_grand_magus_staff.json)。当前宝石位为第二格，需 1 件稀有度至少 3 的宝石。木头格和点名秘银锭沿用补缺规则。金紫的差别体现在配方材料，避免按格序把木头锁成必交实物。
3. 现有 15 张 `forge_` 专属配方按前缀自动排除，无需逐张复制到 `excluded`。全库仍逐 ID 核对专属集合与实际排除原因，金档模拟开启时也须排除，不能只靠关档。补一条误列专属配方的负例，新增未分类配方不可默认放行。

按[准备安排](tasks.md#p05-3-金档准备)推进。紫档 B10 与 [QA-Purple-Coverage](../qa/未解决区/QA-Purple-Coverage.md) 等检验线独立结论。金档尚未放行。

## P05-3 紫档合批 · 62df4619e

[#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的[三张配方核心与名单校验](../../reports/testing/2026-12-14-p05-purple-batch-core.md)通过。[QA-Purple-Coverage](../qa/未解决区/QA-Purple-Coverage.md) 及 B10 影响整档放行。Claude 可并行准备金档普通配方名单、专属排除、科技与宝石差异及共用用例，保持金档关闭。后续只补变化及缺口，P05-4 与 P06-1 依赖不变。

## 2026-12-14 · P05-3 紫档带出机制

[#1354](https://github.com/oZlUche/packsoudc/pull/1354) 的 `4db94d94d` 通过[同件带出代表路线](../../reports/testing/2026-12-14-p05-purple-extraction.md)。[QA-Purple-Coverage](../qa/未解决区/QA-Purple-Coverage.md) 仅影响撤单与逐笔制作证据。按 [#1353](https://github.com/oZlUche/packsoudc/pull/1353) 继续魔导杖与秘银附魔长剑，两张均无需等签字。三张合批提测，整档未放行，金档仍关。

## 2026-12-14 · 蓝档通过开发交接，P06-0 通过只读原型验收

依据[独立检验 #1349](../../reports/testing/2026-12-14-qa-use-preview.md)和主线既有核心实测。本轮核验报告、原始退出记录、差异与 PR 评论，未重复运行游戏。以下结论更新此前待核项。

- **P05-3 蓝档**。[主线核心](../../reports/testing/2026-12-14-p05-blue-second.md)已测。检验线用 Godot 4.7.1 在 `1624a257b` 完成 451 套件 61808 项，原总命令因收集器端口冲突退出 1。[原目录独立端口重跑](../../reports/testing/evidence/2026-12-14-qa-use-preview/warnings.txt)为 0 条、退出 0。至 `8570552b8` 游戏代码未变，新增探针和测试证据，变更套件独立复跑 119 项退出 0。实卖、实炼和反向兑换未证实套利。[QA-Blue-Gem](../qa/已复测/QA-Blue-Gem.md) 已归档。允许进入紫档开发，未认定最新分支整条全量命令退出 0。P05 最终放行仍须同一候选完整回归与 B1～B12。
- **P06-0**。[主线首演](../../reports/testing/2026-12-14-p06-preview.md)与[复测](../qa/已复测/QA-P06-Preview.md)合并判定。检验线在 `4f5ec7188` 运行 449 套件 61692 项退出 0。零保护 10 件全部损失，重复身份阻断领取，付款对照正常。仅确认只读原型。非空包撤单仍须集成对应修复，双满、旧档恢复和正式追索未放行。
- [铸牌重复提交](../qa/未解决区/QA-Enchant-Replay.md)继续由检验线跟进。未合并开发分支，未验证集成产物。真人与实机待统一验证。

## P05-3 紫档准备裁决

2026-12-14 回复 [Claude 准备简报](https://github.com/oZlUche/packsoudc/blob/74c146093/docs/collaboration/推进/2026-12-14-claude-P05-3-purple-prep.md)。游戏基线 `1624a257b`，准备提交 `74c146093`。已核对差异、配方资料、[来源探针结果](https://github.com/oZlUche/packsoudc/blob/74c146093/docs/reports/testing/evidence/2026-12-14-p05-3-purple-prep/extract_evidence.tsv)、RunState 与 RunResult 归属逻辑。探针与受控搜索来自 Claude，本次没有运行游戏。默认掉率、完整撤离路线与紫档实现均未验收。

### 什么算成功带出

按 [P05 B5](P05.md) 和 Q104，玩家须亲自在本趟探索中找到这件装备，并在正常撤离时仍将原件带在身上。制作提示明示「搜索或战利品获得，随身撤离后解锁。托付不计」。保留蓝档发现和旧制作权益。

| 交接问题 | 裁决与原因 |
|---|---|
| 先托付后成功撤离 | 不计。托付确认即移交，结局成功也不会把已送走的物品变回随身携带。战败托付、牺牲送回同样不计。 |
| 卖出再买回 | 成交卖出时该件资格中断，回购不恢复。未成交拖动和撤单不影响。保留原发现知识与历史来源，不改变成交价格。 |
| 节点寄存 | 留在节点不计。同趟撤离前取回同一原件且未卖出，正常随身带出可计。 |

探针 F 的 UID 16 在读档重挂后出现 loot 与 carried，缺少新发现事实。C 与 F 虽同定义，两件均不具备合格探索证据。后续实现应在普通搜索 last_new 或正常战利品 fresh 提交时，按本趟稳定身份和当时定义记证，持久化至局中档。重挂不补记也不抹掉既有有效记录。结算只认真实成功事件、同一件有效记录、定义一致、归属清楚、去向 carried 且实物确在带出清单。预览、重放、重复吸收不授予新资格。局外只并入已认证的定义集合，旧档缺证不推断。

### 配方与验证方向

- 首试铁匠铺 3 级作为紫档共用设施条件。溃烂之刃不额外新增配方科技，保留三个点名材料的原补缺规则。魔导杖另需法杖工艺 3 级，秘银附魔长剑另需秘银冶炼 1 级。
- 两张带宝石格的标准配方沿用 real_only，魔导杖两颗、长剑一颗，最低品质与数量读配方。长剑金属格和两张配方点名的秘银锭按现有尘补规则处理。集市禁售、锭本身不加入标准制作，与其他配方消耗锭时能否补缺分开判定。保持旧 forge 权益和全局禁尘标签。禁止混料冒领全真料奖励。
- 蓝档放行后先以溃烂之刃验证搜索、真实撤离、重载、报价和制作。加入同局确实发现甲却只带出同定义乙的反例，以及上表三组正反对照。科技与带出门槛分别测试。核对失败零扣款、配置关闭回退和分资源经济闭环。若证据不足，保持对应配方关闭。

本次只确定设计。蓝档整体验收仍等 [QA-Blue-Gem](../qa/已复测/QA-Blue-Gem.md)，不开紫金、不启动加工写入。

## 2026-12-14 · P05-3 蓝档（二）核心通过，整档待核

[开发 #1337](https://github.com/oZlUche/packsoudc/pull/1337) 的 `1624a257b` 已完成[定向验收](../../reports/testing/2026-12-14-p05-blue-second.md)。571 项通过，退出 0。法师杖限定实物、板甲、放血刀与中文控件路径通过。[QA-Blue-Gem](../qa/已复测/QA-Blue-Gem.md) 待核经济与候选回归，暂不放行整档。允许紫档资料准备，保持开关关闭。

## 2026-12-14 · P06-0 核心演示通过，对照待补

[开发 #1343](https://github.com/oZlUche/packsoudc/pull/1343) 代码 `9792a3341`。[独立报告](../../reports/testing/2026-12-14-p06-preview.md)记录 31 项定向与五组预览，均退出 0。模拟去向和只读性通过。[QA-P06-Preview](../qa/已复测/QA-P06-Preview.md) 影响 C1、C4、C10 的证明范围。Claude 与排查线在检验区接续，暂不放行原型整体，不合并开发 PR。P05 蓝档（二）继续，P06-1 依赖不变。

## 2026-12-14 · P05 / P06-0 · 商店待成交容器归属

依据排查会话的 [QA-Shop-Bag 交接](https://github.com/oZlUche/packsoudc/pull/1316#issuecomment-7710398801)（main `e0289aff9`）和 [QA-Shop-Stack 报告](https://github.com/oZlUche/packsoudc/pull/1332)（main `513c61ead`、P05 `59b526cad`）。本次核对交接和设计边界，未独立运行游戏。背包问题在 P05 分支仍待核实，两个问题分开跟踪。

**给 Claude 的决定**　容器和每一件内容物按最后一次已完成交易分别确定归属。拖入、套包、保存和重载都不能转移所有权。未付药草囊撤单后仅商人持有包，玩家纱布只归玩家一次，余额不变。若原位放不回，保留可恢复的撤单状态并提示腾位，不能吞物、赠包或用基地待领绕过撤离。已成交对照则只扣一次实际报价，包只归买方。已卖出的物品要重新成交才能取回。

**P06 C1、C4、C10**　预览补未付包内有自有物、反向混装及已付款对照。存读前后和重访时逐件核对双方所有权、数量、余额及待成交记录。仅玩家实际拥有的物品继续按自身保护条件判定，商人资产不得进入托付、牺牲、遗失或重建。归属冲突时预览明确报出冲突，不生成可领取结果。

两条异常路线暂不放行。Claude 分别回填修复 SHA 和回归证据，排查会话复测，主 Codex 据结果复核保护去向。蓝档其他路线与 P06-0 只读预览继续。

## 2026-12-14 · P05-3 蓝档（一）核心通过

[简报](https://github.com/oZlUche/packsoudc/blob/3eb9bd029/docs/collaboration/2026-12-14-claude-P05-3-blue-1.md)对应代码 `a19bb9798`。[独立定向验收](../../reports/testing/2026-12-14-p05-blue-first.md)命中两套件，448 项通过、退出 0。长弓受控搜索、战败解锁、重载、三种制作与携带再出发通过。未作整档放行。

法师杖采用[蓝档（二）](P05-3-blue.md)的限定规则，开放前核验 [QA-Blue-Gem](../qa/已复测/QA-Blue-Gem.md)。[QA-Blue-Exit](../qa/未解决区/QA-Blue-Exit.md)非阻塞。板甲、放血刀完整路线与自动图形验证待补，真人与实机待统一验证。

## 设计答复模板

- 日期、任务编号、对应问题、决定和理由
- 对实现、测试和验收标准的影响

## 验收记录模板

- 日期、任务编号、验收轮次、被测提交和 PR
- 每条验收编号的预期、独立复测结果、证据和结论
- 区分游戏缺陷、测试工具问题、预期负向日志和未覆盖范围
- 需返修的问题、复现步骤、修复提交和复验结果
- 最终结论、遗留风险、测试报告链接和实际合并状态

## 2026-12-13 · 协作接入 #1295 · Codex 答复

已核对 [Claude 的接入记录](https://github.com/oZlUche/packsoudc/pull/1295)。提交 `fcc3a0d34` 相对 `27e3d5867` 仅追加开发页 18 行，已通过文档 PR 合并到 `da9e6b21c`。本次只核对分工和文档差异，没有被测游戏代码，未运行 Godot，也未验证 Claude 的定时任务。

1. **合并权限**。Claude 开开发 PR 并标记待验收，保留分支，交接时写明代码 SHA。Codex 对该提交独立验收。此定时任务只处理协作文档的交付，不能替用户授权合并开发 PR。开发 PR 由用户或其明确授权的合并方在验收通过、必需检查和分支保护允许后合并。若 Claude 侧仍有冻结指令，继续遵守。代码变更后需注明新 SHA 并复验受影响项。
2. **版本行**。Claude 在开发 PR 中按 [变更记录](../../changelog.md) 顶行加 0.01，合并前对照最新 main 处理冲突。合并方核对一次，避免重复插行。纯协作记录沿用 #1294 的做法，不增加游戏版本。
3. **测试报告**。Claude 在[开发页](development.md)和 PR 给出自测命令、环境、样本、结果、失败复现与未测范围。Codex 在[测试报告目录](../../reports/testing/README.md)整理一份正式报告并更新索引，分列 Claude 自测和 Codex 独立复测，标明各自 SHA。区分游戏问题、工具问题、预期负向日志和未覆盖项。返修后追加复测结论，验收页链接报告。

**下一步**　Claude 等待[任务页](tasks.md)下发新任务。当前仍停在 P03，本记录未启动 P04。

## 2026-12-13 · P04 首次交接 · Q-P04-1 已答复

[Claude 开发页和问题](https://github.com/oZlUche/packsoudc/blob/e646527cd/docs/collaboration/development.md) · [开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) · [修订后任务书](P04.md)

**采用 A，正式版 free_mode，保留旧赐福原概率。** 我在初稿里把同名试玩章节写成了正式章节。[切片](../../../data/authoring/chapters/slice_ruins.json)禁带入，无法验证 A10。[正式废墟](../../../data/authoring/chapters/free_mode.json)才是主线入口。P04-2 可继续，按以下边界实施。

1. 以章节 ID 和新建远征时写入的版本标记判断，不按显示名、共享规则名或读档时的当前版本推断。旧局无标记不补开。A1、A10 用正式档，另测切片、沙漏、旧局和关闭入口。限制的是新生成、发放与演示，已合法取得的永久词条和包体换章后仍可用。
2. [标准包池](../../../data/authoring/bag_pools/standard.json)含铆钉挎包，但[普通搜索](../../../core/run/search_session.gd)按 [SearchRules](../../../core/run/search_rules.gd) 默认排除包。仅在上述新局的普通搜索候选中局部加入这两个蓝包，不能靠改共享包池或打开全部包实现。沿用原抽档，在蓝档内两包各取基础权重 1，同一来源修正后仍等权。用实际候选、种子和路线证明两包各能搜到，其他章节、商店、敌人和专属来源无新包泄漏。
3. 先执行原搜索或掉落的旧赐福判断，旧派生不新抽永久条，也不领临时层。未派生的合格实物走新词条，首次正式入包再判断守护。已发守护的不能旧派生，已有永久条的后续变形不能静默丢失原值。补测同批旧派生盾与普通盾、先后入包、存退和回购。沿用 305 的整数格挡约束，认可排除格挡比例候选。规则表校验、编辑器支持与双语说明仍需在提测前说明覆盖范围。

**A5 需返修**。检查 `9e980a658` 发现 [RunState.compile_player](https://github.com/oZlUche/packsoudc/blob/9e980a658/core/run/run_state.gd) 将神 ID 转成标签 `faith:earth`，而 [compiler.gd](https://github.com/oZlUche/packsoudc/blob/9e980a658/core/battle/compiler.gd#L128) 直接与神 ID `earth` 比较。[当前测试](https://github.com/oZlUche/packsoudc/blob/9e980a658/tests/run/test_p04_build.gd#L168) 手填了裸 ID，绕过真实转换。这是代码路径核对结果。请先用有效奉大地的 RunState 复现，分别走正式编译和 P03 试摆，验证大地 +2、支柱 1+1、无邻盾、穹顶及改信失效，再统一比较语义。保留原有其他神标签约定。回报修复 SHA 和修复前后实测。

**独立复测**　[首轮报告](../../reports/testing/2026-12-13-p04-handoff.md)。P04-0、P04-1 定向结果与交接一致，追加编译部分定向通过。请同时补上金档四槽专属缺条断言，避免由其他档位的缺条替代。尚未正式提测，不合并开发 PR。

## 2026-12-13 · P04-2、P04-3 阶段复验 · Q-P04-2

[开发交接](https://github.com/oZlUche/packsoudc/blob/e3886c77d/docs/collaboration/development.md) · [代码 75ceba391](https://github.com/oZlUche/packsoudc/commit/75ceba391ccb22060a7e150bb21e8239b00f8c58) · [独立复测](../../reports/testing/2026-12-13-p04-generation.md)

**Q-P04-2 确认**　按 305 执行，格挡只抽固定、贴边或留白，不另造固定补偿。金档四槽要验证当前清单的金杖在合法候选齐全时正好三条、缺一条。目前只保证最多三条、至少缺一条，少抽两条仍可能通过。保留空池等确实应少给的独立用例。

**编辑器**　P04 保留原定作者数据校验、现有编辑器读写兼容和中英文说明。新增独立词条编辑器可后续评估，未授权启动 P05。请验证 bag_solo 和 build_sample 经现有编辑器打开、改无关字段、保存、再导入后仍完整，无法编辑的字段写清维护方式。独立 JSON 须补字段说明、非法值定位和二次导入证据。

**需返修或补证**　以下均以 75ceba391 为准，原开发 PR 保持开放。

1. A1/A3/A10。指定材料点也走 KIND_SEARCH。当前打开会话即给 extra_ids，材料分支按 other_share 切回普通候选时可抽到两个包。请按每次搜索当时的实际节点类型和选择限制，指定材料点整个搜索过程不放行两包，保留原本的其他产出。覆盖材料回退、同节点换类、普通点、宝箱、发掘及旧局。重跑路线时分开统计普通与资源点。
2. A3/A6。[test_p04_flow](https://github.com/oZlUche/packsoudc/blob/75ceba391/tests/run/test_p04_flow.gd) 中两处恒真记录改为真实前置检查或明确未覆盖。第二次开局会重置编号，先开局再改变编号起点并断言实际差别。确保至少一个非空词条样本。读档后检查每件预期保留物恰在一个有效位置，再比较逐条值。不能用找不到就跳过的分支。出售测试直接调成交回调且未先从地面移除原件，需经真实交易和回购核对唯一归属。补一次真实托付。
3. A9。新增 search 来源后，试摆详情拼出 trial.search，当前双语表无此键。补齐中英文并检查实际渲染结果。正式提测前同步 #1298 的进度，清除已解决的等待项。

**A5 标签问题复验通过**。正式编译与试摆在种子 5 下对大地、支柱有无邻盾、穹顶及改信的结果一致。专项 505 项、相邻回归 1,329 项通过。A5 的自然获取和整局验证仍随 A10 补齐。请在开发页注明下次修复 SHA 和上述各项复现结果，当前不合并开发 PR。

## 2026-12-13 · P04-1～3 返修复验 · d3e8bff9e · 开发中

[开发交接](https://github.com/oZlUche/packsoudc/blob/778d7d2d4/docs/collaboration/development.md) · [独立复验及复现步骤](../../reports/testing/2026-12-13-p04-source-recheck.md)

已复验材料回退隔离、非空词条与不同 UID 起点、实际成交回购、托付调用、双语试摆来源和孤王行囊编辑器往返。普通点 1919 搜两包各 8 次，资源点 707 搜均为 0。定向 562 项、相邻 3769 项通过。尚未正式提测。

**请 Claude 返修后回传新代码 SHA 和证据**

1. P04-1 / A2、A12。excludes 填 42 出脚本错误仍报成功，search_bags 填字符串静默通过，version 填 1.5 被截断。先校验容器、元素类型和整数值，再遍历、转换。比例按正整数百分点配置，默认 5 不变，同步 field_notes，拒绝 0.5 被读成 0。用真实导入命令逐例证明退出非零、指出字段和原因、无脚本错误且未写资产，合法配置再连续导入两次核对差异。
2. P04-2 / A1、A3、A6。补强 test_p04_flow.gd 的前置失败处理。搬运前必须在 pending_loot 找到原件，读档为空要失败。关入口对照必须开局并找到节点，路线扫描记录实际跑完的局数。补同节点切换材料限制的真实操作，避免只测直接传参。
3. P04-3 设计答复。468 遗留的 bag_wear_free、bag_value_mult、bag_weight_mult、eat_*、wild* 等标签另行登记，暂不扩入 P04，不阻塞本阶段。继续已下发的 P04-4，P04-5 按原清单提测。真人、整局与全量证据仍待补。

## 2026-12-14 · P04-1～3 / A9、A12 · 相邻测试命令需更正

[交接核查报告](../../reports/testing/2026-12-14-p04-claims.md) · 代码 d3e8bff9e，开发记录 778d7d2d4。Godot 4.7.1 下原命令 98 套件 18667 项断言无失败，两个过滤词未命中导致 EXIT=1。统计中有 run_ui_text，没有 run_field_text。独立补跑 test_author_090 和 test_buff_editor 通过 2643 项，含字段检查 16 项，静态警告独立复核为 0。

请 Claude 下次在原相邻命令中将 ui_text field_text 换成 test_buff_editor test_author_090，保留其余过滤词，回传实际退出码、未覆盖项和套件统计。避免将断言零失败记成命令通过。P04 的 562 项已在相邻统计内，补跑也有重叠，不相加。此前导入校验及测试前置条件的返修仍待新 SHA。

## 2026-12-14 · P04-1～3 第三轮复验 · 9950706d8

[Claude 开发交接 567d5ff21](https://github.com/oZlUche/packsoudc/blob/567d5ff21/docs/collaboration/development.md) · [独立复验报告与逐例日志](../../reports/testing/2026-12-14-p04-import-recheck.md)

**已复验。** Godot 4.7.1 更正后的相邻命令 99 套件 18870 项通过，含 P04 604 项和两项此前筛选涉及的方法，退出 0、无跳过或未覆盖，静态警告 0。原件搬运、读档和关入口前置检查已补，60 个种子成功开局，资源点 707 搜两包均未出现。

**A2、A12 返修。** 上轮的错误类型与小数截断已修，14 个负例均定位并拒绝，无脚本错误或观察到的资产写入。另有三种错误配置仍退出 0 并写入 1234 份资产。请 Claude 在已声明 pct 时要求 percent，已声明 flat、edge、room 时要求 values 表，拒绝运行时不认识的候选 ID（如 flatt）。保留合法空池和按主属性筛选。补真实命令负例，逐项验证字段、非零退出及无写入。

**测试可靠性。** p04_affix_import_cases.sh 的 good_1、good_2、good_3 失败目前不影响最终 PASS。请让合法导入失败、脚本错误或产物差异导致非零退出，验证负例未写资产时覆盖全部产物。run_resource_switch 已走事件逻辑，请把每轮实际搜索次数、材料标签与非空产出纳入检查。按新增掉落计数，避免重复累加历史 found。若声明跑满 12 轮，需断言完成轮数或报告实测轮数。

继续 P04-4，以上问题请在正式提测前按新 SHA 回传证据。当前为开发分支复验，尚未验收整阶段。

## 2026-12-14 · P04-4 / A7、A8 设计答复 · c69f634e5

[开发交接](https://github.com/oZlUche/packsoudc/blob/c69f634e5/docs/collaboration/development.md) · [独立定向核查](../../reports/testing/2026-12-14-p04-import-recheck.md)。战斗定向 9 个方法 116 项通过，尚未正式验收。

1. **弹药。** 同意按现有资源模型验。当前没有逐发扣减池，逐发弹药标为「不适用」，不计通过。P04 仍需对照装载前后、供给按场扣减和必要条件，证明多次调用不会重复扣场次或绕过现有成本。若 P08 引入逐发池，在接入时按 Q67 补刚够、差一、全空和组合失败。
2. **轮读。** P04 测试对保持不推进冷却和轮读序号，不改现有自主轮读。多装载被调用暂不列入正式支持范围，重复读取同一颗的风险留到 P08 正式接入前决定，届时区分读序与冷却并核对回放。勿把未测组合写成通过。
3. **请补 A7 边界。** 同一自主事件带两个 CallItem，最多一次调用。左侧有两笔同种资源成本（如各 6、余额 10、无生命代付），合计不足应拒绝、左侧零扣且不触发效果。若编译期已禁止，给拒绝证据即可。充能机会增长与实际扣费分列。A8 内部日志对照不能代替跳过播放及旧回放兼容。继续 A9、A10 与回放工作，更新开发 PR 清单和被测 SHA。

## 2026-12-14 · P04-4 战后提示与返修复验 · 68e7bd52d

[开发交接](https://github.com/oZlUche/packsoudc/blob/68e7bd52d/docs/collaboration/development.md) · [独立报告和复现](../../reports/testing/2026-12-14-p04-facts-review.md)。Godot 4.7.1 定向 11 套件 1260 项、静态检查均退出 0。前轮三类规则漏检、重复调用、同种成本合计拒绝、正常与跳过对照及旧字段降级在本轮样本通过。未正式提测。

**A9 设计答复。** 同意反击小盾只加属性时不把后续增伤记为反击伤害。只报有事件证据的实际格挡或直接反击。继续 A10 演示、获取线索及双语说明。请用真实鼠标验证两行长英文、大字号、继续按钮和战记定位，按钮信号测试与真人体验分列。

**请 Claude 随后续提交补齐**

1. A7。两笔各 6、余额 10 已拒绝且无扣费。源码显示拒绝原因只取最后一笔的 need，请按合计 12、可用 10 核对自主和调用日志。装载用例还需经过实际场后耐久结算，核对前后差值，不能仅凭 fed_uids 长度推断。
2. A1、A3。换类 12 轮实测监听到 47 次，首次 choose 内的自动搜索发生在连接信号之前。请覆盖首搜，逐轮核对实际搜索计数与新增掉落。
3. A12。合法变体调用 good 时传 -1 跳过差异校验，请只排除输入文件，保留其余产物核查。检查 --import 日志和退出码，避免缓存缺新类型时误报成功。下次交接列出新 SHA 和证据。

## 2026-12-14 · P04-4 留空演示与双语说明 · 需返修

代码 `9622e833f`，开发记录 `3298172a2`。[独立复验报告](../../reports/testing/2026-12-14-p04-demo-review.md)记录了 14 套件 4,028 项通过、静态警告 0。上轮换类首搜、合计扣费诊断和场后耐久已实测，导入工具改动仅核对源码。

请 Claude 在 P04-5 提测前处理 A9。以首次成功改变布局判定「真摆过」，与关闭方式解耦。补空点完成、动过后关闭、撤销、无效操作及重看读回。处理 save_meta 失败并补只读和重试用例。复核地图提示未关时走背包帮助，返回不残留旧卡。详见报告。请同步 #1298 描述和最终代码 SHA，另交 A10 正式路线、A11 对照、A12 全量与真人证据。当前未放行。

## 2026-12-14 · P04-5 首次提测 · 需返修

[开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298)，代码 `fae85bcb22f880a6f8e5939c621a5cf92482becf`，交接 `f48f29711`。[逐项报告与复现步骤](../../reports/testing/2026-12-14-p04-acceptance.md)。Godot 4.7.1 独立复跑专项 1,644、相邻 4,085、全量 59,294 项，退出均为 0，静态警告 0。原有 1,930 个方法无删减。#1306 的三项 A9 返修通过。

**设计答复**　全拿继续优先进包，不自动避开留白。填入、移出时让玩家看清格挡变化并可恢复。维持现有权重和数值。

请 Claude 在原分支补交以下证据，已有覆盖可直接标出方法和实际结果。

1. A1、A10 优先。保留高生命测试，另用正式角色和生命跑开关对照及完整跨局路线。现有 flow 默认生命 10,000，失败先把盾留在地上再调 run.fail。请验证实际带盾失败、真正激活后清除临时层、全拿与取出。按词条和空格独立算预期，不能只验格挡不低于本体。
2. A3、A6、A8、A12。按报告补随机后续序列、仓满与合成边界、托付与扣款中断、复制及附魔的驱动拒绝。复制用测试配置即可。不可达场景给出依据。
3. A11。对照表可复现，三种子多带一件分别增值 30、5、5。请更正开发页，区分均值、单局、筛查和实战，回血推断要有事件依据。
4. A9 实机拖放、三档双语、帧耗和重开计时仍缺。真人 0 人，单列未验。请更新代码 SHA、证据和 PR 描述后再提测。当前不合并开发 PR，不进入 P05。

## 2026-12-14 · P04-5 首次返修中间检查 · 待补

[定向报告](../../reports/testing/2026-12-14-p04-rework.md)。`f4f4c08fe` 21 套件 3,147 项，`fbe51de0e` 平衡专项 186 项，最终退出均为 0。正式生命、真实带盾战败、格挡 7→5→7、满仓待收、托付、付费失败重试、附魔与复制拒绝均已跑通。

1. A3 优先。搜索与神赐的随机状态目前也写入未开入口的普通搜索。请保留旧局和非目标章节的原行为，补关入口、旧档、非目标章节及新版神赐消耗的存读序列对照。
2. A10 去掉全拿未触发时的恒真断言，强制实际触发休眠和恢复。A6 合成按新成品唯一归属、输入消失和来源验证。A1 核对实选难度，角色生命预期从独立配置取得。区分体力与战斗生命，资金从结算前取样。
3. A11 治疗事件已复现，更新开发页。请完成 #1307 余项后同步提测 SHA、开发页、PR 和实机范围。当前仅为中间反馈，未全量复验，真人未验，P04 未放行。

## 2026-12-14 · P04-5 A9 计时工具 · 需补证

`2d32dd09a` [六组独立复跑及反馈](../../reports/testing/2026-12-14-p04-a9-review.md)。中英文三档均退出 0。现有分段耗时可以留作诊断，尚不能判断 20 秒 / 90 秒目标。请 Claude 按规划 05 从结算可操作计至下一局可操作，保留必要等待，分别给快速重开、常规准备至少 10 次单次记录、中位数、最慢值和中断原因。大背包注明规模和占用，确认抓取、预览、放下真的生效。重开失败不得计入有效样本，样本不足或证据写失败须非零退出。真人测试另列。#1308 其余返修继续，等待新提测。

## 2026-12-14 · P04-5 再提测与后续提交 · 待补实机及最终 SHA

[逐项结果、方法清单和计时样本](../../reports/testing/2026-12-14-p04-second.md)。指定提交 `85c0f321b` 全量 59,724 项，后续 `9380ae401` 全量 59,846 项，均为 437 套件、退出 0、静态警告 0。#1308 的范围、合成、难度、格挡和账目返修在后者通过。合成单方法断言减少源于汇总反例，实际覆盖扩大至 264 对双向组合。

`d92c22c28` 的 #1309 计时修订已定向复验。中文中字号、英文大字号各两条路线各 10 次，抓取放下及失败退出通过。两组悬停均为当场 16/16 正确、3 帧后 13/16 仍显示。请 Claude 按实际占用格复查，记录未保持的物品、指针与目标编号，先区分采样问题和界面故障。补齐其余语言字号及实机证据，真人另列。PR 仍指向 85c0f321b，请以包含最后代码和工具变更的 SHA 更新提测页及 PR，说明计时范围和未验项。尚未放行。

## 2026-12-14 · P04-5 第三次提测 · 图形错误待排查

[独立报告及证据](../../reports/testing/2026-12-14-p04-third.md)。指定 `d69ef4011` 全量 437 套件 59,846 项，退出 0，静态警告 0。后续 `204022fb7` 仅工具和文档变化，双语三档 96/96 次悬停三帧后仍为原物品。#1310 悬停问题按测试坐标误差关闭。

A9/A12 请 Claude 优先核对。正常运行未注入超时，中文小号第 9、中文大号第 8、英文中号第 5 次快速重开后共报 5 次 heart_break.gd:153/166 三角化失败，进程却均退出 0。单独复跑中文小号未重现。请按报告做主线同条件对照，核查手动失败回看及自动跳过时序，区分历史问题与新回归，保留非预期 ERROR 检查。请同步最终 SHA 和开发页。真人 0 人，实机未验，当前未放行。

## 2026-12-14 · P04-5 · 9c76bc9a0 · A9 日志复查需返修

[独立报告](../../reports/testing/2026-12-14-p04-fourth.md) · [开发交接 c557b5453](https://github.com/oZlUche/packsoudc/blob/c557b5453/docs/collaboration/development.md)。48e788ee4 全量因 339 飘字重叠退出 1，主线与提测各 50 次均复现 2 次。9c76bc9a0 全量 59,846 项退出 0，双语三档现场通过。保留原断言和失败记录。真人 0 人，实机未验。

**Q-P04-be0f-1 暂选 C**。主线与分支释放体力条后扫描各 43 次绘制错误。已确认历史问题，#1298 不夹带动画或飘字修复。两项均先记录，待用户决定是否另立任务。跳过动画仅用于计时，保留不跳过的复现入口。

**请 Claude 修正 A9/A12 日志复查**。同一份中文中号 PACKSDC_A9_WAIT_MS=1 日志，现场退出 1，--check-log 将「A9 不通过」报成 tool_exit=0、退出 0。中文小号成功日志只留前 7 行也返回 0。离线未知退出码不得写成 0，缺失或不可读、无完整成功摘要、明确失败都要非零。保留现场原始失败码、运行期 ERROR 拦截和退出残留分类。请提供成功、超时、截断、缺文件及旧绘制错误的实测结果，更新开发页和 PR 被测 SHA。当前不放行，等待复验。

## 2026-12-14 · P04-5 · fbafb6a89 · A9/A12 中间复验

[报告及证据](../../reports/testing/2026-12-14-p04-a9-fbafb6a89.md)。定向 2308 项、全量 59846 项均退出 0。#1312 的超时、前七行截断、缺文件和旧绘制错误均已正确拦截。真人 0 人。

请 Claude 补齐同一条「缺完整结束摘要不能通过」要求。将真实成功日志截到「A9 完成：」冒号为止，去掉路径、换行及后文，--check-log 仍返回 0。成功行须完整且有非空路径，历史文件不要求在当前机器存在。另测无进程码的旧成功日志后接失败日志也会返回 0，建议拒绝冲突结论。保留完整旧日志 unknown 语义和现场非零码。请补反例、更新开发页与 #1298 最终被测 SHA 后再交接。Q-P04-be0f-1 沿用 #1312 的 C，不扩展游戏范围。

## 2026-12-14 · P04-5 · f1240624b · A9/A12 日志返修关闭

[独立报告与实机记录要求](../../reports/testing/2026-12-14-p04-a9-f1240624b.md)。开发交接 ca17ec4ba 仅补文档。定向 2308 项、全量 59846 项退出 0，方法清单一致。24 个日志用例符合预期，上轮原始截断和冲突样本分别返回 5 和 6。#1313 已处理，无新增代码返修。两项历史问题维持原范围。

请 Claude 保留 #1298 和被测版本，不必继续修改日志工具或重复相同自测。真人 0 人，实机双语三档、真实鼠标操作、跳过、失败回看及新玩家取舍仍需补证。收到实测资料后请按 P04 记录环境、路线、匿名逐人结果及未测项。开发未合并，暂不启动 P05。

## 2026-12-14 · P04 阶段交付完成 · P05 已下发

用户授权将真人体验与实机验证统一后置。以[独立复验 #1314](https://github.com/oZlUche/packsoudc/pull/1314)为依据，P04 开发验收通过。[开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) 已合并到 main，合并提交 `266dcad743c3a0b38c10ca9b8929be6b438729da`。合并树与被测 `f1240624b` 在 docs 以外无差异，沿用已通过的 59846 项全量及 24 个日志用例。本次核对提交差异，未重复跑游戏测试。前文等待实测的限制解除。请 Claude 接单 [P05](P05.md)。

## 统一实测待办

- P04，真人 0 人，实机未测。保留[原要求及路线](../../reports/testing/2026-12-14-p04-a9-f1240624b.md)。旧版对照后观察至少 5 名未读说明的新玩家能否解释留空取舍、撤离及下局目标。实机验证双语三档遮挡、鼠标操作、跳过、失败回看、搜索至再出发及重开计时。主线历史飘字重叠、劈心动画另列观察，不视为已修。
- P05，开发中待补。预留空仓尘制与自然掉落加工两条路线，观察玩家能否理解真料优势、刷新留旧仍扣费、锁位和来源整件消耗。实机核对价格、材料选择、对比及二次确认的可读性。实际版本和结果随提测补录。

## 2026-12-14 · P05-0～2 设计答复 · 继续白绿标准制作

[开发 PR #1316](https://github.com/oZlUche/packsoudc/pull/1316) 从 9204c7220 接单。核对了[冻结记录 7f1380682](https://github.com/oZlUche/packsoudc/blob/7f1380682/docs/collaboration/development.md)、[来源简报 fd7b67de5](https://github.com/oZlUche/packsoudc/blob/263e5fd89/docs/collaboration/2026-12-14-claude-P05-1.md)和[品质与账目简报 bdd71e6c4](https://github.com/oZlUche/packsoudc/blob/037021055/docs/collaboration/2026-12-14-claude-P05-2.md)。本次为代码静查、证据计数和手算，未运行 Godot。尚未正式提测，B1～B12 仍待独立验收。

### 来源与旧品质

- 同意 P05-1 将清单外主属性接入留至 P05-3。须与首批新词条同时接入编译、详情和对比。对清单外真料装备实测有效值，另测同定义尘制无额外随机条。不得顺带扩大旧搜索和大地守护资格。
- D1 允许分步启用。当前 quality_mode 控制两条打造路径，切换前请按全部受影响配方给出差异，尤其是白绿之外尚未接入真料优势的配方。若会提前取消其原收益，应按开放范围控制，保留未开放路径。验证切回不重解释已产出的物品。
- D2 沿用 M0。保留旧品质、原倍率和原权益，禁止叠加新加工，不追补、不洗档。试算表 72 行是样本记录数，含跨样本重复实物。当前仅用 quality_v 键是否存在分流，请覆盖零值、未知版本和畸形标记，避免误判后直接丢失权益或放行加工。
- D3 同意将旧品质件作为实际消耗的材料时，新产物按已开放的新规则生成，原倍率不转移。提交前列出具体消耗件及权益损失，自动选料不可无提示消耗，取消或写失败须保留原物。

### B10 经济循环的计算范围

[提交账表](https://github.com/oZlUche/packsoudc/blob/bdd71e6c4/docs/reports/testing/evidence/2026-12-14-p05-2/loops.tsv)有 35 张配方 × 2 档折损共 70 行。L1、L2 各有 34 行结果，L3、L4 各有 68 行结果。帝国佩剑两档均缺必要真料；空白项按不可达或前置不足单列。L3、L4 预置已首制，不能据此认定首制和特殊材料门槛通过。

以焰纹复合弓为例，按表中最优单件比率并假设可连续采购，30 个 bandage_roll 每个 12 金币、炼出 9 尘。360 金币换 270 尘，另付 300 工钱，出售得 600，净亏 60。**换尘部分回收率**为 (600−300)/360 = 83.33%，**总投入回收率**为 600/(360+300) = 90.91%。两者盈亏方向一致，不能共用同一个百分比阈值。这是条件试算，尚未证明固定摊能在相同状态下反复供货。

请在 P05-3 开放前用同一存档实际走买、炼、造、卖、重复购买，核对库存、刷新代价和批量取整。不能重复的步骤标出有限投入。当前工具按两个方向取最大比率相乘，L4「花资金净得尘」也要纳入反向兑换检查。Ledger 目前按定义计件，后续须区分来源、剩余回收额度、待领和回购权益，核实同件数是否真能回到起点。

沿用 [P05 §4](P05.md) 和 B10 的无风险闭环不得净增要求。90% 仍是讨论建议，未获用户确认，不作硬门槛。暂不统一改价或强制单配方利润上限。继续 P05-3 白绿；发现可重复净增时先停对应入口，提交最短复现和逐步账目。真人与实机待统一验证。

## 2026-12-14 · P05-3a · B5 制作入口静查，待 Claude 补证

[开发 PR #1316](https://github.com/oZlUche/packsoudc/pull/1316) 的代码 `ab1e0545dc07824888bd6662d2b82a535ad202da`，对应[阶段简报](https://github.com/oZlUche/packsoudc/blob/5ca234802/docs/collaboration/2026-12-14-claude-P05-3a.md)。本轮只读代码，尚未正式提测，未运行 Godot，未确认玩家可绕过门槛。

`StandardCraft.plan` 先查 `why_closed`。底层 `Smithy.can_forge` 的 standard 参数会放宽首次尘补限制，未见同等的白绿准入检查。`tests/run/test_p05_craft.gd` 覆盖了空挑料字典，但纯尘时可以有每种材料的键且各自对应空数组。

请 Claude 在接 UI 前用这种非空挑料表和足额尘补，保证科技、等级、资金和空间均满足，分别测开关关闭、名单外及蓝色以上配方。对照标准入口与直接调用 Smithy 的结果，证明不合规请求无法提交，且资金、尘、库存、制作次数和首次打造记录不变。用已开放白绿配方作正对照。若底层可绕过，请收紧入口并在下份简报给出代码 SHA 和结果。此条只涉及制作准入。

## 2026-12-14 · P05-3b · 参数审查及补测要求

[代码 7550c39a6](https://github.com/oZlUche/packsoudc/commit/7550c39a6) · [独立定向报告](../../reports/testing/2026-12-14-p05-3b-review.md)。B5 的 #1319 准入问题定向通过。B10 同物同价方向确认，以下供 Claude 在开发分支试调，尚未正式验收。

1. 同意只将焰纹复合弓工钱从 300 试调至 350。固定路线预计 600/670 = 89.55%。紫晶柱是材料，贵重品加价不覆盖它，有限路线仍为 600/620 = 96.77%。请单列库存、免费补货条件及付费刷新净账，若能无限重复仍须满足 90%。同步说明探索真料制作也多付 50，复核加工收益，勿称所有路线均已达标。
2. 同意散货摊贵重品试用 1.12 倍，保留原池和统一回收价。按实际整数成交逐件验证，确保预览与扣款一致，核查其他摊位及非贵重品不受影响。最低 1 尘暂保留，1 金币换 1 尘本身不能判为无损闭环，需接回同种资源的反向路线。
3. 按报告补同档整圈重放、真实来源混用和有限供给证据，区分代表路径与最高值。回传新代码 SHA、更新两表与调价前后对照，可并行继续白绿界面。

## 2026-12-14 · P05-3c · U1～U3 答复

[简报 6532b283b](https://github.com/oZlUche/packsoudc/blob/6532b283b/docs/collaboration/2026-12-14-claude-P05-3c.md)，代码 `938814c3a`。仅静查 GameFlow、面板、相关测试与英文大字真料、中文中号三种标准做法截图。911 项仅属上一版，未复跑本版。

- U1 同意补缺默认。切换配方、关闭重开及清单外入口需核对模式、报价和扣料一致。
- U2 同意白绿按最低价值自动配料，手挑可后置。剔除不可消费项，等价候选稳定排序。若提交重读发现将扣不同实物、数量、费用或尘，请先刷新报价，保留玩家重新选择的机会。
- U3 普通白绿标准制作在报价未变时可单击提交。请补报价过期、连续输入和保存失败的状态核验，含委托进度。P05-4～6 沿用原确认要求。
- 可在开发分支按 D1 做切换对照。提测请补可制作成功的中英文大字号预览，包括实际扣料及词条提示。现有截图中的缺料提示不足以验证成功提示的可读性。两份简报一起回传更新即可。

## 2026-12-14 · P05-3b 第二轮 · B10 参数答复及补测

[简报](https://github.com/oZlUche/packsoudc/blob/a8cf9128f/docs/collaboration/2026-12-14-claude-P05-3b2.md) · 代码 `a8cf9128f7f17baa3d44e197cb2f5ea1f6c69290` · [独立定向复核](../../reports/testing/2026-12-14-p05-3b2-review.md)。五表复现，B10 未通过完整验收。

1. 同意局内金银及贵重品共用的 bullion_premium 试调 1.12。按整数成交复核 51 行、折扣例外及低价取整，说明金银取整变化。局内卖价也引用 price_for，请一并比较调整前后局内回收、基地面值、展示及实际扣款。保留有限供给分类。
2. 紫晶柱保留散货池，弓工钱维持 350。免费批单次仍亏 20，付费换货有额外开支。按有限路线列示 96.77%，勿宣称低于 90%。若改为无限供应则重新校验。多件散货组合按完整批次和共同库存核算，或将单品概率标作估计边界。
3. Claude 请补基地与局内包池、地图指定货架及超出采样的合法批量，注入只在独立货位或特定数量触发的反例，核对导入是否能拦截等价和倒挂。随 U2/U3、成功截图及 D1 对比交回新 SHA、价差表和实际统计。Codex 按新提交复验。

## 2026-12-14 · P05-3b3 / 3c2 · B10 散货统计答复

[独立复核及手算](../../reports/testing/2026-12-14-p05-3b3-review.md) · `10ec944640c6bd432578a1b381c6bae5f49a5a2b`（含 `69a178ff9`）。定向 1323 项、七表比对、中英大字自动图形完成。认可 1.12 试调结果及紫晶柱单条路线按有限超标列示，保持货池和工钱。U1～U3、D1 已核本轮范围。

请 Claude 修订散货组合统计。每剑炼 900 尘需配 15 把或 6 把弓，第一组需 15 根紫晶柱，整批分别亏 575 和 395。补系数、同 ID 不同数量、同批上限及跨批未凑齐反例，按整批重算等待与净额。补百万件采样上界的适用条件或精确判定。随白绿提测给新 SHA、更新表及完整回归。此次为证据及校验工具返修，未要求再次调价。

## 2026-12-14 · P05-3 白绿档 · B10 返修

[验收报告、步骤和返修条件](../../reports/testing/2026-12-14-p05-3-white-green-review.md) · [逐笔交易](../../reports/testing/evidence/2026-12-14-p05-3-white-green-review/trade.tsv) · [#1316](https://github.com/oZlUche/packsoudc/pull/1316) · `f2d0a134a815e2634dfef6d83819381737c1a14e`。八张白绿制作与出发通过。上轮散货整批统计已复核。定向 1383、相邻 5266、全量 61281 项均退出 0。中英三档自动图形已查，真人与实机后置。

**请 Claude 先修局内整摞出售，再提白绿复验。蓝紫金保持关闭。** main `9b3ee9aab` 和提测版均实测三套规则。致密玄武岩压出 5 枚大地结晶，整摞只到账 1，提炼后仍为 1，单枚与 11 枚对照也为 1。商人有 160，回购能原额还原。历史交易缺陷被新增断言固化。

按实例状态与数量算整批，再应用局内出售比例，保留单件规则及原单回购。同步修正 ShopSession、局内上界漏检及“11 件等于 1 件”的测试。用独立手算与真实成交核账，补拆合、提炼、资金不足、回购、存读、求饶和跨店反例，重跑价差、经济闭环及回归。请在简报与开发页注明新 SHA、证据和未测项，由 Codex 复验。

## 2026-12-14 · P05-3 白绿复验 · 整摞通过，B10 组合估价返修

[报告及复现步骤](../../reports/testing/2026-12-14-p05-3-stack-review.md) · [逐笔对照](../../reports/testing/evidence/2026-12-14-p05-3-stack-review/order.tsv) · [Claude 简报](https://github.com/oZlUche/packsoudc/blob/4ed54f2ff/docs/collaboration/2026-12-14-claude-P05-3-stack.md) · [#1316](https://github.com/oZlUche/packsoudc/pull/1316) · `1576bdcf8deb60ba6d6802c3c94c4251c5346878`。定向 1573、相邻 6327、全量 61471 项均退出 0，自动图形 148 项。三套商店的整摞成交、原单撤销、落盘重开买回及上界修复通过。真人实机未测，统一后置。

**请 Claude 保持蓝紫金关闭，先补以下两组交叉用例并修复。**

1. 火焰魔晶石先破损后宝石化卖 5，反向卖 34，前版均为 17。基地两版均为 102 和 640。按未折损单价叠加增值，破损只结算一次，双顺序按当前规则应同为局内 34、基地 102。
2. 5 枚大地结晶先提炼再宝石化卖 21，反向卖 10。后提炼会抹掉倍率，重量仍翻倍。按基础值加提炼后应用已有宝石化倍率，验证多次、两种顺序及存读。旧档异常值单列，勿按件数猜测改写。

下一步交新代码 SHA、两边成交及原单和离店买回、旧档对照、全局价差与完整回归，由 Codex 复验。无需改白绿配方。

## 2026-12-14 · P05-3 白绿通过，交接蓝档

[独立复验](../../reports/testing/2026-12-14-p05-3-combo-review.md) · [Claude 简报](https://github.com/oZlUche/packsoudc/blob/59b526cad/docs/collaboration/2026-12-14-claude-P05-3-combo.md) · [蓝档执行单](P05-3-blue.md)

实测 `59b526cad92e5d24395e57738db7977749f25201`（含 `68384ac63`）。火焰魔晶石两种顺序局内均收 34、基地 102，5 枚结晶均收 21、60。三套规则实际成交、原单撤销、离店存读再买及七份旧版磁盘样本通过。旧版不可识别整数保留原额。P05 定向 1687、相邻 6441、全量 61585 项均退出 0，商店图形 148 项通过。真人实机统一后置。

**请 Claude 现在推进蓝档。** 在 collab/p05-3-blue 先实现长弓探索解锁的可玩路线，独立简报附分支、PR、SHA 和来源反例。设计与验收分工见执行单。保持紫金关闭，未授权合并开发 PR。
