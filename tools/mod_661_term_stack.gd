extends SceneTree

# 独立采集器：两轮全新夹具，对照 Model 投影，输出一次 JSON
const Model = preload("res://core/run/mod_661/term_stack.gd")
const SRC := Vector2(44, 44)
const OUT := Vector2(1590, 890)

# 菜单哨兵：统计未被消费的 Escape 按下
class Menu extends Node:
	var count: int = 0
	func _unhandled_input(event: InputEvent) -> void:
		var k := event as InputEventKey
		if k != null and k.pressed and k.keycode == KEY_ESCAPE:
			count += 1

var _elapsed: float = 0.0
var _done := false
var _tip: HoverTip
var _m: Model
var _menu: Menu
var _trace: Array = []
var _in_model: bool = false
var _source: String = "direct"
var _pointer := Vector2.ZERO
var _synthetic := false
var _word := ""
var _link: RichTextLabel



func _initialize() -> void:
	call_deferred("_main")

func _process(delta: float) -> bool:
	# 看门狗：卡死则退出码 2
	if _done:
		return false
	_elapsed += delta
	if _elapsed > 60.0:
		_done = true
		print(JSON.stringify({"error": "watchdog"}))
		quit(2)
	return false

static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db

func _main() -> void:
	var db := _db()
	var a: Array = await _round(db)
	var b: Array = await _round(db)
	var sa := JSON.stringify(a)
	var sb := JSON.stringify(b)
	var errs: Array = []
	for r: Dictionary in a:
		var re: Array = r["errors"]
		for e: String in re:
			errs.append("%s/%s: %s" % [String(r["kind"]), String(r["phase"]), e])
		var c: Variant = r["compare"]
		if c is bool and not bool(c):
			errs.append("%s/%s: 与模型不一致 %s" % [String(r["kind"]), String(r["phase"]), String(r["first_diff"])])
	var det := sa == sb
	if not det:
		errs.append("两轮语义轨迹不一致")
	var first_diff: Dictionary = {}
	for row: Dictionary in a:
		if not row["errors"].is_empty() or row["first_diff"] != "":
			first_diff = row
			break
	if not det and first_diff.is_empty():
		for i: int in maxi(a.size(), b.size()):
			if i >= a.size() or i >= b.size() or a[i] != b[i]:
				first_diff = {"replay_index": i}
				break
	_done = true
	var ok := errs.is_empty() and not a.is_empty()
	print(JSON.stringify({"ok": ok, "deterministic": det, "errors": errs, "item": "poison_arrows", "first_diff": first_diff, "rounds": [a, b]}))
	quit(0 if ok else 1)

# 单轮：全新夹具（同 test_tooltip_170，毒箭普通棋盘）
func _round(db: ItemDatabase) -> Array:
	_trace = []
	_in_model = false
	_source = "viewport"
	_pointer = Vector2.ZERO
	_synthetic = false
	_word = ""
	_menu = Menu.new()
	root.add_child(_menu)
	var host := Control.new()
	host.size = Vector2(1600, 900)
	root.add_child(host)
	var board := GridInventory.new(Vector2i(4, 3), 1)
	var arrows := ItemInstance.create(db.get_def(&"poison_arrows"))
	board.place(arrows, Vector2i(0, 0), 0)
	var view := InventoryView.new()
	view.inventory = board
	view.position = Vector2(20, 20)
	view.size = Vector2(board.size) * InventoryView.CELL
	host.add_child(view)
	_tip = HoverTip.new()
	host.add_child(_tip)
	_tip.set_process(false)
	_tip.watch(view)
	await process_frame
	var ts: float = HoverTip.TERM_SEC
	# —— 真实输入：来源处移动、窗内背景点击、窗外点击、Escape ——
	_motion(SRC)
	await _rec("real_motion_source", _stale_errs())
	if not _tip.is_showing():
		return await _finish(host)
	_source = "direct"
	_tip.pin(_tip._panel)
	_m = Model.new()
	_m.start()
	_in_model = true
	await _rec("pin_root", [])
	var terms: Dictionary = _tip._panel.terms
	if terms.is_empty():
		await _rec("no_terms", ["主窗无词条"])
		return await _finish(host)
	var ids := terms.keys()
	ids.sort()
	var meta := ""
	# 只选实际挂在道具富文本里的链接，不把词库候选当成可见词。
	for label in _tip._panel.find_children("*", "RichTextLabel", true, false):
		var rich := label as RichTextLabel
		if rich == null or not rich.is_visible_in_tree():
			continue
		for id in ids:
			if rich.text.contains("[url=term:" + String(id) + "]"):
				_link = rich
				meta = "term:" + String(id)
				break
		if not meta.is_empty():
			break
	if meta.is_empty():
		await _rec("no_visible_meta", ["没有找到可见关键词链接"])
		return await _finish(host)
	_word = meta
	_hover(_tip._panel, 0, meta)
	_tick(ts * 0.5, true)
	await _rec("hover_half", [] if _wins().size() == 1 else ["半程已开子窗"])
	_tick(ts * 0.5, true)
	await _rec("hover_reach", [] if _wins().size() == 2 else ["到点未开子窗"])
	_hover(_tip._panel, 0, "")
	_tick(0.01, true)
	await _rec("move_off_unpinned", [] if _wins().size() == 1 else ["未钉子窗未收"])
	_hover(_tip._panel, 0, meta)
	_tick(ts, true)
	await _rec("preview_again", [])
	var ws := _wins()
	var preview: Control = ws[1] if ws.size() > 1 else null
	_click(_tip._panel, 0, meta)
	ws = _wins()
	await _rec("click_reuse", [] if preview != null and ws.size() > 1 and ws[1] == preview and bool(ws[1].pinned) else ["点击未复用预览"])
	_hover(_tip._panel, 0, "")
	_tick(0.01, true)
	await _rec("move_off_pinned", [] if _wins().size() == 2 else ["钉住子窗被收"])
	# —— 合成词条（仅在上面之后注入）——
	ws = _wins()
	if ws.size() < 2:
		await _rec("no_child", ["缺子窗"])
		return await _finish(host)
	var child: HoverTip.TipWindow = ws[1] as HoverTip.TipWindow
	_synthetic = true
	child.terms["deep"] = {"name": "深层", "text": "说明"}
	_click(child, 1, "term:deep")
	await _rec("click_deep", [] if _wins().size() == 3 else ["深层未开"])
	ws = _wins()
	if ws.size() > 2:
		var prior_focus := _focus()
		var grand: HoverTip.TipWindow = ws[2] as HoverTip.TipWindow
		grand.terms["deep2"] = {"name": "深层二", "text": "说明"}
		_click(grand, 2, "term:deep2")
		await _rec("fourth_capped", [] if _wins().size() == 3 and _focus() == prior_focus else ["第四层或焦点异常"])
	var f0 := _focus()
	_click(child, 1, "term:__missing__")
	await _rec("invalid_term", [] if _focus() == f0 and _wins().size() == 3 else ["无效词改变焦点或层数"])
	# 子窗挂起悬停计时，再经主窗点击切换到 other
	child.terms["side"] = {"name": "旁支", "text": "说明"}
	_hover(child, 1, "term:side")
	_tick(ts * 0.5, true)
	var gen: int = int(_m.generation(1))
	await _rec("arm_child_timer", [])
	_tip._panel.terms["other"] = {"name": "另一个词", "text": "说明"}
	_click(_tip._panel, 0, "term:other")
	ws = _wins()
	await _rec("switch_other", [] if ws.size() == 2 and ws[1] == child and child.hover_term == "" and child.hover_t == 0.0 and bool(ws[1].pinned) and String(ws[1].origin_term) == "term:other" else ["未换窗钉住"])
	_tick(ts * 2.0, true)
	await _rec("past_old_timer", [] if _wins().size() == 2 else ["旧计时器开出子窗"])
	if is_instance_valid(child):
		child.body.meta_clicked.emit("term:deep")
		_m.click(1, "term:deep", child.terms.has("deep"), gen)
	await _rec("stale_click", [] if _wins().size() == 2 else ["陈旧点击产生下级窗"])
	# —— 内外收窗、重开、点击、Escape、未钉重开 ——
	_source = "viewport"
	await _press(_tip._panel.global_rect().position + Vector2(6, 6), "corner_probe")
	_m.dismiss(true)
	await _rec("dismiss_inside", [] if _wins().size() == 2 else ["窗内收窗"])
	# 旧样例保持原有失败条件，另外取子窗内不靠边的有效点。
	if not await _fresh_pair(meta):
		await _rec("inside_setup", ["未重建两扇钉住窗"])
		return await _finish(host)
	var second: HoverTip.TipWindow = _wins()[1]
	var inside := second.global_rect().get_center()
	if not second.contains_global(inside):
		await _rec("inside_hit", ["子窗中心未命中"])
	else:
		_source = "viewport"
		await _press(inside, "confirmed_inside")
		_m.dismiss(true)
		await _rec("confirmed_keep", [] if _wins().size() == 2 else ["有效点收窗"])
	# 无论先前点击如何，窗外对照必须重新建链。
	if not await _fresh_pair(meta):
		await _rec("outside_setup", ["不能从空窗验证关闭"])
		return await _finish(host)
	for w: HoverTip.TipWindow in _wins():
		if w.contains_global(OUT):
			await _rec("outside_hit", ["窗外坐标落在窗内"])
			return await _finish(host)
	_source = "viewport"
	await _press(OUT, "confirmed_outside")
	_m.dismiss(false)
	await _rec("dismiss_outside", [] if _wins().is_empty() else ["窗外未全收"])
	_synthetic = false
	_in_model = false
	_motion(SRC)
	await _rec("fresh_unpinned", _stale_errs())
	if not _tip.is_showing():
		return await _finish(host)
	_source = "direct"
	_tip.pin(_tip._panel)
	_in_model = true
	_m.start()
	await _rec("reopen_fresh", [] if _wins().size() == 1 else ["重开有残留"])
	_source = "direct"
	_click(_tip._panel, 0, meta)
	await _rec("direct_click_term", [] if _wins().size() == 2 else ["点击未开子窗"])
	_source = "viewport"
	_escape()
	_m.dismiss(false)
	await _rec("escape_close", [] if _menu.count == 0 else ["菜单收到 Escape"])
	_in_model = false
	_motion(OUT)
	_motion(SRC)
	await _rec("reopen_unpinned", _stale_errs())
	# 反向对照：没有钉住的窗时，同一哨兵必须能够收到 Esc。
	_escape()
	await _rec("escape_control", [] if _menu.count == 1 else ["未处理输入对照未送达"])
	return await _finish(host)

func _finish(host: Control) -> Array:
	host.queue_free()
	_menu.queue_free()
	_link = null
	_tip = null
	_menu = null
	_m = null
	_in_model = false
	await process_frame
	return _trace

func _stale_errs() -> Array:
	var e: Array = []
	var ws := _wins()
	if ws.size() != 1 or _tip._panel.terms.has("other") or ws[0].hover_term != "" or ws[0].hover_t != 0.0:
		e.append("源未命中或重开有残留")
	if ws.size() > 0 and bool(ws[0].pinned):
		e.append("重开残留钉住")
	if _menu.count != 0:
		e.append("菜单收到 Escape")
	return e

func _wins() -> Array:
	var out: Array = []
	var all: Array = _tip.windows()
	for w: Control in all:
		if is_instance_valid(w) and w.is_visible_in_tree():
			out.append(w)
	return out

func _hover(w: HoverTip.TipWindow, depth: int, meta: String) -> void:
	w.hover(meta)
	_m.hover(depth, meta)

func _tick(d: float, inside: bool) -> void:
	_tip.tick(d, _pointer if inside else OUT)
	if _in_model:
		_m.tick(d, float(HoverTip.TERM_SEC))

func _click(w: HoverTip.TipWindow, depth: int, meta: String) -> void:
	var valid: bool = w.terms.has(meta.trim_prefix("term:"))
	var label := _link if depth == 0 and meta == _word else w.body
	label.meta_clicked.emit(meta)
	_m.click(depth, meta, valid)

func _motion(p: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = p
	mm.global_position = p
	root.push_input(mm, true)
	_pointer = p

# 诊断辅助:在 _snap 基础上补充目标点与每个可见 TipWindow 的命中信息
func _diag(tag: String, phase: String, p: Vector2) -> Dictionary:
	var row: Dictionary = _snap(tag, phase, [])
	row["target"] = [p.x, p.y]
	# 诊断行不参与比较,最终由外部 _rec 校验模型
	row["compare"] = null
	row["first_diff"] = ""
	var wins: Array = []
	for w: HoverTip.TipWindow in _wins():
		var rect := w.global_rect()
		var local := w.get_global_transform().affine_inverse() * p
		wins.append({"depth": w.depth, "term": w.origin_term, "pinned": w.pinned,
			"position": [rect.position.x, rect.position.y], "size": [rect.size.x, rect.size.y],
			"rect_has_point": rect.has_point(p), "contains_global": w.contains_global(p),
			"cursor_local": [local.x, local.y], "pointer_hit": w.contains_global(_pointer)})
	row["hit_windows"] = wins
	var hovered: Control = root.gui_get_hovered_control()
	row["hovered_class"] = hovered.get_class() if hovered != null else ""
	return row

# 替换后的 _press:保持经由视口投递输入,并在各阶段记录诊断快照
func _press(p: Vector2, tag: String) -> void:
	_trace.append(_diag(tag, "before_motion", p))
	_motion(p)
	_trace.append(_diag(tag, "after_motion", p))
	await process_frame
	_trace.append(_diag(tag, "after_frame", p))
	for down: bool in [true, false]:
		var name: String = "down" if down else "release"
		_trace.append(_diag(tag, "before_" + name, p))
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = down
		mb.position = p
		mb.global_position = p
		root.push_input(mb, true)
		_trace.append(_diag(tag, "after_" + name, p))
	await process_frame
	_trace.append(_diag(tag, "next_frame", p))

# 重新建立一对固定窗口:隐藏、移出、移回源点、固定面板、开始模型并点击术语
func _fresh_pair(meta: String) -> bool:
	_source = "direct"
	_synthetic = false
	_in_model = true
	_tip.hide_tip()
	_motion(OUT)
	_motion(SRC)
	if not _tip.is_showing() or not _tip._panel.terms.has(meta.trim_prefix("term:")):
		return false
	_tip.pin(_tip._panel)
	_m.start()
	_click(_tip._panel, 0, meta)
	await process_frame
	var pair := _wins()
	return pair.size() == 2 and pair[0].pinned and pair[1].pinned and pair[1].origin_term == meta

func _escape() -> void:
	for down: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_ESCAPE
		k.physical_keycode = KEY_ESCAPE
		k.pressed = down
		root.push_input(k, true)

func _focus() -> String:
	var f: Control = root.gui_get_focus_owner()
	if f == null:
		return "none"
	var ws := _wins()
	for i: int in range(ws.size() - 1, -1, -1):
		var w: Control = ws[i]
		if w == f or w.is_ancestor_of(f):
			return "win%d/%s" % [i, f.get_class()]
	return "other/" + f.get_class()

func _proj() -> Array:
	var out: Array = []
	for w: Control in _wins():
		out.append({"origin": "" if out.is_empty() else String(w.get("origin_term")), "pinned": bool(w.get("pinned"))})
	return out

func _diff(a: Array, b: Array) -> String:
	for i: int in range(maxi(a.size(), b.size())):
		if i >= a.size() or i >= b.size():
			return "len %d vs %d" % [a.size(), b.size()]
		var x: Dictionary = a[i]
		var y: Dictionary = b[i]
		if String(x.get("origin", "")) != String(y.get("origin", "")) or bool(x.get("pinned", false)) != bool(y.get("pinned", false)):
			return "@%d %s vs %s" % [i, JSON.stringify(x), JSON.stringify(y)]
	return ""

func _snap(kind: String, phase: String, errs: Array) -> Dictionary:
	var ws := _wins()
	var windows: Array = []
	for w: HoverTip.TipWindow in ws:
		windows.append({"depth": w.depth, "term": w.origin_term, "pinned": w.pinned,
			"hover": w.hover_term, "timer": snappedf(w.hover_t, 0.001), "dwell": snappedf(w.dwell, 0.001)})
	var d: int = ws.size() - 1
	var top: Control = ws[d] if d >= 0 else null
	var cmp: Variant = null
	var fd: String = ""
	if _in_model and _m != null:
		var ms: Array = _m.state()
		fd = _diff(_proj(), ms)
		cmp = fd == ""
	return {
		"kind": kind, "phase": phase, "item_term": _word, "source": _source, "pointer": [_pointer.x, _pointer.y], "synthetic": _synthetic,
		"focus": _focus(), "depth": d,
		"parent_term": String(ws[d - 1].get("origin_term")) if d >= 2 else "",
		"origin_term": String(top.get("origin_term")) if d >= 1 else "",
		"pinned": bool(top.get("pinned")) if top != null else false,
		"windows": windows, "projected": _proj(), "compare": cmp, "first_diff": fd,
		"menu": _menu.count, "errors": errs.duplicate(),
	}

func _rec(kind: String, errs: Array) -> void:
	_trace.append(_snap(kind, "now", errs))
	await process_frame
	_trace.append(_snap(kind, "next", errs))
