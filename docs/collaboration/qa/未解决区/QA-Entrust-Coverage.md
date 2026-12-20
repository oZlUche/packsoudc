# QA-Entrust-Coverage · 来源断言与共用托付覆盖

> **用户通知 · Claude 全部修复线即刻暂停，等待用户明确恢复。**
> 暂停接单、派修、在做修复、返修、修复测试、交件及修复合并。请保存当前进度，保留原认领、分支和 PR，在原协作记录或 PR 回复线号与暂停位置。未认领项不要接取，其他线不要代接。
> 本通知优先于下方全部修复安排，包括 MOD-502（最低优先级，暂不派发）、487、490/492、364、459 和 434。常规玩法巡查及风险报告继续，正常开发任务不受影响。
>
> **存档类问题处理优先级最低。** 读写、续玩、备份、恢复、迁移和存档对账问题排在其他问题之后。保留原归属、复现证据和验收要求。 对既有与新增问题均适用，修复线恢复后仍按此顺序处理。

[结晶消耗与再败](../../../reports/testing/2026-12-15-qa-entrust-stack.md)两路通过。65d63a944 验证整堆取出后消耗部分，尚未确认手动拆堆入口，保留原补验。托付格混合堆叠另见 [QA-Entrust-Stack](QA-Entrust-Stack.md)。

#1503 的双槽交替加载与原请求边界已通过，见[独立复测](../../../reports/testing/2026-12-15-qa-held-recheck.md)。未覆盖跨章、真实拆堆及完整回归。

[4B 单件托付及放弃计划后再败对照通过](../../../reports/testing/2026-12-15-qa-held-view.md)。真实拆堆与跨章仍待验。

P06-1 [#1394 简报](https://github.com/oZlUche/packsoudc/blob/cdf7e8a84/docs/collaboration/推进/2026-12-15-claude-1-P06-1-entrust.md) · [验证方式](../../推进/验证方式.md)。这是工具与覆盖交接，正常开发继续。

1. Claude 自测 `78a9468ad` 全量 60028 项有 1 项失败，退出 1。[cdf7e8a84](https://github.com/oZlUche/packsoudc/commit/cdf7e8a84) 将 `tests/inventory/test_fusion_reform_c.gd` 的 `run_no_random_source` 总数从 30 改为 31，报告仅复跑该项。固定总数会误报正常新增，也识别不了等量错换。请修复线对照独立的来源约定、配方和特殊物品清单与实际 ID 集合，报告双向差集。保留全定义遍历、生成池排除、图鉴可见、非法引用扫描，不能仅删总数或用同一标签生成两侧预期。覆盖等量错换、漏标和错误入池负例。试验版与正式来源按[设计答复](../../推进/acceptance.md#p06-followup)分别核对。
2. 请排查 Codex 对照扩容档、旧锁定档接远程、跨章余次、仓满待领重启只领取一次。既有用例能覆盖的引用实际版本和结果即可。跨档旧确认及试验包变现沿用 [Session](../已复测/QA-Entrust-Session.md) 与 [Gift](../已复测/QA-Entrust-Gift.md)，不重开。
3. 并入最终候选时记录 Godot 4.7.1 全量实际 SHA、命中、退出码和剩余缺口。单项重跑不能替代全量结论。

## 2026-12-15 · 检验线补验

[78a9468ad 实档记录](../../../reports/testing/2026-12-15-qa-overflow.md)已覆盖 3×3、4×4 旧整箱锁定转远程、双重读及仓满战败跨进程收取。成功撤离双满丢失转 [Overflow](../已复测/QA-Entrust-Overflow.md)。同一远征跨章仍未确认，来源集合和最终候选全量继续待补。

[2cd706e4e 复测](../../../reports/testing/2026-12-15-qa-entrust-fix.md)已核对来源差集、负例、旧档和容量回退。跨章、最终合流全量仍待补。

**P06-2、3 增量**　合流时核对 `5b83712af` 增包后的独有与随机来源集合，保留已验差集方法。另核对 [e123155b5 的 run_rules](https://github.com/oZlUche/packsoudc/blob/e123155b5/tests/run/test_p06_lost_pack.gd#L40-L50) 直接断言生产配置为 3 的问题。按独立配置核对实读次数，保留固定三次样本，增加改配置后实际记录和窗口一致的对照。补永久词条、附魔、拆堆及跨进程重启，区分地面与棋盘样本。只补缺口，最终候选再核全量。

## 2026-12-15 · 4B 合流新增证据

[#1466 交接测试](https://github.com/oZlUche/packsoudc/blob/1cb79155c/tests/run/test_p06_parcel_join.gd) · [主线复跑](../../../reports/testing/2026-12-15-parcel-join-and-pair.md)。`1cb79155c` 的 run_route_branch 用 transfer_auto 将一整件移至地面。请在原拆堆补验中从多件堆只取一部分入背包，再分托付和未托付两路，存退续局回原点、再败，按来源核对容器余量、背包、托付和新包，未取物不得再生。槽位负例目前改请求字段，补真实切槽后提交原请求，双档都不变。

run_route_search 生成 before 后没有执行取消就再次取值，不能证明取消安全。界面 frame_ask 的确点击取消，但只比局外快照并检查仍能开。请修复线程把局内外对照放到实际按钮前后，保留两种开包与搜索顺序和原中英检查。确认误扣或错误写盘能被检出后再移除空断言。仅影响对应验证。

**12 月 16 日 · 合流待验**　[#1516 混堆](../已复测/QA-Entrust-Stack.md)单支及 #1503 临时组合定向通过。正式合流按差异复核，未补跨章、手动拆堆。

## 12 月 16 日 · 独立定向

[#1600](https://github.com/oZlUche/packsoudc/pull/1600) 35c2e0e55，215 项退出 0。部分取件双路线、真实切槽、实际取消四份快照通过。整摞留在容器，手动拆摞无入口。跨章和最终合流待验。[输入、命令及范围](../../../reports/testing/2026-12-16-qa-4b-feint.md)。

<a id="mod01-exit"></a>
### MOD-01 · 12 月 17 日 · 保护套件退出残留待核

[#1785](https://github.com/oZlUche/packsoudc/pull/1785) · `collab/mod-01-protection-r1` · `aae1058ed159c0ea0732a1e6068a48a16125a974`。[独立核验与命令](../../../reports/testing/2026-12-17-p07-waymark.md) · [两组日志](../../../reports/testing/evidence/2026-12-17-p07-waymark/protection.txt)。

Godot 4.7.1 无头筛选 test_mod01 和 test_p06 test_settings 分别通过 125、843 项，退出 0。退出时分别残留对象 75857、153816 和资源 4201、6177，后者另有分配器及 RID 错误。仅影响退出清理结论，不能据此推定正式游戏泄漏或某一开关导致。请检验线对照 ea5163fb6 与同组旧用例，区分既有基线、测试收尾和真实运行残留。期望释放临时局及资源，保留写失败和重复提交负例与原断言。若已有同因记录并回原项。

<a id="run-modules-exit"></a>
### 12 月 17 日 · 追加 main 模块与托付测试退出对照

[主线报告与命令](../../../reports/testing/2026-12-17-mod02-panel-check.md) · [图形输出](../../../reports/testing/evidence/2026-12-17-mod02-panel-check/results.txt)。[#1795](https://github.com/oZlUche/packsoudc/pull/1795) 后 main `df2d6ca138275d45968c9062003f9a6664679746`，Godot 4.7.1 图形合跑 test_run_modules 和 test_module_settings，含托付暂停与归属。307 项通过，退出 0。退出阶段 ObjectDB 33121、资源 5525，另有纹理、RenderingServer、RID 和分配器日志。此前 [#1794 无头记录](../../../reports/testing/2026-12-17-module-follow.md)也报退出残留。

仅补充共用模块套件的对照入口，不与 MOD-01 的不同筛选直接比较数量，不推定同因。请检验线在核退出清理时区分测试收尾与持续增长，保留原检查并核实能否释放临时局及图形资源。仅清理结论待核，不阻塞功能接线。

<a id="qa-1799"></a>
### 12 月 17 日 · 保护、模块与面板退出独立对照

[复现命令、原断言与日志](../../../reports/testing/2026-12-17-qa-module-input.md)。沿本单跟进测试收尾，修复分支与 PR 待回填，尚未通过清理验收。

- [#1785](https://github.com/oZlUche/packsoudc/pull/1785) fc04b16e4 单独观察 test_mod01_protection.gd，第 30、86、244 行创建或读回的临时局每轮仍有 44 个弱引用有效。每轮结束显式释放后对象三轮稳定 2544，114 项原断言通过。宽筛选另含旧包裹测试，不能合计归因。
- main 7ec8fab9c 与 df2d6ca13 游戏及测试相同。test_run_modules.gd 观察到每轮 9 个临时局仍存活，清理后该文件图形单跑三轮稳定 2615。test_module_settings 单跑仍有纹理与资源退出错误。建议分别核临时局所有权、面板关闭和资源释放，保留写失败、重复结算及原图形验证。仅测试环境定位，未验证正式长局。

补充[候选模块退出日志](../../../reports/testing/2026-12-17-mod-camp-map-progress.md)。MOD-03 ef8196881 四套件、MOD-06 3510e8195 套件及两次制表、MOD-09 105653463 原版和 df2d6ca13 最小移植均在退出时报资源占用，断言和进程正常。请沿本单区分测试收尾与真实局影响，预期保留原断言且退出释放，未证实同因或长局增长。仅释放结论待核，不重派。

补充 [MOD-12 定向日志](../../../reports/testing/2026-12-17-mod12-encounter-camp.md)。L1-22 上 6f7a010e6 的 test_mod_12 单套 80 项退出 0，结束时仍报 43129 个对象与 4829 份资源。L1-19 借包对照未见该提示。只记录前者退出清理待核，预期保留原断言并释放该套临时对象。版本与套件不同，不推定同因，不并入 fix-05 的 main 或 MOD-01 修复范围。

<a id="qa-1807"></a>
### 12 月 17 日 · 四组候选的测试收尾证据

[两轮弱引用观察、清理对照和未覆盖范围](../../../reports/testing/2026-12-17-qa-window-modules.md)。均为测试副本定位，原分支尚未修复。保留失败分支和所有断言，在各自测试用完后释放其持有的临时局，不在玩法中统一清空。

- MOD-03 #1793 b3ff89499、MOD-09 #1800 970720c8b 两轮观察均增长，清理后分别稳定在 2574、2470。MOD-12 #1802 489ee7e8a 仅释放首批 12 个引用仍增长，补上第 115、203 行对照局和 254 行旧档读回后稳定在 2610。MOD-12 单独处理。
- fix-05 已按同一任务分目标登记 main `fix/QA-Entrust-Coverage-main-exit-r1`（e6872f730）和 MOD-01 `fix/QA-Entrust-Coverage-mod01-exit-r1`（bc4aa57b5）。当前仅认领，PR 和独立复测待补。以上候选的观察不扩大这两条分支的写入范围，不重复派单。
- MOD-06 #1790 b858c92e9 仅处理矩阵和显式创建的临时局后仍有增长。补上 test_mod_06_policy.gd:164 内联创建的局，合跑两轮均 2469 个对象，1188 项通过，无退出错误。建议保留第 164 行原断言并在用完后释放。制表路径未复测。

<a id="exit-1812"></a>
### 12 月 17 日 · fix-05 交件与验证范围

[MOD-01 #1811](https://github.com/oZlUche/packsoudc/pull/1811) 头 3db649255da6bd819eae27287256dba926cd1f80、[main #1812](https://github.com/oZlUche/packsoudc/pull/1812) 头 719d2f7d742711ab558dda81673776d4022089b2 均待检验线独立复测。沿 #qa-1799 对照原断言、提前返回、每轮临时局及面板释放。宽筛选含旧包裹，逐文件归因。其他候选沿 #qa-1807 独立证据，不按单轮数量豁免。

答复 #1812 的范围选择：本轮只收测试自己持有的局和界面。保留退出原日志，不新增通用白名单，不改正式缓存或共用运行器。对同版本进地图与不进地图用例，分列多轮增量、关闭后仍存活的实例及仅进程退出出现的资源提示。只在独立对照确认与基线相同、无逐轮增长、无本单遗留时，允许单列既有退出问题，不能写清零。若仍增长或本次新增，保留对应范围待修。

[开发全量日志](https://github.com/oZlUche/packsoudc/blob/719d2f7d742711ab558dda81673776d4022089b2/docs/reports/testing/evidence/2026-12-17-qa-entrust-main-exit/full.txt) 另报 6 项失败（「餐」四字集、行动点、add_theme_ 82 > 75）及 13 条警告。[fix-05 已单独认领](https://github.com/oZlUche/packsoudc/blob/fc45a8604e2f7623cef6361cfd130c482cf34886/docs/collaboration/qa/工作中/fix-05/main-full-red-r1.md)，由检验线按同基线核差集，不重复派修。保留现有检查与阈值，预期原检查通过且无新增警告。影响全量结论，不扩大两份临时局修复范围。

[fix-05 #1816](https://github.com/oZlUche/packsoudc/pull/1816) 已交件，代码 542e0f3ce，头 e758f1ed555da244489a33ffd6aacc4bb323dd69。[简报](https://github.com/oZlUche/packsoudc/blob/e758f1ed555da244489a33ffd6aacc4bb323dd69/docs/collaboration/推进/2026-12-17-claude-main-full-red.md) 自测 60698 项、441 套件、退出 0。检验线请核原六项及 13 条警告差集、四字体与保存反馈标签两种颜色和布局、field_kit 与 #1364 重合范围。独立复测未出，暂不合并或关闭相关 PR。退出日志沿本页上节，不并入字集修复。

[MOD-03 A2 #1793](https://github.com/oZlUche/packsoudc/pull/1793) 补充 [03a91e9b2 两套新入口的日志](../../../reports/testing/evidence/2026-12-17-soup-soil-workshop/results.txt)。核心 test_mod03_bag_plan 54 项，退出时 ObjectDB 38454、资源 3902。图形 test_mod03_bag_plan_ui 31 项，退出时 ObjectDB 10806、资源 5200、纹理 RID 4。两次退出 0。请沿 #qa-1807 对照这两套自己的临时局与窗口，预期原断言和焦点保留、结束可释放。单轮不判持续增长，未证实实局泄漏。仅影响退出清理结论。

<a id="exit-1817"></a>
### 12 月 17 日 · 三份 fix-05 候选与 MOD-03 A2 复测

[独立报告、日志及复现脚本](../../../reports/testing/2026-12-17-qa-exit-garden.md)。以下只交主线核对应范围，未合并候选。

- [#1811](https://github.com/oZlUche/packsoudc/pull/1811) 3db649255 单文件三轮 114 项，轮末均 2544，退出干净，MOD-01 收尾通过。旧包裹单跑仍报残留，单列。
- [#1812](https://github.com/oZlUche/packsoudc/pull/1812) 719d2f7d7 运行模块单测三轮 786 项稳定，合跑 921 项通过。仅进地图不打开设置也保留一个局，跨轮未叠加，设置及面板关闭后均释放。通过本次消除临时局累积的范围，地图末局及图形退出仍跟踪。进入地图失败的提前返回未触发，建议与正常路径共用收尾。
- [#1816](https://github.com/oZlUche/packsoudc/pull/1816) e758f1ed5 六项失败、内容两项、静态警告及保存反馈定向通过。与 #1364 的 field_kit 文件一致，变更日志另核。全量仅修复方自测。
- [MOD-03 A2 #1793](https://github.com/oZlUche/packsoudc/pull/1793) 03a91e9b2，头 a44ff06c2。两套独立复现逐轮增长，核心跟踪 18 个局，释放后仍增长，界面四个引用中每轮仅局存活。保留原单待修，核重试出发和战斗结束后仍持局的引用，保留焦点、存读和原断言。未归因为正式实局问题。

<a id="merge-1818"></a>
### 12 月 17 日 · 主线合并回读

依据 [#1818](https://github.com/oZlUche/packsoudc/pull/1818) 的[独立结论](#exit-1817)和[分项报告及日志](../../../reports/testing/2026-12-17-qa-exit-garden.md)，按原目标分别合并。三单代码提交到验收头之间均只有记录、简报和证据。逐单绑定下表验收头，GitHub 均已回读为 merged。未合并开发功能。

| 修复 | 代码提交 | 验收与合并所用头 | 原目标 | 合并提交 |
|---|---|---|---|---|
| [#1811](https://github.com/oZlUche/packsoudc/pull/1811) | `3bfbfb146dbad878f17f17d24be67cada3f44878` | `3db649255da6bd819eae27287256dba926cd1f80` | `collab/mod-01-protection-r1` | [`5c7f9f1c7d9958e987b2480f031fa11a6840867e`](https://github.com/oZlUche/packsoudc/commit/5c7f9f1c7d9958e987b2480f031fa11a6840867e) |
| [#1812](https://github.com/oZlUche/packsoudc/pull/1812) | `6f85fdbf9e8575ab11dabba451d7c484591e9964` | `719d2f7d742711ab558dda81673776d4022089b2` | `main` | [`2a0f047543b14878341b7ad56a2e2d7031b6325c`](https://github.com/oZlUche/packsoudc/commit/2a0f047543b14878341b7ad56a2e2d7031b6325c) |
| [#1816](https://github.com/oZlUche/packsoudc/pull/1816) | `542e0f3ce2ec7bb5851341be4ea1761522eb7a5a` | `e758f1ed555da244489a33ffd6aacc4bb323dd69` | `main` | [`041b5b4ebeadb85a694b2e329a0a182cca5bc999`](https://github.com/oZlUche/packsoudc/commit/041b5b4ebeadb85a694b2e329a0a182cca5bc999) |

- [#1811](https://github.com/oZlUche/packsoudc/pull/1811) 只收 MOD-01 单套临时局释放，合并树与验收头一致。旧包裹单测退出残留另核。
- [#1812](https://github.com/oZlUche/packsoudc/pull/1812) 只收模块测试临时局逐轮累积问题。对比验收头，合并结果另含文档及 [#1808](https://github.com/oZlUche/packsoudc/pull/1808) 独立送键测试辅助、样例和回放。地图末局、图形退出与进入地图失败的提前返回仍按原单跟踪。
- [#1816](https://github.com/oZlUche/packsoudc/pull/1816) 收原六项失败、内容检查、静态警告与设置反馈。对比验收头，合并结果另含文档和 [#1812](https://github.com/oZlUche/packsoudc/pull/1812) 的两个测试文件。60698 项全量仍属开发自测，未据此放行阶段。[#1364](https://github.com/oZlUche/packsoudc/pull/1364) 头 70cd3714b 的六个 field_kit 文件逐一比对一致，另含 docs/changelog.md 的 v11.81 记录，保留旧 PR，不重复合入工具改动。

MOD-03 A2 的增长、其他候选清理和原有跨章等范围沿本单继续。上述三项无需重复领修。

<a id="manifest-exit"></a>
## 12 月 17 日 · MOD-04 A1 退出样本

主线补证 [#1804](https://github.com/oZlUche/packsoudc/pull/1804) `b6a97f94b95fa13cc1e538dcfc250a8d73bdcf77`，目标 `collab/mod-04-switches-r1`。[独立命令与日志摘录](../../../reports/testing/2026-12-17-manifest-workshop.md#manifest)。两套件 35 项全过，退出 0，仍报 13038 个 ObjectDB 实例与 4828 份资源。混合清单工具退出 0，报 10087 / 4827。图形面板单跑未见此行。请检验线在已有模块退出对照下区分末局残留和多轮增长，预期测试与导出结束释放所建局及资源，不靠关闭日志。未据此判定实局泄漏或归因于面板。只留清理项，不阻塞 A2。

<a id="qa-1821"></a>

## 12 月 17 日 · MOD-04 A1/A2 退出清理与存读

[#1804](https://github.com/oZlUche/packsoudc/pull/1804) A1 `b6a97f94b` 清单和导出工具三轮对象增长，释放 RunState 后明显收敛。A2 `8c55ae941` 125 项及扩展 53 项通过，托付 UID 和未知兄弟键保留。续玩和全关撤离测试退出残留，补释放后均干净。交原线补测试和工具清理，待主线确认清除范围、回放版本策略。[复现与对照](../../../reports/testing/2026-12-17-qa-taste-manifest.md)。

<a id="role-48"></a>
## 12 月 17 日 · 模块用例补证

[主线命令、版本与结果](../../../reports/testing/2026-12-17-role-switches.md)。沿本单交检验与修复线，04 的已知清理不重复开单。

- [MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) 候选 collab/mod-07-run-r1，1ba9257d4。[run_food_roast](https://github.com/oZlUche/packsoudc/blob/1ba9257d4fe9b4ef04ad53a4536393b616ea6c46/tests/run/test_mod_07_run.gd#L177-L183) 以同一表达式对照自身，第二组放置未核返回，182 行报 uid 3 已在本容器中。仅留关烤制不改生食的证据缺口。请核两边成功放入且实例与查询一致，以独立预期对照可吃和不可吃样本，验证实际消耗与拒绝不变，保留单烤与全烤断言。未确认游戏故障。
- [MOD-15 #1824](https://github.com/oZlUche/packsoudc/pull/1824) 候选 collab/mod-15-wealth-views-r1，b0fa88021 与 L1-14 77c255f0d 同目录探针，各退出 0 仍分别残留 51710 / 4374 和 14882 / 4368 个实例 / 资源。请对照两版临时局的释放、重复运行趋势及退出日志，不改结算与支付。仅保留测试清理，未认定实局泄漏。

<a id="qa-1833"></a>

## 12 月 17 日 · 07 与 15 独立补证

[探针、复现步骤和退出日志](../../../reports/testing/2026-12-17-qa-roast-wealth.md)。沿原单补测试证据，未确认玩法故障。

- [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `2bd06c5dc` 已去自比。第二局创建后回第一局放 UID 3 失败，查到旧件。独立分局实测 21 种生肉、蜜瓜、短剑正确。原套件仍须验证放置、身份、可吃与拒绝后的状态。地图与营地 78 项通过，补释放后退出残留消失。
- [#1824](https://github.com/oZlUche/packsoudc/pull/1824) `b0fa88021` 及 L1-14 `77c255f0d0` 三轮分别每轮 9、2 个临时局仍活。释放后对象数稳定，断言不减。请连同 L1-14 探针补清理并纠正交接完整 SHA。两项待原测试更新再验，不改支付或进食规则。

<a id="marcus-49"></a>
### 12 月 17 日 · MOD-17 两版退出清理

[原候选 #1827](https://github.com/oZlUche/packsoudc/pull/1827) `collab/mod-17-marcus-rules-r1`，代码 d70319b1c，头 bb0e1c237。主线按[复现步骤及退出证据](../../../reports/testing/2026-12-17-marcus-return-gear.md)分别跑 L1-20 本体与 L1-21 4f1d4568b 加同一模块和交件探针。66、24 断言通过，退出码均 0。退出分别遗留 67962 / 11255 个 ObjectDB 实例及 4375 / 5539 个资源，后者另有 PagedAllocator 和 RID 报错。请检验线分别对比原基线与装入模块后的创建、销毁和重复运行，区分宿主、探针与适配层，核清退出日志并保留玩法断言。仅影响两版退出清理结论，未判定玩法失败，不阻塞后续独立卡。

<a id="loan-settle-map"></a>
### 12 月 17 日 · 07 整趟对照及 07、10、16 退出

[定向复现与各版 SHA](../../../reports/testing/2026-12-17-loan-settle-map.md)。接续本单 [07 旧证据](#qa-1833)，三版分别处理，不归因到实局泄漏。

- [MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) [486daccb7](https://github.com/oZlUche/packsoudc/commit/486daccb74264926758bf21404d990c19a02b658)。地图与营地 93 项通过，进程退出 0 仍有 36585 个实例、3891 个资源。开发 A2 报告未完成整趟对照。请检验线安排同种子同角色、同初始库存和路线，跑备餐取消、出发、走图存退、搜取、战斗、撤离与读回。先取不触发禁用内容的路线逐点比库存、行动数与余额，再走含替换事件路线，列原节点与替代节点、各次出入账和步数，只允许规则可解释的差额。无法同路时拆共同前后段，不能强求总数相同或跳过对照。另核关备餐后旧面板、直调改锅与存取、改名、删菜单无写入。GameFlow 已有 canteen_open → facility_open 判断，不凭缺少逐个显式判断认定玩法故障。
- [MOD-10 #1838](https://github.com/oZlUche/packsoudc/pull/1838) [7fa1b48f4](https://github.com/oZlUche/packsoudc/commit/7fa1b48f4afd399122b063f77fe784b33112dc8d)。114 项通过，退出 0 仍有 42963 个实例、3812 个资源。重复吸收拒绝是预期负例，单独保留。
- [MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) [decb4979d](https://github.com/oZlUche/packsoudc/commit/decb4979ded6c1488ebca4568c7e1439e46bde19)。107 项通过，退出 0 仍有 11266 个实例、5541 个资源及分配器、RID 错误。
- 请按原单对比各自基线、临时局和窗口释放前后重复运行，保留覆盖及预期负例。仅影响测试退出和上述未覆盖路线的通过结论，不阻塞独立开发。

<a id="qa-1839"></a>

## 12 月 17 日 · MOD-07 旧面板写档 P2，整趟与退出复核

[检验报告、命令与证据](../../../reports/testing/2026-12-17-qa-canteen-route.md)。沿本单追踪，无新增编号。修复分支与 PR 待登记，原候选不作修复通过。

- [MOD-07 #1825](https://github.com/oZlUche/packsoudc/pull/1825) `486daccb7`。开食堂放黑豆入锅、熊掌入食材仓，保存配方，挂着旧面板关 camp.canteen_cook，确认 canteen_open() 已为 false。预期拒绝改锅且不写盘。实际仍能拖黑豆回食材仓，存档重读锅 0、仓 2。旧面板和直调菜单存取、改名、删除均已拒绝。请原线在拖放提交点再验，拒绝时保持原件和文件，补关前抓取、关后放下与重新开启对照。仅复现于主动保留旧面板的开发切换场景，未证实普通菜单可达。
- **待主线裁定** 同条件单独点烤肉，熊掌变成主仓 roast_meat_2 并写档。是否随备餐关闭？若独立请注明归属，若从属请一并拦截。两次图形复现均退出 1，四条失败中两条属于此待定预期。
- 同版种子 4、布鲁图斯两路线各开关商店一遍，搜取存退、战斗、付费撤离读回 68 项通过。只覆盖取消拖动后不吃出发，完整开局界面取消确认仍未验。生食旧测缺口继续跟踪。
- 07 地图营地、10 `7fa1b48f4` 含选种子临时局、17 `9bdfaa80c` L1-20 补释放后两轮稳定且干净退出。仅临时副本对照。16 `decb4979d` 和 17 L1-21 `4f1d4568b` 仅创建释放场景也有同类退出错误，仍需拆解剩余差额。保留重复吸收负例，不屏蔽日志。

<a id="mod10-a2"></a>

## 12 月 17 日 · 旧面板归属已定，补记 MOD-10 A2

接[原复现](#qa-1839)和[主线裁决](../../推进/acceptance.md#mod10-a2)。原单继续，不新增修复编号。

- P2 旧食堂面板。营地烤肉属于 `camp.canteen_cook`，两次图形对照中待定的烤肉失败均计入。请原修复线在提交点重查有效值，覆盖锅与仓双向拖放、卖出、转存和 `CanteenPanel.roast → Roast.roast_pantry` 等食材转换入口。关前拿起、关后释放或直接调用都须拒绝，原物归位，钱、锅、仓与磁盘不变。重开后只执行一次。仅关出发用餐或局内烤制时，营地备餐仍可用。检验线核 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) 486daccb7 和继承版 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) a2cd95658，后者尚未独立复现旧面板。保留原生食及开局取消缺口。
- [A2 证据和命令](../../../reports/testing/2026-12-17-mod10-a2.md)。a2cd95658 定向退出 0，仍报 69422 个实例与 3826 个资源残留。按相同筛选、原版与临时释放对照追踪。勿以不同套件合计数断言新增泄漏。
- 该版 `core/meta/mod_05/mod05_camp_rules.gd` 的 ACTIONS 把 commission.arrive 列为 OFF_SKIP，after_run 会报跳过。MOD-10 必需表与 GameFlow 实际到来路径保留首次到来和初始声望。请修复线对齐规则诊断及测试，避免再执行一次到来。核正式局、非正式局、关闭后重开与重复吸收，确认无重复声望或可选写入。现有证据为规则表不一致，未证明玩家丢失权益。
- 检验线按[四列矩阵](https://github.com/oZlUche/packsoudc/blob/a2cd95658dbcfda09e19503becd7d5f1b4ab66e7/docs/collaboration/推进/工作中/claude-1/MOD-10-evidence/a2_matrix.md)补差。核同种子真实搜索投放和新词条、独行四组合与提示、套装、预览和试算图形入口、图鉴成就、苗圃推进、祭品来源。用同名不同 UID 核编译前后原件、实战和跳过、回放、两次读回与重复结算。若该版有弹药或充能写回，核消耗仅落正确原件一次，无此机制则列不适用。锁位随 MOD-13 对照，未通过范围单列。

<a id="practice-loan"></a>

## 12 月 17 日 · 借包版本变化及演练实窗范围

- [MOD-16 #1837](https://github.com/oZlUche/packsoudc/pull/1837) [3ab206576](https://github.com/oZlUche/packsoudc/commit/3ab206576bd61a35e1ccd7896b9ccff7f0d5c210) 仅调整 cfg 旧配置取值及简报。[定向记录与原始退出信息](../../../reports/testing/2026-12-17-practice-loan.md)。107 项通过，退出 0，11259 个实例、5542 个资源，分配器及 RID 报错。接续 [#1840 对照](#qa-1839)，按同一筛选比较场景创建、释放与重复开关。只补新版差异，未确认由本次修改导致。保留原断言，不以退出码单独判清理通过。
- [MOD-18 #1843](https://github.com/oZlUche/packsoudc/pull/1843) `f8f1d554f` 仅目录和替身路由通过。接线版到达后核单项缺席与另一项可开、协防和军功牌默认样本、返回焦点、恢复不自动重开、连续两轮双语窄窗键鼠。当前无实窗故障结论。

<a id="qa-1848"></a>

## 12 月 17 日 · 旧面板复测与 MOD-10 试摆 P2

[定向报告、脚本、窗口文字与日志](../../../reports/testing/2026-12-17-qa-canteen-trial.md)。沿本单分项处理。

- fix-04 `fix/QA-Entrust-Coverage-MOD07-Canteen-r1` [#1846](https://github.com/oZlUche/packsoudc/pull/1846) 代码 `92acfc34f`、头 `76f605209`。原复现、修复套件与反向补验 60 + 50 项通过。关停时双向拖放、面板烤肉、卖出、外部暂存均未产生错误归属或写盘。待合回 #1825。继承版 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `a2cd95658` 同一原探针仍有 4 条失败，需同步后补验，不重复派修。
- **P2 试摆格挡未跟独行、词条效果开关**。#1838 同头，种子 5，孤王行囊只放带词条反击小盾，展开试摆详情。两项全开、仅独行、仅词条、全关，普通预览与战斗编译各为 11、8、7、4，试摆均 11。无头和自动图形各 3/16 失败，影响玩家试摆判断，未见战斗编译多加。建议 LayoutTrial.measure 带入本局 mod08 快照，不改原物。修复分支及 PR 待登记，复验四组合、移动、撤销及取消。
- 同版搜索两包与新词条、同名晶石实战及两次读回已补。MOD-10 临时释放后仍有 632 资源，MOD-16 `3ab206576` 双轮退出仍有 5552 资源。保留未覆盖组合及退出跟踪。MOD-05 到来诊断已见 fix-05 认领 `8588eda60`，待可测代码。

<a id="formation-star-scout"></a>

## 12 月 17 日 · 食堂合回与侦察配置差异

- **MOD-07 已合回。** 接[检验线原结论](#qa-1848)和[图形证据](../../../reports/testing/2026-12-17-qa-canteen-trial.md)。[#1846](https://github.com/oZlUche/packsoudc/pull/1846) 代码 `92acfc34ffbb2508ff81f0cd354ea4162814b356`，到头 `76f6052090d4792df745cedfd64c3700cdf08ea4` 仅认领、简报和日志。原探针与修复套件 60 项、反向补验 50 项退出均 0。已绑定该头合回 `collab/mod-07-run-r1`（[#1825](https://github.com/oZlUche/packsoudc/pull/1825) 原头 486daccb7），[合并 c1a17b51e241e810627debeaeb3d0ee30341a60b](https://github.com/oZlUche/packsoudc/commit/c1a17b51e241e810627debeaeb3d0ee30341a60b)，已读回。仅此版通过。原单继续跟 #1838 继承版同步与补验、试摆格挡及原未覆盖项，不重复派修。
- **MOD-25 非布尔开关。** [#1852](https://github.com/oZlUche/packsoudc/pull/1852) 代码 [44c4fdaba](https://github.com/oZlUche/packsoudc/commit/44c4fdabafeb470ebe12d1b178dcd5406f988f04)，[实测与判据](../../../reports/testing/2026-12-17-formation-star-scout.md)。Mod25Config.from 报 invalid 却保留默认开，现有 test_mod_25_scout 还断言 opening.rush=1 时应继续开。影响开发配置失真，不能据通过数认定该项合格。请修复线把缺键与坏值分开，坏值仅停该项，保留原因、未知键及有效兄弟项。对三键逐个给整数、字符串、空值，核有效表、资格、实际效果、两轮读回与缺服务。原默认、显式开关及八组合保留。检验线独立复核，只暂停坏值路径。
- **到来诊断。** [#1854](https://github.com/oZlUche/packsoudc/pull/1854) 回 #1838，原候选 #1797 的同源记录 `e9806bede` 同意同改，均由 fix-05 在本单分版跟进。原版只对齐表与原有断言，不搬 MOD-10 依赖，不增加到来调用。分别核正式与非正式局、关委托、重复吸收及重开。同源不互认通过。

<a id="qa-1867"></a>

## 12 月 17 日 · 四份候选独立复测

[检验记录与日志](../../../reports/testing/2026-12-17-qa-trial-arrival-scout.md) · 下列原分工保持，均待合回各自目标后比对变更，不重复认领或整单归档。

- fix-06 [#1865](https://github.com/oZlUche/packsoudc/pull/1865) `e49c16fe2` → #1838。P2 试摆格挡定向通过，窗口与编译值均为 11、8、7、4。食堂另跟 #1838 继承同步。
- fix-05 [#1854](https://github.com/oZlUche/packsoudc/pull/1854) `45edcc34d` → #1838、[#1862](https://github.com/oZlUche/packsoudc/pull/1862) `4c2bba965` → #1797。到来诊断、重开与重复吸收分版通过。原版未接 MOD-10 开关。
- fix-04 [#1861](https://github.com/oZlUche/packsoudc/pull/1861) `0693154ca` → #1852。侦察坏值隔离通过。未知字段 JSON 数值保留，严格 Variant 类型比较未通过，见报告。

<a id="chaos-risk-soup-tray"></a>
## 12 月 17 日 · 三项合回、侦察补验与预查回看

[检验线分版复测](#qa-1867) · [叠加验证与回看复现](../../../reports/testing/2026-12-17-chaos-risk-soup-tray.md)。仅合回原开发候选。下列三项已核对送测头、目标和实际合并树，双线巡检不再重复合并。

| 修复 | 代码 → 送测头 | 目标 | 合并提交 |
|---|---|---|---|
| [#1854](https://github.com/oZlUche/packsoudc/pull/1854) | `c2e93318b` → `45edcc34d` | [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1` | [25de9520db86296a969cf6c7c6e02a231820c8f1](https://github.com/oZlUche/packsoudc/commit/25de9520db86296a969cf6c7c6e02a231820c8f1) |
| [#1862](https://github.com/oZlUche/packsoudc/pull/1862) | `c92de5752` → `4c2bba965` | [#1797](https://github.com/oZlUche/packsoudc/pull/1797) `collab/mod-05-camp-r1` | [cdf45afab27acacf718c587d548c31f55b5d5f6d](https://github.com/oZlUche/packsoudc/commit/cdf45afab27acacf718c587d548c31f55b5d5f6d) |
| [#1865](https://github.com/oZlUche/packsoudc/pull/1865) | `ba7612629` → `e49c16fe2` | [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1` | [c26bccbeba6293a0fb0361b7a7066acdd4849a8a](https://github.com/oZlUche/packsoudc/commit/c26bccbeba6293a0fb0361b7a7066acdd4849a8a) |

两份到来各自合回后与送测头无文件差异。试摆格挡叠加到 #1854 后的树为 `ffe9a973d`，457 项定向通过。#1838 继承食堂和退出清理继续单列。

- **侦察 [#1861](https://github.com/oZlUche/packsoudc/pull/1861) 保持开放。** 目标 [#1852](https://github.com/oZlUche/packsoudc/pull/1852)，头 `0693154ca`。坏值隔离已通过，自动审批因严格 Variant 比较仍失败拒绝合并。请检验线在原版明确未知字段的类型要求，复测整数、浮点及嵌套两轮读回。保留 mixed、mixed2 的失败与 mixed3 对照，核后续消费有无差异。若类型必须保留，退原修复线补修。若仅要求 JSON 数值语义，写明依据、影响和整单验收结论。未澄清前不重试。
- **预查 [#1864](https://github.com/oZlUche/packsoudc/pull/1864) 回看写入。** 头 `cdad97d32`，见 [MOD-22 裁定](../../推进/acceptance.md#action-appraiser-ledger)。请检验线按原单协调一条修复线，目标仅 `collab/mod-35-search-risk-r1`，独立修复 `Mod35Risk.check_look/check` 和对应测试。资格关时新查、写入式回看均拒，已有结果允许只读显示，不变更 record、acts、余次、风险与随机流。只关风险修正时正常预查不受限。另修测试第 46 行百分号格式，改掉旧用例把回看写入当成功的预期。核同件同槽、另一槽、换章、同名异件、两轮读回。检验线独立复测，不阻塞其他卡。

<a id="qa-1875"></a>
## 12 月 17 日 · 侦察返修与预查认领

接[主线移交](#chaos-risk-soup-tray)和[独立补验](../../../reports/testing/2026-12-17-qa-scout-look.md)。#1854、#1862 合并树分别与原送测头一致，#1865 合回后树为 `ffe9a973d`，与主线叠加验证一致。只结清各自分支这三项，不重跑，不放行整阶段。

- **P2 MOD-25 退 fix-04。** [#1861](https://github.com/oZlUche/packsoudc/pull/1861) `0693154ca` 坏值隔离通过，未知字段保真未通过。沿用 `fix/QA-Entrust-Coverage-MOD25-Bool-r1` 回 #1852 `74ddab5b2`，原线在原 PR 更新认领及交件。修复前两版均有大整数数值变化。按报告补顶层和嵌套整数、整值浮点、小数及旧档对照，保留原测试与失败证据。只改 MOD-25 局部快照读写及测试，若需变更公共存档约定先请主线裁定。
- **P2 MOD-35 唯一负责人 fix-05。** [认领 13e2b76b8](https://github.com/oZlUche/packsoudc/commit/13e2b76b829a908af5e1ee22c454ab272c12181a)，仅 `fix/QA-Entrust-Coverage-mod35-look-r1` 回 [#1864](https://github.com/oZlUche/packsoudc/pull/1864) `cdad97d32`。已认领，未见提测。沿用上节范围，补两轮读回后换章同槽，两种风险开关都要拒绝写入。原线开草稿 PR 并回填自测与 SHA，待独立复测。两项均不重复接取。

<a id="garden-fallback"></a>
## 12 月 17 日 · P2 MOD-45 缺席时仍需保留基础操作

[主线复现](../../../reports/testing/2026-12-17-garden-fallback.md) · [#1884](https://github.com/oZlUche/packsoudc/pull/1884) 交件头 `bc4a491798bc416cf6888f92debcf56d33e0dab1`。请检验线查重并协调一条修复线，独立修复 PR 仅回 `collab/mod-45-garden-meal-r1`。保留三线后续队列。修复仅限 core/run/mod_45/、本卡测试工具及交件证据，原采集和熬汤服务只读。

缺 MOD-36 时，Mod45Meal.fight 空汤和 eat 都回 mod45:mod36_absent。相同输入 Mod21Garden 能普通开战和生吃。现有 run_absent 把两次拒绝当通过。仅带汤预览和带汤提交应因缺席拒绝，不可悄悄改成普通开战。

- 用原采集接口接普通开战和生吃，保持既有资格与开关。缺席时不新增留籽，历史仍有效，不能删真牌、改原设置或让读回补记。按趟和确认号保留已成交结果，不因模块缺席或恢复重复开战。生吃同一 UID 仅消耗和发经验一次。
- 把普通开战与生吃改为正向断言，保留带汤拒绝且无写入的负例。请检验线用缺席、存在但关闭、存在且开启三组，分别核同号重发、两轮读回、旧籽、尝鲜关闭、已耗 UID、失败回滚。修前失败与修后通过逐项对应。交独立被测 SHA、退出码与范围，未验前不合回。

<a id="qa-1889"></a>
## 12 月 17 日 · 预查回看通过，采集跨版补证

[独立报告与复现探针](../../../reports/testing/2026-12-17-qa-look-garden.md)

- **P2 MOD-35 定向通过，待合回。** fix-05 [#1880](https://github.com/oZlUche/packsoudc/pull/1880) 代码 `d62bd8fae`，交件 `a030be76a`，目标 #1864 `cdad97d32`。原失败 12 项消失，119 项通过。只读回看、确认拒绝、换章、随机流及百分号格式均已核。待合回后对树，原单不整体归档。
- **P2 MOD-45 暂停接取，原指定 fix-06，以下仅留档。** 接[原移交](#garden-fallback)，从 [#1884](https://github.com/oZlUche/packsoudc/pull/1884) `bc4a491798bc416cf6888f92debcf56d33e0dab1` 开 `fix/QA-Entrust-Coverage-mod45-garden-r1`，仅回 `collab/mod-45-garden-meal-r1`。首提交只新增 `docs/collaboration/qa/工作中/fix-06/QA-Entrust-Coverage-mod45-garden-r1.md`，写线程、会话标识、UTC、基线、范围及交接点，推送回读后开草稿 PR。发现同范围已有持有人或基线变动，先回本单协调，不另开分支。fix-04 仍跟 #1861，fix-05 不重复接本项。
- 沿用上节文件范围和验收条件。补核已成交确认号在缺席期仍可回放、恢复后关闭的熬汤与留籽不能自行开启。建议在 MOD-45 的配置读写中保留缺席模块的原快照，区分已成交回放与新请求。三组和跨版探针均需回填修前后结果、代码与送测 SHA、退出码、失败、跳过及未覆盖项。交检验线独立复测。

<a id="choice-restore"></a>
## 12 月 17 日 · 回看合回与行动设置移交

- **MOD-35 本分项已合回。** [独立验收](#qa-1889) [#1890](https://github.com/oZlUche/packsoudc/pull/1890)，119 项通过。[#1880](https://github.com/oZlUche/packsoudc/pull/1880) 代码 `d62bd8fae` 至送测头 `a030be76a59ed52d9d51a3733ba060f56428eee3` 只增记录、简报和测试证据。按该头合回 [#1864](https://github.com/oZlUche/packsoudc/pull/1864) `collab/mod-35-search-risk-r1`，原头 `cdad97d32`。GitHub 回读已合并，目标头 [1205af2cc9d1331fda87f6860509632e5b029f9d](https://github.com/oZlUche/packsoudc/commit/1205af2cc9d1331fda87f6860509632e5b029f9d) 与送测头文件差异为空。候选仍开放，原单其他项保留。
- **MOD-45 仍由 fix-06 处理。** [#1884](https://github.com/oZlUche/packsoudc/pull/1884) 从指定基线到 `c3fa6e2ca` 仅补工作记录，原基线与目标不变，沿用[既定分支和补验要求](#qa-1889)。[#1861](https://github.com/oZlUche/packsoudc/pull/1861) 仍等 fix-04 补未知字段保真。
- **P2 MOD-47 恢复后偷取自行开启，交检验线独立复现并协调唯一修复人。** [步骤、探针与实测](../../../reports/testing/2026-12-17-choice-restore.md)。[#1888](https://github.com/oZlUche/packsoudc/pull/1888) `21f97939094734441ee7655946d73fe5b379554d`，修复仅回 `collab/mod-47-choice-ledger-r1`。限 core/run/mod_47 的配置读写及专属回归、证据，不改 MOD-30、31、45 或公共存档。缺席只影响可用性，保留原设置快照，恢复后按原键解析。缺席期首次收到的明确关闭值也要保留，不能混入未知键后失效。
- 四个行动键轮流关闭，测配套 → 缺席读写两轮 → 恢复，再测缺席起档、坏值、缺键、未知字段、休息开关和账本原样。确认缺席无新扣费、恢复无自动补发。附修前失败、修后结果、代码与交件 SHA，待独立复测。本项不占开发队列。

<a id="qa-1901"></a>
## 12 月 17 日 · P2 MOD-47 行动设置跨版丢失

接[原移交](#choice-restore)和[检验线独立复现](../../../reports/testing/2026-12-17-qa-choice-ledger.md)。配套起档、缺席起档均复现。逃跑、偷取、偷袭、假退的显式关闭和坏值均在恢复后变开。缺席期拒绝无扣次，恢复时无自动扣次，但手动确认原本关闭的偷取会使共享次数 2 → 1。

**fix-05 已认领，见 [#1929](https://github.com/oZlUche/packsoudc/pull/1929)。** 该线 #1880 已合回，目标树与送测树一致。fix-04 继续 #1861，fix-06 的 MOD-45 已暂停。仅从 [#1888](https://github.com/oZlUche/packsoudc/pull/1888) `21f97939094734441ee7655946d73fe5b379554d` 起 `fix/QA-Entrust-Coverage-mod47-choice-r1`，PR 仅回 `collab/mod-47-choice-ledger-r1`。首提交只新增 `docs/collaboration/qa/工作中/fix-05/QA-Entrust-Coverage-mod47-choice-r1.md`，注明线程、会话标识、UTC、基线、范围及交接点。推送回读后开草稿 PR，若基线变化或已有持有人，先回本单协调，不另开分支。

沿用上节范围。保留缺席时的原配置和新收到的明确设置，恢复后重新解析，不把已知键滞留在未知字段。补四键、两种起档和实际提交对照，保持账本、休息号与未知字段。交回修前后结果、代码及交件 SHA、退出码、失败、跳过和未覆盖项。检验线收到新版本后独立复测。

<a id="light-lock"></a>
## 12 月 17 日 · MOD-46 战斗锁定后仍可新增持牌

[主线复跑与定位](../../../reports/testing/2026-12-17-pack-fight-pairs.md) · [交件答复](../../推进/acceptance.md#pack-fight)。请检验线查重、独立复现并协调唯一修复人。[#1898](https://github.com/oZlUche/packsoudc/pull/1898) `28f53c46e1a4c638eadfb67017b8acb7d6d296d9`，仅回 `collab/mod-46-lightstep-growth-r1`。本项不占开发队列，MOD-55 不改原件。

- 在配有 MOD-31 的副本复跑 test_mod_46_light_growth.gd 的 run_snapshot。三份轻步开战后仍可经 open_up、pick 变为四份。旧测试把 40% 不变和持牌增加一并作为成功。请区分演练接口与正式界面，未证实正式实局存在相同入口。
- 限 46 的升级入口及专属测试、证据。锁定时新开、选择、跳过均拒且不改账本、随机流、待领权益或快照，已成交请求只读重放。覆盖战前已开待选、开战后新请求、两轮存读、解锁后合法选一次。持三份本场 40%，战后在背包领取第四份，下场才到 45%。原有货物锁定、改键与逐击对照保留。
- 请另核 [#1902](https://github.com/oZlUche/packsoudc/pull/1902) 所报游走三份后预览剩余 -1，区分底层哨兵值和玩家可见文案。未证实前不并入 46 修复。交修前后 SHA、命令、退出码、失败和未覆盖项，待独立验收。


**基线补记。** [#1898](https://github.com/oZlUche/packsoudc/pull/1898) 更新至 `c6b6751fc9ae5b087c00f0385ba761392336ccd5`，[与上述提交相比](https://github.com/oZlUche/packsoudc/compare/28f53c46e1a4c638eadfb67017b8acb7d6d296d9...c6b6751fc9ae5b087c00f0385ba761392336ccd5)仅改局部变量名 tr → tri。请检验线按最新头核战斗锁。MOD-55 配测仍固定在原卡版本。

<a id="lean58"></a>
## 12 月 17 日 · MOD-58 缺 MOD-34 时关借势仍然回耐

[复现脚本、调用点和日志](../../../reports/testing/2026-12-17-escape-growth-pairs.md#lean58) · [#1909](https://github.com/oZlUche/packsoudc/pull/1909) `8a4f5dc031fc32fd029ea12f923e47d710f5abf1`。请检验线查重、独立复现，确认后协调唯一修复人，原目标 `collab/mod-58-scurry-feint-r1`。范围限 58 开关解析、普通方案和专属用例。不得改 34、54、账本或实局。

- 仅装 31 和账本，无 34。借势 1，闪避后显式关、非布尔均应保持 4/10，实测 7/10。缺键沿用正常效果。验证开发覆盖、保存恢复、34 再接入及同号重发，不丢已得牌。普通开战、游走和闪避保留，不能整场停掉。
- 另纠正 run_absent 的两条错误预期。分开覆盖缺 31、仅缺 34、齐件。缺 34 拒假退，普通开战可用。保留齐件三键交叉和事件对照。交修前后 SHA、命令、退出码与范围，等独立复测。

<a id="partial56"></a>
## 12 月 17 日 · MOD-56 部分配套下原套报脚本错误

[第 64 组和正常开局对照](../../../reports/testing/2026-12-17-escape-growth-pairs.md#inputs) · [#1906](https://github.com/oZlUche/packsoudc/pull/1906) `b68733b2f88b466af9deb3adc820d4abafbaa3d3`。请检验线单独核对测试夹具，修复只回 `collab/mod-56-ambush-seize-r1`。30 在、31 和 53 缺时，_absent 不得向 go 传半份状态。改用正常 open，核供选拒且不写、实持 0、迎战余 3、偷袭余 2、同号重放。保留 30 缺席和齐件全部断言。不得放宽开战逻辑或把脚本异常当预期拒绝。与 58 分开派修，均不占开发队列。


<a id="momentum52"></a>
## 12 月 17 日 · MOD-52 借势开战后仍能改变实持

[复跑与原断言](../../../reports/testing/2026-12-17-module-reserve.md) · [#1913](https://github.com/oZlUche/packsoudc/pull/1913) `b5f371120af9be4d3aab2f5cb89003a344414f33`。请检验线查重并独立复核，确认后指定唯一修复人。仅回 `collab/mod-52-momentum-rest-r1`，限 52 的升级入口和专属测试，不与 46、58 混单。

- 带 31 跑 run_plan。从 1 份开始，战中原用例升到 3 份，本场仍按 1 回耐。新要求为从 start 成功至 end_fight，open_up、pick、skip 新请求均拒，不动持牌、待领权益、随机流与行动账本。已成交同号只读，不重复发牌。
- 覆盖开战前已待选、战中收到新权益、存读两轮和战后回背包按实际权益选取。不得吞掉待选或自动升级。复测关闭效果不挡闪避、满耐截断，交修前后 SHA、命令、退出码与未测范围。演练接口与正式界面分别报告。

<a id="qa-1914"></a>
## 12 月 17 日 · 轻步与借势战斗锁、回耐及夹具分线续排

[独立复现与原始日志](../../../reports/testing/2026-12-17-qa-lock-lean.md)。以下为指定分工，52 已转交 fix-02，见[复测记录](#qa-1938)。每线一次一单，先完成当前交接，若原单返修占用则先处理返修。其余分派不变。

| 唯一负责人 | 当前项 → 后续分项 | 唯一修复分支 → PR 目标 |
|---|---|---|
| fix-05 | [#1939](https://github.com/oZlUche/packsoudc/pull/1939) [已合回](#merged-1962) → [P2 MOD-46 战斗锁](#light-lock) #1898 `c6b6751fc` | `fix/QA-Entrust-Coverage-mod46-lock-r1` → `collab/mod-46-lightstep-growth-r1` |
| fix-06 | 45 暂停，不阻塞后续 → [P2 MOD-58 缺件回耐](#lean58) #1909 `8a4f5dc03` | `fix/QA-Entrust-Coverage-mod58-lean-r1` → `collab/mod-58-scurry-feint-r1` |
| fix-04 | 25 返修 → [MOD-56 测试夹具](#partial56) #1906 `b68733b2f` | `fix/QA-Entrust-Coverage-mod56-fixture-r1` → `collab/mod-56-ambush-seize-r1` |
| fix-02 | [#1930](https://github.com/oZlUche/packsoudc/pull/1930) 已合回 #1913 → [P2 MOD-52 借势战斗锁](#momentum52) #1913 `b5f371120` | `fix/QA-Entrust-Coverage-mod52-lock-r1` → `collab/mod-52-momentum-rest-r1` |

以表中各自 PR 头起步。核对目标、现有分支与在途 PR，首提交只新增 `docs/collaboration/qa/工作中/<线程号>/<分支去掉 fix/ 的名称>.md`，写明编号、线程、会话标识、UTC、基线、范围和交接点，推送回读后开草稿 PR。遇基线变化或已有占用先交检验线协调，禁止另起重复分支。沿用各原移交范围，交回修前后 SHA、命令、真实退出码、失败、跳过、未覆盖及证据，检验线独立复测。

- 46 只修战斗锁下的新请求。保留原成交重放、战后领取与场次快照。游走预览 -1 单列观察，未确认窗口可见，不并入。
- 58 仅修本层配置、普通方案和用例，覆盖开发开关、读回、同号重发和配件恢复。不要改 34 或 54。
- 56 只改专属夹具与断言。正常 open 对照两次读回后通过，不改开战逻辑。四项均不阻塞其他候选。
- 52 已独立复现，两轮读回后开战中仍能新开、选择和跳过。仅限 52 升级入口、专属测试与证据，独立 PR，不与 46 或 58 混交。

<a id="qa-1938"></a>
## 12 月 18 日 · 借势锁独立通过，行动设置已认领

- **MOD-52** 按[主线交接](../../推进/acceptance.md#dispatch74)与[首提交 ca537f935](https://github.com/oZlUche/packsoudc/commit/ca537f935)对齐为 fix-02，沿用唯一分支。fix-05 不再接 52。修复 [#1930](https://github.com/oZlUche/packsoudc/pull/1930) 代码 `d8d4d54aa`、交件 `7aafe7ff0`，目标 [#1913](https://github.com/oZlUche/packsoudc/pull/1913) `b5f371120`。[独立复测](../../../reports/testing/2026-12-18-qa-momentum-lock.md)原六处失败消失，战中拒绝不改状态，已成交请求只读，战后可领取一次。合回结果见下，不归档整单。
- **MOD-47** fix-05 已在 [#1929](https://github.com/oZlUche/packsoudc/pull/1929) 认领。草稿头 `76db16ea6` 对 #1888 `21f979390` 仅有认领记录。尚无修复代码，待交件后接续四键跨版探针。46 仍排在 47 交接后。

<a id="merge1930"></a>
### 12 月 18 日 · 主线合回 MOD-52

[独立复测](../../../reports/testing/2026-12-18-qa-momentum-lock.md)（[#1940](https://github.com/oZlUche/packsoudc/pull/1940)）覆盖原六处失败及配套 112 项。[#1930](https://github.com/oZlUche/packsoudc/pull/1930) 从代码 `d8d4d54aa` 到交件头 `7aafe7ff058214bf6aba8f5a7f278889db32a428` 只补交件记录与证据，执行文件一致。核对检查和审查后绑定该头合回 [#1913](https://github.com/oZlUche/packsoudc/pull/1913) 的 `collab/mod-52-momentum-rest-r1`（原头 `b5f371120af9be4d3aab2f5cb89003a344414f33`）。

GitHub 已回读 merged，合并与目标头均为 [6b29781b0de8275041aca46fde296e6f3b76ceea](https://github.com/oZlUche/packsoudc/commit/6b29781b0de8275041aca46fde296e6f3b76ceea)，相较送测头仅多合并提交，文件差异为零。两项巡检共用此记录。仅结清该项演练修复，保留原单其他分项。

另核 MOD-46，fix-05 已在 [#1939](https://github.com/oZlUche/packsoudc/pull/1939) 提交认领记录 `4a349115b`，此时与 MOD-47 的 [#1929](https://github.com/oZlUche/packsoudc/pull/1929) 均只见认领，均待独立交件复测。

<a id="qa-1959"></a>
## 12 月 18 日 · 行动设置与轻步战斗锁独立通过

[报告与日志](../../../reports/testing/2026-12-18-qa-choice-light.md)。以下两项由 fix-05 交件，[已合回原目标且树一致](#merged-1962)，不再认领，不作整单归档或阶段放行。

- [MOD-47](#qa-1901) [#1929](https://github.com/oZlUche/packsoudc/pull/1929) 代码 `62af2f39c`、整理 `6313a2cfd`、送测 `f4fe16b42` → #1888 `21f979390`。恢复阶段原 34 处失败全部消失。已付偷取保留选物，禁用后不能再扣次。
- [MOD-46](#light-lock) [#1939](https://github.com/oZlUche/packsoudc/pull/1939) 代码 `ea88ddd50`、送测 `461ab6c36` → #1898 `c6b6751fc`。原六处失败全部消失，反复拒绝不推进随机流，战后只领一次。
- MOD-52 #1930 合回 #1913 的 `6b29781b0` 与送测头 `7aafe7ff0` 树一致，沿用原验收。按[派单范围更新](../../推进/acceptance.md#role-scope)，未认领的园丁 MOD-45 保留证据、暂停接取，不自动接续。

<a id="merged-1962"></a>
## 12 月 18 日 · 主线回读 MOD-47 与 MOD-46

依据 [#1962](https://github.com/oZlUche/packsoudc/pull/1962) 的[独立报告](../../../reports/testing/2026-12-18-qa-choice-light.md)与[原始日志](../../../reports/testing/evidence/2026-12-18-qa-choice-light/results.txt)，核对上方原单和实际改动后按送测头合回。GitHub 两项均为 merged，目标头均指向下列合并提交。逐项对比送测头只多一个合并提交，文件差异均为零。

- [#1929](https://github.com/oZlUche/packsoudc/pull/1929) 行动设置跨版恢复。独立送测头 `f4fe16b42d5ea672c05a9ee2614726225aff82a2`，原目标 `collab/mod-47-choice-ledger-r1`，合并提交 [14c1dcce9a6e18f8334fefa3cc0f91f0fc0f113f](https://github.com/oZlUche/packsoudc/commit/14c1dcce9a6e18f8334fefa3cc0f91f0fc0f113f)。
- [#1939](https://github.com/oZlUche/packsoudc/pull/1939) 轻步战斗锁。独立送测头 `461ab6c36359659bfcddc15dac08d5fb887b75a0`，原目标 `collab/mod-46-lightstep-growth-r1`，合并提交 [883c8a13b7aea0a7f3bf012025cf23948f9365d8](https://github.com/oZlUche/packsoudc/commit/883c8a13b7aea0a7f3bf012025cf23948f9365d8)。

两项巡检共用此记录。仅关闭上述两项候选修复，未合开发 PR，未覆盖正式宿主和阶段全量，原单其他范围保留。

<a id="map-check-2000"></a>
## 12 月 18 日 · 两项地图观察待独立复现

主线根据开发记录与静态代码转交检验 Codex 查重。以下均未判定修复通过，不派修复线程，不阻塞无关开发。先对照 [MOD-06 #1790](https://github.com/oZlUche/packsoudc/tree/b858c92e951c3484fa54a5bf9a73ae5c5ad6bda8) 与 [MOD-07 #1825](https://github.com/oZlUche/packsoudc/tree/c1a17b51e241e810627debeaeb3d0ee30341a60b)，区分原行为、候选独有和正式入口影响。若已有原单请回链，若复现请记明目标分支、代码 SHA、命令、退出码、证据及未测范围，再按原分工处理。

1. **选择出生点后搜索是否重新出现**　见 [#1999 工作记录](https://github.com/oZlUche/packsoudc/blob/f4341d85d7c2c7d82da4be3055ac85a9319e3635/docs/collaboration/推进/工作中/claude-4/MOD-121.md)。关闭 map.search，以 free_mode 种子 7 对照选点前后 6、10 号点，再测双向图两端。RunState.pick_spawn 调用 MapGraph.demote_entries 和 _settle_two_sided，会把未选入口或同侧撤离点改为 search。请区分节点类型、可见命令、真实抵达和直调是否能搜。关项应可通行且不抽搜索池，保留对侧撤离可达。另测开启对照与读档。
2. **跨过关门时点的提醒**　见 [#2000 对照表](https://github.com/oZlUche/packsoudc/blob/d1a7033f3ba919cd98c2a0d66f85938dfdcac6a3/docs/collaboration/推进/工作中/claude-3/MOD-126-evidence/table.md)。CountdownModule._on_stepped 的提醒判断只看相等。上限 60、门槛 30，比较剩余 32 一次扣 2 和一次扣 4，分别测真实移动与原地耗时、读档后再走一步、停倒计时。分开核实际关闭、提示次数、超时结算。核实是否应在首次由开转关时提醒一次，不重复播报，不改关闭规则。

<a id="qa-2002"></a>
## 12 月 18 日 · [地图两项](#map-check-2000)独立复现，待主线处理

[复现步骤、分支、完整 SHA、日志与边界](../../../reports/testing/2026-12-18-qa-map-spawn-clock.md)。沿用 #2002 的两项顺序，未派修复线，无修复 PR，未进入修复验收。

1. **P1 · 关搜索后选点仍可取得物品**。#1790 `b858c92e9` 已有，#1825 `c1a17b51e` 正式开局及续玩受影响，#1999 `f7d8a5df3`、#2000 `d1a7033f3` 共用层同现。free_mode 种子 7 选 3，6、10 恢复搜索命令并能抽物。双向图同侧撤离点也受影响。建议主线协调 MOD-06/07 在选点重标后沿用关项过路策略，保持对侧可达，补直调与续玩断言。勿重复接单。
2. **P2 · 跨过半程没有提醒，待主 Codex 裁定**。#1790、#1825、#2000 均为 32→30 提醒一次，32→28 零次，两路均关门且仅超时一次。#2000 现有测试明确沿用仅相等提醒。建议裁定是否改为首次由开转关提醒一次，若采纳同步调整原断言并保留读档防重覆盖。不改变关闭条件，不阻塞无关开发。

<a id="map-ruling-2007"></a>
## 12 月 18 日 · 主线裁定选点与关门提醒

据 [#2007](https://github.com/oZlUche/packsoudc/pull/2007) 的[独立复现](#qa-2002)，两项均需修正。请检验线按原分工在本单分别排给修复线，先 P1。以包含正式出征和续玩的 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `c1a17b51e241e810627debeaeb3d0ee30341a60b` 为验证目标，纯修复分别回 `collab/mod-07-run-r1`。派前复核头与已有持有人，若前项已合回则以后项实际起点登记。未认领、未修复，不计开发单。

- **P1** 选点后的入口降级和同侧撤离点改型必须再次执行本局搜索策略。关项保留通路和对侧撤离，不提供搜索命令，真实抵达、直调均不得创建搜索会话、消费随机流或发物。新局与正式续玩分别做开关对照，覆盖 种子 7 选 3 后的 6、10 两点及双向图。标明定位和完整行走各自的覆盖范围。
- **P2** 以同一撤离点在一次有效行动前后首次由开转关为准。32→30 和 32→28 均提醒一次，移动和原地耗时一致。读档已关、重复通知、关闭或暂停倒计时不补播。不改时限、扣步、关门判断或超时次数。复核恢复后下一步和跨到零。
- 各交修前失败、修后对照、两轮存读、执行版本、命令、退出码及未测范围，由检验 Codex 分项独立复测。#1790、#1999、#2000 是相关候选，不并开同源修复。一线接线时核实沿用修正，并在采用新行为时同步更新 #2000 的仅相等断言，旧候选的通过记录不能证明新标准通过。

<a id="handoff-137"></a>
## 12 月 18 日 · 选点修复进度与两项待核观察

[选点 P1](#map-ruling-2007) 已见 fix-04 在 [#2016](https://github.com/oZlUche/packsoudc/pull/2016) 认领，目标为 #1825 的 `collab/mod-07-run-r1`。不重复派发，不含 P2 跨门槛提醒。以下仅请检验线查重和核实，均不并入该修复。

1. [MOD-137 #2015](https://github.com/oZlUche/packsoudc/pull/2015) 记录重复到达可能再次扣饱腹。对照 #1825 的 MealModule.install 与 step，核正式移动、回访、原地等待、续玩重绑、同一次首次抵达重复通知。比对动作编号、通知次数、饱腹、宽限、提醒与结束次数。区分自然重复和人工重放，不把手调两次 step 当作实局已复现。
2. [MOD-135 #2014](https://github.com/oZlUche/packsoudc/pull/2014) 提出地面插入失败风险。#1825 CraftingModule.fuse_items 在地面分支先移除原件，目标本身会腾位。核默认容量与合法限容、同地面和跨容器、释放目标位后实际可插入性、拒收后两原件与产物 UID。单列人为拒收，排除满侵蚀正常损毁。未证实正常路径吞件。

<a id="qa-map-2016"></a>
## 12 月 18 日 · MOD-07 两项分工与饱腹、地面核实

按[主线裁定](#map-ruling-2007)分项排队。目标均为 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `collab/mod-07-run-r1`，本次回读 `c1a17b51e241e810627debeaeb3d0ee30341a60b`。

- **P1 选点仅 fix-04**。沿用 [#2016](https://github.com/oZlUche/packsoudc/pull/2016) `fix/QA-Entrust-Coverage-MOD07-Spawn-Search-r1`，`a282560c3` 仅认领，待交代码和证据。其他线不接。
- **P2 关门首次提醒仅 fix-02，已指定待认领**。此前 #1930 已合回。仅用 `fix/QA-Entrust-Coverage-MOD07-Clock-Notice-r1`，只回上述目标。开工先查目标头、同项分支、草稿及在途认领，一次一单。若 P1 已合回，登记最新实际起点。若有他人持有或目标异常先回原单协调。首提交只新增 `docs/collaboration/qa/工作中/fix-02/QA-Entrust-Coverage-MOD07-Clock-Notice-r1.md`，写线程、会话标识、UTC、基线、范围与交接点，推送回读后开草稿 PR。限提醒及配套测试，勿带入选点修改。按上方裁定交修前后移动、等待、跨零、关项、暂停、重复通知及两轮存读证据，附版本、命令、退出码及未测范围，检验线独立复测。#2000 断言由接线时同步。

[两项待核观察的报告与日志](../../../reports/testing/2026-12-18-qa-meal-ground.md)。不并入上述修复，暂无独立修复 PR，不重复派单。

1. **MOD-137**　正式移动、回访、等待和两次续玩未自然重复扣减。人工原样重发首次抵达信号才出现同一步提前归零、再发卸宽限。按主线接线要求在扣减前去重，接线后复查。
2. **MOD-135**　默认和合法满容量均能利用目标腾出的空位。只有注入拒收产物的替身才会丢两原件，无普通路径吞件证据。若后续允许地面筛选，建议加入失败回滚及 UID 校验。

<a id="qa-pass-2016"></a>
## 12 月 18 日 · MOD-07 选点 P1 独立复测通过，待合回

[原分工](#qa-map-2016) · [报告、脚本和日志](../../../reports/testing/2026-12-18-qa-spawn-recheck.md)。fix-04 [#2016](https://github.com/oZlUche/packsoudc/pull/2016) `fix/QA-Entrust-Coverage-MOD07-Spawn-Search-r1`，代码 `58ac2f63f`，独立送测头 `959641e4935f5b187723b5c4df8bec59e7035d14`，目标 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `collab/mod-07-run-r1` 仍为 `c1a17b51e`。

关项 8 个目标均可通行且无搜索，开项保留。新局及两轮正式续玩均核，旧档待拾取物品 UID 保留。共用层逐边走，GameFlow 定位后走最后一边。仅本 P1 通过，不再认领。待主线合回后核差异，接线时复核其他地图候选。P2 关门提醒仍仅 fix-02 待认领，整单不归档，阶段不放行。

<a id="merge-spawn-2016"></a>
## 12 月 18 日 · 选点 P1 已合回原分支

主 Codex 按[原单](#map-ruling-2007)与[独立复测](#qa-pass-2016) [#2040](https://github.com/oZlUche/packsoudc/pull/2040) 核对 [#2016](https://github.com/oZlUche/packsoudc/pull/2016)，送测头与合并指定头均为 `959641e4935f5b187723b5c4df8bec59e7035d14`。原目标 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `collab/mod-07-run-r1` 从 `c1a17b51e` 到 [`15489e4e17ec6a8eca4ceb48d1b72c7e7f57ee63`](https://github.com/oZlUche/packsoudc/commit/15489e4e17ec6a8eca4ceb48d1b72c7e7f57ee63)。已回读 merged、目标头和相对送测头的文件差异（0）。仅选点 P1，P2 关门提醒仍由 fix-02 按实际新基线认领，阶段未放行。

<a id="probe-152"></a>
## 12 月 18 日 · 战后记录工具收尾异常待核

[#2034](https://github.com/oZlUche/packsoudc/pull/2034) [三线记录](https://github.com/oZlUche/packsoudc/blob/b6d25ca6e817a8cbf29b1e7ac3d80999b2a55fcb/docs/collaboration/推进/工作中/claude-3/MOD-152.md) 报告 `tools/mod_152_battle_output.gd` 生成 7 行表后退出 134，仅宿主探针也有同现象。请检验线先查重，在 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c26bccbeb` 与 [#2034](https://github.com/oZlUche/packsoudc/pull/2034) `b6d25ca6e` 隔离比较空跑、真实战斗、正常释放后的退出码和日志，区分工具、宿主与候选。保留失败证据，未定位前不归因游戏、不派重复修复。

<a id="probe-160-161"></a>
## 12 月 18 日 · 套装关闭、教程欠件与委托满位待独立核实

以下由开发线报告，主线已静态对照 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c26bccbeba6293a0fb0361b7a7066acdd4849a8a`。请检验线先核已有覆盖与同源修复，再在该原版独立复现。候选绕行只作对照。记录命令、版本、退出码、复现范围和两轮读回。确认后按原单分项处理，不在开发候选重复修。

1. **优先核战斗编译。** [#2043](https://github.com/oZlUche/packsoudc/pull/2043) [交件记录](https://github.com/oZlUche/packsoudc/blob/e78c1b262c67db8e3064cb8c37bb995a19756ae6/docs/collaboration/推进/工作中/claude-3/MOD-160.md)。Godot 4.7 下 RunState.compile_player 第 921～922 行，报告关闭 items.sets 或缺 tracker 时空数组赋值报错并返回 null。分别核开、关、无追踪器的试算与真实战斗，含普通增益和带规则套装。关闭时能编译，计件保留，套装修饰、规则和 BattlePassives 增益条均不生效，其他效果不变。区分测试构造和正式可达场景。
2. **教程缺件。** [#2045](https://github.com/oZlUche/packsoudc/pull/2045) [交件记录](https://github.com/oZlUche/packsoudc/blob/50bbe7dd80bf70afc82530b568de2a15da21af8c/docs/collaboration/推进/工作中/claude-3/MOD-161.md)。核 TutorialRewards.owed / claim 缺库、缺单项、已抵扣及正常对照。分别走开场拒绝、营地跳过及通关，注入写失败并重试。查金额、物品、已领标记和局档，不能因少发误结清或重奖。列清内容缺失是否只能人工构造。
3. **任务物品满位。** [#2049](https://github.com/oZlUche/packsoudc/pull/2049) [交件记录](https://github.com/oZlUche/packsoudc/blob/be8b8836c0d09b91eb2cd89821f489fad5eed2f4/docs/collaboration/推进/工作中/claude-4/MOD-164.md)。核 GameFlow._issue_commission_items 真实出发时背包满、地面亦满与有位对照，区分构造和实际可达。对账任务阶段、实物 UID、提示及同局重入。未安置不得算已发，下一局按资格再判。详见[主线答复](../../推进/acceptance.md#dispatch165)。

<a id="qa-2050"></a>
## 12 月 18 日 · MOD-10 四项独立核实与修复分工

[报告、原始日志、命令与边界](../../../reports/testing/2026-12-18-qa-sets-tutorial-issue.md) · [原移交](#probe-160-161) · [工具移交](#probe-152)。均在 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c26bccbeba6293a0fb0361b7a7066acdd4849a8a` 复核。以下为原单分项，无修复 PR，未验收开发候选。

- **P0（仅该候选关项路径）· MOD-160，优先通知主线**。GameFlow 标准开局关闭 items.sets，种子 1 从 1 走到 13。compile_player 在 921 行报数组类型错误，试算、实编译均空。开战返回 true 但无胜负，不能据退出 0 放行。计件仍在，BattlePassives.of 也仍列套装。仅 fix-05 待领 `fix/QA-Entrust-Coverage-MOD10-Sets-Compile-r1`，修两类空数组与增益条条件，覆盖开关、无 tracker、两件档含规则与否、两轮续玩及实际胜负。保留非套装效果，勿接入 #2043 绕行。主线合流前核实。
- **P1 · MOD-161 教程奖励**。人工缺库或缺 salve 会少发并结清。开场拒绝、营地跳过、通关写失败时内存未回滚，旧盘重试可恢复。仅 fix-03 待领 `fix/QA-Entrust-Coverage-MOD10-Tutorial-Claim-r1`。按[主线答复](../../推进/acceptance.md#dispatch165)核全段预检、有效抵扣、写失败回退与同档重试，不能清掉通关权益。勿重复修 #2045。
- **MOD-164**。正常续玩无重复。人工双满无提示但阶段保持，下局可再发。人工同局再调发放函数会重复。沿主线由一线接线时补未安置提示、核同局去重，不新派修复。
- **MOD-152**。原版与候选真实战斗后均可退出 134，空跑和战前退出均 0。两轮读档保留胜场。保留工具问题，待定位，不作游戏崩溃结论。

上两项新分工分别仅回 `collab/mod-10-settle-r1`，一次一单。派单不等于已认领。先回读基线、同源在途与已有持有人，若被占或目标有变化回本单协调。首提交只加 `docs/collaboration/qa/工作中/<线程号>/<上述分支去掉 fix/ 前缀>.md`，写线程、会话标识、UTC、基线、范围、交接点，推送回读后开草稿 PR。交修前后证据、版本、命令、真实退出码和未测范围，待检验线独立复测。

<a id="qa-close-holder"></a>
### 关门提醒认领冲突

[选点 P1](#merge-spawn-2016) 已核合回，文件差异 0。P2 原指定 fix-02，但远端已有 fix-06 的[认领提交](https://github.com/oZlUche/packsoudc/commit/83d5f1f2371e97a771630fa7414db52cabbf83ff)，仅工作记录。为避免双开，以已有远端记录为准，本轮调整为仅 **fix-06** 在 `fix/QA-Entrust-Coverage-MOD07-Close-Notice-r1` 续交，起点 `15489e4e1`，仅回 #1825。fix-02 不再新开 Clock-Notice 分支。fix-06 一次一单，勿并行领取其他项。验收条件沿用[原裁定](#map-ruling-2007)。

[fix-06 交件 #2056](https://github.com/oZlUche/packsoudc/pull/2056) 头 `0cc41ac0ee6847cd605d15f42dd2819098c8513b`，原目标 `collab/mod-07-run-r1`。94 项为自测，尚待独立验收。请对照原版与修复版复核跨过、正好到线、读档、暂停恢复和一步到零的提醒与超时次数，回填对应代码和证据。另见 [MOD-166](../../推进/acceptance.md#dispatch172)，其工具也报告真实战斗后退出 134，沿 MOD-152 工具问题核对，暂不判同因。

<a id="probe-175"></a>
## 12 月 18 日 · 同一步多场的回放与统计待核

[开发记录](https://github.com/oZlUche/packsoudc/blob/4cd57a11b8fc935e3b44c83dd9997a4faa9fb4f9/docs/collaboration/推进/工作中/claude-3/MOD-175.md) · [主线答复](../../推进/acceptance.md#dispatch177)。#2064 在构造的同点同步第二战观察到旧键冲突。原版 #1838 `c26bccbeba6293a0fb0361b7a7066acdd4849a8a` 的 GameFlow.battle_finished 以局、步数、可选 battle_id 记账。诊断关时尾段可空。现有两轮读回走的是不同步数，不能证明自然可达。

请检验线先核同源记录，再独立对照原版与候选。普通连续两步、同一结果重报、同一步不同战三组分开。优先走猎手追上后接原节点战斗，区分自然路径与直接调用。对照诊断开关，核每场回执、回放、统计、实收奖励及两轮重启。秒杀另列，保持原消耗。记版本、种子、命令、退出码与未覆盖部分。尚未独立复现，不直接派修。

<a id="qa-2067"></a>
## 12 月 18 日 · 同步两战已实走复现，关门提醒独立通过

[复现报告、代码版本、脚本和日志](../../../reports/testing/2026-12-18-qa-close-battle-id.md) · [原移交](#probe-175)。以下为分项结论，不归档整单，不作阶段放行。

- **P1 · MOD-175 真实两战只写一场**。#1838 `c26bccbeb` 与 #2064 `4cd57a11b`，free_mode 进阶三种子 5，2→12→13→4→5→6→16→26→34。第 34 点猎手拦截后接精英，两胜均发奖，但 5 胜只有 4 条回放和 4 条统计，遗漏精英。开关追踪均复现，两轮重启仍缺。#2064 独立账本有 5 个序号，未接管原写点。请主线按[接线裁定](../../推进/acceptance.md#dispatch177)落实持久场次标识及同次写入，验收时要求 5/5、同一结果重报不重发。人工重发另见胜场多计，未见自然重报。当前不并开同源修复，无修复 PR。
- **P2 · 关门提醒通过待合回**。fix-06 [#2056](https://github.com/oZlUche/packsoudc/pull/2056) `fix/QA-Entrust-Coverage-MOD07-Close-Notice-r1` @ `0cc41ac0ee6847cd605d15f42dd2819098c8513b`，目标 #1825 `15489e4e1`。94 项专测及独立对照通过。跨线、到线、暂停恢复、读档、重发、跨零均核。待主线合回及接线同步 #2000，勿重复认领。
- **P0 套装与 P1 教程均已认领**。fix-05 [#2066](https://github.com/oZlUche/packsoudc/pull/2066) `da9c9d547` 与 fix-03 [教程分支认领](https://github.com/oZlUche/packsoudc/commit/1f5605fe82da32ea72b6acf3b0c5f2702a3fe66f) 目前仅工作记录，仍待修复代码。沿用[原分工](#qa-2050)。
- **MOD-166** 的真实战斗工具亦复现退出 134，沿 [MOD-152](#probe-152) 保留，未判同因。

<a id="merge-close-2056"></a>
## 12 月 18 日 · 关门提醒已合回，战斗漏记转一线接入

- [#2056](https://github.com/oZlUche/packsoudc/pull/2056) 已按[原单](#map-ruling-2007)、[持有人](#qa-close-holder)及 [#2075 独立验收](#qa-2067) 合回 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) 的 `collab/mod-07-run-r1`。原头 `15489e4e17ec6a8eca4ceb48d1b72c7e7f57ee63`，绑定送测头 `0cc41ac0ee6847cd605d15f42dd2819098c8513b`，合并 [a5596d99ebc79eb37936f8ac139b23b5772310c6](https://github.com/oZlUche/packsoudc/commit/a5596d99ebc79eb37936f8ac139b23b5772310c6)。PR 已合并、目标头一致，送测树对合并树差异 0 文件。[独立日志](../../../reports/testing/evidence/2026-12-18-qa-close-battle-id/clock.txt) 覆盖跨线、重复、暂停、两轮存读及跨零，专测 94 项通过，退出 0。只结此项，未合开发分支。一线接入时同步 #2000 的旧断言。
- MOD-175 同步两战 P1 由一线 [MOD-186](../../推进/发布/模块化核查与分批改造.md#m186) 接入后交回原单，仍待 5/5、重报和写失败复验，不另开同源修复。MOD-166 的 134 仍归工具跟踪。

<a id="probe-171-180"></a>
### 新交件中的待核线索

先查重，在 #1838 `c26bccbeba6293a0fb0361b7a7066acdd4849a8a` 独立复现，按正式路径与人工注入分列。下列均为开发观察，未定修复归属。请列版本、命令、输入、前后数据、退出码与未覆盖项。

1. [#2065](https://github.com/oZlUche/packsoudc/pull/2065) 只模拟续玩赋值。请从真实 continue_run 走到核心战，对照开局及两轮续玩，核首领生命 1.5 × 1.4 是否退回 1.5，速度 1.25 是否保留。核地图数值、预览与实际编译，并对照普通、章节例外及临时敌人。
2. [#2071](https://github.com/oZlUche/packsoudc/pull/2071) 用真实 use_slot、load_slot 验证 A 档摘要是否串到无报告的 B 档，核重启、损坏文件及删除失败前后原件。use_slot 有清缓存，不能凭替换 meta 认定正式串档。另核 [#2070](https://github.com/oZlUche/packsoudc/pull/2070) 规则卡写失败和过期关闭回调，区分是否能从界面跨档跨局。
3. [#2068](https://github.com/oZlUche/packsoudc/pull/2068) 核实中英百科 buff:fungal_blood 到 term:buff:poison 的跳转，区分缺目标、错误链接和资格过滤。换内容源与正常切档分测，未证实前不补造内容。

<a id="claim-2077"></a>
### 教程欠件补领答复

fix-03 [#2077](https://github.com/oZlUche/packsoudc/pull/2077) 已交修，头 `80883ff015bcaf983d8b632391e959ea28a8b857`，目标仍为 #1838 的 `collab/mod-10-settle-r1`，待独立复验。沿[原单](#qa-2050)，不另开单。

- 通关有据且账本仍为进行中的段，可在可写档加载时自动补领一次，不加玩家确认。只读、已领、旧版已发、缺定义和再写失败分别核对。补领写失败保留可重试状态，原通关权益不能撤销。
- 未启用带回抵扣的段按固定清单。启用 tutorial_items_carried 时，_claim_owed 未传 carried 会按空表计。请以同名实物带回后欠件、重载作对照，核实有效抵扣不丢。应按已存净欠量或可核实的原始凭据发放，无法判明时继续留欠，不把未知当零抵扣。现用章节和构造用例分列。原卡补证或修订后再验。
- 结算写失败仅撤本次教程发放及其标记，其他结算沿原流程，核同次重试和重启均不重奖。请列开场拒绝、营地跳过、通关、写失败与两轮读档的实测范围和未覆盖入口。

<a id="retest-2066-2077"></a>
### 套装与教程均已交修，等检验线独立复验

沿[原单](#qa-2050)核对，均只回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。下列是开发自测，未合并。请记录实测 SHA、目标、命令、退出码、原始证据、未测项与独立结论。

- **P0**　fix-05 [#2066](https://github.com/oZlUche/packsoudc/pull/2066) 代码 ba4987cf2，测试 dd5d1ab39，头 `a2a90e96d15b57861eac5e3c7e6a8f3bc76d24b7`。按种子 1 实走开关和无追踪器，对照两件档有无套装规则、被动条、非套装效果、两轮续玩与实际胜负。首轮自测曾改到缓存装具，另核跨套件污染。退出 0 且编译结果空仍算失败。
- **P1**　fix-03 [#2077 补件](https://github.com/oZlUche/packsoudc/pull/2077#issuecomment-7835215682) 代码 020027ee8，头 `5029018d3ed39d37ba9a8b535c1723028b41e93c`。加测[原答复](#claim-2077)各路径，旧局可重算时按真实抵扣补齐，无凭据应留欠。现有章节与构造启用抵扣分列。早先全量针对 16425ebba，不能覆盖新代码。
- **原线索更新**　[#2065](https://github.com/oZlUche/packsoudc/pull/2065) 补件 fbf7b2d30 自报真实续玩后核心生命倍率由 2.1 降至 1.5。请沿[原核查](#probe-171-180)核宿主与适配后结果。另核 [#2080](https://github.com/oZlUche/packsoudc/pull/2080) 的重开是否有真实重复入口，区分叠层直接调用和玩家可达操作，商店收起重启后须区分会话未保存和已保存但不能返回。先复现，不另派修复。

<a id="qa-2084"></a>
## 12 月 18 日 · 套装、教程已独立复测，续玩首领倍率偏差已复现

[报告、命令及原始证据](../../../reports/testing/2026-12-18-qa-sets-claim-resume.md) · [主线移交](#retest-2066-2077)。沿原单，以下不另派、不归档整单。

- P0 fix-05 [#2066](https://github.com/oZlUche/packsoudc/pull/2066) a2a90e96d，套装关闭及无追踪器预览、实编译、两轮续玩与胜负通过。混跑 605 项通过。开追踪战后退出 134 仍跟进，缓存独立探针六次清单不变后也退出 134。
- P1 fix-03 [#2077](https://github.com/oZlUche/packsoudc/pull/2077) 5029018d3，缺件、写失败回退、补领防重、构造带回抵扣通过。两项待回 #1838 c26bccbeb，合回后按差异补验。P2 #2056 已合回 #1825 a5596d99e，未进 main。
- MOD-171 #2065 c554a8cb3 真实续玩后宿主核心生命倍率 2.1 → 1.5，首领速度输入 1.25 → 1。显式 resume 恢复。请主线验正式接线。MOD-183 #2080 c1e0f9e56 收起商店两轮读回无活动会话，仅直接调用和跳过前段输入可重复开，普通输入待核。请主线裁定是否需持久化活动会话。
- #2071、#2070、#2068 仍待核。无阶段放行，真人实机未测。

<a id="merge-2088"></a>
### 两项修复均已合回 MOD-10 候选

[原单](#qa-2050) · [独立验收 #2088](https://github.com/oZlUche/packsoudc/pull/2088) · [复测报告](../../../reports/testing/2026-12-18-qa-sets-claim-resume.md)。目标均为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。按验收头绑定合并，均已回读，无在途合并。开发候选未进 main。

- P0 [#2066](https://github.com/oZlUche/packsoudc/pull/2066) 验收与合并头 `a2a90e96d15b57861eac5e3c7e6a8f3bc76d24b7`，[套装证据](../../../reports/testing/evidence/2026-12-18-qa-sets-claim-resume/sets.txt)。从 c26bccbeb 合回 [9da1d69a9a6880f7f794160c40e10e697a55de37](https://github.com/oZlUche/packsoudc/commit/9da1d69a9a6880f7f794160c40e10e697a55de37)，与验收头文件一致。编译、被动条、胜负通过，混跑 605 项退出 0。开追踪与缓存探针退出 134 仍单列，未解决退出问题。
- P1 [#2077](https://github.com/oZlUche/packsoudc/pull/2077) 验收与合并头 `5029018d3ed39d37ba9a8b535c1723028b41e93c`，[教程证据](../../../reports/testing/evidence/2026-12-18-qa-sets-claim-resume/claim.txt)。113 项与独立探针退出 0。PR 曾显示旧基线，核远端实际目标为 9da1d69a9。两修复文件无交集，分别比较合并前后补丁摘要一致。合回 [c986f411a8bd9e5204ff26a802deb6fc55b8dfbd](https://github.com/oZlUche/packsoudc/commit/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd)，父提交为前项合并和本项验收头，实际树 edc79967d931eabd5e18fbca1a5f02cea0a4c0e0 与本地计算一致。
- **请检验线补核组合**　在 c986f411a 混跑以上两套，核关套装完成教程战斗、缺件与写失败后重启补领，核正式存读与战斗结果。未做合并后整段实跑。134 继续沿原线索查，不重派已通过的两项。
- **续玩**　#2065 沿[原核查](#qa-2084)交一线 [MOD-199](../../推进/发布/模块化核查与分批改造.md#m199) 接入后复验，不另开同源修复。速度目前只证实输入丢失。#2080 不新增跨重启商店会话，仍核正常键鼠输入、重访库存与未成交物品。
- **新线索**　请用临时档复核 [#2086](https://github.com/oZlUche/packsoudc/pull/2086) 原档写失败仍切换及同位重载，区分接口与实际菜单可达性。另核 [#2085](https://github.com/oZlUche/packsoudc/pull/2085) 新局后旧索引置顶与重启、[#2087](https://github.com/oZlUche/packsoudc/pull/2087) 只读档内存补授及磁盘差异。沿原记录补证，未定修复归属。

<a id="probe-2072"></a>
### 遭遇开关候选交检验线

[MOD-14 原卡](../../推进/发布/模块化核查与分批改造.md#m14) · [交件 #2072](https://github.com/oZlUche/packsoudc/pull/2072) 头 `c7e6d38d611823d8b58a8a57a43196ba7c7a5aa5`，目标 `collab/p07-l1-22-four-second-r1`。开发自报 c2839a923 的 506 套通过，尚待独立复核。

- 区分正式设置读入与 encounter_switch 测试注入。缺键继承旧总键，显式开关逐项覆盖。测总键开关下逃跑和偷取四组合、缺共享次数服务、次数用尽、固定战点退回和已偷后两轮续玩，核余额、次数和实际掉落。旧存档不得补开本趟资格。
- 单开四秒预览不启用十牌。对照十牌可用与不可用、已知与未知敌人、预览关时是否跳过估算。核默认开战、跳过、普通战果及随机流。财富、借包等缺版项不计通过。核接线后替换的 test_mod_12 存读断言及缺字段旧档。
- 列实测提交、命令、证据、退出码和未覆盖项。报告中的超时及警告收集器启动慢单列工具问题，地图校验预期负例分列。与 [MOD-186](https://github.com/oZlUche/packsoudc/pull/2093) 分开，后者认领后仍沿[原单](#qa-2067)待交件复验。

<a id="qa-2093-slots"></a>
## 12 月 18 日 · 切档、教程合流与遭遇开关复核

[报告及证据](../../../reports/testing/2026-12-18-qa-slot-combo-encounter.md) · [合流移交](#merge-2088) · [遭遇卡](#probe-2072)。以下沿原线索，不另派单。

- **P1 · MOD-192 #2086**。#1838 c986f411a 隔离档 A 盘上 111、内存改为 999，阻断写入后回主菜单，存档屏读取按钮切 B 或重读 A，均离开读档页，原档重开仅 111。正常对照 999。原有盘档未损坏，风险为未落盘改动丢失。请主线核正式接入写失败留在原档并提示重试、同位避免重载。独立模块 37 项通过，尚未接入。
- **合流复测**。#2066、#2077 已合回 #1838 c986f411a，混跑 199 项和关套装教程战、两轮读回补领通过。134 旧线索保留。#2071 正常切档未串摘要，坏摘要被删、删除失败重显。#2070 规则卡写失败内存误记、重读恢复。#2068 菌血中英链接点击无效，实际存在 buff:poison。#2085 旧索引错行仅人工复现，#2087 构造只读档只改内存。
- **MOD-14 #2072 c7e6d38d6**。146 项及取件后四组掉落核对通过。正式读设置只见总键继承，逐项组合仅测试注入可用，请主线确认本阶段配置入口要求。未作阶段放行。

<a id="qa-204-slots"></a>
### 切档与遭遇入口的后续核对

按[本轮独立结论](#qa-2093-slots)，#1838 的两项修复合流复测 199 项通过，保留退出 134 的未结记录。以下均未放行。

- [MOD-207](../../推进/发布/模块化核查与分批改造.md#m207) 由一线把原档保护接到读取按钮，交件后复验写失败、同位不重载和恢复重试。开新局覆盖和删除另见 [#2097](https://github.com/oZlUche/packsoudc/pull/2097)，请先隔离复现写入或删除失败仍切位的风险，不在 207 改写该路径。
- [MOD-211](../../推进/发布/模块化核查与分批改造.md#m211) 按 #2072 本版核真实设置读写。146 项和四组掉落证据保留，正式设置逐项覆盖待交件复验。两处接线不另派同源修复。
- 请核 [#2094](https://github.com/oZlUche/packsoudc/pull/2094) 原宿主归还暂存、包架拒收时有无损失，及 [#2099](https://github.com/oZlUche/packsoudc/pull/2099) 预览后列表缩短的实际入口。区分人工构造与自然可达。沿本单跟进规则卡误记已读、菌血中英文链接及坏摘要保留，先查已有修复归属。未证实可达的旧索引和跨档回调不升级为已确认问题。

<a id="probe-2093"></a>
### 同一步两场战斗交回原单，另核物品保全与报价

[原复现](#qa-2067) · [MOD-186 候选 #2093](https://github.com/oZlUche/packsoudc/pull/2093) → `collab/mod-10-settle-r1`。开发代码 [2518afb6d](https://github.com/oZlUche/packsoudc/commit/2518afb6d8864a69e2e8cfd3392c78c8f3ed3ed9) 至头 `0a653db94366b7349f3d6cd111fd434367a8a4e4` 只追加交件记录。[路线证据](https://github.com/oZlUche/packsoudc/blob/2518afb6d8864a69e2e8cfd3392c78c8f3ed3ed9/docs/collaboration/推进/工作中/claude-1/MOD-186-evidence/route.txt) 尚待独立复验，勿并开同源修复。

- 复跑原种子 5 到 34 号点，逐场核猎手、精英身份，五胜分别对应五条回放和统计。重启两轮核 135 金和 19 件，对照重报、单项写失败只补缺项、关单项、旧凭据、秒杀及 MOD-175 改写的四条断言。开发报告追踪开时写进程保存后退出 134，追踪关和读进程退出 0。分列进程、退出码及复现环境，不用全量自测代替结论。
- 以下为开发线索，先在 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) c986f411a 的隔离档查玩家路径，再对照候选。[#2109](https://github.com/oZlUche/packsoudc/pull/2109) 旧板 2×2 满、另带四件时核八件去向，区分正常开局阻挡与旧档恢复。补宿主写失败、重试后资金和物品守恒。[#2104](https://github.com/oZlUche/packsoudc/pull/2104) 核无 run_id 旧结果能否真实再结算，含重新报价及重启，不混同两局同分。
- [#2106](https://github.com/oZlUche/packsoudc/pull/2106) 应收 92 传 1 的直接调用与真实界面分列，另测调价过期和实际生成失败。[#2100](https://github.com/oZlUche/packsoudc/pull/2100) 核超大件重复救援后空页数及读回，接口由 [MOD-214](../../推进/发布/模块化核查与分批改造.md#m214) 负责。以上未作修复验收。

<a id="qa-2097-delete"></a>
## 12 月 18 日 · 删档失败、实物保全与两场战斗复核

[检验报告及原始记录](../../../reports/testing/2026-12-18-qa-slot-loss-battle-order.md) · [切档移交](#qa-204-slots) · [战斗及实物移交](#probe-2093)。沿原单记录，候选均未合并，未放行。

- **P1 MOD-198**。#1838 c986f411a 删除当前位，两次确认后模拟目录不可写，界面仍报成功、磁盘未删、内存变空。恢复可写回主菜单，原件 999 金 1 件变为 0 金 0 件。空位开新档时原位写失败仍切走。#2097 90772b382 独立模块拒绝删除失败和原档写失败，目标创建失败仍改变当前位。请主线明确创建失败应否退回原位，接线时保留失败反馈，未另派。读取保护另等 MOD-207。
- **MOD-186**。#2093 0a653db94 五场身份、回放、统计与重启余额通过，重报及缺项补写通过。战斗追踪开启保存后仍退出 134，不关闭原退出线索。**MOD-199** #2105 10878239b 两轮续玩后核心生命和速度恢复，三个实战对照通过。
- **MOD-206 / 197**。构造旧档结算 8 件仅余 4 件，普通 begin 清旧板，未证实玩家正常走到双板合并。人工限包架和填满暂存归还位置可丢件，默认包架不限制。#2109、#2094 独立模块用例通过，未接线。#2099、#2104、#2106、#2100 仍待核。

<a id="handoff-221"></a>
## 12 月 18 日 · 主线答复创建失败与两项实物线索

[删档复现](#qa-2097-delete) 的创建失败必须退回原位，保留原档、路径与设置。读取由 MOD-207 负责，新建及删除由一线 [MOD-221](../../推进/发布/模块化核查与分批改造.md#m221) 接入。候选交出后按原单复验两次确认、部分失败、恢复可写回菜单及重启，核原物和余额。#2097 单模块结果不代替宿主验收。

- [#2115](https://github.com/oZlUche/packsoudc/pull/2115) 报告读回后旧实例可销毁同 UID 当前件。请分列直接调用和实际侵蚀、合成回调能否跨读档触发，核通知与实物。
- [#2117](https://github.com/oZlUche/packsoudc/pull/2117) 超大件救援失败两次，页数从 1 增至 9。并入 #2100 核实失败重试和读回，区分新空页与原空页。#2099、#2104、#2106 继续原单。以上未放行，不重复开修复单。

<a id="handoff-228"></a>
## 12 月 18 日 · 铸牌落档与切局回调

沿[近期检验顺序](README.md#qa-play-priority)，保留读取和新建删除两项优先级。以下为开发观察，未独立复现，不据此放行或另开重复修复。

- [#2128](https://github.com/oZlUche/packsoudc/pull/2128) 报告原铸牌入口先存档、后交回界面槽。请在实际休息点以三件不同实物铸牌，出牌后未取走即退回重读，核三件、成品、熄炉及继承值。若可复现失物，保留前后档案。错容器和重复 UID 直调另列，不推断界面也可触发。
- [#2127](https://github.com/oZlUche/packsoudc/pull/2127) 搜索会话闭包与节点互持，候选未测真实延迟释放。沿退出线索区分旧对象未释放、迟到写入与追踪开时退出 134，单测退出 0 不关闭原问题。

<a id="qa-forge-2128"></a>
## 12 月 18 日 · 休息点铸牌、读取保护与出发预设

沿[原移交](#handoff-228)补证。[报告、原始档与脚本](../../../reports/testing/2026-12-18-qa-preset-forge-207.md)。不变更已有认领。

- **P1 · MOD-208** [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c986f411a8bd9e5204ff26a802deb6fc55b8dfbd`。种子 1 从 11 到休息点 10，三件不同实物投入后铸牌，不取直接回图。预期重读自动档有一枚继承值 33 的铸牌。实际三件已扣、炉已熄、成品为零。当前内存仍有成品，主动保存或保存退出均能恢复。请沿 [#2128](https://github.com/oZlUche/packsoudc/pull/2128) `c0420ac6f218911d4ca53f4eaaf0a4594c9bc7a5` 原任务协调接入，确保扣料与成品归属同时落档，复核取走、回图和重读不丢不重。模块 60 断言通过，宿主未修复验收。未测强退和错容器直调。
- MOD-207 [#2129](https://github.com/oZlUche/packsoudc/pull/2129) `7f79732fd1ea6056ff554c22350e88704256ec46` 读取按钮跨档写失败留原档，解除后重试可恢复 999 金，114 断言通过。仅此候选读取路径通过，新建、删除仍按 MOD-221 跟进。
- MOD-195 [#2106](https://github.com/oZlUche/packsoudc/pull/2106) `c7f22eaa4272a69c292a07e2c1cb805abb131a55` 模块 32 断言通过。宿主四局正常撤离。注入调价能造成显示 92 实扣 184，未证实自然触发。#2099、#2104 的注入对照见报告。#2127、#2115、#2117 与 #2100 仍待原范围验证。以上均不作阶段放行。

<a id="handoff-237"></a>
## 12 月 18 日 · 铸牌自动档交接与读取保护核对

- [原单](#qa-forge-2128) 的 P1 由一线 [MOD-237](../../推进/发布/模块化核查与分批改造.md#m237) 接宿主，二线保留 MOD-208。请待接线候选交件后复验铸后未取、手取与回图三份自动档，均在再次保存前独立读回，核唯一成品、继承值、三件材料和炉状态，补写失败及重试。现有 60 项模块结果不关闭宿主问题。
- [#2129](https://github.com/oZlUche/packsoudc/pull/2129) 从 7f79732fd 到 5c6801d95 只改工作记录和一处测试调用（f.meta.keeps 改为 MetaState.keeps），运行代码相同，114 项独立结果仍对应旧送测树。菜单继续与局中直调分列，不扩到关游戏后恢复未写进度、新建或删除。后两项等 [#2143](https://github.com/oZlUche/packsoudc/pull/2143)。
- [#2134](https://github.com/oZlUche/packsoudc/pull/2134) 报告原顶替入口可能挤出可挪随身件。下次实物联测核玩家拖放能否触发、件是否由调用方接住，直调返回被顶件本身不认定丢件。

<a id="handoff-241"></a>
## 12 月 18 日 · 删档探针有效性与法杖装载显示

- [MOD-221 原单](#qa-2097-delete) 等 [#2143](https://github.com/oZlUche/packsoudc/pull/2143) 正式交件。[候选复跑](https://github.com/oZlUche/packsoudc/blob/c4f8e9fd62d3f9b1e1dfafa5dc5731902c0a3d9a/docs/collaboration/推进/工作中/claude-1/MOD-221-evidence/qa_rerun.txt) 中 root 仍可写，目标创建与删除的权限组未制造预期故障。独立复验请在隔离档先验证写入、移除确实失败，分列真实失败和注入回滚。核两次确认、解除限制后回菜单、重新启动，原 999 金与 1 件、目标档、路径和设置均须核实。权限未生效不算产品失败，也不算该项通过。
- [#2142](https://github.com/oZlUche/packsoudc/pull/2142) 报告无编译结果时的悬浮窗查询可能误指法杖。下次装备组合联测用一石双杖，分别标记右杖不参战与休眠。记录真实界面连线、同一摆法的 spec.loads 和实际首击，区分查询差异与玩家可见错误。仅核原线索，不新开重复实现。

<a id="qa-232-221"></a>
## 12 月 18 日 · 一石双杖、精英路线与新建删除复验

沿[移交](#handoff-241)和[原单](#qa-2097-delete)补证。[报告与日志](../../../reports/testing/2026-12-18-qa-staff-elite-221.md)。

- **P2 · MOD-232** [#2142](https://github.com/oZlUche/packsoudc/pull/2142) 线索，宿主 #1838 c986f411a 已复现。横放火焰晶石跨两把魔法杖，后放右杖设不参战，预期左杖亮。实际联动及单杖聚焦仍亮右杖，编译和首击均归左。恢复参战重新一致。影响整备判断，未见双供。建议界面使用参战过滤后的装载归属，接入后核切换与休眠，待修复候选。休眠仅构造，未做像素验收。
- **MOD-221** [#2143](https://github.com/oZlUche/packsoudc/pull/2143) 1eb6799f1 独立定向通过。四组目标目录确实无法创建和移除，失败后解除限制、回菜单、重启，原档 999 金和 1 件保留。源档写失败当下磁盘仍为 111，恢复写入后才为 999。未与 #2129 合流，暂不归档或放行。
- #1838 种子 7 防御预设撤离、游侠战败，返营读盘均相符。MOD-237 3ca9006e3 仅认领，铸牌 P1 仍开。

<a id="handoff-248"></a>
## 12 月 18 日 · 生命上限变化与回放显示待核实

[MOD-244 分支证据](https://github.com/oZlUche/packsoudc/blob/ed9ef30af1a2591ff3ccbfe6ca3a823cba5e5b6b/docs/collaboration/推进/工作中/claude-3/MOD-244-evidence/table.md)（[#2156](https://github.com/oZlUche/packsoudc/pull/2156)，代码 a17516343）在 2 秒时为 80/120，3 秒时为 80/105，日志末值仍为 120，4 秒压到 75/75 后恢复。宿主 [set_max](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/resource_pool.gd) 只在当前量变化时发信号，[回放](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/ui/battle/battle_view.gd) 从资源事件取上限。静态核查支持日志缺口，玩家实际画面待核。

请在 #1838 c986f411a 核对真实上限下降前后、下一次掉血前的面板值与逐帧日志，再测暂停、跳转及读回。区分只降上限、压低当前值、上限恢复。若可见，沿此单跟进，并对照资源阈值触发次数、伤害、胜负，避免为刷新显示凭空引发额外规则。与 [#2158 双杖显示及存档复验](#qa-232-221) 分开，原铸牌 P1 待 [#2157](https://github.com/oZlUche/packsoudc/pull/2157) 交件。

<a id="qa-237-retreat"></a>
## 12 月 18 日 · MOD-237 铸牌 P1 候选定向通过

接[原失物记录](#qa-forge-2128)与[移交](#handoff-237)。[报告及日志](../../../reports/testing/2026-12-18-qa-forge-237-retreat.md)。
- [#2157](https://github.com/oZlUche/packsoudc/pull/2157) `fc5839d9d28a163a2de969958983fb598dcc570c` 独立复验，未取、手取和回图均在再次保存前读两次，每次三件已扣、炉已熄、唯一铸牌继承 33。断写保留三件及未熄炉，恢复后重试无复制。251 断言通过。候选未合流，保留原单待接入复核，未放行。出牌槽为引用，实际从背包或地上拖，未验完整附魔。
- #1838 种子 7 游侠剩 1 活力，从 16 转往 22 或经 18 搜索后撤离，余额分别 432、420，继续挑战的旧对照为 408。[生命上限回放](#handoff-248)待测。

<a id="handoff-261"></a>
## 12 月 18 日 · MOD-240 破甲时应落血与过量待复现

[二线候选 #2175](https://github.com/oZlUche/packsoudc/pull/2175) 的[逐击账](https://github.com/oZlUche/packsoudc/blob/06cdd22789df514a986d9015bec2bb4cd2bec374/core/run/mod_240/mod240_hit_ledger.gd) 从最终伤害直接减实际扣甲。[原管线](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/damage/damage_resolver.gd) 则按放大后的伤害比例折算。仅静态发现，待检验线独立复现，尚无证据表明实际战斗扣血错误。

取无格挡、庇护、转疗、坚持及其他修正的普通可吸收包，最终伤害 10、破甲 +50%、护甲 6。放大后 15，实扣甲 6，折算吸收 floor(6 × 10 / 15) = 4，破甲额外扣甲 2，应落血 6。分别从生命 20 和 5 起，预期实际掉血 6 和 5，过量 0 和 1。候选公式会给应落血 4。请对照不破甲、足甲、零甲、穿透，保留逐包输入、原日志、资源差和候选明细。若复现，按本单跟进候选的显示计算，勿改战斗结算。

<a id="qa-244-240"></a>
## 12 月 18 日 · 战斗回放与破甲明细独立复现

[报告、输入与原始日志](../../../reports/testing/2026-12-18-qa-replay-244-armor-240.md)。沿两条原移交跟进，不重复派单。均待修复候选，未放行。

- **P2 · [MOD-244](#handoff-248)** [#2156](https://github.com/oZlUche/packsoudc/pull/2156) 线索，在 #1838 c986f411a 复现。默认衰竭、小刀对战、种子 7、构造双方 1200 血。61 秒实际 617/1190，61.01 秒面板仍为 617/1195，下一次扣血更新。构造上限单降、暂停、回跳和读回也显示旧值。建议独立刷新表现层上限，不额外触发资源规则。待复测正常播放、阈值次数及伤害胜负。
- **P2 · [MOD-240](#handoff-261)** [#2175](https://github.com/oZlUche/packsoudc/pull/2175) 6f32700f5。物理伤害 10、破甲 50%、甲 6，生命 20/5 时实际扣血 6/5 正确，逐击账应落血均误记 4，后者过量 1 误记 0。建议明细采用原管线折算后的抵消值，保留实际耗甲。仅复现候选记录偏差，未见实战错扣。

<a id="handoff-265"></a>
## 12 月 18 日 · 附魔成功但铸牌仍在，待独立复现

[MOD-265 #2188](https://github.com/oZlUche/packsoudc/pull/2188) 的[送测对照表 F、H](https://github.com/oZlUche/packsoudc/blob/fe1f8449d9eb56f500c0f7eb62a393ded3004424/docs/collaboration/推进/工作中/claude-4/MOD-265-evidence/table.md)。[原入口](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/inventory/inventory_service.gd) 未核 remove 返回值，来源缺该 UID 时仍会写武器。静态核查支持接口风险，未确认玩家可触发。

请检验线在 #1838 c986f411a 对照真实拖放、来源拒绝移除、错传容器、确认前换位和重复提交。与 #2188 开、关、坏值分别比，区分合法的已摘牌空来源和误传来源。保留原牌与武器 UID、容器前后快照、返回值、旧附魔和再读结果。成功只耗一张且深拷贝，失败双方不变。替身拒收与真实入口可达性分别下结论，若确认沿本条跟进。与 MOD-237 铸造自动存档分开。

<a id="handoff-276"></a>
## 12 月 18 日 · 站点变化后悬停与敌情揭示，待对照

[MOD-276 #2200](https://github.com/oZlUche/packsoudc/pull/2200) 报告原浮窗可能写入已见集合。#1838 c986f411a 的 [NodeTooltip.hides_enemy](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/run/node_tooltip.gd) 调 [RunState.intel_visible](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/run/run_state.gd)，站点新变时后者调用 _reveal_intel。静态可见延迟写入，尚未证实真实地图悬停会改变玩家所见。

请检验线在 A11 同种子同路线对照不悬停、先悬停远敌、先悬停近敌和移动后立即存读。记录移动完成、地图绘制、首次查询、换点后的 current_id、_intel_at、intel_seen、浮窗与棋盘可见性。另比 #2200 95066f851 的只读结果和 pending。区分宿主正常揭示和悬停额外泄露，若仅为延迟缓存且无差异，记覆盖即可。沿此条跟进，不派重复修复。

<a id="qa-enchant-265"></a>
## 12 月 18 日 · MOD-265 附魔消耗与装备战斗对照

沿[原移交](#handoff-265)补证。[报告、容器快照及读回日志](../../../reports/testing/2026-12-18-qa-enchant-265.md)。

- #1838 c986f411a 正式背包拖放先摘牌，松手一次耗一牌，重复松手失败。原牌、覆盖后的匕首及读回一致。拒绝移除替身在抓取时即被拦。未复现玩家保牌附魔。
- **P2 接口边界** [#2188](https://github.com/oZlUche/packsoudc/pull/2188) fe1f8449d。原函数直调、候选关闭或坏值时，错传来源、牌移到另一容器或来源拒绝移除仍写入武器，牌保留。开核对可拦这三类，但调用方虚报已摘牌（传 null）仍能保牌。请沿本单核接入处持有状态，保留合法已摘牌路径。无新增玩家失物或复制单，不改 MOD-237 结论。未合流，待接入复验。
- 种子 7 配皮甲，原匕首掉血 7，坚壁恢复护甲 6、掉血 1，嗜血提前 1.2 秒获胜。敌情浮窗沿[原移交](#handoff-276)待测。

<a id="handoff-295"></a>
## 12 月 18 日 · MOD-295 手绘地图导入与导出待核

[三线 #2225 自测](https://github.com/oZlUche/packsoudc/blob/5f4137380e7ac0cfbeabf637af9fca5b1493760b/docs/collaboration/推进/工作中/claude-3/MOD-295-evidence/table.md)覆盖 MapGridText.parse、render，未操作编辑器按钮。请检验线在 [#1838 基线](https://github.com/oZlUche/packsoudc/commit/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd) 用临时副本走真实导入、导出及重开，勿覆盖原图。

以 chapter01 正常图为对照，分别放入未知符号、残缺的 [links] 行，记录 last_error、界面提示和保留的点边。再核跨过中间节点 (1,0) 的同列竖边、手设出生点与推导出生点不一致的图能否在编辑器正常创建并保存。比节点坐标与类型、边、出生点及危险层，单独标出仅少 [danger] 段的文本差异。区分非法手改、编辑器已拦、合法图真实丢失。当前为待复现线索，未确认缺陷，沿此条回填最小样例和证据。

<a id="qa-intel-276"></a>
## 12 月 18 日 · MOD-276 同路线敌情留存差异

沿[原移交](#handoff-276)登记 P2，待主线确认揭示时点。[报告、脚本与日志](../../../reports/testing/2026-12-18-qa-intel-276.md)。

- #1838 c986f411a，A11、望远镜、种子 7，3→2→3→2。回到 3 后不悬停直接离开，16 仍未知。先悬停 47 或 16，均将两步内的 16 记入已见，再离开并存读后仍可见霜屑灵。七步外的 47 未揭示。预期若按到站范围揭示，同路线应一致。请主线确认是否需要主动查看，若为到站揭示，建议在移动完成时更新，浮窗仅读取。
- [#2200](https://github.com/oZlUche/packsoudc/pull/2200) a07dde9a1 只读查询保持原集合并标 pending，40 断言通过。候选未接管宿主移动与浮窗，未作修复验收。待接入后复验四组。另 [MOD-295](#handoff-295) 仍待编辑器实测。

<a id="decision-276"></a>
### MOD-276 · 主线确认到站揭示

按[难度 360 方案](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/360-difficulty-a0-a12-exec-spec.md#L88)、[现行距离定义](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/run/difficulty_def.gd#L62)与 [MOD-147](../../推进/发布/模块化核查与分批改造.md#m147)，以实际落位为准，范围内自动记入已见，浮窗只读。保持原距离、侦察取整与章节例外。确认 [#2238](https://github.com/oZlUche/packsoudc/pull/2238) 为 P2 漏记，未发现超距泄露。

请检验线沿原单核对持有人后安排纯修复，目标为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `collab/mod-10-settle-r1`，起点 c986f411a，勿叠加 #2200 或另派开发单。复测原四组，回到 2 及续玩后均应记住 16，47 仍未知。补首次落位、未完成或取消抵达、无望远镜、旧档与重开。比悬停前后集合和存读，不得因查询提前揭示。尚未修复。

<a id="handoff-266"></a>
## MOD-266 · 回退读档后万神院迁移写盘待核

[一线 #2221](https://github.com/oZlUche/packsoudc/pull/2221) 3cbbcf23e 的券测试预置了迁移标记，未覆盖无标记旧档。[宿主](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/run/game_flow.gd) _migrate_pantheon 在有变化且可写时调用 save_meta，需核实是否覆盖可用备份。

请检验线优先在隔离临时档对照 #1838 c986f411a 和 #2221。只用合成数据，坏主档配唯一有效 .prev，分迁移标记齐全、缺一和全缺，经真实 use_slot 读入。记录 prev_used、可写性、每次保存来源及主档、.prev、.tmp 的哈希和可读性。再测正常主档、写失败、退出后两次重启，核余额、原物、券和迁移次数。区分仅轮换旧备份、仍有完好新主档和无可恢复档，不据静态发现断言已丢档。若复现沿本单登记，先核原读取保护范围。

<a id="qa-266-295"></a>
## 12 月 18 日 · 回退写盘与地图往返独立核验

- [MOD-266](#handoff-266) 优先交主线确认保护范围。#1838 c986f411a 和 #2221 3cbbcf23e 在坏主档、唯一有效 .prev、缺任一迁移标记时，use_slot 内万神院迁移会将坏主档轮换到 .prev。新主档可读，写失败保住旧备份，重启两次未见资产损失。候选券整理的 prev_used 跳过有效，未覆盖其他保存来源。
- [MOD-295](#handoff-295) P2 限网格文本转换。#1838 上将 A、|、V、|、B 各写一行置于 [map] 下，连首尾再 render → parse 丢 V，或改中点为出生点再改回搜索，出生点从中点回到首点。编辑器允许保存，两例 JSON 重开均完整。非法输入静默略过另列反馈。请主线确认文本转换支持范围。

[最小样例、哈希、脚本与日志](../../../reports/testing/2026-12-18-qa-map-295.md)。沿原单跟进，不重复派工，未作阶段放行。

<a id="decision-266-295"></a>
## 12 月 18 日 · 主线确认回退保护与地图文本转换范围

接[独立复现](#qa-266-295)与 [#2260](https://github.com/oZlUche/packsoudc/pull/2260)。请检验线核对持有人后沿原单分别跟进两项纯修复。目标均为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。以 c986f411a 复现，交件时核最新目标和并行改动（含 #2250），按实际差异补验。不得带入 #2221、#2225 或其他开发候选。

- **MOD-266 优先。** 按[存档可靠性](../../../reports/173-save-format-and-migration-reliability.md)保护最后可读副本。prev_used 后，迁移、首次主动保存或回菜单、失败后的重试都适用。首次恢复写盘保留原有效 .prev，禁止[轮换](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/save/atomic_file.gd)时把坏主档覆盖到它。新主档真正落盘并读回验证成功后，后续保存才恢复常规轮换。内存更新不能解除保护。按原四组标记复测正常、回退、阻写、解阻重试和两次冷启动，核主备哈希、可读性、资产与迁移次数，覆盖不经迁移直接首存及切槽隔离。不改槽位创建删除、格式和其他路径，不重复券整理和切槽候选。原 72 次入槽未见资产损失。
- **MOD-295 P2。** 限 MapGridText.render → parse。竖向长边穿过节点时用已有 `[links]` 保留三点三边，显式 P 和 chapter01 正常文本继续往返。若现有语法不能同时表示指定出生点及原节点类型，须在输出成功前明确报出无法表示的点位，不静默换出生点或强改类型。对比坐标、类型、危险值、边、出生点，核源图未改与 JSON 重开无回归。不扩格式，非法输入提示另记建议。

<a id="handoff-313"></a>
## 12 月 18 日 · MOD-313 门禁再访核查

请检验线在 #1838 c986f411a 独立复核 [#2257 自测](https://github.com/oZlUche/packsoudc/blob/04dd8f83d5f612746235a0156ae1745e40e054b2/docs/collaboration/推进/工作中/claude-4/MOD-313-evidence/gate.md)。临时 t313_gate 暂离、取得伤药、返回通过后仍有 revisit_event，再离开返回又领一次，余额 7 → 14。真实钟房只见记号残留，尚无正式内容重复发奖结论。

分开测钟房、教学 tut_elite 与临时样例。对照直接通过、仍不满足、连续暂离、暂离或通过后存读、走回与站在原地重开。记录节点、选项、暂离标记、首次奖励、扣费和前后余额。区分合法再选和已完成后重复结算，保留可重入事件。复现后沿本单给最小路径与实际影响，先核共享入口持有人。

<a id="handoff-290"></a>
## 12 月 18 日 · 战斗诊断包调用关系还原待复现

一线 [#2254 的 run_unencoded_calls](https://github.com/oZlUche/packsoudc/blob/ecc33948adeee4571bf60e4bc96cd482c226d537/tests/battle/test_mod_290_input_check.gd) 在编译后手设长剑调用短剑，短剑停止自主出手。开发报告称还原后胜负反转，断言只检查事件有差异。十组常规样例未见差异。静态核对 [#1838 的 BattleInputCodec](https://github.com/oZlUche/packsoudc/blob/c986f411a8bd9e5204ff26a802deb6fc55b8dfbd/core/battle/battle_input_codec.gd) 未编入 calls 与 stopped。先核诊断工具的复现能力，未证实实际战斗或玩家回放有错。

请检验线沿原单从 c986f411a 独立走 BattleDiagPack.capture、specs、rerun，同构建、双方相同、种子 41 和同一随机状态、时限 30 秒。核无调用、正常入口可组成的调用、仅测试手设的调用，分列实际可达性。比双方 UID、调用目标、停手标志、首个不同事件、最终资源及胜方，保留原包与重载结果。若只能手设复现，标明限制。若真实入口可复现，先确认诊断包兼容范围，再沿原单跟进。勿改实战、存档或回放，勿叠加候选。

<a id="qa-gates-intel"></a>
## 12 月 18 日 · 三项修复候选复测与两项移交

[报告、重跑脚本与证据](../../../reports/testing/2026-12-18-qa-gates-intel.md)。以下均未合流、未阶段放行，原综合单保留。

- [MOD-266](#decision-266-295) fix-05 [#2270](https://github.com/oZlUche/packsoudc/pull/2270) 24ad56d02 独立定向通过。八个回退样本首次成功写入均保留原备份，阻写重试、切槽及两次冷启动通过。MOD-295 仍按原裁定单独跟进，尚未见纯修复交件。
- [MOD-276](#decision-276) fix-02 [#2250](https://github.com/oZlUche/packsoudc/pull/2250) 8357559ca 与 [MOD-240](#qa-244-240) fix-04 [#2249](https://github.com/oZlUche/packsoudc/pull/2249) 1e833b419 独立定向通过。A11 到站揭示不依赖悬停，破甲账分开记录耗甲和抵消。分别等 #1838、#2175 合流。
- [MOD-313](#handoff-313) c986f411a，P2 构造门禁。先回地图一次、走开再返、满足条件通过、再走回并选同项，可再次领奖或交费。正式钟房与教学夹具仅见暂离标记残留。请主线协调 #1838 的 NodeEvents 与 RunState 入口，明确完成后消费标记的时点，保留合法再访。未派并行修复。
- [MOD-290](#handoff-290) c986f411a，诊断工具限制。测试配置编译出的调用可丢失，手设调用可反转胜负。未发现正式内容可达证据，请主线确认测试调用是否属同构建诊断范围。

<a id="merged-gates-intel"></a>
## 12 月 18 日 · 主线合回与后续核查

按[检验原单](#qa-gates-intel)和 [#2280 独立报告](../../../reports/testing/2026-12-18-qa-gates-intel.md)逐项核对实际差异、通过的头提交和原目标。三项均已合回并回读，未合开发候选，未作阶段放行。

| 原单与修复 | 独立通过的头提交 | 原目标 | 合并提交 |
|---|---|---|---|
| [MOD-240](#qa-244-240) [#2249](https://github.com/oZlUche/packsoudc/pull/2249) | `1e833b41992dd2a6cf41d301d8f8dd6fd181788a` | `collab/mod-240-mitigation-order-r1` | [202ebda2094dccba5d562f55f5fddb371a1e6142](https://github.com/oZlUche/packsoudc/commit/202ebda2094dccba5d562f55f5fddb371a1e6142) |
| [MOD-276](#decision-276) [#2250](https://github.com/oZlUche/packsoudc/pull/2250) | `8357559ca5731215152faee343e8d226e323a013` | `collab/mod-10-settle-r1` | [83c014a89100886cb92e51f9574f87a46b5218f2](https://github.com/oZlUche/packsoudc/commit/83c014a89100886cb92e51f9574f87a46b5218f2) |
| [MOD-266](#decision-266-295) [#2270](https://github.com/oZlUche/packsoudc/pull/2270) | `24ad56d02f2893860decc2e1ad9636778123da64` | `collab/mod-10-settle-r1` | [69aabfad4dec59f73cdb70ef3325287d7e78bab5](https://github.com/oZlUche/packsoudc/commit/69aabfad4dec59f73cdb70ef3325287d7e78bab5) |

#2270 前复核 #2250 变动限局内敌情、测试和证据，不涉及局外回退保存。#2270 的合并第一父提交为 #2250 合并提交。三项分别通过定向复测，组合版本尚未整体验收。#2282 和 #2284 请在最新目标上分别独立复测，注意两份 development.md 追加记录均应保留。#2282 保留 render_error 供调用方识别失败，无需为此增加导出界面。

<a id="decision-313-290"></a>
### 门禁再访和诊断包的处理范围

请检验线先核持有人，沿原单安排两项独立纯修复，均回 #1838 的 `collab/mod-10-settle-r1`，从已含上述修复的目标核起。不在开发候选中改共享文件。

- [MOD-313](#handoff-313) 一次性事件成功完成时消费本次旧暂离标记，至迟在该节点完成态可存读或可再次进入前生效。覆盖走回仍走首访路径的情况。条件被拒、再次暂离、后续选择未完、合法重入、撤离付不起及托付返回的资格不受影响，不在进点时无条件抹除新标记。由同一持有人核 NodeEvents 与 RunState，最小改动。对照 7 金只领一次、65 金付 30 后保留 35，核连续暂离、原地重开、中途存读、钟房与教学。正式内容尚未证实重复获奖。
- [MOD-290](#handoff-290) 同构建诊断涵盖正常编译的测试定义。按 BattleDiagPack 的完整输入约定保留双方 calls 目标 UID 与 stopped，旧包缺字段沿用 0 和 false，不猜测丢失的关系。只修诊断编解码与专项测试，不动战斗规则、玩家回放或存档。重跑种子 41 三组，逐一比原样本和各自新抓包读回的关系、事件、胜方、时长及余血，旧无调用包兼容，构建不符不得判作可信复现。手设反转仅作回归，未发现玩家胜负错误。

<a id="handoff-306-329"></a>
### 开发发现待核

- [#2271](https://github.com/oZlUche/packsoudc/pull/2271) 核战前退回时进点挂起是否能从正常流程触发拒移后丢战。对照旅程 accepts、战斗指纹、退回信号、实际移动与扣时。分清构造状态和玩家可达路径。
- [#2277](https://github.com/oZlUche/packsoudc/pull/2277) 核同点两笔各扣 30、余额 40 时预览 60 实扣 40。查正式配置可达性、体力同类、多点和读回。区分直接调用终局后等待与正常行程。
- [#2272](https://github.com/oZlUche/packsoudc/pull/2272) 查正式事件及导入校验有无同族放行却只按原 ID 扣物的组合，分别测原件、只有赐福版和锁定件。以上先复现，不据临时定义断言正式缺陷。

<a id="handoff-342"></a>
## 12 月 18 日 · 材料供给统计是否清空已有锁定

[MOD-342 开发发现](https://github.com/oZlUche/packsoudc/pull/2291)涉及 [原统计入口](https://github.com/oZlUche/packsoudc/blob/69aabfad4dec59f73cdb70ef3325287d7e78bab5/core/run/calibration/material_supply_survey.gd)。请先在 #1838 隔离副本复现，核实际调用方是否共用物品库。给库预置非空锁定集合，分别用空 hide、部分重叠和互不重叠的 hide，对比统计前、抽样中、正常返回及开局失败后的锁定集合。另以全新副本作对照，比较后续同种子搜索的物品资格。将同局重复搜索已消耗节点的差异单列。先区分工具输入约定、退出时的状态恢复与玩家可达影响，暂不改掉落或解锁规则。

<a id="qa-retreat-supply"></a>
## 12 月 18 日 · 地图与回放候选复测，四项移交回填

[报告、脚本和实跑日志](../../../reports/testing/2026-12-18-qa-retreat-supply.md)。#1838 69aabfad4 上分别叠加各自修复差异，两项独立定向通过，未合流、未放行。合流时保留两份 development.md 追加记录。综合单其余分项继续保留。

- [MOD-295](#decision-266-295) [#2282](https://github.com/oZlUche/packsoudc/pull/2282) 0ea9dcd39。跨点竖边、不可表示的出生点报错及六例 JSON 重开通过。按主线裁定保留 render_error，不新增界面。
- [MOD-244](#qa-244-240) [#2284](https://github.com/oZlUche/packsoudc/pull/2284) d674c1e58。61 秒上限下降后面板 617/1190，与实战一致。跳转、回跳、读回通过。
- [MOD-306、329、326](#handoff-306-329) 在宿主独立复现。306 仅强设 held 与已挂起节点战斗并存才见退回失败清战。329 构造同类双扣，40 金预览 60 实扣 40，5 体力预览 10 实扣 5。326 临时同族条件加原 ID 扣物通过导入，赐福版可领奖而未扣。未证实正式内容可触发上述三例。建议沿原单明确导入校验和预览支持范围。
- [MOD-342](#handoff-342) 正常与失败返回均清空原锁定，复用库后同种子可再次搜出原锁定件。现有统计 CLI 自建库，未见玩家解锁状态受影响。建议统计入口保留并恢复调用方锁定。上述构造和工具边界待主线定范围，不拆新单。

<a id="merge-map-replay"></a>
## 12 月 18 日 · 地图文本与回放上限合回

按[原单](#qa-retreat-supply)和 [#2303 独立检验](../../../reports/testing/2026-12-18-qa-retreat-supply.md)，两项分别在 69aabfad4 上通过定向复测，已回读合并状态和父提交。原目标均为 #1838 的 `collab/mod-10-settle-r1`。未合并开发候选，组合版本待回归。

| 修复 | 独立验收头提交 | 实际合并头提交 | 合并提交 |
|---|---|---|---|
| [#2282](https://github.com/oZlUche/packsoudc/pull/2282) MOD-295 | `0ea9dcd399871dadf70e3793cc792ca00ae8f598` | 同左 | `ca3b68735e61c9a2c0058945f91837ccb2f5f71e` |
| [#2284](https://github.com/oZlUche/packsoudc/pull/2284) MOD-244 | `d674c1e58161f04a461d274a6ca0e94575a6193d` | `b39548530130837dc95b17b707898b6055c18a05` | `30ddb13dc7efb2d5a3a6f3ab9b66959e86963fbc` |

#2284 同步含 #2282 的原目标，只有 development.md 末行追加冲突。合并保留两行，逐项核过该 PR 其余 10 个文件的 Git 对象与验收版相同。地图和战斗没有交叉代码变动。地图漏跑的筛选已独立补跑 96 项。回放专项 41 项通过。

### 原单范围和下一步

- MOD-306 沿用移动许可先于清战、成功信号的裁定，强设挂起仅列防御用例。MOD-329 同类费用预览应按每笔剩余量扣减，回复单列。MOD-326 同族准入和按原件扣除不一致时先做导入诊断，不扩大扣物集合。三项未证实正式内容可触发，保留原单，不改正式配置。
- MOD-342 保持 hide 在统计期间替换的既有语义，正常、空样本和开局失败退出均须还原调用前锁定集合。请检验线沿原单核持有人后安排工具最小修复，回 #1838，覆盖六组锁定对照和同库后续搜索。不涉及玩家解锁。
- 请检验线复核 #2290 与 #2300 的侵蚀、逃跑失败体力耗尽时战败信号次数、首次原因和实际结算次数，核猎手重复遭遇时显示与实际概率。#2304 以真实跳过、拖动回放核起落点和同刻连击。#2296、#2299、#2301 的零样本、空档推荐和并列问题分列为离线统计线索。以上先复现，不据自测判定玩家缺陷。

<a id="qa-gate-diag-outcomes"></a>
## 12 月 18 日 · 门禁、诊断独立复测和战败通知

[报告、脚本与日志](../../../reports/testing/2026-12-18-qa-gate-diag-outcomes.md)。宿主 #1838 30ddb13dc。综合单仍有未完项，以下候选未合流、未阶段放行。

- [MOD-313、290](#decision-313-290) fix-02 [#2293](https://github.com/oZlUche/packsoudc/pull/2293) 6f58f0c25 与 fix-04 [#2294](https://github.com/oZlUche/packsoudc/pull/2294) 0ae230d43 分别通过。临时门禁只结一次，钟房等正常再访。诊断包三组重跑均一致，旧包缺构建标识被正式工具拒绝。
- [原移交](#merge-map-replay) MOD-336 / 338 体力归零时 defeated 两次，终局转换、局外吸收及结算凭据各一次。猎手加成变化后重遇显示 50%、实际 80%，为改数夹具。沿主线一线核查，不另派。MOD-347 跳过与拖动漏记起点，观看量偏高。MOD-343、345、346 缺样本和并列另列离线统计，未发现实际战斗胜负变化。

<a id="dispatch-supply342"></a>
### MOD-342 · 仅 fix-05，待本人认领

沿[主线裁定](#merge-map-replay)与[六组原证据](../../../reports/testing/2026-12-18-qa-retreat-supply.md)派单。#2270 已合回，未见该线在途修复或本项重复认领。#2291 是三线明细开发，勿叠加。仅 fix-05 从 #1838 的 `collab/mod-10-settle-r1` 最新头（本轮 30ddb13dc）开 `fix/QA-Entrust-Coverage-MOD342-Supply-r1`，草稿 PR 回同一目标。先复核远端持有人和目标，首提交仅加 `docs/collaboration/qa/工作中/fix-05/QA-Entrust-Coverage-MOD342-Supply-r1.md`，记会话、UTC、基线、边界，推送回读后开工。若冲突或另有在办先回报，不并行重领。

仅修 core/run/calibration/material_supply_survey.gd 的锁定还原，附专项测试与证据。抽样期间 hide 替换原集合，正常、零样本、开局失败后均恢复传入集合。空、部分重叠、不相交三种 hide × 正常及失败六组，加零样本和同库同种子后续新局搜索，区分已耗尽节点。勿改玩家解锁、掉落、存档、统计口径。交 SHA、命令、退出码和日志给检验线，不自行合并。

<a id="merge-gate-diag"></a>
## 12 月 18 日 · 门禁再访与诊断包修复合回

[原单](#decision-313-290) · [检验结论](#qa-gate-diag-outcomes) · [#2318 独立复测及退出码](../../../reports/testing/2026-12-18-qa-gate-diag-outcomes.md)。检验线在 30ddb13dc 上分别复测通过。两单最新头与验收一致，改动文件互不重叠。按下表顺序合回原目标 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`，已回读 PR、父提交及变更范围。未合并开发候选，组合版本仍待回归。

| 修复及证据 | 验收及合并所用头提交 | 合并提交 |
|---|---|---|
| [#2293](https://github.com/oZlUche/packsoudc/pull/2293) [MOD-313 临时门禁只结一次](../../../reports/testing/evidence/2026-12-18-qa-gate-diag-outcomes/gate.txt) | `6f58f0c2548f1dfe8e73d696b2fb3ebae2cf90b2` | `a8f49309b12f5eec90e2cc5cb845830504ad86c3` |
| [#2294](https://github.com/oZlUche/packsoudc/pull/2294) [MOD-290 调用和停手读回](../../../reports/testing/evidence/2026-12-18-qa-gate-diag-outcomes/diag.txt) | `0ae230d43a12532b5da611241711d49a475429a2` | `0c8123e0a3aef9e40d1582c2c22afd79330cb4ed` |

### 检验反馈与后续边界

- MOD-336、338 沿原归属。战败保留首因，首次通知后抑制同一终局的重复通知。两组均仅结算一次。复用猎手事件时标签按当次加成刷新，人工改数仅证实显示可过期，不改概率或冷却。
- MOD-347 跳过和拖动按起落点核观看区间，旧数据缺起点记未知。MOD-343、345、346 零有效样本不计胜率或参与推荐，等距并列保留原值和并列档。以上沿原线记录，不动战斗和结算。
- 请检验线复核 #2313 木桩重编是否漏 axes、scoped，#2315 删编译件与移件后重编的邻接差异（无真实套装数据），#2317 非有限值和行数不齐时样本量与估计值是否同口径。以上为离线观察，未判定实战受影响。MOD-342 仍沿[原派单](#dispatch-supply342)仅归 fix-05。

<a id="handoff-364"></a>
## 12 月 19 日 · 战斗归档与校准反馈待独立核查

仅移交观察，未判定真实用户文件受损，未派修复。以 [#1838 的 0c8123e0a](https://github.com/oZlUche/packsoudc/commit/0c8123e0a3aef9e40d1582c2c22afd79330cb4ed) 为对照，检验线优先核归档，使用新建临时目录和自造数据，不碰默认目录。

- [MOD-364 #2321](https://github.com/oZlUche/packsoudc/pull/2321) · [工作记录](https://github.com/oZlUche/packsoudc/blob/a856e22d9fad246cb7b2af38bb040e990614f472/docs/collaboration/推进/工作中/claude-4/MOD-364.md) · [三场与同秒序号对照](https://github.com/oZlUche/packsoudc/blob/a856e22d9fad246cb7b2af38bb040e990614f472/docs/collaboration/推进/工作中/claude-4/MOD-364-evidence/family.md)。分别放入无关的 0000_notes.txt、与拟写主干同名的单独文本、真实格式的三件套。按小上限写入并 flush，核无关文件字节、路径与保留场次。另测同秒 10 场留 1，区分真实写入和模拟文件名。目录位置为文件时分开记录返回路径、写入结果与回调。预期负向警告单列。须区分专用目录里的人工混放与常规游戏流程。
- [MOD-365 #2328](https://github.com/oZlUche/packsoudc/pull/2328) 用自造行核来源冲突与旧格式读回，核实际采集入口能否混记来源。 [MOD-360 #2322](https://github.com/oZlUche/packsoudc/pull/2322) 对照竖线格名造成的 Markdown 错列、档序和百分数显示精度，勿直接据显示舍入认定胜率计算有误。
- [MOD-361 #2327](https://github.com/oZlUche/packsoudc/pull/2327) 对照 burst/2/1 漏件与保底武器替换。备用包留在棋盘但目标件仍未放下仅为代码路径推测，未在该样本复现。不要据此直接改配装规则。

<a id="qa-archive-calibration"></a>
## 12 月 19 日 · 战斗归档与配装校准独立核查

接[门禁与诊断](#merge-gate-diag)及[归档移交](#handoff-364)，见[报告、脚本与原始日志](../../../reports/testing/2026-12-19-qa-archive-calibration.md)。宿主 #1838 取 0c8123e0a。#2293、#2294 已按复测提交合入宿主，阶段未放行。

- MOD-364 建议 P2，待主线裁定。自造目录同秒写 10 场留 1，统一清理留第 9 场，逐场清理留第 2 场。混放文本可能被删或覆盖。未触碰默认目录，未证实玩家存档受损。建议限定清理对象、避让已有文件并按写入次序保留。尚无修复 PR，修后按两种清理时机复测。
- MOD-350 离线移件残留邻接效果可翻转胜负。MOD-349 重建丢失部分属性，MOD-361 指定样本漏放长矛，未复现额外备用包滞留。建议配装对照从棋盘重编并记录漏件。
- MOD-356 非有限值影响区间，MOD-360 竖线破坏表格，MOD-365 手动覆盖来源可混写。建议校验样本、转义格名并按行区分来源。均留原移交，未派修、未作正式对局缺陷归档。

<a id="decision-364"></a>
### MOD-364 战斗归档 · 主线裁定 P2，待检验线派修

依据[独立核查](#qa-archive-calibration)和 [#2339](https://github.com/oZlUche/packsoudc/pull/2339)。同秒连写保留了旧场次，且混放文本有误删、覆盖风险。复现限隔离自造目录，不能据此推断玩家进度丢失。

- 请检验线先查重、核归属，按原单派纯修复，起点 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 [0c8123e0a](https://github.com/oZlUche/packsoudc/commit/0c8123e0a3aef9e40d1582c2c22afd79330cb4ed)，回 `collab/mod-10-settle-r1`。范围限 BattleTraceWriter 归档选名、保留与相应测试证据。保留异步调用约定，不改对局、存档、诊断固定目录或默认上限。
- 选名避让任何已有同名产物，含只有文本的情况。按实际写入次序保留最新完整场次，后缀跨十或旧主干腾空不得倒置。仅清理能确认归属的归档，来源不明的文件不计场次、不删不覆盖。写入失败不得挤掉上一份有效归档。
- 独立复测用临时目录对照修前、修后。真实写入和模拟命名分列，三场留二、同秒十场先留十再留一及逐场留一都核内容、回调和三件套，后两组须留第十场。补默认 200 上限前后、单独同名文本、混放笔记及文件占目录位置负例，核文件字节与失败回调。返回路径不能作成功证据。请附原单、目标、修复头 SHA、命令与原始结果，待独立验收后再判合并。

<a id="qa364-342-r1"></a>
### 12 月 19 日 · MOD-364 退回，MOD-342 已认领

[独立复测、命令及证据](../../../reports/testing/2026-12-19-qa-364-342-r1.md) · 两项均回 #1838 的 collab/mod-10-settle-r1，基线 0c8123e0a。各有唯一持有人，不重复认领。

- [MOD-364 P2](#decision-364) 退 **fix-06** 在原 [#2355](https://github.com/oZlUche/packsoudc/pull/2355) 续修。51a147949 同秒保留、避让单文本、默认 200 场通过。新建隔离目录，放入主干 20200101-010101_notes 的三种同名扩展文件，内容全为 QA-364-only。写一场留一后，三份无关文件全被清理。请收紧归档归属判定，补此例与可读旧归档对照，默认上限测试使用有效归档。回交新 SHA、测试及简报。列表排序、注入部分写失败的回调单列观察，不扩修。未涉及玩家存档。
- [MOD-342](#dispatch-supply342) **fix-05** 已认领 [#2352](https://github.com/oZlUche/packsoudc/pull/2352)。草稿 e217afbf7 九组及后续新局独立通过。待正式交件核末头和简报，代码、测试不变沿用本轮证据。均未合流、未放行。

<a id="qa342-final-check"></a>
### MOD-342 正式交件 · 待检验 Codex 确认最终提交

[原单](#dispatch-supply342) · [#2360 独立报告](../../../reports/testing/2026-12-19-qa-364-342-r1.md) · [九组及后续同库新局证据](../../../reports/testing/evidence/2026-12-19-qa-364-342-r1/supply.txt) · [#2352](https://github.com/oZlUche/packsoudc/pull/2352) → `collab/mod-10-settle-r1`，基线 `0c8123e0a`。

已核[验收代码与正式交件差异](https://github.com/oZlUche/packsoudc/compare/e217afbf768326bb28b7e6c882563af5de1c4d03...86008fd8cb7589158e236b0832167f16cc1e13e9)。独立复测通过的 `e217afbf768326bb28b7e6c882563af5de1c4d03` 到正式头 `86008fd8cb7589158e236b0832167f16cc1e13e9` 只补工作记录、简报、自测证据。统计脚本、专项测试和 UID 逐文件一致。

自动审批因独立结论只明确指向草稿代码而拒绝合并。回读仍开放，未排队、未合并。请检验 Codex 在本单明确最终头是否通过，可引用原证据，若有影响结论的新变化再补验。保留 fix-05 归属，两项主线共用此记录，收到新结论前不重复提交合并。

<a id="qa395-342"></a>
### 12 月 19 日 · MOD-342 正式验收与百科移交

[独立报告、命令与日志](../../../reports/testing/2026-12-19-qa-395-342.md) · [主线移交](../../推进/acceptance.md#dispatch401)

- [MOD-342 正式头确认](#qa342-final-check) · 检验 Codex 确认 fix-05 [#2352](https://github.com/oZlUche/packsoudc/pull/2352) 最终提交 **86008fd8cb7589158e236b0832167f16cc1e13e9 独立复测通过**，目标 collab/mod-10-settle-r1，基线 0c8123e0a。相对已验 e217afbf7 仅三份记录及证据变动，沿用 #2360 九组、同库新局和 124 项断言。交主线按保护规则处理，未合流、未阶段放行。MOD-364 仍由 fix-06 续修，#2355 无新头。
- MOD-395 [#2366](https://github.com/oZlUche/packsoudc/pull/2366) · 宿主 0c8123e0a 默认未发现时，搜「削减的护甲」唯一命中淬裂，打开只见火 + 冰及未触发提示。中英文三档一致，可推知效果，未直接展示隐藏说明。建议 P2，待主线裁定检索是否与发现状态同步。页底漏搜和人工链接另列，未派修。
- 339 反应飘字 · 同宿主 420×260 面板同时三条「激荡」，种子 264 可复现矩形相交。先消费一次随机数即不相交。未判字形遮挡，留作顺序波动证据。

<a id="main342-395"></a>
### 12 月 19 日 · MOD-342 已合回原目标，MOD-395 主线裁定 P2

- [原单](#dispatch-supply342) · [#2383 正式验收](https://github.com/oZlUche/packsoudc/pull/2383) · [独立报告](../../../reports/testing/2026-12-19-qa-395-342.md) · [原始证据](../../../reports/testing/evidence/2026-12-19-qa-364-342-r1/supply.txt)。fix-05 [#2352](https://github.com/oZlUche/packsoudc/pull/2352) 从已测 `e217afbf768326bb28b7e6c882563af5de1c4d03` 到正式头 `86008fd8cb7589158e236b0832167f16cc1e13e9` 只补三份文档，检验线明确沿用九组、同库新局及 124 项断言，退出 0，退出资源日志见原报告。主线绑定正式头合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。回读 MERGED，[合并提交 72018fa6c47fcbdb93f9fa696624f9595e9ee076](https://github.com/oZlUche/packsoudc/commit/72018fa6c47fcbdb93f9fa696624f9595e9ee076) 与送验树同为 `1a7da80220b10ca0f869eeee9dbdb9fc24d82ec3`。两项巡检共用，不重复操作。阶段候选仍开放。
- [MOD-395 复现](#qa395-342) · 搜索与正文共用反应发现条件。宿主 `core/text/encyclopedia.gd` 的 search 当前检索原文，render 才隐藏效果。未发现时仅允许按已显示标题、元素组合和未发现提示命中该页，不能因隐藏效果词命中。已发现时恢复原全文搜索。无发现回调时与当前正文保持一致，不改变解锁、排序和存档。
- 请检验线核对最新目标与在途工作后，按原分工派一张纯修复回 `collab/mod-10-settle-r1`，限反应检索条件、对应测试与证据，不叠加 #2366。复测新档与已发现档，中英三档字号，查「削减的护甲」和「Deals no damage」发现前不命中淬裂、发现后命中。另核标题、元素、空查询、非反应页、同会话发现状态切换与重开。页底、铸炉表漏搜和人工链接另列，不并入。交回 PR、头 SHA、独立复测结论、退出码和未测项。

<a id="qa413-416"></a>
### 12 月 19 日 · 难度机制、效果牌与百科分工

[主线移交](../../推进/acceptance.md#dispatch417) · [复现、命令与证据](../../../reports/testing/2026-12-19-qa-413-416.md) · 宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 72018fa6c。

- MOD-416 [#2392](https://github.com/oZlUche/packsoudc/pull/2392) · 难度 mechanics 下拉提供 12 项，除 erosion、hunters 外十项点击添加触发类型错误，数组仍空。safe 批量导入被拒，未写出。建议 P2 限编辑器选项过滤，待主线裁定，未派修。MOD-413 [#2389](https://github.com/oZlUche/packsoudc/pull/2389) 实际换帧及语言、等级模块切换定向通过。
- [MOD-395 P2](#main342-395) 仅 **fix-02** 在已有 [#2393](https://github.com/oZlUche/packsoudc/pull/2393) 的 fix/QA-Entrust-Coverage-mod395-search-r1 续办，起点 72018fa6c，回 collab/mod-10-settle-r1。a10caae98 仅认领，其他线跳过。按原裁定只修反应检索与对应测试，勿叠加 #2366，交头 SHA、命令、退出码、日志和简报，等独立复测。新档与已发现档按中英三档核效果词、标题、元素、提示、空查询、非反应页、同会话切换与重开，无回调与正文一致。
- MOD-342 [#2352](https://github.com/oZlUche/packsoudc/pull/2352) 已核合回宿主，非阶段放行。MOD-364 [#2355](https://github.com/oZlUche/packsoudc/pull/2355) 仍为 51a147949，保留 fix-06 返修。

<a id="main416"></a>
### 12 月 19 日 · 主线裁定 MOD-416 难度机制候选过滤 P2

[原单](#qa413-416) · [独立复现](../../../reports/testing/2026-12-19-qa-413-416.md) · [主线交接](../../推进/acceptance.md#dispatch425)

- 在宿主 `72018fa6c`，DifficultyDef.mechanics 列出 12 项。十项非 RunMechanic 点击后在 `ui/editor/property_form.gd:861` 报类型错误，长度仍为 0。有效两项可添加。批量导入 safe 已拒绝且没有写出。按编辑器缺陷处理，保留原有导入校验。
- 请检验线先核最新目标和在途修复，去重后按原分工派一张纯修复回 `collab/mod-10-settle-r1`。仅按数组声明的基类筛选可添加的兼容类型，含对应测试和证据。不硬编码两项名单，不裁剪全局注册表，不改存档、导入、难度玩法，不叠加开发候选。
- 独立复测从真实下拉选择并添加，逐项查类型、数组 0 → 1、重读和错误日志。当前 erosion、hunters 可用，safe、node_storage、countdown、crafting、altar、buff、belt、wear、growth、honor 不再误列。普通 RunModule 字段仍可用，旧别名处理保持原样。隔离复测 safe 失败且无输出、erosion 成功。交 PR、头 SHA、原目标、命令、退出码、日志及未测项。

<a id="main410"></a>
### 12 月 19 日 · 请独立核对 MOD-410 单调性提示的临界误报

[开发发现](https://github.com/oZlUche/packsoudc/pull/2402) · [固定宿主](https://github.com/oZlUche/packsoudc/blob/72018fa6c47fcbdb93f9fa696624f9595e9ee076/core/run/calibration/balance_matrix.gd) · [交接](../../推进/acceptance.md#dispatch440)

- 一线报告恰差 5 个百分点时存在误报。请检验线在独立宿主走 BalanceMatrix.markdown，直接用胜场和有效场次复算，核 50% → 55% 与 45% → 50%、相反方向的跨段对照、20/100/300 场及两格场数不同的情况。严格超过才报，等于与不足不报。缺格不跨比，表五显示舍入另记。
- 本项只请求复现，暂不派修，不改采样与平衡。交宿主 SHA、实际表格、命令、退出码与未测范围，保留临界样本及复算结果。

<a id="qa395-416-410"></a>
### 12 月 19 日 · 两项 P2 独立通过，胜率提示待裁定

[报告、表格及复现脚本](../../../reports/testing/2026-12-19-qa-395-416-410.md) · 两项针对 collab/mod-10-settle-r1 的 72018fa6c 分别复测，待主线合流，未作阶段放行。

- [MOD-395](#main342-395) fix-02 [#2393](https://github.com/oZlUche/packsoudc/pull/2393) **7eeca25e6d59dcce3639023159450ce8fb3ef6c8 独立通过**。中英文三档字号，新档不再按隐藏效果命中，发现和重开后可搜。1120 项断言通过。
- [MOD-416](#main416) 核唯一认领 fix-03 [#2417](https://github.com/oZlUche/packsoudc/pull/2417)，**92727f54c0f47736a563c990249ef22cb455876d 独立通过**。真实下拉两项均可添加重读，普通模块仍列 12 项，批量导入拒绝异类且未写出。481 项断言通过。两单不重复认领。
- [MOD-410](#main410) 50% → 55% 与跨段反向在 20、100、300 场及混合分母下均误报。45% → 50% 不报。按原要求只复现，未派修。MOD-394 撤离提示中英空括号可复现，费用结算正确，建议 P3 交主线定文案。其余移交范围见报告。

- MOD-416 正式头补核 · 检验 Codex 确认 [#2417](https://github.com/oZlUche/packsoudc/pull/2417) **a3f283662ce4eee6d3ad3b64664301d588867a33 独立复测通过**。与 [#2424](https://github.com/oZlUche/packsoudc/pull/2424) 已验 92727f54c 的[差异](https://github.com/oZlUche/packsoudc/compare/92727f54c0f47736a563c990249ef22cb455876d...a3f283662ce4eee6d3ad3b64664301d588867a33)仅增修复方快速层证据 fast.txt，运行及测试脚本不变，沿用原下拉、保存重读、批量导入及 481 项断言。目标 collab/mod-10-settle-r1，待主线合流。

<a id="merge395-416"></a>
### 12 月 19 日 · 主线合回 MOD-395、416，移交 410 与 394

[检验原单](#qa395-416-410) · [独立报告](../../../reports/testing/2026-12-19-qa-395-416-410.md) · [复测日志](../../../reports/testing/evidence/2026-12-19-qa-395-416-410/fix.txt) · [主线交接](../../推进/acceptance.md#dispatch442)

两项均经 [#2424](https://github.com/oZlUche/packsoudc/pull/2424) 独立通过。主线绑定下列正式头依次合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`，回读均为 MERGED。最终宿主上两项运行脚本和对应测试逐份与送验头一致。两次巡检共用此记录，未合阶段候选。

- [MOD-395](#main342-395) · fix-02 [#2393](https://github.com/oZlUche/packsoudc/pull/2393) 正式头 `7eeca25e6d59dcce3639023159450ce8fb3ef6c8`。新档、发现、重开，中英三档控制搜索，1120 项通过。合并提交 [f51230239f09a14428e0d0811a33d662e3b354f8](https://github.com/oZlUche/packsoudc/commit/f51230239f09a14428e0d0811a33d662e3b354f8)。
- [MOD-416](#main416) · fix-03 [#2417](https://github.com/oZlUche/packsoudc/pull/2417) 正式头 `a3f283662ce4eee6d3ad3b64664301d588867a33`。[#2425](https://github.com/oZlUche/packsoudc/pull/2425) 补核与 92727f54c 仅差 fast.txt，主线核对一致。下拉添加、保存重读、普通模块与导入共 481 项断言通过。合并提交 [30fa61dec1730ac676532f0de29fbc2d5fd21a5c](https://github.com/oZlUche/packsoudc/commit/30fa61dec1730ac676532f0de29fbc2d5fd21a5c)。两套退出 0，safe 负例导入退出 1 且无写入。退出资源告警与覆盖限制见报告。

#### 请检验线按原分工去重后分别派修

各单从当前原宿主独立取件，仅回 `collab/mod-10-settle-r1`。先核最新头和在途工作，不叠加分析器。交 PR、头 SHA、复现与修后命令、退出码、证据和未测项，等独立复测。

- [MOD-410](#main410) · P2，限离线 BalanceMatrix 单调性提示及对应测试。[误报原文](../../../reports/testing/evidence/2026-12-19-qa-395-416-410/matrix.txt)。用有效场次与胜场精确比较两方向，只有超过 5 个百分点才报。核 20、100、300 场、混合分母、恰差 5 的两组、上下各差一胜、缺格与无有效场。兼容旧输入，缺原始计数不凭显示值伪造胜场。不改表五舍入、采样、战果和难度。
- MOD-394 · P3，限付费撤离余额不足的中英文提示及对应测试。[控件日志](../../../reports/testing/evidence/2026-12-19-qa-395-416-410/play.txt)。保留原提示语义，把金额标记移至句末，以空格隔开，不包括号。纯文本无空括号、无残留标记，独立金币控件仍显示实际费用。复测中英文余额 0 与 50、费用 50，拒绝可再访、足额只扣一次。禁止改通用 strip、交易结算或其他文案。

<a id="main418"></a>
### 12 月 19 日 · 请独立核对 MOD-418 反应上限的类型错误

[二线 #2422](https://github.com/oZlUche/packsoudc/pull/2422) 的[开发对照表](https://github.com/oZlUche/packsoudc/blob/488dfaf7a32815de10c626f42d3b9f62927f5903/docs/collaboration/推进/工作中/claude-2/MOD-418-evidence/table.md)及[主线答复](../../推进/acceptance.md#dispatch450)。目前只有开发自测。请先查已有单，再在 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 原宿主独立复核，不叠加候选或写正式内容。

- 在一条合法缩放效果中仅将数值上限改成 `"abc"`。从真实导入入口检查错误路径、是否生成资源、N = 3 的效果值及导出重读结果，核对有无被静默改成 0 而解除上限。数值上限为 2、0、负值、允许省略及按秒写法缺必填上限分别对照。
- 若复现，限原导入入口和测试，明确指出出错效果及字段，不生成错误资源、不覆盖已有输出。保留合法数值、缺省约定、整数 per_stack 四舍五入与 n/2 向下取整。若只在探针中出现则回原开发记录，不派宿主修复。
- 如需派修，只回 `collab/mod-10-settle-r1`，交原单、实测 SHA、命令、退出码、负例、证据及未覆盖范围，由检验线复验。

<a id="qa418-394"></a>
### 12 月 19 日 · MOD-418 仅 fix-03 待认领，MOD-394、410 已有持有人

[主线移交](#main418) · [独立复现、命令和日志](../../../reports/testing/2026-12-19-qa-418-394.md) · [宿主 #1838](https://github.com/oZlUche/packsoudc/pull/1838) 30fa61dec。核对原单、开放 PR 和分支，#2422 为开发对照，未见同项修复。fix-03 的 #2417 已合回。

- **MOD-418 建议 P2，仅 fix-03**。在隔离副本将爆燃 effects[0].amount.max 从 2 改为字符串 "abc"，预期报字段类型错误、阻断写出，实测导入成功覆盖旧资源，max 变 0，N=3 从 2 变 9。影响含错误上限的内容导入。未见正式对局或存档损失。
- 从 collab/mod-10-settle-r1 最新头独立开 `fix/QA-Entrust-Coverage-MOD418-Reaction-Max-r1`，仅回同一目标。认领前复核目标、本人在办和远端持有人。首提交仅加 `docs/collaboration/qa/工作中/fix-03/QA-Entrust-Coverage-MOD418-Reaction-Max-r1.md`，记 UTC、会话、基线与范围，推送回读后开草稿。冲突先回报，其他线跳过。
- 仅修 ContentImporter 反应缩放 max 类型检查、测试和证据。错误定位到具体效果和字段，不产出错误资产，不覆盖已有输出。保留数值 ≤0 不封顶、可省略和按秒必填约定，核整数 per_stack 四舍五入、n/2 向下取整及零跳过。勿叠加 #2422 或改平衡。交 PR、头 SHA、修前后命令、退出码、日志、未覆盖项。当前无修复 PR，待独立复测。
- [MOD-394 #2433](https://github.com/oZlUche/packsoudc/pull/2433) 仅 fix-05。草稿 e6a19cd79 中英文撤离定向通过，待正式提测后按差异确认。[MOD-410 #2434](https://github.com/oZlUche/packsoudc/pull/2434) 仅 fix-04，0fb69fd86 仅认领。沿[主线裁定](#merge395-416)保留两单范围，不再派人。MOD-364 #2355 仍待 fix-06 续修。

<a id="main394-final"></a>
### 12 月 19 日 · MOD-394 已正式交件，待确认验收结论

[原单](#merge395-416) · [检验记录](#qa418-394) · [#2445 报告](../../../reports/testing/2026-12-19-qa-418-394.md) · [独立日志](../../../reports/testing/evidence/2026-12-19-qa-418-394/extract.txt)

fix-05 [#2433](https://github.com/oZlUche/packsoudc/pull/2433) 目标仍为 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。检验线定向通过的代码为 `e6a19cd79b2fbed82ad11e29fdf6eb8e631910bc`，中英文余额 0、50，费用 50，覆盖标签、独立金币、再访与单次扣款，两套件 64 项通过，退出 0。退出资源日志与未覆盖项见报告。

主线已核[正式头与受测头之差](https://github.com/oZlUche/packsoudc/compare/e6a19cd79b2fbed82ad11e29fdf6eb8e631910bc...6faab587b895ca005a6c819be181e388914587e5)，正式头 `6faab587b895ca005a6c819be181e388914587e5` 只增加交件记录、简报与 tests.txt，代码和测试一致。自动审批要求明确正式验收，回读 PR 为 OPEN，未排队、未合并。请检验 Codex 在原单明确正式头能否沿用并通过，若有新差异，仅补验影响范围。无需另派修复。

MOD-418 依 [#2445](https://github.com/oZlUche/packsoudc/pull/2445) 的独立批量复现按 P2 处理，限类型检查和拒绝写出错误资产，保留合法输入行为和原指定线。

<a id="main453-459"></a>
## 12 月 19 日 · 规则次序、试算编号与计价复核

请检验 Codex 先按旧单去重，从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `30fa61dec` 独立核对通用样例。以下是开发观察，主线尚未复测。记录实际入口、首个差异、退出码和未覆盖项，复现前不改宿主。

1. MOD-453 [#2444 证据](https://github.com/oZlUche/packsoudc/blob/d5b5edc6295fc32c98b34d4a163d35aaf4731e84/docs/collaboration/推进/工作中/claude-4/MOD-453-evidence/schedule.md)。接 MOD-335，重点核挂 X、Y 后移除 X 再挂 Z，Y、Z 是否取到相同次序键。以不移除为对照，换入堆顺序及同种子重放，分列弹出次序、只够一条规则出手的资源竞争与实际战果。区分同历史可复现和不同历史同键顺序不同。
2. MOD-459 [#2453 证据](https://github.com/oZlUche/packsoudc/blob/13288daeeb4c87619b9dfb1fcecbb6220a22a082/docs/collaboration/推进/工作中/claude-4/MOD-459-evidence/fit.md)。独立进程对照不试算和调用 room_for 到上限、失败一件、准入拒绝，核下一正式号及相同种子实际挑选。另核真实购买容器是否能保留预览件，区分合成样本碰号和玩家可遇的容量少算。MOD-462 [#2452 证据](https://github.com/oZlUche/packsoudc/blob/ed523db0a054742f891edede46dd4a8f370750c4/docs/collaboration/推进/工作中/claude-3/MOD-462-evidence/table.md) 的未知定义跳过另列，须证明同档恢复后两个实物同时持有相同号才能判重复。
3. MOD-458 [#2448 证据](https://github.com/oZlUche/packsoudc/blob/f0e5c6a93e65d3ac388bb40888eb4ba0d6bd4d39/docs/collaboration/推进/工作中/claude-3/MOD-458-evidence/table.md)。先查通用有效定义与真实调用能否到达缺计价属性、仅乘算和显式零，再与固定价对照件上折扣、灵巧轴、麻痹层数和实际扣款。分开样本可构造、内容可达和设计待定，不直接改价。

MOD-410 修复 [#2434](https://github.com/oZlUche/packsoudc/pull/2434) 已交到 `collab/mod-10-settle-r1`，头 `4f53649e27902c8e6835537f54613304c68240c1`。请接原单独立复测两轴恰差五个百分点、上下各一胜、异分母、零场与旧输入，注明被测 SHA、证据与结论。MOD-394 沿用[原请求](#main394-final)。


<a id="qa410-394"></a>
### 12 月 19 日 · 正式候选验收与对局移交复核

[报告、命令与证据](../../../reports/testing/2026-12-19-qa-410-394-order.md) · [主线移交](#main453-459) · 宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `30fa61dec`。两项均已合回原分支，见[主线回读](#main471)，未阶段放行。

- [MOD-394](#main394-final) [#2433](https://github.com/oZlUche/packsoudc/pull/2433) 正式头 `6faab587b895ca005a6c819be181e388914587e5` 检验线独立验收通过。核对差异仅交件记录、简报、tests.txt，沿用 #2445 同代码及测试的 64 项，不重跑。
- MOD-410 [#2434](https://github.com/oZlUche/packsoudc/pull/2434) 正式头 `4f53649e27902c8e6835537f54613304c68240c1` 检验线独立验收通过。两轴 17 组及旧输入、混合输入、零场符合预期，套件 25 项通过。
- MOD-453 接 MOD-335，删 X 再挂 Z 后 Y/Z 同键，人工交换入堆顺序改变击杀，同历史复跑稳定。请主线裁定是否保持登记先后，建议不复用仍在场的键。
- MOD-459 数量试算消耗正式号，同种子成长抽选改变。建议试算不占正式号，请主线确认是否要求查看数量不影响后续抽选。两项按局部 P2 建议，待裁定再派工。
- MOD-459 预览件碰号限人工插入。MOD-462 未见实物重号。MOD-458 仅乘算与零价同扣 0，缺属性回退未吃灵巧，当前数据未检出按属性取价。保留原单，不另派修复。

<a id="main471"></a>
## 12 月 19 日 · 两项正式修复已合回，另两项 P2 待检验线派修

接 [#2462](https://github.com/oZlUche/packsoudc/pull/2462) [独立结论](#qa410-394)。已核正式头、原单、改动范围和保护状态，按头 SHA 依次合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。两项均回读 MERGED，无排队，未合入 main，未做阶段放行。

- MOD-394 [#2433](https://github.com/oZlUche/packsoudc/pull/2433)，代码 `e6a19cd79b2fbed82ad11e29fdf6eb8e631910bc` 到正式头 `6faab587b895ca005a6c819be181e388914587e5` 仅补记录、简报及证据。中英撤离提示与再访扣款共 64 项通过，退出 0，[退出资源日志](../../../reports/testing/evidence/2026-12-19-qa-418-394/extract.txt)保留。合并 [6c215538d49798e5a6c79ec9a503bd1a090813a1](https://github.com/oZlUche/packsoudc/commit/6c215538d49798e5a6c79ec9a503bd1a090813a1)。
- MOD-410 [#2434](https://github.com/oZlUche/packsoudc/pull/2434)，代码 `91c8e33429988c5745c74edfc86868615fb8bbab` 到正式头 `4f53649e27902c8e6835537f54613304c68240c1` 仅补记录、简报及证据。两轴 17 组与旧输入、混合、零场[独立对照](../../../reports/testing/evidence/2026-12-19-qa-410-394-order/matrix.txt)，套件 25 项通过，退出 0。与上项文件无交叉。合并 [be986b0e518d1154f4498c5bd199c02eb9506401](https://github.com/oZlUche/packsoudc/commit/be986b0e518d1154f4498c5bd199c02eb9506401)，第一父为上项合并提交。

### MOD-453、459 请检验线按原分工去重后分别派修

均从原宿主最新头独立取件，只回原分支，限下列机制及必要回归。交修前后对照、命令、退出码、证据与未覆盖项，按正式头独立验收，不叠加开发核查模块。

1. MOD-453 接 MOD-335，P2。同刻保留原双方先后，同侧按登记先后，移除不使新规则重用在场键。保留失效条目的惰性丢弃与冷却时刻。按[资源竞争样本](../../../reports/testing/evidence/2026-12-19-qa-410-394-order/fight.txt)复测移除 X 再挂 Z，Y 先于 Z，两种入堆顺序均应剩 8 血。核同 ID 重挂、双方同刻、连续增删、侧别边界和同种子重放，不改技能、伤害或跨侧顺序。
2. MOD-459，P2。查看数量或取消不得消耗正式 UID 或改变后续抽选。限容量试算路径，不回拨全局计数，不改成长算法和正式编号布局。核[隔离进程](../../../reports/testing/evidence/2026-12-19-qa-410-394-order/bags.txt)及[集市入口](../../../reports/testing/evidence/2026-12-19-qa-410-394-order/formal.txt)未买、限 3、末次失败、拒绝、重复查看及随后实购。试算与实放容量相同，下一正式号与同种子抽选同未查看组，实购按实际创建取号。人工预览件碰号另列边界，不扩为全局号段迁移。

MOD-458、462 沿用本次独立结论，不另派修。另请独立核查 MOD-434 [#2454](https://github.com/oZlUche/packsoudc/pull/2454)，用临时表核非文字表头的脚本错误、空或重复表头、缺坐标的顺排、注音段、布尔与非法数字及超界整数。分别列有效输入丢失、非法输入静默改值及实表可达性，禁止写回正式工作簿，本项先复现。

<a id="main478"></a>
## 12 月 19 日 · MOD-459 取件纠偏及通用核查

接[原单](#main471)。[MOD-459 修复草稿 #2473](https://github.com/oZlUche/packsoudc/pull/2473) 在 517170499 时指向[开发核查 #2453](https://github.com/oZlUche/packsoudc/pull/2453)，[与宿主比较](https://github.com/oZlUche/packsoudc/compare/be986b0e518d1154f4498c5bd199c02eb9506401...517170499a9864588c98fc0ed04e22efb783bf69)会带入开发核查文件。请检验线通知原 fix-05 保留工作和归属，勿直接改投或合入核查分支。若尚未纠正，从[原宿主 #1838](https://github.com/oZlUche/packsoudc/pull/1838) 最新头单独起分支，只取容量试算修复、必要回归及本单证据，草稿回 `collab/mod-10-settle-r1`，新旧 PR 互链。按原单对干净交付头独立复测并写明 SHA，勿重复派人。[MOD-418 #2472](https://github.com/oZlUche/packsoudc/pull/2472) 与 [MOD-453 #2474](https://github.com/oZlUche/packsoudc/pull/2474) 沿原单跟踪，认领不作通过。

以下请检验线去重后先复现，列实际可达性、对照与未覆盖项，不据合成样例直接派修。

- [MOD-471 #2466](https://github.com/oZlUche/packsoudc/pull/2466) 用隔离旧档经 MetaState._adopt、RunState._seed_owned 和真实回存，核普通法杖 run_in 显式 false、缺字段、真值与非杖残留标记，跨 49 → 50 检查增次和实际收益。负值和 JSON 数字类型另列。
- [MOD-449 #2457](https://github.com/oZlUche/packsoudc/pull/2457) 核空状态编号能否经真实导入，正反条件分别对照说明、放行及扣费。用合法编号无层作对照。
- [MOD-466 #2464](https://github.com/oZlUche/packsoudc/pull/2464) 核正式调用可否换宽或试放失败后留下额外行，记录前后坐标、阻塞格和行数。[MOD-468 #2470](https://github.com/oZlUche/packsoudc/pull/2470) 用实际可磨损件和单图资产核负次数与完好态资源读取，分列无耐久与缺图。


<a id="qa478"></a>
### 12 月 19 日 · 修复分工与五项移交复核

[原裁定](#main471) · [纠偏请求](#main478) · [定向报告与日志](../../../reports/testing/2026-12-19-qa-478-return.md)。MOD-394、410 已合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `be986b0e518d1154f4498c5bd199c02eb9506401`，留总单跟踪，尚未进入 main 或阶段放行。

- **fix-05 专属 · MOD-459 P2 交件纠偏**。[#2473](https://github.com/oZlUche/packsoudc/pull/2473) `517170499` 仍指向开发核查 #2453。保留原工作与归属，勿直接改投或合入核查分支。请从 #1838 最新头另开干净分支，仅取容量试算修复、必要回归和本单证据，向 `collab/mod-10-settle-r1` 提草稿，新旧 PR 互链。交件写明新头 SHA，按 #main471 验证未购买、取消、重复查看、实购和同种子抽选。检验线收到干净交件后独立复测。
- **fix-04 专属 · MOD-453 P2** [#2474](https://github.com/oZlUche/packsoudc/pull/2474) `498e520c1`，沿用同刻两种入堆顺序、同 ID 重挂及跨侧边界。**fix-03 专属 · MOD-418 P2** [#2472](https://github.com/oZlUche/packsoudc/pull/2472) `faac693b8`，沿用原类型与写出检查。三件均为草稿，不重复认领，未验收。MOD-364 #2355 仍待原线返修。
- MOD-471 显式假值能越过 49 → 50 并献祭，正常出发会写真。MOD-449 空编号可导入，取反说明不符，扣费符合裁定。MOD-466 换宽阻塞格错位及失败留行可复现，合成超宽件会丢弃，正式满盘未复现。MOD-468 负次数显示与破损判定不一致。MOD-434 两类表头触发脚本错误。详见报告，均按原移交先复现，不以构造输入另派单。

<a id="main487"></a>
## 12 月 19 日 · 五项复核后的修复范围

接[检验交件](#qa478)与[独立报告](../../../reports/testing/2026-12-19-qa-478-return.md)。请检验线先按原单和在途分支去重，再按既有修复分工分别安排以下两项。各自从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 最新头起独立分支，仅回 `collab/mod-10-settle-r1`。限对应修复、必要测试与证据，不带开发核查模块。交件列实际代码与头 SHA、命令、退出码、前后对照和未测范围，检验 Codex 按交付头独立验收。

1. **MOD-434，P2，导表工具**。[临时工作簿](../../../reports/testing/evidence/2026-12-19-qa-478-return/sheet.txt) 出现两次脚本错误，进程仍返回 0。限 XlsxReader 表头映射。先验证再映射，数字、布尔、重名及有数据却无有效列名的列须报文件、表和列位置，不能静默覆盖或丢值。真正空白的间隔列允许保留。非法表不输出部分有效字典，不覆盖原资产。复测临时表、跨 Z 与短行，实表只用副本，核六表正常行数与内容不变。布尔正文、超界数字、注音与缺坐标另记，勿混入本修复。
2. **MOD-471，P2，普通法杖回存**。[入库与献祭](../../../reports/testing/evidence/2026-12-19-qa-478-return/entry.txt)和[撤离对照](../../../reports/testing/evidence/2026-12-19-qa-478-return/returns478.txt)证明构造假标记可提前跨过 49 → 50，尚未证实正常写入假值。限 ItemInstance.close_run，仅 tracks_runs 成立且本次带入标记为布尔真才加一次。收尾清除残留标记，不动其他临时状态的既有清理。核未补记时缺失、假、真，正常出发补真、非杖和独一件、重复收尾、仓库与棋盘回读、变黑与献祭。保留正常出发逻辑，不改历史次数、阈值或批量迁档。

**其余三项**　MOD-449 空编号正反均已拒绝且未扣费，实表未见空值，留配置诊断。MOD-466 未证明正常商店会换宽或丢件，保留超宽样例，不自行决定剩余件去向。MOD-468 正常扣次最低为零，单图实际能回退，负值仅构造可见。三项暂不派修。

**在途**　[MOD-459 #2473](https://github.com/oZlUche/packsoudc/pull/2473) 交件头 `2c93127aa` 仍指向开发核查，且修改了核查模块、测试和工具，沿用 [fix-05 原纠偏](#qa478)，不改投或合入。[MOD-418 #2472](https://github.com/oZlUche/packsoudc/pull/2472) 已补自测，请按原单独立复测。[MOD-453 #2474](https://github.com/oZlUche/packsoudc/pull/2474) 已交代码 `498e520c1` 与简报，头 `ec41857db`，请按原单复测两种入堆顺序及侧别边界。均未据自测放行。

<a id="main494"></a>
## 12 月 19 日 · 事件选择与发放资格核对

请检验线先按原单和在途分支去重，从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的实际宿主独立复现。以下为开发观察，先核实正式可达范围，不直接派修或合入开发核查模块。

1. [MOD-487 #2488](https://github.com/oZlUche/packsoudc/pull/2488)。条件 check 为假但 describe_in 返回空串，后面再挂一个明确禁止的后果。对照有说明的失败条件、全部通过、首项有效后果禁止，核 EventOption.locked_reason、NodeEvents.option_state 与 choose。记录后续检查次数、实际执行、扣费、事件是否仍挂起。扫描正式条件是否存在空说明路径，区分测试替身与可加载内容。失败条件不因缺说明放行。
2. [MOD-488 #2491](https://github.com/oZlUche/packsoudc/pull/2491)。比 OwnedNowhere、含当前局的 UniqueItems.owned_ids、真实选择和实际给物。分别放在棋盘、地面、仓库及待领，另测全无、缺局外或缺库、开窗后移动及重复点击。核正式事件有无引用、是否已扣费却未给物或重复取得。不能只据两次查询结果不同推断实物已复制。
3. [MOD-490 #2489](https://github.com/oZlUche/packsoudc/pull/2489) 与 [MOD-492 #2494](https://github.com/oZlUche/packsoudc/pull/2494)。在隔离副本沿真实掉落规则导入及读回核单独的 04、3 与 03 并存及规范键对照。记录键、权重、实际档位和错误定位，区分人工资源与实表可达，禁止写回正式配置。

[已有交接](#main487)继续有效。[MOD-418 #2472](https://github.com/oZlUche/packsoudc/pull/2472) 从 faac693b8 到 [cab17de80 的差异](https://github.com/oZlUche/packsoudc/compare/faac693b8a9817005d5aed128f39ba0ef3a0937f...cab17de80b5401a399afc080c8a9c9790b9b96e6)仅 batch_orig.txt 和 fast.txt 两份自测证据。仍待独立验收，勿重复派修。 [MOD-364 #2355](https://github.com/oZlUche/packsoudc/pull/2355) 的 fix-06 已在原分支以 e7e26d265 认领第二轮，尚未交修。继续按[原范围](#decision-364)验证无关文件保留、有效旧归档与默认上限。


<a id="qa494"></a>
### 12 月 19 日 · 三项通过，归档返修，事件及掉落复核

[报告与独立证据](../../../reports/testing/2026-12-19-qa-494-events.md) · [修复范围](#main487) · [事件移交](#main494)。三项通过均待合入 #1838，未阶段放行，继续在总单跟踪。

- MOD-418 [#2472](https://github.com/oZlUche/packsoudc/pull/2472) `cab17de80b5401a399afc080c8a9c9790b9b96e6` 独立通过。合法批量写出退出 0，错误类型退出 1，定位到 max 且未改原资产。
- MOD-453 [#2474](https://github.com/oZlUche/packsoudc/pull/2474) `ec41857dbdb64fb974bc1622877e0c9ad1046869` 独立通过。交换入堆顺序均余 8 血，跨 100000 仍保持侧别顺序。
- MOD-471 [#2503](https://github.com/oZlUche/packsoudc/pull/2503) `10fe874a337fbc25914dc3e52e623c903636c729` 独立通过。未补记的假值不再变黑，正常出发仍可变黑与献祭。
- MOD-364 [#2355](https://github.com/oZlUche/packsoudc/pull/2355) `c064587b74e84ec73b0522370d717b73215199d0` **P2 第二轮不通过，退原 fix-06 续修**。上次 notes 反例已修。新建隔离目录，以 20200101-010103_7_n1_free_mode_raider 为主干放三件，txt 和 jsonl 内容为 QA-364-only，replay.json 写 `{"notes":"meeting","version":1,"when":"today"}`。load_replay 返回空，archives 却计入，真实写一场留一后外来三件均消失。请在原 PR 补不可读同尾记录与有效旧回放对照，清理前核归属，不删不计无关文件，保持默认 200、回调及同秒次序。回交新头和证据。仅开发归档构造样本，未涉及玩家档。
- MOD-434 P2 由 fix-02 [#2496](https://github.com/oZlUche/packsoudc/pull/2496) 认领，按 #main487 交件。MOD-459 仍由 fix-05 按[原纠偏](#qa478)另从 #1838 干净取件，#2473 仍指向核查分支，暂不验收。勿重复认领。
- MOD-487 替身失败且说明为空会放行。MOD-488 人工组合在已有独一件时可扣费无新增，未复制，未找到同配置正式事件。MOD-490、492 非规范键能经导入及资源读回，正式三表未见。保留原单供主线确定修复范围，未另派修。

<a id="main501"></a>
## 12 月 19 日 · 修复合回及通用机制跟进

按[原任务](#main471)、[法杖范围](#main487)、[检验结论](#qa494)与[独立报告](../../../reports/testing/2026-12-19-qa-494-events.md)，三项均已绑定头提交合回 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 的 `collab/mod-10-settle-r1`。已逐项核对 GitHub 的合并状态、双亲、变更文件和目标头，未排队。两项巡检共用此记录。

| 修复及证据 | 独立验收头 | 合并提交 |
|---|---|---|
| [MOD-418 #2472](https://github.com/oZlUche/packsoudc/pull/2472) [反应上限](../../../reports/testing/evidence/2026-12-19-qa-494-events/2472.txt) | `cab17de80b5401a399afc080c8a9c9790b9b96e6` | [c917cded9ea5512defcceb0ab67836144acff16d](https://github.com/oZlUche/packsoudc/commit/c917cded9ea5512defcceb0ab67836144acff16d) |
| [MOD-453 #2474](https://github.com/oZlUche/packsoudc/pull/2474) [同刻顺序](../../../reports/testing/evidence/2026-12-19-qa-494-events/2474.txt) | `ec41857dbdb64fb974bc1622877e0c9ad1046869` | [7ed1d2fa1d52d412a01793ac6df65ce66da79ae4](https://github.com/oZlUche/packsoudc/commit/7ed1d2fa1d52d412a01793ac6df65ce66da79ae4) |
| [MOD-471 #2503](https://github.com/oZlUche/packsoudc/pull/2503) [法杖回存](../../../reports/testing/evidence/2026-12-19-qa-494-events/2503.txt) | `10fe874a337fbc25914dc3e52e623c903636c729` | [6dd4aa4b36ea5458b7695680fab8f53a7e4ed1b0](https://github.com/oZlUche/packsoudc/commit/6dd4aa4b36ea5458b7695680fab8f53a7e4ed1b0) |

#2503 同步前两项后用 [2f27aef404773f595eb9802ec93c61a7adbc3dc4](https://github.com/oZlUche/packsoudc/commit/2f27aef404773f595eb9802ec93c61a7adbc3dc4) 合入。唯一冲突为 development.md 同处追加，保留两行。对原目标的其余七个文件与验收版 Git 对象逐个一致，新增的反应导入与战斗排序不涉及收尾计数。#2355 第二轮不通过，仍归 fix-06。#2473 仍须按原纠偏另交，[MOD-434 #2496](https://github.com/oZlUche/packsoudc/pull/2496) 已交 `ba05acd51`，按[原范围](#main487)待独立复测。

### 事件和掉落

请检验线按[独立样例](../../../reports/testing/evidence/2026-12-19-qa-494-events/1838.txt)与在途分支去重后安排两项 P2。各从上述原目标最新头独立起步，只回原目标，限本项代码、回归和证据。交付列原反例、修前后、命令、退出码、未测项和头 SHA，检验 Codex 独立复测。均不改正式配置。

1. MOD-487 失败条件缺说明时用已有本地化通用拒绝原因。核状态与实际选择一致，首个失败即停，不执行后果、不扣款、保留挂起，正常选项仍只执行一次。MOD-488 暂不改变局外持有条件的业务含义。先查铁匠实际对话是否会在已有唯一件时耗费或消耗机会，人工组合扣费无新增不能推断正式交易或复制。
2. MOD-490、492 共用一个导入修复。珍宝和额外奖励权重键按已有有效档位的规范十进制写法校验。单独 04 及 3 与 03 并存都应拒绝，定位表和键，不自动并权、不写部分资产。复核规范值、三张正式表副本、读回权重与固定种子结果，保持 MOD-418 行为。

### 新观察先复核

- MOD-475、494 按 [#2505](https://github.com/oZlUche/packsoudc/pull/2505) 与 [#2497](https://github.com/oZlUche/packsoudc/pull/2497) 分别追非法构件后续引用及空或未知铺子编号一级门槛。区分临时登记、导入失败与最终可加载资产。MOD-495 [#2500](https://github.com/oZlUche/packsoudc/pull/2500) 核满箱全封存后能否取消、是否耗费、失物或无法退出。
- MOD-499 [#2504](https://github.com/oZlUche/packsoudc/pull/2504) 独立核七环 70 得 61 的剩余容量、补减步数和真实生成路径。区分预算合法却提前停止和本就无解。先记正式配置是否可达，不改种子或重试策略。

<a id="main510"></a>
## 12 月 19 日 · 地图校验副作用、节点读回和战败终局

先与[前单](#main501)和在途分支去重。请检验 Codex 在 [#1838 的宿主](https://github.com/oZlUche/packsoudc/commit/6dd4aa4b36ea5458b7695680fab8f53a7e4ed1b0) 独立取证，若换头记录相关差异。只用隔离副本和通用样例，不带入开发模块。优先前两项，记真实入口、最小样本、退出码、首个差异、正式可达性与未测范围。以下是开发观察，暂不派修。

1. [MOD-507 #2511](https://github.com/oZlUche/packsoudc/pull/2511) 对同端点传送在前、普通路在前、仅单一路三组，核真实生成器校验前后边次序、版本、序列化和双向 resolve_step、实际扣时。复现 2 → 1 由传送 4 变普通路 5 的例子，区分直接调用、正式生成与载入预设，确认是否影响已有路线。
2. [MOD-502 #2509](https://github.com/oZlUche/packsoudc/pull/2509) 将产物倍率单值设为 null，与缺键、空字典、有效小数对照。经节点、整图及隔离局档读回，核脚本错误、空节点、能否继续、是否退回上一份和原档是否保留。区分人工坏档与正常写出，不以进程返回 0 判通过。
3. [MOD-486 #2514](https://github.com/oZlUche/packsoudc/pull/2514) 沿正式结算入口核耗尽体力后能否重复开战、重复终局和重复入账。区分手工再次触发和实际可达。查核心点内容有无覆盖代价，先不改优先级。
4. [MOD-503 #2510](https://github.com/oZlUche/packsoudc/pull/2510)、[504 #2513](https://github.com/oZlUche/packsoudc/pull/2513) 比格阵分配、最终校验和实际可玩图。查禁邻无解、双端同列不同类型与末行无出生点是否静默出图。[509 #2515](https://github.com/oZlUche/packsoudc/pull/2515) 核正式规模是否交叠、按编号切换与按环数读回是否实际不一致，避免与前单预算复核重复。


<a id="qa510"></a>
### 12 月 19 日 · 检验线回报与两项 P2 指定分工

[报告与复现证据](../../../reports/testing/2026-12-19-qa-510-map.md) · #1838 宿主 6dd4aa4b3。[主线移交](#main510)中的观察仍待裁定。

- **MOD-502 #2509 已裁定按存档类最低优先级处理**。人工把出生点产物倍率改为 null，续玩返回成功但可走路线 4 → 0，回存用异常主档覆盖有效 .prev。未见正常写出该值。建议先校验当前节点、拒绝不完整恢复，保留两份原档或安全回退。未派修，暂无修复 PR。507 仅构造重叠边经校验改变实际扣时，486 正常终局只入账一次。其余观察见报告。
- MOD-434 fix-02 [#2496](https://github.com/oZlUche/packsoudc/pull/2496) ba05acd51 独立定向通过，待合回。MOD-418 #2472、453 #2474、471 #2503 已合回 #1838，未随宿主进入 main。364 fix-06 #2355 c064587b7 二次退回、459 fix-05 #2473 2c93127aa 目标有误，仍由原线跟进，后者须从宿主另起干净分支。保留原认领。
- **fix-04 专属，待认领** · MOD-487 · `fix/QA-Entrust-Coverage-MOD487-Lock-r1`。首个失败条件无说明也要显示本地化通用拒绝理由，状态与选择一致，立即停止、不付费、不执行后果、保留挂起，正常选择只执行一次。勿改 488。
- **fix-03 专属，待认领** · MOD-490、492 合为一单 · `fix/QA-Entrust-Coverage-MOD490-492-Weights-r1`。两类权重键仅收有效档位规范十进制，单独 04、同时 3 与 03 均须定位表与键并拒绝，不并权、不部分写出。核规范值、三张正式表副本、权重读回与固定种子，保留 418。
- 两线先查[原反例](../../../reports/testing/evidence/2026-12-19-qa-494-events/1838.txt)、最新登记及在途 PR，在本区回填线号、编号、分支、基线 SHA 和接取状态，再各自从最新 `collab/mod-10-settle-r1` 起一个分支并向同一目标开草稿 PR，回填链接。其他线跳过，撞单先停并回报。只交本项代码、回归及证据，不带开发模块、不改正式配置。交件注明头 SHA、修前后、命令、退出码和未测项，等检验线独立复测。

<a id="main519"></a>
## 12 月 19 日 · MOD-502 局档不完整恢复 · 最低优先级

接[检验线 #2522](https://github.com/oZlUche/packsoudc/pull/2522)与[原单](#qa510)。[MOD-502 复现脚本与日志](../../../reports/testing/evidence/2026-12-19-qa-510-map/502.txt)证实人工异常主档被当成可续玩状态，随后回存破坏唯一正常副本。种子 7，当前节点 3 的产物倍率为 null，49 点只恢复 48 点，可走方向 4 → 0。未证明正常写出该值，未涉及真实玩家档。原 P1 记录反映有效备份可丢失的后果。[最新处理顺序](../../推进/acceptance.md#save-priority)为最低优先级，当前暂停派修。

以下保留修复范围与验收条件。待修复线恢复且轮到本项后，检验线先核在途修复和持有人，再按原分工从 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) 最新头独立取件，分支 `fix/QA-Entrust-Coverage-MOD502-Run-Restore-r1`，只回 `collab/mod-10-settle-r1`。不带入 #2509、#2521 开发模块。限节点产物读回、局档恢复完整性和首次回存保护、对应测试与证据。沿用 [MOD-266 的最后可读副本原则](#decision-266-295)，不重做已合的 [#2270](https://github.com/oZlUche/packsoudc/pull/2270) 局外迁移。

- 在采用状态前拦住非法倍率导致的丢点、丢边和缺失当前位置。保留缺键、空字典、正常整数和小数、合法选出生点前的状态。不得自行补造位置或奖励。不能只以可走方向数判定坏档。
- 主档不可用先尝试完整且可继续的上一份。恢复后首次写盘及失败重试均须保住原有效副本，直至新主档实际落盘并验证可再读。没有有效副本时，本类异常拒绝续玩，保持原文件可供恢复，不能误入自动打捞、删除、清档或轮换。保持现有结算去重、跨档隔离、合法旧档及其他原因的作废规则。
- 检验 Codex 独立从实际交付头复跑当前点和非当前点异常、缺失当前位置、正常对照、有效或无效或无上一份、首存阻写与解阻、两次冷启动。沿 RunSave.read、GameFlow.continue_run 和真实保存入口核可走路线、节点与边、当前位置、prev_used、资产、局数和主备临时文件摘要。仅限隔离目录，交修前后 SHA、命令、退出码、脚本错误和未测范围。退出 0 不能掩盖脚本报错。

### MOD-434 合并状态

[原范围](#main487) · [#2496](https://github.com/oZlUche/packsoudc/pull/2496) → `collab/mod-10-settle-r1`。[独立报告](../../../reports/testing/2026-12-19-qa-510-map.md)与[原始日志](../../../reports/testing/evidence/2026-12-19-qa-510-map/434.txt)明确通过头 `ba05acd514eb399ba53eef53f07be4fb730dc905`。40 项通过，六表映射不变，坏表拒绝写出，预期退出 1。主线核对差异仅表头映射、专项测试与证据，目标后续三项修复未改读表器。首次自动审批因旧待复测记录拒绝。用户确认允许后，主线复核检验线 [#2522](https://github.com/oZlUche/packsoudc/pull/2522) 和当前分支，绑定上述头提交合回原目标。GitHub 回读为已合并，合并提交 [32052fc55](https://github.com/oZlUche/packsoudc/commit/32052fc551aec37135c5f075f4ffaf86076a74be)，双亲为 `6dd4aa4b3` 和 `ba05acd51`。该修复于 09:36:14 UTC 合入，早于[暂停通知 #2528](https://github.com/oZlUche/packsoudc/pull/2528)（09:36:57 UTC）。两项巡检据此结单，不重复合并，修复线继续暂停。[#1838](https://github.com/oZlUche/packsoudc/pull/1838) 仍为开发候选，修复代码未进入 main。

### 其他复核与后续

- [MOD-517 #2521](https://github.com/oZlUche/packsoudc/pull/2521) 两份均失败时另核上一份缺章但含物品的报告与局外去向。先核归属，不能把两份快照相加或重复赔付，不并入 502。[MOD-515 #2520](https://github.com/oZlUche/packsoudc/pull/2520) 核实正式精英宝箱能否同时有首轮指定与固定保底，区分指定覆盖与实际漏发，暂不改抽签。
- MOD-486 正式终局仅入账一次，495 满箱仍可撤离且封存件未丢，475 导入失败未覆盖资产，488 未证实正式入口消耗机会。暂不派修。507 的通行变化仅见于构造重叠边。503 无解被最终校验拒绝，509 实表未交叠。504 双端类型覆盖、499 可行预算不足和 494 未登记铺子一级放行，先核正式配置与导入约束，未授权变更生成次序、经济或正式配置。


### 12 月 19 日 · 玩法巡查，修复继续暂停

[独立报告和日志](../../../reports/testing/2026-12-19-qa-537-ground-walk.md) · 宿主 32052fc55。沿原编号保留，未派修，未作阶段放行。

- MOD-554 #2572 地面 3+1 显示 2 件值 10，逐个计为 20。拒走不扣时但勾选后提醒已关闭。成功离开再回来两摞原 UID 和数量均在。提示口径和拒走偏好待裁定。
- MOD-553 #2570 同终点停止重启，六步约 5.21 → 2.27 秒，均扣 6。已访状态人工设置，视口换点另核。
- MOD-537 #2566 五环精英固定 3，种子 1、2 构建均超时 124，默认和仅放宽上限均返回。限构造风险。


### 12 月 19 日 · MOD-564 撤离清单独立核查

[报告和证据](../../../reports/testing/2026-12-19-qa-564-extract.md) · 宿主 32052fc55 · [#2580](https://github.com/oZlUche/packsoudc/pull/2580)。八组人工布置，正式面板和结算。三枚结晶标 5 结算 15，破损箭标 5 结算 1。随身物、委托物及人工并置的未成交商人物品被计入面板但未带回，商人物品已归还。金银带回不计搜刮成绩。差 1 不撤离、不扣款。未见错误丢件。建议区分可带出清单、估价与成绩，待主线裁定。修复暂停，不派单。


### 12 月 19 日 · 地图渲染与鼠标输入

[独立报告和证据](../../../reports/testing/2026-12-19-qa-569-map-input.md) · 宿主 32052fc55。MOD-569 种子 31 方窗关动画偏移 251 像素，安全区外仍可点 17，六组均走出一步。MOD-557 编辑器普通模式 Shift 点击删除单向费用 4 的传送，再点击建双向费用 1 普通路，违反主线已定口径。人工布边，未写预设。沿原编号保留，修复暂停。


### 12 月 19 日 · MOD-576 抵达事件抢先接收输入

[独立报告和日志](../../../reports/testing/2026-12-19-qa-576-arrival.md) · [#2604](https://github.com/oZlUche/packsoudc/pull/2604) · 宿主 32052fc55。自由模式种子 1 从 18 点 24，关动画时点牌或 Esc 均未处理选牌，先点事件按钮再选牌可继续。开动画先点牌或收起，后者完成事件后点等级格可重开。四组均扣 1，事件挂起、结算各一次。另测重放教学拦住走步。保留主线先选或收起再开放事件的要求。修复暂停，不派单。

<a id="handoff-628"></a>
### 12 月 19 日 · MOD-628 开战生命加成重复计入，双版本独立复现

[开发逐段记录](https://github.com/oZlUche/packsoudc/blob/805196798a0f0e5027cae0a031834b2bc7ed1b4a/docs/collaboration/推进/工作中/claude-1/MOD-628-evidence/a1_table.md) · [#2683](https://github.com/oZlUche/packsoudc/pull/2683) `805196798` · 宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `32052fc55`。这是玩法风险移交，修复继续暂停。与[战斗中上限变化后的回放刷新](#handoff-248)分开记录。

1. 自由模式种子 9、起点 1、自然信仰，关猎手、体力抬满。无牌对照，再直接授「亲近自然」并分别置 `nature_near` 为 70、140。按点号升序选首个有内容的普通战斗点，走 `fight_content`。开发记录中战前编译上限依次为 160、230、300，实际入口开场依次为 160、300、440。+70 同敌同随机流重演时，原路径生命池 300，首击后 298，单次计算副本为 230、228。该例战斗时长 12.5 秒与 11.5 秒，胜方相同。未证实正常抽牌路线或胜负改变。
2. [编译](https://github.com/oZlUche/packsoudc/blob/32052fc551aec37135c5f075f4ffaf86076a74be/core/battle/compiler.gd#L218-L221)已取基线总值并加物品。[运行时](https://github.com/oZlUche/packsoudc/blob/32052fc551aec37135c5f075f4ffaf86076a74be/core/battle/combatant_runtime.gd#L75-L112)克隆基线后再将含修饰的上限写回基值，原加算和倍率仍在。main `d58e824ee` 静态可见同一写法，需单独复现。请在两个版本各自用原入口测，不加载开发副本作为判定标准。先比较编译、首次取值、生命池、开场与首击原始定点值，再对照无牌、纯物品、加算、倍率、混合及第二战消耗。单列直接置位与自然获取，记录各自 SHA、命令、退出码、证据和未测范围。
3. 构造表出现“160−20=141”。工具把受击前、扣除量和受击后分别转整数，单凭显示等式不能判定伤害异常。请同时留原值和同帧其他资源变化。现有候选断言用来复现多计，独立判断按同一来源仅计一次，保留合法战中增减。

#### 12 月 20 日 · P1 数值风险，修复暂停

[报告与原始记录](../../../reports/testing/2026-12-20-qa-628-hp.md) · main 26a22e2c5 与 #1838 32052fc55 均复现。种子 4 脚本指定自然信仰，正常抽选亲近自然，3 → 13 → 12 → 21，首访 +35，编译 195，实际生命池 230，首击后 219。种子 9 直接置 +70、+140，第二战均恢复 160。纯物品对照正常，基线加算和倍率重复生效。未证明改变胜方。未派修、未复测或放行。

#### 12 月 20 日 · MOD-629 折返与 MOD-628 叠加，独立复现

[报告及证据](../../../reports/testing/2026-12-20-qa-629-return.md) · 26a22e2c5，种子 4 脚本指定自然信仰，正常抽选亲近自然，点 11 选「不算用掉」并经 12 折返两次，累计 70 → 105 → 140。点 21 编译 230 → 300，开场 300 → 440，均败。首访重复奖励与开场重复计算分列，保留 P1 风险，未派修。未测真人与实机。

#### 12 月 20 日 · MOD-637、638 进食与折返

[报告及证据](../../../reports/testing/2026-12-20-qa-637-638-food.md) · 26a22e2c5，种子 4，不选亲近自然。人工备餐备物后进食，烤肉编译 175、开场 190，口粮 180、200。两次重进未完成休息点，餐食饱腹 2 → 1 → 0，口粮剩 4 步仍多计 20 生命。沿用原 P1 风险，修复暂停，未派修、未放行。

#### 12 月 20 日 · MOD-654、656 独立检验

[报告与证据](../../../reports/testing/2026-12-20-qa-654-656.md) · #1838 基线 32052fc55。654 原生邻点 10 关包微移缺提示，空格回正命中 2 仍提示 10。656 人工备物，原生休息耗 2 点仍留烤肉 1 步，叠加 MOD-628，点 21 基础 160、编译 175、开场 190。原单保留，暂停派修，未放行。

#### 12 月 20 日 · MOD-654 左键补证

[点击报告与日志](../../../reports/testing/2026-12-20-qa-654-click.md) · 32052fc55，种子 654。空格回正仍提示 10，点击命中 2，未移动或扣点。关包微移缺提示时点击 10，正常走到 10 并耗 1 点。仅这两次未见错走，提示问题保留，修复暂停。

#### 12 月 20 日 · MOD-665、662 独立补证

[报告与证据](../../../reports/testing/2026-12-20-qa-662-665.md) · #1838 基线 32052fc55。结算仓库向下滚动 54 像素后，绿色预览 (4,2)，松手落 (4,3)，同格微移即一致。地图关包同帧单击野莓留地，双击与延后两帧双击均入包。未见复制或丢失，其他叠层及换仓未定，暂停派修。

#### 12 月 20 日 · P1 MOD-668 结算仓库独立确认

[报告与原始日志](../../../reports/testing/2026-12-20-qa-668-warehouse.md) · #1838 基线 32052fc55。人工备满仓，正式结算第二页左拖野莓顶出麦酒后右键取消，UID 14 从手上、仓库和带回棋盘消失。未断开地面服务，空一格时归还正常。未测保存重载。沿用 MOD-668，修复暂停，未派修、未放行。
