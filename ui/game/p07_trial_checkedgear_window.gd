## P07-T32 "precheck, then swap in the same-named sword" challenge window (practice only, nothing saved outside).
## Left: the goal, the sample keys, the pieces (the three same-named swords tagged A / B / C, in place or in reserve),
## the selected piece's slots to precheck, precheck / put on / take off / process once, the three layouts, then
## undo, hints, next chapter, read back, start over, close.
## Right: the gap line, the hint, the two columns now (opening shield and direct damage with what each counts and what
## is past the cap), the three swords with why each is or is not counted, the selected piece, the fight compare (only
## after the Fight key), the receipts.
## Keyboard: every key takes focus (arrows / Tab move, Enter presses). Esc drops the selection, then closes.
## Opened by tools/p07/p07_trial_checkedgear.gd and tests.
class_name P07TrialCheckedgearWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const PC := preload("res://core/run/faith/p07_appraiser_check_pieces.gd")
const L := preload("res://ui/game/p07_appraiser_check_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")

const WTEXT := {
	"title": {"zh": "挑战 · 预查后换装", "en": "Challenge · Swap after the precheck"},
	"badge": {"zh": "仅演练 · 不存档 · 持【%s】与【%s】", "en": "Practice only · not saved · holds %s and %s"},
	"s_trial": {"zh": "挑战", "en": "Challenge"},
	"s_fresh": {"zh": "对照：未加工", "en": "Contrast: not processed"},
	"s_space": {"zh": "对照：空间类", "en": "Contrast: space"},
	"g_pieces": {"zh": "选一件（第 %d 章 · 本章预查剩 %d 次）", "en": "Pick a piece (chapter %d · %d prechecks left)"},
	"g_slots": {"zh": "%s：要预查的槽", "en": "%s: slots to precheck"},
	"g_layout": {"zh": "装备区布局", "en": "Equipment area layout"},
	"g_cols": {"zh": "两栏现在", "en": "The two columns now"},
	"g_swords": {"zh": "三把同名剑", "en": "The three same-named swords"},
	"g_sel": {"zh": "选中的这件", "en": "The selected piece"},
	"g_fight": {"zh": "开打对照：带牌 / 同布局无牌", "en": "Fight: with the cards / same board, no card"},
	"g_receipts": {"zh": "回执", "en": "Receipts"},
	"tag": {"zh": " %s", "en": " %s"},
	"on": {"zh": "（在位）", "en": " (on)"},
	"off": {"zh": "（候补）", "en": " (reserve)"},
	"cant": {"zh": "%s：%s", "en": "%s: %s"},
	"slot": {"zh": "第 %d 槽 · %s%s", "en": "Slot %d · %s%s"},
	"seen": {"zh": " · 已查", "en": " · checked"},
	"k_check": {"zh": "预查所选槽", "en": "Precheck the chosen slots"},
	"k_equip": {"zh": "穿上", "en": "Put on"},
	"k_unequip": {"zh": "卸下", "en": "Take off"},
	"k_process": {"zh": "加工一次", "en": "Process once"},
	"k_fight": {"zh": "开打对照", "en": "Fight compare"},
	"k_undo": {"zh": "撤销一步", "en": "Undo a step"},
	"k_hint1": {"zh": "提示一", "en": "Hint 1"},
	"k_hint2": {"zh": "提示二", "en": "Hint 2"},
	"k_next": {"zh": "下一章", "en": "Next chapter"},
	"k_read": {"zh": "存档并读回", "en": "Save and read back"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_close": {"zh": "关闭", "en": "Close"},
	"shield": {"zh": "开场盾 %d", "en": "Opening shield %d"},
	"pct": {"zh": "武器直伤 +%d%%", "en": "Weapon direct damage +%d%%"},
	"counted": {"zh": "%s计入：%s", "en": "%s counts: %s"},
	"past": {"zh": "%s超过四件：%s", "en": "%s past four: %s"},
	"sword": {"zh": "%s%s · 预查槽 %s · 加工 %d 次 · 开场盾：%s · 直伤：%s", "en": "%s%s · checked slots %s · processed %d · shield: %s · damage: %s"},
	"yes": {"zh": "计入", "en": "counted"},
	"none": {"zh": "无", "en": "none"},
	"sel_rolls": {"zh": "词条：%s", "en": "Affixes: %s"},
	"sel_why": {"zh": "开场盾：%s · 直伤：%s", "en": "Shield: %s · damage: %s"},
	"fight": {"zh": "开场授予 %d，实际吸收 %s；直伤 +%d%%；武器直接伤害 带牌 %s / 无牌 %s", "en": "Shield given %d, absorbed %s; damage +%d%%; weapon direct damage with cards %s / no card %s"},
	"rc": {"zh": "%s：开场盾 %d → %d，直伤 +%d%% → +%d%%", "en": "%s: shield %d → %d, damage +%d%% → +%d%%"},
	"a_check": {"zh": "预查 %s", "en": "Precheck %s"},
	"a_equip": {"zh": "穿上 %s", "en": "Put on %s"},
	"a_unequip": {"zh": "卸下 %s", "en": "Take off %s"},
	"a_process": {"zh": "加工 %s", "en": "Process %s"},
	"a_layout": {"zh": "布局：%s", "en": "Layout: %s"},
	"a_next_chapter": {"zh": "下一章", "en": "Next chapter"},
	"read_ok": {"zh": "已读回：两栏与预查记录不变", "en": "Read back: both columns and the prechecks unchanged"},
	"next_ok": {"zh": "到了第 %d 章；本章预查重新计数", "en": "Chapter %d; prechecks counted afresh"},
	"why_pick_slot": {"zh": "先选要预查的槽", "en": "Choose a slot first"},
	"lay_edge": {"zh": "都贴外圈", "en": "All on the rim"},
	"lay_inner": {"zh": "B 挪进内层", "en": "B moved in"},
	"lay_crowded": {"zh": "短剑挤进鸢盾的包", "en": "Shortsword in the shield's bag"},
}

var st: Dictionary = {}
var sample := T.S_TRIAL
var hint_level := 0
var message := ""
var sel_uid := 0
var sel_slots: Array[int] = []
var show_fight := false
var piece_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var layout_keys: Dictionary = {}
var act_keys: Dictionary = {}
var sample_keys: Dictionary = {}
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _badge: Label = null
var _closed := false


static func tx(key: String) -> String:
	if WTEXT.has(key):
		return UiText.pick(WTEXT[key], key)
	return T.text(key, UiText.lang)


static func why_text(why: String) -> String:
	if WTEXT.has("why_" + why):
		return tx("why_" + why)
	var t := L.why_text(why)
	if t != why:
		return t
	return T.text(why, UiText.lang)


static func open(host: Node, at: String = T.S_TRIAL, state: Dictionary = {}) -> P07TrialCheckedgearWindow:
	if host == null:
		return null
	var w := P07TrialCheckedgearWindow.new()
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
	_badge.text = tx("badge") % [_bare(L.card_name(T.CARDS[0])), _bare(L.card_name(T.CARDS[1]))]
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
	st = T.fresh(at) if state.is_empty() else state.duplicate(true)
	sample = String(st["sample"])
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


static func _bare(s: String) -> String:
	return s.trim_prefix("【").trim_suffix("】")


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
		show_fight = false
		var p := T.practice_of(st)
		if sel_uid != 0 and p.piece(sel_uid).is_empty():
			sel_uid = 0
		sel_slots = sel_slots.filter(func(i: int) -> bool: return not _seen(sel_uid).has(i))
	_refresh()
	return bool(r["ok"])


func pick_sample(s: String) -> void:
	if _closed or s == sample:
		return
	sample = s
	hint_level = 0
	sel_uid = 0
	sel_slots.clear()
	_take(T.switch(st, s))


func select(uid: int) -> void:
	if _closed:
		return
	sel_uid = 0 if uid == sel_uid else uid
	sel_slots.clear()
	message = ""
	_refresh()


func toggle_slot(slot: int) -> void:
	if _closed or sel_uid == 0:
		return
	if sel_slots.has(slot):
		sel_slots.erase(slot)
	else:
		sel_slots.append(slot)
		sel_slots.sort()
	_refresh()


func check_selected() -> void:
	if _closed or sel_uid == 0:
		return
	if sel_slots.is_empty():
		message = tx("why_pick_slot")
		_refresh()
		return
	_take(T.check(st, sel_uid, sel_slots))


func equip_selected() -> void:
	if not _closed and sel_uid != 0:
		_take(T.equip(st, sel_uid))


func unequip_selected() -> void:
	if not _closed and sel_uid != 0:
		_take(T.unequip(st, sel_uid))


func process_selected() -> void:
	if not _closed and sel_uid != 0:
		_take(T.process(st, sel_uid))


func set_layout(lay: String) -> void:
	if not _closed:
		_take(T.layout(st, lay))


func fight() -> void:
	if _closed:
		return
	show_fight = true
	message = ""
	_refresh()


func undo() -> void:
	if not _closed:
		_take(T.undo(st))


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
	var before := T.plan(st)
	if _take(T.read_back(st)) and before == T.plan(st):
		message = tx("read_ok")
		_refresh()


func restart() -> void:
	if _closed:
		return
	hint_level = 0
	sel_uid = 0
	sel_slots.clear()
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
		if sel_uid != 0:
			select(sel_uid)
		else:
			close_window()
#endregion


#region texts
func _seen(uid: int) -> Array[int]:
	return R.seen_slots(T.practice_of(st).record, uid) if uid != 0 else [] as Array[int]


func _tag_of(uid: int) -> String:
	for sw in T.swords(st):
		if int(sw["uid"]) == uid:
			return String(sw["tag"])
	return ""


func name_of(uid: int) -> String:
	var piece := T.practice_of(st).piece(uid)
	if piece.is_empty():
		return str(uid)
	var tag := _tag_of(uid)
	return L.item_name(String(piece["id"])) + (tx("tag") % tag if tag != "" else "")


func _names(uids: Array) -> String:
	var parts: PackedStringArray = []
	for u in uids:
		parts.append(name_of(int(u)))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


func _why(w: String) -> String:
	return tx("yes") if w == "" else T.text(w, UiText.lang)


func status_line() -> String:
	return T.gap_text(st, UiText.lang)


func column_lines() -> Array[String]:
	var pl := T.plan(st)
	var out: Array[String] = [tx("shield") % int(pl["shield"]), tx("pct") % int(pl["pct"])]
	for pair in [["p1", T.CARDS[0]], ["p3", T.CARDS[1]]]:
		var c: Dictionary = pl[pair[0]]
		out.append(tx("counted") % [L.card_name(String(pair[1])), _names(c["rows"])])
		if not (c["over"] as Array).is_empty():
			out.append(tx("past") % [L.card_name(String(pair[1])), _names(c["over"])])
	return out


func sword_lines() -> Array[String]:
	var out: Array[String] = []
	for sw in T.swords(st):
		var slots: PackedStringArray = []
		for i in sw["checked"]:
			slots.append(str(int(i) + 1))
		out.append(tx("sword") % [name_of(int(sw["uid"])), tx("on") if bool(sw["on"]) else tx("off"),
			"/".join(slots) if not slots.is_empty() else tx("none"), int(sw["proc"]), _why(String(sw["p1"])), _why(String(sw["p3"]))])
	return out


func sel_lines() -> Array[String]:
	var out: Array[String] = []
	if sel_uid == 0:
		return out
	var piece := T.practice_of(st).piece(sel_uid)
	var w := T.why_not(st, sel_uid)
	out.append(name_of(sel_uid))
	out.append(tx("sel_rolls") % L.rolls_text(piece["rolls"]))
	out.append(tx("sel_why") % [_why(String(w["p1"])), _why(String(w["p3"]))])
	return out


func fight_lines() -> Array[String]:
	var out: Array[String] = []
	if not show_fight:
		return out
	var f := T.fight_compare(st)
	out.append(tx("fight") % [int(f["granted"]), L.n(int(f["absorbed"])), int(f["pct"]), L.n(int(f["dealt_with"])), L.n(int(f["dealt_plain"]))])
	return out


func act_text(a: Array) -> String:
	var kind := String(a[0])
	match kind:
		"check", "equip", "unequip", "process":
			return tx("a_" + kind) % name_of(int(a[1]))
		"layout":
			return tx("a_layout") % tx("lay_" + String(a[1]))
	return tx("a_" + kind)


func receipt_lines() -> Array[String]:
	var out: Array[String] = []
	for rc in st["receipts"]:
		out.append(tx("rc") % [act_text(rc["act"]), int(rc["before"]["shield"]), int(rc["after"]["shield"]),
			int(rc["before"]["pct"]), int(rc["after"]["pct"])])
	return out


func list_text() -> String:
	return L._text_of(_list)


func report_text() -> String:
	return L._text_of(_right)


## Every key shown now, by group letter and key
func keys() -> Dictionary:
	var res := {}
	for pair in [["s", sample_keys], ["p", piece_keys], ["l", slot_keys], ["y", layout_keys], ["a", act_keys]]:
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
	for d in [sample_keys, piece_keys, slot_keys, layout_keys]:
		d.clear()
	for k in act_keys.keys():
		if k != "restart" and k != "close":
			act_keys.erase(k)
	_line_in(_list, tx("goal") if T.has_goal(sample) else T.gap_text(st, UiText.lang), 17, GOLD)
	var sf := _flow(_list, "Samples")
	for s in T.ORDER:
		var ss: String = s
		sample_keys[s] = _key(sf, tx("s_" + s), s == sample, func(): pick_sample(ss))
	var p := T.practice_of(st)
	_line_in(_list, tx("g_pieces") % [p.chapter(), p.left()], 15, GOLD)
	var pf := _flow(_list, "Pieces")
	for row in p.piece_rows():
		var uid := int(row["uid"])
		var nm := name_of(uid) + (tx("on") if bool(row["on"]) else tx("off"))
		if String(row["why"]) != "":
			_line_in(_list, tx("cant") % [nm, why_text(String(row["why"]))], 13, DIM)
			continue
		piece_keys[uid] = _key(pf, nm, uid == sel_uid, func(): select(uid))
	if sel_uid != 0:
		var piece := p.piece(sel_uid)
		var seen := _seen(sel_uid)
		_line_in(_list, tx("g_slots") % name_of(sel_uid), 15, GOLD)
		var lf := _flow(_list, "Slots")
		for i in R.legal_slots(piece):
			var si := int(i)
			slot_keys[si] = _key(lf, tx("slot") % [si + 1, L.roll_text(piece["rolls"][si]), tx("seen") if seen.has(si) else ""],
				sel_slots.has(si), func(): toggle_slot(si))
		var vf := _flow(_list, "Acts")
		act_keys["check"] = _key(vf, tx("k_check"), false, check_selected)
		if bool(piece["on"]):
			act_keys["unequip"] = _key(vf, tx("k_unequip"), false, unequip_selected)
		else:
			act_keys["equip"] = _key(vf, tx("k_equip"), false, equip_selected)
		act_keys["process"] = _key(vf, tx("k_process"), false, process_selected)
	_line_in(_list, tx("g_layout"), 15, GOLD)
	var yf := _flow(_list, "Layouts")
	for lay in PC.LAYOUT_KEYS:
		var ll: String = lay
		layout_keys[lay] = _key(yf, tx("lay_" + lay), lay == p.layout(), func(): set_layout(ll))
	var kf := _flow(_list, "Keys")
	act_keys["fight"] = _key(kf, tx("k_fight"), show_fight, fight)
	act_keys["undo"] = _key(kf, tx("k_undo"), false, undo)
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
	_section(tx("g_cols"), column_lines())
	_section(tx("g_swords"), sword_lines())
	_section(tx("g_sel"), sel_lines(), GOLD)
	_section(tx("g_fight"), fight_lines(), GOLD)
	_section(tx("g_receipts"), receipt_lines(), DIM)


func _refresh() -> void:
	if _list == null:
		return
	var focused := ""
	var ks := keys()
	for k in ks:
		if (ks[k] as Control).has_focus():
			focused = String(k)
	_refresh_list()
	_refresh_right()
	ks = keys()
	if is_inside_tree() and focused != "" and ks.has(focused):
		(ks[focused] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
#endregion
