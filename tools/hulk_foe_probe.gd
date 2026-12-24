## MAP07-B：船骸三种新敌人和两种现成敌人，四套行装、三档强度各打 24 场的胜率和血量差
extends SceneTree
const Base := preload("res://tests/enemies/test_frozen_ford_enemies.gd")
const KITS := {
	"短剑盾甲": [&"shortsword", &"round_shield", &"leather_armor", &"salve"],
	"双短剑板甲": [&"shortsword", &"shortsword", &"plate_cuirass", &"salve"],
	"三匕首": [&"quenched_dagger", &"knife", &"knife", &"salve"],
	"战锤": [&"warhammer", &"salve"],
}
func _init() -> void:
	var c := TestSupport.load_content("stranded_hulk", ["characters", "events", "loadouts", "difficulties", "carry"])
	for tier in [0, 1, 2]:
		for id in [&"rope_rat", &"ballast_hand", &"lamp_jelly", &"pit_viper", &"shell_crab"]:
			var line := "档%d %s" % [tier, id]
			for k in KITS:
				var me := Base._me(c, KITS[k], [180.0, 250.0, 400.0][tier])
				var heavy := 0
				for x in KITS[k]: heavy = maxi(heavy, ItemWeight.of(c.items.get_def(x)))
				var w := 0
				var m := 0.0
				for i in 24:
					var foe := Base._foe(c, id, tier, i)
					if foe.trick == &"ballast_load": foe.trick_value = heavy
					var r := Base._run(me, foe, i)
					w += 1 if r.winner == 0 else 0
					m += Base._left(r, 0) - Base._left(r, 1)
				line += " | %s %d%% %+d" % [k, roundi(w * 100.0 / 24), roundi(m / 24 * 100)]
			print(line)
	quit()
