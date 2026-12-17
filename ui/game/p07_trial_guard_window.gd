## P07-T09 trial window "leave one shield place free and still hold" (a practice: nothing is saved, no real run is
## touched). Left: the sample, the candidates, three constructed places (take off, stop / restart working), the spares
## (put back), swaps, the character, the contrast sample's independent source. Right: who is the main shield, what
## every second adds, the other sources and the winner, live; [Confirm] writes the verdict and what the choice changed
## against all three on; [Hint] two levels. [Undo], [Start over] (the sample's start), [Back] (focus back to the opener).
class_name P07TrialGuardWindow
extends Window

const G := preload("res://core/run/faith/p07_marcus_guard.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
## Width of the table's first column (the place)
const FIRST_COL := 64.0
## Space kept between a column's lines and its scroll bar
const PAD := 10.0
## The swaps offered: [a, b]
const SWAPS := [[0, 1], [1, 2], [0, 2]]

const TEXT := {
	"title": {"zh": "马库斯 · 留出盾位仍能守住（演练）", "en": "Marcus · leave a shield place free and still hold (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_three": {"zh": "留位", "en": "Leave a place"},
	"s_tied": {"zh": "同值对照", "en": "Tie contrast"},
	"s_edge": {"zh": "非盾层", "en": "Non-shield layer"},
	"n_tied": {"zh": "对照样本：多了一层构造的临时格挡，比盾先到。这一题按原规则可能无解，不必做成，随时可以回到「留位」。", "en": "A contrast: there is also a constructed temporary block that came before the shields. Under the usual rules this one may have no answer; you need not solve it and can go back to \"Leave a place\" at any time."},
	"n_edge": {"zh": "构造样本：%s放在%s里，包给它格挡 %s；它不是盾。", "en": "A constructed sample: %s sits in %s, which gives it block %s; it is not a shield."},
	"f_cands": {"zh": "候选：%s", "en": "Candidates: %s"},
	"f_cand": {"zh": "%s 格挡 %s", "en": "%s block %s"},
	"f_places": {"zh": "三处位置只表示能带几面，不是真实的格子。", "en": "The three places only say how many you can carry; they are not real cells."},
	"r_rule": {"zh": "马库斯的协防：能用的盾组成一组，最高的一面全额，其余合计后再计 40%；盾组再和其他来源比，取高的；同值时按先后，先到的那一层胜。", "en": "Marcus' Guard: the shields that work form one group; the highest counts in full, the others are added up and count 40%; the group then competes with the other sources and the higher wins; on a tie the layer that came first wins."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：至少空出一处，同时让盾组给出格挡，且不少于 %s。", "en": "Goal: leave at least one place free while the shield group gives the block, and at least %s."},
	"g_places": {"zh": "三处位置", "en": "The three places"},
	"p_row": {"zh": "位 %d：%s", "en": "Place %d: %s"},
	"p_empty": {"zh": "空", "en": "empty"},
	"p_off": {"zh": "（已失效）", "en": " (not working)"},
	"k_take": {"zh": "取下", "en": "Take off"},
	"k_off": {"zh": "失效", "en": "Stop"},
	"k_on": {"zh": "恢复", "en": "Restore"},
	"g_spares": {"zh": "闲置", "en": "Spares"},
	"e_spares": {"zh": "没有闲置的盾", "en": "No spare shield"},
	"k_put": {"zh": "放回 %s", "en": "Put back %s"},
	"g_swap": {"zh": "对调", "en": "Swap"},
	"k_swap": {"zh": "%d ↔ %d", "en": "%d ↔ %d"},
	"g_ch": {"zh": "换角色对照（不参与本题）", "en": "Another character, to compare (not part of the goal)"},
	"c_marcus": {"zh": "马库斯", "en": "Marcus"},
	"c_other": {"zh": "其他角色", "en": "Another character"},
	"g_other": {"zh": "先到的临时格挡（构造）%s", "en": "Temporary block that came first (constructed): %s"},
	"o_made": {"zh": "%s（构造，先到）", "en": "%s (constructed, came first)"},
	"k_less": {"zh": "−1", "en": "−1"},
	"k_more": {"zh": "+1", "en": "+1"},
	"k_confirm": {"zh": "确认对照", "en": "Confirm"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重来", "en": "Start over"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"t_place": {"zh": "位置", "en": "Place"},
	"t_shield": {"zh": "盾", "en": "Shield"},
	"t_role": {"zh": "身份", "en": "Role"},
	"t_adds": {"zh": "计入", "en": "Counts"},
	"c_place": {"zh": "位 %d", "en": "%d"},
	"v_place": {"zh": "位 %d", "en": "place %d"},
	"p_shield": {"zh": "%s（%s）", "en": "%s (%s)"},
	"r_main": {"zh": "主盾，全额", "en": "Main, in full"},
	"r_second": {"zh": "副盾", "en": "Second"},
	"r_second_off": {"zh": "原规则不计", "en": "Not counted (usual rule)"},
	"r_dropped": {"zh": "不进组：%s", "en": "Not in the group: %s"},
	"not_shield": {"zh": "不是盾", "en": "Not a shield"},
	"x_dash": {"zh": "—", "en": "—"},
	"x_part": {"zh": "%s × 40%% → %s", "en": "%s × 40%% → %s"},
	"l_group": {"zh": "盾组 = %s + （%s）× 40%% = %s", "en": "Group = %s + (%s) × 40%% = %s"},
	"l_group_one": {"zh": "盾组 = %s（没有副盾）", "en": "Group = %s (no second shield)"},
	"l_group_plain": {"zh": "原规则只取最高一层：盾组 = %s", "en": "Usual rule, only the highest layer: group = %s"},
	"l_group_none": {"zh": "盾组：没有能用的盾", "en": "Group: no shield that works"},
	"x_plus": {"zh": " + ", "en": " + "},
	"l_other": {"zh": "其他来源：%s %s", "en": "Other source: %s %s"},
	"l_other_none": {"zh": "其他来源：没有", "en": "Other source: none"},
	"l_piece": {"zh": "%s（在%s里）", "en": "%s (in %s)"},
	"l_win_group": {"zh": "最终格挡：盾组 %s，主盾是%s", "en": "Block in the end: the group, %s; main shield %s"},
	"l_win_other": {"zh": "最终格挡：%s %s", "en": "Block in the end: %s %s"},
	"l_win_tie": {"zh": "最终格挡：%s %s（与盾组同值，按先后归先到的这一层）", "en": "Block in the end: %s %s (the same as the group: by order, the layer that came first)"},
	"l_win_none": {"zh": "最终格挡：没有", "en": "Block in the end: none"},
	"l_plain": {"zh": "同一选择换其他角色（原规则只取最高一层）：%s", "en": "The same choice for another character (usual rule, highest layer only): %s"},
	"l_marcus": {"zh": "同一选择换回马库斯（协防）：%s", "en": "The same choice for Marcus (Guard): %s"},
	"e_confirm": {"zh": "改好后按【确认对照】，再列出和三面全装的差别。", "en": "Press [Confirm] when ready to see what changed against all three on."},
	"v_met": {"zh": "达成：空出%s，盾组 %s 胜出，不少于 %s。", "en": "Done: %s free, the group gives %s and wins, at least %s."},
	"v_miss": {"zh": "还没达成：%s", "en": "Not yet: %s"},
	"v_other": {"zh": "换角色对照，不参与本题：其他角色没有协防，原规则只取最高一层，挡 %s。", "en": "Another character, to compare only: no Guard, the usual rule takes the highest layer, %s."},
	"v_folded": {"zh": "目标已收起：只列对照，不判。", "en": "Goal hidden: the comparison only, no verdict."},
	"gap_no_room": {"zh": "三处都占着", "en": "all three places are taken"},
	"gap_no_guard": {"zh": "不是马库斯，没有协防", "en": "not Marcus, no Guard"},
	"gap_no_shield": {"zh": "没有能用的盾", "en": "no shield that works"},
	"gap_other_wins": {"zh": "格挡来自其他来源", "en": "the block comes from another source"},
	"gap_low": {"zh": "盾组不到 %s", "en": "the group is below %s"},
	"x_sep": {"zh": "；", "en": "; "},
	"x_and": {"zh": "、", "en": ", "},
	"c_head": {"zh": "对照（原样 = 三面全装）", "en": "Against the start (all three on)"},
	"c_group": {"zh": "盾组：%s → %s", "en": "Group: %s → %s"},
	"c_win": {"zh": "最终格挡：%s → %s", "en": "Block in the end: %s → %s"},
	"c_main": {"zh": "主盾：%s → %s", "en": "Main shield: %s → %s"},
	"c_main_same": {"zh": "主盾：%s（不变）", "en": "Main shield: %s (unchanged)"},
	"c_freed": {"zh": "空出：%s", "en": "Left free: %s"},
	"c_freed_none": {"zh": "空出：没有", "en": "Left free: none"},
	"c_removed": {"zh": "取下：%s（原来是%s，计 %s）", "en": "Taken off: %s (was %s, counted %s)"},
	"c_stopped": {"zh": "失效：%s（仍占着位 %d，原来是%s，计 %s）", "en": "Stopped working: %s (still on place %d; was %s, counted %s)"},
	"c_moved": {"zh": "挪位：%s 位 %d → 位 %d", "en": "Moved: %s place %d → %d"},
	"c_dup": {"zh": "重复：%s 在位 %d 重复上报，已忽略（不算空位，也不计入）", "en": "Repeated: %s reported again on place %d, ignored (no free place, counts nothing)"},
	"c_lost": {"zh": "为此少挡 %s", "en": "Block given up for it: %s"},
	"c_gained": {"zh": "比原样多挡 %s", "en": "More block than at the start: %s"},
	"c_same": {"zh": "挡的和原样一样", "en": "The same block as at the start"},
	"w_main": {"zh": "主盾", "en": "main"},
	"w_second": {"zh": "副盾", "en": "second"},
	"w_other": {"zh": "不在组里", "en": "outside the group"},
	"x_none": {"zh": "没有", "en": "none"},
	"h_n": {"zh": "提示 %d/%d　", "en": "Hint %d/%d · "},
	"h_room": {"zh": "差在空位：三处都占着，至少要空出一处", "en": "A free place is missing: all three are taken, at least one must be free"},
	"h_room_off": {"zh": "差在空位：三处都占着（失效的也占着位置），至少要空出一处", "en": "A free place is missing: all three are taken (one that stopped working still takes its place); at least one must be free"},
	"h_guard": {"zh": "差在协防：只有马库斯本人有协防", "en": "Guard is missing: only Marcus himself has it"},
	"h_shield": {"zh": "差在盾：没有一面能用的盾", "en": "A shield is missing: none that works"},
	"h_source": {"zh": "差在胜出来源：%s %s，盾组 %s", "en": "The winning source: %s %s, the group %s"},
	"h_value": {"zh": "差在盾组数值：现在 %s，要 %s", "en": "The group's value: %s now, %s needed"},
	"h_main": {"zh": "最高的一面全额计：%s，%s", "en": "The highest shield counts in full: %s, %s"},
	"h_seconds": {"zh": "其余副盾先合计再计 40%%：%s = %s → %s", "en": "The other shields are added up first, then 40%%: %s = %s → %s"},
	"h_second_one": {"zh": "另一面副盾计 40%%：%s → %s", "en": "The other shield counts 40%%: %s → %s"},
	"h_seconds_none": {"zh": "没有副盾，盾组就是主盾的值", "en": "No second shield: the group is the main shield's value"},
	"h_seconds_off": {"zh": "原规则不计副盾，只取最高一层", "en": "The usual rule does not count second shields, only the highest layer"},
	"h_tie": {"zh": "盾组与其他来源同值时（%s 对 %s），按先后，格挡归先到的那一层", "en": "When the group equals another source (%s and %s), the block goes by order to the layer that came first"},
	"h_tie_more": {"zh": "其他来源 %s 高于盾组 %s 时由它给格挡", "en": "Another source of %s above the group's %s gives the block"},
	"h_off_place": {"zh": "失效的盾仍占着位置：%s", "en": "A shield that stopped working still takes its place: %s"},
}

var state: Dictionary = {}
var goal_open := false
## {look, compare} once confirmed for the choice as it stands; {} otherwise
var result: Dictionary = {}
var hint_level := 0
var history: Array = []
var sample_keys: Dictionary = {}
var take_keys: Dictionary = {}
var off_keys: Dictionary = {}
var put_keys: Dictionary = {}
var swap_keys: Dictionary = {}
var ch_keys: Dictionary = {}
var less_key: Button = null
var more_key: Button = null
var try_key: Button = null
var confirm_key: Button = null
var undo_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _grid: GridContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
## The newest hint line, scrolled into view
var _reveal: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at sample [param at]; the control that had focus gets it back on close
static func open(host: Node, at: String = P07TrialGuard.S_THREE) -> P07TrialGuardWindow:
	if host == null:
		return null
	var w := P07TrialGuardWindow.new()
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
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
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
	state = P07TrialGuard.fresh(at)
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


## The scrolling column [param box] sits in
static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


#region actions
## The live result of the choice as it stands (not a verdict)
func live() -> Dictionary:
	return P07TrialGuard.look(state)


## Move to [param res]'s state when the core took it, keeping the old one for [Undo]; the confirmed comparison and
## the hints go. A refusal changes nothing
func _take(res: Dictionary) -> bool:
	if _closed or not bool(res.get("ok", false)) or P07TrialGuard.same(res["state"], state):
		return false
	history.append(P07TrialGuard.copy(state))
	state = res["state"]
	_changed()
	return true


## The choice changed: the confirmed comparison and the hints no longer belong to it
func _changed() -> void:
	result = {}
	hint_level = 0
	_refresh()


## Another sample: its own start
func pick_sample(at: String) -> void:
	if not P07TrialGuard.SAMPLES.has(at) or at == String(state["sample"]):
		return
	_take({"ok": true, "state": P07TrialGuard.fresh(at)})
	_anchor = sample_keys.get(at, null)


func take_off(at: int) -> void:
	_take(P07TrialGuard.take(state, at))
	_anchor = take_keys.get(at, null)


func put_back(uid: int) -> void:
	_take(P07TrialGuard.put(state, uid))
	_anchor = put_keys.get(uid, null)


func swap_places(a: int, b: int) -> void:
	_take(P07TrialGuard.swap(state, a, b))
	_anchor = swap_keys.get("%d%d" % [a, b], null)


## A shield on a place stops working / works again
func toggle_off(at: int) -> void:
	var uid := int(state["places"][at]) if at >= 0 and at < (state["places"] as Array).size() else 0
	if uid == 0:
		return
	_take(P07TrialGuard.set_off(state, uid, not (state["off"] as Array).has(uid)))
	_anchor = off_keys.get(at, null)


func pick_ch(ch: String) -> void:
	_take(P07TrialGuard.set_ch(state, ch))
	_anchor = ch_keys.get(ch, null)


## The contrast sample's independent source, one step (inside 0..12)
func step_other(by: int) -> void:
	var points := clampi(other_points() + by, P07TrialGuard.OTHER_MIN, P07TrialGuard.OTHER_MAX)
	_take(P07TrialGuard.set_other(state, points))
	_anchor = less_key if by < 0 else more_key


## [Try it] / [Hide goal]: the goal line opens or folds away; the choice and the comparison stay, the hints go
func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


## [Confirm]: the choice against all three on (the sample's start), with the verdict when the goal is open
func confirm() -> Dictionary:
	if _closed:
		return {}
	var now := P07TrialGuard.look(state)
	var start_look := P07TrialGuard.look(P07TrialGuard.fresh(String(state["sample"])))
	result = {"look": now, "compare": P07TrialGuard.compare(start_look, now)}
	hint_level = 0
	_refresh()
	return result


## [Undo]: the choice before the last change
func undo() -> void:
	if _closed or history.is_empty():
		return
	state = history.pop_back()
	_changed()


## [Start over]: the sample's start, the same conditions again; nothing to undo
func reset() -> void:
	if _closed:
		return
	history.clear()
	state = P07TrialGuard.fresh(String(state["sample"]))
	_changed()


## [Hint]: one level more (only with the goal open and a confirmed choice that missed it)
func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialGuard.HINT_MAX)
	_refresh()
	_reveal = _right.get_child(_right.get_child_count() - 1) as Control if _right.get_child_count() > 0 else null


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and not bool(result["look"]["met"]) \
		and String(result["look"]["ch"]) == P07TrialGuard.MARCUS and hint_level < P07TrialGuard.HINT_MAX


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	history.clear()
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
## The contrast sample's independent source in whole points
func other_points() -> int:
	@warning_ignore("integer_division")
	return int(state["other"]) / P07TrialGuard.ONE


static func num(fp: int) -> String:
	return G.shown(fp)


func shield(uid: int) -> String:
	if uid == P07TrialGuard.PIECE_UID:
		return piece_name()
	return P07TrialGuard.shield_name(String(state["sample"]), uid, UiText.lang)


func piece_name() -> String:
	return tx("l_piece") % [Names.of(P07TrialGuard.def_of(P07TrialGuard.PIECE)), Names.of(P07TrialGuard.def_of(P07TrialGuard.PIECE_BAG))]


func _kind(kind: String) -> String:
	return G.text(kind, UiText.lang)


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var sample := String(state["sample"])
	var cands: PackedStringArray = []
	for r in P07TrialGuard.shields_of(sample):
		cands.append(tx("f_cand") % [shield(int(r["uid"])), num(int(r["value"]))])
	out.append(tx("f_cands") % tx("x_and").join(cands))
	if sample == P07TrialGuard.S_TIED:
		out.append(tx("n_tied"))
	elif sample == P07TrialGuard.S_EDGE:
		out.append(tx("n_edge") % [Names.of(P07TrialGuard.def_of(P07TrialGuard.PIECE)), Names.of(P07TrialGuard.def_of(P07TrialGuard.PIECE_BAG)),
			num(P07TrialGuard.piece_block())])
	out.append(tx("f_places"))
	return out


func place_line(at: int) -> String:
	var uid := int(state["places"][at])
	if uid == 0:
		return tx("p_row") % [at + 1, tx("p_empty")]
	var row := P07TrialGuard.shield_row(String(state["sample"]), uid)
	var text := tx("p_shield") % [shield(uid), num(int(row.get("value", 0)))]
	if (state["off"] as Array).has(uid):
		text += tx("p_off")
	return tx("p_row") % [at + 1, text]


## The live table: [[place, shield, role, counts]]
func table_rows() -> Array:
	var r := live()
	var out: Array = []
	var marcus := String(r["ch"]) == P07TrialGuard.MARCUS
	for p in r["places"]:
		var uid := int(p["uid"])
		var cells: Array = [tx("c_place") % (int(p["at"]) + 1)]
		if uid == 0:
			cells.append_array([tx("p_empty"), tx("x_dash"), tx("x_dash")])
		else:
			var row := P07TrialGuard.shield_row(String(state["sample"]), uid)
			cells.append("%s · %s" % [shield(uid), num(int(row.get("value", 0)))])
			match String(p["role"]):
				P07TrialGuard.R_MAIN:
					cells.append_array([tx("r_main"), num(int(p["part"]))])
				P07TrialGuard.R_SECOND:
					if marcus:
						cells.append_array([tx("r_second"), tx("x_part") % [num(int(p["value"])), num(int(p["part"]))]])
					else:
						cells.append_array([tx("r_second_off"), "0"])
				_:
					cells.append_array([tx("r_dropped") % why_text(String(p["why"])), "0"])
		out.append(cells)
	return out


func why_text(why: String) -> String:
	return tx("not_shield") if why == "not_shield" else G.text(why, UiText.lang)


func group_line() -> String:
	var g: Dictionary = live()["guard"]
	if int(g["main"]) < 0:
		return tx("l_group_none")
	if not bool(g["on"]):
		return tx("l_group_plain") % num(int(g["group"]))
	if (g["seconds"] as Array).is_empty():
		return tx("l_group_one") % num(int(g["group"]))
	var parts: PackedStringArray = []
	for x in g["seconds"]:
		parts.append(num(int(x["value"])))
	return tx("l_group") % [num(int(g["main_value"])), tx("x_plus").join(parts), num(int(g["group"]))]


func other_line() -> String:
	var g: Dictionary = live()["guard"]
	if int(g["other_value"]) <= 0:
		return tx("l_other_none")
	return tx("l_other") % [source_name(g), num(int(g["other_value"]))]


func source_name(g: Dictionary) -> String:
	if int(g["other_uid"]) == P07TrialGuard.PIECE_UID:
		return "%s · %s" % [_kind(String(g["other_kind"])), piece_name()]
	if StringName(g["other_id"]) == P07TrialGuard.OTHER_ID:
		return tx("o_made") % _kind(String(g["other_kind"]))
	return _kind(String(g["other_kind"]))


func win_line() -> String:
	var g: Dictionary = live()["guard"]
	match String(g["win_from"]):
		G.WIN_GROUP:
			return tx("l_win_group") % [num(int(g["win"])), shield(int(g["main"]))]
		G.WIN_OTHER:
			if int(g["other_value"]) == int(g["group"]):
				return tx("l_win_tie") % [source_name(g), num(int(g["win"]))]
			return tx("l_win_other") % [source_name(g), num(int(g["win"]))]
	return tx("l_win_none")


## The same choice under the other rule (another character for Marcus, Marcus for another character)
func rule_line() -> String:
	var r := live()
	if String(r["ch"]) == P07TrialGuard.MARCUS:
		return tx("l_plain") % num(int(r["plain"]["win"]))
	return tx("l_marcus") % num(int(r["marcus"]["win"]))


func gap_text(gap: String) -> String:
	return tx("gap_low") % num(P07TrialGuard.NEED) if gap == P07TrialGuard.G_LOW else tx("gap_" + gap)


func verdict_line() -> String:
	if result.is_empty():
		return ""
	if not goal_open:
		return tx("v_folded")
	var r: Dictionary = result["look"]
	if String(r["ch"]) != P07TrialGuard.MARCUS:
		return tx("v_other") % num(int(r["guard"]["win"]))
	if bool(r["met"]):
		var free: PackedStringArray = []
		for i in r["empty"]:
			free.append(tx("v_place") % (int(i) + 1))
		return tx("v_met") % [tx("x_and").join(free), num(int(r["guard"]["win"])), num(P07TrialGuard.NEED)]
	var gaps: PackedStringArray = []
	for gp in r["gaps"]:
		gaps.append(gap_text(String(gp)))
	return tx("v_miss") % tx("x_sep").join(gaps)


func _role_word(role: String) -> String:
	match role:
		P07TrialGuard.R_MAIN:
			return tx("w_main")
		P07TrialGuard.R_SECOND:
			return tx("w_second")
	return tx("w_other")


## What the confirmed choice changed against all three on
func compare_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var c: Dictionary = result["compare"]
	out.append(tx("c_head"))
	out.append(tx("c_group") % [num(int(c["group"][0])), num(int(c["group"][1]))])
	out.append(tx("c_win") % [num(int(c["win"][0])), num(int(c["win"][1]))])
	var mb := int(c["main"][0])
	var ma := int(c["main"][1])
	if bool(c["same_main"]):
		out.append(tx("c_main_same") % (shield(ma) if ma > 0 else tx("x_none")))
	else:
		out.append(tx("c_main") % [shield(mb) if mb > 0 else tx("x_none"), shield(ma) if ma > 0 else tx("x_none")])
	var free: PackedStringArray = []
	for i in c["freed"]:
		free.append(tx("v_place") % (int(i) + 1))
	out.append(tx("c_freed") % tx("x_and").join(free) if not free.is_empty() else tx("c_freed_none"))
	for f in c["removed"]:
		out.append(tx("c_removed") % [shield(int(f["uid"])), _role_word(String(f["role"])), num(int(f["part"]))])
	for f in c["stopped"]:
		out.append(tx("c_stopped") % [shield(int(f["uid"])), int(f["at"]) + 1, _role_word(String(f["role"])), num(int(f["part"]))])
	for d in c["dups"]:
		out.append(tx("c_dup") % [shield(int(d["uid"])), int(d["at"]) + 1])
	for m in c["moved"]:
		out.append(tx("c_moved") % [shield(int(m["uid"])), int(m["from"]) + 1, int(m["to"]) + 1])
	var lost := int(c["lost"])
	if lost > 0:
		out.append(tx("c_lost") % num(lost))
	elif lost < 0:
		out.append(tx("c_gained") % num(-lost))
	else:
		out.append(tx("c_same"))
	return out


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty() or hint_level <= 0:
		return out
	var hs := P07TrialGuard.hint(result["look"], hint_level)
	for h in hs:
		var lv := int(h["level"])
		out.append((tx("h_n") % [lv, P07TrialGuard.HINT_MAX]) + hint_text(h))
	return out


func hint_text(h: Dictionary) -> String:
	match String(h["key"]):
		"room":
			return tx("h_room_off") if int(h["off"]) > 0 else tx("h_room")
		"guard":
			return tx("h_guard")
		"shield":
			return tx("h_shield")
		"source":
			var g: Dictionary = result["look"]["guard"]
			return tx("h_source") % [source_name(g), num(int(h["other"])), num(int(h["group"]))]
		"value":
			return tx("h_value") % [num(int(h["group"])), num(int(h["need"]))]
		"main":
			return tx("h_main") % [shield(int(h["uid"])), num(int(h["value"]))]
		"seconds":
			if not bool(h["on"]):
				return tx("h_seconds_off")
			var xs: Array = h["seconds"]
			if xs.is_empty():
				return tx("h_seconds_none")
			if xs.size() == 1:
				return tx("h_second_one") % [num(int(h["sum"])), num(int(h["part"]))]
			var parts: PackedStringArray = []
			for x in xs:
				parts.append(num(int(x["value"])))
			return tx("h_seconds") % [tx("x_plus").join(parts), num(int(h["sum"])), num(int(h["part"]))]
		"tie":
			if int(h["other"]) == int(h["group"]):
				return tx("h_tie") % [num(int(h["group"])), num(int(h["other"]))]
			return tx("h_tie_more") % [num(int(h["other"])), num(int(h["group"]))]
		"off_place":
			var names: PackedStringArray = []
			for uid in h["uids"]:
				names.append(shield(int(uid)))
			return tx("h_off_place") % tx("x_and").join(names)
	return String(h["key"])


## Every line on the left / right, in order (grid cells joined by " | " per row is not kept: one cell per line)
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _key(flow: HFlowContainer, text: String, cb: Callable, off: bool = false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.disabled = off
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	take_keys.clear()
	off_keys.clear()
	put_keys.clear()
	swap_keys.clear()
	ch_keys.clear()
	var sample := String(state["sample"])
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07TrialGuard.ORDER:
		var at := String(s)
		sample_keys[at] = _chip(samples, tx("s_" + at), at == sample, func(): pick_sample(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("r_rule"), 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal") % num(P07TrialGuard.NEED), 16, GOLD)
	_line_in(_list, tx("g_places"), 17, GOLD)
	for i in (state["places"] as Array).size():
		var at := i
		var uid := int(state["places"][i])
		_line_in(_list, place_line(i), 15, INK if uid != 0 else DIM)
		if uid != 0:
			var keys := _flow(_list, "Place%d" % (i + 1))
			take_keys[at] = _key(keys, tx("k_take"), func(): take_off(at))
			off_keys[at] = _key(keys, tx("k_on") if (state["off"] as Array).has(uid) else tx("k_off"), func(): toggle_off(at))
	_line_in(_list, tx("g_spares"), 17, GOLD)
	var spares := P07TrialGuard.spares(state)
	if spares.is_empty():
		_line_in(_list, tx("e_spares"), 15, DIM)
	else:
		var sk := _flow(_list, "Spares")
		var room := not P07TrialGuard.empty_places(state).is_empty()
		for uid in spares:
			var u := int(uid)
			put_keys[u] = _key(sk, tx("k_put") % shield(u), func(): put_back(u), not room)
	_line_in(_list, tx("g_swap"), 17, GOLD)
	var sw := _flow(_list, "Swaps")
	for pair in SWAPS:
		var a := int(pair[0])
		var b := int(pair[1])
		swap_keys["%d%d" % [a, b]] = _key(sw, tx("k_swap") % [a + 1, b + 1], func(): swap_places(a, b))
	_line_in(_list, tx("g_ch"), 17, GOLD)
	var chs := _flow(_list, "Character")
	for ch in [P07TrialGuard.MARCUS, P07TrialGuard.OTHER_CH]:
		var c := String(ch)
		ch_keys[c] = _chip(chs, tx("c_marcus") if c == P07TrialGuard.MARCUS else tx("c_other"), c == String(state["ch"]), func(): pick_ch(c))
	less_key = null
	more_key = null
	if sample == P07TrialGuard.S_TIED:
		_line_in(_list, tx("g_other") % num(int(state["other"])), 17, GOLD)
		var st := _flow(_list, "Other")
		var points := other_points()
		less_key = _key(st, tx("k_less"), func(): step_other(-1), points <= P07TrialGuard.OTHER_MIN)
		more_key = _key(st, tx("k_more"), func(): step_other(1), points >= P07TrialGuard.OTHER_MAX)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(result["look"]["met"]) and goal_open else GOLD)
	_grid = UiTheme.grid(4, 8)
	_grid.name = "Table"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_grid)
	for head in ["t_place", "t_shield", "t_role", "t_adds"]:
		_cell(tx(head), GOLD, 15, head != "t_place")
	for r in table_rows():
		for i in (r as Array).size():
			_cell(String(r[i]), DIM if i == 0 else INK, 15, i != 0)
	_line_in(_right, group_line(), 15, INK)
	_line_in(_right, other_line(), 15, INK)
	_line_in(_right, win_line(), 16, GOLD)
	_line_in(_right, rule_line(), 14, DIM)
	if result.is_empty():
		_line_in(_right, tx("e_confirm"), 15, DIM)
	for line in compare_lines():
		_line_in(_right, line, 15, INK)
	for line in hint_lines():
		_line_in(_right, line, 15, INK)


## A table cell; the first column ([param wide] false) keeps a set width, the others share the rest
func _cell(text: String, ink: Color, px: int, wide: bool = true) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	label.custom_minimum_size.x = 1.0 if wide else FIRST_COL
	UiTheme.label(label, px, ink)
	label.text = text
	_grid.add_child(label)
	return label


func _refresh_keys() -> void:
	if confirm_key == null:
		return
	undo_key.disabled = history.is_empty()
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	scroll_of(_right).scroll_vertical = 0     # results start at the top
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := scroll_of(_list)
	if is_instance_valid(_anchor) and _anchor.is_inside_tree():
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
	if is_instance_valid(_reveal) and _reveal.is_inside_tree():
		scroll_of(_right).ensure_control_visible(_reveal)
#endregion
