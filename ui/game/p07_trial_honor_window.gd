## P07-T12 challenge window "one cell, both daggers gain" on [P07TrialHonor]: Marcus's phalera on L2-20's constructed
## board; point a cell with the mouse or the keyboard (the same cell either way: a click or arrow keys, which stop at the
## edges; Tab leaves the board) to preview the circle, what lights and the free cells, then [Confirm spot] compares the
## phalera where it stood with it on that cell, same board, same points, in two columns, with the verdict when the goal
## is open. Left: samples, the board, facts, the target pieces, [Try it] and the goal. Right: a refusal on top (the
## cell and the reason), the verdict, the pointed cell's preview, the two columns, what was gained, kept and lost,
## Drill apart from the circle, the hints. Keys: [Confirm spot], [Undo], [Back to the start], [Hint], [Back].
## The pad's back (ui_cancel) closes the window. Nothing is saved outside the window. Opened by tools/p07/p07_trial_honor.gd and tests.
class_name P07TrialHonorWindow
extends Window

const H := preload("res://core/run/faith/p07_trial_honor.gd")
const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const CELL := 44
const COL_GAP := 12
const TINT := {"board": Color(0, 0, 0, 0.22), "bag": Color("5a4a3a"), "missing": Color(0, 0, 0, 0.55),
	"ring": Color("7a6a2e"), "point": Color("c79a2e"), "lit": Color("3f8a4a"), "target": Color("2f6f9a")}

const TEXT := {
	"title": {"zh": "马库斯 · 换一格，让两件武器都受益（演练）", "en": "Marcus · one cell, both daggers gain (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 军功点数是样本，不增不减", "en": "Practice · real runs untouched · no score, reward or discovery · sample Honor, never spent"},
	"g_sample": {"zh": "起点", "en": "Start"},
	"g_contrast": {"zh": "对照样本", "en": "Contrasts"},
	"s_silver": {"zh": "银阶 7 点", "en": "Silver, 7"},
	"s_gold": {"zh": "金阶 8 点", "en": "Gold, 8"},
	"s_bronze": {"zh": "铜阶 0 点", "en": "Bronze, 0"},
	"s_bench": {"zh": "K4 不参战", "en": "K4 benched"},
	"s_tight": {"zh": "只剩 3 格", "en": "3 free cells"},
	"s_masked": {"zh": "缺一格的盘", "en": "Missing cell"},
	"f_board": {"zh": "构造盘：军功牌原在 (3,2)，周围五把匕首 K1～K5、一面小盾，包上空 %d 格。武器不动，只挪军功牌。", "en": "Built board: the Phalera starts at (3,2) among five daggers K1-K5 and a buckler; %d free bag cells. The weapons stay; only the Phalera moves."},
	"f_board_masked": {"zh": "构造盘：军功牌在 (3,2)，(7,2) 缺一格，盘上没有匕首；包上空 %d 格。", "en": "Built board: the Phalera on (3,2), (7,2) missing, no daggers; %d free bag cells."},
	"f_points": {"zh": "军功 %d 点 · %s（样本点数，题里不增不减）", "en": "%d Honor · %s (sample points, never changed here)"},
	"n_bronze": {"zh": "对照：铜阶只标位置，没有加成，不算受益。", "en": "Contrast: bronze only marks cells; no gain, so nothing counts."},
	"n_bench": {"zh": "对照（构造）：K4 标为不参战，在圈里也不受益。", "en": "Contrast (built): K4 is benched, so it gains nothing even inside the circle."},
	"n_tight": {"zh": "对照（构造）：B 的两格放了一块铜锭，包上只剩 3 格。", "en": "Contrast (built): a copper ingot fills B's two cells; 3 free bag cells are left."},
	"n_masked": {"zh": "对照：(7,2) 缺一格的盘，没有匕首，只用来看拒绝。", "en": "Contrast: a board missing (7,2), with no daggers; it only shows a refusal."},
	"t_target": {"zh": "目标件：%s", "en": "Targets: %s"},
	"x_target": {"zh": "%s %s（编号 %d）占 %s", "en": "%s %s (no. %d) on %s"},
	"x_benched": {"zh": "，不参战", "en": ", benched"},
	"x_no_target": {"zh": "这张盘上没有", "en": "none on this board"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：让 K3、K4 同时真正受益，包里至少空 %d 格。", "en": "Goal: K3 and K4 both truly gain, with at least %d free bag cells."},
	"g_board": {"zh": "棋盘：点一格或用方向键指向，再按【确认落点】", "en": "Board: click a cell or move with the arrow keys, then [Confirm spot]"},
	"legend": {"zh": "M 军功牌 · m 指向的格 · 黄 圈内 · 绿 受益 · 蓝 目标件 · 1～5 匕首 · S 小盾 · X 铜锭 · # 缺格", "en": "M Phalera · m pointed cell · yellow circle · green gains · blue target · 1-5 daggers · S buckler · X ingot · # missing"},
	"p_head": {"zh": "指向 %s：圈 %d 格%s；亮：%s；空格 %d", "en": "Pointing at %s: %d circle cells%s; lit: %s; %d free"},
	"p_clip": {"zh": "（%d 格出了盘边或缺格）", "en": " (%d off the board or missing)"},
	"p_bad": {"zh": "指向 %s：不能放在这里：%s", "en": "Pointing at %s: can't go there: %s"},
	"p_same": {"zh": "指向 %s：军功牌就在这里；圈 %d 格%s；亮：%s；空格 %d", "en": "Pointing at %s: the Phalera is already here; %d circle cells%s; lit: %s; %d free"},
	"x_target_mark": {"zh": "%s（目标）", "en": "%s (target)"},
	"x_none": {"zh": "没有", "en": "none"},
	"x_and": {"zh": "、", "en": ", "},
	"n_refused": {"zh": "%s：不能放在这里：%s。盘面没有变。", "en": "%s: can't go there: %s. The board is unchanged."},
	"n_here": {"zh": "这一格现在：%s", "en": "This cell as it stands: %s"},
	"x_here_met": {"zh": "K3、K4 都受益，空格 %d", "en": "K3 and K4 both gain, %d free cells"},
	"n_dropped": {"zh": "上一次的结论不再算。", "en": "The last result no longer stands."},
	"e_confirm": {"zh": "按【确认落点】看原样与试摆两列。", "en": "Press [Confirm spot] to compare the start with your spot."},
	"v_met": {"zh": "达成：军功牌放在 %s，K3、K4 都受益，空格 %d。", "en": "Done: the Phalera on %s, K3 and K4 both gain, %d free cells."},
	"v_miss": {"zh": "还没达成：%s", "en": "Not yet: %s"},
	"v_free": {"zh": "已确认。以下是原样与试摆两列（目标未展开）。", "en": "Confirmed. The start and your spot side by side (goal not open)."},
	"gap_layout": {"zh": "落点不合法", "en": "the spot is not legal"},
	"gap_position_only": {"zh": "铜阶只标位置，没有加成", "en": "bronze only marks cells, no gain"},
	"gap_miss": {"zh": "还少 %s", "en": "%s still missing"},
	"gap_room": {"zh": "空格差 %d 格", "en": "%d free cells short"},
	"c_now": {"zh": "原样（军功牌在 %s）", "en": "Start (Phalera on %s)"},
	"c_trial": {"zh": "试摆（军功牌在 %s）", "en": "Your spot (Phalera on %s)"},
	"r_points": {"zh": "军功 %d 点 · %s", "en": "%d Honor · %s"},
	"r_mods": {"zh": "加成：%s", "en": "Gains: %s"},
	"r_mods_none": {"zh": "加成：没有（只标位置）", "en": "Gains: none (cells only)"},
	"r_cells": {"zh": "圈 %d 格，切掉 %d 格", "en": "Circle %d cells, %d cut off"},
	"r_lit": {"zh": "受益：%s", "en": "Gaining: %s"},
	"r_marked": {"zh": "只标出位置：%s", "en": "Cells marked only: %s"},
	"x_hits": {"zh": "%s（%d 格在圈里，算一件）", "en": "%s (%d cells in the circle, one piece)"},
	"x_target_hits": {"zh": "%s（目标，%d 格在圈里，算一件）", "en": "%s (target, %d cells in the circle, one piece)"},
	"r_skip": {"zh": "圈里不受益：%s", "en": "In the circle, no gain: %s"},
	"x_skip": {"zh": "%s（%s）", "en": "%s (%s)"},
	"r_free": {"zh": "空格 %d", "en": "%d free cells"},
	"c_gain": {"zh": "得到：%s", "en": "Gained: %s"},
	"c_kept": {"zh": "保留：%s", "en": "Kept: %s"},
	"c_lost": {"zh": "失去：%s", "en": "Lost: %s"},
	"c_free": {"zh": "空格：%d → %d", "en": "Free cells: %d → %d"},
	"m_gain": {"zh": "新标出：%s", "en": "Newly marked: %s"},
	"m_kept": {"zh": "仍标出：%s", "en": "Still marked: %s"},
	"m_lost": {"zh": "不再标出：%s", "en": "No longer marked: %s"},
	"d_line": {"zh": "操练（常驻，放哪都一样，不算本题受益）：%s", "en": "Drill (always on, wherever it stands; not a gain for this goal): %s"},
	"d_weight": {"zh": "重量 %+d%%", "en": "weight %+d%%"},
	"g_hist": {"zh": "确认过的落点：%s", "en": "Confirmed spots: %s"},
	"h_n": {"zh": "提示 %d/%d　", "en": "Hint %d/%d · "},
	"h_layout": {"zh": "这一格不能放：%s", "en": "That cell won't take it: %s"},
	"h_inert": {"zh": "铜阶只标位置，不算受益", "en": "Bronze only marks cells; nothing gains"},
	"h_miss": {"zh": "还少 %s", "en": "Still missing: %s"},
	"h_room": {"zh": "空格现在 %d，要 %d", "en": "%d free cells now, %d needed"},
	"h_reach": {"zh": "现在是%s，圈能到：%s", "en": "Now %s; the circle reaches: %s"},
	"dir_four": {"zh": "上下左右", "en": "up, down, left, right"},
	"dir_diag": {"zh": "四个斜角", "en": "the four diagonals"},
	"dir_two": {"zh": "隔一格的上下左右", "en": "two away in a line"},
	"h_gold": {"zh": "金阶（%d 点）的圈还能到斜角，可以换到金阶起点再试；军功牌不会替你挪", "en": "At gold (%d) the circle also reaches the diagonals; you can switch to the gold start and try again. The Phalera is not moved for you"},
	"h_room_why": {"zh": "军功牌放进包里会占一格包格；放在包外不占", "en": "On a bag the Phalera takes a bag cell; off the bags it takes none"},
	"k_confirm": {"zh": "确认落点", "en": "Confirm spot"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "恢复原样", "en": "Back to the start"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
}

var state: Dictionary = {}
var pointer := Vector2i(-1, -1)
var goal_open := false
## The confirmed comparison (P07TrialHonor.confirm's result); a refusal keeps {} here and sets [member refused]
var result: Dictionary = {}
var refused: Dictionary = {}
var hint_level := 0
var sample_keys: Dictionary = {}
var cell_keys: Dictionary = {}
var try_key: Button = null
var confirm_key: Button = null
var undo_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var board_grid: GridContainer = null
var cols: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _top: VBoxContainer = null
var _facts: VBoxContainer = null
var _board_box: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _built_for := ""
## The last hint line: a press of [Hint] scrolls the right column to it
var _hint_tail: Label = null
var _reveal: Control = null
var _seen := ""
var _pview: Dictionary = {}
var _bnow: GridInventory = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func cell_text(c: Vector2i) -> String:
	return "(%d,%d)" % [c.x, c.y]


## Open on [param host] at [param at] (a start of [constant P07TrialHonor.ORDER]); focus goes back on close
static func open(host: Node, at: String = P07TrialHonor.S_GOLD) -> P07TrialHonorWindow:
	if host == null:
		return null
	var w := P07TrialHonorWindow.new()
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
	UiTheme.label(_badge, 18, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_top = UiTheme.vbox(6)
	_top.name = "Top"
	_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(_top)
	_board_box = UiTheme.vbox(6)
	_board_box.name = "BoardBox"
	_board_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(_board_box)
	_facts = UiTheme.vbox(6)
	_facts.name = "Facts"
	_facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(_facts)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	confirm_key = UiTheme.make_stone_button(tx("k_confirm"), confirm)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [confirm_key, undo_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = P07TrialHonor.fresh(at if at in P07TrialHonor.ORDER else P07TrialHonor.S_GOLD)
	pointer = state["at"]
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	confirm_key.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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


#region actions
## The result, hints and last refusal no longer belong to the choice
func _changed() -> void:
	result = {}
	refused = {}
	hint_level = 0
	_refresh()


func pick_sample(at: String) -> void:
	if _closed or not at in P07TrialHonor.ORDER or at == sample():
		return
	state = P07TrialHonor.switch(state, at)
	pointer = state["at"]
	_changed()
	_anchor = sample_keys.get(at, null)


## Point at [param c] (a click, or the keyboard moving onto the cell): only the preview changes
func point_at(c: Vector2i) -> void:
	if _closed or c == pointer:
		return
	pointer = c
	_refresh()


## A click on a cell: point there and keep the keyboard on the same cell
func press_cell(c: Vector2i) -> void:
	point_at(c)
	var k := cell_keys.get(c, null) as Button
	if k != null and k.is_inside_tree() and not k.has_focus():
		k.grab_focus()


## [Confirm spot]: the pointed cell against the start; a refusal names the cell and the reason on top
func confirm() -> Dictionary:
	if _closed:
		return {}
	var r := P07TrialHonor.confirm(state, pointer)
	if not bool(r["ok"]):
		var dropped := not result.is_empty()
		result = {}
		hint_level = 0
		refused = (r["result"] as Dictionary).duplicate()
		refused["dropped"] = dropped
		_refresh()
		return refused
	state = r["state"]
	refused = {}
	hint_level = 0
	result = r["result"]
	_refresh()
	return result


func undo() -> void:
	if _closed:
		return
	var r := P07TrialHonor.undo(state)
	if not bool(r["ok"]):
		return
	state = r["state"]
	pointer = state["at"]
	_changed()


## [Back to the start]: this start's board as it was, nothing to undo
func reset() -> void:
	if _closed:
		return
	state = P07TrialHonor.restore(state)
	pointer = state["at"]
	_changed()


## [Try it] / [Hide goal]: the goal line opens or folds; the choice and the comparison stay, the hints go
func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialHonor.HINT_MAX)
	_refresh()
	_reveal = _hint_tail


func can_hint() -> bool:
	if _closed or not goal_open or hint_level >= P07TrialHonor.HINT_MAX:
		return false
	if not refused.is_empty():
		return true
	return not result.is_empty() and not bool(result["look"]["met"])


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_window()
		set_input_as_handled()


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	refused = {}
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
func item_name(id: String) -> String:
	var d := P07TrialHonor.db().get_def(StringName(id))
	return Names.of(d, UiText.lang) if d != null else id


func short_of(uid: int) -> String:
	return P07TrialHonor.short_of(uid, sample())


func _join(parts: Array) -> String:
	return tx("x_and").join(PackedStringArray(parts)) if not parts.is_empty() else tx("x_none")


func _cells_word(cells: Array) -> String:
	var parts: Array = []
	for c in cells:
		parts.append(cell_text(c))
	return _join(parts)


func stage_word(pts: int) -> String:
	var d := P07TrialHonor.db().get_def(P.PIN_ID)
	return P.stage_name(d.growth if d != null else null, P07TrialHonor.stage_of(pts), lang())


func why_text(why: String) -> String:
	return P.text(why, lang())


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var v := P.view(P07TrialHonor.board(sample()), P07TrialHonor.pin_uid(), int(state["points"]))
	out.append(tx("f_board_masked" if sample() == P07TrialHonor.S_MASKED else "f_board") % int(v["free"]))
	out.append(tx("f_points") % [int(state["points"]), stage_word(int(state["points"]))])
	if not sample() in P07TrialHonor.MAIN:
		out.append(tx("n_" + sample()))
	var parts: Array = []
	for e in P07TrialHonor.targets(sample()):
		if int(e["uid"]) == 0:
			continue
		parts.append(tx("x_target") % [item_name(e["id"]), e["short"], int(e["uid"]), _cells_word(e["cells"])]
			+ (tx("x_benched") if bool(e["benched"]) else ""))
	out.append(tx("t_target") % (_join(parts) if not parts.is_empty() else tx("x_no_target")))
	return out


## The pointed cell: the circle, what lights (targets marked) and the free cells, or why it can't go there
func point_line() -> String:
	var v := pointed()
	if pointer == state["at"]:
		return tx("p_same") % [cell_text(pointer), (v["cells"] as Array).size(), _clip(v), _lit_word(v), int(v["free"])]
	if not bool(v["ok"]):
		return tx("p_bad") % [cell_text(pointer), why_text(String(v["why"]))]
	return tx("p_head") % [cell_text(pointer), (v["cells"] as Array).size(), _clip(v), _lit_word(v), int(v["free"])]


func _clip(v: Dictionary) -> String:
	var n := (v["clipped"] as Array).size()
	return tx("p_clip") % n if n > 0 else ""


func _lit_word(v: Dictionary) -> String:
	var parts: Array = []
	for e in v["lit"]:
		var short := short_of(int(e["uid"]))
		parts.append(tx("x_target_mark") % short if short in P07TrialHonor.TARGETS else short)
	return _join(parts)


func gap_text(g: String, look: Dictionary) -> String:
	if g == P07TrialHonor.G_MISS:
		return tx("gap_miss") % _join(look["missing"])
	if g == P07TrialHonor.G_ROOM:
		return tx("gap_room") % int(look["short"])
	return tx("gap_" + g)


func verdict_line() -> String:
	if result.is_empty():
		return ""
	if not goal_open:
		return tx("v_free")
	var look: Dictionary = result["look"]
	if bool(look["met"]):
		return tx("v_met") % [cell_text(result["target"]), int(look["free"])]
	var gaps: Array = []
	for g in look["gaps"]:
		gaps.append(gap_text(String(g), look))
	return tx("v_miss") % _join(gaps)


func refused_line() -> String:
	if refused.is_empty():
		return ""
	var line := tx("n_refused") % [cell_text(refused["target"]), why_text(String(refused["why"]))]
	return line + (("" if lang() == "zh" else " ") + tx("n_dropped") if bool(refused.get("dropped", false)) else "")


## Confirming the spot the Phalera already stands on is refused; with the goal open, this line judges that spot as it
## stands (read-only, the same board and points), e.g. the gold start still misses K4
func here_line() -> String:
	if refused.is_empty() or String(refused["why"]) != P07TrialHonor.WHY_SAME or not goal_open:
		return ""
	var look := P07TrialHonor.judge(pointed(), sample())
	if bool(look["met"]):
		return tx("n_here") % (tx("x_here_met") % int(look["free"]))
	var gaps: Array = []
	for g in look["gaps"]:
		gaps.append(gap_text(String(g), look))
	return tx("n_here") % _join(gaps)


## One column of the comparison
func column(v: Dictionary, head: String) -> Array[String]:
	var out: Array[String] = [head % cell_text(v["at"])]
	out.append(tx("r_points") % [int(v["points"]), stage_word(int(v["points"]))])
	if bool(v["position_only"]) or (v["mods"] as Array).is_empty():
		out.append(tx("r_mods_none"))
	else:
		out.append(tx("r_mods") % P.mods_text(v["mods"], lang()))
	out.append(tx("r_cells") % [(v["cells"] as Array).size(), (v["clipped"] as Array).size()])
	var lit: Array = []
	for e in v["lit"]:
		var short := short_of(int(e["uid"]))
		var nm := tx("x_target_mark") % short if short in P07TrialHonor.TARGETS else short
		if int(e["hits"]) > 1:
			nm = tx("x_target_hits" if short in P07TrialHonor.TARGETS else "x_hits") % [short, int(e["hits"])]
		lit.append(nm)
	out.append(tx("r_marked" if bool(v["position_only"]) else "r_lit") % _join(lit))
	if not (v["skipped"] as Array).is_empty():
		var sk: Array = []
		for e in v["skipped"]:
			sk.append(tx("x_skip") % [short_of(int(e["uid"])), why_text(String(e["why"]))])
		out.append(tx("r_skip") % _join(sk))
	out.append(tx("r_free") % int(v["free"]))
	return out


func change_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var cmp: Dictionary = result["compare"]
	var marks := bool(cmp["after"]["position_only"])
	for pair in [["m_gain" if marks else "c_gain", "gained"], ["m_kept" if marks else "c_kept", "kept"], ["m_lost" if marks else "c_lost", "lost"]]:
		var parts: Array = []
		for e in cmp[pair[1]]:
			parts.append(short_of(int(e["uid"])))
		out.append(tx(pair[0]) % _join(parts))
	out.append(tx("c_free") % [int(cmp["before"]["free"]), int(cmp["after"]["free"])])
	return out


## Marcus's drill for the targets: apart from the circle, the same wherever the Phalera stands
func drill_line() -> String:
	var rows := P.drill_rows(P07TrialHonor.board(sample()), S.marcus())
	for r in rows:
		if short_of(int(r["uid"])) in P07TrialHonor.TARGETS:
			var parts: Array = [P.mods_text(r["mods"], lang())]
			if int(r["weight_pct"]) != 0:
				parts.append(tx("d_weight") % int(r["weight_pct"]))
			return tx("d_line") % tx("x_and").join(PackedStringArray(parts))
	return ""


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	var r := refused if not refused.is_empty() else result
	if hint_level <= 0 or r.is_empty():
		return out
	for h in P07TrialHonor.hint(r, hint_level):
		out.append((tx("h_n") % [int(h["level"]), P07TrialHonor.HINT_MAX]) + hint_text(h))
	return out


func hint_text(h: Dictionary) -> String:
	match String(h["key"]):
		"layout":
			return tx("h_layout") % why_text(String(h["why"]))
		"miss":
			return tx("h_miss") % _join(h["items"])
		"room":
			return tx("h_room") % [int(h["free"]), int(h["need"])]
		"reach":
			var dirs: Array = []
			for d in h["dirs"]:
				dirs.append(tx("dir_" + String(d)))
			return tx("h_reach") % [stage_word(int(h["points"])), _join(dirs)]
		"gold":
			return tx("h_gold") % int(h["points"])
	return tx("h_" + String(h["key"]))


func history_line() -> String:
	var spots: Array = (state["history"] as Array).duplicate()
	if spots.is_empty():
		return ""
	spots.append(state["at"])
	var parts := PackedStringArray()
	for c in spots:
		parts.append(cell_text(c))
	return tx("g_hist") % " → ".join(parts)


## Every line on the left / right, in order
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


## The pointed cell's preview ([method P07TrialHonor.point]) and the board as it stands, worked out once per change
func pointed() -> Dictionary:
	_cache()
	return _pview


func board_shown() -> GridInventory:
	_cache()
	return _bnow


func _cache() -> void:
	var key := "%s|%s|%s|%d" % [sample(), str(state["at"]), str(pointer), int(state["points"])]
	if key == _seen and _bnow != null:
		return
	_seen = key
	_pview = P07TrialHonor.point(state, pointer)
	_bnow = P07TrialHonor.board_now(state)


## What each cell shows now: M the phalera, a piece's short mark, # missing, m the pointed empty cell, "" empty
func cell_mark(c: Vector2i) -> String:
	var b := board_shown()
	if b == null:
		return ""
	if b.is_blocked(c):
		return "#"
	var uid := b.cell_uid(c)
	if uid == P07TrialHonor.pin_uid():
		return "M"
	if uid == GridInventory.EMPTY_UID:
		return "m" if c == pointer else ""
	var sn := short_of(uid)
	return sn.substr(1) if sn.begins_with("K") else sn.substr(0, 1)


## The board as the cells show it, one string per row ("." = nothing shown)
func board_rows() -> Array[String]:
	var out: Array[String] = []
	var b := board_shown()
	if b == null:
		return out
	for y in b.size.y:
		var row := ""
		for x in b.size.x:
			var m := cell_mark(Vector2i(x, y))
			row += m if m != "" else "."
		out.append(row)
	return out


## The tint key of a cell: point, lit target / lit / ring (the pointed circle), missing, bag or bare board
func cell_role(c: Vector2i) -> String:
	if c == pointer:
		return "point"
	var b := board_shown()
	if b == null:
		return "board"
	if b.is_blocked(c):
		return "missing"
	var v := pointed()
	var uid := b.cell_uid(c)
	if bool(v.get("ok", false)) or pointer == state["at"]:
		for e in v.get("lit", []):
			if int(e["uid"]) == uid:
				return "target" if short_of(uid) in P07TrialHonor.TARGETS else "lit"
		if (v.get("cells", []) as Array).has(c):
			return "ring"
	return "bag" if b.bag_at(c) != GridInventory.EMPTY_UID else "board"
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_top() -> void:
	_clear(_top)
	sample_keys.clear()
	_line_in(_top, tx("g_sample"), 17, GOLD)
	var mains := _flow(_top, "Samples")
	for s in P07TrialHonor.MAIN:
		var at := String(s)
		sample_keys[at] = _chip(mains, tx("s_" + at), at == sample(), func(): pick_sample(at))
	_line_in(_top, tx("g_contrast"), 15, DIM)
	var others := _flow(_top, "Contrasts")
	for s in P07TrialHonor.ORDER:
		var at := String(s)
		if at in P07TrialHonor.MAIN:
			continue
		sample_keys[at] = _chip(others, tx("s_" + at), at == sample(), func(): pick_sample(at))



## Under the board: the facts, the target pieces, [Try it] and the goal
func _refresh_facts() -> void:
	_clear(_facts)
	try_key = null
	for line in fact_lines():
		_line_in(_facts, line, 15, INK)
	var goal_row := _flow(_facts, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_facts, tx("goal") % P07TrialHonor.NEED_FREE, 16, GOLD)


## The board is built once per board (so the focused cell survives a refresh) and only recoloured afterwards
func _refresh_board() -> void:
	var board_name := String(P07TrialHonor.BOARD_OF.get(sample(), sample()))
	if _built_for != board_name or board_grid == null:
		_clear(_board_box)
		cell_keys.clear()
		_line_in(_board_box, tx("g_board"), 17, GOLD)
		var dims := P07TrialHonor.board(sample()).size
		board_grid = GridContainer.new()
		board_grid.name = "Board"
		board_grid.columns = dims.x
		_board_box.add_child(board_grid)     # in the tree first, so the focus paths below resolve
		for y in dims.y:
			for x in dims.x:
				var c := Vector2i(x, y)
				var cell := ColorRect.new()
				cell.custom_minimum_size = Vector2(CELL, CELL)
				var key := Button.new()
				key.flat = true
				key.focus_mode = Control.FOCUS_ALL
				key.set_meta("cell", c)
				key.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				key.pressed.connect(press_cell.bind(c))
				key.focus_entered.connect(point_at.bind(c))
				cell.add_child(key)
				board_grid.add_child(cell)
				cell_keys[c] = key
		for c in cell_keys:
			var k := cell_keys[c] as Button
			for pair in [[SIDE_LEFT, Vector2i(-1, 0)], [SIDE_RIGHT, Vector2i(1, 0)], [SIDE_TOP, Vector2i(0, -1)], [SIDE_BOTTOM, Vector2i(0, 1)]]:
				var n: Vector2i = c + (pair[1] as Vector2i)
				k.set_focus_neighbor(pair[0], k.get_path_to(cell_keys[n]) if cell_keys.has(n) else k.get_path_to(k))
			k.focus_next = k.get_path_to(confirm_key)
			k.focus_previous = k.get_path_to(try_key) if try_key != null else NodePath()
		_line_in(_board_box, tx("legend"), 12, DIM)
		_built_for = board_name
	for c in cell_keys:
		var k := cell_keys[c] as Button
		k.text = cell_mark(c)
		(k.get_parent() as ColorRect).color = TINT[cell_role(c)]
		if try_key != null:
			k.focus_previous = k.get_path_to(try_key)


func _refresh_right() -> void:
	_clear(_right)
	cols = null
	var no := refused_line()
	if no != "":
		_line_in(_right, no, 15, GOLD)
	var here := here_line()
	if here != "":
		_line_in(_right, here, 15, INK)
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(result["look"]["met"]) and goal_open else GOLD)
	_line_in(_right, point_line(), 15, INK)
	if result.is_empty() and refused.is_empty():
		_line_in(_right, tx("e_confirm"), 15, DIM)
	if not result.is_empty():
		var cmp: Dictionary = result["compare"]
		cols = UiTheme.hbox(COL_GAP)
		cols.name = "Columns"
		cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(cols)
		for pair in [["c_now", cmp["before"]], ["c_trial", cmp["after"]]]:
			var box := UiTheme.vbox(4)
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.custom_minimum_size.x = 1.0
			cols.add_child(box)
			var lines := column(pair[1], tx(pair[0]))
			_line_in(box, lines[0], 15, GOLD)
			for i in range(1, lines.size()):
				_line_in(box, lines[i], 14, INK)
		for line in change_lines():
			_line_in(_right, line, 15, INK)
	var drill := drill_line()
	if drill != "":
		_line_in(_right, drill, 13, DIM)
	var hist := history_line()
	if hist != "":
		_line_in(_right, hist, 13, DIM)
	_hint_tail = null
	for line in hint_lines():
		_hint_tail = _line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	if confirm_key == null:
		return
	undo_key.disabled = (state["history"] as Array).is_empty()
	hint_key.disabled = not can_hint()
	confirm_key.disabled = _closed


func _refresh() -> void:
	if _list == null or _closed:
		return
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_top()
	_refresh_facts()
	_refresh_board()
	_refresh_right()
	_refresh_keys()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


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
	elif is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
