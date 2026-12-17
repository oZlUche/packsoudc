## MOD-19 同种子前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_19_return.gd > table.md
## 回头捡演练原样本图，同一种子、同一条路，五种关法：路径、时间、成功、找到的物品去向、负重、开场盾。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

const PATH := [1, 4, 0, 4, "pick", 1, "pick", 2]


func _initialize() -> void:
	var s := T.seed_where({4: true, 1: true})
	print("# MOD-19 同种子前后表\n")
	print("种子 %d，样本图 loop，持 07P3、07P4；路径 1 → 4 → 0 → 4（回访，捡起地上全部）→ 1（回访，捡起）→ 2（战斗）。\n" % s)
	print("| 关掉 | 走到 | 时间 | 判定（4 / 1） | 成功 | 物品去向 | 负重（原重量） | 回访点 | 2 号开场盾 |")
	print("|---|---|---|---|---|---|---|---|---|")
	for row in [["（全开）", []], ["发现", [Mod19Keys.JUDGE]], ["预备", [Mod19Keys.POCKET]], ["再试", [Mod19Keys.AGAIN]], ["减重", [Mod19Keys.LIGHT]],
			["返程盾", [Mod19Keys.SHIELD]], ["全部", Mod19Keys.ORDER]]:
		var cfg := Mod19Config.without(row[1])
		var p := P.open(M.LOOP, [K.P3, K.P4], {"seed": s})
		var judges: Array = []
		for step in PATH:
			if step is String:
				for inst in p.ground_of(p.here()).items():
					Mod19Carry.pick(p, (inst as ItemInstance).uid)
				continue
			var r := Mod19Return.step_to(p, int(step), cfg)
			if int(step) in [4, 1] and String(r["judge"]) != R.J_FIRST:
				judges.append(String(r["judge"]) if String(r["judge"]) != "" else "判")
		var where: Array = []
		for k in p.record["trace"]:
			where.append("%s→%s" % [k, String(p.record["trace"][k]["where"])])
		var fight := int((p.record["battles"] as Array).back()["shield"]) if not (p.record["battles"] as Array).is_empty() else -1
		print("| %s | %d | %d | %s | %d | %s | %d（%d） | %d | 原记 %d，开关层读 %d |" % [row[0], p.here(), p.clock(), " / ".join(judges), p.hits(),
			"、".join(where) if not where.is_empty() else "无", Mod19Carry.move_weight(p, cfg), Mod19Carry.move_weight(p, Mod19Config.without([Mod19Keys.LIGHT])),
			Mod19Carry.points(p), fight, Mod19Carry.shield(p, cfg)])
	print("\n「原记」= 原演练在进战斗点时自己记下的盾（它不看开关）；宿主接线后开场盾读开关层那一列。")
	quit(0)
