## MOD-275：劣化武器持有与掉落的对照表（真实物品库、free_mode / 序章一局；每组只改一项）。
##
##     godot --headless --path . --script res://tools/mod_275_lesser_armament.gd -- --out [out.md]
extends SceneTree


func _run(chapter: String) -> RunState:
	var c := TestSupport.load_content(chapter, ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	run.meta = MetaState.new()
	return run


func _rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	return r


func _base() -> Dictionary:
	return {"enemy": "brute", "board": [4, 3], "items": [{"id": "knife", "at": [0, 0], "rot": 0}, {"id": "longsword", "at": [1, 0], "rot": 0}]}


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var run := _run("free_mode")
	var pro := _run("prologue_2")
	var lines: PackedStringArray = ["# MOD-275 劣化武器持有与胜后掉落", "", "持有几率 %.2f、掉落几率 %.2f（free_mode 进阶 0）。工具：`tools/mod_275_lesser_armament.gd`。" % [RedSources.hold_chance(0), RedSources.drop_chance(0)], "",
		"| 组 | 对手 | 持有掷数 | 持有 | 原因 | 换下 | 拿掉 | 装备原样 | 掉落掷数 | 掉落 | 再来 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var c2 := _base()
	c2["strength"] = 2
	var c3 := _base()
	c3["strength"] = 3
	var cases := [
		["A 首领，掷中，掉", &"core", _base(), run, 0.0, 0.0],
		["B 首领，掷中，没掉", &"core", _base(), run, 0.0, 0.99],
		["C 没掷中", &"core", _base(), run, 0.5, 0.0],
		["D 档 2", &"hunter", c2, run, 0.0, 0.0],
		["E 档 3", &"hunter", c3, run, 0.0, 0.0],
		["F 序章没档位", &"core", _base(), pro, 0.0, 0.0],
		["G 只有杂件（同类缺失）", &"core", {"enemy": "brute", "board": [4, 3], "items": [{"id": "wolf_heart", "at": [0, 0], "rot": 0}]}, run, 0.0, 0.0],
		["H 短剑换断水（要腾位）", &"core", {"enemy": "brute", "board": [1, 4], "items": [{"id": "shortsword", "at": [0, 0], "rot": 0}, {"id": "wolf_heart", "at": [0, 3], "rot": 0}]}, run, 0.0, 0.0],
		["I 腾位仍失败（狼心必掉）", &"core", {"enemy": "brute", "board": [1, 4], "items": [{"id": "shortsword", "at": [0, 0], "rot": 0}, {"id": "wolf_heart", "at": [0, 3], "rot": 0, "carried": true}]}, run, 0.0, 0.0],
		["J 精英（不在范围）", &"elite", _base(), run, 0.0, 0.0],
	]
	for cs in cases:
		var l := Mod275Lesser.new()
		var c: Dictionary = cs[2]
		var gear := JSON.stringify(c.get("items", []))
		var res := l.arm(c, cs[3], _rng(), cs[1], "f", cs[4])
		var rolled := {"dropped": [] as Array[StringName], "treasure": [] as Array[StringName]}
		var d := l.drop(c, cs[3], _rng(), rolled, "f", cs[5]) if String(res["why"]) != "out_of_scope" else {"why": "—"}
		var again := l.drop(c, cs[3], _rng(), rolled, "f", 0.0) if String(res["why"]) != "out_of_scope" else {"kept": false}
		var row: Dictionary = res["row"]
		lines.append("| %s | %s | %.2f | %s | %s | %s | %s | %s | %.2f | %s | %s |" % [cs[0], String(cs[1]), float(cs[4]), String(res["held"]) if String(res["held"]) != "" else "—",
			String(res["why"]), String(row.get("swapped", "")) if String(row.get("swapped", "")) != "" else "—", ",".join(row.get("removed", [])) if not (row.get("removed", []) as Array).is_empty() else "—",
			"是" if String(res["held"]) != "" or JSON.stringify(c.get("items", [])) == gear else "否", float(cs[5]), String(d["why"]), "读回" if bool(again.get("kept", false)) else "—"])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
