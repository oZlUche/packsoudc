## MOD-313：真实一局（free_mode，出生点旁事件点）挂起真实钟房与临时门禁事件，逐步列：选了什么、记号、点状态、回来走的路、弹没弹、门禁能不能过、钱。
##
##     godot --headless --path . --script res://tools/mod_313_gate_return.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_313_gate.gd")


func _row(lines: PackedStringArray, step: String, s: RunState, node: MapNode, r: Dictionary) -> void:
	var st := Mod313Gate.state(s.events, node)
	var gate := Mod313Gate.options(s.events, node)
	lines.append("| %s | %s | %s | %s | %s | %s | %d | %s |" % [step, "是" if bool(st["flag"]) else "否", "是" if bool(st["visited"]) else "否",
		String(r.get("preview", {}).get("route", "—")) if r.has("preview") else "—", ",".join(r.get("shown", [])) if r.has("shown") else "—",
		("能" if bool(gate[0]["ok"]) else "灰") if not gate.is_empty() else "—", s.wallet.balance, "无差" if (r.get("diff", []) as Array).is_empty() else str(r["diff"])])


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-313 门禁事件暂离与回到原点再选", "",
		"free_mode 开局，出生点旁的事件点挂起临时门禁 t313_gate（0 要一瓶伤药、过了给 7 钱；1 要 30 钱；2 先回地图）。工具：`tools/mod_313_gate_return.gd`。", "",
		"| 步 | 门的记号 | 门点用过 | 这一步去处的路 | 弹 | 伤药门 | 钱 | 核对 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	var st := T._at(c, T._gate())
	if not st.is_empty():
		var s: RunState = st["run"]
		var node: MapNode = st["node"]
		var from := int(st["from"])
		_row(lines, "到门前", s, node, {})
		_row(lines, "先回地图", s, node, Mod313Gate.choose(s.events, 2))
		_row(lines, "走开", s, node, Mod313Gate.step(s, from))
		_row(lines, "空手回来", s, node, Mod313Gate.step(s, node.id))
		_row(lines, "再先回地图", s, node, Mod313Gate.choose(s.events, 2))
		_row(lines, "走开", s, node, Mod313Gate.step(s, from))
		T._carry(c, s)
		_row(lines, "背上伤药", s, node, {})
		_row(lines, "带伤药回来", s, node, Mod313Gate.step(s, node.id))
		_row(lines, "过门", s, node, Mod313Gate.choose(s.events, 0))
		_row(lines, "走开", s, node, Mod313Gate.step(s, from))
		_row(lines, "已过再访", s, node, Mod313Gate.step(s, node.id))
		_row(lines, "再过一次", s, node, Mod313Gate.choose(s.events, 0))
		_row(lines, "走开", s, node, Mod313Gate.step(s, from))
		_row(lines, "第三次回来", s, node, Mod313Gate.step(s, node.id))
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
