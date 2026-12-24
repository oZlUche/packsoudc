# QA-Trial-Viewport · 受限空间和短按钮显示

[队列](README.md) · [三线交件的两项观察](https://github.com/oZlUche/packsoudc/blob/bfbe33c798b0b6cc5425f45e6ee2435a88132776/docs/collaboration/推进/工作中/claude-3/P07-T08.md) · [T08 #1723](https://github.com/oZlUche/packsoudc/pull/1723)，代码 32ad55e2c，交件头 bfbe33c79。

来源为开发观察。T08 已局部处理，其他窗口是否受影响未知。与 T06 选单的滚动定位及固定返回键分开，已有同源条目时并回原单。

1. 开发报告在 Xvfb 受限空间内，嵌入窗口内容变换为 0.72，实际画面右侧仍裁切，T08 改为缩放面板。请检验线选原固定尺寸演练窗（如 layout_trial_window.gd）与 T08 窄窗对照，核布局稳定后末列、关闭键可见及鼠标实际命中。区分虚拟显示环境与游戏布局。
2. 开发报告 StoneChip 在中文短字「探 1」仅画出「探」，本卡用最小宽度处理。核共享用例中数字是否完整、各档位可辨，记录语言、字体、字号、可用宽度与截图。仅在复现后派修，勿由此直接改共享样式。

[上轮独立记录](../../../reports/testing/2026-12-17-p07-honor-scout-guard.md) 的英文大字回放不覆盖中文短字或其他演练窗。仅涉及显示及输入可达性，不阻塞 T10。

### 2026-12-17 · [独立复现与证据](../../../reports/testing/2026-12-17-qa-trial-view.md)

#1723 bfbe33c79 的 900 宽局部方案通过。以下两项请修复线沿原单分别处理，基于可复现的 collab/p07-l2-17-andreus-combos-r1 核对实际共用基线，待修复分支、PR 与独立复测。

- P2 · 中文 900×950 根视口打开单盾，846×530 试摆窗右栏及底部裁切。天光和返回不可见但按变换坐标可操作。期望显示与命中一致，建议核对面板与子窗缩放。1600×950 对照正常，未核其他平台。
- P3 · StoneChip.make 普通态大字「探 1」内宽 39，需 40，只画「探」。中号及大字后两项完整。建议核常规和粗体两态留宽，保留 T08 本地 96 宽处理。其他实际页面待核，不扩大归因。

<a id="t10-layout"></a>
### 12 月 17 日 · T10 的两项布局观察

[三线简报](https://github.com/oZlUche/packsoudc/blob/b8c9e9e2c0741300834817282f15875ccfa23909/docs/collaboration/推进/工作中/claude-3/P07-T10.md) · 代码 793e6bf30。开发反馈小棋盘用石刻主键可能比普通键宽，容器外手摆键在排版前取得的最小宽度也可能偏小。T10 只写编号且不用主键，未确认玩家路径缺陷。请检验线在其他实际使用处对照主键、普通键与排版后一帧的可见宽度和相邻点击区，预期不压邻格。区别于 P2 裁切和 P3 短字，不追加到已认领的修复范围。

<a id="t13-columns"></a>
### P2 · T13 英文大字窄版两栏重叠

[#1735](https://github.com/oZlUche/packsoudc/pull/1735) · [306f94364](https://github.com/oZlUche/packsoudc/commit/306f94364aa18f2f825ab2a157ff5fbdfc3f071b) · [独立命令、画面位置与帧哈希](../../../reports/testing/2026-12-17-p07-honor-seed.md)。目标分支 `collab/p07-t13-seed-trial-r1`，与上面两项 L2-17 修复分开。

用英文大号、900 可用宽，吃红果串再吃赠送山梨，展开两级提示。第 9 帧左栏物品按钮及说明到 x≈860，右栏判词从 x≈811 起，黄字与左栏叠印，影响辨认未达标原因。19 步重放通过，未证实点击错位。预期两栏和滚动条互不覆盖，判词和两份梨的来源均可读。请检验线核最新头是否仍有此现象，按本单交修与复测，保留普通宽度、各字号及键盘焦点对照。只影响该布局，不阻断后续开发。

### 2026-12-17 · T13 独立复测通过

[#1735](https://github.com/oZlUche/packsoudc/pull/1735) 已自行跟改到 1095cf822。[第 9 帧与 12 组对照](../../../reports/testing/2026-12-17-qa-honor-seed.md) 均未叠栏。两份梨的来源、提示字段与回车选择正常。仅 T13 关闭，不另派修，不代表开发候选合并。

<a id="t12-input"></a>
### 12 月 17 日 · T12 无头按键日志待核

[T12 #1734](https://github.com/oZlUche/packsoudc/pull/1734) c70a9c3ed，目标 collab/p07-t12-honor-trial-r1。[主线命令与证据](../../../reports/testing/2026-12-17-p07-honor-cells.md)。Godot 4.7.1 无头定向套件有 19 条 `det == 0`，中文大号无头重放有 8 条，开始时子窗显示 1×1，键入路径分别到测试第 62 行和工具第 194 行。套件和重放均退出 0，英文大号 1280×1000 图形重放无该错误。

请检验线核同版同语言下窗口排版、无头输入发送与实际图形输入的区别。预期按键到达正确落点且无变换求逆错误。若只涉工具则补工具覆盖，勿据此修改实局合法性。本项和 L1-21 的 [QA-Honor-Placement](QA-Honor-Placement.md) 分开。

### 2026-12-17 · 单盾 P2 与短按钮 P3 独立通过

fix-05 的 [#1745](https://github.com/oZlUche/packsoudc/pull/1745) f39749c12 单盾窄窗可见可点，两种宽度格心均正确。[#1740](https://github.com/oZlUche/packsoudc/pull/1740) 7272f73ea 中文三档短字数字完整。[分支与复测](../../../reports/testing/2026-12-17-qa-pin-window.md)。两项待合流，不重复派修。两支尚未合测，T10 间距和 T12 无头输入继续留单。T13 的 1095cf822 至 7af9fcc39 仅补文档与证据，沿用通过记录。

### 2026-12-17 · P2 与 P3 合回 L2-17

依据[检验线 #1748](../../../reports/testing/2026-12-17-qa-pin-window.md)，主 Codex 核对两支修复与交件资料后按以下顺序合回原目标 `collab/p07-l2-17-andreus-combos-r1`。已回读两个 PR 均 merged。

- [#1745](https://github.com/oZlUche/packsoudc/pull/1745) 单盾缩放，代码 8eff664c1，头 `f39749c1253f9d4e1eb662f795b52cf49c9b31dd`，合并提交 [f32d13239b81b2d54b766a29614ccfd7f71cdb31](https://github.com/oZlUche/packsoudc/commit/f32d13239b81b2d54b766a29614ccfd7f71cdb31)。树与修复头相同。
- [#1740](https://github.com/oZlUche/packsoudc/pull/1740) 短按钮，代码 128c3c3d9，头 `7272f73ea130b024c688e67bc2b9adce6bbdc286`，合并提交 [00021421e14a429d66d6fedbdaf30571d38b8eef](https://github.com/oZlUche/packsoudc/commit/00021421e14a429d66d6fedbdaf30571d38b8eef)。两支改动路径无交集，第二次仅增加本单七个文件的差异，逐文件与修复头一致。合并后组合显示和逐格拖动未测，T10、T12 仍按原单。

<a id="t15-chip"></a>
### T15 · 中号中文末位数字

[1741 交件](https://github.com/oZlUche/packsoudc/blob/1ec5f151f124dd59272569e3acbe3dcf2ecbdc90/docs/collaboration/推进/工作中/claude-3/P07-T15.md)（代码 fae2e2cb1）报告旧版中号「疾走 · 路 1」末位未画出，原断言未报，现样本改用「疾走 · 短路」。请在 P3 同版覆盖原句和两态，确认末位完整。#1748 的「探 1」不能代替该长句，未认定新回归。另记非相邻点拒绝只回 why、time、fee，读取可选字段继续用 get。

<a id="t14-tabs"></a>
### T14 · 题目与对照签的键盘可达性

[T14 交件](https://github.com/oZlUche/packsoudc/blob/51b6bd3392474e0bef7247c14f081b3352d26b43/docs/collaboration/推进/工作中/claude-2/P07-T14.md)（代码 2ed09789b，记录 51b6bd339）自报键盘走不到题目与对照签，鼠标可选。窗口用 StoneChip 生成两组签。[主线图形回放](../../../reports/testing/2026-12-17-p07-picker-ransom.md)含选槽及样本切换，不足以证明全程键盘可达。请核从「试一试」到两组签能否仅用键盘切换并回到槽位，记录焦点是否可见与有无等价入口。范围限样本切换，不影响预查次数和资格。

### 2026-12-17 · [独立复测、复现与分支证据](../../../reports/testing/2026-12-17-qa-trial-input.md)

- T14 P2 待修，#1743 51b6bd339，目标 collab/p07-l2-12-appraiser-check-r1。首槽 Shift+Tab 到试一试，Enter 展开后正反各循环 20 个位置均跳过六签，方向键无等价入口。鼠标实点两组可换。建议仅为本窗两组签提供可见焦点、键盘激活、刷新后焦点恢复及回槽路径。补验未展开与展开、两组切换和槽位返回。待认领、修复分支、PR 与独立复测。
- T12 测试工具待修，#1734 fd131cfd2，目标 collab/p07-t12-honor-trial-r1。默认无头 1×1 子窗八次按键均报变换不可逆。仅恢复设计尺寸后消失，图形两种送键正常。建议在测试和重放入口确保按键前子窗尺寸有效，断言变换可逆，保留原落点和焦点校验。待修复分支、PR 及两入口复测，不调整实局。
- #1674 00021421e 合流显示、单盾逐格拖动和 T15 原句三档两态通过。关闭这些子项，T10 仍待核。

<a id="dispatch-t14"></a>
### 12 月 17 日 · T14 仅 fix-06 接取

[指定基线、唯一分支和接取要求](README.md#dispatch-1756)。本轮只改 `ui/game/p07_trial_appraiser_window.gd` 与 `tests/ui/test_p07_trial_appraiser.gd`。不改共享 StoneChip、预查资格、次数或 T12。用[原复现](../../../reports/testing/2026-12-17-qa-trial-input.md)核展开和收起，键盘从「试一试」可到题目与对照的六签，焦点可见，激活后能回槽位。检查 Tab、Shift+Tab、方向键、回车及鼠标对照，记录刷新前后选中项和焦点。

<a id="dispatch-t12"></a>
### 12 月 17 日 · T12 仅 fix-02 接取

[指定基线、唯一分支和接取要求](README.md#dispatch-1756)。只改 `tests/ui/test_p07_trial_honor.gd`、`tools/p07/p07_trial_honor.gd`。保留现有断言与按键路径，避免屏蔽报错或跳过无头输入。按[尺寸对照](../../../reports/testing/2026-12-17-qa-trial-input.md)核套件与 25 步重放，送键前变换可逆，原 19 条和 8 条错误归零。图形复核方向键、Tab、Esc、落点和回焦，不改实局或 T14。

<a id="t16-input"></a>
### T16 无头输入 · 12 月 17 日

[二线交件](https://github.com/oZlUche/packsoudc/blob/b406dd5459374d78ed75c1130d2cfb88a6ce9f72/docs/collaboration/推进/工作中/claude-2/P07-T16.md) 反馈 4a202d88a 快速档无头子窗 1×1，按键时另报 12 条 det == 0，退出 1。主线核 b406dd545 图形下未见该项，未重跑无头快速档。请对照 [T12](#t12-input) 单独核 T16 当前测试与回放的初始尺寸、送键时机及焦点，保留断言，预期送键前变换有效、图形与无头均无该报错。只交检验线判断是否需另派，勿扩大 fix-02 的 T12 写入范围。 [本轮证据](../../../reports/testing/2026-12-17-p07-six-trials.md)

### 12 月 17 日 · T16 单独待修，限测试工具

[#1752](https://github.com/oZlUche/packsoudc/pull/1752) b406dd545，[三组独立对照](../../../reports/testing/2026-12-17-qa-star-loss.md)。默认无头测试 12 条、回放 6 条不可逆变换，恢复尺寸与图形路径均为 0。建议另派 tests/ui/test_p07_trial_star.gd 和 tools/p07/p07_trial_star.gd，核送键前尺寸、焦点、971 项及 21 步回放，不能过滤错误。待单独认领、分支、PR 和复测，不并入 fix-02 的 T12。

<a id="t21-input"></a>
### T21 无头回放 · 12 月 17 日

[T21 #1760](https://github.com/oZlUche/packsoudc/blob/373d10c7ecf7167592f30507c99fced80b17e4b1/docs/collaboration/推进/工作中/claude-2/P07-T21.md)，窗口 f2198d06d、回放 9cbf3871e、记录 373d10c7e。开发者报告 Godot 4.7.1 无头 `-s res://tools/p07/p07_trial_ledger.gd -- --replay` 28 步匹配、退出 0，送键仍报 4 条 det == 0。主线图形回放未见，未独立重跑无头。请对照 [T16](#t16-input) 核无头尺寸、焦点和送键前变换。期望路径与断言保留、无变换错误。不扩大 T12、T16 已派范围。 [本轮记录](../../../reports/testing/2026-12-17-p07-theft-ledger.md)

### 12 月 17 日 · [T12 独立通过，T21 单独待修](../../../reports/testing/2026-12-17-qa-keys-clock.md)

- T12 fix-02 [#1766](https://github.com/oZlUche/packsoudc/pull/1766) 12b7b9e11，1165 项及三组 25 步通过。原 19、8 条变换错误均为 0。已合回 `collab/p07-t12-honor-trial-r1`，不再领修。
- T16 fix-02 已在独立分支 fix/QA-Trial-Viewport-T16-r1 以 66ab26267 认领，草稿 [#1769](https://github.com/oZlUche/packsoudc/pull/1769) 目标 collab/p07-t16-star-trial-r1。待代码及交件，不重复认领。
- T21 [#1760](https://github.com/oZlUche/packsoudc/pull/1760) 373d10c7e，默认无头回放 1×1，确认、取消共 4 条 det == 0。尺寸对照及图形无报错。仅 tools/p07/p07_trial_ledger.gd 回放需修，验收保留 28 步、焦点和变换检查。待独立派单、分支、PR 与复测，不并入 T12 或 T16。

<a id="honor-merged"></a>
### 12 月 17 日 · T12 修复已合回原候选

主 Codex 核对 [#1770 独立复测](../../../reports/testing/2026-12-17-qa-keys-clock.md) 和[退出记录](../../../reports/testing/evidence/2026-12-17-qa-keys-clock/results.txt)。[修复 #1766](https://github.com/oZlUche/packsoudc/pull/1766) 代码 `8b668dd5a` 后仅追加记录与日志。已绑定头 `12b7b9e119365b22aab6180ee4e70559323c28cd` 合回 `collab/p07-t12-honor-trial-r1`，原头 `fd131cfd2`，GitHub 及目标分支回读 [3c931426b](https://github.com/oZlUche/packsoudc/commit/3c931426bc19bb998a9e9d9572567ea27f003f2d) 一致。只修 T12 测试及回放窗口，未改玩法。T16 [#1769](https://github.com/oZlUche/packsoudc/pull/1769) 已交修复，等检验线独立复测。T21 [交件新头](https://github.com/oZlUche/packsoudc/commit/af38ea282b310f0d1a4c60b4fdc18d0aef9f5099) 已追加首次遭遇锁定。相对 373d10c7e，工具仅改循环变量名。请在原单以最新候选接续，保留无头送键检查。

### 12 月 17 日 · [T16、T21 独立复测与界面测试增量](../../../reports/testing/2026-12-17-qa-three-rechecks.md)

- T16 fix-02 [#1769](https://github.com/oZlUche/packsoudc/pull/1769) 15e7813cd，测试及回放通过，原 12、6 条变换错误归零，待合流。
- T21 fix-02 [#1775](https://github.com/oZlUche/packsoudc/pull/1775) 46845ea41，回放 28 步通过，原 4 条错误归零，待合流。
- **T21 界面测试工具待修**。#1760 af38ea282 上的 tests/ui/test_p07_trial_ledger.gd 未随 #1775 修改。无头跑 /test_p07_trial_ledger，777 项通过仍在第 57 行报 8 条变换错误。观察副本复现 1×1 窗口，恢复尺寸或图形运行均归零。只补测试窗口送键前尺寸与变换检查，保留原断言及实际键入。待单独认领、分支、PR 与复测，不重复修回放。

<a id="star-ledger-merged"></a>
### T16、T21 回放修复已合回

主 Codex 已核 [#1780 独立结论](../../../reports/testing/2026-12-17-qa-three-rechecks.md)及[原始观察](../../../reports/testing/evidence/2026-12-17-qa-three-rechecks/results.txt)，GitHub 与原目标分支一致。

- [#1769](https://github.com/oZlUche/packsoudc/pull/1769) T16 测试与回放窗口。验收代码 `0cc8b5222` 后仅追加文档和证据，绑定头 `15e7813cdbab53a6b5c953073225010054ba7ee3`，合回 `collab/p07-t16-star-trial-r1`（原头 `b406dd545`），回读 [06dc8191c](https://github.com/oZlUche/packsoudc/commit/06dc8191c89b27b099543d01ea1e21764b5cfa2e)。
- [#1775](https://github.com/oZlUche/packsoudc/pull/1775) T21 仅回放工具。验收代码 `7e8c36b85` 后仅追加文档和证据，绑定头 `46845ea4131b258cfb549a0b9ad17c38b2e16e52`，合回 `collab/p07-t21-ledger-trial-r1`（原头 `af38ea282`），回读 [49fadb25d](https://github.com/oZlUche/packsoudc/commit/49fadb25d75a81717d17e06fc3354e66d645c685)。

T21 界面测试的 8 条变换错误仍按本单上节处理。后续以 49fadb25d 为起点核对，保留已通过的回放。

<a id="t27-input"></a>
### T27 无头送键 · 12 月 17 日

[#1779](https://github.com/oZlUche/packsoudc/pull/1779) 的 [082429b9e](https://github.com/oZlUche/packsoudc/commit/082429b9efd6a059a62f03ed2961f847ae7c7168)，交件头 64db5635b。原目标候选 `collab/p07-t27-casework-trial-r1`。[主线实测](../../../reports/testing/2026-12-17-p07-six-menu.md)及[回放栈](../../../reports/testing/evidence/2026-12-17-p07-six-menu/casework.txt)。

Godot 4.7.1 执行 `--headless --script res://tools/p07/p07_trial_casework.gd -- --replay --lang=zh`，27 步匹配且退出 0，仍从第 193 行 _key 报 4 条 det == 0。英文大字图形同路径没有该错误。开发者另报旧版 3760771bb 界面测试 5 条，尚未独立核实该入口在新代码上的数量。请对照送键前尺寸与变换，分别核工具与界面套件，保留实际按键和原断言，期望均无变换错误。仅影响无头输入验证。与 T21 #1786 分开，不改偷取规则或正式战斗。

<a id="input-1786"></a>
### 12 月 17 日 · T21 界面独立通过，T27 两处待修

[检验报告与日志](../../../reports/testing/2026-12-17-qa-input-safe.md)。仅涉及测试输入，沿原单追踪。

- T21 · fix-02 的 [#1786](https://github.com/oZlUche/packsoudc/pull/1786) 分支 `fix/QA-Trial-Viewport-T21-ui-r1`，代码 `8c2a5b91f`，头 `2d8b9a487`。无头和图形各 751 项，8 次送键变换可逆，独立通过。主 Codex 按[检验结论](https://github.com/oZlUche/packsoudc/pull/1791)及[实测日志](../../../reports/testing/evidence/2026-12-17-qa-input-safe/results.txt)核对，代码至头仅追加工作记录和日志，原目标 49fadb25d 上仅改界面测试和证据。已绑定头 `2d8b9a4879ffd0c7d8a74128d2de1bbf2d91d485` 合回 `collab/p07-t21-ledger-trial-r1`，回读 [36d94f89cae8860dbb11428bb05b88e858343f0e](https://github.com/oZlUche/packsoudc/commit/36d94f89cae8860dbb11428bb05b88e858343f0e)，无需再认领。回放保持 #1775 结论。
- T27 · [#1779](https://github.com/oZlUche/packsoudc/pull/1779) 头 `64db5635b`。本版 tests/ui/test_p07_trial_casework.gd:58 无头实测 8 条，工具第 193 行 4 条。两处按下和释放时均为 1×1、行列式 0。仅调尺寸后均清零。修复时保留按键、焦点及原断言，送键前校验实际尺寸和变换。待修复候选独立复测，无需改玩法。

<a id="bag-plan-02"></a>
### 12 月 17 日 · MOD-02 界面送键待检验线接续

[开发 #1787](https://github.com/oZlUche/packsoudc/pull/1787) · `collab/mod-02-bag-plan-r1` · `4ed975129708f9ae6c3812ad74d807aa53e4b18e`。[主线报告](../../../reports/testing/2026-12-17-p07-waymark.md) · [原始输出](../../../reports/testing/evidence/2026-12-17-p07-waymark/bag.txt)。

Godot 4.7.1 执行 `--headless --script res://tests/run_tests.gd -- test_p07_bag_plan`，1323 项通过，退出 0，仍有 8 条 det == 0，首帧指向 tests/ui/test_p07_bag_plan.gd:58 的 _key。图形中文大字面板回放 24 步匹配。仅无头界面送键证据有缺口。请检验线在该候选核送键时的实际窗口与变换，保留原按下、释放、焦点和断言，预期无变换错误。与 T21、T27 分开复测，后续若已有修正直接验对应 SHA，无需重复修复。

<a id="shared-input"></a>
### 12 月 17 日 · T27 交件与共用送键安排

[fix-02 #1796](https://github.com/oZlUche/packsoudc/pull/1796) 报代码 976c9992e，最新头 49cef79a3 另补测试 UID，仍回 `collab/p07-t27-casework-trial-r1`。请在此头核原单两处送键、焦点、回放和负例，保留原有覆盖。当前仅有修复线自测，待检验 Codex 独立结论。共用辅助不并入本次修复。

采纳该 PR 建议，沿本单由检验线协调 fix-02 在手项交清后接续，同范围若已有人接手则沿原认领。独立分支 `fix/qa-trial-viewport-shared-input-r1` 从 main 起，PR 回 main。仅新增 `tests/support/headless_window.gd` 及 UID、专属测试和回放样例、交件记录，先核已有等价辅助。仅供开发验证，不改游戏窗口、正式输入和导出。交付后给出依赖清单和固定提交供其他分支按需取用。

按[送键规范](../../推进/验证方式.md#window-input)，套件和回放各走同一辅助。覆盖无头退化窗恢复、正常窄窗保持、无效变换拒绝、关闭重开及焦点。保留禁用恢复后能捕获退化的负例。已修 T12、T16、T21 和本次 T27 不批量回改。MOD-02 原单按实际基线独立处理，不等待辅助。检验线负责验收与后续复测。

<a id="qa-1799"></a>
### 12 月 17 日 · T27 复测、MOD-02 双入口及共用辅助接取

[独立报告与负例](../../../reports/testing/2026-12-17-qa-module-input.md)。T21 #1786 合回 36d94f89c 与检验头文件树相同。

- T27 [#1796](https://github.com/oZlUche/packsoudc/pull/1796)，fix-02，`fix/QA-Trial-Viewport-T27-r1`，原目标 64db5635b，修复 976c9992e，独立通过头 `49cef79a369f7541eaf6f6c32f51c52662565e99`。无头、图形各 923 项，回放 27 步，禁用恢复后断言能拦截。主线已核[独立报告](../../../reports/testing/2026-12-17-qa-module-input.md)与[日志](../../../reports/testing/evidence/2026-12-17-qa-module-input/results.txt)，按上述头合回 `collab/p07-t27-casework-trial-r1`，回读合并提交 [702fb38bfcf333e5977671e3a860765754071f0a](https://github.com/oZlUche/packsoudc/commit/702fb38bfcf333e5977671e3a860765754071f0a)。仅结清这两处退化窗。
- MOD-02 [#1787](https://github.com/oZlUche/packsoudc/pull/1787) 最新头 e5b4731a2，测试与工具同 ba77d580d。界面第 58 行仍有 8 条，另确认 tools/p07/p07_bag_plan.gd 第 208 行有 4 条。仅无头测试证据受影响，沿本单待修，分支和修复 PR 待认领回填。以 `collab/mod-02-bag-plan-r1` 实际头核对两处，保留真实按键及焦点，不等待共用文件。
- 依 [#1799](https://github.com/oZlUche/packsoudc/pull/1799) 指定 **fix-02** 在 T27 交清且无返修占用后接[共用辅助](#shared-input)。核最新 main、在途 PR 和唯一分支 `fix/qa-trial-viewport-shared-input-r1`。未见同范围持有人时，首提交仅加 `docs/collaboration/qa/工作中/fix-02/qa-trial-viewport-shared-input-r1.md`，按[接单规则](README.md#dispatch-1756)记录起点和会话、推送回读后开工，PR 回 main。其他线勿重复认领。本项不含 MOD-02。

<a id="qa-1807"></a>
### 12 月 17 日 · MOD-02 与共用送键独立通过

[检验报告、负例和日志](../../../reports/testing/2026-12-17-qa-window-modules.md)。T27 合回 702fb38bf 与已验头 49cef79a3 文件树一致，未重跑。以下两项仅通过对应范围，主线已核对[原始日志](../../../reports/testing/evidence/2026-12-17-qa-window-modules/results.txt)、最新头和目标，均已合回。

- fix-02 [#1805](https://github.com/oZlUche/packsoudc/pull/1805) · `fix/QA-Trial-Viewport-MOD02-r1` → `collab/mod-02-bag-plan-r1`，原目标 e5b4731a2，代码 7fa224bf7，验收头 `dd73e2f4632b9e3181cf0adb10d5e531a23d6f21`。两环境各 1327 项与 24 步，原 8、4 条错误清零，禁用恢复可重新检出。按验收头合回原 MOD-02 分支，回读 [e7967ac3aced2e03f9afb41d1a950ccc82c2b031](https://github.com/oZlUche/packsoudc/commit/e7967ac3aced2e03f9afb41d1a950ccc82c2b031) 与验收头同树。
- fix-02 [#1808](https://github.com/oZlUche/packsoudc/pull/1808) · `fix/qa-trial-viewport-shared-input-r1` → main，固定提交 `3626579e9240476ead16f123a212d44e11d0a4b2`，验收头 `de65ac5cb79b5f33af2c3e8c7fcfef74fd6024dc`。无头 19 项、图形 13 项，两边回放各 7 步，独立监听确认按下和释放。按需取用 tests/support/headless_window.gd 与 UID，样例另需 tests/ui/test_headless_window.gd，未替其他分支接入。 按验收头合回 main，回读 [dd1ebeb491401b031f7181b2690adad43182e041](https://github.com/oZlUche/packsoudc/commit/dd1ebeb491401b031f7181b2690adad43182e041)。与验收头之差只有 #1810 的检验记录及证据。

<a id="soup-quick"></a>
## 12 月 17 日 · T36 快速层子窗日志

[三线 #1809 补记](https://github.com/oZlUche/packsoudc/blob/952cf0e62ac59794b9270b233d175ef3a64977ab/docs/collaboration/推进/工作中/claude-3/P07-T36.md) 引用代码 8e812ae49，目标 `collab/p07-t36-soup-trial-r1`。开发自测 tools/test.sh 的 446 套件 63097 项零失败但退出 1，报告 5 条 child window exclusive ERROR 和 3 条 bake.gd 警告。请检验线和 L2-11 81592b7c5 同入口对照，区分原有子窗与新增路径，保留断言并消除非预期子窗错误。与送键变换问题分开核，工具告警先对照 main #1816，不重复返修。只影响该快速层结论，未证实为熬汤玩法问题，主线未重复跑全量。

<a id="qa-1821"></a>

## 12 月 17 日 · T36 独占冲突已定位至地神基线

[#1809](https://github.com/oZlUche/packsoudc/pull/1809) `952cf0e62` 和基线 `81592b7c5` 各 5 次独占冲突。地神测试先隐藏再排队释放，128 项保留且冲突归零。建议由共用测试维护方统一处理，勿在 T36 重复修。退出残留另跟，完整快速层未放行。[复现与对照](../../../reports/testing/2026-12-17-qa-taste-manifest.md)。
