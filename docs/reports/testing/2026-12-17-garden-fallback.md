# 熬汤模块缺席时的普通开战与生吃

2026-12-17 · [检验原单](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#garden-fallback) · [#1884](https://github.com/oZlUche/packsoudc/pull/1884) [bc4a49179](https://github.com/oZlUche/packsoudc/commit/bc4a491798bc416cf6888f92debcf56d33e0dab1)，代码 878c727ea。

## 复现结果

在没有 MOD-36 的原分支上，n4 搜索后，分别用相同的四份新演练做对照。Mod45Meal 拒绝普通开战和生吃，Mod21Garden 在同版可正常执行。当前 test_mod_45 的 run_absent 把前两项拒绝也当成通过。影响限该组合适配器，未证明正式游戏存在相同问题。

| 接口 | 动作 | 原因 | 战斗数 | 经验 | UID 6 |
|---|---|---|---|---|---|
| MOD-45 | 不带汤开战 | mod45:mod36_absent | 0 | 0 | 在手 |
| MOD-21 | 不带汤开战 | 空 | 1 | 0 | 在手 |
| MOD-45 | 生吃 | mod45:mod36_absent | 0 | 0 | 在手 |
| MOD-21 | 生吃 | 空 | 0 | 3 | eaten |

带汤预览、带汤请求在服务缺席时拒绝是预期负例。原套与探针未报工具错误。探针只打印对照，退出 0 表示取数成功。两组均未运行正式实局、全量快速层、窗口和真人操作。Claude 另报的 T36 窗口与工具两项缺件未覆盖，本次未跑该套。

## 命令与证据

Linux，Godot 4.7.1.stable.official.a13da4feb。逐组隔离 HOME 和 XDG，导出 assets、core、data、project.godot、tools、tests、ui，复用导入资源缓存。两组先跑 `godot --headless --path . --import`，均退出 0。

1. 原分支将下方探针临时保存为 probe59.gd，执行 `godot --headless --path . --script res://probe59.gd`。再执行 `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_45 test_layering`，39 + 12 = 51 项通过。
2. 独立副本另取 [#1868](https://github.com/oZlUche/packsoudc/pull/1868) [cf6611a32](https://github.com/oZlUche/packsoudc/commit/cf6611a322ae537166c3dd427116dab07dc822ea) 的 core/run/mod_36/、tests/run/test_mod_36_soup_seed.gd、core/run/faith/ 下 p07_trial_soup.gd 和 p07_trial_soup_drink.gd 及 UID。执行 `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_45 test_mod_36 test_mod_21 test_qa_gardener_taste test_layering`，108 + 72 + 78 + 19 + 12 = 289 项通过。两次测试均退出 0，跳过及套件自报未覆盖均为 0。

```gdscript
extends SceneTree
func _initialize() -> void:
	var cfg := Mod45Config.without([])
	for op in ["fight","eat"]:
		for host in [45,21]:
			var p := P07GardenerSeedPractice.open(["06S1","06P2","06P4"])
			Mod21Garden.search(p,cfg.c21,"n4")
			var rec := Mod45Meal.fresh_rec()
			var r: Dictionary
			if op == "fight":
				r = Mod45Meal.fight(p,cfg,rec,{}) if host==45 else Mod21Garden.fight(p,cfg.c21,{})
			else:
				r = Mod45Meal.eat(p,cfg,rec,6) if host==45 else Mod21Garden.eat(p,cfg.c21,6)
			print("PROBE ",host," ",op," why=",r.get("why","?")," fights=",p.record.fights.size()," xp=",p.record.get("xp",0)," gone=",p.piece(6).get("gone","?"))
	quit()
```
