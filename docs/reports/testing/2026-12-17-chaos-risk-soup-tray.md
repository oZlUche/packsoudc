# 12 月 17 日 · 预查回看、四版开关和试摆叠加

[原单与合回记录](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#chaos-risk-soup-tray) · [玩法答复](../../collaboration/推进/acceptance.md#chaos-risk-soup-tray)

## 候选功能问题

[#1864 被测版本](https://github.com/oZlUche/packsoudc/tree/cdad97d3264264b1066d08dbd821bbe9349b47ae) 关闭预查资格后，回看同一槽仍返回成功并写入记录。与 [#1863 裁定](../../collaboration/推进/acceptance.md#action-appraiser-ledger)冲突。此处只确认演练适配层。现有 run_gate 预期允许回看且只比较原因和余次，无法拦住这次写入。

在该版隔离副本根目录临时放 probe56.gd，导入后执行 `godot --headless --script res://probe56.gd`。

```gdscript
extends SceneTree
func _initialize() -> void:
	var p := P07AppraiserCheckPractice.open(["08P4"])
	var uid := p.uid_of("sw_a")
	print("first=",p.check(uid,[0]))
	var old := p.record.duplicate(true)
	var count := p.acts.size()
	var left := p.left()
	var why := Mod35Risk.check(p,uid,[0],{"check":false})
	print("gate=false why=[",why,"] acts=",count,"->",p.acts.size()," left=",left,"->",p.left()," record_changed=",old!=p.record)
	quit()
```

实测 `gate=false why=[] acts=2->3 left=2->2 record_changed=true`。应拒绝动作，允许读取原快照。另有测试工具问题，`tests/run/test_mod_35_search_risk.gd:46` 的 10% 与 %d 同处格式串，连续两次输出 `String formatting error: unsupported format character`。百分号应转义。此日志不属于预期负例。

## 复现环境与结果

Linux Godot 4.7.1 stable a13da4feb。逐版导出 assets、core、data、project.godot、tools、tests、ui 到独立目录，复制已有导入缓存，使用隔离 HOME 和 XDG 目录。分别执行 `godot --headless --import` 与 `godot --headless --script res://tests/run_tests.gd -- test_mod_26 test_layering`，首个过滤词按表替换。导入、各套测试退出 0。四版合计 255 项，其中分层 48 项。MOD-35 的重复复现不重复计数。

| PR 和提交 | 过滤词 | 功能 + 分层 | 范围 |
|---|---|---|---|
| [#1858](https://github.com/oZlUche/packsoudc/pull/1858) [2286f891e](https://github.com/oZlUche/packsoudc/commit/2286f891e9da77abf2ca394e71b2fe79528f35bc) | test_mod_26 | 63 + 12 | 趁乱脱身的取数和结清 |
| [#1864](https://github.com/oZlUche/packsoudc/pull/1864) [cdad97d32](https://github.com/oZlUche/packsoudc/commit/cdad97d3264264b1066d08dbd821bbe9349b47ae) | test_mod_35 | 34 + 12 | 搜索风险，回看待修 |
| [#1868](https://github.com/oZlUche/packsoudc/pull/1868) [cf6611a32](https://github.com/oZlUche/packsoudc/commit/cf6611a322ae537166c3dd427116dab07dc822ea) | test_mod_36 | 72 + 12 | 熬汤和留籽 |
| [#1870](https://github.com/oZlUche/packsoudc/pull/1870) [cdf139fd3](https://github.com/oZlUche/packsoudc/commit/cdf139fd32e9d68f893ddb76be947d8ba07859b9) | test_mod_37 | 38 + 12 | 抵物和讨价 |

## 两份修复叠加

[检验线原始结论](2026-12-17-qa-trial-arrival-scout.md)分版验证。另以 git merge-tree 合成 #1854 合回后的 25de9520d 与 #1865 e49c16fe2。在该树运行下列过滤词，导入和测试均退出 0。远端实际合并提交 [c26bccbeb](https://github.com/oZlUche/packsoudc/commit/c26bccbeba6293a0fb0361b7a7066acdd4849a8a) 的树同为 `ffe9a973d0a19a112029165082743b4b04e6760d`。

```sh
godot --headless --script res://tests/run_tests.gd -- test_qa_mod10_trial_block test_mod_05_camp test_mod_10_settle test_layering
```

试摆 96、营地 179 + 94、结算 76、分层 12，共 457 项通过，跳过 0，未覆盖计数 0。编译与试摆的格挡同为 11、8、7、4。重复吸收属于预期负例。退出仍报 26764 个 ObjectDB 实例和 3811 个资源残留，继续跟踪。此次未单独复跑图形矩阵、全量快速层、真人和实机，未验证食堂同步或阶段整体接入。
