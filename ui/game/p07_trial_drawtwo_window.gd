## P07-T30 "one appraisal shows two, and the original stays" challenge window (practice only, nothing saved outside).
## Left: the goal, the sample keys, the pieces (same-named ones tagged A / B / C; the ones that cannot take the
## appraisal are listed with why), the selected piece's slots, reveal two / back; after the reveal the three choices
## Keep original / Take first / Take second; then hints, next chapter, read back, start over, close.
## Right: the gap line, the hint, the preview (original, legal count, why not, left this trip, the first-draw and the
## among-two chances apart), the two shown with what each choice would change, the piece before and now with its
## processing history, the receipts.
## Keyboard: every key takes focus (arrows / Tab move, Enter presses). Esc backs out of a preview; after the reveal it
## chooses nothing. Opened by tools/p07/p07_trial_drawtwo.gd and tests.
class_name P07TrialDrawtwoWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const L := preload("res://ui/game/p07_appraiser_check_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")

const WTEXT := {
	"title": {"zh": "挑战 · 一次鉴定看两条", "en": "Challenge · Two in one appraisal"},
	"badge": {"zh": "仅演练 · 不存档 · 只持【并看两条】", "en": "Practice only · not saved · holds Two Side by Side only"},
	"s_trial": {"zh": "挑战", "en": "Challenge"},
	"s_no_card": {"zh": "对照：未持牌", "en": "Contrast: no card"},
	"g_pieces": {"zh": "选一件（第 %d 章 · 本趟鉴定剩 %d 次）", "en": "Pick a piece (chapter %d · %d appraisal left this trip)"},
	"g_slots": {"zh": "%s 的槽", "en": "Slots of %s"},
	"g_choose": {"zh": "两条已揭晓：选一项", "en": "Two revealed: choose one"},
	"g_preview": {"zh": "预览（不抽、不扣）", "en": "Preview (nothing drawn or spent)"},
	"g_shown": {"zh": "揭晓的两条", "en": "The two revealed"},
	"g_piece": {"zh": "这一件：开局 / 现在", "en": "This piece: at the start / now"},
	"g_receipts": {"zh": "回执", "en": "Receipts"},
	"piece": {"zh": "%s%s", "en": "%s%s"},
	"tag": {"zh": " %s", "en": " %s"},
	"cant": {"zh": "%s：%s", "en": "%s: %s"},
	"slot": {"zh": "第 %d 槽 · %s", "en": "Slot %d · %s"},
	"k_reveal": {"zh": "揭晓两条（用掉本趟鉴定）", "en": "Reveal two (spends the trip's appraisal)"},
	"k_back": {"zh": "返回", "en": "Back"},
	"k_hint1": {"zh": "提示一", "en": "Hint 1"},
	"k_hint2": {"zh": "提示二", "en": "Hint 2"},
	"k_next": {"zh": "下一章", "en": "Next chapter"},
	"k_read": {"zh": "存档并读回", "en": "Save and read back"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_close": {"zh": "关闭", "en": "Close"},
	"orig": {"zh": "原条：%s", "en": "Original: %s"},
	"legal": {"zh": "合法备选 %d 条", "en": "%d legal options"},
	"left": {"zh": "本趟鉴定剩 %d 次", "en": "%d appraisal left this trip"},
	"row": {"zh": "%s：首抽 %s · 入选两条 %s", "en": "%s: first draw %s · among the two %s"},
	"pick_line": {"zh": "%s：%s → %s", "en": "%s: %s → %s"},
	"before": {"zh": "开局：%s · 加工 %d 次 · 记录 %s", "en": "Start: %s · processed %d · history %s"},
	"now": {"zh": "现在：%s · 加工 %d 次 · 记录 %s", "en": "Now: %s · processed %d · history %s"},
	"rc_reveal": {"zh": "揭晓：%s 第 %d 槽，原条 %s，合法 %s，揭晓 %s，次数 %d → %d", "en": "Reveal: %s slot %d, original %s, legal %s, shown %s, uses %d → %d"},
	"rc_choose": {"zh": "选择：%s，%s → %s，其他件%s", "en": "Choice: %s, %s → %s, other pieces %s"},
	"same": {"zh": "未变", "en": "unchanged"},
	"changed": {"zh": "有变", "en": "changed"},
	"read_ok": {"zh": "已读回：同一件，两条顺序不变，不能再抽", "en": "Read back: same piece, same two in order, no new draw"},
	"no_pending": {"zh": "两条已揭晓，返回不会替你选", "en": "Two are shown; Back chooses nothing for you"},
	"next_ok": {"zh": "到了第 %d 章；本趟鉴定不返还", "en": "Chapter %d; the appraisal is not given back"},
	"why_last_chapter": {"zh": "已经是最后一章", "en": "This is the last chapter"},
}

var st: Dictionary = {}
var sample := T.S_TRIAL
var hint_level := 0
var message := ""
var piece_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var choice_keys: Dictionary = {}
var act_keys: Dictionary = {}
var sample_keys: Dictionary = {}
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _badge: Label = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null


static func tx(key: String) -> String:
	if WTEXT.has(key):
		return UiText.pick(WTEXT[key], key)
	return T.text(key, UiText.lang)


static func why_text(why: String) -> String:
	var t := L.why_text(why)
	if t != why:
		return t
	if WTEXT.has("why_" + why):
		return tx("why_" + why)
	return T.text(why, UiText.lang)


static func open(host: Node, at: String = T.S_TRIAL, state: Dictionary = {}) -> P07TrialDrawtwoWindow:
	if host == null:
		return null
	var w := P07TrialDrawtwoWindow.new()
	host.add_child(w)
	w.start(at, state)
	return w


func start(at: String, state: Dictionary = {}) -> void:
	title = tx("title")
	transient = true
	exclusive = true
	unresizable = true
	content_scale_size = DESIGN
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var stone := PanelContainer.new()
	UiTheme.stone(stone, UiTheme.ART_STONE_SLATE, 0)
	add_child(stone)
	stone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := Control.new()
	stone.add_child(bg)
	_badge = Label.new()
	_badge.position = Vector2(26, 12)
	_badge.size = Vector2(1128, 36)
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	var controls := UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	act_keys["restart"] = UiTheme.make_stone_button(tx("k_restart"), restart)
	act_keys["close"] = UiTheme.make_stone_button(tx("k_close"), close_window)
	controls.add_child(act_keys["restart"])
	controls.add_child(act_keys["close"])
	close_requested.connect(close_window)
	if state.is_empty():
		st = T.fresh(at)
	else:
		st = state.duplicate(true)
	sample = String(st["sample"])
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region acts
func _take(r: Dictionary) -> bool:
	message = "" if bool(r["ok"]) else why_text(String(r["why"]))
	if bool(r["ok"]):
		st = r["state"]
	_refresh()
	return bool(r["ok"])


func pick_sample(s: String) -> void:
	if _closed or s == sample:
		return
	sample = s
	hint_level = 0
	_take(T.switch(st, s))


func select(uid: int) -> void:
	if _closed:
		return
	var slots := _slots_of(uid)
	_take(T.select(st, uid, slots[0] if not slots.is_empty() else 0))


func pick_slot(slot: int) -> void:
	if _closed or (st["sel"] as Dictionary).is_empty():
		return
	_take(T.select(st, int(st["sel"]["uid"]), slot))


func reveal() -> void:
	if _closed:
		return
	_take(T.reveal(st))


func choose(k: int) -> void:
	if _closed:
		return
	_take(T.choose(st, k))


## Back: frees a preview; after the reveal it chooses nothing
func back() -> void:
	if _closed:
		return
	if T.phase(st) == T.X_SHOWN:
		message = tx("no_pending")
		_refresh()
		return
	_take(T.back(st))


func show_hint(level: int) -> void:
	if _closed:
		return
	hint_level = maxi(hint_level, clampi(level, 0, T.HINT_MAX))
	message = ""
	_refresh()


func next_chapter() -> void:
	if _closed:
		return
	if _take(T.next_chapter(st)):
		message = tx("next_ok") % T.practice_of(st).chapter()
		_refresh()


func read_back() -> void:
	if _closed:
		return
	var before: Array = A.shown(T.practice_of(st).record)
	var r := T.read_back(st)
	if _take(r) and before == A.shown(T.practice_of(st).record):
		message = tx("read_ok") if not before.is_empty() else ""
		_refresh()


func restart() -> void:
	if _closed:
		return
	hint_level = 0
	_take(T.reset(st))


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed


func _input(event: InputEvent) -> void:
	if _closed or not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if (st["sel"] as Dictionary).is_empty() and T.phase(st) != T.X_SHOWN:
			close_window()
		else:
			back()
#endregion


#region texts
func _slots_of(uid: int) -> Array:
	for row in T.pieces(st, UiText.lang):
		if int(row["uid"]) == uid:
			return row["slots"]
	return []


static func _ids_text(ids: Array) -> String:
	var parts: PackedStringArray = []
	for id in ids:
		parts.append(L.aff_name(String(id)))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else L.tx("none")


func status_line() -> String:
	return T.gap_text(st, UiText.lang)


func preview_lines() -> Array[String]:
	var pv := T.preview(st)
	var out: Array[String] = []
	if pv.is_empty():
		return out
	out.append(tx("orig") % L.aff_name(String(pv["orig"])))
	out.append(tx("legal") % int(pv["legal"]))
	out.append(tx("left") % int(pv["left"]))
	if String(pv["why"]) != "":
		out.append(why_text(String(pv["why"])))
	for row in pv["rows"]:
		out.append(tx("row") % [L.aff_name(String(row["id"])), L.pc(float(row["p"])), L.pc(float(row["two"]))])
	return out


func shown_lines() -> Array[String]:
	var out: Array[String] = []
	for c in T.compare(st):
		var k := int(c["k"])
		var key := "keep" if k == T.KEEP else "take%d" % k
		out.append(tx("pick_line") % [tx(key), L.aff_name(String(T.compare(st)[0]["id"])), L.aff_name(String(c["id"]))])
	return out


func piece_lines() -> Array[String]:
	var out: Array[String] = []
	var uid := 0
	var rv := T.last(st, "reveal")
	if not (st["sel"] as Dictionary).is_empty():
		uid = int(st["sel"]["uid"])
	elif not rv.is_empty():
		uid = int(rv["uid"])
	if uid == 0:
		return out
	var b: Dictionary = st["start"][str(uid)]
	var n := A.identity(T.practice_of(st).piece(uid))
	out.append(tx("before") % [L.rolls_text(b["rolls"]), int(b["proc"]), L.hist_text(b["hist"])])
	out.append(tx("now") % [L.rolls_text(n["rolls"]), int(n["proc"]), L.hist_text(n["hist"])])
	return out


func receipt_lines() -> Array[String]:
	var out: Array[String] = []
	for rc in st["receipts"]:
		if String(rc["kind"]) == "reveal":
			out.append(tx("rc_reveal") % [_name_of(int(rc["uid"])), int(rc["slot"]) + 1, L.aff_name(String(rc["orig"])),
				_ids_text(rc["legal"]), _ids_text(rc["shown"]), 0 if not bool(rc["used"][0]) else 1, 1 if bool(rc["used"][1]) else 0])
		else:
			var k := int(rc["k"])
			out.append(tx("rc_choose") % [tx("keep" if k == T.KEEP else "take%d" % k), L.rolls_text(rc["before"]["rolls"]),
				L.rolls_text(rc["after"]["rolls"]), tx("same") if bool(rc["others_same"]) else tx("changed")])
	return out


func _name_of(uid: int) -> String:
	for row in T.pieces(st, UiText.lang):
		if int(row["uid"]) == uid:
			return tx("piece") % [String(row["name"]), tx("tag") % String(row["tag"]) if String(row["tag"]) != "" else ""]
	return str(uid)


func list_text() -> String:
	return L._text_of(_list)


func report_text() -> String:
	return L._text_of(_right)


## Every key shown now, by group letter and key
func keys() -> Dictionary:
	var res := {}
	for pair in [["s", sample_keys], ["p", piece_keys], ["l", slot_keys], ["c", choice_keys], ["a", act_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res
#endregion


#region drawing
func _line_in(box: Node, text: String, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = text
	box.add_child(label)
	return label


func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _flow(box: Node, nm: String) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = nm
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(flow)
	return flow


func _key(flow: Node, text: String, on: bool, cb: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	b.focus_mode = Control.FOCUS_ALL
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	for d in [sample_keys, piece_keys, slot_keys, choice_keys]:
		d.clear()
	for k in act_keys.keys():
		if k != "restart" and k != "close":
			act_keys.erase(k)
	_line_in(_list, tx("goal") if T.has_goal(sample) else tx("no_goal"), 17, GOLD)
	var sf := _flow(_list, "Samples")
	for s in T.ORDER:
		var ss: String = s
		sample_keys[s] = _key(sf, tx("s_" + s), s == sample, func(): pick_sample(ss))
	var p := T.practice_of(st)
	var shown := T.phase(st) == T.X_SHOWN
	if shown:
		_line_in(_list, tx("g_choose"), 15, GOLD)
		var cf := _flow(_list, "Choices")
		_reveal_at = cf
		var cmp := T.compare(st)
		for c in cmp:
			var k := int(c["k"])
			var key := "keep" if k == T.KEEP else "take%d" % k
			choice_keys[k] = _key(cf, "%s · %s" % [tx(key), L.aff_name(String(c["id"]))], false, func(): choose(k))
	else:
		_line_in(_list, tx("g_pieces") % [p.chapter(), 0 if A.used(p.record) else 1], 15, GOLD)
		var pf := _flow(_list, "Pieces")
		var sel: Dictionary = st["sel"]
		for row in T.pieces(st, UiText.lang):
			var uid := int(row["uid"])
			var nm := tx("piece") % [String(row["name"]), tx("tag") % String(row["tag"]) if String(row["tag"]) != "" else ""]
			if String(row["why"]) != "":
				_line_in(_list, tx("cant") % [nm, why_text(String(row["why"]))], 13, DIM)
				continue
			piece_keys[uid] = _key(pf, nm, not sel.is_empty() and int(sel["uid"]) == uid, func(): select(uid))
		if not sel.is_empty():
			var uid := int(sel["uid"])
			var piece := p.piece(uid)
			_line_in(_list, tx("g_slots") % _name_of(uid), 15, GOLD)
			var lf := _flow(_list, "Slots")
			for i in _slots_of(uid):
				var si := int(i)
				slot_keys[si] = _key(lf, tx("slot") % [si + 1, L.roll_text(piece["rolls"][si])], si == int(sel["slot"]), func(): pick_slot(si))
			var vf := _flow(_list, "Reveal")
			_reveal_at = vf
			act_keys["reveal"] = _key(vf, tx("k_reveal"), false, reveal)
			act_keys["back"] = _key(vf, tx("k_back"), false, back)
	var kf := _flow(_list, "Keys")
	if shown:
		act_keys["back"] = _key(kf, tx("k_back"), false, back)
	act_keys["hint1"] = _key(kf, tx("k_hint1"), hint_level >= 1, func(): show_hint(1))
	act_keys["hint2"] = _key(kf, tx("k_hint2"), hint_level >= 2, func(): show_hint(2))
	act_keys["next"] = _key(kf, tx("k_next"), false, next_chapter)
	act_keys["read"] = _key(kf, tx("k_read"), false, read_back)


func _section(head: String, rows: Array, ink: Color = INK) -> void:
	if rows.is_empty():
		return
	_line_in(_right, head, 17, GOLD)
	for s in rows:
		_line_in(_right, String(s), 14, ink)


func _refresh_right() -> void:
	_clear(_right)
	_line_in(_right, status_line(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	for lv in range(1, hint_level + 1):
		var h := T.hint(st, lv, UiText.lang)
		if h != "":
			_line_in(_right, h, 15, GOLD)
	if T.phase(st) != T.X_SHOWN:
		_section(tx("g_preview"), preview_lines(), GOLD)
	_section(tx("g_shown"), shown_lines(), GOLD)
	_section(tx("g_piece"), piece_lines())
	_section(tx("g_receipts"), receipt_lines(), DIM)


func _refresh() -> void:
	if _list == null:
		return
	var focused := ""
	var ks := keys()
	for k in ks:
		if (ks[k] as Control).has_focus():
			focused = String(k)
	_reveal_at = null
	_refresh_list()
	_refresh_right()
	ks = keys()
	if is_inside_tree():
		if focused != "" and ks.has(focused):
			(ks[focused] as Control).grab_focus()
		elif not choice_keys.is_empty():
			(choice_keys[T.KEEP] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if _reveal_at != null and is_instance_valid(_reveal_at):
		(_list.get_parent() as ScrollContainer).ensure_control_visible(_reveal_at)
#endregion
