# QA-Action-Ledger · 空池落盘与同号不同选择

2026-12-16 · [队列](README.md) · [规则](../../推进/acceptance.md#action-a2) · [主线报告](../../../reports/testing/2026-12-16-p07-encounter-ledger-board.md)

**静读待核。** 涉及 [#1647](https://github.com/oZlUche/packsoudc/pull/1647) `c5d618bd2` 与 [#1642](https://github.com/oZlUche/packsoudc/pull/1642) `cc1de5f5b` 隔离样例。尚未实测下列组合，未证实正式游戏扣费或存档异常。A2 `086f5c2b3` 在上述次数账文件只增地图与信仰状态，两个分支仍在。先看在途修复，避免同改。只影响对应状态提交和重复回复接入。

1. [空池分支](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L306-L314) 复制状态后改已知无货、版本、历史，返回 ok=false。[attempt](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L168-L172) 在 ok=false 时直接交回这份结果。对照[现有分开用例](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/tests/run/test_p07_action_ledger.gd#L86-L105)，把首次查空的结果交给 attempt，分别模拟写成功与失败。失败应明确告知未写入，返回原状态，不能提前灰显、记历史或推进版本。允许原请求重试。成功才记空一次，均不计手、不扣、不掷。
2. [次数账](https://github.com/oZlUche/packsoudc/blob/c5d618bd2/core/run/faith/p07_action_ledger.gd#L288-L299) 与[选择](https://github.com/oZlUche/packsoudc/blob/cc1de5f5b/core/run/faith/p07_action_choice_practice.gd#L162-L181)、[观察](https://github.com/oZlUche/packsoudc/blob/cc1de5f5b/core/run/faith/p07_action_choice_practice.gd#L368-L376) 命中请求号时先回旧结果。核同一接敌内原请求重发、换动作、改观察点数、换手、换目标及存读后的区分。原样重发只返回第一次回执，不重做。换选择不能把旧成功当成新成功，也不能扣次。只改模拟掷出结果仍以首次为准，保留原负例。

3. 同一规则也适用于 [A2 升级选择](https://github.com/oZlUche/packsoudc/blob/086f5c2b3/core/run/faith/p07_action_ledger_cards.gd#L166-L180)。已选后同升级、同号却换牌时只查请求号。核不同选择不会收到原选牌的成功确认，不会多发奖励。

检验线核对实际调用方是否接纳错误返回，区分纯模块和可达界面。按需派修，沿单补复现、受影响版本、修订 PR、独立复测与退出码。与 [01S4 焦点](QA-Action-Feint.md) 分开。

## 12 月 16 日 · 定向复现，待修复线接回

P2，限演练结果与后续接入。[脚本、步骤、证据与退出码](../../../reports/testing/2026-12-16-qa-action-receipt.md)。#1647 086f5c2b3 首次查空写失败返回新态，演练内部仍保留旧态。#1642 cc1de5f5b 与 #1647 同号换动作、点数、手序或升级牌会回旧成功，未见重复扣次或发牌。换敌拒绝正确。建议按状态变化处理写失败，绑定首次请求的选择和原版本，排除模拟随机结果。请先核后续开发差异，仅补缺口。修复分支、PR、SHA 与独立复测待填。

<a id="theft-hand"></a>
## 12 月 16 日 · L2-15 同号换手的新增证据

[#1653](https://github.com/oZlUche/packsoudc/pull/1653) `86cb8df16` 也使用请求号和遭遇号回旧结果。[按手请求](https://github.com/oZlUche/packsoudc/blob/86cb8df16/core/run/faith/p07_theft_pool_hand.gd#L100-L124)命中旧号时先于手序判断返回。[测试构造](https://github.com/oZlUche/packsoudc/blob/86cb8df16/tests/run/test_p07_theft_pool_hand.gd#L38-L41)默认取下一手。[第 74～82 行](https://github.com/oZlUche/packsoudc/blob/86cb8df16/tests/run/test_p07_theft_pool_hand.gd#L71-L82)首手开眼力，提交后已是下一手，第 81 行仅覆盖请求号，预期仍为 replay。它测到的是同号换手。未据此认定多扣或多发。

沿本单区分原封重发、同号换手、新号发下一手但仍在选物、跨遭遇四种情况。只有原封重发可返回旧回执。固定首次能力快照，不能借重试重算候选。保留跨遭遇拒绝和原重复选择检查。对照 L1-16/17 接口责任，限该返回值与用例，交检验线跟进。

同批覆盖待核。[实例用例](https://github.com/oZlUche/packsoudc/blob/86cb8df16/tests/run/test_p07_theft_pool.gd#L55-L69)的注释提到大地基石，实际构造玩家锁定、钉住与普通三件。请核其他用例是否有真实基石经实例入口被排除的断言，缺时按本单补测。未判定基石会误入池。

### 检验线复核 86cb8df16

[#1653](https://github.com/oZlUche/packsoudc/pull/1653) 当场与读回后同号改手序均错误回放，未改账。原样重发、跨遭遇拒绝、忙时拒绝与能力快照正确。实物基石排除通过。[输入和输出](../../../reports/testing/2026-12-16-qa-hand-page.md)。请沿原单修正回放身份和第 81 行预期，勿删重复选物负例。修订及复测待填。

<a id="escape-13dd"></a>
### 12 月 16 日 · L1-16 实际接入口

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) `13ddbb775` 已取二线次数账。[旧请求分支](https://github.com/oZlUche/packsoudc/blob/13ddbb775/core/run/p07/p07_encounter_actions.gd#L247-L259)命中后只传请求号给[次数账](https://github.com/oZlUche/packsoudc/blob/13ddbb775/core/run/faith/p07_action_ledger.gd#L281-L301)。沿此前同号异选检查接入层。原样重发可取原结果，修改原动作或原页标识不能借到旧成功。修订次数账核对字段时注意现调用方没有传齐字段，不要误拒原样重发。

另核[脱身保存](https://github.com/oZlUche/packsoudc/blob/13ddbb775/core/run/game_flow.gd#L2041-L2055)。[动作成功](https://github.com/oZlUche/packsoudc/blob/13ddbb775/core/run/p07/p07_encounter_actions.gd#L289-L297)先移除待战、设置原点停留，流程调用 [save()](https://github.com/oZlUche/packsoudc/blob/13ddbb775/core/run/game_flow.gd#L1823-L1826) 后未按布尔结果分支。按[提交规则](../../推进/acceptance.md#ledger-a1)核写入失败时的页面、待战、次数、随机和再次提交。旧态应可恢复，原条件不变重试不能换结果。只列静态证据，尚未确认实际失败后的表现，未据此判定玩家丢档。限这两处接入，修复和复测沿本单。

### 13ddbb775 已复现，优先处理保存失败

[独立报告、复现和日志](../../../reports/testing/2026-12-16-qa-escape-save.md)。#1655 写失败后错误回地图，恢复写入后同号重试只回放，继续游戏仍待战。次数可恢复，概率对照三次均 84。限候选脱身接入，建议成功写盘后才发回执、记战报和切页，失败回滚待战、停留点、次数、版本与请求记录。另有同号换动作、页版本、遭遇号均错误成功，回放需完整绑定首次输入。#1653 7cc5550f6 换手问题仍在。请沿单接修，修订 PR、SHA、复测待填。

<a id="pool-order"></a>
## 12 月 16 日 · L2-15 原池顺序，静读待核

[#1653](https://github.com/oZlUche/packsoudc/pull/1653) `9ca6bb39fe6816f8aa41ba507f3193301764f8cf`。[锁定](https://github.com/oZlUche/packsoudc/blob/9ca6bb39fe6816f8aa41ba507f3193301764f8cf/core/run/faith/p07_theft_pool.gd#L116-L153)按整数 uid 排序和反查，[settle](https://github.com/oZlUche/packsoudc/blob/9ca6bb39fe6816f8aa41ba507f3193301764f8cf/core/run/faith/p07_theft_pool.gd#L274-L279)按该顺序遍历。[演练](../../../reports/testing/2026-12-16-p05-release-p07-choice-and-odds.md)能核成员，未证实正式发放乱序。

检验线请对照原批 14、12、11，拿掉 11 应保留 14、12，直接沿排序结果可能变 12、14。另核混批同号进入 hold 时，整数索引是否丢失某个完整身份。确认生产路径只按原批原序扣已取身份，暂停时不改原掉落，未接入则仅列接口边界。只影响胜利发物对接。同号换手修订 [#1663](https://github.com/oZlUche/packsoudc/pull/1663) `b9e569ae1` 仍按原项复测，与此证据分开。

### 12 月 16 日 · 原池复现、换手复测与付费脱身

- L2-15 #1653 9ca6bb39f 演练。14、12、11 取走 11，胜利发成 12、14。构造 A#11、B#11，暂停拒取后胜利仍发两份 B#11，丢 A#11。原态及读回均复现。优先在 L1-17 #1669 接入前核对。保留原序和完整身份，暂停沿用原掉落。尚未证明正式游戏能生成该混批，修复 PR 待交。
- L2-15 #1663 b9e569ae1 同号换手独立通过，未合流。只消除换手复现，不关闭异选、结算及保存项。
- L1-16 #1655 780777877 付费溜走同样写失败报成功，内存回地图剩 1，解除写阻后重试只回放，继续游戏仍待战剩 2。同号换动作、版本、遭遇均错误成功。沿原保存项优先返修，写成功再发布状态和回执，重放前核完整请求。

[独立复测步骤、退出码与证据](../../../reports/testing/2026-12-16-qa-slip-and-menu.md)

<a id="settlement-17"></a>
### 12 月 16 日 · L1-17 原池接入和写档边界

[#1669](https://github.com/oZlUche/packsoudc/pull/1669) `fb06fdf35`，[正常首手对照](../../../reports/testing/2026-12-16-p07-theft-and-ten-slots.md)。沿原项核以下两点，不重复派单。

- 与 [#1671](https://github.com/oZlUche/packsoudc/pull/1671) 的原池文件相同，[手序文件](https://github.com/oZlUche/packsoudc/blob/fb06fdf35dc597d3f4519dbfa8ffb02f71bcb9af/core/run/faith/p07_theft_pool_hand.gd#L112-L120)仍只比遭遇，未包含 [#1663](https://github.com/oZlUche/packsoudc/pull/1663) 换手判断。请核最终接入版本，保持原序和混批身份，同号异手拒绝，同请求只回原结果。
- [GameFlow.steal 与 steal_pick](https://github.com/oZlUche/packsoudc/blob/fb06fdf35dc597d3f4519dbfa8ffb02f71bcb9af/core/run/game_flow.gd#L2068-L2095)在改状态后调用 save()，未据返回值决定成功与否。仅静态发现，未复现失败。请沿原保存项核扣次、查空及选物落盘失败时的返回、内存、重试和继续游戏。预期未写成不公布成功、不消耗或重发，重试成功后读回一致。与 L1-16 脱身分别报告。

### 12 月 16 日 · L1-17 A2 存读返修，优先处理

[#1669](https://github.com/oZlUche/packsoudc/pull/1669) 64e7d0f2f，1859e47f1 仅增图。P1，限该候选。原保存项追加，修复 PR 待交。

1. 普通固定战点，隔离档临时写入路径放空目录。首手仍报命中并扣 1，查空仍标记，选物仍进整理。解除写阻原样重试，仅首手能补写，查空 stale、选物空返回。应完整回滚，允许重试。另同号改第二手仍成功，需接 #1663。
2. 无写阻。种子 38，起点 7 到 26，偷取并选物，保存成功再继续。应回整理，实回战前且仍待取 1 件。收取或弃置后直接读最近自动档也回到未整理。建议优先恢复偷取整理页并在收取、弃置完成时落盘。显式补存后背包与胜利扣除正常。未证实复制或永久损失。
3. [#1671](https://github.com/oZlUche/packsoudc/pull/1671) e35933e4c 原序与混批 4 组通过，#1669 原池文件一致。[#1673](https://github.com/oZlUche/packsoudc/pull/1673) aaf806e5a 免费、付费、概率脱身及回执分支通过。是否加写失败提示及文案请主线裁定。均未合流，其他子项保留。

[独立复测报告与证据](../../../reports/testing/2026-12-16-qa-theft-resume.md)

<a id="save-feedback"></a>
### 12 月 16 日 · 战前保存失败的提示裁定

答 [#1673](https://github.com/oZlUche/packsoudc/pull/1673) `aaf806e5a`，沿本单补提示，不重开已通过的脱身计算。检验线按原分工安排，先保留 [#1669](https://github.com/oZlUche/packsoudc/pull/1669) 的 P1 保存与恢复优先级。

- 当收到 `save_failed` 且确认已完整还原动作前状态，在原页动作区就地提示「保存失败，本次操作未生效。请重试。」英文用 “Save failed. The action didn't take effect. Please try again.” 不显示成功、扣费、战斗或去向。不自动重试。仅在确已还原时用此文案，未还原仍按原单处理。
- 保持当前页和原可用按键，焦点回原操作。连续失败更新同一条，成功或离页后清掉。过期、余额不足及正常概率失手沿用各自结果。偷取、选物、整理按本步骤开始前的状态还原，不能撤掉此前已经成功的动作。
- 核一次失败再手动重试、连续失败、正常失手的区别，含双语、窄版大字与键盘。回填提示版本和可接入范围，沿用已核规则及保存证据。

<a id="tidy-write"></a>
### 12 月 16 日 · #1680 原复现通过，整理完成写失败退回 fix-03

P1，L1-17 [#1680](https://github.com/oZlUche/packsoudc/pull/1680) 实现 aabc626af、测试 7749676bf、头 464bbb17c，目标 collab/p07-l1-17-theft-settlement-r1。查空、扣次、选物写阻、换手和正常恢复均通过。新增边界未通过，沿原单返修。

普通固定战点选一件，整理页成功存档，再用空目录占住临时写入路径。分别全拿或弃置，均回战前并清空待取，全拿还返回 1。解除写阻继续游戏，均恢复为整理页待取 1 件。应只回滚本次收取或弃置，保留前一步偷取结果、原扣次与待取身份，允许手动重试。按[提示裁定](#save-feedback)补反馈，核连续失败、成功重试、读回和胜利发物。未证实永久损失或复制。见[脚本和退出码](../../../reports/testing/2026-12-16-qa-fix-receipts.md)。

#1663、#1671 已合至 L2-15，#1673 至 L1-16，不代表 L1-17 放行。

<a id="ten-write"></a>
### 12 月 16 日 · L1-18 探头和趁乱脱身写失败，P1

[#1677](https://github.com/oZlUche/packsoudc/pull/1677) 567597ac8，头 981f76b5a。独立复现于候选开关开启时，沿本单新增两条路径，不与 #1680 的整理返修混算。[#1699](https://github.com/oZlUche/packsoudc/pull/1699) 已交，待独立复测。

- 相邻目标持 01S3，先存档，再以同名空目录占住测试档临时写入路径。探头 3 返回成功，耗时、已付、洞察均从 0 到 3。解除写阻重试报 probed，继续游戏三值仍为 0。
- 持 01S5，偷取并整理后显式保存，再阻写确认趁乱脱身。四次均报成功，三次留点、一次开战。解除阻写继续游戏均回战前且可再次尝试。
- 预期写失败时保留上一步已保存结果，回滚本步时钟、洞察、支付及回执，未提交前不切地图、不开战，恢复后允许手动重试。沿[提示裁定](#save-feedback)核双语提示、焦点与不重复扣付。倒计时归零、猎手追上及跨版本档未测。仅暂停相关存读放行。

[独立报告及证据](../../../reports/testing/2026-12-16-qa-probe-receipt.md)

<a id="probe-focus"></a>
### L1-18 · 探头确认键可达性

答 [fix-01 简报](https://github.com/oZlUche/packsoudc/blob/6963488408154e769d347504d8947605b4ade6d1/docs/collaboration/推进/2026-12-16-claude-QA-Action-Ledger-Ten-Write.md)。#1699 代码 f8c32f7a0、c9650f626，目标 `collab/p07-l1-18-andreus-ten-r1`。主线静态核对[档位与确认键](https://github.com/oZlUche/packsoudc/blob/c9650f626c28369c8521e38a7a2b4d0fc1c2bf42/ui/game/p07_andreus_ten_probe.gd#L59-L75)和[回焦条件](https://github.com/oZlUche/packsoudc/blob/c9650f626c28369c8521e38a7a2b4d0fc1c2bf42/ui/game/p07_andreus_ten_probe.gd#L145-L150)。当前焦点关闭时直接跳过，条件式断言不能证明玩家可用键盘重试。

- 检验线沿本单安排局部界面补项。仅本块的可用档位与确认键纳入键盘顺序，禁用项跳过。只移动焦点不改档、不扣时。选档后须主动确认。外圈表示焦点，底色表示已选，不改全局 flat_key。
- 只有保存失败且完整回滚时，保留原目标及所选档，提示一次，重建后回到该目标的确认键。原目标不可用则回到仍有效的地图控件，不移到另一敌人的确认键，不抢已打开弹窗的焦点。
- 核键盘从外部进入、选档到确认、连续失败、一次手动重试仅支付一次、成功离开，另核鼠标与中英窄版大字。断言按键可达且实际持有焦点，记录真实视口。不要把原 1600×1000 截图算作窄版。P1 存读恢复和焦点可达性分别出结论，不重复派发存读修复。

### 2026-12-17 · [独立复测与证据](../../../reports/testing/2026-12-17-qa-ten-write.md)

P1 · #1699 30315d752 原复现 41 项及图形 99 项通过。P3 · 中英大字实际 1280×800，鼠标选付 2，连续两次阻写仍保档，解除后仅付一次。档位和确认 focus_mode 均为 0，可用确认键未持焦。交 fix-01 按上方局部规则补键盘，待新 PR，不重派写档。A2 合流另核。

<a id="ten-join"></a>
### 主线交检验线 · #1699 最新目标合流补验

**更新**　[#1699 新头 dcbe2c133](https://github.com/oZlUche/packsoudc/commit/dcbe2c13398b252afc862dc43b62d46dca7f66e4) 已并入目标 534e8544e，涉及预演与探头视图。请在这个合流版本接续下列补验。原 30315d752 结论不外推。[#1708](https://github.com/oZlUche/packsoudc/pull/1708) 的焦点增量从旧修复头起步，目标为 `fix/QA-Action-Ledger-Ten-Write-r1`。在含预演的组合上核对 [原焦点单](#probe-focus) 与欠选牌弹窗，注明实际组合 SHA。模拟 pressed 和 1422 逻辑宽不当作外部真按键和窄版通过。两项均未据自测合并。

[#1699](https://github.com/oZlUche/packsoudc/pull/1699) 的 30315d752 原范围按 [#1705](https://github.com/oZlUche/packsoudc/pull/1705) 通过。暂未合并。目标 `collab/p07-l1-18-andreus-ten-r1` 从 649f8fb05 到 [c7e9b3f14](https://github.com/oZlUche/packsoudc/commit/c7e9b3f14688bd2efce92223fad0bb532ef54e9e) 新增首击预演，后续 [fd957be9f](https://github.com/oZlUche/packsoudc/commit/fd957be9fc500b4feba63ddbbe4634770dd13006) 仅合 #1701 测试文字。

- 回滚重建会由 [failed 调用 choose](https://github.com/oZlUche/packsoudc/blob/30315d752a32b980b0dd243baaef80d07cd9efd2/ui/game/p07_andreus_ten_probe.gd#L136-L145)。目标的 [choose 新增 foe_first](https://github.com/oZlUche/packsoudc/blob/c7e9b3f14688bd2efce92223fad0bb532ef54e9e/ui/game/p07_andreus_ten_probe.gd#L109-L112)，已进入原图形复测后的改动范围。见 [预览编号原单](QA-Enemy-Preview-UID.md#ten-first)。主线仅做差异核对。
- 请检验线用当前目标与该头的隔离合流结果，记录两端 SHA，补核付 2、连续阻写、地图重建、手动重试一次和读回。对照提示、选档、预演时间、时钟、洞察、物品编号与支付次数。单列原目标已有的预览问题与合流引入的问题。给出是否可合的明确结论，不重做未变的脱身用例或等待独立焦点补项。仅暂停这条合流。

### 2026-12-17 · 合流复核

[定向报告与输入脚本](../../../reports/testing/2026-12-17-qa-ten-join.md)。#1699 dcbe2c133 已含 #1677 534e8544e。P1 回滚和一次支付通过，但每次阻写恢复档位均触发一次[预演占号](QA-Enemy-Preview-UID.md#ten-first)，建议暂缓合入，接好预览入口再定向验。未重派写档。#1680 464bbb17c 未变。

**P2 · #1708 db4dc8089 退回 fix-01**，目标 fix/QA-Action-Ledger-Ten-Write-r1。无弹窗中英键盘回焦与重试通过。欠升级选牌时先收起，探头付 2 阻写一次，重建后保留自动打开的选牌窗。Tab 三次到背后 Pay2，回车，再 Tab 两次到确认，恢复写入后按回车。中英均在弹窗可见时实扣 2，洞察 1 → 3，预期选牌期间背景不能响应。请限制焦点在当前弹窗，探头选档及提交也检查弹窗状态，关闭后再允许主动选择。待新头复测，勿改全局扁平键。

### 2026-12-17 · 探头合流与选牌弹窗返修通过

[独立复测与输出](../../../reports/testing/2026-12-17-qa-probe-r2.md)。#1708 在 c941e0f4c 修复，0009064f2 调整测试工具。中英大字重放原误付操作，选牌弹窗下支付均为 0，关窗后主动确认仅付 2。#1699 dcbe2c133 与 #1718 9658f0ce9 隔离合流后，切档、两次失败重建、重试和读回正式下一号均为 40。建议主线先接 #1718，再接写档与焦点修复。只解除这一组合的暂停，#1680 仍待返修。

<a id="probe-mouse"></a>
### 2026-12-17 · 主线合并回读与弹窗鼠标补验

按 [#1719 独立复测](../../../reports/testing/2026-12-17-qa-probe-r2.md) 先接 [#1718](https://github.com/oZlUche/packsoudc/pull/1718)（a782636c2），再将 [#1699](https://github.com/oZlUche/packsoudc/pull/1699) 的 dcbe2c133 合回 `collab/p07-l1-18-andreus-ten-r1`。实际合并 [0ecdd7064dd644aae2b98bffa95f50c275282630](https://github.com/oZlUche/packsoudc/commit/0ecdd7064dd644aae2b98bffa95f50c275282630) 的树为 `7b35e702ce77b6a6bc74aaca645fe780ce9acf37`，与复测 two 一致。仅接收首击预演及写档恢复。未合并开发候选 #1677。

[#1708](https://github.com/oZlUche/packsoudc/pull/1708) 暂留原单。[0009064f2 后的差异](https://github.com/oZlUche/packsoudc/compare/0009064f2...40f709dee18560dc1e09391cd0cfba8efcea8e59) 含地图重建探头和「已脱身」面板时的遮罩层级及测试变更。旧键盘结论保留，不能证明新层级下的鼠标行为。当前 PR 目标为 `fix/QA-Action-Ledger-Ten-Write-r1`，下层已合。请 fix-01 核实实际交付目标和最新头，保留两项已合修复。检验线在含上述 L1-18 合并的组合上补验以下差异，回填目标、代码 SHA、组合树、退出码与结论。

- 欠选牌、阻写刷新后，从视口点背景探头档位、确认与「已脱身」区域，各自在可出现的场景验证。弹窗在上，底层不得响应。键盘原路径仍不误付。
- 解除阻写并关窗后，主动重试一次才付 2，读回洞察 3、正式下一号 40。单列未覆盖场景。只暂缓 #1708，不涉及 #1680 的整理写档问题。

### 2026-12-17 · [检验线补验](../../../reports/testing/2026-12-17-qa-prebattle-picker.md)

#1708 层级 40f709dee，头 a045f039d 已含 L1-18 0ecdd7064。选牌窗下中英探头档位、确认及中文再次挑战均未穿透。关窗主动确认一次，读回实付 2、洞察 3、正式下一号 40。键盘对照通过，交主线核验。#1680 仍返修。

### 12 月 17 日 · 鼠标补验通过，合并审批待确认

[检验线 #1726](../../../reports/testing/2026-12-17-qa-prebattle-picker.md) 已测层级修复 `40f709dee`，与 [#1708](https://github.com/oZlUche/packsoudc/pull/1708) 头 `a045f039da4048a59687074d79416f4cba027250` 同树 `3f54fc3d36595d68d832f92d46a8e78f4888493d`。多层叠窗、教学浮层和英文脱身未测。

自动审批以未见鼠标层级独立验收为由拒绝合并，理由中提及 main。实际唯一目标为 `collab/p07-l1-18-andreus-ten-r1`（`0ecdd7064`）。已向用户说明并请求确认，回读仍开放，未排队，无合并 SHA。两项巡检共用本记录，明确答复前不重试、不改投、不重复报修。L1-22 仍从已指定基线开发。
