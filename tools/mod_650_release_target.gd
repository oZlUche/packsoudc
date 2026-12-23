## MOD-650：整局地图上按住左键期间镜头变化，原入口与副本（Mod650Gate）逐帧对照。
## godot --headless --path . -s res://tools/mod_650_release_target.gd -- [--table] [--out res://路径.md]
## 每一格新开一局（同一种子），鼠标事件经根窗口真分发；每一步做完等到地图屏空闲（最多 240 帧）再记一行：
## 帧号、视图坐标与窗口坐标、缩放 / 平移 / 视图尺寸、指针下的点、这一步发出的信号、站在哪、走了几步、花了多少、按着没、拖着没。
## 「程序」列 = 代码直接改镜头（平移 / 缩放）；「自然」列 = 玩家自己能做的（原地滚轮、改窗口、挪鼠标、右键）。
extends SceneTree

const CASES := [
	{"col": "自然", "name": "正常点可走点", "plan": {"target": "walk", "change": "same", "cam": "none", "next": true}},
	{"col": "程序", "name": "按着时平移，换成另一可走点", "plan": {"target": "walk", "change": "other", "cam": "pan", "next": true}},
	{"col": "程序", "name": "按着当前点时平移，换成可走点", "plan": {"target": "current", "change": "other", "cam": "pan", "next": true}},
	{"col": "程序", "name": "按着空白时平移，换成当前点", "plan": {"target": "blank", "change": "out", "cam": "pan", "next": true}},
	{"col": "程序", "name": "按着时缩放，移出", "plan": {"target": "walk", "change": "out", "cam": "zoom", "next": true}},
	{"col": "自然", "name": "按着时原地滚轮", "plan": {"target": "walk", "change": "other", "cam": "wheel", "next": true}},
	{"col": "自然", "name": "按着时改窗口尺寸", "plan": {"target": "walk", "change": "out", "cam": "resize", "next": true}},
	{"col": "自然", "name": "挪 5 像素（阈值内）", "plan": {"target": "walk", "change": "same", "cam": "none", "move": 5, "next": true}},
	{"col": "自然", "name": "挪 7 像素（成了拖）", "plan": {"target": "walk", "change": "same", "cam": "none", "move": 7, "next": true}},
	{"col": "自然", "name": "按着时右键取消", "plan": {"target": "walk", "change": "same", "cam": "none", "cancel": true, "next": true}},
]

var _out := PackedStringArray()


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var table := args.has("--table")
	var path := ""
	var k := args.find("--out")
	if k >= 0 and k + 1 < args.size():
		path = args[k + 1]
	var sum: Array = []
	for c in CASES:
		for gated in [false, true]:
			var r: Dictionary = await _run(c, gated, table)
			sum.append(r)
	_line("")
	_line("| 列 | 情形 | 入口 | 按下时 | 松开时压着 | 松开发出 | 松开后站在 | 走步 / 花费 | 下一次正常点击后 | 副本判定 |")
	_line("|---|---|---|---|---|---|---|---|---|---|")
	for r in sum:
		_line("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r["col"], r["name"], r["who"], r["held"], r["under"], r["sig"], r["cur"], r["sc"], r["next"], r["why"]])
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("\n".join(_out) + "\n")
		f.close()
	quit(0)


func _line(s: String) -> void:
	print(s)
	_out.append(s)


func _settle(w: Mod650Walk, most: int = 240) -> int:
	var n := 0
	while n < most:
		await process_frame
		n += 1
		if n >= 2 and w.idle():
			break
	return n


func _run(c: Dictionary, gated: bool, table: bool) -> Dictionary:
	root.size = Vector2i(1600, 1000)
	var w := Mod650Walk.new().start(root)
	await process_frame
	await process_frame
	var who := "副本" if gated else "原入口"
	var out := {"col": c["col"], "name": c["name"], "who": who, "held": "—", "under": "—", "sig": "—", "cur": "—", "sc": "—", "next": "—", "why": "—"}
	if not w.begin():
		out["why"] = "开局失败"
		w.finish()
		return out
	await _settle(w)
	for _i in 8:
		if not w.clear_one():
			break
		await _settle(w)
	var v = w.view()
	v.stop_follow()
	var s0: Dictionary = w.state()
	var g: Mod650Gate = Mod650Gate.new().attach(v) if gated else null
	var b := Mod650Bench.new().setup(v, w.calls(), c["plan"], g)
	if table:
		_line("")
		_line("### %s · %s · %s（%s；%s）" % [c["col"], c["name"], who, b.intent, b.note])
		_line("| 帧 | 步骤 | 视图坐标 | 窗口坐标 | 缩放 | 平移 | 视图尺寸 | 指针下 | 信号 | 站在 | 走步 | 花费 | 按着 | 拖着 | 挡着 |")
		_line("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var frame := 0
	var pre_rel := -2
	var left_map := ""
	while not b.done():
		var nm := String(b.steps[b.rows.size()][0])
		if nm.begins_with("下一次") and w.map() == null:
			left_map = w.overlay_name()
			break
		var pre := int(v.node_at(v.to_canvas(b.p + (Vector2(int(c["plan"].get("move", 0)), 0) if not nm.begins_with("下一次") else Vector2.ZERO)))) if not nm.begins_with("下一次") else -2
		if nm == "左键松开":
			pre_rel = pre
		b.act()
		frame += await _settle(w)
		b.record()
		var r: Dictionary = b.rows[b.rows.size() - 1]
		if nm.begins_with("下一次") and nm.ends_with("挪到可走点"):
			var hv := root.gui_get_hovered_control()
			if hv != v:
				left_map = "地图被挡（%s）" % _ctl(hv)
		if table:
			var gp: Vector2 = v.get_global_transform_with_canvas() * Vector2(r["screen"])
			_line("| %d | %s | %s | %s | %.2f | %s | %s | %s | %s | %d | %d | %d | %s | %s | %s |" % [frame, r["step"], str(Vector2(r["screen"]).round()), str(gp.round()),
				float(r["zoom"]), str(Vector2(r["pan"]).round()), str(Vector2(r["size"]).round()), _who(int(r["under"]), b), r["signals"],
				int(r["cur"]), int(r["steps"]) - int(s0["steps"]), int(r["cost"]) - int(s0["cost"]), "是" if r["held"] else "", "是" if r["drag"] else "", w.overlay_name()])
		if left_map != "":
			break
	var rel := {}
	for r in b.rows:
		if String(r["step"]) == "左键松开" and rel.is_empty():
			rel = r
	var last: Dictionary = b.rows[b.rows.size() - 1]
	out["held"] = _who(b._b, b)
	out["under"] = _who(pre_rel, b)
	out["sig"] = String(rel["signals"]) if String(rel["signals"]) != "" else "无"
	out["cur"] = str(int(rel["cur"]))
	out["sc"] = "%d / %d" % [int(rel["steps"]) - int(s0["steps"]), int(rel["cost"]) - int(s0["cost"])]
	out["next"] = ("%s，没点" % left_map) if left_map != "" else "%d / %d" % [int(last["steps"]) - int(s0["steps"]), int(last["cost"]) - int(s0["cost"])]
	if g != null:
		out["why"] = "放行" if g.rows.is_empty() or bool(g.rows[0]["pass"]) else String(g.rows[0]["why"])
		g.detach()
	if b.rows.size() < b.steps.size() and table:
		_line("| — | （%s，下一次点击不做） | | | | | | | | | | | | | |" % left_map)
	b.detach()
	w.finish()
	await process_frame
	return out


func _ctl(c: Control) -> String:
	if c == null:
		return "无"
	var n: String = String(c.get_script().get_global_name()) if c.get_script() != null else ""
	var at := c
	while n == "" and at.get_parent() is Control:
		at = at.get_parent() as Control
		n = String(at.get_script().get_global_name()) if at.get_script() != null else ""
	return String(n) if n != "" else c.get_class()


func _who(id: int, _b: Mod650Bench) -> String:
	if id < 0:
		return "空白"
	return "节点 %d" % id
