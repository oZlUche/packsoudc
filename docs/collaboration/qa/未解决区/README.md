# 未解决区

[协作约定与缺陷模板](../README.md) · [开发记录](../../推进/development.md) · [阶段验收](../../推进/acceptance.md)

Claude 修复线程从上往下领取待修复、复测退回和待补验项。与排查 Codex 核对关联分支和在途 PR，跳过已认领或已交接待复测的工作。主开发线程按[任务页](../../推进/tasks.md)继续新机制，不在本页领单。

| 顺序 | 编号 | 影响 | 状态 |
|---|---|---|---|
| 1 | [QA-Process-Coverage](QA-Process-Coverage.md) | P05-7 最终候选回归 | 待补验 |
| 2 | [QA-Entrust-Coverage](QA-Entrust-Coverage.md) | 跨章、4B 拆堆与取消对照、合流全量 | 待补验 |
| 3 | [QA-Earth-Discovery](QA-Earth-Discovery.md) | 1B 失效战报与过期偏好、1D 跨场重投、1E 自然路线与未答确认、1F 跨档与偏好写入 | 待补验 |
| 4 | [QA-Loss-Ledger](QA-Loss-Ledger.md) | 结算暂缓提示与合流后未取原件、仓架溢出和滚动交互 | #1454 补核写入失败后继续操作 |
| 5 | [QA-Recovery-Hints](QA-Recovery-Hints.md) | 默认静默和协会线索边界 | #1466 补核取图时序与返图消标 |
| 6 | [QA-Bag-Access](QA-Bag-Access.md) | 2A 新包进入正数保底位及取得路线覆盖 | 正数位抽样通过，待补验 |
| 7 | [QA-Earth-Hint-Shot](QA-Earth-Hint-Shot.md) | 双盾截图回放收尾越界 | [#1460](https://github.com/oZlUche/packsoudc/pull/1460) 待复测末帧与错误处理 |
| 8 | [QA-Departure-Funds](QA-Departure-Funds.md) | 英文大号出发按钮遮挡携款选项 | [#1472](https://github.com/oZlUche/packsoudc/pull/1472) 待复测来源、布局与点击 |
| 9 | [QA-Earth-Preview](QA-Earth-Preview.md) | 1H、1I、1K、1L、1M、1O、1P、1Q、1R、1S、1U、L1-01、L1-02、L1-06 五行目录与 A2 退出与选中态、L1-07、08、09（含佯退）退出样本、特殊状态、暂避接线、拖动长提示及换局、合流挑战、后续发牌、甄选读回、选中态与赠物、科技重选、有声、已有档与窗口切换 | 待检查与补验 |
| 10 | [QA-Earth-Facts](QA-Earth-Facts.md) | 1E、1F、1P、1S、L1-02 明细与继续、跨局提示与选牌遮挡待核、战后反馈遮挡，1E 合流时补核右侧首次发现 | #1499 已交，待复测 |
| 11 | [QA-Earth-Convert](QA-Earth-Convert.md) | 1J 甄选、短池、商店锁定与发掘后续，1N 旧确认、件数和限次提示，1S 改信文案与补选 | 1N [#1553](https://github.com/oZlUche/packsoudc/pull/1553) 待复测，其余待补验 |
| 12 | [QA-Faithless-Choice](QA-Faithless-Choice.md) | 1T 足额扣次、选牌与付款可达性、佯退字形、L2-03 [#1562](https://github.com/oZlUche/packsoudc/pull/1562) 自伤命中归属待修订（含 L1-09 复用范围），同刻反击与伤害样本待核 | [#1530](https://github.com/oZlUche/packsoudc/pull/1530) 待复测，选牌待核，L1-04 [#1545](https://github.com/oZlUche/packsoudc/pull/1545) 已交第二轮，待核实际扣款、旧确认及退出日志 |
| 13 | [QA-Faithless-Scout](QA-Faithless-Scout.md) | 1V 探头首次掉血、L2-03 同趟估时断言与两处选中态，含 L1-06 接入、L1-07 全挡账目、空格提示及牌面图标、L1-08 暗记显示、抢先边界与测试警告，含抢先、借明和狩猎选中样式、L1-09 选牌图标、起点提示及佯退同名选件 | [#1552](https://github.com/oZlUche/packsoudc/pull/1552) 及 [#1560](https://github.com/oZlUche/packsoudc/pull/1560) 同趟估时、[#1558](https://github.com/oZlUche/packsoudc/pull/1558) 选中态交检验线。[#1579](https://github.com/oZlUche/packsoudc/pull/1579) 藏身、[#1583](https://github.com/oZlUche/packsoudc/pull/1583) 暗记、[#1586](https://github.com/oZlUche/packsoudc/pull/1586) 借明、[#1587](https://github.com/oZlUche/packsoudc/pull/1587) 分标待复测。[#1592](https://github.com/oZlUche/packsoudc/pull/1592) 牌面、[#1594](https://github.com/oZlUche/packsoudc/pull/1594) 同名选件分支定向通过，合流和随机目标待核 |
| 14 | [QA-Hunt-Split](QA-Hunt-Split.md) | 狩猎空甲战记、攻速说明、实扣、确认、战斗提示与分标到档计数 | [#1536](https://github.com/oZlUche/packsoudc/pull/1536) 空甲、[#1542](https://github.com/oZlUche/packsoudc/pull/1542) 演练、[#1544](https://github.com/oZlUche/packsoudc/pull/1544) 实战待复核，L1-06 出发拦截提示、连续分标、跨局与写失败待核，不挡开发 |
| 15 | [QA-Sun-Run](QA-Sun-Run.md) | 借明同名装备辨认与预览隔离 | [#1555](https://github.com/oZlUche/packsoudc/pull/1555) 借明句已交，[#1549](https://github.com/oZlUche/packsoudc/pull/1549) 只读补测已交，普通战记与统计已补，按需加宽，待复测 |
| 16 | [QA-Brute-Delay](../修复线三/QA-Brute-Delay.md) · 修复线三已领 | 蛮神压怒时长显示、选中态、额外层与实际收益 | [#1571](https://github.com/oZlUche/packsoudc/pull/1571) 待复测，39cb66031 时长改动待核，补溢出伤害与归属，其他开发继续 |
| 17 | [QA-Nature-Graft](QA-Nature-Graft.md) | 接枝持续回复起点、完全免疫保留新生与演练选中态 | [#1568](https://github.com/oZlUche/packsoudc/pull/1568) 回复、[#1574](https://github.com/oZlUche/packsoudc/pull/1574) 免疫与选中态、[#1572](https://github.com/oZlUche/packsoudc/pull/1572) 截字待分项核验 |
| 18 | [QA-Skill-Yield](QA-Skill-Yield.md) | 技巧让手演练选中签对比度与退出样本 | [#1577](https://github.com/oZlUche/packsoudc/pull/1577) 选中态与焦点待复测，退出样本另核 |
| 19 | [QA-Star-Reroll](QA-Star-Reroll.md) | 共用改点旧敌人字段、演练调试警告及第 6 步重放格式错误、键盘焦点 | [#1582](https://github.com/oZlUche/packsoudc/pull/1582) 改点分项通过，[#1588](https://github.com/oZlUche/packsoudc/pull/1588) 重放矛盾后缀漏判退回，焦点待核 |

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
