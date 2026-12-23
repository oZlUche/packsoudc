# main 每日巡检红（2026-12-23）· r2 · fix-02 认领

- 来源：r1（#3002）后剩 9 项。作者 2026-12-23 14:01 UTC「codex额度用完了，你可以全权进行整合」，修复区调度 14:01 UTC 交 fix-02 按项目已有规矩定方案并修
- 线程：fix-02 · 认领 2026-12-23T14:05Z
- 基线：fix/main-daily-red-2026-12-23-r1 d67fe66f8（#3002 头）→ 唯一分支 fix/main-daily-red-2026-12-23-r2 → PR 目标 main（合并由整合线程按作者允许处理，本线不合并）
- 写入范围：ratchet_hammer / scrap_sword 来源与 310 名单、pendulum_foreman 台词、「行动点」5 处、add_theme_ 棘轮、core/battle 与 core/inventory 对 core/run 的引用，及对应测试；scrap_launcher 英文说明留作者
- 规则：不靠放宽上限或加豁免名单变绿，除非规则本身不合理且写明理由

## r2 交件

逐项说明：做了什么、按的是哪条规矩、为什么这样定。

| 项 | 提交 | 做法 | 依据 |
|---|---|---|---|
| ratchet_hammer / scrap_sword 没来源；310 名单 30 → 40 | 442fdddc6 | 角色出征借件（loan_kit）和破烂摊废品（`ShopSession.STALL_SCRAP_WEIGHTS`）算固定来源；310 名单 40 件逐类写明（借件 4、破烂摊废品 3、拆解零件 2、投射背包 1）；角色文件只许在借件里点名非随机道具 | 279/310 原意是「每件都有玩家拿得到的来源」，写规则时只有锻造一条非随机来源；借件和破烂摊是后来加的正式来源，规则漏算，不是道具没来源。没有放宽数量，名单逐件列 |
| pendulum_foreman 没台词 | c371e3541 | 补 `data/authoring/barks/pendulum_foreman.json` 九条（开场、状态、反应、破甲、半血、残血、敌残、胜、负），机关类只发拟声 | 427 机关敌人只发声响不说话 |
| 「行动点」5 处 | f05c7cbbb | 休整键、补给竞速、商队、灾变前夜改成「步」/「倒计时」 | 179：玩家面前只说步，不说行动点 |
| add_theme_ 83 > 75 | 968f99abd | 核心宝箱字条改走主题变体 `LabelCoreReward`；星轨试摆桌改用 `UiTheme.vbox/hbox/label`；现在正好 75 | 121 棘轮只降不升；没有调上限 |
| core/battle、core/inventory 引用 core/run（7 个文件） | 4f4081d84 | 机关箱扩展三件（buckle/evolution/expand）下沉 core/inventory；投射背包收料 `LauncherAmmo`、补丁包读档 `PatchedBag`、导师战斗结算 `GuideBattle` 拆到低层；布鲁图斯抛掷清单搬回 core/run（`BrutusRoad.toss_spec`） | 101 分层：低层不引用 core/run；没有加豁免名单 |
| 园丁（#3019）让内容导入、选人测试变红 | 03df11079 | 没有初始包也没有借件 → 导入改成提醒（不是错误）；园丁 JSON 去掉默认的 `board_size` 让往返成不动点；测试版全角色连苗圃解锁一并放开 | 设计稿 docs/plans/2026-12-18-gardener.md §1「额外配发 0 包」= 自带背包是正式设定；协调线程 12-23 裁定「角色可以声明自带背包」 |
| 全套顺序相关失败（main 上本来就有） | a615393bc | `test_gardener_forage.run_pool_fallback` 把浅拷贝规则的 `exclude_tags` 原地改写，改到了缓存里的标准搜索规则；`test_economy` 还留着这份规则时，后面所有套件的搜索池都排除了作物。改成换新数组 | 测试不许改共享资源；游戏代码里同类写法都已是换新数组 |
| scrap_launcher 英文说明 | — | 不动，留作者 | 道具说明由作者写 |

### 验证

- 单项套件：fusion_reform_c、anvil_279、barks、character_setup、gardener 两套、179、Q39/40/41/44、theme、星轨、分层、toss、ammo/patch/fight 均绿；`tools/warnings.sh` 0 条；`check_content` 一致
- 全套对照：见下
- 全套（`PACKSDC_DEEP=0`，r2 头 a615393bc）：1 / 71121 未过，就是 `221 F5c` 的 `items/scrap_launcher` 英文说明（留作者）。同一容器纯 main c309339d3 是 151 / 70878，修顺序泄漏前的 r2 是 91 / 70933
- 另有 1 项「未覆盖」：`tests/run/test_road_64.gd` 只有给别的套件调用的 `check_run`，没有 run_ 方法，main 上同样如此，不算失败，不在本轮范围
- 本线不合并；合并由整合线程按作者允许处理
