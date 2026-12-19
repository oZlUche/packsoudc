## MOD-374 证据表：自造局外存档在营地副本上照原 Roast.roast_pantry 烤，列逐件推算与实际去向、成品、编号。
## godot --headless --path . --script res://tools/mod_374_pantry_roast.gd
extends SceneTree

const T := preload("res://tests/run/test_mod_374_pantry.gd")
const X := preload("res://core/run/mod_374/mod374_pantry.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-374 食材仓烤制逐件去向", ""]
	var cases := [
		["五档 + 器官 + 同名三件，仓库宽裕", [&"game_meat", &"prime_game_meat", &"vulture_breast", &"vulture_breast_nature", &"mod374_gold_meat", &"game_meat", &"game_meat", &"wolf_heart"], -1],
		["三件，仓库只剩一格", [&"game_meat", &"prime_game_meat", &"vulture_breast"], 1],
		["一件，仓库全满", [&"game_meat"], 0],
	]
	for cs in cases:
		var m := T._meta()
		for id in cs[1]:
			T._put(m, id)
		if int(cs[2]) >= 0:
			T._fill(m, int(cs[2]))
		var l := X.look(m, T._items())
		var d: Dictionary = l["done"]
		out.append("## %s" % cs[0])
		out.append("")
		out.append("成品 `%s`；生肉离仓 %d；仓库实收 %d；编号用 %d、空耗 %d；与推算一致 %s；原件不动 %s" % [JSON.stringify(d["got"], "", true), int(d["gone"]),
			(d["new_in_wh"] as Dictionary).size(), int(d["uids_used"]), int(d["wasted_uids"]), str(l["cmp"]["ok"]), str(l["source_same"])])
		out.append("")
		out.append("| UID | 原料 | 推算 | 实际 | 换位 |")
		out.append("| --- | --- | --- | --- | --- |")
		for r in l["cmp"]["rows"]:
			out.append("| %d | %s | %s | %s | %s |" % [int(r["uid"]), r["id"], r["want"], r["fate"], "是" if bool(r["moved"]) else ""])
		out.append("")
	print("\n".join(out))
	quit(0)
