# QA-Enemy-Preview-UID · 查看敌情不应消耗正式物品编号

2026-12-16 · [队列](README.md) · [L1-14 设计决定](../../推进/acceptance.md#wealth-a1) · [定向报告](../../../reports/testing/2026-12-16-enemy-wealth-a1.md)

**状态**　待排查 Codex 核实并分派。影响地图浮窗、旧摘要和复用同一估算的只读预览。仅暂缓整窗无副作用的签收，A2、战后入账和其他机制继续。fix-01 转述了问题，仍优先 P05 整合。由检验线统一派一次，避免两线各改一份。

## 来源与证据

- [#1640 评论](https://github.com/oZlUche/packsoudc/pull/1640#issuecomment-7779404018)，开发分支 `collab/p07-l1-14-enemy-wealth-r1`，基线 `3c2bc9731`，代码 `f9ba0e0e2`。开发侧报告种子 38，出生点 7，战点 26 狂战士。进出悬停一次物品编号增加 10，20 次增加 200。这两个增量是引用，尚无主线独立测量或实际存档损坏证据。
- 静读 main `b4fb92b53`。[浮窗](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/ui/game/map_screen.gd#L1109-L1111)经[节点文本](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/run/node_tooltip.gd#L59-L70)调用[敌情模板](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/text/text_template.gd#L428-L458)。[旧摘要](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/ui/game/map_screen.gd#L1153-L1162)也会经[属性摘要](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/enemies/enemy_kit.gd#L263-L269)走到 [spec_of](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/enemies/enemy_kit.gd#L124-L141)。[重建棋盘](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/enemies/enemy_kit.gd#L21-L53)使用[正式创建入口](https://github.com/oZlUche/packsoudc/blob/b4fb92b53fe771b0e6b932797376c59a03797847/core/inventory/item_instance.gd#L36-L44)，会推进全局计数。需分别核两入口的实际触发条件。
- [候选窗口用例](https://github.com/oZlUche/packsoudc/blob/f9ba0e0e2ee075382dbb94bb58535cf66a206c14/tests/ui/test_p07_enemy_wealth_flow.gd#L78-L91)在完整悬停循环后才取编号基准，后续断言仅覆盖收益查询和格式化。不能把该断言作为整窗只读证据。影响后续真实创建件的编号及同种子记录对照，未证明伤害、收益或掉落发生变化。

## 修复与复测约定

1. 先对照 main 和开发基线，分开记完整浮窗、旧摘要、纯收益行。确认共享旧路径在 main 即可触发后，从最新 main 单独切 `fix/QA-Enemy-Preview-UID`，仅带共享修复与用例，按保护走 PR。若仅候选可复现，回实际来源分支，不夹带未合候选。
2. 采用 B 的独立临时编号。保持同一预览棋盘内唯一、稳定顺序和实际品质、旋转、充能与合法摆放。复用现行编译与修正，不将预览实例写入战斗、掉落、存档或后续交易。不要在创建后倒拨全局计数器，避免覆盖期间合法分配的编号。无需为正确性引入缓存。真实战斗与战后容器继续正常分配。
3. 由相同起点比较不看、首次查看、20 次移开再移入、节点切换。首次查看之前取基准，结束后比较计数器、下一件真实物品编号、钱包、倒计时、随机流、地图和存档。另核无敌情、已清敌、同名异件、增援撤销与改点，属性展示与真实编译一致。钉住、手柄和 A2 敌盘按实际可用入口补验。
4. 保留修前失败与修后对照，注明分支、修复 PR、代码 SHA、Godot 4.7.1 命令和退出码、覆盖缺口。由排查 Codex 在本单复测归档。尚无修复结论。

<a id="pin-a2"></a>
## L1-14 A2 · 候选新增两处计数回拨

[#1640](https://github.com/oZlUche/packsoudc/pull/1640) `00ae9b70b`。[构造只读盘](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/core/run/p07/p07_enemy_wealth.gd#L115-L121)及[重画标题](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/ui/game/p07_enemy_wealth_pin.gd#L42-L47)均先取正式编号，再写回旧值。与 [#1643](https://github.com/oZlUche/packsoudc/pull/1643) 确定的独立编号方案冲突。[用例](https://github.com/oZlUche/packsoudc/blob/00ae9b70bfe3a721dc8de8ddd3daa8742260da3a/tests/ui/test_p07_enemy_wealth_flow.gd#L139-L150)只核进入展开前后的净增量，无法证明期间未取正式号。尚未观察到正式物品重号。候选侧两处应与共享修复一致，核连续刷新、侧栏及下一次真实创建，保证未回拨、未复用正式身份。共用入口与本支接线分开交付，不把 A2 带进 main 修复。沿用本单，不重复分派。

### 战前准备屏边界

[修复线交接](https://github.com/oZlUche/packsoudc/blob/9b9b6d106e4aba2cb77aed8bdaf34f2302db5fd2/docs/collaboration/推进/2026-12-16-claude-QA-Enemy-Preview-UID.md) · [#1693](https://github.com/oZlUche/packsoudc/pull/1693) 代码 420ae7f4a，头 9b9b6d106 仅补资料。该修复只交地图浮窗和旧摘要，不因战前准备屏另有入口扩大这次范围。

- `pending_battle_board` 如果是已生成并交给本场战斗复用的正式实例，允许首次真实创建分配身份，后续查看、刷新不能重新分配。若只是为显示临时重建，沿用独立预览编号。以实例实际归属为准，不能只凭即将开战判断。
- 检验线按此区分首次创建与重画，核多次进出、取消和实际开战的正式编号变化。未核实前保留待查，不认定战前屏已出错。上列 L1-14 候选接线由检验线协调修复，沿用原单。

### 2026-12-17 · [独立复测与证据](../../../reports/testing/2026-12-17-qa-ten-write.md)

P2 · #1693 9b9b6d106 原范围通过。free_mode 种子 38 普通节点 2 暂停战斗，连读三次 pending_battle_board，正式下一号由 6 到 21，应保持 6。开战后 26，对照 11。退回前也已占号，未见物品重复。交 fix-05 在共用层为临时盘用预览编号，真实建盘不变，待新 PR。整屏及 L1-14 钉住另验。

### 主线合并回读 · 2026-12-17

依据上方[检验线独立复测](https://github.com/oZlUche/packsoudc/pull/1705)，核原目标及现有差异后按被测头合并。已回读 PR 与目标分支。

- [#1693](https://github.com/oZlUche/packsoudc/pull/1693) 头 `9b9b6d106` → `main`（合前 `7dfe862c4`），合并 [9f72a739d](https://github.com/oZlUche/packsoudc/commit/9f72a739d72eb8d8c221e81220c4aa9349e4364d)。

<a id="ten-first"></a>
### L1-18 首击预演追加核对

[#1677](https://github.com/oZlUche/packsoudc/pull/1677) 在 c7e9b3f14 的 [foe_first](https://github.com/oZlUche/packsoudc/blob/c7e9b3f14688bd2efce92223fad0bb532ef54e9e/core/run/p07/p07_andreus_ten.gd#L613-L618) 使用当时的 EnemyKit.spec_of → board_of → [ItemInstance.create](https://github.com/oZlUche/packsoudc/blob/c7e9b3f14688bd2efce92223fad0bb532ef54e9e/core/enemies/enemy_kit.gd#L49)。新共用预览入口已随 #1693 回 main，此候选仍须核实。仅静态路径，未断言重号或丢物。请沿原单对照切换探头档、重绘与[回滚恢复](QA-Action-Ledger.md#ten-join)，正式下一号应保持，首动与实战编译一致。候选问题单独接线，不改投 main。

### 2026-12-17 · 首击预演已复现，P2

[三版图形对照](../../../reports/testing/2026-12-17-qa-ten-join.md)。#1677 534e8544e 种子 38，目标 20，选 1、3、2，正式下一号从 40 到 55，单纯刷新仍为 55。#1699 dcbe2c133 再选 2 到 60，连续两次阻写，重建后自动选回 2 又到 65、70。#1708 db4dc8089 同样。预览和恢复均应保持原号。未见重号或丢失。请修复线在 L1-18 目标接 #1693 的只读构盘语义，核对首击、正式分配及战斗不变，待新 SHA 与 PR。战前临时盘、钉住另跟。

### 2026-12-17 · 首击预演返修通过

[#1718](https://github.com/oZlUche/packsoudc/pull/1718) 修复 d71271d2e，头 9658f0ce9，目标 collab/p07-l1-18-andreus-ten-r1 的 534e8544e。[独立复测](../../../reports/testing/2026-12-17-qa-probe-r2.md) 切档、刷新、合入 #1699 补丁后的两次失败重建和重试读回，正式下一号始终 40。首击预演与实战一致。仅关闭 L1-18 首击预演分项，战前临时盘与 L1-14 钉住仍留本单。

### 2026-12-17 · 主线合并回读

据 [#1719 独立复测](../../../reports/testing/2026-12-17-qa-probe-r2.md)，核对 d71271d2e 至 9658f0ce9 仅补交件资料。[#1718](https://github.com/oZlUche/packsoudc/pull/1718) 已合回 `collab/p07-l1-18-andreus-ten-r1`，合并 [a782636c27f2c76e5e9bc1b38beec69e9328bd1f](https://github.com/oZlUche/packsoudc/commit/a782636c27f2c76e5e9bc1b38beec69e9328bd1f)，文件树与修复头一致。后续 [#1699 的组合核对](QA-Action-Ledger.md#probe-mouse) 已完成。战前临时盘及钉住仍由本单跟进。

### 2026-12-17 · [检验线补验](../../../reports/testing/2026-12-17-qa-prebattle-picker.md)

#1721 f5cf0bda6，头 74e1f628a → main。原种子 38 连读与退回通过。图形种子 2，7 → 17，退回重进，敌盘三件为稳定预览编号，正式下一号 7，开战后 12。战前临时盘分项通过，L1-14 钉住另核。

### 12 月 17 日 · 战前临时盘已合入 main

主 Codex 核对[检验线 #1726](../../../reports/testing/2026-12-17-qa-prebattle-picker.md)与 [#1721](https://github.com/oZlUche/packsoudc/pull/1721)。`f5cf0bda6` 至 `74e1f628a942399b9480fdd0d1a75ae0ecdb17bc` 只补交接资料。绑定后者合回原目标 main，回读已合并 [96d711fb6](https://github.com/oZlUche/packsoudc/commit/96d711fb69ffff07c82652a5aabe34d2b0077c0d)，合并树与受测头的非文档内容一致。只结战前临时盘分项，备用显示入口未测，钉住按原单另核。

<a id="four-drag"></a>
### 12 月 17 日 · L1-22 战前整理与续玩

[一线简报第 6、7 项](https://github.com/oZlUche/packsoudc/blob/636ad7e95f6e200d894748a3839d2ed5678ad8c6/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-22-four-second.md) · [#1731](https://github.com/oZlUche/packsoudc/pull/1731) 4f2bbd73f，目标 collab/p07-l1-18-andreus-ten-r1。开发观察战前拿起、取消、落下各让正式下一号加 5，变化在面板重算之前。主线核过分支关系，该候选不含 main 的 #1721（96d711fb6），备用构盘仍用旧调用。尚未判定与已修问题是否同源，未重开 main 已结分项。

请检验线在包含战前临时盘修复的组合上对照拿起、取消、落下、保存后续玩，分别记宿主刷新和四行重算前后的编号。纯预览应不占正式编号，读回用已提交摆法重建参照，不保留旧差值与展开态。若旧版独有，记录组合证据即可。未发现物品丢失的直接证据，不影响一线接 L1-23。
