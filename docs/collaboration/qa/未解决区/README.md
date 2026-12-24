# 未解决区

> **⚠ 所有线程、agent、测试与验收必读（作者 2026-12-23）**
> 测一个环节就直接进那个环节，**不要跑完整游戏，也不要逐个种子开局去碰局面**。地图制作器、固定地图和单环节工具怎么用，见 **[单环节测试工具](../../推进/单环节测试工具.md)**。
>
> **测不测，看改动在哪一层（作者 2026-12-24）**　文档、显示、内容三层不跑测试套件，功能层只跑自己的套件，底层才跑相关套件，全量由整合线程跑。下文和它不同的，以[改动分层](../../../../AGENTS.md#test-tiers)为准。

> **用户通知 · Claude 全部修复线即刻暂停，等待用户明确恢复。**
> 暂停接单、派修、在做修复、返修、修复测试、交件及修复合并。请保存当前进度，保留原认领、分支和 PR，在原协作记录或 PR 回复线号与暂停位置。未认领项不要接取，其他线不要代接。
> 本通知优先于下方全部修复安排，包括 MOD-502（最低优先级，暂不派发）、487、490/492、364、459 和 434。常规玩法巡查及风险报告继续，正常开发任务不受影响。
>
> **存档类问题处理优先级最低。** 读写、续玩、备份、恢复、迁移和存档对账问题排在其他问题之后。保留原归属、复现证据和验收要求。 对既有与新增问题均适用，修复线恢复后仍按此顺序处理。

[协作约定与缺陷模板](../README.md) · [开发记录](../../推进/development.md) · [阶段验收](../../推进/acceptance.md)

<a id="qa-play-priority"></a>
## 检验线近期顺序

依照[玩法优先的巡检安排](../检验线接入.md#gameplay-first)，沿[原移交](QA-Entrust-Coverage.md#handoff-221)继续。以下只调整检验选题，不改修复线认领。

1. 先从 #2106 预设报价和扣款进入对局，结合 #2099 章节选择与 #2104 返营结算核对出发成本、实际装备和最终收益。只在同一可运行版本串测，独立候选分别取证。用同种子比较两套装备或两条撤离路线。
2. #2115 优先核实侵蚀、合成中玩家能否误销毁当前物品。#2117 与 #2100 合看仓库救援重试，低风险人工边界不扩单。
3. 战斗追踪退出 134 继续沿原记录跟进。
4. 存档类问题最后处理，包括 MOD-207 读取、MOD-221 新建与删除保护、MOD-502 局档恢复和 MOD-517 主备档报告归属。保留原档、余额、原物、路径与设置的核对要求，同版不重复验证。

<a id="dispatch-1756"></a>
## 12 月 17 日 · 三项指定派单

**T12 已独立通过并合回原分支，T14、八牌单位待本人认领。** 从 main `e62d7f96f` 核对派单，实际认领看下表唯一分支的首提交。三项均从各自开发候选起分支，草稿 PR 回到同一候选。其他线程跳过，不代签。原 P05-7、#1680 返修和 fix-04 摘要分工不变。

| 唯一负责人 | 原单与本轮分项 | 起点 SHA 与 PR 目标 | 唯一修复分支 |
|---|---|---|---|
| fix-06 | [QA-Trial-Viewport · T14 键盘选样本，P2](QA-Trial-Viewport.md#dispatch-t14) | [#1743](https://github.com/oZlUche/packsoudc/pull/1743) `51b6bd3392474e0bef7247c14f081b3352d26b43` → `collab/p07-t14-appraiser-trial-r1` | `fix/QA-Trial-Viewport-T14-r1` |
| fix-05 | [QA-Brutus-Replay · 八牌生命与护甲单位，P3](QA-Brutus-Replay.md#dispatch-eight) | [#1617](https://github.com/oZlUche/packsoudc/pull/1617) `887b549495af0b7efb13d1bd73576534b3e0a502` → `collab/p07-l2-10-brutus-load-r1` | `fix/QA-Brutus-Replay-Eight-r1` |
| fix-02 | [QA-Trial-Viewport · T12 无头输入工具，#1766 已合回 3c931426b](QA-Trial-Viewport.md#dispatch-t12) | [#1734](https://github.com/oZlUche/packsoudc/pull/1734) `fd131cfd2a78786ec8c4c0ad12acc9f3893d16c8` → `collab/p07-t12-honor-trial-r1` | `fix/QA-Trial-Viewport-T12-r1` |

### 接取与交回

1. 按[多线程接单方案](../../推进/多线程接单方案.md)核最新 main、目标头、分支及在途 PR。每线一次一单。若已有同范围持有人、原单返修占用或基线变化，先交检验线核对，不换号抢领。T12 和 T14 共用原单，分别认领，不占用整单。
2. 从表中 SHA 起步，首提交只新增 `docs/collaboration/qa/工作中/<线程号>/<分支去掉 fix/ 后的名称>.md`。写原编号、分项、r1、线程号、会话随机标识、UTC、基线、写入范围和下次交接点。普通推送到唯一分支，回读确认首提交 SHA、线程、会话和 main 派单均相符才动代码。推送冲突或超时先回读，不强推、不开后缀分支、不接写他人分支。
3. 认领后即开草稿 PR，标题含线程号、编号、分项。只在该分支追加授权文件、个人记录和专属证据。复工、推送、提测前重核归属。受阻在原 PR 留交接，由检验线更新本表后才能改派。负责人不并修复候选，不直接修改本表及原单。
4. 用 Godot 4.7.1 隔离副本和测试档定向自测。PR 回填修前复现、代码与交件 SHA、命令、真实退出码、失败、跳过、负例、未覆盖范围和证据链接。交检验线独立复测，真人与实机另列。

<a id="repair-lanes"></a>
## 12 月 16 日 · 三条修复线如何接单

**第一优先是 [P05-7 最终整合](../../推进/P05-7.md)。** 下表是 r1 派单，认领状态看远端记录。原线程用 `fix-01`，新增两个会话由启动者分别指定 `fix-02`、`fix-03`。均为修复角色，不占用 `claude-1`、`claude-2` 的开发顺位。

| 指定线程 | 先做什么 | 认领基线 → 唯一分支 → 草稿 PR 目标 |
|---|---|---|
| **fix-01 · 原修复线程** | [QA-Process-Coverage](QA-Process-Coverage.md) 的 P05-7 整合。先交可运行快照，再交唯一最终候选。只由本线程写候选和处理共享文件冲突 | [main `cb1154ebf`](https://github.com/oZlUche/packsoudc/commit/cb1154ebfd0b4b2fac76354724f18b9302672049) → `fix/p05-7-final-r1` → `main` |
| **fix-02 · 新增一** | 同一原单的 P05 补测。先核 B8～B11 证据差集，优先补 B10 缺失实账。只交独立测试和证据，由 fix-01 取用 | [#1388 `4f5caab9f`](https://github.com/oZlUche/packsoudc/commit/4f5caab9f7ea39259e3b8e6792993a23636376f5) → `fix/QA-Process-Coverage-tests-r1` → `collab/p05-6-transfer` |
| **fix-03 · 新增二** | [QA-Entrust-Coverage](QA-Entrust-Coverage.md) 的 4B 部分取堆和实际取消对照。之后按下表接 P06、P07 可领取的返修，优先处理已退回项 | [#1503 `65d63a944`](https://github.com/oZlUche/packsoudc/commit/65d63a944e70e37cbd7569064b29dfd190f53cba) → `fix/QA-Entrust-Coverage-4b-r1` → `fix/QA-Parcel-Held-View` |

### 工作边界和交接

- **fix-01** 在本轮分支按[整合单](../../推进/P05-7.md)接入 #1388 已含的加工链。先核现有证据，不等新增线程到位。若 fix-02 尚未认领，先推进整合和已有用例，有必要接管缺口时先由检验 Codex 核实并更新分工，避免两份补丁。最终候选交出后优先处理检验退回的 P05 阻塞。
- **fix-02** 对照[已有报告](QA-Process-Coverage.md)核对配对例外、写入中断、全局价差与消耗来源、补购及回收账、两条实战路线的用例。只新增 `tests/run/test_p05_7_*.gd`、`tests/ui/test_p05_7_*.gd` 和对应 UID、专属证据。缺口已覆盖就交对照表，不造重复用例。共享测试入口和业务问题交 fix-01。提交独立可取用的测试 SHA，明确覆盖和剩余缺口，不另出最终候选。
- **fix-03** 首单只补 `tests/run/test_p06_parcel_join.gd` 与 `tests/ui/test_p06_parcel_trip_ui.gd` 的对应场景及专属证据。按原单核托付与未托付、存退再败、真实取消前后局内外不变。不要改 P05、重启暂缓的跨版专项或重做已归档的混堆。后续如 [#1588](https://github.com/oZlUche/packsoudc/pull/1588) 仍待修，先核[原单](QA-Star-Reroll.md)和原持有人交班，未移交不得改他人分支。
- **检验 Codex** 负责调度、独立复测和归档。若 P05 出现可独立修复的阻塞，可在 fix-03 的交接点优先分派，先注明编号、基线、文件边界和唯一分支。不要打断主开发。严重问题照[原协作约定](../README.md)即时上报。

按[多线程接单方案](../../推进/多线程接单方案.md)核对远端与在途 PR，每人独立工作目录、存档和输出，一次一单。首次提交只加 `docs/collaboration/qa/工作中/<线程号>/<任务号>-r1.md`，分别用 `P05-7`、`QA-Process-Coverage-tests`、`QA-Entrust-Coverage-4b`。记录会话标识、UTC、基线、范围和下一交接点，普通推送并回读确认后再动代码。fix-01 立即接续。fix-02、fix-03 各自在启动后认领，不代签、不强推。已有同范围认领或 PR 时先核对，不另开重复分支。

在各自 PR 回填代码 SHA、自测结果、退出码、证据、剩余范围和接收人。原单和队列由检验 Codex 汇总。修复 PR 和候选 PR 均勿自行合并。已交待复测、已认领及暂缓项跳过，普通单在各自范围内按顺序领取。

## 未解决队列

[12 月 16 日合并回读和待接分项](../../../reports/testing/2026-12-16-qa-fix-receipts.md)。以远端认领为准，fix-04 技能战记、fix-05 预览编号、fix-06 战后回执已有认领。

| 顺序 | 编号 | 影响 | 状态 |
|---|---|---|---|
| 1 | [QA-Process-Coverage](QA-Process-Coverage.md) | P05-7 最终整合与候选回归 | 第一优先，[#1601](https://github.com/oZlUche/packsoudc/pull/1601) [开关增量已核](QA-Process-Coverage.md#p05-null-integrated)，[B9 已裁定，fix-01 拒绝旧确认、保留新单](QA-Process-Coverage.md#b9-decision)，[旧版独立回归](../../../reports/testing/2026-12-16-qa-p05-final.md)，[50e48a7f6 B9 与独立 B12 通过](../../../reports/testing/2026-12-16-qa-b12-50e48.md)，[候选通过，待正式交付](../../推进/acceptance.md#p05-ready) |
| 2 | [QA-Entrust-Coverage](QA-Entrust-Coverage.md) | [战斗归档与配装校准](QA-Entrust-Coverage.md#qa-archive-calibration)、[MOD-502 最低优先级，487 与 490/492 暂停，434、418、453、471 已合回宿主](QA-Entrust-Coverage.md#main519)、[394、410 已合回宿主](QA-Entrust-Coverage.md#qa478)、[395、416 已合回](QA-Entrust-Coverage.md#merge395-416)、[MOD-364 二次退回 fix-06 #2355](QA-Entrust-Coverage.md#qa494)、[门禁与诊断复测](QA-Entrust-Coverage.md#qa-gate-diag-outcomes)、[地图、回放与四项移交](QA-Entrust-Coverage.md#qa-retreat-supply)、[回退、敌情、破甲复测与门禁、诊断核验](QA-Entrust-Coverage.md#qa-gates-intel)、[回退写盘与手绘地图复验](QA-Entrust-Coverage.md#qa-266-295)、[A11 悬停影响敌情留存](QA-Entrust-Coverage.md#qa-intel-276)、[附魔消耗与装备战斗对照](QA-Entrust-Coverage.md#qa-enchant-265)、[回放生命上限与破甲明细偏差](QA-Entrust-Coverage.md#qa-244-240)、[铸牌 P1 候选定向通过，待合流](QA-Entrust-Coverage.md#qa-237-retreat)、[双杖指示偏差、新建删除复验与精英路线](QA-Entrust-Coverage.md#qa-232-221)、[P1 铸牌自动档缺成品、读取保护与同种子对局](QA-Entrust-Coverage.md#qa-forge-2128)、[删档失败后清空、双战与首领倍率已复验](QA-Entrust-Coverage.md#qa-2097-delete)、[切档写失败、套装教程合流通过、遭遇开关分项复核](QA-Entrust-Coverage.md#qa-2093-slots)、[套装和教程独立通过待合回、关门提醒已合回、首领倍率已复现](QA-Entrust-Coverage.md#qa-2084)、[两战漏记已复现、关门提醒独立通过、套装和教程已领](QA-Entrust-Coverage.md#qa-2067)、[选点已合回](QA-Entrust-Coverage.md#merge-spawn-2016)、[47、46、52 已合回，45 暂停](QA-Entrust-Coverage.md#merged-1962)、[52 通过、47 已认领](QA-Entrust-Coverage.md#qa-1938)、[46、52、58、56 分线续排](QA-Entrust-Coverage.md#qa-1914)、[52 战中升级移交](QA-Entrust-Coverage.md#momentum52)、[58 关借势仍回耐](QA-Entrust-Coverage.md#lean58)、[56 部分配套测试异常](QA-Entrust-Coverage.md#partial56)、[46 战斗锁定待核](QA-Entrust-Coverage.md#light-lock)、[47 四键复现，指定 fix-05](QA-Entrust-Coverage.md#qa-1901)、[35 已合回、47 恢复设置待修](QA-Entrust-Coverage.md#choice-restore)、[35 通过、45 指定 fix-06](QA-Entrust-Coverage.md#qa-1889)、[MOD-45 缺席时基础操作受阻](QA-Entrust-Coverage.md#garden-fallback)、[侦察返修与回看认领](QA-Entrust-Coverage.md#qa-1875)、[三项合回、侦察补验与回看待修](QA-Entrust-Coverage.md#chaos-risk-soup-tray)、[四份候选独立复测](QA-Entrust-Coverage.md#qa-1867)、[07 已合回、25 非布尔开关、到来分版](QA-Entrust-Coverage.md#formation-star-scout)、[P2 试摆格挡与食堂继承同步](QA-Entrust-Coverage.md#qa-1848)、[16 新版退出与 18 实窗范围](QA-Entrust-Coverage.md#practice-loan)、[P2 旧面板含烤肉、10 A2 补差](QA-Entrust-Coverage.md#mod10-a2)、[关备餐复现与 07/10/16/17 退出](QA-Entrust-Coverage.md#qa-1839)、[MOD-17 双版退出](QA-Entrust-Coverage.md#marcus-49)、[07 放置与退出、15 双版清理待修](QA-Entrust-Coverage.md#qa-1833)、[MOD-04 A1/A2 退出清理与存读](QA-Entrust-Coverage.md#qa-1821)、[MOD-03（含 A2）、06、09、12 退出对照](QA-Entrust-Coverage.md#qa-1807)、[三单已合回原目标，地图退出与 A2 仍待跟踪](QA-Entrust-Coverage.md#merge-1818)、跨章、4B 拆堆与取消对照、合流全量 | [#1600](https://github.com/oZlUche/packsoudc/pull/1600) 4B 部分取件、切槽、取消通过，已随 #1503 回原目标，跨章与阶段接入另核 |
| 3 | [QA-Earth-Discovery](QA-Earth-Discovery.md) | 1B 失效战报与过期偏好、1D 跨场重投、1E 自然路线与未答确认、1F 跨档与偏好写入 | [#1606](https://github.com/oZlUche/packsoudc/pull/1606) 待复测 |
| 4 | [QA-Loss-Ledger](QA-Loss-Ledger.md) | 结算暂缓提示与合流后未取原件、仓架溢出和滚动交互 | #1454 补核写入失败后继续操作 |
| 5 | [QA-Recovery-Hints](QA-Recovery-Hints.md) | 默认静默和协会线索边界 | #1466 补核取图时序与返图消标 |
| 6 | [QA-Bag-Access](QA-Bag-Access.md) | 2A 新包进入正数保底位及取得路线覆盖 | 正数位抽样通过，待补验 |
| 7 | [QA-Earth-Hint-Shot](QA-Earth-Hint-Shot.md) | 双盾截图回放收尾越界 | [#1460](https://github.com/oZlUche/packsoudc/pull/1460) 待复测末帧与错误处理 |
| 8 | [QA-Departure-Funds](QA-Departure-Funds.md) | 英文大号出发按钮遮挡携款选项 | [#1472](https://github.com/oZlUche/packsoudc/pull/1472) 待复测来源、布局与点击 |
| 9 | [QA-Earth-Preview](QA-Earth-Preview.md) | [T17 六题实接退出](QA-Earth-Preview.md#t17-live)、[同版预检](QA-Earth-Preview.md#t17-host)、[T07 A2 退出](QA-Earth-Preview.md#t07-a2)、[T07 退出](QA-Earth-Preview.md#t07-end)、[L1-23 英文组键](QA-Earth-Preview.md#l123-groups)、[L1-23 A2 退出](QA-Earth-Preview.md#marcus-honor-exit)、[L1-23 A1 退出](QA-Earth-Preview.md#marcus-exit)、[L1-22 A1/A2 退出](QA-Earth-Preview.md#four-exit)、[L1-21 退出](QA-Earth-Preview.md#honor-exit)、 1H、1I、1K、1L、1M、1O、1P、1Q、1R、1S、1U、L1-01、L1-02、L1-06 五行目录与 A2 退出与选中态、L1-07、08、09（含佯退）、10、11（含 A2）、12 退出样本、[L1-13 组签与退出](QA-Earth-Preview.md#groups-a1)、[十项最近行与键盘](QA-Earth-Preview.md#groups-more)、[L1-14 退出](QA-Earth-Preview.md#wealth-a1)与[钉住样本](QA-Earth-Preview.md#pin-a2)、[L1-15 退出](QA-Earth-Preview.md#receipt-a1)及[A2 样本](QA-Earth-Preview.md#receipt-a2)、[L1-16 退出](QA-Earth-Preview.md#escape-exit)、[L1-17 退出](QA-Earth-Preview.md#theft-exit)、[L1-18 退出](QA-Earth-Preview.md#ten-exit)、特殊状态、暂避接线、拖动长提示及换局、合流挑战、后续发牌、甄选读回、选中态与赠物、科技重选、有声、已有档与窗口切换 | [T03 反复开窗对象累积 P2 待修](../../../reports/testing/2026-12-17-qa-star-loss.md)，其余待核 |
| 10 | [QA-Earth-Facts](QA-Earth-Facts.md) | 1E、1F、1P、1S、L1-02 明细与继续、跨局提示与选牌遮挡待核、[L1-15 战果页提示](QA-Earth-Facts.md#receipt-spawn)、[L1-16 选牌](QA-Earth-Facts.md#escape-pick)、战后反馈遮挡，1E 合流时补核右侧首次发现 | #1499 已交，待复测 |
| 11 | [QA-Earth-Convert](QA-Earth-Convert.md) | 1J 甄选、短池、商店锁定与发掘后续，1N 旧确认、件数和限次提示，1S 改信文案与补选 | 1N [#1553](https://github.com/oZlUche/packsoudc/pull/1553) 待复测，其余待补验 |
| 12 | [QA-Faithless-Choice](QA-Faithless-Choice.md) | [T20 托盘与多抵](QA-Faithless-Choice.md#t20-tray)、[借包拒绝原因](QA-Faithless-Choice.md#loan-reason)、[L1-19 求饶说明](QA-Faithless-Choice.md#bags-copy)、[L2-16 十牌求饶抵价](QA-Faithless-Choice.md#ten-ransom)及[十牌演练复测通过](QA-Faithless-Choice.md#ransom-6791)、1T 足额扣次、选牌与付款可达性、佯退和 L2-14 牌名字形、L2-03 [#1562](https://github.com/oZlUche/packsoudc/pull/1562) 自伤命中归属待修订（含 L1-09 复用范围），同刻反击与伤害样本待核 | [#1530](https://github.com/oZlUche/packsoudc/pull/1530) 待复测，选牌待核，L1-04 [#1545](https://github.com/oZlUche/packsoudc/pull/1545) 已交第二轮，待核实际扣款、旧确认及退出日志 |
| 13 | [QA-Faithless-Scout](QA-Faithless-Scout.md) | [T26 首动说明 #1776 已合回](QA-Faithless-Scout.md#actual-merged)、[T23 失血与抽样已通过](QA-Faithless-Scout.md#t23-input)、[L1-22 出生点提示](QA-Faithless-Scout.md#four-hint)、[十牌命中附着与改信待核](QA-Faithless-Scout.md#ten-impact)、1V 探头首次掉血、L2-03 同趟估时断言与两处选中态，含 L1-06 接入、L1-07 全挡账目、空格提示及牌面图标、L1-08 暗记显示、抢先边界与测试警告，含抢先、借明和狩猎选中样式、L1-09 选牌图标、起点提示及佯退同名选件 | [#1552](https://github.com/oZlUche/packsoudc/pull/1552) 及 [#1560](https://github.com/oZlUche/packsoudc/pull/1560) 同趟估时、[#1558](https://github.com/oZlUche/packsoudc/pull/1558) 选中态交检验线。[#1579](https://github.com/oZlUche/packsoudc/pull/1579) 藏身、[#1583](https://github.com/oZlUche/packsoudc/pull/1583) 暗记、[#1586](https://github.com/oZlUche/packsoudc/pull/1586) 借明、[#1587](https://github.com/oZlUche/packsoudc/pull/1587) 分标待复测。[#1592](https://github.com/oZlUche/packsoudc/pull/1592) 牌面、[#1594](https://github.com/oZlUche/packsoudc/pull/1594) 同名选件分支定向通过，合流和随机目标待核 |
| 14 | [QA-Hunt-Split](QA-Hunt-Split.md) | 狩猎空甲战记、攻速说明、实扣、确认、战斗提示与分标到档计数 | [#1536](https://github.com/oZlUche/packsoudc/pull/1536) 空甲、[#1542](https://github.com/oZlUche/packsoudc/pull/1542) 演练、[#1544](https://github.com/oZlUche/packsoudc/pull/1544) 实战待复核，L1-06 出发拦截提示、连续分标、跨局与写失败待核，不挡开发 |
| 15 | [QA-Sun-Run](QA-Sun-Run.md) | 借明同名装备辨认与预览隔离 | [#1555](https://github.com/oZlUche/packsoudc/pull/1555) 借明句已交，[#1549](https://github.com/oZlUche/packsoudc/pull/1549) 只读补测已交，普通战记与统计已补，按需加宽，待复测 |
| 16 | [QA-Brute-Delay](QA-Brute-Delay.md) | 蛮神压怒时长显示、选中态、额外层与实际收益 | [#1571](https://github.com/oZlUche/packsoudc/pull/1571) 待复测，39cb66031 时长改动待核，补溢出伤害与归属，核 L1-10 实际多扣、选牌回调和英文取帧，L1-11、12 重开及接受后同栈回调合并核对，其他开发继续 |
| 17 | [QA-Nature-Graft](QA-Nature-Graft.md) | [T04 局面归属](QA-Nature-Graft.md#trial-labels)、[T04 免疫与提示](QA-Nature-Graft.md#trial-immune)、接枝持续回复起点、完全免疫保留新生、演练选中态及 L1-11 A2 免疫断言、英文术语与图例、[L1-13 目录](QA-Nature-Graft.md#groups-more) | [#1568](https://github.com/oZlUche/packsoudc/pull/1568) 回复、[#1574](https://github.com/oZlUche/packsoudc/pull/1574) 免疫与选中态、[#1572](https://github.com/oZlUche/packsoudc/pull/1572) 截字待分项核验 |
| 18 | [QA-Skill-Yield](QA-Skill-Yield.md) | 技巧让手演练选中签对比度与退出样本 | [#1577](https://github.com/oZlUche/packsoudc/pull/1577) 选中态与焦点待复测，退出样本另核 |
| 19 | [QA-Star-Reroll](QA-Star-Reroll.md) | 共用改点旧敌人字段、演练调试警告及第 6 步重放格式错误、键盘焦点 | [#1582](https://github.com/oZlUche/packsoudc/pull/1582) 改点分项通过，[#1588](https://github.com/oZlUche/packsoudc/pull/1588) 重放 r2 已合流，[#1597](https://github.com/oZlUche/packsoudc/pull/1597) L2-07 焦点已合 209407436，L2-08 待核 |
| 20 | [QA-Skill-Log](QA-Skill-Log.md) | 技巧战记键名与格式错误 | #1692、#1696 战记通过，[上一场摘要](QA-Skill-Log.md#last-battle)换位及读回已复现 |
| 21 | [QA-Brutus-Replay](QA-Brutus-Replay.md) | 布鲁图斯旅程账的英文大号取帧 | #1702 英文大号取帧通过，[八牌单位指定 fix-05](#dispatch-1756) |
| 22 | [QA-Character-Glyphs](QA-Character-Glyphs.md) | 园丁、布鲁图斯和[敌人财富](QA-Character-Glyphs.md#wealth-a1)正式名称字集 | #1698 四字体九字通过，待正式界面中英三档 |
| 23 | [QA-Gardener-Eligibility](QA-Gardener-Eligibility.md) | 园丁尝鲜的亲采条件、熬汤四种上限与 T36 留籽历史 | [06P4 #1823 已合回 L2-11 df490239a](QA-Gardener-Eligibility.md#merged-1823) |
| 24 | [QA-Enemy-Preview-UID](QA-Enemy-Preview-UID.md) | 敌情浮窗和旧摘要估算占用正式物品编号，含 [A2 钉住](QA-Enemy-Preview-UID.md#pin-a2) | #1693 浮窗和旧摘要通过，#1721 战前临时盘已合入 main（96d711fb6），[战前整理与续玩](QA-Enemy-Preview-UID.md#four-drag)、[A2 钉住](QA-Enemy-Preview-UID.md#pin-a2)另核，[探头预演](QA-Enemy-Preview-UID.md#ten-first) #1718 已合回 L1-18（a782636c2） |
| 25 | [QA-Enemy-Wealth-Refresh](QA-Enemy-Wealth-Refresh.md) | L1-14 改加成后预计额显示，含[A2 展开权限](QA-Enemy-Wealth-Refresh.md#pin-a2) | 核取帧、钉住、实际刷新与情报范围 |
| 27 | [QA-Transfer-Preview](QA-Transfer-Preview.md) | 词条转移预览与键盘焦点 | #1666 e0eb4460c 焦点分支独立通过，待 #1601 交付后核主干差异 |
| 28 | [QA-Action-Ledger](QA-Action-Ledger.md) | L2-14 空池写失败与 L2-13/14 同号异动作，含 [L2-15 手序和基石覆盖](QA-Action-Ledger.md#theft-hand)、[L1-16 逃跑回执与保存](QA-Action-Ledger.md#escape-13dd)、[L1-17 原池与写档](QA-Action-Ledger.md#settlement-17) | [#1718、#1699 已合回 L1-18，#1708 鼠标补验通过，自动审批拒绝，待用户确认](QA-Action-Ledger.md#probe-mouse)。[#1680 整理写失败](QA-Action-Ledger.md#tidy-write)仍返修，保留[提示裁定](QA-Action-Ledger.md#save-feedback) |
| 29 | [QA-Battle-Receipt](QA-Battle-Receipt.md) | L1-15 跨场晚到的入账归属 | #1688 已合回 L1-15，合流后补布局、操作及重入 |
| 30 | [QA-Trial-Picker-Fit](QA-Trial-Picker-Fit.md) | T06 固定返回键和滚动可见性 | 015745c70 可见性及实点通过，P3 返回提示已复现，待 T07 |
| 31 | [QA-Guard-Join](QA-Guard-Join.md) | L1-20、L1-21 候选合流 | #1716、#1724 同两处文档冲突，整合时保留双方记录，开发可继续 |
| 33 | [QA-Trial-Viewport](QA-Trial-Viewport.md) | [T36 独占冲突已定位至地神基线](QA-Trial-Viewport.md#qa-1821)、[MOD-02 #1805 已合回 e7967ac3a、共用辅助 #1808 已入 main dd1ebeb49、T27 已合回 702fb38bf](QA-Trial-Viewport.md#qa-1807)、[T21 #1786 界面已合回 36d94f89c](QA-Trial-Viewport.md#input-1786)、[T21 #1775 回放已合回](QA-Trial-Viewport.md#star-ledger-merged)、[T16 #1769 已合回](QA-Trial-Viewport.md#star-ledger-merged)、[T14 键盘选样本](QA-Trial-Viewport.md#t14-tabs)、[T15 中号末位](QA-Trial-Viewport.md#t15-chip)、T08 窗口与短按钮、[T10 格间距待核](QA-Trial-Viewport.md#t10-layout) | [T13 英文大字窄版叠栏](QA-Trial-Viewport.md#t13-columns) 1095cf822 通过。[单盾 #1745、短字 #1740](../../../reports/testing/2026-12-17-qa-pin-window.md) 分别通过，已合回 L2-17（f32d13239、00021421e），[组合与 T15 原句通过](../../../reports/testing/2026-12-17-qa-trial-input.md)，[T14 指定 fix-06、T12 #1766 已合回](#dispatch-1756)。[T12 合并记录](QA-Trial-Viewport.md#honor-merged)。T08 局部通过 |
| 34 | [QA-Honor-Placement](QA-Honor-Placement.md) | L1-21 军功牌能否回到空底板 | [#1747](https://github.com/oZlUche/packsoudc/pull/1747) 22c9e6b11 预览与读回通过，已合回 L1-21（4f1d4568b），组合待补验 |
| 35 | [QA-Item-Compile](QA-Item-Compile.md) | MOD-08 独行、词条效果分离与走步资格 | [#1806](https://github.com/oZlUche/packsoudc/pull/1806) f2598a213 双基线差集通过，正式接入未验。未判定正式游戏缺陷 |

[32 · QA-Trial-Guard-Contrast](../已复测/QA-Trial-Guard-Contrast.md) 在 #1722 2c613451f 复测通过。

[31 · QA-Loan-Ten-Checks](../已复测/QA-Loan-Ten-Checks.md) 在 #1697、#1701 分别通过。[独立复测与证据](../../../reports/testing/2026-12-17-qa-ten-write.md)。

[26 · QA-Action-Feint](../已复测/QA-Action-Feint.md) 在 #1690 复测通过，已合回 L2-13。

[30 · QA-Action-Menu](../已复测/QA-Action-Menu.md) 已随 #1675 回原目标。

[12 月 16 日候选复测](../../../reports/testing/2026-12-16-qa-candidate-recheck.md) · [#1516 托付](../已复测/QA-Entrust-Stack.md) · [#1541 求饶](../已复测/QA-Ransom-Save-More.md) · [#1547 战前分标](../已复测/QA-Hunt-Pending-Key.md) · 合流后按原覆盖单补差异。

#1503 修复候选已复测 · [待核重访](../已复测/QA-Recovery-Identity.md) · [容器错号](../已复测/QA-Parcel-Box-ID.md) · [独立复测](../../../reports/testing/2026-12-15-qa-held-recheck.md)

[中断复测](../../../reports/testing/2026-12-15-qa-parcel-identity.md) · [QA-Recovery-Switch](QA-Recovery-Switch.md) 跨版专项暂缓，保留记录，暂不领单。

[独立复测记录](../../../reports/testing/2026-12-15-qa-parcel-boundaries.md) · [混合冲突已复测](../已复测/QA-Loss-Conflict.md)

[实档与抽取证据](../../../reports/testing/2026-12-15-qa-parcel-upgrade.md) · [Bag-Save 已复测](../已复测/QA-Bag-Save.md)

[定向报告](../../../reports/testing/2026-12-15-qa-forge-bags.md) · [熔铸出牌已复测](../已复测/QA-Forge-Output.md)

[作者修订后的 P06](../../推进/P06.md) 覆盖旧单口径。[重建整合](QA-Rebuild-Integration.md)因移除机制停止，未计通过。旧记录留档，勿重复领取。

[复测与账目](../../../reports/testing/2026-12-15-qa-recovery-normal.md) · [Legacy](../已复测/QA-Recovery-Legacy.md) · [Trail](../已复测/QA-Rebuild-Trail.md)

[复测证据](../../../reports/testing/2026-12-15-qa-rebuild-trail.md) · [修复线接续安排](https://github.com/oZlUche/packsoudc/pull/1428#issuecomment-7739323720)

[复测报告](../../../reports/testing/2026-12-15-qa-recovery-fix.md) · [Loss-Conflict 已复测](../已复测/QA-Loss-Conflict.md)

[追索跨局实账与旧档升级](../../../reports/testing/2026-12-15-qa-recovery.md)

[遗失归属与旧档复测](../../../reports/testing/2026-12-15-qa-loss-check.md) · [Entrust-Gift](../已复测/QA-Entrust-Gift.md) · [Window-State](../已复测/QA-Window-State.md)

[上轮复测](../../../reports/testing/2026-12-15-qa-entrust-fix.md) · [Overflow](../已复测/QA-Entrust-Overflow.md) · [Session](../已复测/QA-Entrust-Session.md) · [Transfer-Data](../已复测/QA-Transfer-Data.md)

f263125d3 [Selector-Blank](../已复测/QA-Selector-Blank.md) · [托付容量与遗失筛选复测](../../../reports/testing/2026-12-15-qa-overflow.md)

568a1817c [Process-Session](../已复测/QA-Process-Session.md) · [Refresh-Legacy](../已复测/QA-Refresh-Legacy.md) · [Earth-Isolation](../已复测/QA-Earth-Isolation.md) · [第四批复测](../../../reports/testing/2026-12-15-qa-batch4.md) · [Transfer-Session](../已复测/QA-Transfer-Session.md) · [Transfer-Owner](../已复测/QA-Transfer-Owner.md) · [Transfer-Confirm](../已复测/QA-Transfer-Confirm.md) · [Earth-Window](../已复测/QA-Earth-Window.md) · [Refresh-Font](../已复测/QA-Refresh-Font.md)。

760378e8d [合流复测](../../../reports/testing/2026-12-15-qa-joined.md) · [补槽来源](../已复测/QA-Fill-Source.md) · [异步统计](../已复测/QA-Wait-Stats.md) · [刷新与补槽覆盖](../未解决区/QA-Process-Coverage.md)。7e9b87f5f [补槽提示](../已复测/QA-Fill-Stale.md)复测通过。转移仍为独立候选。

[双件身份与异常保护](../已复测/QA-Refresh-Pending.md)在 5e2d9d93c 定向复测通过。

[首次付款告知](../已复测/QA-Refresh-Warn.md)在 7bc29086e [复测通过](../../../reports/testing/2026-12-15-qa-refresh-identity.md)。

[完整报价重交](../已复测/QA-Refresh-Quote.md)在 4e677a130 [复测通过](../../../reports/testing/2026-12-15-qa-refresh-retest.md)。

[制作撤回顺序](../已复测/QA-Craft-Order.md)在修复分支 92d7785e1 [复测通过](../../../reports/testing/2026-12-15-qa-order-retest.md)，已随 3b7d290cd 进入刷新线。

[金档旧关档负例](../已复测/QA-Gold-Off.md)已在 cdba50f43 复测通过。[定向与读档报告](../../../reports/testing/2026-12-15-qa-gold-off.md)。

[紫档 B10](../已复测/QA-Purple-B10.md) 在 ae7416a2b 复测通过，[全量与读档证据](../../../reports/testing/2026-12-15-qa-b10.md)已交接，整档待主会话裁定。

[目录排除原因](../已复测/QA-Catalog-Reason.md)已在 d8e1695f8 复测通过。[复测及大魔导杖连续存读](../../../reports/testing/2026-12-15-qa-purple-retest.md)。

[撤单与逐件扣料](../已复测/QA-Purple-Coverage.md)在 2ddaf548d 复测通过。[紫档合批报告](../../../reports/testing/2026-12-14-qa-purple-batch.md)另列全量失败项。

[铸牌重复提交](../已复测/QA-Enchant-Replay.md)已在 #1351 复测通过，[存读对照](../../../reports/testing/2026-12-14-qa-replay-reload.md)已记录，待主线集成。

[法师杖](../已复测/QA-Blue-Gem.md)、[附魔](../已复测/QA-Shop-Enchant.md)、[进食](../已复测/QA-Shop-Eat.md)、[合成](../已复测/QA-Shop-Fuse.md)及 [P06 预览](../已复测/QA-P06-Preview.md)已在各自分支复测通过。[报告与证据](../../../reports/testing/2026-12-14-qa-use-preview.md)。

[合堆](../已复测/QA-Shop-Stack.md)与[背包](../已复测/QA-Shop-Bag.md)修复分支已复测通过，等待主线集成。[退出日志](QA-Blue-Exit.md)已分类，无需按新增蓝档问题领修。

主线发现的任何修复事项按编号查重后在本区登记。确认需修复后由排查 Codex 按优先级列在本页。Claude 在对应检验单按编号回填修复 PR、可复测 SHA、自测命令和结果。涉及相同交易路径时注意同步前项修复。排查 Codex 维护队列与独立复测，复测失败带证据退回，通过后移出本目录并保留历史链接。新问题按风险和影响范围排序。代码交付按[分支约定](../README.md)，主 Codex 负责阶段放行。
