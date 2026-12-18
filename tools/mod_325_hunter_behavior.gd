## MOD-325：真实一局（free_mode + 只开猎手的探针难度）真实追猎者走实步，逐步列玩家落点、猎手原位置、能走的邻点（被拦原因）、
## 感知、选点理由、落点与随机序号；再对五类行动逻辑在同一点直接调原 _move 列选点与核对。
##
##     godot --headless --path . --script res://tools/mod_325_hunter_behavior.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_325_move.gd")


static func _rows(p: Dictionary) -> String:
	var parts: PackedStringArray = []
	for r in p["rows"]:
		parts.append("%d%s" % [int(r["id"]), "" if bool(r["ok"]) else "（%s）" % String(r["why"])])
	return " ".join(parts) if not parts.is_empty() else "—"


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-325 猎手感知前后的行动选择", "",
		"free_mode 开局 + 只开猎手机制的探针难度（1 只，出现距离 0）。工具：`tools/mod_325_hunter_behavior.gd`。", "",
		"## 真实猎手定义走实步（原 step_to → _arrival_gate → on_player_step）", "",
		"| 定义 · 步 | 玩家到 | 猎手 · 原位置 | 能走的邻点（被拦） | 距离 / 感知 | 理由 | 选点 → 落点 | 随机序号 | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for did in [&"hunter_1", &"hunter_2"]:
		var st := T._live(null, 1, did)
		if st.is_empty():
			continue
		var s: RunState = st["run"]
		for i in 10:
			if s.is_over() or not s.events.pending.is_empty():
				break
			var mv := s.travel.available_moves()
			if mv.is_empty():
				break
			var r := Mod325Move.step(s, mv[i % mv.size()])
			if (r["plan"] as Dictionary).is_empty():
				continue
			for p in r["plan"]["rows"]:
				var sp: Dictionary = p["steps"][0] if not (p["steps"] as Array).is_empty() else {"rows": [], "dist": 0, "range": 0, "sensed": false, "why": String(p["why"]), "roll": null}
				lines.append("| %s · %d | %d | %d · %d | %s | %.0f / %.0f %s | %s%s | %d → %s | %d → %d | %s |" % [String(did), i + 1, int(r["player"]), int(p["uid"]), int(p["from"]), _rows(sp),
					float(sp["dist"]), float(sp["range"]), "感知" if bool(sp["sensed"]) else "没感知", String(sp["why"]),
					"（掷 %.2f）" % float(sp["roll"]) if sp["roll"] != null else "", int(p["land"]), str(r["landed"].get(int(p["uid"]), "?")),
					int(p["k0"]), int(p["k_end"]), String(r["why"]) if String(r["why"]) != "" else ("无差" if (r["diff"] as Array).is_empty() else str(r["diff"]))])
			if bool(r.get("engaged", false)):
				lines.append("| — | 开打（猎手够得着，挂起进点） | | | | | | | |")
				break
	lines.append_array(["", "## 五类在同一点直接调原 _move", "", "| 行动逻辑 | 感知范围 | 原位置 | 能走的邻点 | 理由 | 选点 → 落点 | 随机序号 +n | 核对 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"])
	var kinds: Array = [["埋伏", AmbushBehavior.new()], ["巡逻 1", T._patrol(1)], ["巡逻 0", T._patrol(0)], ["游荡", WanderBehavior.new()],
		["靠近 0.5", T._approach(0.5)], ["靠近 0", T._approach(0.0)], ["靠近 1", T._approach(1.0)], ["远离", FleeBehavior.new()]]
	for kv in kinds:
		var st2 := T._live(kv[1])
		if st2.is_empty():
			continue
		var sys: HunterSystem = st2["sys"]
		var h: Hunter = st2["h"]
		var def: HunterDef = st2["def"]
		h.territory.clear()
		var spot := T._spot(sys)
		for sense in [0.0, 99.0]:
			h.node_id = spot
			def.sense_range = sense
			var k := sys.run.rng.index_of(HunterSystem.STREAM)
			var p := Mod325Move.pick(sys, h, spot)
			var r := Mod325Move.act(sys, h.uid)
			lines.append("| %s | %.0f | %d | %s | %s%s | %d → %d | %d | %s |" % [kv[0], sense, spot, _rows(p), String(p["why"]),
				"（掷 %.2f）" % float(p["roll"]) if p["roll"] != null else "", int(p["choice"]), int(r["land"]), int(r["k"]) - k,
				"无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	print(text)
	quit()
