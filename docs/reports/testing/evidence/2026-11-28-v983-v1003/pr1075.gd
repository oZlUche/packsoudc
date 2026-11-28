extends SceneTree
## v9.96（PR #1075）序章二持符者（格挡 19、护身符庇护 3）：布鲁图斯各套带法，五个种子，赢几场、打多久、
## 敌人剩多少血、我方剩多少血、伤害被格挡 / 庇护削了多少。对照：把格挡改回 12
const T2 := preload("res://tests/run/test_tutorial2.gd")

func _init() -> void:
	var c: TestSupport.Content = T2._content()
	var ward: Dictionary = c.graph.get_node(5).content
	print("PR1075 持符者内容：%s" % str(ward.get("base_stats")))
	var kits := [
		[&"poisoned_knife", &"tower_shield", &"bag_long"],
		[&"poisoned_knife", &"plate_cuirass", &"bag_long"],
		[&"longsword", &"tower_shield", &"bag_long"],
		[&"longsword", &"plate_cuirass", &"bag_long"],
		[&"knife", &"tower_shield", &"bag_long"],
		[&"knife", &"longsword", &"plate_cuirass", &"bag_long"],
	]
	for block in [19.0, 12.0]:
		var content := ward.duplicate(true)
		(content["base_stats"] as Dictionary)["block"] = block
		print("PR1075 —— 格挡 %d" % int(block))
		for kit in kits:
			var ids: Array[StringName] = []
			ids.assign(kit)
			var me: CombatantSpec = T2._player(c, ids)
			var foe := EnemyKit.spec_of(content, c.enemies, null, c.items)
			var wins := 0
			var secs := 0.0
			var my_hp := 0.0
			var foe_hp := 0.0
			var cut := 0
			var dealt := 0.0
			for seed_ in range(1, 6):
				var rng := RandomNumberGenerator.new(); rng.seed = seed_
				var r := BattleSim.run(me, foe, rng, 60.0)
				if r.winner == 0: wins += 1
				secs += r.duration
				my_hp += float(((r.final["sides"][0] as Dictionary)["resources"] as Dictionary)["hp"][0])
				foe_hp += float(((r.final["sides"][1] as Dictionary)["resources"] as Dictionary)["hp"][0])
				for raw in r.log:
					var e := raw as BattleEvent
					if e.name == BattleEvent.DAMAGE and e.side == 1:
						cut += e.get_int(&"block"); dealt += StatMath.to_float(e.get_int(&"amount"))
			print("PR1075 %s：赢 %d/5；平均打 %.1f 秒；我方剩 %.0f/%d；敌人剩 %.0f；打进去 %.0f，格挡削掉 %.0f" % [str(kit), wins, secs / 5.0, my_hp / 5.0, me.max_hp_int(), foe_hp / 5.0, dealt / 5.0, StatMath.to_float(cut) / 5.0])
	quit(0)
