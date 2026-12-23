## P07-T24 challenge window "keep the commission goods, open at 45%" on [P07TrialLoadHide]. Left: the starts, [Try it]
## and the goal, what Andreus holds, the 4x3 sample bag as cell keys (press a cell of A, B or the last piece to unload
## it, press its empty cell to keep it again; the fixed piece stays), the light piece swap, and every piece with its
## cells, weight and identity. Right: a refusal on top, the verdict (only after the confirm), the load as it was and
## as chosen side by side (weight, empty cells, the rounded load term, Hide, 1 + 4 layers, first round, what is
## carried), after the confirm the first incoming hit replayed with sample 44 or 45 and the same event again, the hints.
## Keys: [Confirm fight], [Choose again], [Retry], [Hint], [Back]; the pad's back closes the window. Nothing is saved
## outside the window; no real bag, commission, fight or item is touched.
class_name P07TrialLoadHideWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 540, 586)
const REPORT_RECT := Rect2(586, 60, 572, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const ROLLS: Array[int] = [44, 45]

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 留住委托货（演练）", "en": "Andreus · keep the goods (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 委托货和背包是样本", "en": "Practice only, no real run · no score, reward or discovery · the goods and the bag are samples"},
	"g_sample": {"zh": "题目", "en": "Starts"},
	"s_base": {"zh": "原题", "en": "The trial"},
	"s_swapped": {"zh": "A、B 换位置", "en": "A and B swapped"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"holds": {"zh": "持躲藏、轻步 ×4，不假退 · 负重上限 48", "en": "Hide, Light Step x4, no feint · capacity 48"},
	"g_bag": {"zh": "样本背包 4×3（点格卸下或带回）", "en": "Sample bag 4x3 (press a cell to unload or keep)"},
	"cell_empty": {"zh": "空", "en": "empty"},
	"cell_off": {"zh": "%s（卸）", "en": "%s off"},
	"c_fixed": {"zh": "固定", "en": "Fixed"},
	"c_A": {"zh": "A", "en": "A"},
	"c_B": {"zh": "B", "en": "B"},
	"c_last": {"zh": "普通", "en": "Piece"},
	"c_light": {"zh": "轻件", "en": "Light"},
	"k_light": {"zh": "换成轻件（重 1）", "en": "Swap for the light piece (1)"},
	"k_heavy": {"zh": "换回普通件（重 2）", "en": "Swap back (2)"},
	"g_items": {"zh": "物品（占格 · 重量 · 身份）", "en": "Pieces (cells · weight · identity)"},
	"item": {"zh": "%s · %s · 重 %d · %s%s", "en": "%s · %s · weight %d · %s%s"},
	"id_A": {"zh": "委托货（本题要留的这一件）", "en": "commission goods (this one)"},
	"id_B": {"zh": "同名货，不是委托货", "en": "same name, not the commission"},
	"id_fixed": {"zh": "固定，不能卸", "en": "fixed"},
	"id_last": {"zh": "可换轻件或卸下", "en": "light swap or unload"},
	"x_off": {"zh": " · 已卸下", "en": " · unloaded"},
	"n_A": {"zh": "货物 A", "en": "Goods A"},
	"n_B": {"zh": "货物 B", "en": "Goods B"},
	"k_confirm": {"zh": "确认开战", "en": "Confirm fight"},
	"k_back_out": {"zh": "退出重选", "en": "Choose again"},
	"k_reset": {"zh": "重试", "en": "Retry"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"n_refused": {"zh": "不能这样做：%s", "en": "Not possible: %s"},
	"why_locked": {"zh": "已经开战，装载不能再改；要改先退出重选", "en": "The fight is on; choose again to change the load"},
	"why_fixed": {"zh": "固定装备不能卸下", "en": "The fixed gear stays"},
	"why_held": {"zh": "最后一件已卸下，没有可换的", "en": "The last piece is unloaded: nothing to swap"},
	"why_not_locked": {"zh": "还没开战", "en": "The fight is not on"},
	"g_cmp": {"zh": "原样 → 所选", "en": "As it was → chosen"},
	"r_weight": {"zh": "实重 %d → %d（上限 48）", "en": "Weight %d → %d (capacity 48)"},
	"r_cells": {"zh": "空格 %d → %d（躲藏加 %d → %d）", "en": "Empty cells %d → %d (Hide +%d → +%d)"},
	"r_load": {"zh": "剩余负重 %d/48 → %d/48（向下取整加 %d → %d）", "en": "Load left %d/48 → %d/48 (rounded down +%d → +%d)"},
	"r_hide": {"zh": "躲藏常驻 %d%% → %d%%", "en": "Hide %d%% → %d%%"},
	"r_layers": {"zh": "闪避层数 1 ＋ 轻步 4 = %d 层（%d%%）", "en": "Dodge layers 1 + Light Step 4 = %d (%d%%)"},
	"r_pct": {"zh": "首轮合计 %d%% → %d%%", "en": "First round %d%% → %d%%"},
	"r_carry": {"zh": "带着：%s", "en": "Carried: %s"},
	"preview": {"zh": "预览（确认开战才判定）", "en": "Preview (judged only at the confirm)"},
	"locked": {"zh": "已开战：装载锁定", "en": "Fight confirmed: the load is locked"},
	"g_fight": {"zh": "入战后第一次来袭（损失 6，固定取样）", "en": "First incoming hit (loss 6, fixed sample)"},
	"k_roll": {"zh": "取样 %d", "en": "Sample %d"},
	"k_again": {"zh": "同一事件再来一次", "en": "Same event again"},
	"hit_dodged": {"zh": "取样 %d < %d%%：闪过，%d 层 → %d 层，下次 %d%%", "en": "Sample %d < %d%%: dodged, %d → %d layers, next %d%%"},
	"hit_landed": {"zh": "取样 %d ≥ %d%%：没闪过，实损 %d，仍 %d 层，下次 %d%%", "en": "Sample %d ≥ %d%%: hit, loss %d, still %d layers, next %d%%"},
	"hit_replay": {"zh": "同一事件已经算过：层数不再减", "en": "This event was counted already: no more layers lost"},
	"hit_apart": {"zh": "首轮是否达标只看开战时的概率，和这一下闪没闪过无关", "en": "The first-round goal is the chance at the confirm, not whether this hit was dodged"},
	"h_n": {"zh": "提示 %d/%d：", "en": "Hint %d/%d: "},
}

var state: Dictionary = {}
var goal_open := false
var refused := ""
var hint_level := 0
## The first-hit replay shown: {} none, else first_hit's res plus "state" (the fight after it)
var hit: Dictionary = {}
var sample_keys: Dictionary = {}
## Keys by name: "cell:x,y", "light", "try", "roll:44", "roll:45", "again"
var keys: Dictionary = {}
var confirm_key: Button = null
var back_out_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _keep_left := 0
var _hint_tail: Label = null
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func open(host: Node, at: String = P07TrialLoadHide.S_BASE) -> P07TrialLoadHideWindow:
	if host == null:
		return null
	var w := P07TrialLoadHideWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(at)
	return w


func start(at: String) -> void:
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
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 17, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	confirm_key = UiTheme.make_stone_button(tx("k_confirm"), confirm)
	back_out_key = UiTheme.make_stone_button(tx("k_back_out"), back_out)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [confirm_key, back_out_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = P07TrialLoadHide.fresh(at)
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	var first := find_key("cell:0,1")
	if first != null:
		first.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var row := UiTheme.hbox(0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var gap := Control.new()
	gap.custom_minimum_size.x = PAD     # keeps the last character of a line clear of the scroll bar
	row.add_child(gap)
	return box


static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


func sample() -> String:
	return String(state["sample"])


func locked() -> bool:
	return not (state["locked"] as Dictionary).is_empty()


#region actions
func _changed() -> void:
	refused = ""
	hint_level = 0
	hit = {}
	_refresh()


func _take(r: Dictionary) -> bool:
	if bool(r["ok"]):
		state = r["state"]
		refused = ""
	else:
		refused = why_text(String(r["why"]))
	_refresh()
	return bool(r["ok"])


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialLoadHide.ORDER_SAMPLES or at == sample():
		return
	state = P07TrialLoadHide.switch(state, at)["state"]
	_changed()


## Press the cell [param c]: the piece on it (carried or unloaded there) toggles
func press_cell(c: Vector2i) -> bool:
	if _closed:
		return false
	var uid := owner_of(c)
	if uid == "":
		return false
	return _take(P07TrialLoadHide.toggle(state, uid))


func swap_light() -> bool:
	return not _closed and _take(P07TrialLoadHide.swap_light(state))


func confirm() -> bool:
	if _closed:
		return false
	hit = {}
	return _take(P07TrialLoadHide.confirm(state))


func back_out() -> bool:
	if _closed:
		return false
	hit = {}
	return _take(P07TrialLoadHide.back_out(state))


## Replay the first incoming hit with [param roll], from the confirmed snapshot each time
func roll(n: int) -> bool:
	if _closed:
		return false
	var r := P07TrialLoadHide.first_hit(state, n)
	if not bool(r["ok"]):
		refused = why_text(String(r["why"]))
		_refresh()
		return false
	hit = (r["res"] as Dictionary).duplicate()
	hit["state"] = r["state"]
	refused = ""
	_refresh()
	return true


## The same event sent again on the branch shown
func again() -> bool:
	if _closed or hit.is_empty():
		return false
	var r := P07TrialLoadHide.first_hit(state, int(hit["roll"]), 6, "t24:foe1", hit["state"])
	var keep: Dictionary = hit["state"]
	hit = (r["res"] as Dictionary).duplicate()
	hit["state"] = keep
	_refresh()
	return true


func reset() -> void:
	if _closed:
		return
	state = P07TrialLoadHide.reset(state)["state"]
	_changed()


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialLoadHide.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialLoadHide.HINT_MAX or not locked():
		return false
	return not P07TrialLoadHide.hint(state, hint_level + 1, lang()).is_empty()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_window()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.is_visible_in_tree():
		_focus_back.grab_focus()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func why_text(why: String) -> String:
	return tx("why_" + why) if TEXT.has("why_" + why) else why


## The piece whose cell [param c] is (carried or not), "" = none
func owner_of(c: Vector2i) -> String:
	for uid in P07TrialLoadHide.ORDER:
		if (state["items"][uid]["cells"] as Array).has(c):
			return uid
	return ""


func item_name(uid: String) -> String:
	match uid:
		P07TrialLoadHide.U_A:
			return tx("n_A")
		P07TrialLoadHide.U_B:
			return tx("n_B")
		P07TrialLoadHide.U_LAST:
			return P07TrialLoadHide.text("light" if bool(state["light"]) else "last", lang())
	return P07TrialLoadHide.text("fixed", lang())


## The short word on a bag cell (the full names are in the list below)
func cell_text(c: Vector2i) -> String:
	var uid := owner_of(c)
	if uid == "":
		return tx("cell_empty")
	var word := tx({P07TrialLoadHide.U_FIXED: "c_fixed", P07TrialLoadHide.U_A: "c_A", P07TrialLoadHide.U_B: "c_B"}.get(uid,
		"c_light" if bool(state["light"]) else "c_last"))
	return word if P07TrialLoadHide.held(state, uid) else tx("cell_off") % word


func _cells_word(cells: Array) -> String:
	var out: PackedStringArray = []
	for c in cells:
		out.append("(%d,%d)" % [(c as Vector2i).x, (c as Vector2i).y])
	return "".join(out)


func item_lines() -> Array[String]:
	var out: Array[String] = []
	var ids := {P07TrialLoadHide.U_FIXED: "id_fixed", P07TrialLoadHide.U_A: "id_A", P07TrialLoadHide.U_B: "id_B", P07TrialLoadHide.U_LAST: "id_last"}
	for uid in P07TrialLoadHide.ORDER:
		var it: Dictionary = state["items"][uid]
		out.append(tx("item") % [item_name(uid), _cells_word(it["cells"]), P07TrialLoadHide.weight_of(state, uid), tx(ids[uid]),
			"" if P07TrialLoadHide.held(state, uid) else tx("x_off")])
	return out


func _carry_word(held: Array) -> String:
	var out: PackedStringArray = []
	for uid in held:
		out.append(item_name(String(uid)))
	return ("、" if lang() == "zh" else ", ").join(out)


## Side by side: the load as it was (the sample's start) and as chosen (or as locked)
func compare_lines() -> Array[String]:
	var base := P07TrialLoadHide.preview(P07TrialLoadHide.fresh(sample()))
	var now: Dictionary = state["locked"] if locked() else P07TrialLoadHide.preview(state)
	var held: Array = state["locked"]["held"] if locked() else state["held"]
	return [tx("g_cmp"),
		tx("r_weight") % [int(base["weight"]), int(now["weight"])],
		tx("r_cells") % [int(base["cells"]), int(now["cells"]), int(base["by_cells"]), int(now["by_cells"])],
		tx("r_load") % [48 - int(base["weight"]), 48 - int(now["weight"]), int(base["by_load"]), int(now["by_load"])],
		tx("r_hide") % [int(base["hide"]), int(now["hide"])],
		tx("r_layers") % [int(now["layers"]), 5 * int(now["layers"])],
		tx("r_pct") % [int(base["pct"]), int(now["pct"])],
		tx("r_carry") % _carry_word(held)]


func verdict_line() -> String:
	if not locked():
		return ""
	if not goal_open and not bool(P07TrialLoadHide.judge(state)["met"]):
		return ""
	return P07TrialLoadHide.gap_text(state, lang())


func hit_lines() -> Array[String]:
	var out: Array[String] = []
	if hit.is_empty():
		return out
	if bool(hit["replay"]):
		out.append(tx("hit_replay"))
	if bool(hit["dodged"]):
		out.append(tx("hit_dodged") % [int(hit["roll"]), int(hit["pct"]), int(hit["layers_before"]), int(hit["layers_after"]), int(hit["next"])])
	else:
		out.append(tx("hit_landed") % [int(hit["roll"]), int(hit["pct"]), int(hit["loss"]), int(hit["layers_after"]), int(hit["next"])])
	out.append(tx("hit_apart"))
	return out


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for i in range(1, hint_level + 1):
		var h := P07TrialLoadHide.hint(state, i, lang())
		if h != "":
			out.append(tx("h_n") % [i, P07TrialLoadHide.HINT_MAX] + h)
	return out


func list_text() -> String:
	return _texts(_list)


func report_text() -> String:
	return _texts(_right)


static func _texts(box: Node) -> String:
	var out: PackedStringArray = []
	if box == null:
		return ""
	for c in box.get_children():
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
		elif c is Container:
			var inner := _texts(c)
			if inner != "":
				out.append(inner)
	return "\n".join(out)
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


func _key(box: Node, nm: String, text: String, cb: Callable, off: bool = false, on: bool = false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.toggle_mode = on
	b.set_pressed_no_signal(on)
	b.disabled = off or _closed
	b.set_meta("key", nm)
	box.add_child(b)
	keys[nm] = b
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var f := _flow(_list, "Samples")
	for s in P07TrialLoadHide.ORDER_SAMPLES:
		var at := String(s)
		sample_keys[at] = _key(f, "sample:" + at, tx("s_" + at), pick_sample.bind(at), false, at == sample())
	_key(_flow(_list, "Goal"), "try", tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	if goal_open:
		_line_in(_list, P07TrialLoadHide.text("goal", lang()), 16, GOLD)
	_line_in(_list, tx("holds"), 15, INK)
	_line_in(_list, tx("g_bag"), 17, GOLD)
	var grid := GridContainer.new()
	grid.name = "Bag"
	grid.columns = P07TrialLoadHide.W
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(grid)
	for y in P07TrialLoadHide.H:
		for x in P07TrialLoadHide.W:
			var c := Vector2i(x, y)
			var uid := owner_of(c)
			var b := _key(grid, "cell:%d,%d" % [x, y], cell_text(c), press_cell.bind(c),
				locked() or uid == "" or uid == P07TrialLoadHide.U_FIXED, uid != "" and P07TrialLoadHide.held(state, uid))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = false
	var lf := _flow(_list, "Light")
	_key(lf, "light", tx("k_heavy") if bool(state["light"]) else tx("k_light"), swap_light,
		locked() or not P07TrialLoadHide.held(state, P07TrialLoadHide.U_LAST))
	_line_in(_list, tx("g_items"), 17, GOLD)
	for line in item_lines():
		_line_in(_list, line, 14, INK)
	if locked():
		_line_in(_list, tx("g_fight"), 17, GOLD)
		var rf := _flow(_list, "Rolls")
		for n in ROLLS:
			_key(rf, "roll:%d" % n, tx("k_roll") % n, roll.bind(n))
		_key(rf, "again", tx("k_again"), again, hit.is_empty())


func _refresh_right() -> void:
	_clear(_right)
	if refused != "":
		_line_in(_right, tx("n_refused") % refused, 15, GOLD)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(P07TrialLoadHide.judge(state)["met"]) else GOLD)
	_line_in(_right, tx("locked") if locked() else tx("preview"), 15, DIM)
	var cmp := compare_lines()
	for k in cmp.size():
		_line_in(_right, cmp[k], 15 if k == 0 else 14, DIM if k == 0 else INK)
	for line in hit_lines():
		_line_in(_right, line, 15, INK)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


func _refresh() -> void:
	if _list == null or _closed:
		return
	var focus := gui_get_focus_owner()
	var focus_name := String(focus.get_meta("key", "")) if is_instance_valid(focus) and focus.has_meta("key") else ""
	_keep_left = scroll_of(_list).scroll_vertical
	_reveal = null
	_refresh_list()
	_refresh_right()
	confirm_key.disabled = locked()
	back_out_key.disabled = not locked()
	hint_key.disabled = not can_hint()
	var same := find_key(focus_name) if focus_name != "" else null
	if same != null and not same.disabled:
		same.grab_focus()
	elif is_instance_valid(focus) and (not focus.is_inside_tree() or (focus is Button and (focus as Button).disabled)):
		var first := find_key("roll:44") if locked() else find_key("cell:0,1")
		if first != null:
			first.grab_focus()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


func find_key(nm: String) -> Button:
	return keys.get(nm, null) as Button


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if is_instance_valid(_reveal) and _reveal.is_inside_tree():
		scroll_of(_right).ensure_control_visible(_reveal)
	var sc := scroll_of(_list)
	var focus := gui_get_focus_owner()
	if is_instance_valid(focus) and sc.is_ancestor_of(focus):
		sc.ensure_control_visible(focus)
	else:
		sc.scroll_vertical = _keep_left
#endregion
