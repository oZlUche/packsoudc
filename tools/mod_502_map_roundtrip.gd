extends SceneTree
## MOD-502 独立对照：godot --headless --path . -s res://tools/mod_502_map_roundtrip.gd -- --case=NAME [--seed=N] [--off]
## NAME：content（嵌套内容）、bounds（归整边界）、produce（产物）、null_produce（产物值为空）、legacy（旧档缺项）、real（真实环图，配 --seed）。
## 打印一行 M502 {...}：宿主读回、独立账预期、差异按 json / host 分列；不写存档。坏参数退出 2。

const P := preload("res://core/run/mod_502/mod502_probe.gd")
const CASES := ["content", "bounds", "produce", "null_produce", "legacy", "real"]


func _init() -> void:
	var c := ""
	var s := "3"
	var on := true
	var ok := true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--case="):
			c = x.substr(7)
		elif x.begins_with("--seed="):
			s = x.substr(7)
		elif x == "--off":
			on = Mod502Keys.resolve({Mod502Keys.KEY: false}).on
		else:
			ok = false
	if not ok or not CASES.has(c) or not s.is_valid_int():
		print("M502 bad_arg")
		quit(2)
		return
	var out := {"case": c}
	match c:
		"content", "bounds":
			var src: Dictionary = {"mult": 2.0, "rate": 0.5, "loot": [1, 2.0, {"w": 4.0}], "keyed": {3: 1}} if c == "content" \
				else {"under": 8999999999999998.0, "at": 9.0e15, "ibig": 10000000000000000, "negz": -0.0}
			var n := MapNode.new()
			n.content = src
			var back := P.node_trip(n.to_dict())
			out["back"] = var_to_str(back.content)
			out["expect_same"] = back.content == P.expect(src)
			out["diff"] = _brief(P.diff(src, back.content)) if on else []
		"produce":
			var n := MapNode.new()
			n.produce = {"ore": 1.5, "herb": 2.0, "wood": 1}
			var b := MapNode.from_dict(P.json_trip(n.to_dict()))
			out["back"] = var_to_str(b.produce)
			out["diff"] = _brief(P.diff(n.produce, b.produce)) if on else []
		"null_produce":
			var b := MapNode.from_dict({"id": 1, "produce": {"a": 1.5, "c": null}})
			out["node_null"] = b == null
		"legacy":
			var b := MapNode.from_dict({"id": 6.0, "danger": 1.9, "tier": "2"})
			out["back"] = b.to_dict()
		"real":
			var r := P.real_graph(int(s))
			var by := {"json": 0, "host": 0}
			for d in r.diffs:
				by[d.by] += 1
			out.merge({"seed": int(s), "nodes": r.nodes, "edges": r.edges, "produce_nodes": r.produce_nodes, "stable": r.stable,
				"diff_count": by if on else {}, "first": _brief(r.diffs.slice(0, 3)) if on else []})
	print("M502 ", JSON.stringify(out))
	quit(0)


func _brief(ds: Array) -> Array:
	return ds.map(func(d: Dictionary) -> String: return "%s %s:%s→%s" % [d.by, d.path, d.get("t_before", ""), d.get("t_after", "")])
