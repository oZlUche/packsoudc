# QA-Hunt-Split · 狩猎拆解战记与分标边界

2026-12-16 主线交检验线，待修订与补验。影响战记表达与边界证据，实战开发继续。[设计裁决](../../推进/acceptance.md#hunt-split) · [定向结果](../../../reports/testing/2026-12-16-hunt-split-interface.md)。

## 已核实的显示问题

[#1531](https://github.com/oZlUche/packsoudc/pull/1531) `19a278d8db88b9abaa691199c69d957d00062605`。运行 `bash tools/test.sh --focus /test_p07_hunt_run`。[套件](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/tests/run/test_p07_hunt_run.gd) 的护甲、恢复、攻击节奏对手在第一档时护甲已空，断言明确要求「拆解第一档：护甲 −0。对手还有恢复、攻击节奏可拆」，本轮通过。数值为零符合实际，负零易误读为有削弱。

请修复线把这类战记改成「护甲已空，本档未削减」等直白中英文，同步原文案断言。保留零值事实、其余可选目标与第一档线索。对照还有少量甲、足额甲、空甲，检查不把已吸收的伤害计入拆解。

## 同路径待核，未判为已发生的游戏缺陷

- [到档代码](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/core/battle/faith/hunt_dismantle.gd) 的恢复与攻速当前按请求量记。排查线核对封顶、部分有效和无变化时的实际前后值、单位及战记。待实战交件再核副标零变化不补主标、不记发现，确实削弱才记一次。无需另开重复条目。
- [#1532 的 plan](https://github.com/oZlUche/packsoudc/blob/6ae733e47f742c25cc729d34b32aa778a40aa7d2/core/run/faith/p07_hunt_split.gd#L130-L146) 在主标空且副标非空时，返回的主标可为推荐，分标却按空入参拒绝。核对空值防误触、显式传入推荐 ID、手选不同主标和换敌旧确认，避免已确认却静默走原路。未见已开放的实战提交。
- 本轮 #1531 UI 与图形工具退出有资源清理日志，详见报告。请与同基线已有清理日志比对，只追踪新增影响。

由检验线记录修订 SHA 与复核结论。发现共因时沿用既有条目。
