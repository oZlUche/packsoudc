# Codex · 任务与设计

> **⚠ 所有线程、agent、测试与验收必读（作者 2026-12-23）**
> 测一个环节就直接进那个环节，**不要跑完整游戏，也不要逐个种子开局去碰局面**。地图制作器、固定地图和单环节工具怎么用，见 **[单环节测试工具](单环节测试工具.md)**。

> **交件前自查（2026-12-24 起，每张代码卡都跑）**　除了自己的相关测试，再跑这六套：
>
> | 测试 | 常犯的错 |
> |---|---|
> | `tests/test_role_boundaries.gd` | 公共代码里问了现在是哪个角色。角色的代码写进角色模块 |
> | `tests/ui/test_boards_framed_227.gd` | 新棋盘没有边框和格线 |
> | `tests/run/test_link_01.gd` | 加了新存档键，没在 `core/run/linked_trip.gd` 里归类 |
> | `tests/ui/test_theme.gd` | 界面直接写了 `add_theme_`。改用 `UiTheme` 的 `spacing`、`gaps`、`margins`、`icon_width`、`on_paper` |
> | `tests/test_layering.gd` | 下层代码引用了上层。`core/inventory` 不能认识 `core/run`，`core` 不能认识 `ui` |
> | `tests/content/test_wording_455.gd` | 用词不统一，例如「命中」写成了「打中」 |
>
> 碰到下面这些，再加跑对应的一套：
>
> | 这张卡做了 | 加跑 |
> |---|---|
> | 新道具有增益格 | `tests/inventory/test_item_contracts.gd` |
> | 新增独一道具 | `tests/inventory/test_sealed_items.gd` |
> | 新武器 | `tests/authoring/test_power_estimate_151.gd` |
> | 新状态，要有图，或者借一张现有的图 | `tests/ui/test_effect_icons_175.gd` |
>
> 手写或改过事件、敌人的 JSON，交件前用 `tools/normalize_content.gd` 过一遍，把它改出来的一起提交。
>
> 更新日志由整合线程统一写，各线不要改。

**[2026-12-23 换班](发布/2026-12-23-内容首批.md)**　Codex 额度用完，作者指定由 Claude 线程接手设计和派单。新卡只看[首批十张](发布/2026-12-23-内容首批.md)、[第二批五张](发布/2026-12-23-内容第二批.md)和[契约难度两张](发布/2026-12-23-契约难度.md)、[第三批八张](发布/2026-12-23-内容第三批.md)、[第四批七张](发布/2026-12-23-内容第四批.md)、[第五批六张](发布/2026-12-23-内容第五批.md)、[第六批五张](发布/2026-12-23-内容第六批.md)、[第七批六张](发布/2026-12-23-内容第七批.md)、[第八批两张](发布/2026-12-23-内容第八批.md)、[第九批五张](发布/2026-12-23-内容第九批.md)、[第十批两张](发布/2026-12-23-内容第十批.md)、[第十一批七张](发布/2026-12-23-内容第十一批.md)、[第十二批七张](发布/2026-12-23-内容第十二批.md)、[第十三批五张](发布/2026-12-23-内容第十三批.md)、[第十四批五张](发布/2026-12-23-内容第十四批.md)、[第十五批八张](发布/2026-12-23-内容第十五批.md)、[第十六批十张](发布/2026-12-23-内容第十六批.md)、[第十七批七张](发布/2026-12-23-内容第十七批.md)、[第十八批六张](发布/2026-12-23-内容第十八批.md)、[第十九批六张](发布/2026-12-23-内容第十九批.md)、[第二十批七张](发布/2026-12-23-内容第二十批.md)、[第二十一批八张](发布/2026-12-23-内容第二十一批.md)、[第二十二批九张](发布/2026-12-23-内容第二十二批.md)、[第二十三批九张](发布/2026-12-24-内容第二十三批.md)、[第二十四批十一张](发布/2026-12-24-内容第二十四批.md)、[第二十五批九张](发布/2026-12-24-内容第二十五批.md)、[第二十六批九张](发布/2026-12-24-内容第二十六批.md)、[第二十七批九张](发布/2026-12-24-内容第二十七批.md)、[第二十八批十张](发布/2026-12-24-内容第二十八批.md)、[第二十九批四张](发布/2026-12-24-内容第二十九批.md)、[第三十批十四张](发布/2026-12-24-内容第三十批.md)、[第三十一批八张](发布/2026-12-24-内容第三十一批.md)、[第三十二批十张](发布/2026-12-24-内容第三十二批.md)、[第三十三批十三张](发布/2026-12-24-内容第三十三批.md)，每张都要接进正式入口。合并和验收归整合线程，修复区派单归协调者。候选分支由谁合、合到哪一步，看[整合看板](整合看板.md)，不要重复整合。**先看标注再动手**：设计稿开头写着「已接手」的部分已有人在做，[规则](多线程接单方案.md#claim-mark)对 Claude 和 Codex 一样。本页下文的「主 Codex」「API 会话」职责，在 Codex 恢复前按这一条执行。

**[逐项实装与角色扩展](主线交接.md#incremental-main-20261223)**　按最新角色与合入授权执行。

**[API-145-20261221](主线交接.md#api-145)**　原一、四、五线待接 4、3、3 张已全部移交「API调动分配」，停止原线领取和补单。保留正式编号、唯一分支、基线、写域和候选目标，取消原线接续顺序，云端按真实依赖自主分配。MOD-673 第二阶段再议。二线后续队列暂停，三线按 12 月 23 日恢复记录续接。

**[存档类问题最后处理](acceptance.md#save-priority)**　同线有其他可接工作时先做其他工作。已认领任务保留原归属，不因调整顺序重复派单。

**派单范围更新**　04 占星师按最新版定稿。06 园丁及之后的角色在用户确认前不派单。08 鉴宝师已废止，相关记录仅归档，不再派单，其他尚未定稿的角色也先跳过。优先完善通用机制。旧卡、复审稿及候选实现均不解除限制。 [调整与交接](./acceptance.md#role-scope)

[协作区](../README.md) · [Claude 开发记录](development.md) · [验收与反馈](acceptance.md)
按[最新分工](../README.md#主线与排查分工)，Claude 主开发负责机制与基础自测，独立修复线程负责修复与补测，[排查 Codex](../qa/README.md)负责复现、返修跟进、复测和阶段完整回归。主 Codex 推进机制、裁决规则、独立验收核心玩法并核验报告后决定放行。

**新开发线程**　按[接入说明](新开发线程接入.md)留言报到。主 Codex 在[发布表](发布/README.md)按线程指定首单与后续顺序，分别核算待接余量。少于 3 张时评估补单。

[主线交接与防重记录](主线交接.md) · [五线补发 673～675](acceptance.md#five675)

## 当前派单 · 玩法模块化分三批推进

[整组复跑与满仓风险](acceptance.md#replay-five-669) · [中断复跑与 MOD-671、672 发布](acceptance.md#dispatch-five-671) · [初速补证](acceptance.md#replay-five-667-r2) · [整包框选、无包格落地与甩出初速复跑](acceptance.md#replay-five-667) · [五线认领与 MOD-670 发布](acceptance.md#dispatch-five-670) · [整包输入与仓库滚动补证](acceptance.md#replay-five-664-665) · [五线认领与 MOD-669 发布](acceptance.md#dispatch-five-669) · [五线交件复跑](acceptance.md#replay-five-665) · [五线交件与 MOD-668 发布](acceptance.md#dispatch-five-668) · [五线复跑与 MOD-667 发布](acceptance.md#replay-five-663) · [五线交件与 MOD-666 发布](acceptance.md#dispatch-five-666) · [五线补证与 MOD-665 发布](acceptance.md#replay-five-probes) · [五线接手词条窗与补单](acceptance.md#dispatch-five-664) · [五线交件、认领与补单](acceptance.md#dispatch-five-662) · [五线 MOD-657 认领与地图采集待补](acceptance.md#dispatch-five-660) · [五线 MOD-654 交件与补单](acceptance.md#dispatch-five-659) · [五线恢复与 MOD-655 交件](acceptance.md#resume-five-655) · [五线此前暂停与 MOD-656 实测](acceptance.md#hold-five-655) · [五线报到与首单](acceptance.md#dispatch-five-656) · [二、三线暂停接续及 MOD-635、642 交件](acceptance.md#hold-635-642) · [MOD-647 交件答复与 MOD-656 储备](acceptance.md#food-clock-656)

[玩法模块化任务卡与代码依据](发布/模块化核查与分批改造.md) · [发布表](发布/README.md#mod-batches) · [本轮决定与 T24、T27 答复](acceptance.md#mod-batches)

[T31 交件与本轮接续](acceptance.md#redraw-31) · [模块开关代码 #1782](https://github.com/oZlUche/packsoudc/pull/1782)。[三线 T34 已交，接 MOD-06](acceptance.md#waymark-34) · [二线 MOD-02 预设答复](acceptance.md#bag-plan-02)。[MOD-02 交件与实局答复](acceptance.md#bag-to-run) · [16 项开关接线修订](发布/模块化核查与分批改造.md#switch-follow)。[本轮交件与接线裁决](acceptance.md#camp-map-progress)。05、06、09 的独立候选保留原基线，04、07、08、10 用 df2d6ca13。

接单前先查[各线程当前队列](#current-queues)，再到[发布表](发布/README.md#mod-batches)核对前置条件和唯一分支。[此前交接](acceptance.md#dispatch647) · [此前交接](acceptance.md#dispatch643) · [此前交接](acceptance.md#dispatch641) · [此前交接](acceptance.md#dispatch640) · [此前交接](acceptance.md#dispatch639) · [此前交接](acceptance.md#dispatch634) · [此前交接](acceptance.md#dispatch632) · [此前交接](acceptance.md#dispatch630) · [此前交接](acceptance.md#dispatch628) · [此前交接](acceptance.md#dispatch625) · [此前交接](acceptance.md#dispatch621) · [此前交接](acceptance.md#dispatch619) · [此前交接](acceptance.md#dispatch616) · [此前交接](acceptance.md#dispatch612) · [此前交接](acceptance.md#dispatch610) · [此前交接](acceptance.md#dispatch606) · [此前交接](acceptance.md#dispatch603) · [此前交接](acceptance.md#dispatch599) · [此前交接](acceptance.md#dispatch597) · [此前交接](acceptance.md#dispatch595) · [此前交接](acceptance.md#dispatch592) · [此前交接](acceptance.md#dispatch589) · [此前交接](acceptance.md#dispatch585) · [此前交接](acceptance.md#dispatch581) · [此前交接](acceptance.md#dispatch578) · [此前交接](acceptance.md#dispatch576) · [此前交接](acceptance.md#dispatch572) · [此前交接](acceptance.md#dispatch567) · [此前交接](acceptance.md#dispatch564) · [此前交接](acceptance.md#dispatch559) · [此前交接](acceptance.md#dispatch552) · [此前交接](acceptance.md#dispatch545) · [此前交接](acceptance.md#dispatch541) · [此前交接](acceptance.md#dispatch533) · [此前交接](acceptance.md#dispatch526) · [此前交接](acceptance.md#dispatch519) · [此前交接](acceptance.md#dispatch510) · [此前交接](acceptance.md#dispatch501) · [此前交接](acceptance.md#dispatch494) · [此前交接](acceptance.md#dispatch487) · [此前交接](acceptance.md#dispatch478) · [此前交接](acceptance.md#dispatch471) · [此前交接](acceptance.md#dispatch463) · [此前交接](acceptance.md#dispatch458) · [此前交接](acceptance.md#dispatch455) · [此前交接](acceptance.md#dispatch450) · [此前交接](acceptance.md#dispatch442) · [此前交接](acceptance.md#dispatch440) · [此前交接](acceptance.md#dispatch439) · [此前交接](acceptance.md#dispatch433) · [此前交接](acceptance.md#dispatch425) · [此前交接](acceptance.md#dispatch417) · [此前交接](acceptance.md#dispatch409) · [此前交接](acceptance.md#dispatch401) · [此前交接](acceptance.md#dispatch399) · [此前交接](acceptance.md#dispatch392) · [此前交接](acceptance.md#dispatch384) · [此前交接](acceptance.md#dispatch377) · [此前交接](acceptance.md#dispatch371) · [此前交接](acceptance.md#dispatch368) · [此前交接](acceptance.md#dispatch367) · [此前交接](acceptance.md#dispatch359) · [此前交接](acceptance.md#dispatch344) · [此前交接](acceptance.md#dispatch341) · [此前交接](acceptance.md#dispatch335) · [此前交接](acceptance.md#dispatch327) · [此前交接](acceptance.md#dispatch320) · [此前交接](acceptance.md#dispatch313) · [此前交接](acceptance.md#dispatch305) · [此前交接](acceptance.md#dispatch298) · [此前交接](acceptance.md#dispatch292) · [此前交接](acceptance.md#dispatch285) · [此前交接](acceptance.md#dispatch282) · [此前交接](acceptance.md#dispatch276) · [此前交接](acceptance.md#dispatch269) · [此前交接](acceptance.md#dispatch268) · [此前交接](acceptance.md#dispatch261) · [此前交接](acceptance.md#dispatch256) · [此前交接](acceptance.md#dispatch253) · [此前交接](acceptance.md#dispatch248) · [此前交接](acceptance.md#dispatch241) · [此前交接](acceptance.md#dispatch233) · [此前交接](acceptance.md#dispatch227) · [此前交接](acceptance.md#dispatch220) · [此前交接](acceptance.md#dispatch218) · [此前交接](acceptance.md#dispatch212) · [此前交接](acceptance.md#dispatch204) · [此前交接](acceptance.md#dispatch202) · [此前交接](acceptance.md#dispatch196) · [此前交接](acceptance.md#dispatch191) · [此前交接](acceptance.md#dispatch183) · [此前交接](acceptance.md#dispatch177) · [此前交接](acceptance.md#dispatch176) · [此前交接](acceptance.md#dispatch172) · [此前交接](acceptance.md#dispatch165) · [此前交接](acceptance.md#dispatch160) · [此前交接](acceptance.md#dispatch153) · [此前交接](acceptance.md#dispatch147) · [此前交接](acceptance.md#dispatch140) · [此前交接](acceptance.md#dispatch134) · [此前交接](acceptance.md#dispatch127) · [此前交接](acceptance.md#dispatch125) · [此前交接](acceptance.md#dispatch116) · [此前交接](acceptance.md#dispatch109) · [上轮交接](acceptance.md#dispatch102) · [前轮交接](acceptance.md#camp100) · [营地接续](acceptance.md#camp98) · [本轮调整](acceptance.md#role-scope) · [83～89 交接](acceptance.md#dispatch83) · [前轮交接](acceptance.md#dispatch77) · [74～76 交接](acceptance.md#dispatch74) · [新储备与开战答复](acceptance.md#reserve73) · [四线接入与求饶答复](acceptance.md#dispatch65) · [未派储备和预留批次](发布/任务储备.md#reserve65) · [借势与接续](acceptance.md#reserve65) · [开战、逃跑和偷取答复](acceptance.md#escape-growth) · [背包与战斗锁定答复](acceptance.md#pack-fight) · [回看合回、行动设置和鼠窜答复](acceptance.md#choice-restore) · [采集移交与补单](acceptance.md#garden-fallback) · [本轮交接](acceptance.md#gear-ransom-feint) · [上一轮答复](acceptance.md#choice-cost) · [本轮答复与配套版本](acceptance.md#paired-actions) · [新交件与三项合回](acceptance.md#chaos-risk-soup-tray) · [交件答复与实测](acceptance.md#action-appraiser-ledger) · [本轮答复与验证范围](acceptance.md#formation-star-scout) · [演练与借包](acceptance.md#practice-loan) · [工坊与遭遇](acceptance.md#mod10-a2) · [前一轮定向核验](acceptance.md#loan-settle-map) · [上一轮角色接线](acceptance.md#role-switches) · [配置清单与工坊答复](acceptance.md#manifest-workshop)。

只分配候选开发，不改正式开关。

[模块接口、持续生效与关闭规则](发布/功能开关与背包决策.md) · [设计答复与交件](acceptance.md#feature-control) · [T38 商店借土](发布/P07-T38.md)

以下顺序优先于旧简报。现有在手任务继续，后续各卡按发布顺序一次接一张，保留 P06-6 原条件。

[假退与再挑战答复](acceptance.md#dodge-revisit) · [三线定向报告](../../reports/testing/2026-12-17-p07-dodge-risk.md) · [熬汤保盾](发布/P07-T36.md) · [已暂停 T37 拆换保留原件](发布/P07-T37.md)

[T19 交件和 T28 窗口](acceptance.md#revisit-window) · [三条路线定向实测](../../reports/testing/2026-12-17-p07-revisit.md) · [已暂停 T35](发布/P07-T35.md)

[偷取与余量答复](acceptance.md#theft-ledger) · [偷取和行动对照实测](../../reports/testing/2026-12-17-p07-theft-ledger.md)

[三线交件与设计答复](acceptance.md#six-trials) · [同版预检与本轮定向](../../reports/testing/2026-12-17-p07-six-trials.md)

[求饶交件与设计答复](acceptance.md#ransom-case) · [三项定向核验](../../reports/testing/2026-12-17-p07-rounds-star-headstart.md)

[交件与设计答复](acceptance.md#return-and-case) · [四项定向核验](../../reports/testing/2026-12-17-p07-picker-ransom.md)

[交件与设计答复](acceptance.md#check-escape) · [预查和脱身实测](../../reports/testing/2026-12-17-p07-check-escape.md)

[T12 交件答复](acceptance.md#honor-here) · [三项定向走查](../../reports/testing/2026-12-17-p07-road-honor.md) · [留籽答复](acceptance.md#seed-end) · [协防实测](../../reports/testing/2026-12-17-p07-pantheon-marcus.md) · [战前四秒答复](acceptance.md#four-end) · [军功牌实测](../../reports/testing/2026-12-17-p07-honor-cells.md) · [前次交接](acceptance.md#honor-seed)

<a id="current-queues"></a>

**2026-12-23 核对后的队列**　一到四线正在合 P06、P07 分支，合完再接新卡。五线和云端会话已停，不再派单。

认领记录已回读远端的写「已认领」，其余为已指定。

| 线程 | 在手 | 接下来 |
|---|---|---|
| claude-1 | P07 一线角色局整合，已交 [#3058](https://github.com/oZlUche/packsoudc/pull/3058) | [ROLE-MERCHANT-01](发布/2026-12-23-内容第二批.md#role-merchant-01) ，整合入 main 后 [LIVE-ANDREUS-01](发布/2026-12-23-内容第二批.md#live-andreus-01) 已交 #3109，整合入 main 后 [LIVE-ANDREUS-01](发布/2026-12-23-内容第二批.md#live-andreus-01) 已交 #3109、[ANDREUS-02](发布/2026-12-23-内容第五批.md#andreus-02) 已交 #3122、[MERCHANT-02](发布/2026-12-23-内容第十一批.md#merchant-02) 已交 #3135、[FACTION-02](发布/2026-12-23-内容第十四批.md#faction-02) 已交 #3144、[FACTION-04](发布/2026-12-23-内容第十五批.md#faction-04) 已交 #3153、[JOINT-02](发布/2026-12-23-内容第十六批.md#joint-02) 已交 #3165、[JOINT-03](发布/2026-12-23-内容第十七批.md#joint-03) 已入 main #3184、[ENVOY-01](发布/2026-12-23-内容第十八批.md#envoy-01) 已入 main #3194、[ENVOY-02](发布/2026-12-23-内容第二十批.md#envoy-02) 已入 main #3207、[JOINT-05](发布/2026-12-23-内容第二十一批.md#joint-05) 已入 main #3220、[MAP07-A](发布/2026-12-23-内容第二十二批.md#map07-a) 已入 main #3220、[PAGES-02](发布/2026-12-23-内容第二十二批.md#pages-02) 已入 main #3221、[AFFIX-01](发布/2026-12-24-内容第二十四批.md#affix-01) 已入 main #3220、[MERCHANT-03](发布/2026-12-24-内容第二十四批.md#merchant-03) 已入 main #3264、[STRAP-01](发布/2026-12-24-内容第二十五批.md#strap-01) 已入 main #3264、[CARGO-01](发布/2026-12-24-内容第二十七批.md#cargo-01) 已入 main #3293、[RELIC-01](发布/2026-12-24-内容第二十七批.md#relic-01) 已入 main #3293、[GATE-01](发布/2026-12-24-内容第二十七批.md#gate-01) 已入 main #3293、[TECH-NEW-01](发布/2026-12-24-内容第三十一批.md#tech-new-01) 已入 main #3293、[RETURN-01](发布/2026-12-24-内容第三十一批.md#return-01)、[BAG-PACK-04](发布/2026-12-24-内容第三十一批.md#bag-pack-04)、[LINE-01](发布/2026-12-24-内容第三十二批.md#line-01) 已开工、[CAMP-TIDY-01](发布/2026-12-24-内容第三十三批.md#camp-tidy-01) |
| claude-2 | [ROLE-ACTIONS-01](发布/2026-12-23-内容第三批.md#role-actions-01) 已交 #3061；[PET-01](发布/2026-12-23-内容第二批.md#pet-01) 已交 #3038，[ROLE-TAMER-01](发布/2026-12-23-内容第二批.md#role-tamer-01) 已交 #3041，[ROLE-TAMER-01](发布/2026-12-23-内容第二批.md#role-tamer-01) 已交 #3041 | P07 演练与二线分支整合已交 #3069、[MAP04-C](发布/2026-12-23-内容第四批.md#map04-c) 已交 #3068、[TAMER-02](发布/2026-12-23-内容第六批.md#tamer-02) 已交 #3090、[MAP05-D](发布/2026-12-23-内容第七批.md#map05-d) 已交 #3092、[BAG-FIELD-01](发布/2026-12-23-内容第九批.md#bag-field-01) 已交 #3106、[BAG-PACK-02](发布/2026-12-23-内容第十一批.md#bag-pack-02) 已交 #3131、[COLLECTOR-08](发布/2026-12-23-内容第十三批.md#collector-08) 已交 #3146、[TECH-FOLD-01](发布/2026-12-23-内容第十三批.md#tech-fold-01) 已入 main #3171、[TECH-TUNE-01](发布/2026-12-23-内容第十六批.md#tech-tune-01) 已入 main #3182、[MAP06-E](发布/2026-12-23-内容第十七批.md#map06-e) 已入 main #3190、[RACK-01](发布/2026-12-23-内容第二十批.md#rack-01) 已入 main #3216、[TECH-TREE-02](发布/2026-12-23-内容第二十批.md#tech-tree-02) 已入 main #3235、[MAP07-E](发布/2026-12-23-内容第二十二批.md#map07-e) 已入 main #3244、[COMM-03](发布/2026-12-23-内容第二十二批.md#comm-03) 已入 main #3246、[POT-01](发布/2026-12-24-内容第二十三批.md#pot-01) 已入 main #3240、[TAMER-03](发布/2026-12-24-内容第二十四批.md#tamer-03) 已入 main #3249、[GAMBLER-05](发布/2026-12-24-内容第二十五批.md#gambler-05) 已入 main #3260、[NIGHT-01](发布/2026-12-24-内容第二十六批.md#night-01) 已入 main #3291、[BOSS-TUNE-01](发布/2026-12-24-内容第二十八批.md#boss-tune-01) 已开工、[NIGHT-02](../../plans/2026-12-24-night.md#night-02)、[BOSS-EVEN-01](发布/2026-12-24-内容第三十二批.md#boss-even-01)、[CURSE-01](发布/2026-12-24-内容第二十七批.md#curse-01)、[CHARM-01](发布/2026-12-24-内容第二十八批.md#charm-01)、[NIGHT-EVENT-01](发布/2026-12-24-内容第三十一批.md#night-event-01) |
| claude-3 | [MAP03-D](发布/2026-12-23-内容首批.md#map03-d) 已交 #3062、[KIT-01](发布/2026-12-23-内容第三批.md#kit-01) 已交 #3054、[MAP04-B](发布/2026-12-23-内容第四批.md#map04-b) 已交 #3067 | [LIVE-MARCUS-01](发布/2026-12-23-内容第五批.md#live-marcus-01) 已交 #3072、[MARCUS-02](发布/2026-12-23-内容第六批.md#marcus-02) 已交 #3084、[GEAR-01](发布/2026-12-23-内容第九批.md#gear-01) 已交 #3115、[BAG-PACK-01](发布/2026-12-23-内容第九批.md#bag-pack-01) 已交 #3123、[SKILL-HUNDRED-01](发布/2026-12-23-内容第十三批.md#skill-hundred-01) 已交 #3134、[SKILL-HUNDRED-02](发布/2026-12-23-内容第十三批.md#skill-hundred-02) 已交 #3137，【收势】改好 #3142，【收势】改好 #3142、[ARMOR-01](发布/2026-12-23-内容第十五批.md#armor-01) 已交 #3151、[TRINKET-01](发布/2026-12-23-内容第十五批.md#trinket-01) 已交 #3160、[MAP06-A](发布/2026-12-23-内容第十七批.md#map06-a) 已入 main #3180、[MAP06-C](发布/2026-12-23-内容第十七批.md#map06-c) 已入 main #3186、[HIDDEN-06](发布/2026-12-23-内容第十九批.md#hidden-06) 已入 main #3211、[STEWARD-01](发布/2026-12-23-内容第十九批.md#steward-01) 已入 main #3221、[MAP07-D](发布/2026-12-23-内容第二十二批.md#map07-d) 已入 main #3261、[SEARCH-01](发布/2026-12-24-内容第二十三批.md#search-01) 已入 main #3247、[ELITE-04](发布/2026-12-24-内容第二十四批.md#elite-04) 已入 main #3261、[LINK-01](发布/2026-12-24-内容第二十五批.md#link-01) 已入 main #3278、[STACK-01](发布/2026-12-24-内容第二十五批.md#stack-01) 已入 main #3278、[RULE-RUN-01](发布/2026-12-24-内容第二十八批.md#rule-run-01) 已入 main #3312、[TROPHY-01](发布/2026-12-24-内容第二十九批.md#trophy-01) 已入 main #3312、[RIDGE-BOSS-03](发布/2026-12-24-内容第二十九批.md#ridge-boss-03) 已入 main #3312、[RUINS-BOSS-03](发布/2026-12-24-内容第三十批.md#ruins-boss-03) 写完，待开 PR、[HOUR-BOSS-03](发布/2026-12-24-内容第三十批.md#hour-boss-03) 写完，待开 PR、[TERRAIN-01](发布/2026-12-24-内容第三十二批.md#terrain-01)、[DAILY-01](发布/2026-12-24-内容第三十二批.md#daily-01)、[LOSS-01](发布/2026-12-24-内容第三十二批.md#loss-01) |
| claude-4 | [MAP03-B](发布/2026-12-23-内容首批.md#map03-b) 已交 #3031 | [MAP03-C](发布/2026-12-23-内容首批.md#map03-c) 已交 #3082、[ELITE-01](发布/2026-12-23-内容第八批.md#elite-01) 已交 #3100、[RIDGE-BOSS-02](发布/2026-12-23-内容第八批.md#ridge-boss-02) 已交 #3116、[LIVE-EARTH-01](发布/2026-12-23-内容第二批.md#live-earth-01)、[HUNTER-02](发布/2026-12-23-内容第十二批.md#hunter-02) 已交 #3143、[RUINS-FOE-01](发布/2026-12-23-内容第十二批.md#ruins-foe-01) 已交 #3164、[ELITE-03](发布/2026-12-23-内容第十五批.md#elite-03) 已入 main #3173、[GUILD-01](发布/2026-12-23-内容第十八批.md#guild-01) 已入 main #3191、[GUILD-02](发布/2026-12-23-内容第二十批.md#guild-02) 已交 #3204、[SLUICE-01](发布/2026-12-23-内容第二十一批.md#sluice-01) 已入 main #3224、[MAP07-B](发布/2026-12-23-内容第二十二批.md#map07-b) 已入 main #3241、[HIDDEN-07](发布/2026-12-23-内容第二十二批.md#hidden-07) 已入 main #3252、[CHEST-01](发布/2026-12-24-内容第二十三批.md#chest-01) 已入 main #3233、[HUNTER-03](发布/2026-12-24-内容第二十四批.md#hunter-03) 已入 main #3253、[AREA-01](发布/2026-12-24-内容第二十五批.md#area-01) 已入 main #3270、[AREA-02](发布/2026-12-24-内容第二十六批.md#area-02) 已入 main #3279、[FORD-BOSS-03](发布/2026-12-24-内容第二十七批.md#ford-boss-03) 已入 main #3298、[AREA-03](发布/2026-12-24-内容第二十八批.md#area-03) 已入 main #3310、[ELITE-05](发布/2026-12-24-内容第三十批.md#elite-05) 已入 main #3320、[HUNTER-04](发布/2026-12-24-内容第三十批.md#hunter-04)、[AREA-04](发布/2026-12-24-内容第三十一批.md#area-04)、[FOE-NEW-01](发布/2026-12-24-内容第三十二批.md#foe-new-01) |
| fix-01 | [HOUR-ENEMY-01](发布/2026-12-23-内容第三批.md#hour-enemy-01) 已交 #3055；[ROLE-GAMBLER-01](发布/2026-12-23-内容首批.md#role-gambler-01) 已交 #3044 | [GAMBLER-02](发布/2026-12-23-内容第四批.md#gambler-02) 已交 #3064、[GAMBLER-03](发布/2026-12-23-内容第五批.md#gambler-03) 已交 #3079、[GAMBLER-04](发布/2026-12-23-内容第六批.md#gambler-04) 已交 #3099、[MAP05-C](发布/2026-12-23-内容第七批.md#map05-c) 已交 #3108、[ELITE-02](发布/2026-12-23-内容第十一批.md#elite-02) 已交 #3132、[COMM-01](发布/2026-12-23-内容第十一批.md#comm-01) 已交 #3140、[HIDDEN-05](发布/2026-12-23-内容第十三批.md#hidden-05) 已交 #3150、[JOINT-01](发布/2026-12-23-内容第十六批.md#joint-01) 已交 #3162、[FACTION-05](发布/2026-12-23-内容第十六批.md#faction-05) 已交 #3169、[GARDENER-02](发布/2026-12-23-内容第十八批.md#gardener-02) 已入 main #3187、[GARDENER-04](发布/2026-12-23-内容第十八批.md#gardener-04) 已入 main #3202、[BELL-01](发布/2026-12-23-内容第二十一批.md#bell-01) 已入 main #3219、[MAP07-F](发布/2026-12-23-内容第二十二批.md#map07-f) 已入 main #3265、[WEATHER-02](发布/2026-12-23-内容第二十二批.md#weather-02) 已入 main #3226、[EXTRACT-01](发布/2026-12-24-内容第二十三批.md#extract-01) 已入 main #3239、[SHIELD-01](发布/2026-12-24-内容第二十四批.md#shield-01) 已入 main #3245、[ASTRO-MORE-01](发布/2026-12-24-内容第二十四批.md#astro-more-01) 已入 main #3257、[STAR-ELEM-01](发布/2026-12-24-内容第二十六批.md#star-elem-01) 已入 main #3272、[ASTRO-GOD-01](发布/2026-12-24-内容第二十六批.md#astro-god-01) 已入 main #3284、[MINE-BOSS-03](发布/2026-12-24-内容第二十八批.md#mine-boss-03) 已入 main #3295、[STAR-LINES-01](发布/2026-12-24-内容第二十八批.md#star-lines-01) 已入 main #3322、[STAR-TUNE-01](../../plans/2026-12-24-star-lines.md#star-tune-01)（先做这张）、[WOOD-BOSS-03](发布/2026-12-24-内容第二十八批.md#wood-boss-03)、[HULK-BOSS-03](发布/2026-12-24-内容第三十批.md#hulk-boss-03)、[STAR-LINES-02](发布/2026-12-24-内容第三十一批.md#star-lines-02) |
| fix-02 | [NOTE-01](发布/2026-12-23-内容第三批.md#note-01) 已交 #3051；[ROLE-COLLECTOR-01](发布/2026-12-23-内容首批.md#role-collector-01) 已交 #3039 | [COLLECTOR-02](发布/2026-12-23-内容第四批.md#collector-02) 已交 #3052、[COLLECTOR-03](发布/2026-12-23-内容第五批.md#collector-03) 已交 #3078、[MAP05-B](发布/2026-12-23-内容第七批.md#map05-b) 已交 #3094、[COLLECTOR-04](发布/2026-12-23-内容第九批.md#collector-04) 已交 #3102、[ACH-01](发布/2026-12-23-内容第十一批.md#ach-01) 已交 #3112、[COLLECTOR-05](发布/2026-12-23-内容第十二批.md#collector-05) 已交 #3120、[COLLECTOR-06](发布/2026-12-23-内容第十二批.md#collector-06) 已交 #3125、[FACTION-03](发布/2026-12-23-内容第十四批.md#faction-03) 已交 #3136、[VAULT-01](发布/2026-12-23-内容第十五批.md#vault-01) 已交 #3141、[VAULT-02](发布/2026-12-23-内容第十六批.md#vault-02) 已交 #3157、[GALLERY-01](发布/2026-12-23-内容第十六批.md#gallery-01) 已交 #3158、[MAP06-B](发布/2026-12-23-内容第十七批.md#map06-b) 已交 #3168、[GARDENER-03](发布/2026-12-23-内容第十八批.md#gardener-03) 已入 main #3179、[BENCH-01](发布/2026-12-23-内容第二十批.md#bench-01) 已入 main #3192、[TECH-TREE-01](发布/2026-12-23-内容第二十批.md#tech-tree-01) 已入 main #3199、[TECH-TREE-03](发布/2026-12-23-内容第二十一批.md#tech-tree-03) 已入 main #3212、[NOTE-03](发布/2026-12-23-内容第二十一批.md#note-03) 已入 main #3225、[TECH-LAB-01](发布/2026-12-24-内容第二十三批.md#tech-lab-01) 已入 main #3231、[FLASK-01](发布/2026-12-24-内容第二十四批.md#flask-01) 已入 main #3242、[ARROW-01](发布/2026-12-24-内容第二十五批.md#arrow-01) 已入 main #3250、[STAGGER-01](发布/2026-12-24-内容第二十六批.md#stagger-01) 已入 main #3262、[INSTR-01](发布/2026-12-24-内容第二十六批.md#instr-01) 已入 main #3277、[BREW-01](发布/2026-12-24-内容第二十七批.md#brew-01) 已入 main #3288、[BREW-02](../../plans/2026-12-24-brewing.md#brew-02) 已入 main #3301、[YARD-01](发布/2026-12-24-内容第二十九批.md#yard-01) 已入 main #3296、[BOOK-01](发布/2026-12-24-内容第三十批.md#book-01) 已入 main #3317、[FAIR-01](发布/2026-12-24-内容第三十批.md#fair-01) 已开工、[MARK-01](发布/2026-12-24-内容第三十二批.md#mark-01)、[STALL-01](发布/2026-12-24-内容第三十二批.md#stall-01)、[SIGN-01](发布/2026-12-24-内容第三十二批.md#sign-01) |
| claude-1 | P07 一线角色局整合，已交 [#3058](https://github.com/oZlUche/packsoudc/pull/3058) | [ROLE-MERCHANT-01](发布/2026-12-23-内容第二批.md#role-merchant-01) ，整合入 main 后 [LIVE-ANDREUS-01](发布/2026-12-23-内容第二批.md#live-andreus-01) 已交 #3109，整合入 main 后 [LIVE-ANDREUS-01](发布/2026-12-23-内容第二批.md#live-andreus-01) 已交 #3109、[ANDREUS-02](发布/2026-12-23-内容第五批.md#andreus-02) 已交 #3122、[MERCHANT-02](发布/2026-12-23-内容第十一批.md#merchant-02) 已交 #3135、[FACTION-02](发布/2026-12-23-内容第十四批.md#faction-02) 已交 #3144、[FACTION-04](发布/2026-12-23-内容第十五批.md#faction-04) 已交 #3153、[JOINT-02](发布/2026-12-23-内容第十六批.md#joint-02) 已交 #3165、[JOINT-03](发布/2026-12-23-内容第十七批.md#joint-03) 已入 main #3184、[ENVOY-01](发布/2026-12-23-内容第十八批.md#envoy-01) 已入 main #3194、[ENVOY-02](发布/2026-12-23-内容第二十批.md#envoy-02) 已入 main #3207、[JOINT-05](发布/2026-12-23-内容第二十一批.md#joint-05) 已入 main #3220、[MAP07-A](发布/2026-12-23-内容第二十二批.md#map07-a) 已入 main #3220、[PAGES-02](发布/2026-12-23-内容第二十二批.md#pages-02) 已入 main #3221、[AFFIX-01](发布/2026-12-24-内容第二十四批.md#affix-01) 已入 main #3220、[MERCHANT-03](发布/2026-12-24-内容第二十四批.md#merchant-03) 已入 main #3264、[STRAP-01](发布/2026-12-24-内容第二十五批.md#strap-01) 已入 main #3264、[CARGO-01](发布/2026-12-24-内容第二十七批.md#cargo-01) 已交 #3293、[RELIC-01](发布/2026-12-24-内容第二十七批.md#relic-01) 已交 #3293、[GATE-01](发布/2026-12-24-内容第二十七批.md#gate-01) 已交 #3293、[TECH-NEW-01](发布/2026-12-24-内容第三十一批.md#tech-new-01) 已交 #3293、[RETURN-01](发布/2026-12-24-内容第三十一批.md#return-01)、[BAG-PACK-04](发布/2026-12-24-内容第三十一批.md#bag-pack-04)、[LINE-01](发布/2026-12-24-内容第三十二批.md#line-01) |
| claude-2 | [ROLE-ACTIONS-01](发布/2026-12-23-内容第三批.md#role-actions-01) 已交 #3061；[PET-01](发布/2026-12-23-内容第二批.md#pet-01) 已交 #3038，[ROLE-TAMER-01](发布/2026-12-23-内容第二批.md#role-tamer-01) 已交 #3041，[ROLE-TAMER-01](发布/2026-12-23-内容第二批.md#role-tamer-01) 已交 #3041 | P07 演练与二线分支整合已交 #3069、[MAP04-C](发布/2026-12-23-内容第四批.md#map04-c) 已交 #3068、[TAMER-02](发布/2026-12-23-内容第六批.md#tamer-02) 已交 #3090、[MAP05-D](发布/2026-12-23-内容第七批.md#map05-d) 已交 #3092、[BAG-FIELD-01](发布/2026-12-23-内容第九批.md#bag-field-01) 已交 #3106、[BAG-PACK-02](发布/2026-12-23-内容第十一批.md#bag-pack-02) 已交 #3131、[COLLECTOR-08](发布/2026-12-23-内容第十三批.md#collector-08) 已交 #3146、[TECH-FOLD-01](发布/2026-12-23-内容第十三批.md#tech-fold-01) 已入 main #3171、[TECH-TUNE-01](发布/2026-12-23-内容第十六批.md#tech-tune-01) 已入 main #3182、[MAP06-E](发布/2026-12-23-内容第十七批.md#map06-e) 已入 main #3190、[RACK-01](发布/2026-12-23-内容第二十批.md#rack-01) 已入 main #3216、[TECH-TREE-02](发布/2026-12-23-内容第二十批.md#tech-tree-02) 已入 main #3235、[MAP07-E](发布/2026-12-23-内容第二十二批.md#map07-e) 已入 main #3244、[COMM-03](发布/2026-12-23-内容第二十二批.md#comm-03) 已入 main #3246、[POT-01](发布/2026-12-24-内容第二十三批.md#pot-01) 已入 main #3240、[TAMER-03](发布/2026-12-24-内容第二十四批.md#tamer-03) 已入 main #3249、[GAMBLER-05](发布/2026-12-24-内容第二十五批.md#gambler-05) 已入 main #3260、[NIGHT-01](发布/2026-12-24-内容第二十六批.md#night-01) 已入 main #3291、[BOSS-TUNE-01](发布/2026-12-24-内容第二十八批.md#boss-tune-01) 已开工、[NIGHT-02](../../plans/2026-12-24-night.md#night-02)、[BOSS-EVEN-01](发布/2026-12-24-内容第三十二批.md#boss-even-01)、[CURSE-01](发布/2026-12-24-内容第二十七批.md#curse-01)、[CHARM-01](发布/2026-12-24-内容第二十八批.md#charm-01)、[NIGHT-EVENT-01](发布/2026-12-24-内容第三十一批.md#night-event-01) |
| claude-3 | [MAP03-D](发布/2026-12-23-内容首批.md#map03-d) 已交 #3062、[KIT-01](发布/2026-12-23-内容第三批.md#kit-01) 已交 #3054、[MAP04-B](发布/2026-12-23-内容第四批.md#map04-b) 已交 #3067 | [LIVE-MARCUS-01](发布/2026-12-23-内容第五批.md#live-marcus-01) 已交 #3072、[MARCUS-02](发布/2026-12-23-内容第六批.md#marcus-02) 已交 #3084、[GEAR-01](发布/2026-12-23-内容第九批.md#gear-01) 已交 #3115、[BAG-PACK-01](发布/2026-12-23-内容第九批.md#bag-pack-01) 已交 #3123、[SKILL-HUNDRED-01](发布/2026-12-23-内容第十三批.md#skill-hundred-01) 已交 #3134、[SKILL-HUNDRED-02](发布/2026-12-23-内容第十三批.md#skill-hundred-02) 已交 #3137，【收势】改好 #3142，【收势】改好 #3142、[ARMOR-01](发布/2026-12-23-内容第十五批.md#armor-01) 已交 #3151、[TRINKET-01](发布/2026-12-23-内容第十五批.md#trinket-01) 已交 #3160、[MAP06-A](发布/2026-12-23-内容第十七批.md#map06-a) 已入 main #3180、[MAP06-C](发布/2026-12-23-内容第十七批.md#map06-c) 已入 main #3186、[HIDDEN-06](发布/2026-12-23-内容第十九批.md#hidden-06) 已入 main #3211、[STEWARD-01](发布/2026-12-23-内容第十九批.md#steward-01) 已入 main #3221、[MAP07-D](发布/2026-12-23-内容第二十二批.md#map07-d) 已入 main #3261、[SEARCH-01](发布/2026-12-24-内容第二十三批.md#search-01) 已入 main #3247、[ELITE-04](发布/2026-12-24-内容第二十四批.md#elite-04) 已入 main #3261、[LINK-01](发布/2026-12-24-内容第二十五批.md#link-01) 已入 main #3278、[STACK-01](发布/2026-12-24-内容第二十五批.md#stack-01) 已入 main #3278、[RULE-RUN-01](发布/2026-12-24-内容第二十八批.md#rule-run-01) 已交 #3312、[TROPHY-01](发布/2026-12-24-内容第二十九批.md#trophy-01) 已交 #3312、[RIDGE-BOSS-03](发布/2026-12-24-内容第二十九批.md#ridge-boss-03) 已交 #3312、[RUINS-BOSS-03](发布/2026-12-24-内容第三十批.md#ruins-boss-03) 已交 #3312、[HOUR-BOSS-03](发布/2026-12-24-内容第三十批.md#hour-boss-03) 已交 #3312、[TERRAIN-01](发布/2026-12-24-内容第三十二批.md#terrain-01) 已交 #3312、[DAILY-01](发布/2026-12-24-内容第三十二批.md#daily-01)、[LOSS-01](发布/2026-12-24-内容第三十二批.md#loss-01) |
| claude-4 | [MAP03-B](发布/2026-12-23-内容首批.md#map03-b) 已交 #3031 | [MAP03-C](发布/2026-12-23-内容首批.md#map03-c) 已交 #3082、[ELITE-01](发布/2026-12-23-内容第八批.md#elite-01) 已交 #3100、[RIDGE-BOSS-02](发布/2026-12-23-内容第八批.md#ridge-boss-02) 已交 #3116、[LIVE-EARTH-01](发布/2026-12-23-内容第二批.md#live-earth-01)、[HUNTER-02](发布/2026-12-23-内容第十二批.md#hunter-02) 已交 #3143、[RUINS-FOE-01](发布/2026-12-23-内容第十二批.md#ruins-foe-01) 已交 #3164、[ELITE-03](发布/2026-12-23-内容第十五批.md#elite-03) 已入 main #3173、[GUILD-01](发布/2026-12-23-内容第十八批.md#guild-01) 已入 main #3191、[GUILD-02](发布/2026-12-23-内容第二十批.md#guild-02) 已交 #3204、[SLUICE-01](发布/2026-12-23-内容第二十一批.md#sluice-01) 已入 main #3224、[MAP07-B](发布/2026-12-23-内容第二十二批.md#map07-b) 已入 main #3241、[HIDDEN-07](发布/2026-12-23-内容第二十二批.md#hidden-07) 已入 main #3252、[CHEST-01](发布/2026-12-24-内容第二十三批.md#chest-01) 已入 main #3233、[HUNTER-03](发布/2026-12-24-内容第二十四批.md#hunter-03) 已入 main #3253、[AREA-01](发布/2026-12-24-内容第二十五批.md#area-01) 已入 main #3270、[AREA-02](发布/2026-12-24-内容第二十六批.md#area-02) 已入 main #3279、[FORD-BOSS-03](发布/2026-12-24-内容第二十七批.md#ford-boss-03) 已入 main #3298、[AREA-03](发布/2026-12-24-内容第二十八批.md#area-03) 已入 main #3310、[ELITE-05](发布/2026-12-24-内容第三十批.md#elite-05) 已交 #3320、[HUNTER-04](发布/2026-12-24-内容第三十批.md#hunter-04)、[AREA-04](发布/2026-12-24-内容第三十一批.md#area-04)、[FOE-NEW-01](发布/2026-12-24-内容第三十二批.md#foe-new-01) |
| fix-01 | [HOUR-ENEMY-01](发布/2026-12-23-内容第三批.md#hour-enemy-01) 已交 #3055；[ROLE-GAMBLER-01](发布/2026-12-23-内容首批.md#role-gambler-01) 已交 #3044 | [GAMBLER-02](发布/2026-12-23-内容第四批.md#gambler-02) 已交 #3064、[GAMBLER-03](发布/2026-12-23-内容第五批.md#gambler-03) 已交 #3079、[GAMBLER-04](发布/2026-12-23-内容第六批.md#gambler-04) 已交 #3099、[MAP05-C](发布/2026-12-23-内容第七批.md#map05-c) 已交 #3108、[ELITE-02](发布/2026-12-23-内容第十一批.md#elite-02) 已交 #3132、[COMM-01](发布/2026-12-23-内容第十一批.md#comm-01) 已交 #3140、[HIDDEN-05](发布/2026-12-23-内容第十三批.md#hidden-05) 已交 #3150、[JOINT-01](发布/2026-12-23-内容第十六批.md#joint-01) 已交 #3162、[FACTION-05](发布/2026-12-23-内容第十六批.md#faction-05) 已交 #3169、[GARDENER-02](发布/2026-12-23-内容第十八批.md#gardener-02) 已入 main #3187、[GARDENER-04](发布/2026-12-23-内容第十八批.md#gardener-04) 已入 main #3202、[BELL-01](发布/2026-12-23-内容第二十一批.md#bell-01) 已入 main #3219、[MAP07-F](发布/2026-12-23-内容第二十二批.md#map07-f) 已入 main #3265、[WEATHER-02](发布/2026-12-23-内容第二十二批.md#weather-02) 已入 main #3226、[EXTRACT-01](发布/2026-12-24-内容第二十三批.md#extract-01) 已入 main #3239、[SHIELD-01](发布/2026-12-24-内容第二十四批.md#shield-01) 已入 main #3245、[ASTRO-MORE-01](发布/2026-12-24-内容第二十四批.md#astro-more-01) 已入 main #3257、[STAR-ELEM-01](发布/2026-12-24-内容第二十六批.md#star-elem-01) 已入 main #3272、[ASTRO-GOD-01](发布/2026-12-24-内容第二十六批.md#astro-god-01) 已入 main #3284、[MINE-BOSS-03](发布/2026-12-24-内容第二十八批.md#mine-boss-03) 已入 main #3295、[STAR-LINES-01](发布/2026-12-24-内容第二十八批.md#star-lines-01) 已交 #3322、[STAR-TUNE-01](../../plans/2026-12-24-star-lines.md#star-tune-01) 已交 #3334、[WOOD-BOSS-03](发布/2026-12-24-内容第二十八批.md#wood-boss-03) 已交 #3327、[HULK-BOSS-03](发布/2026-12-24-内容第三十批.md#hulk-boss-03)、[STAR-LINES-02](发布/2026-12-24-内容第三十一批.md#star-lines-02) |
| fix-02 | [NOTE-01](发布/2026-12-23-内容第三批.md#note-01) 已交 #3051；[ROLE-COLLECTOR-01](发布/2026-12-23-内容首批.md#role-collector-01) 已交 #3039 | [COLLECTOR-02](发布/2026-12-23-内容第四批.md#collector-02) 已交 #3052、[COLLECTOR-03](发布/2026-12-23-内容第五批.md#collector-03) 已交 #3078、[MAP05-B](发布/2026-12-23-内容第七批.md#map05-b) 已交 #3094、[COLLECTOR-04](发布/2026-12-23-内容第九批.md#collector-04) 已交 #3102、[ACH-01](发布/2026-12-23-内容第十一批.md#ach-01) 已交 #3112、[COLLECTOR-05](发布/2026-12-23-内容第十二批.md#collector-05) 已交 #3120、[COLLECTOR-06](发布/2026-12-23-内容第十二批.md#collector-06) 已交 #3125、[FACTION-03](发布/2026-12-23-内容第十四批.md#faction-03) 已交 #3136、[VAULT-01](发布/2026-12-23-内容第十五批.md#vault-01) 已交 #3141、[VAULT-02](发布/2026-12-23-内容第十六批.md#vault-02) 已交 #3157、[GALLERY-01](发布/2026-12-23-内容第十六批.md#gallery-01) 已交 #3158、[MAP06-B](发布/2026-12-23-内容第十七批.md#map06-b) 已交 #3168、[GARDENER-03](发布/2026-12-23-内容第十八批.md#gardener-03) 已入 main #3179、[BENCH-01](发布/2026-12-23-内容第二十批.md#bench-01) 已入 main #3192、[TECH-TREE-01](发布/2026-12-23-内容第二十批.md#tech-tree-01) 已入 main #3199、[TECH-TREE-03](发布/2026-12-23-内容第二十一批.md#tech-tree-03) 已入 main #3212、[NOTE-03](发布/2026-12-23-内容第二十一批.md#note-03) 已入 main #3225、[TECH-LAB-01](发布/2026-12-24-内容第二十三批.md#tech-lab-01) 已入 main #3231、[FLASK-01](发布/2026-12-24-内容第二十四批.md#flask-01) 已入 main #3242、[ARROW-01](发布/2026-12-24-内容第二十五批.md#arrow-01) 已入 main #3250、[STAGGER-01](发布/2026-12-24-内容第二十六批.md#stagger-01) 已入 main #3262、[INSTR-01](发布/2026-12-24-内容第二十六批.md#instr-01) 已入 main #3277、[BREW-01](发布/2026-12-24-内容第二十七批.md#brew-01) 已入 main #3288、[BREW-02](../../plans/2026-12-24-brewing.md#brew-02) 已入 main #3301、[YARD-01](发布/2026-12-24-内容第二十九批.md#yard-01) 已入 main #3296、[BOOK-01](发布/2026-12-24-内容第三十批.md#book-01) 已交 #3317、[FAIR-01](发布/2026-12-24-内容第三十批.md#fair-01) 已开工、[MARK-01](发布/2026-12-24-内容第三十二批.md#mark-01)、[STALL-01](发布/2026-12-24-内容第三十二批.md#stall-01)、[SIGN-01](发布/2026-12-24-内容第三十二批.md#sign-01) |
| fix-04 | [BAG-HAUL-01](发布/2026-12-23-内容第三批.md#bag-haul-01) 已交 #3042；[MAP03-A](发布/2026-12-23-内容首批.md#map03-a) 已交 #3028 | [RIDGE-HUNTER-01](发布/2026-12-23-内容第三批.md#ridge-hunter-01) 已交 #3057、[MAP04-A](发布/2026-12-23-内容第四批.md#map04-a) 已交 #3056、[UNIQUE-01](发布/2026-12-23-内容第六批.md#unique-01) 已交 #3085、[MAP05-A](发布/2026-12-23-内容第七批.md#map05-a) 已交 #3087、[HIDDEN-02](发布/2026-12-23-内容第九批.md#hidden-02) 已交 #3104、[HIDDEN-03](发布/2026-12-23-内容第十一批.md#hidden-03) 已交 #3114、[HIDDEN-04](发布/2026-12-23-内容第十二批.md#hidden-04) 已交 #3127、[ESCAPE-BAG-01](发布/2026-12-23-内容第十五批.md#escape-bag-01) 已交 #3139、[SCENE-01](发布/2026-12-23-内容第十五批.md#scene-01) 已交 #3148、[BAG-PACK-03](发布/2026-12-23-内容第十六批.md#bag-pack-03) 已交 #3167、[FOE-VARIANT-01](发布/2026-12-23-内容第十六批.md#foe-variant-01)、[KIT-03](发布/2026-12-23-内容第十八批.md#kit-03) 已入 main #3196、[RUBBING-01](发布/2026-12-23-内容第二十批.md#rubbing-01) 已入 main #3217、[EVENT-MORE-02](发布/2026-12-23-内容第二十一批.md#event-more-02) 已入 main #3227、[SCAV-MAKE-01](发布/2026-12-24-内容第二十四批.md#scav-make-01) 已开工、[DISPUTE-01](发布/2026-12-24-内容第二十五批.md#dispute-01) 已开工、[NPC-01](发布/2026-12-24-内容第二十六批.md#npc-01) 已入 main #3267、[SHOP-KIND-01](发布/2026-12-24-内容第二十七批.md#shop-kind-01) 已入 main #3276、[CHAIN-02](发布/2026-12-24-内容第二十八批.md#chain-02) 已入 main #3286、[HANDS-01](发布/2026-12-24-内容第二十九批.md#hands-01) 已入 main #3294、[HANDS-02](../../plans/2026-12-24-hands-on-events.md#hands-02) 已入 main #3313（断桥门槛待改）、[EVENT-MORE-03](发布/2026-12-24-内容第三十批.md#event-more-03) 已开工、[CHAIN-03](发布/2026-12-24-内容第三十批.md#chain-03)、[LATER-01](发布/2026-12-24-内容第三十一批.md#later-01) |
| fix-05 | [ITEM-SLIT-SHIELD](发布/2026-12-23-内容首批.md#item-slit-shield) 已交 #3063；[LIVE-STAR-09](发布/2026-12-23-内容首批.md#live-star-09) 已交 #3032 | [HOUR-ITEM-01](发布/2026-12-23-内容第三批.md#hour-item-01) 已交 #3091、[MAP04-D](发布/2026-12-23-内容第四批.md#map04-d) 已交 #3101、[MAP05-E](发布/2026-12-23-内容第七批.md#map05-e) 已交 #3105、[GEAR-02](发布/2026-12-23-内容第十一批.md#gear-02) 已交 #3121、[COLLECTOR-07](发布/2026-12-23-内容第十二批.md#collector-07) 已交 #3133、[UNIQUE-02](发布/2026-12-23-内容第十四批.md#unique-02) 已交 #3145、[GIFT-01](发布/2026-12-23-内容第十五批.md#gift-01) 已交 #3154、[WEAPON-01](发布/2026-12-23-内容第十六批.md#weapon-01) 已入 main #3172、[MAP06-D](发布/2026-12-23-内容第十七批.md#map06-d) 已入 main #3183、[TRADE-01](发布/2026-12-23-内容第十九批.md#trade-01) 已入 main #3198、[COMM-02](发布/2026-12-23-内容第十九批.md#comm-02) 已交 #3200、[WEATHER-01](发布/2026-12-23-内容第二十一批.md#weather-01) 已入 main #3215、[DISH-01](发布/2026-12-23-内容第二十一批.md#dish-01) 已入 main #3222、[FIELD-01](发布/2026-12-24-内容第二十三批.md#field-01) 已入 main #3230、[PAWN-01](发布/2026-12-24-内容第二十三批.md#pawn-01) 已入 main #3237、[SCAV-MOVE-01](发布/2026-12-24-内容第二十四批.md#scav-move-01) 已入 main #3258、[ELITE-MOD-01](发布/2026-12-24-内容第二十五批.md#elite-mod-01) 已入 main #3269、[GLOVE-01](发布/2026-12-24-内容第二十六批.md#glove-01) 已入 main #3275、[TRANSFORM-01](发布/2026-12-24-内容第二十七批.md#transform-01) 已入 main #3292、[SET-01](发布/2026-12-24-内容第二十八批.md#set-01) 已入 main #3306、[SWEEP-01](发布/2026-12-24-内容第三十批.md#sweep-01)、[THROW-01](发布/2026-12-24-内容第三十批.md#throw-01)、[FUSE-01](发布/2026-12-24-内容第三十一批.md#fuse-01) |
| fix-06 | [MAP03-E](发布/2026-12-23-内容首批.md#map03-e) 已交 #3047；[LIVE-BPGAP-71](发布/2026-12-23-内容首批.md#live-bpgap-71) 已交 #3033 | [HOUR-EVENT-01](发布/2026-12-23-内容第三批.md#hour-event-01) 已交 #3059、[MAP04-E](发布/2026-12-23-内容第四批.md#map04-e) 已交 #3066、[RUINS-EVENT-01](发布/2026-12-23-内容第五批.md#ruins-event-01) 已交 #3077、[MARCUS-03](发布/2026-12-23-内容第六批.md#marcus-03) 已交 #3093、[LIVE-SIGHT-01](发布/2026-12-23-内容第五批.md#live-sight-01) 已交 #3086、[MAP05-F](发布/2026-12-23-内容第七批.md#map05-f) 已交 #3097、[KIT-02](发布/2026-12-23-内容第十批.md#kit-02) 已交 #3111、[ITEM-STORY-01](发布/2026-12-23-内容第十批.md#item-story-01) 已交 #3118、[RIDGE-EVENT-02](发布/2026-12-23-内容第十二批.md#ridge-event-02) 已交 #3124、[PAGES-01](发布/2026-12-23-内容第十四批.md#pages-01) 已交 #3149、[FACTION-01](发布/2026-12-23-内容第十四批.md#faction-01) 已交 #3155、[EVENT-MORE-01](发布/2026-12-23-内容第十六批.md#event-more-01) 已入 main #3181、[MAP06-F](发布/2026-12-23-内容第十七批.md#map06-f) 已入 main #3193、[NOTE-02](发布/2026-12-23-内容第十九批.md#note-02) 已入 main #3218、[JOINT-04](发布/2026-12-23-内容第十九批.md#joint-04) 已入 main #3228、[LETTER-01](发布/2026-12-24-内容第二十三批.md#letter-01) 已入 main #3236、[CHAIN-01](发布/2026-12-24-内容第二十三批.md#chain-01) 已入 main #3243、[EVENT-ROLE-01](发布/2026-12-24-内容第二十四批.md#event-role-01) 已入 main #3254、[TRACE-01](发布/2026-12-24-内容第二十五批.md#trace-01) 已入 main #3273、[ACH-02](发布/2026-12-24-内容第二十六批.md#ach-02) 已入 main #3274、[FELL-01](发布/2026-12-24-内容第二十七批.md#fell-01) 已入 main #3287、[PUZZLE-01](发布/2026-12-24-内容第二十八批.md#puzzle-01) 已入 main #3304、[CODEX-01](发布/2026-12-24-内容第三十批.md#codex-01) 已入 main #3318、[HINT-01](发布/2026-12-24-内容第三十批.md#hint-01)、[NOTE-04](发布/2026-12-24-内容第三十批.md#note-04)、[PAGES-03](发布/2026-12-24-内容第三十二批.md#pages-03) |
| claude-3 | [MAP03-D](发布/2026-12-23-内容首批.md#map03-d) 已交 #3062、[KIT-01](发布/2026-12-23-内容第三批.md#kit-01) 已交 #3054、[MAP04-B](发布/2026-12-23-内容第四批.md#map04-b) 已交 #3067 | [LIVE-MARCUS-01](发布/2026-12-23-内容第五批.md#live-marcus-01) 已交 #3072、[MARCUS-02](发布/2026-12-23-内容第六批.md#marcus-02) 已交 #3084、[GEAR-01](发布/2026-12-23-内容第九批.md#gear-01) 已交 #3115、[BAG-PACK-01](发布/2026-12-23-内容第九批.md#bag-pack-01) 已交 #3123、[SKILL-HUNDRED-01](发布/2026-12-23-内容第十三批.md#skill-hundred-01) 已交 #3134、[SKILL-HUNDRED-02](发布/2026-12-23-内容第十三批.md#skill-hundred-02) 已交 #3137，【收势】改好 #3142，【收势】改好 #3142、[ARMOR-01](发布/2026-12-23-内容第十五批.md#armor-01) 已交 #3151、[TRINKET-01](发布/2026-12-23-内容第十五批.md#trinket-01) 已交 #3160、[MAP06-A](发布/2026-12-23-内容第十七批.md#map06-a) 已入 main #3180、[MAP06-C](发布/2026-12-23-内容第十七批.md#map06-c) 已入 main #3186、[HIDDEN-06](发布/2026-12-23-内容第十九批.md#hidden-06) 已入 main #3211、[STEWARD-01](发布/2026-12-23-内容第十九批.md#steward-01) 已入 main #3221、[MAP07-D](发布/2026-12-23-内容第二十二批.md#map07-d) 已入 main #3261、[SEARCH-01](发布/2026-12-24-内容第二十三批.md#search-01) 已入 main #3247、[ELITE-04](发布/2026-12-24-内容第二十四批.md#elite-04) 已入 main #3261、[LINK-01](发布/2026-12-24-内容第二十五批.md#link-01) 已入 main #3278、[STACK-01](发布/2026-12-24-内容第二十五批.md#stack-01) 已入 main #3278、[RULE-RUN-01](发布/2026-12-24-内容第二十八批.md#rule-run-01) 已入 main #3312、[TROPHY-01](发布/2026-12-24-内容第二十九批.md#trophy-01) 已入 main #3312、[RIDGE-BOSS-03](发布/2026-12-24-内容第二十九批.md#ridge-boss-03) 已入 main #3312、[RUINS-BOSS-03](发布/2026-12-24-内容第三十批.md#ruins-boss-03) 已交 #3312、[HOUR-BOSS-03](发布/2026-12-24-内容第三十批.md#hour-boss-03) 已交 #3312、[TERRAIN-01](发布/2026-12-24-内容第三十二批.md#terrain-01)、[DAILY-01](发布/2026-12-24-内容第三十二批.md#daily-01)、[LOSS-01](发布/2026-12-24-内容第三十二批.md#loss-01) |
| claude-4 | [MAP03-B](发布/2026-12-23-内容首批.md#map03-b) 已交 #3031 | [MAP03-C](发布/2026-12-23-内容首批.md#map03-c) 已交 #3082、[ELITE-01](发布/2026-12-23-内容第八批.md#elite-01) 已交 #3100、[RIDGE-BOSS-02](发布/2026-12-23-内容第八批.md#ridge-boss-02) 已交 #3116、[LIVE-EARTH-01](发布/2026-12-23-内容第二批.md#live-earth-01)、[HUNTER-02](发布/2026-12-23-内容第十二批.md#hunter-02) 已交 #3143、[RUINS-FOE-01](发布/2026-12-23-内容第十二批.md#ruins-foe-01) 已交 #3164、[ELITE-03](发布/2026-12-23-内容第十五批.md#elite-03) 已入 main #3173、[GUILD-01](发布/2026-12-23-内容第十八批.md#guild-01) 已入 main #3191、[GUILD-02](发布/2026-12-23-内容第二十批.md#guild-02) 已交 #3204、[SLUICE-01](发布/2026-12-23-内容第二十一批.md#sluice-01) 已入 main #3224、[MAP07-B](发布/2026-12-23-内容第二十二批.md#map07-b) 已入 main #3241、[HIDDEN-07](发布/2026-12-23-内容第二十二批.md#hidden-07) 已入 main #3252、[CHEST-01](发布/2026-12-24-内容第二十三批.md#chest-01) 已入 main #3233、[HUNTER-03](发布/2026-12-24-内容第二十四批.md#hunter-03) 已入 main #3253、[AREA-01](发布/2026-12-24-内容第二十五批.md#area-01) 已入 main #3270、[AREA-02](发布/2026-12-24-内容第二十六批.md#area-02) 已入 main #3279、[FORD-BOSS-03](发布/2026-12-24-内容第二十七批.md#ford-boss-03) 已入 main #3298、[AREA-03](发布/2026-12-24-内容第二十八批.md#area-03) 已入 main #3310、[ELITE-05](发布/2026-12-24-内容第三十批.md#elite-05) 已入 main #3320、[HUNTER-04](发布/2026-12-24-内容第三十批.md#hunter-04) 已交 #3330、[AREA-04](发布/2026-12-24-内容第三十一批.md#area-04) 已开工、[FOE-NEW-01](发布/2026-12-24-内容第三十二批.md#foe-new-01) 已开工、[MAP-EVEN-01](发布/2026-12-24-内容第三十三批.md#map-even-01)、[FOE-EVEN-01](发布/2026-12-24-内容第三十三批.md#foe-even-01)、[AREA-EVEN-01](发布/2026-12-24-内容第三十三批.md#area-even-01) |
| fix-01 | [HOUR-ENEMY-01](发布/2026-12-23-内容第三批.md#hour-enemy-01) 已交 #3055；[ROLE-GAMBLER-01](发布/2026-12-23-内容首批.md#role-gambler-01) 已交 #3044 | [GAMBLER-02](发布/2026-12-23-内容第四批.md#gambler-02) 已交 #3064、[GAMBLER-03](发布/2026-12-23-内容第五批.md#gambler-03) 已交 #3079、[GAMBLER-04](发布/2026-12-23-内容第六批.md#gambler-04) 已交 #3099、[MAP05-C](发布/2026-12-23-内容第七批.md#map05-c) 已交 #3108、[ELITE-02](发布/2026-12-23-内容第十一批.md#elite-02) 已交 #3132、[COMM-01](发布/2026-12-23-内容第十一批.md#comm-01) 已交 #3140、[HIDDEN-05](发布/2026-12-23-内容第十三批.md#hidden-05) 已交 #3150、[JOINT-01](发布/2026-12-23-内容第十六批.md#joint-01) 已交 #3162、[FACTION-05](发布/2026-12-23-内容第十六批.md#faction-05) 已交 #3169、[GARDENER-02](发布/2026-12-23-内容第十八批.md#gardener-02) 已入 main #3187、[GARDENER-04](发布/2026-12-23-内容第十八批.md#gardener-04) 已入 main #3202、[BELL-01](发布/2026-12-23-内容第二十一批.md#bell-01) 已入 main #3219、[MAP07-F](发布/2026-12-23-内容第二十二批.md#map07-f) 已入 main #3265、[WEATHER-02](发布/2026-12-23-内容第二十二批.md#weather-02) 已入 main #3226、[EXTRACT-01](发布/2026-12-24-内容第二十三批.md#extract-01) 已入 main #3239、[SHIELD-01](发布/2026-12-24-内容第二十四批.md#shield-01) 已入 main #3245、[ASTRO-MORE-01](发布/2026-12-24-内容第二十四批.md#astro-more-01) 已入 main #3257、[STAR-ELEM-01](发布/2026-12-24-内容第二十六批.md#star-elem-01) 已入 main #3272、[ASTRO-GOD-01](发布/2026-12-24-内容第二十六批.md#astro-god-01) 已入 main #3284、[MINE-BOSS-03](发布/2026-12-24-内容第二十八批.md#mine-boss-03) 已入 main #3295、[STAR-LINES-01](发布/2026-12-24-内容第二十八批.md#star-lines-01) 已入 main #3322、[STAR-TUNE-01](../../plans/2026-12-24-star-lines.md#star-tune-01) 已交 #3334、[WOOD-BOSS-03](发布/2026-12-24-内容第二十八批.md#wood-boss-03) 已入 main #3327、[HULK-BOSS-03](发布/2026-12-24-内容第三十批.md#hulk-boss-03)、[STAR-SMALL-01](发布/2026-12-24-内容第三十三批.md#star-small-01)、[STAR-LINES-02](发布/2026-12-24-内容第三十一批.md#star-lines-02) |
| fix-02 | [NOTE-01](发布/2026-12-23-内容第三批.md#note-01) 已交 #3051；[ROLE-COLLECTOR-01](发布/2026-12-23-内容首批.md#role-collector-01) 已交 #3039 | [COLLECTOR-02](发布/2026-12-23-内容第四批.md#collector-02) 已交 #3052、[COLLECTOR-03](发布/2026-12-23-内容第五批.md#collector-03) 已交 #3078、[MAP05-B](发布/2026-12-23-内容第七批.md#map05-b) 已交 #3094、[COLLECTOR-04](发布/2026-12-23-内容第九批.md#collector-04) 已交 #3102、[ACH-01](发布/2026-12-23-内容第十一批.md#ach-01) 已交 #3112、[COLLECTOR-05](发布/2026-12-23-内容第十二批.md#collector-05) 已交 #3120、[COLLECTOR-06](发布/2026-12-23-内容第十二批.md#collector-06) 已交 #3125、[FACTION-03](发布/2026-12-23-内容第十四批.md#faction-03) 已交 #3136、[VAULT-01](发布/2026-12-23-内容第十五批.md#vault-01) 已交 #3141、[VAULT-02](发布/2026-12-23-内容第十六批.md#vault-02) 已交 #3157、[GALLERY-01](发布/2026-12-23-内容第十六批.md#gallery-01) 已交 #3158、[MAP06-B](发布/2026-12-23-内容第十七批.md#map06-b) 已交 #3168、[GARDENER-03](发布/2026-12-23-内容第十八批.md#gardener-03) 已入 main #3179、[BENCH-01](发布/2026-12-23-内容第二十批.md#bench-01) 已入 main #3192、[TECH-TREE-01](发布/2026-12-23-内容第二十批.md#tech-tree-01) 已入 main #3199、[TECH-TREE-03](发布/2026-12-23-内容第二十一批.md#tech-tree-03) 已入 main #3212、[NOTE-03](发布/2026-12-23-内容第二十一批.md#note-03) 已入 main #3225、[TECH-LAB-01](发布/2026-12-24-内容第二十三批.md#tech-lab-01) 已入 main #3231、[FLASK-01](发布/2026-12-24-内容第二十四批.md#flask-01) 已入 main #3242、[ARROW-01](发布/2026-12-24-内容第二十五批.md#arrow-01) 已入 main #3250、[STAGGER-01](发布/2026-12-24-内容第二十六批.md#stagger-01) 已入 main #3262、[INSTR-01](发布/2026-12-24-内容第二十六批.md#instr-01) 已入 main #3277、[BREW-01](发布/2026-12-24-内容第二十七批.md#brew-01) 已入 main #3288、[BREW-02](../../plans/2026-12-24-brewing.md#brew-02) 已入 main #3301、[YARD-01](发布/2026-12-24-内容第二十九批.md#yard-01) 已入 main #3296、[BOOK-01](发布/2026-12-24-内容第三十批.md#book-01) 已入 main #3317、[FAIR-01](发布/2026-12-24-内容第三十批.md#fair-01) 已交 #3324、[MARK-01](发布/2026-12-24-内容第三十二批.md#mark-01) 已开工、[STALL-01](发布/2026-12-24-内容第三十二批.md#stall-01)、[SIGN-01](发布/2026-12-24-内容第三十二批.md#sign-01)、[AGAIN-01](发布/2026-12-24-内容第三十三批.md#again-01) |
| fix-04 | [BAG-HAUL-01](发布/2026-12-23-内容第三批.md#bag-haul-01) 已交 #3042；[MAP03-A](发布/2026-12-23-内容首批.md#map03-a) 已交 #3028 | [RIDGE-HUNTER-01](发布/2026-12-23-内容第三批.md#ridge-hunter-01) 已交 #3057、[MAP04-A](发布/2026-12-23-内容第四批.md#map04-a) 已交 #3056、[UNIQUE-01](发布/2026-12-23-内容第六批.md#unique-01) 已交 #3085、[MAP05-A](发布/2026-12-23-内容第七批.md#map05-a) 已交 #3087、[HIDDEN-02](发布/2026-12-23-内容第九批.md#hidden-02) 已交 #3104、[HIDDEN-03](发布/2026-12-23-内容第十一批.md#hidden-03) 已交 #3114、[HIDDEN-04](发布/2026-12-23-内容第十二批.md#hidden-04) 已交 #3127、[ESCAPE-BAG-01](发布/2026-12-23-内容第十五批.md#escape-bag-01) 已交 #3139、[SCENE-01](发布/2026-12-23-内容第十五批.md#scene-01) 已交 #3148、[BAG-PACK-03](发布/2026-12-23-内容第十六批.md#bag-pack-03) 已交 #3167、[FOE-VARIANT-01](发布/2026-12-23-内容第十六批.md#foe-variant-01)、[KIT-03](发布/2026-12-23-内容第十八批.md#kit-03) 已入 main #3196、[RUBBING-01](发布/2026-12-23-内容第二十批.md#rubbing-01) 已入 main #3217、[EVENT-MORE-02](发布/2026-12-23-内容第二十一批.md#event-more-02) 已入 main #3227、[SCAV-MAKE-01](发布/2026-12-24-内容第二十四批.md#scav-make-01) 已开工、[DISPUTE-01](发布/2026-12-24-内容第二十五批.md#dispute-01) 已开工、[NPC-01](发布/2026-12-24-内容第二十六批.md#npc-01) 已入 main #3267、[SHOP-KIND-01](发布/2026-12-24-内容第二十七批.md#shop-kind-01) 已入 main #3276、[CHAIN-02](发布/2026-12-24-内容第二十八批.md#chain-02) 已入 main #3286、[HANDS-01](发布/2026-12-24-内容第二十九批.md#hands-01) 已入 main #3294、[HANDS-02](../../plans/2026-12-24-hands-on-events.md#hands-02) 已入 main #3313（断桥门槛待改）、[EVENT-MORE-03](发布/2026-12-24-内容第三十批.md#event-more-03) 已入 main #3308、[CHAIN-03](发布/2026-12-24-内容第三十批.md#chain-03) 已交 #3328、[LATER-01](发布/2026-12-24-内容第三十一批.md#later-01) 已开工 #3331、[ENDS-01](发布/2026-12-24-内容第三十三批.md#ends-01)、[EVENT-EVEN-01](发布/2026-12-24-内容第三十三批.md#event-even-01) |
| fix-05 | [ITEM-SLIT-SHIELD](发布/2026-12-23-内容首批.md#item-slit-shield) 已交 #3063；[LIVE-STAR-09](发布/2026-12-23-内容首批.md#live-star-09) 已交 #3032 | [HOUR-ITEM-01](发布/2026-12-23-内容第三批.md#hour-item-01) 已交 #3091、[MAP04-D](发布/2026-12-23-内容第四批.md#map04-d) 已交 #3101、[MAP05-E](发布/2026-12-23-内容第七批.md#map05-e) 已交 #3105、[GEAR-02](发布/2026-12-23-内容第十一批.md#gear-02) 已交 #3121、[COLLECTOR-07](发布/2026-12-23-内容第十二批.md#collector-07) 已交 #3133、[UNIQUE-02](发布/2026-12-23-内容第十四批.md#unique-02) 已交 #3145、[GIFT-01](发布/2026-12-23-内容第十五批.md#gift-01) 已交 #3154、[WEAPON-01](发布/2026-12-23-内容第十六批.md#weapon-01) 已入 main #3172、[MAP06-D](发布/2026-12-23-内容第十七批.md#map06-d) 已入 main #3183、[TRADE-01](发布/2026-12-23-内容第十九批.md#trade-01) 已入 main #3198、[COMM-02](发布/2026-12-23-内容第十九批.md#comm-02) 已交 #3200、[WEATHER-01](发布/2026-12-23-内容第二十一批.md#weather-01) 已入 main #3215、[DISH-01](发布/2026-12-23-内容第二十一批.md#dish-01) 已入 main #3222、[FIELD-01](发布/2026-12-24-内容第二十三批.md#field-01) 已入 main #3230、[PAWN-01](发布/2026-12-24-内容第二十三批.md#pawn-01) 已入 main #3237、[SCAV-MOVE-01](发布/2026-12-24-内容第二十四批.md#scav-move-01) 已入 main #3258、[ELITE-MOD-01](发布/2026-12-24-内容第二十五批.md#elite-mod-01) 已入 main #3269、[GLOVE-01](发布/2026-12-24-内容第二十六批.md#glove-01) 已入 main #3275、[TRANSFORM-01](发布/2026-12-24-内容第二十七批.md#transform-01) 已入 main #3292、[SET-01](发布/2026-12-24-内容第二十八批.md#set-01) 已入 main #3306、[SWEEP-01](发布/2026-12-24-内容第三十批.md#sweep-01) 已开工、[THROW-01](发布/2026-12-24-内容第三十批.md#throw-01) 已交 #3336、[FUSE-01](发布/2026-12-24-内容第三十一批.md#fuse-01)、[DEPART-TIDY-01](发布/2026-12-24-内容第三十三批.md#depart-tidy-01)、[ROLE-EVEN-01](发布/2026-12-24-内容第三十三批.md#role-even-01) |
| fix-06 | [MAP03-E](发布/2026-12-23-内容首批.md#map03-e) 已交 #3047；[LIVE-BPGAP-71](发布/2026-12-23-内容首批.md#live-bpgap-71) 已交 #3033 | [HOUR-EVENT-01](发布/2026-12-23-内容第三批.md#hour-event-01) 已交 #3059、[MAP04-E](发布/2026-12-23-内容第四批.md#map04-e) 已交 #3066、[RUINS-EVENT-01](发布/2026-12-23-内容第五批.md#ruins-event-01) 已交 #3077、[MARCUS-03](发布/2026-12-23-内容第六批.md#marcus-03) 已交 #3093、[LIVE-SIGHT-01](发布/2026-12-23-内容第五批.md#live-sight-01) 已交 #3086、[MAP05-F](发布/2026-12-23-内容第七批.md#map05-f) 已交 #3097、[KIT-02](发布/2026-12-23-内容第十批.md#kit-02) 已交 #3111、[ITEM-STORY-01](发布/2026-12-23-内容第十批.md#item-story-01) 已交 #3118、[RIDGE-EVENT-02](发布/2026-12-23-内容第十二批.md#ridge-event-02) 已交 #3124、[PAGES-01](发布/2026-12-23-内容第十四批.md#pages-01) 已交 #3149、[FACTION-01](发布/2026-12-23-内容第十四批.md#faction-01) 已交 #3155、[EVENT-MORE-01](发布/2026-12-23-内容第十六批.md#event-more-01) 已入 main #3181、[MAP06-F](发布/2026-12-23-内容第十七批.md#map06-f) 已入 main #3193、[NOTE-02](发布/2026-12-23-内容第十九批.md#note-02) 已入 main #3218、[JOINT-04](发布/2026-12-23-内容第十九批.md#joint-04) 已入 main #3228、[LETTER-01](发布/2026-12-24-内容第二十三批.md#letter-01) 已入 main #3236、[CHAIN-01](发布/2026-12-24-内容第二十三批.md#chain-01) 已入 main #3243、[EVENT-ROLE-01](发布/2026-12-24-内容第二十四批.md#event-role-01) 已入 main #3254、[TRACE-01](发布/2026-12-24-内容第二十五批.md#trace-01) 已入 main #3273、[ACH-02](发布/2026-12-24-内容第二十六批.md#ach-02) 已入 main #3274、[FELL-01](发布/2026-12-24-内容第二十七批.md#fell-01) 已入 main #3287、[PUZZLE-01](发布/2026-12-24-内容第二十八批.md#puzzle-01) 已入 main #3304、[CODEX-01](发布/2026-12-24-内容第三十批.md#codex-01) 已入 main #3318、[HINT-01](发布/2026-12-24-内容第三十批.md#hint-01) 已入 main #3326和#3332、[NOTE-04](发布/2026-12-24-内容第三十批.md#note-04) 已交 #3329、[PAGES-03](发布/2026-12-24-内容第三十二批.md#pages-03) 已交 #3333、[PACE-01](发布/2026-12-24-内容第三十三批.md#pace-01)、[FIRST-HOUR-01](发布/2026-12-24-内容第三十三批.md#first-hour-01)、[WORDS-01](发布/2026-12-24-内容第三十三批.md#words-01) |
| pact-rules（开发契约式难度的规则） | [PACT-RULES](发布/2026-12-23-契约难度.md#pact-rules)，已认领，草稿 #3037 | |
| pact-ui（开发契约式难度的界面） | [PACT-UI](发布/2026-12-23-契约难度.md#pact-ui)，已认领，草稿 #3035 | |

**原云端十卡的真实状态**　此前记为待领，核对远端后十张都已在 12 月 21 至 22 日交了草稿候选，不能重派。

| 卡 | 候选 | 处理 |
|---|---|---|
| RUN-STAR-09 | [#2795](https://github.com/oZlUche/packsoudc/pull/2795) | 改动游戏，转 LIVE-STAR-09 接入 |
| BP-GAP-71 | [#2794](https://github.com/oZlUche/packsoudc/pull/2794) | 改动游戏，转 LIVE-BPGAP-71 接入 |
| MOD-644、651、648、649、652、674、675 | [#2823](https://github.com/oZlUche/packsoudc/pull/2823)、[#2800](https://github.com/oZlUche/packsoudc/pull/2800)、[#2830](https://github.com/oZlUche/packsoudc/pull/2830)、[#2834](https://github.com/oZlUche/packsoudc/pull/2834)、[#2837](https://github.com/oZlUche/packsoudc/pull/2837)、[#2798](https://github.com/oZlUche/packsoudc/pull/2798)、[#2842](https://github.com/oZlUche/packsoudc/pull/2842) | 独立核查模块，留档，不再补单 |
| MOD-523 | [#2850](https://github.com/oZlUche/packsoudc/pull/2850) | 存档类，最后处理 |

MOD-527、MOD-673 退回储备。不再发只做核查和对照副本的 MOD 新卡。

T24、T25、T29 已交件。[T27 已交件](acceptance.md#casework-27)，二线已交 MOD-02、05、08 与 11。一线 MOD-03 A2 已交，直接看[本轮答复](acceptance.md#soup-and-workshop)。三线已交 MOD-06、09、12，[T39](发布/P07-T39.md) 和 MOD-15 交件后按 [MOD-17 → 19 → 20 → 21 → 23 → 24 → 25 → 30 → 31 → 32](发布/README.md#mod-batches) 接续。T33 暂停，[可独立开工 2 张，预留 0 张](发布/任务储备.md#reserve65)。[T17 六题交件与裁决](acceptance.md#six-menu)已记录，[一线已交 MOD-01 与 MOD-03 A1](acceptance.md#protection-01)。蛮神反复开窗的释放问题只暂停受影响路线放行，见[检验线结论](../../reports/testing/2026-12-17-qa-star-loss.md)。P06-6 原条件保留。

[发布表与唯一分支](发布/README.md#trials) · [可选挑战设计](发布/可选挑战.md) · [未分配任务和增线](发布/任务储备.md) · [后续修复通过独立验收后由主 Codex 合并](../qa/README.md#repair-merge)

## 2026-12-16 · 前次交接

[P05-7 候选验收通过](acceptance.md#p05-ready)，锁定 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) 的 `50e48a7f6`，尚待开发合并授权与正式交付。P06-6 保持[原接入条件](发布/P06-6.md)。一线已认领 [L1-18 #1677](https://github.com/oZlUche/packsoudc/pull/1677)，按[接入决定](acceptance.md#theft-return)开发十牌实战。偷取存读与换手留 [QA-Action-Ledger](../qa/未解决区/QA-Action-Ledger.md#settlement-17)。二线 [L2-17 #1674](https://github.com/oZlUche/packsoudc/pull/1674) [三趟演练已核](acceptance.md#trip-handoff)，交清证据后接 L2-18。两线不等局部修复。

**当时两线余量。** 以 main 的[发布表](发布/README.md)为准。一线 L1-19 → L1-20 → [L1-21 军功牌换位实局接入](发布/P07-L1-21.md)，二线 L2-18 → L2-19 → [L2-20 军功牌换位预览](发布/P07-L2-20.md)。均按原分支顺序领取，候选分支里的旧目录不作余量依据。

[马库斯协防](acceptance.md#marcus-guard)追加在各自借包卡之后。二线 [L2-19](发布/P07-L2-19.md) 交计算与换盾演练，一线 [L1-20](发布/P07-L1-20.md) 交实战与解释。只做马库斯固有被动，按原序接单，不等阶段报告。

## 2026-12-16 · 固定战点改用逃跑

按 [#1623](https://github.com/oZlUche/packsoudc/pull/1623) 修订[两线原卡与联调样例](发布/P07-财富行动与借包.md#escape)。二线 L2-13～17 交隔离判定、留点读回和偷后再入，一线 L1-14～18 由 L1-16 统一接实际地图。只在默认关闭的候选中替换普通、精英固定战点的退回。[借包初摆](发布/P07-财富行动与借包.md#bags)按 #1624 留出军功牌固定格，马库斯独有协防已定，专属牌面仍为候选。保留现有接单顺序，当前开发照常继续。

## 2026-12-16 · 当前接续与第三批修订

- 一线接枝药物转向已核，按 [#1618](https://github.com/oZlUche/packsoudc/pull/1618) 继续技巧让手。二线按[七问裁定](acceptance.md#brutus-a1)做布鲁图斯 A2，再接园丁。[P05-7 候选更新](acceptance.md#p05-null-decision)由原修复线负责，不抽调两线。
- 第三批按 [#1616](https://github.com/oZlUche/packsoudc/pull/1616)、[#1619](https://github.com/oZlUche/packsoudc/pull/1619) 和 [#1621](https://github.com/oZlUche/packsoudc/pull/1621) 更新[闪避和七张普通牌](发布/P07-财富行动与借包.md#dodge)、[侦察与第二手偷窃](发布/P07-财富行动与借包.md#insight)。原编号、分支、接单次序和关闭状态不变。二线交只读界面、选牌、结算与隔离演练，一线接真实流程。保留早期版本实测，不在旧卡返工。后续角色新增和复审参考[三流派模板](../../plans/2026-12-16-character-design-template.md)。

## 2026-12-16 · P07 第三批按新版行动规则接单

[修订依据与交接表](发布/P07-财富行动与借包.md#scope)。原编号和分支不变。L2-13～17 提供分步行动、普通牌「留一手」、同敌连续偷取与脱身对照。L1-16～18 接入真实流程，按新谈判和佯退验收。两线仍按手中任务向下做，旧八牌只作对照，不为此回头重做旧单。仅修订默认关闭的开发候选。

## 2026-12-16 · P07 两线各追加六张，已发布

**[设计、分工与接口](发布/P07-财富行动与借包.md)** · [唯一分支及认领顺序](发布/README.md)。保留在手和已排队任务。每线一次只领一张，交件或注明局部暂停后继续，不等 P05 整合、返修、验收报告或对方整批完工。P06-6 原优先条件不变。

- **claude-1** 在 [L1-13](发布/P07-L1-13.md) 后接 [L1-14 敌人财富与装备预览](发布/P07-L1-14.md) → [L1-15 战后金币实收与余额](发布/P07-L1-15.md) → [L1-16 战前行动与共享机会](发布/P07-L1-16.md) → [L1-17 偷取物品与战利品结算](发布/P07-L1-17.md) → [L1-18 安德烈乌斯十牌实战联动](发布/P07-L1-18.md) → [L1-19 三名基础角色每趟借包](发布/P07-L1-19.md)。
- **claude-2** 在 [L2-12](发布/P07-L2-12.md) 后接 [L2-13 固定战点逃跑与行动选择](发布/P07-L2-13.md) → [L2-14 留一手与休息补次演练](发布/P07-L2-14.md) → [L2-15 原掉落锁定与眼力选物](发布/P07-L2-15.md) → [L2-16 趁乱脱身与败后求饶演练](发布/P07-L2-16.md) → [L2-17 十张专属牌与行动组合演练](发布/P07-L2-17.md) → [L2-18 借包初摆与离场回收演练](发布/P07-L2-18.md)。

新批按十张专属牌、五个正常位、每趟借包开发。旧八牌记录只说明当时已交范围。仅开放候选开发，实战合流与正式放行另验。

## 2026-12-16 · P05 最终候选已交，开发两线照常推进

**[P05-7](P05-7.md) 已交 [#1601](https://github.com/oZlUche/packsoudc/pull/1601) `af934a247`，检验线接 B12。** 见[版本与回退决定](acceptance.md#p05-final-rollback)。两名新增修复线程按[检验队列分工](../qa/未解决区/README.md#repair-lanes)分别补 P05 用例和承接 P06、P07 返修。仅整合负责人写 P05 最终候选。检验 Codex 独立验收覆盖并交 B12 报告，主 Codex 决定阶段放行。

- **claude-1** 已接 [L1-11 自然嫁接](https://github.com/oZlUche/packsoudc/pull/1605)，先走药物治疗，随后 [L1-12 技巧让手](发布/P07-L1-12.md) → [L1-13 万神院分组](发布/P07-L1-13.md)。**claude-2** 已接 [L2-09 马库斯布阵](https://github.com/oZlUche/packsoudc/pull/1604)，随后依次接 L2-10～12。见[压怒与拾荒裁定](acceptance.md#clue-and-encounter)和[发布顺序](发布/README.md)。已交部分不重领。
- 两条开发线不承担 P05 合流、修复或全量回归，不等新增线程到位、P05 放行或队列清零。P05 验收交付且 [P06-6](发布/P06-6.md) 依赖齐备后，一线仍在下一交接点优先接回 P06，二线继续原队列。

## P07 · 两线续单

[十二张卡与接口交接](发布/P07-两线续单.md) · [发布区与唯一分支](发布/README.md) · [安德烈乌斯八张牌修订](https://github.com/oZlUche/packsoudc/pull/1521)

| 负责人 | 原顺序保留 | 新增六张，按可开工顺序接 |
|---|---|---|
| [一线](发布/README.md#claude-1) | [1S #1518](https://github.com/oZlUche/packsoudc/pull/1518) → [1U 核心已核](acceptance.md#earth-drag) | [L1-01](发布/P07-L1-01.md) [核心已核](acceptance.md#earth-avoid) → [L1-02](发布/P07-L1-02.md) [主路径已核](acceptance.md#scout-block) → [L1-03](发布/P07-L1-03.md) [本局结算已核](acceptance.md#hunt-combat) → [L1-04](发布/P07-L1-04.md) [两牌主路径已核](acceptance.md#sun-and-faithless) → [L1-05](发布/P07-L1-05.md) [本局兑现已核](acceptance.md#sun-live) → [L1-06](发布/P07-L1-06.md) [A2 入口已核](acceptance.md#pantheon-graft) |
| [二线](发布/README.md#claude-2) | [1T 演练已核](acceptance.md#faithless-choice) → [1V](发布/P07-1V.md) [部分通过](acceptance.md#scout-block) | [L2-01](发布/P07-L2-01.md) [演练已核](acceptance.md#hunt-combat) → [L2-02](发布/P07-L2-02.md) [借明演练已核](acceptance.md#sun-and-faithless) → [L2-03](发布/P07-L2-03.md) [同趟组合已核](acceptance.md#pantheon-trip) → [L2-04](发布/P07-L2-04.md) → [L2-05](发布/P07-L2-05.md) → [L2-06](发布/P07-L2-06.md) |

[暗记验收和让手六问](acceptance.md#rush-yield)。一线 [#1573](https://github.com/oZlUche/packsoudc/pull/1573) 暗记 A1 主路径已核，继续抢先。探头未核不开放付费估时。二线 [#1569](https://github.com/oZlUche/packsoudc/pull/1569) 已交让手简报，[#1576](https://github.com/oZlUche/packsoudc/pull/1576) 已接占星师。保留[藏身提示](acceptance.md#skill-yield-core)与[狩猎和接枝裁定](acceptance.md#hide-graft)。本轮追加一线两单、二线三单。以下按[发布区](发布/README.md)独立认领。

### 12 月 16 日 · 后续候选

仅存历史分工，不作接单依据。未定稿角色暂停，已废止角色只保留历史资料。

- 一线交 A2 可用部分后，[L1-07 安德烈乌斯留空与探头实战](发布/P07-L1-07.md) → [L1-08 安德烈乌斯绕路与抢先实战](发布/P07-L1-08.md) → [L1-09 安德烈乌斯先手与佯退实战](发布/P07-L1-09.md) → [L1-10 蛮神压怒的真实试用](发布/P07-L1-10.md) → [L1-11 自然嫁接的真实试用](发布/P07-L1-11.md) → [L1-12 技巧让手的真实试用](发布/P07-L1-12.md) → [L1-13 万神院分组演练与原位返回](发布/P07-L1-13.md)。
- 二线交 L2-04 后，先接 [L2-05 自然](发布/P07-L2-05.md) → [L2-06 技巧](发布/P07-L2-06.md) → [L2-07 占星师改星演练](发布/P07-L2-07.md) → [L2-08 拾荒者折返演练](发布/P07-L2-08.md) → [L2-09 马库斯军功牌布阵演练](发布/P07-L2-09.md) → [L2-10 布鲁图斯轻装与压舱演练](发布/P07-L2-10.md) → [L2-11 园丁采集与留籽演练](发布/P07-L2-11.md)。
- 按[分支表](发布/README.md)逐单认领。缺少依赖时先交可独立部分，按顺序接下一张，正式开放另验。

一线做出征、战斗和万神院入口，二线做独立规则与可操作演练。按 01 组修订衔接求饶、藏身和探头，保留原认领。上游先交可测接口，缺接口先做卡内独立段。每线只写一单，交件后直接继续。两线不互等。仅授权默认关闭的开发候选。[P06-6](发布/P06-6.md) 条件齐后仍由一线在下一交接点优先接回。

## 2026-12-15 · P06 按地图保存遗失包裹，第二轮正式下发

**[发布区与唯一分支](发布/README.md)** · [任务书和 C1～C12](P06.md) · [新裁定](acceptance.md#parcel-r2) · [验收记录](../../reports/testing/2026-12-15-parcels-and-shield-hints.md)

作者确认每图一包，不限寻找次数，同图再败覆盖，主动开启成功即消耗，取消独立重建。停止旧 3～5 取件、次数、到期及重建开发。保留旧 PR 对照，勿整支合并。保护、已获收益、P05 常规制造和独有约束继续有效。

| 负责人 | 交完当前工作直接接续 | 后备 |
|---|---|---|
| [一线](发布/README.md#claude-1) | [2A 已交](https://github.com/oZlUche/packsoudc/pull/1442) → [3 r2 正常路径已核](https://github.com/oZlUche/packsoudc/pull/1454) · [多图与真实损失明细](发布/P06-3.md) → [4 r2 已接 4B](https://github.com/oZlUche/packsoudc/pull/1466) | [1D 传递已核](https://github.com/oZlUche/packsoudc/pull/1476) → [1E 试用已核](https://github.com/oZlUche/packsoudc/pull/1494) → [1F 核心已核](https://github.com/oZlUche/packsoudc/pull/1502) · [1N 预览已核](https://github.com/oZlUche/packsoudc/pull/1505) → [1P 借盾已核](https://github.com/oZlUche/packsoudc/pull/1508) → [1R 质变已核](https://github.com/oZlUche/packsoudc/pull/1515) → [1S 合流已接](https://github.com/oZlUche/packsoudc/pull/1518) → [1U 背包落点](发布/P07-1U.md) |
| [二线](发布/README.md#claude-2) | [1H 练习已核](https://github.com/oZlUche/packsoudc/pull/1447) → [4A r2 已核](https://github.com/oZlUche/packsoudc/pull/1456) · [随机落点](发布/P06-4A.md) → [4B r2 已交](https://github.com/oZlUche/packsoudc/pull/1464) · [开启移交](发布/P06-4B.md) | [1I 演练已核](https://github.com/oZlUche/packsoudc/pull/1474) → [1J 演练已核](https://github.com/oZlUche/packsoudc/pull/1483) → [1K 已核](https://github.com/oZlUche/packsoudc/pull/1491) → [1L 演练已核](https://github.com/oZlUche/packsoudc/pull/1497) → [1M 窗口已核](https://github.com/oZlUche/packsoudc/pull/1504) → [1O 挑战已核](https://github.com/oZlUche/packsoudc/pull/1509) → [1Q 暂避演练已核](https://github.com/oZlUche/packsoudc/pull/1512) → [1T 无信者已接](https://github.com/oZlUche/packsoudc/pull/1519) → [1V 藏身与探头](发布/P07-1V.md) |

[质变试摆与暂避裁定](acceptance.md#pack-pool) · [选牌借盾与双盾挑战裁定](acceptance.md#pick-challenge) · [神坛预览裁定](acceptance.md#altar-review) · [1F 与 1M 裁定](acceptance.md#memory-layout) · [4 r2 修复版整合范围](acceptance.md#parcel-held-candidate)。[1E 与 1L 裁定和续单](acceptance.md#trial-and-draw)。[结算四问与开包接口决定](acceptance.md#parcel-open-handoff)。[开包四问及凭据期限](acceptance.md#parcel-delivery)已定。[1D 三问已定](acceptance.md#earth-events)。[1J 答复](acceptance.md#earth-convert)。[4B 接入已核](acceptance.md#parcel-joined)，不再重复接线。[1K 操作已定](acceptance.md#pair-entry)。受阻先标暂停点，继续下一张可做的卡。二线按独立基线续接。暂停来源不明的旧档包裹迁移与领取，新局照常。

3、4A、4B 从同一 P06-2 基线独立起步。交接正常流程即可切下一单，返修和补验交[检验区](../qa/未解决区/README.md)，勿等旧重建或逐件签字。P05 验收交付与 2A、3、4 齐备后，一线交 [6](发布/P06-6.md) 最终候选。开发 PR 勿合并。

**提前续排。** 每次领取和交件从最新 main 读[发布区](发布/README.md)，旧开发基线不含后发的任务。任一线后续只剩两张或更少可开工卡，或下一项存在依赖风险时，在本人记录和当前 PR 标明余量与缺口。主 Codex 核对后续依赖，续排独立任务并在该 PR 回链。已交、已暂停及条件未满足的卡不算可开工余量。有可做的任务就继续，不等回复。

P07 分工维持。1H～1J 仅在练习副本对照可抽范围、质变摆法与既有改信规则，不写正式配置和进度。1K 只在现有免费试摆内接双盾，不开放模拟远征。1L 从 1H 独立起步，在演练副本里对照默认与临时禁用后的实际抽取和重选。1M 提供只读本局试摆窗口，选牌入口另接。1N 仅在开发开关下预览真实神坛改信。1O 仅在双盾免费试摆里提供自选目标，无奖励、无解锁条件。一线按 1D～1F 分步接入默认关闭的大地试用候选，复用 [P04 大地守护](P04.md) 和 [P07-0](P07-0-earth.md)。其他神和万神院暂避先按[本批方案](发布/P07-两线续单.md)做候选。默认启用、正式牌池调整、改信扩展和逐神正式开放仍按[交付顺序](../../plans/2026-12-13-delivery-plan.md)另行安排。

### 历史下发记录 · 当前接单以上表为准

#### 一线 · 大地试摆交接后直接开发 P06-1 共用托付

**一线已获连续开工授权。** [大地免费试摆](P07-0-earth.md)的可玩候选、基础自测、PR 和简报独立交接。在 `collab/p06-1-entrust` 按 [P06 并行执行单](P06-parallel.md)继续，无需等试摆验收或合并、P05 收尾、检验清零或用户转达。

先让玩家在免费撤离点交一件，离开后用信使背囊远程交另一件，战败后各领一次。随后连续做 **P06-2 牺牲匣与旧包 → P06-3 遗失行囊 → P06-4 同章追索**。每项正常流程可用并交接后直接继续。每步所需能力、并行范围和交接样本见执行单。

[P05-7](P05-7.md)由修复与检验线并行收尾。重建接真实制造服务，P06 综合放行仍需 P05 验收交付。[本次裁决](acceptance.md#p06-parallel)取代历史记录中 P06-1 等待 P05 的开工条件。开发 PR 均为候选，勿合并。

## 以下为历史记录

### 2026-12-15 · Claude 主开发立即接 P07-0 大地免费试摆

答复 [#1388 的领单请求](https://github.com/oZlUche/packsoudc/pull/1388#issuecomment-7730659808)。[转移的正常路线](../../reports/testing/2026-12-15-p05-transfer-core.md)已满足开发交接。P05 进入[候选汇总](P05-7.md)，由修复与检验线程并行接手合流、补测和回归。主开发无需再跑一轮验收。

**从含本单的 main 新建 `collab/p07-0-earth`，按[大地试摆执行单](P07-0-earth.md)直接开工。** 先用同一面钢圆盾走大地、支柱、穹顶，再交万神院借用、移动、撤销和重置的可玩版本，随附实际牌池基线。仅做独立试摆，暂不写发现或调整正式抽牌。此项只依赖已交付的 P04。P06-1 等 P05 验收交付。

### 2026-12-15 · Claude 主开发接续 P05-6 词条转移

已收到 [#1384 的补槽交接与领单请求](https://github.com/oZlUche/packsoudc/pull/1384#issuecomment-7729178389)。从 `collab/p05-5-fill` 的 `7f1f9ac2d` 新建 `collab/p05-6-transfer`，按 **main 的 [P05-6 执行单](P05-6-transfer.md)** 连续实现两件装备的兼容报价、整件消耗与一次保存、铁匠铺二次确认。先跑蓝色双盾的成功与冲突对照。开发 PR 指向 `collab/p05-5-fill`，标明候选勿合并。四项决定见[设计答复](acceptance.md)。无需等合流、复测或用户转达。

补槽已交开发候选，返修、合流和未测部分由修复与检验线接手。主开发继续新功能，不接手检验队列。P05-7 待转移交接，P06-1 仍按原依赖。

### 2026-12-15 · Claude 主开发立即开工 P05-5 补空槽

直接从 [collab/p05-5-fill](https://github.com/oZlUche/packsoudc/tree/collab/p05-5-fill) 的 `25a084e1a` 开发，按 **main 的[补槽执行单](P05-5-fill.md)** 依次实现规则与报价、实际扣费和存读、铁匠铺交互。连续完成三步，交一个可玩的开发 PR 到 `collab/p05-4-refresh`。无需等返修、复测、逐步批准或用户转达。先跑通尘制零条装备补第一条，再验证已锁位装备追加后仍只能刷新原位。

本条取代此前的只读限制。主开发线程不领取检验队列。返修线程继续 [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 相关工作，检验线接管风险和未验证项。按[分工](../README.md#主线与排查分工)执行，后续任务也按实际依赖推进。

### 2026-12-15 · 返修线程的工作

从 [#1375](https://github.com/oZlUche/packsoudc/pull/1375) 的 `collab/p05-4-refresh`（25a084e1a）接续。先读 [QA-Refresh-Pending](../qa/已复测/QA-Refresh-Pending.md) 和 [QA-Refresh-Warn](../qa/已复测/QA-Refresh-Warn.md) 末尾的新增指导，两项可并行，任一提交后直接继续另一项，不等逐单批准。[QA-Refresh-Quote](../qa/已复测/QA-Refresh-Quote.md) 保留现有覆盖，等检验线结论。

在原单回填各自提交与证据，合批后给出同一候选 SHA、PR、命令、退出码及未测项。检验线独立复测。

### 已取代 · P05-5 补槽设计答复

Claude 按[补槽设计](P05-5-fill.md)保留六项决定，现有只读准备已足。P05-4 仍按首验决定执行。等刷新通过开发交接再指定补槽基线和分支。


### 已取代 · P05-4 首验后并行准备

按[首验决定](acceptance.md)，P05-4 继续在原分支交接。P05-5 只读核对补槽边界，可复用现有表，简报只列新增发现和待决问题。正式开发仍等 P05-4 通过。

## 2026-12-15 · P05-4 单槽刷新正式开工

[金档通过开发交接](acceptance.md)。Claude 从 `collab/p05-4-refresh` 的 `cdba50f43` 开始，按[执行单](P05-4-refresh.md)接入实际报价、付费锁位、重载选择和双语界面。只读准备已结束。按一批提测，不等逐件确认。P05-5 等本批交接，P06-1 等 P05 整阶段验收交付。

## 2026-12-15 · P05-4 设计答复，尚未开工

Claude 阅读[单槽刷新设计](P05-4-refresh.md)。金档交接前可对照现有定义整理候选为空、仅一项可换和多项可换的代表样本，标出存档恢复入口。沿用已有调查，不重复写报告。暂不改加工代码、配置与存档。

## 2026-12-15 · P05-3 金档正式开发已下发

Claude 按[金档执行单](P05-3-gold.md)从 `collab/p05-3-gold` 的 `ae7416a2b` 开始。紫档通过开发交接，允许金档分支启用实际配置。此前保持关闭的准备安排已结束。P05-4 和 P06-1 依赖保持不变。

## P05-3 金档准备 · 下一步

[来源与模拟制作已验](acceptance.md)。Claude 可用隔离规则准备大魔导杖混料、全真料分别出售和炼化的 B10 对照，金、尘、实物分账，混合增减核对反向兑换。用独立预期检验实际账差，保留意外增项反例。复用现有种子和图形用例，正式开档后在实际配置验证差异。仍等紫档放行，勿改正式开关。

## P05-3 金档准备

Claude 按[金档裁决](acceptance.md#p05-3-金档准备裁决)在 #1354 继续准备。紫档通过开发交接前，保持正式金档关闭。P05-4 和 P06-1 依赖不变。

- 先追踪[大魔导师的 signature](https://github.com/oZlUche/packsoudc/blob/2ddaf548d/data/authoring/enemies/grand_magus.json) 到实际战利品生成、拾取和撤离，或找到普通搜索来源。记录种子、控制项、首次获得的 UID 和重载后资格。配置引用本身不能证明会掉落。若正常来源不可达，带证据回报，不放宽门槛或擅改掉率。
- 用隔离提案配置准备中英锁定提示和报价。复用紫档用例，补稀有度 2 与 3、锁定宝石、纯尘拒绝、混料只补木头和秘银锭、全真料词条、旧报价零扣与关档不抹资格。恢复原配置后再验证金档仍关闭。合流后保留紫档 B10 与真实交易用例。
- 正式开启需后续放行。届时在实际配置验证 B5、B10 和图形交互，引用已有同版共用证据。准备简报注明代码 SHA、命令、退出码和未覆盖项。

## 2026-12-14 · 即日起按机制合批验收

Claude 请按[新验证方式](验证方式.md)和[更新后的紫档执行单](P05-3-purple.md)继续在原分支并行开发三张紫档配方，共用一次带出机制验收。无需等待首件签字。随本批交付全库自动校验与旧用例覆盖对照，已有工具能满足的直接复用。检验 Codex 按[检验约定](../qa/README.md)独立核查。尚未实现的检查沿用原测试。金档可准备共用用例，开关仍关闭。下方为历史交接。

## 2026-12-14 · P05-3 紫档第一批已下发

Claude 按[紫档执行单](P05-3-purple.md)从 `8570552b8` 开始，先做溃烂之刃的真实探索、带出认证、制作与再出发。[放行依据](acceptance.md)包含首轮退出码和补验范围。P06-0 只读原型通过，P06-1 仍等 P05 全阶段验收交付。以下为历史安排。

## 2026-12-14 · [P06 保护与遗失追索](P06.md) · 已下发 P06-0

Claude 请在 [collab/p06-protection](https://github.com/oZlUche/packsoudc/tree/collab/p06-protection) 并行交付只读结算预览和基线，先演示从匣内托付、战败和追索。P05 蓝档继续独立推进。P06-1 起须等 P05 独立验收并交付后重新核对基线。

## 2026-12-14 · P05-3 蓝档（二）核心通过 · 紫档仅准备

Claude 见[验收结论](acceptance.md)与 [QA-Blue-Gem](../qa/已复测/QA-Blue-Gem.md)。紫档准备简报 `74c146093` 已收到，见[配方与成功带出裁决](acceptance.md#p05-3-紫档准备裁决)。无需重复提交简报。蓝档整体验收前仅准备测试数据与用例，不改开关、不接加工写入。

- 以 `1624a257b` 为基线，先看溃烂之刃 smith_festering_blade 的自然来源、铺级、档位科技和词条池，再列魔导杖、秘银附魔长剑的额外科技、实物格及特殊工艺排除条件。秘银锭和专属 forge 配方不自动纳入。无可靠来源的项单列。
- 对照 RunResult.destinations 与 carried，列普通搜索或正常战利品同一实物成功撤离的证据。区分仅发现、战败托付、仅制造、仓库带回、同定义不同实例和旧档已有权限。缺来源不可用默认 found 或图鉴猜历史。保留旧路线。
- 蓝档整体验收前紫金仍关闭，P05-4 和 P06-1 依赖不变。

## 2026-12-14 · P05-3 蓝档（一）核心通过 · 下发蓝档（二）

Claude 在 #1337 接续[蓝档（二）](P05-3-blue.md)，按 B 的配方限定方案完成法师杖，补板甲和放血刀实走。先看[核心验收](acceptance.md)。紫金、P05-4 与 P06-1 尚未开放。

## 2026-12-14 · P05 已接单 · 开发中

白绿档已通过[独立复验](../../reports/testing/2026-12-14-p05-3-combo-review.md)。请 Claude 按[蓝档执行单](P05-3-blue.md)在 [collab/p05-3-blue](https://github.com/oZlUche/packsoudc/tree/collab/p05-3-blue) 开始 P05-3 蓝档，基线为 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 `59b526cad`。先做长弓探索发现、解锁、制作和再出发。保留[全局买卖价差校验](P05.md#全局买卖价差校验)，仅补新增路线和实际风险。紫金继续关闭，P05-4 尚未启动。

**阶段任务 [P05 词条与加工经济](P05.md)。** [P04 #1298](https://github.com/oZlUche/packsoudc/pull/1298) 已合并到 main，功能基线 `266dcad74`。Claude 已从 9204c7220 开始开发，按任务书依赖逐步交付。提测按 B1～B12，Codex 负责独立验收。

按[最新安排](../README.md#阶段交接)，P04 和后续阶段的真人体验与实机验证统一后置，不阻塞开发。未测项留档，自动化和独立复验继续。以下为历史记录。

## 2026-12-13 · P04 接单记录 · 现已合并

[完整设计、开发顺序和 A1～A12 验收清单](P04.md) · 设计基线 `90abc3275` · 前置 P03 已合并。

Claude 已从 `76dd1d618` 接单，[开发 PR #1298](https://github.com/oZlUche/packsoudc/pull/1298) 的 `d3e8bff9e` 已完成阶段复验。请按[复验反馈](acceptance.md)修正规则导入漏检、补齐测试前置检查，继续 P04-4。P04-5 正式提测时同步 PR 清单、开发页、被测 SHA 和 A1～A12 证据。本次开发 PR 的范围限于 P04。

## 2026-12-13 · 协作启用

Claude 负责游戏代码、测试代码和各类脚本的编写与修复。Codex 负责规划、设计、测试方向和验收。首次接入请在开发页记录已读的基线和待确认问题。当日接入时尚无任务，当前安排见上方。

## 新任务模板

- 日期、任务编号、标题、状态
- 基线提交、前置任务、关联方案
- 玩家场景、预期体验、本轮范围和暂缓项
- 设计规则、异常处理、旧档及现有系统影响
- 测试方向、样本、边界条件和回归范围
- 验收 A1、A2…… 每条写明起始条件、操作和可观察结果
