## MOD-469：合成产物落位逐例对照表（[Mod469FusionFootprint]）。复用测试里的盘与假道具（[code]tests/inventory/test_mod_469_fusion_footprint.gd[/code]），
## 每例列：成品形状、被拿掉的材料（顺序、原点、朝向）、类别（并集内 / 盖一格外伸 / 无）、原实现首选、最左上首选、并集内全部解、盖格全部解、实放、对上。
##
##     godot --headless --path . --script res://tools/mod_469_footprint_table.gd -- [--out=路径.md]
extends CliTool

const T := preload("res://tests/inventory/test_mod_469_fusion_footprint.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var lines: Array[String] = ["## MOD-469 合成产物落位：原实现 vs 全部可行解", "",
		"| 样例 | 成品 | 材料（被压在前） | 类别 | 原实现首选 | 最左上 | 一致 | 并集内全部解 | 盖格全部解（盖/伸） | 实放 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var bad := 0
	var differ := 0
	var n := 0
	for cs in _cases():
		var board: GridInventory = cs[2]
		var freed: Array = cs[3]
		var def: ItemDef = cs[1]
		var c := Mod469FusionFootprint.check(board, freed, def)
		n += 1
		if not bool(c["ok"]):
			bad += 1
		var pick: Dictionary = c["landing"] if c["kind"] == "inside" else c["covering"]
		var tl: Dictionary = c["inside_top_left"] if c["kind"] == "inside" else c["cover_top_left"]
		var same: bool = c["landing_is_top_left"] if c["kind"] == "inside" else c["covering_is_top_left"]
		if not same:
			differ += 1
		var mats := []
		for it in freed:
			var inst := it as ItemInstance
			mats.append("%s@%s r%d" % [inst.def.id, _v(inst.origin), inst.rotation])
		var ins := []
		for s in c["inside"]:
			ins.append("r%d%s" % [s["rot"], _v(s["origin"])])
		var cov := []
		for s in c["cover"]:
			cov.append("r%d%s %d/%d" % [s["rot"], _v(s["origin"]), s["overlap"], s["outside"]])
		var rp: Dictionary = c["replay"]
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [cs[0], "/".join(def.shape.to_bits(0).split("\n")), "；".join(mats), c["kind"],
			_s(pick), _s(tl), "是" if same else "否", " ".join(ins) if not ins.is_empty() else "—", " ".join(cov) if not cov.is_empty() else "—",
			("放得下" if rp["same"] else "不符") if not rp.is_empty() else "—", "是" if c["ok"] else "否：%s" % ",".join(c["problems"])])
	lines.insert(2, "共 %d 例；对不上 %d 例；原实现首选与最左上不同 %d 例（都在可行解内）。坐标 (x,y)，r = 朝向。" % [n, bad, differ])
	lines.insert(3, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 例，对不上 %d，首选不同 %d）" % [out, n, bad, differ])
	else:
		print(md)
	finish(0)


func _v(p: Vector2i) -> String:
	return "(%d,%d)" % [p.x, p.y]


func _s(d: Dictionary) -> String:
	return "r%d%s" % [d["rot"], _v(d["origin"])] if not d.is_empty() else "—"


## 每例：[名字, 成品, 盘（材料已拿掉）, freed]
func _cases() -> Array:
	var out: Array = []
	var notch := T._def("m469_notch", ["01", "11"])
	var pair := T._def("m469_pair", ["11"])
	var bar3 := T._def("m469_bar3", ["111"])
	var two := T._def("m469_bar2", ["11"])
	var dot := T._def("m469_dot", ["1"])
	var b := GridInventory.new(Vector2i(6, 5), 1)
	var sq := T._put(b, T._def("m469_sq", ["11", "11"]), Vector2i(1, 1))
	out.append(["缺左上 · 2×2 旧格", notch, b, T._free(b, [sq])])
	b = GridInventory.new(Vector2i(6, 5), 1)
	var big := T._put(b, T._def("m469_big", ["111", "111", "111"]), Vector2i(0, 0))
	out.append(["缺左上 · 3×3 旧格", notch, b, T._free(b, [big])])
	b = GridInventory.new(Vector2i(6, 3), 1)
	var x := T._put(b, two, Vector2i(0, 0))
	var y := T._put(b, two, Vector2i(3, 0))
	out.append(["两片离散", bar3, b, T._free(b, [x, y])])
	for order in [0, 1]:
		b = GridInventory.new(Vector2i(5, 4), 1)
		var v := T._put(b, two, Vector2i(0, 0), 1)
		var h := T._put(b, two, Vector2i(1, 0), 0)
		out.append(["首件竖放" if order == 0 else "交换顺序", pair, b, T._free(b, [v, h] if order == 0 else [h, v])])
	b = GridInventory.new(Vector2i(5, 5), 1)
	var one := T._put(b, dot, Vector2i(2, 2))
	out.append(["并列锚点（外伸）", pair, b, T._free(b, [one])])
	b = GridInventory.new(Vector2i(5, 5), 1)
	one = T._put(b, dot, Vector2i(2, 2))
	T._wall(b, [Vector2i(3, 2)])
	out.append(["右邻已占", pair, b, T._free(b, [one])])
	b = GridInventory.new(Vector2i(5, 5), 1)
	one = T._put(b, dot, Vector2i(2, 2))
	T._wall(b, [Vector2i(1, 2), Vector2i(3, 2), Vector2i(2, 1), Vector2i(2, 3)])
	out.append(["四邻全占", pair, b, T._free(b, [one])])
	b = GridInventory.new(Vector2i(4, 3), 1)
	one = T._put(b, dot, Vector2i(3, 2))
	out.append(["右下角边界", pair, b, T._free(b, [one])])
	b = GridInventory.new(Vector2i(4, 3), 1)
	one = T._put(b, dot, Vector2i(3, 2))
	out.append(["右下角 · 缺左上", notch, b, T._free(b, [one])])
	return out
