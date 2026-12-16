# QA-Sun-Run · 借明战前选择的只读验证

2026-12-16 · P07-L1-05 [#1540](https://github.com/oZlUche/packsoudc/pull/1540) `080dbeb15fe6549ccea19ee6028f48b7d703f10a` · [主线报告](../../../reports/testing/2026-12-16-sun-run-preview.md)。测试覆盖缺口，未观察到游戏数据被改写。排查线核实、修复线程补测，只暂停预览隔离项的确认。

[场景测试](https://github.com/oZlUche/packsoudc/blob/080dbeb15fe6549ccea19ee6028f48b7d703f10a/tests/ui/test_p07_sun_run_flow.gd#L146-L158)先打开选择窗口并读取候选，随后才记录 before_state。第 157、158 行两次序列化之间没有查看操作，不能证明打开、改选或关窗不写状态。已有确认落盘检查另保留。

请在打开前取基线，查看两件、切换、无确认关闭并重开后比本局、账号、随机流和磁盘存档。区分临时焦点与已保存的选择。已有确认时再浏览退出应保留原确认，首次浏览退出不产生预约。另做一次确认作正对照，存读仍是本场指定实例。给出对应 SHA、命中方法和退出码。无须暂停后续战斗开发。

补核退出日志。首段图形场景测试退出时有 RenderingServer、ObjectDB、5200 个资源及 4 个纹理 RID 残留。请与同环境 1F 基线对照，区分清理时序和运行期问题，见主线报告。

## 2026-12-16 · [实战第二段](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/tests/ui/test_p07_sun_run_flow.gd#L183-L198)

`4ee4858d9727b5c861be11460ff7742151ff07bf` 的 frame_route 已将本局快照移到开窗之前。打开与确认落盘已有检查，勿重复派修。改选、取消重开、既有预约、账号与磁盘隔离、退出日志按上段接续。另核同种子不选、短战先于首次发现、真实结算和跨局去重，见[定向范围](../../../reports/testing/2026-12-16-sun-run-live.md)。仅影响对应验收，不挡开发。

### 同名装备辨认 · 选择与描边已交，战记待核

主线在同一提交的英文大字号第 7 帧实见三枚可选键，依次为 Issue Shortsword、Knife、Issue Shortsword。两把同名者没有位置标记，选中底色只能指示当前按钮。见[战前窗口](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/ui/game/p07_sun_run_pick.gd)和[场景工具](https://github.com/oZlUche/packsoudc/blob/4ee4858d9727b5c861be11460ff7742151ff07bf/tools/p07/p07_sun_run_shot.gd)。重复展示可复现，未发现结算串件。

请修复线程让玩家能把同名选项与当前背包对应。可在同名时加所在行列或选中时高亮原格，确认摘要保留可辨信息。绑定仍用实例 UID。检验线用种子 38、节点 27 选择两把中的不同一把，另测同名不同攻速、移位、移出与重进。原件失效不能自动换同名件，双语大字确认可区别。只影响同名选择的可读性。

### 2026-12-16 · 同名位置与战记口径

[修复简报](https://github.com/oZlUche/packsoudc/blob/7e61737091c0fa61bbb634058ffd77ec2c7e71a4/docs/collaboration/推进/2026-12-16-claude-QA-Sun-Run-Name.md) · [#1555](https://github.com/oZlUche/packsoudc/pull/1555) `f4f25460f` 加行列，`e969b04bd` 加描边。修复线报告中英大号和种子 38 的第一把，注明测试直接设置已接受借明，未证明自然发现和两把分别兑现。[#1549](https://github.com/oZlUche/packsoudc/pull/1549) `b609170da` 同步一线基线，仅属预览隔离补测。两项均留排查线复测。

- 同名时采用「制式短剑（1 行 1 列）」与「Issue Shortsword (row 1, col 1)」。整块背包从左上按 1 起算，先行后列，取该件所占格的最上行和最左列。仅一件时用原名。选择、已定摘要和战前键统一，移动后更新，标识仍认实例。
- 保留现有金色描边作为辅助。选择块遮住右半背包时，不能只靠描边区分。保持文字位置可见，不抬高棋盘层次，不加第二个背包。切换对象随焦点更新，关闭时清除。检验线把被遮住的同名件也纳入原双语检查。
- 战记若展示同名武器，按开战锁定时各自的位置区分，分别对应实际让出者与取回者，不从战后背包反查，不把受光者误写成让出者。旧战记缺当时位置则保留原名，不猜位置。只补显示，不改变选件、结算或旧档。沿用本条，勿另开重复单。
