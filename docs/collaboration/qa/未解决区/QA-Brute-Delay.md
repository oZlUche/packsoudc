# QA-Brute-Delay · 压怒的时点与发现边界

2026-12-16 主线登记待补验与显示修订，未认定战斗功能故障。[#1559](https://github.com/oZlUche/packsoudc/pull/1559) [`579079cbf`](https://github.com/oZlUche/packsoudc/commit/579079cbfa3859205c69ef5e7b30f166bc047e86) · [首交简报](https://github.com/oZlUche/packsoudc/blob/579079cbfa3859205c69ef5e7b30f166bc047e86/docs/collaboration/推进/工作中/claude-2/P07-L2-04.md) · [任务](../../推进/发布/P07-L2-04.md)

1. **资格与时钟。** 首交报告中恨意和非整拍两处变异未区分。核原恨意额外一层不占本战首次合格笔，再接真实合格受伤。核触发时刻不落在 0.2 秒节拍上时，延后段在不早于应到时刻的首个原节拍入账，期限按原到期计算，不因等待再顺延。分别核应到、实到、到期前后与提前战终，原累计和免费出手不增加。
2. **发现候选的边界。** [出手记录](https://github.com/oZlUche/packsoudc/blob/579079cbfa3859205c69ef5e7b30f166bc047e86/core/run/faith/p07_brute_delay_effect.gd#L228-L267)计算属性差后再看该击是否落地。现有演练验证急躁，破甲来源识别不等于有效额外扣甲。请对照有甲、空甲、刚好耗尽、伤害抵消及取消，区分理论增量、实际生效和整击总额。仅理论护甲差且没有有效改变时不记发现。缺证据先保持候选，实局按 [L1-10](../../推进/发布/P07-L1-10.md) 真实事件落账。

先对照二线后续样本，差集才交修复线。保留已核定向用例，仅影响相应边界及实局发现，不暂停后续演练。排查线记组合 SHA、实际时序、退出码与结论。

### 演练显示与退出日志

[主线实测与重放命令](../../../reports/testing/2026-12-16-hunt-main-brute-delay.md)。同一代码，种子 20261216，大号。

- 英文第 06 帧，借 5 层、快手、提前结束，左侧「Ends at 4.5 s」，右侧「full 4.4 s」。对照表的提前结束行同样报 4.4 秒。请区分设定截止和最后结算时刻，若为正常步进，用「上限 4.5 秒」与「末次结算 4.4 秒」等准确措辞，中英同步。不要为对齐文案调整公共时钟。另核临界出手会否多算或漏算。
- 中文第 02 帧与英文第 06 帧，样本、节奏和时长的选中键均深字深底，难以辨认。与 [#1558](https://github.com/oZlUche/packsoudc/pull/1558) 涉及不同窗口。沿用已有局部选中态方案，补键盘焦点与双语小大号对照，不全局改主题。
- 图形重放每次均有 307 个 ObjectDB 实例和 5 个资源的退出日志，定向另有 1315 个实例和 5 个资源。按 [QA-Earth-Preview](QA-Earth-Preview.md) 已有清场检查方法核实，不把工具退出日志直接判为实战泄漏。

### 12 月 16 日 · 二线交件与实际多扣

[终稿](https://github.com/oZlUche/packsoudc/blob/0a17b43860cc468991870c2aba8ab29fffa825cc/docs/collaboration/推进/工作中/claude-2/P07-L2-04.md) · [`39cb66031`](https://github.com/oZlUche/packsoudc/commit/39cb66031221761b0c795ca53131e1179fd69d26) · [八问裁定](../../推进/acceptance.md#brute-rules)

- 主线核对差异，窗内暂存层已单列，时长改为所选值，工具表注明末拍。请检验线按前述提前结束样本核新版与选中态，主线未重跑修复。
- 二线明确现有候选仍可计入溢出伤害。修复线在本单补同一击实际差额对照。原段已散后，敌余 1 血，原伤和加成伤均足以击倒且无其他损失差，发现应为否。换成留有余量并确实多扣、实际多消耗防护、空甲或取消对照。不能只看全击是否造成过伤害。演练取不到可靠差额就只展示计算值，实战不写入。
- 补敌方持续伤害与双方均有怒气的归属对照。转入不重发获得，实战接入时核专用战记无上一件武器归属。保留原有时钟与恨意变异缺口，按差集处理。

### 12 月 16 日 · L1-10 实战接入的发现判定

[#1590](https://github.com/oZlUche/packsoudc/pull/1590) · [实战记账](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/core/run/p07/p07_brute_delay_run.gd#L221-L248) · [增量来源](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/core/run/faith/p07_brute_delay_effect.gd#L227-L267)

`7f9fcf2f7` 的实战已接发现。当前条件为防御前估算差大于零、整击伤害和吸收合计大于零、该时刻对手未倒下。它不能证明同一击实际多扣，也会一并排除确实有差额的击倒及同刻其他出手。这里记录代码证据，未实测误发或漏发的发生率。

请在本单已有同击对照中纳入实战写入与结算，分别给出两边的实际扣除。覆盖两边都溢出、只有加成一边击倒、同刻不同件、减伤后相同、只多耗防护，以及首次未证实而后续有确证的出手。无可靠差额的出手只展示计算收益，不写发现，不解锁账号偏好。按 [第七条](../../推进/acceptance.md#brute-rules)复核。只限该路径，不阻塞试用和自然嫁接。

### L1-10 重开选牌与英文取帧

[主线命令、环境和读数](../../../reports/testing/2026-12-16-brute-clue-scavenger-encounter.md)。两项分开验，保留原开发分支与历史数据。

- **选牌回调。** 种子 38 奉蛮神，选牌时跳过压怒、关闭、重开、选第一张，下一次接受压怒再选第一张。中文大号、英文中号各一遍。A1 `a4416ef5e` 每遍报一次，A2 `7f9fcf2f7` 每遍报两次 `Lambda capture at index 0 was freed. Passed "null" instead.`，都在运行中，退出 0。栈为 [截图入口](https://github.com/oZlUche/packsoudc/blob/7f9fcf2f7e5223dddfb26b066656e78b67dd829b/tools/p07/p07_brute_delay_run_shot.gd#L98-L115)（A1 行 100，A2 行 104、114）→ level_pick_panel.gd:438 → p07_faithless_run.gd:225 → level_module.gd:424。能继续下一战，未确认真人点击受影响。请分别核图形工具调用、真实点击和关闭候选的同流程。预期失效窗口不再响应，每次只结算一张，不出现失效回调。
- **英文取帧。** A2 英文中号第 6 帧实际定位到 `LOGLINE 1 0.6s  Andreus's Brute-blessed Knife dealt 10 Physical damage`。中文为 `LOGLINE 41 2.6s  暂存的 1 层怒气生效。`。英文模板以数字开头，此样本查找串仅为 1。请按本次转入事件、时刻和整句取帧，未命中或误命中应明确失败，补前面另有含 1 行的对照。只影响取证，未判定英文战斗缺少事件。

### 12 月 16 日 · 同一选牌回调的 L1-11 样本

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `e251d672a9785aacc5da34d5343d87f4be86cb3c` · [命令与结果](../../../reports/testing/2026-12-16-graft-clue-marcus-order.md)。种子 38 奉自然，跳过接枝、关闭重开、点首张普通牌。中英三档各一次，均在第三帧之后、写出 ACTIVE 之前出现一次与 L1-10 相同的 Lambda capture 错误。[工具第 98 行](https://github.com/oZlUche/packsoudc/blob/e251d672a9785aacc5da34d5343d87f4be86cb3c/tools/p07/p07_nature_graft_run_shot.gd#L92-L104) → level_pick_panel.gd:438 → p07_faithless_run.gd:225 → level_module.gd:424。第四帧仍生成，退出 0。无头两套件未报同一错误。与原单合验，确认重开后旧窗口不再响应、只结算一张，区分自动工具与实际点击，不因换信仰另开修复。

### 12 月 16 日 · L1-11 A2 新证据

[#1605](https://github.com/oZlUche/packsoudc/pull/1605) `59d9f7595` · [命令和范围](../../../reports/testing/2026-12-16-graft-live-brutus-load.md)。[工具](https://github.com/oZlUche/packsoudc/blob/59d9f7595c18b317537bec741e1f767dba13f286/tools/p07/p07_nature_graft_run_shot.gd#L102-L112) 中英三档各在 102、112 行选牌时触发相同回调报错，分别为重开后、接受后。相较 A1 增加第二次。随后均有实际落层和发现记录，未核真人点击。

### 12 月 16 日 · 让手 A1 同一选牌回调

[#1618](https://github.com/oZlUche/packsoudc/pull/1618) `9ed981605` · [命令](../../../reports/testing/2026-12-16-yield-plan-brutus-window.md)。中英三档在[重开选首张与接受后选首张](https://github.com/oZlUche/packsoudc/blob/9ed981605dd0b5cf2e63d4e3d9452e2f08fe5338/tools/p07/p07_skill_yield_run_shot.gd#L89-L99) 两处触发同一 Lambda capture 错误，调用仍经 level_pick_panel.gd:438、p07_faithless_run.gd:225 到 level_module.gd:424。选件仍能存下。请随原单核实，技巧战记格式另归 [QA-Skill-Log](QA-Skill-Log.md)。
