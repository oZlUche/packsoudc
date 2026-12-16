## P07-L2-01 hunt split practice window. Marked "practice only". Left: the foe (two borrowed comparisons with written
## hits, six practice foes fought for real), what can be taken apart; the original (the recommendation or one target
## picked by hand; Exposed only as the fallback when nothing else is there); the split (two different targets the foe
## has, first and then, with [Swap]); a foe with one target says so and still practises the original. Right, after
## [Fight both]: the same foe once each way, by time: each stage's point, target, before and after with its unit,
## the points that counted and the hits that did not (by reason), how the fight ended, the after-fight line with each
## target apart ("armor −10, recovery −1/s"), the hint after the first stage and whether the split found something.
## Keys: [Fight both], [Start over], [Back]. Nothing is saved; the real foe's state is never written. Opened by
## tools/p07/p07_hunt_split.gd and tests only.
class_name P07HuntSplitWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
## Hits not counted, in the order they are listed
const NOT_COUNTED: Array[String] = [P07HuntSplit.H_ZERO, P07HuntSplit.H_DOT, P07HuntSplit.H_EXTRA, P07HuntSplit.H_CANCELLED,
	P07HuntSplit.H_GAP, P07HuntSplit.H_NO_ITEM, P07HuntSplit.H_DEAD]

const TEXT := {
	"title": {"zh": "狩猎 · 分标（演练）", "en": "Hunt · split the target (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与数值只供演练", "en": "Practice only, does not affect a real run · foes and numbers for the practice only"},
	# foes
	"s_a1": {"zh": "借物对照：甲足", "en": "Borrowed: full armor"},
	"s_a1_bare": {"zh": "借物对照：甲已空", "en": "Borrowed: no armor left"},
	"s_armored": {"zh": "带甲会回血的弓手", "en": "Armored archer who heals"},
	"s_regen_tempo": {"zh": "会回血的弓手", "en": "Archer who heals"},
	"s_close": {"zh": "残血会回血的弓手", "en": "Worn archer who heals"},
	"s_short": {"zh": "一碰就倒的弓手", "en": "Frail archer"},
	"s_tempo_only": {"zh": "只会射箭的弓手", "en": "Archer, nothing else"},
	"s_dummy": {"zh": "木桩", "en": "Dummy"},
	"g_foe": {"zh": "对手", "en": "Foe"},
	"f_hp": {"zh": "生命 %s", "en": "Health %s"},
	"f_armor": {"zh": "护甲 %s/%s", "en": "armor %s/%s"},
	"f_regen": {"zh": "恢复 %s/秒", "en": "recovery %s/s"},
	"f_rules": {"zh": "会出手", "en": "attacks"},
	"f_nothing": {"zh": "没有可拆的本领", "en": "nothing to take apart"},
	"f_borrowed": {"zh": "构造：只放你的 %d 下有效命中，每 %s 秒一下；不算吸收，对手不出手", "en": "Constructed: only your %d effective hits, one every %s s; nothing absorbed, the foe never strikes"},
	"f_can": {"zh": "能拆：%s", "en": "Can take apart: %s"},
	# targets
	"t_armor": {"zh": "护甲", "en": "Armor"},
	"t_regen": {"zh": "恢复", "en": "Recovery"},
	"t_tempo": {"zh": "攻击节奏", "en": "Attack tempo"},
	"t_exposed": {"zh": "暴露", "en": "Exposed"},
	# hint short names
	"m_armor": {"zh": "甲", "en": "Armor"},
	"m_regen": {"zh": "恢复", "en": "recovery"},
	"m_tempo": {"zh": "节奏", "en": "tempo"},
	"m_exposed": {"zh": "暴露", "en": "Exposed"},
	# choices
	"g_single": {"zh": "原版：专拆一项", "en": "Original: one target"},
	"k_rec": {"zh": "推荐：%s", "en": "Recommended: %s"},
	"n_exposed": {"zh": "什么都拆不了：只能暴露（原兜底）", "en": "Nothing to take apart: Exposed only (the original fallback)"},
	"g_split": {"zh": "分标：削弱两项", "en": "Split: weaken two"},
	"g_first": {"zh": "先拆", "en": "First"},
	"g_then": {"zh": "再拆", "en": "Then"},
	"k_swap": {"zh": "交换先后", "en": "Swap"},
	"r_stage1": {"zh": "第 %d 点：先拆的一项削弱 %d%%（与原版相同）", "en": "Point %d: the first target −%d%% (as the original)"},
	"r_stage2": {"zh": "第 %d 点：原版把它加深到 %d%%；分标改为再拆的一项削弱 %d%%", "en": "Point %d: the original deepens it to %d%%; a split takes %d%% off the second target instead"},
	"r_gone": {"zh": "到第二档时再拆的一项已经不在：照原版加深，不会两头拿", "en": "If the second target is gone by then: the original deepening, never both"},
	"n_one": {"zh": "这名对手没有第二种可拆的本领。", "en": "This foe has no second strength to take apart."},
	"n_look": {"zh": "换看有护甲又能恢复的目标。", "en": "Look for a foe with armor that also recovers."},
	"n_still": {"zh": "照原版练：只拆%s", "en": "Practise the original: %s only"},
	# keys
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	# report
	"e_none": {"zh": "还没打：选好两边，点【打一场对照】，同一名对手两种打法各来一场", "en": "Not fought yet: choose both sides and press Fight both; the same foe, once each way"},
	"h_single": {"zh": "原版 · 专拆%s", "en": "Original · %s only"},
	"h_split": {"zh": "分标 · 先%s后%s", "en": "Split · %s, then %s"},
	"h_no_split": {"zh": "分标：%s，照原版", "en": "Split: %s; the original instead"},
	"x_no_split": {"zh": "没选再拆的一项", "en": "no second target chosen"},
	"x_same_target": {"zh": "两项是同一个", "en": "the same target twice"},
	"x_not_splittable": {"zh": "暴露不能分标", "en": "Exposed cannot be split"},
	"x_primary_missing": {"zh": "对手没有先拆的那项", "en": "the foe lacks the first target"},
	"x_secondary_missing": {"zh": "对手没有再拆的那项", "en": "the foe lacks the second target"},
	"st_line": {"zh": "%s 秒 · 第 %d 点 · %s：%s %s → %s", "en": "%s s · point %d · %s: %s %s → %s"},
	"k_stage1": {"zh": "第一档", "en": "stage 1"},
	"k_original": {"zh": "第二档加深", "en": "stage 2, deeper"},
	"k_replace": {"zh": "第二档改拆", "en": "stage 2, switched"},
	# QA-Hunt-Split（验收 hunt-events 用语）：没少写「本档未削减」，空甲沿用已定的空甲句
	"st_nothing": {"zh": "（本档未削减）", "en": " (No reduction this stage.)"},
	"st_armor_empty": {"zh": "（护甲已空，本档未削减）", "en": " (Armor depleted. No armor removed this stage.)"},
	"st_gone": {"zh": "（再拆的一项已经不在，照原版）", "en": " (the second target was gone: the original)"},
	"st_none": {"zh": "一档都没到", "en": "No stage reached"},
	"u_regen": {"zh": "%s/秒", "en": "%s/s"},
	"u_tempo": {"zh": "【减速】×%d", "en": "Slow ×%d"},
	"u_exposed": {"zh": "【易伤】×%d", "en": "Vulnerable ×%d"},
	"p_counted": {"zh": "有效命中 %d 点", "en": "%d effective hits"},
	"p_not": {"zh": "不算点：%s", "en": "Not counted: %s"},
	"w_zero": {"zh": "没掉血 %d 下", "en": "%d cost no Health"},
	"w_dot": {"zh": "持续伤害 %d 下", "en": "%d over time"},
	"w_extra": {"zh": "追加 %d 下", "en": "%d extra"},
	"w_cancelled": {"zh": "被取消 %d 下", "en": "%d cancelled"},
	"w_gap": {"zh": "太快 %d 下", "en": "%d too soon"},
	"w_no_item": {"zh": "没有物品 %d 下", "en": "%d with no item"},
	"w_foe_dead": {"zh": "倒下以后 %d 下", "en": "%d after the fall"},
	"o_foe_down": {"zh": "第 %s 秒对手倒下 · 你剩生命 %s", "en": "Foe down at %s s · you have %s Health"},
	"o_me_down": {"zh": "第 %s 秒你倒下 · 对手剩生命 %s", "en": "You fall at %s s · the foe has %s Health"},
	"o_time": {"zh": "打满 %s 秒 · 对手剩生命 %s · 你剩生命 %s", "en": "Full %s s · the foe has %s Health · you have %s"},
	"o_borrowed": {"zh": "构造：%d 下命中，对手不出手", "en": "Constructed: %d hits, the foe never strikes"},
	"sum_line": {"zh": "战后：%s", "en": "After the fight: %s"},
	"sum_none": {"zh": "什么都没少", "en": "nothing lost"},
	"c_armor": {"zh": "护甲 −%s", "en": "armor −%s"},
	"c_regen": {"zh": "恢复 −%s/秒", "en": "recovery −%s/s"},
	"c_tempo": {"zh": "【减速】×%d", "en": "Slow ×%d"},
	"c_exposed": {"zh": "【易伤】×%d", "en": "Vulnerable ×%d"},
	"c_next": {"zh": "%s已拆一层。下一层可改拆%s。", "en": "%s is down one layer. The next layer could go to %s."},
	# QA-Hunt-Split：演练只说满足发现条件，不说已发现、已收藏（草稿，待 Codex 定）
	"v_found": {"zh": "本次演练满足发现条件：第 %d 点真的削弱了%s", "en": "This practice meets the discovery condition: point %d really weakened %s"},
	"v_empty": {"zh": "第二档改拆%s，本档未削减：不满足发现条件", "en": "Stage 2 switched to %s. No reduction this stage: the discovery condition is not met"},
	"v_gone": {"zh": "到第二档时%s已经不在：照原版加深，没有两头拿", "en": "%s was gone by stage 2: the original deepening, never both"},
	"v_short": {"zh": "这一战没到第二档就结束了：分标和原版一样", "en": "The fight ended before stage 2: the split is the same as the original"},
}

## The foe chosen and the choices on both sides ("" single = the recommendation)
var scene := P07HuntSplitPractice.SCENE_A1
var single: StringName = &""
var first: StringName = &""
var then: StringName = &""
## The last {single, split} of [method fight] ({} = not fought)
var result: Dictionary = {}
var scene_keys: Dictionary = {}
var single_keys: Dictionary = {}
var first_keys: Dictionary = {}
var then_keys: Dictionary = {}
var swap_key: Button = null
var fight_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _par: Dictionary = {}
var _facts: Dictionary = {}
var _closed := false
## After a refresh the choice column stays where it was, or follows the key just pressed, for a few frames (the new
## rows are laid out a frame later)
var _follow := 0
var _anchor: Control = null
var _keep_left := 0


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at foe [param at]
static func open(host: Node, at: String = P07HuntSplitPractice.SCENE_A1) -> P07HuntSplitWindow:
	if host == null:
		return null
	var w := P07HuntSplitWindow.new()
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
	_par = P07HuntSplit.params()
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
	_right = _column(bg, "Fights", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	fight_key = UiTheme.make_stone_button(tx("k_fight"), fight)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [fight_key, restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	pick_scene(at)
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
## The targets the foe has that a split may name
func targets() -> Array[StringName]:
	return P07HuntSplit.targets(_facts)


## Choose the foe: both sides back to their first choice (the recommendation; the first two targets), nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if at in P07HuntSplitPractice.ALL_SCENES else P07HuntSplitPractice.SCENE_A1
	_facts = P07HuntSplitPractice.foe_facts(scene)
	single = &""
	var ts := targets()
	first = ts[0] if ts.size() >= 2 else &""
	then = ts[1] if ts.size() >= 2 else &""
	result = {}
	_refresh()
	_keep_left = 0


## The original's target ("" = the recommendation)
func pick_single(m: StringName) -> void:
	if _closed:
		return
	single = m
	result = {}
	_refresh()
	_anchor = single_keys.get(m, null)


## The split's first target; picking the one named second swaps them
func pick_first(m: StringName) -> void:
	if _closed or not (m in targets()):
		return
	if m == then:
		then = first
	first = m
	result = {}
	_refresh()
	_anchor = first_keys.get(m, null)


## The split's second target; picking the one named first swaps them
func pick_then(m: StringName) -> void:
	if _closed or not (m in targets()):
		return
	if m == first:
		first = then
	then = m
	result = {}
	_refresh()
	_anchor = then_keys.get(m, null)


func swap() -> void:
	if _closed or first == &"" or then == &"":
		return
	var was := first
	first = then
	then = was
	result = {}
	_refresh()
	_anchor = swap_key


## [Fight both]: the original and the split on the same foe (practice copies)
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07HuntSplitPractice.compare(scene, single, first, then)
	_refresh()
	return result


func restart() -> void:
	if _closed:
		return
	pick_scene(scene)


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func target_name(m: StringName) -> String:
	return tx("t_" + String(m))


static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return "%.1f" % StatMath.to_float(fp)


## A target's value with its unit
func value_of(m: StringName, v: int) -> String:
	match m:
		P07HuntSplit.ARMOR:
			return num(v)
		P07HuntSplit.REGEN:
			return tx("u_regen") % num(v)
		P07HuntSplit.TEMPO:
			return tx("u_tempo") % v
	return tx("u_exposed") % v


func facts_line() -> String:
	if P07HuntSplitPractice.is_borrowed(scene):
		var parts := [tx("f_armor") % [num(int(_facts["armor"])), num(int(_facts["armor_max"]))], tx("f_regen") % num(int(_facts["regen"])), tx("f_rules")]
		return " · ".join(PackedStringArray(parts))
	var out: PackedStringArray = [tx("f_hp") % num(StatMath.from_float(P07HuntSplitPractice.foe_hp(scene)))]
	if int(_facts.get("armor_max", 0)) > 0:
		out.append(tx("f_armor") % [num(int(_facts["armor"])), num(int(_facts["armor_max"]))])
	if int(_facts.get("regen", 0)) > 0:
		out.append(tx("f_regen") % num(int(_facts["regen"])))
	if int(_facts.get("rules", 0)) > 0:
		out.append(tx("f_rules"))
	return " · ".join(out)


func can_line() -> String:
	var ts := targets()
	if ts.is_empty():
		return tx("f_can") % tx("f_nothing")
	var names: PackedStringArray = []
	for m in ts:
		names.append(target_name(m))
	return tx("f_can") % _sep().join(names)


func _sep() -> String:
	return "、" if UiText.lang == "zh" else ", "


func _join(parts: Array) -> String:
	return ("，" if UiText.lang == "zh" else ", ").join(PackedStringArray(parts))


## The stage lines of one run, by time
func stage_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for raw in r.get("stages", []):
		var s := raw as Dictionary
		var m := StringName(String(s["target"]))
		var line := tx("st_line") % [secs(int(s["t"])), int(s["pt"]), tx("k_" + String(s["kind"])), target_name(m), value_of(m, int(s["from"])), value_of(m, int(s["to"]))]
		if int(s["from"]) == int(s["to"]):
			line += tx("st_armor_empty") if m == P07HuntSplit.ARMOR and int(s["from"]) <= 0 else tx("st_nothing")
		if String(s["why"]) == P07HuntSplit.W_GONE:
			line += tx("st_gone")
		out.append(line)
	if out.is_empty():
		out.append(tx("st_none"))
	return out


## Points counted and the hits that were not, by reason (the foe's own hits left out)
func point_lines(r: Dictionary) -> Array[String]:
	var counts := {}
	var pts := 0
	for raw in r.get("hits", []):
		var why := String((raw as Dictionary)["why"])
		if why == P07HuntSplit.H_POINT:
			pts += 1
		elif why != P07HuntSplit.H_NOT_MINE:
			counts[why] = int(counts.get(why, 0)) + 1
	var out: Array[String] = [tx("p_counted") % pts]
	var parts: Array = []
	for why in NOT_COUNTED:
		if int(counts.get(why, 0)) > 0:
			parts.append(tx("w_" + why) % int(counts[why]))
	if not parts.is_empty():
		out.append(tx("p_not") % _sep().join(PackedStringArray(parts)))
	return out


func end_line(r: Dictionary) -> String:
	if bool(r.get("constructed", false)):
		return tx("o_borrowed") % (r.get("hits", []) as Array).size()
	match int(r.get("winner", -1)):
		0:
			return tx("o_foe_down") % [secs(int(r["end"])), num(int(r["me_hp"]))]
		1:
			return tx("o_me_down") % [secs(int(r["end"])), num(int(r["foe_hp"]))]
	return tx("o_time") % [secs(int(r["end"])), num(maxi(0, int(r["foe_hp"]))), num(int(r["me_hp"]))]


## The after-fight line: each target that really lost something, apart, never added up
func summary_line(r: Dictionary) -> String:
	var parts: Array = []
	var cuts: Dictionary = r.get("cuts", {})
	for m in HuntDismantle.MARKS:
		if not cuts.has(String(m)):
			continue
		var pair: Array = cuts[String(m)]
		var lost := int(pair[1]) - int(pair[0]) if m in [P07HuntSplit.TEMPO, P07HuntSplit.EXPOSED] else int(pair[0]) - int(pair[1])
		if lost <= 0:
			continue
		match m:
			P07HuntSplit.ARMOR:
				parts.append(tx("c_armor") % num(lost))
			P07HuntSplit.REGEN:
				parts.append(tx("c_regen") % num(lost))
			P07HuntSplit.TEMPO:
				parts.append(tx("c_tempo") % lost)
			P07HuntSplit.EXPOSED:
				parts.append(tx("c_exposed") % lost)
	return tx("sum_line") % (_join(parts) if not parts.is_empty() else tx("sum_none"))


## The hint after the original's first stage: another target to try, or that there is none
func hint_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var stages: Array = r.get("stages", [])
	if stages.is_empty():
		return out
	var on := StringName(String((stages[0] as Dictionary)["target"]))
	var other: StringName = &""
	for m in targets():
		if m != on:
			other = m
			break
	if other != &"":
		out.append(tx("c_next") % [tx("m_" + String(on)), tx("m_" + String(other))])
	else:
		out.append(tx("n_one"))
		out.append(tx("n_look"))
	return out


## What the split found (or why not)
func verdict_line(r: Dictionary) -> String:
	var stages: Array = r.get("stages", [])
	var two := stages.filter(func(row) -> bool: return int((row as Dictionary)["stage"]) == 2)
	if two.is_empty():
		return tx("v_short") if not stages.is_empty() else ""
	var s := two[0] as Dictionary
	var m := StringName(String(s["target"]))
	if String(s["why"]) == P07HuntSplit.W_GONE:
		return tx("v_gone") % target_name(StringName(String((r.get("plan", {}) as Dictionary).get("secondary", ""))))
	if bool(r.get("discovered", false)):
		return tx("v_found") % [int(s["pt"]), target_name(m)]
	return tx("v_empty") % target_name(m)


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


func _text_of(box: Node) -> String:
	var parts: PackedStringArray = []
	if box == null:
		return ""
	for c in box.get_children():
		if c is Label:
			parts.append((c as Label).text)
		elif c is Button:
			parts.append((c as Button).text)
		else:
			parts.append(_text_of(c))
	return "\n".join(parts)
#endregion


#region layout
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


## A row's name at the start of a flow of keys
func _tag_in(flow: HFlowContainer, text: String) -> Label:
	var label := Label.new()
	UiTheme.label(label, 15, INK)
	label.text = text
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_child(label)
	return label


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	scene_keys.clear()
	single_keys.clear()
	first_keys.clear()
	then_keys.clear()
	swap_key = null
	_line_in(_list, tx("g_foe"), 17, GOLD)
	var foes := _flow(_list, "Foes")
	for s in P07HuntSplitPractice.ALL_SCENES:
		var at := s
		scene_keys[s] = _chip(foes, tx("s_" + s), s == scene, func(): pick_scene(at))
	_line_in(_list, facts_line(), 15, INK)
	if P07HuntSplitPractice.is_borrowed(scene):
		_line_in(_list, tx("f_borrowed") % [P07HuntSplitPractice.BORROWED_HITS, num(StatMath.from_float(P07HuntSplitPractice.BORROWED_STEP))], 14, DIM)
	_line_in(_list, can_line(), 15, INK)
	var ts := targets()
	_line_in(_list, tx("g_single"), 17, GOLD)
	var row := _flow(_list, "Single")
	single_keys[&""] = _chip(row, tx("k_rec") % target_name(P07HuntSplit.recommended(_facts)), single == &"", func(): pick_single(&""))
	for m in ts:
		var mark := m
		single_keys[m] = _chip(row, target_name(m), single == m, func(): pick_single(mark))
	if ts.is_empty():
		_line_in(_list, tx("n_exposed"), 14, DIM)
	_line_in(_list, tx("g_split"), 17, GOLD)
	if ts.size() < 2:
		_line_in(_list, tx("n_one"), 15, INK)
		_line_in(_list, tx("n_look"), 15, INK)
		var on := single if single != &"" else P07HuntSplit.recommended(_facts)
		_line_in(_list, tx("n_still") % target_name(on), 14, DIM)
		return
	var a := _flow(_list, "First")
	_tag_in(a, tx("g_first"))
	for m in ts:
		var mark := m
		first_keys[m] = _chip(a, target_name(m), first == m, func(): pick_first(mark))
	var b := _flow(_list, "Then")
	_tag_in(b, tx("g_then"))
	for m in ts:
		var mark := m
		then_keys[m] = _chip(b, target_name(m), then == m, func(): pick_then(mark))
	swap_key = UiTheme.make_stone_button(tx("k_swap"), swap)
	b.add_child(swap_key)
	_line_in(_list, tx("r_stage1") % [int(_par["stage1"]), int(_par["weaken1"])], 14, DIM)
	_line_in(_list, tx("r_stage2") % [int(_par["stage2"]), int(_par["weaken2"]), P07HuntSplit.stage_total(_par, then, 1)], 14, DIM)
	_line_in(_list, tx("r_gone"), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	var one: Dictionary = result["single"]
	var two: Dictionary = result["split"]
	_line_in(_right, tx("h_single") % target_name(StringName(String(one["plan"].get("primary", "")))), 17, GOLD)
	for line in stage_lines(one):
		_line_in(_right, line, 15, INK)
	for line in point_lines(one):
		_line_in(_right, line, 14, DIM)
	if not bool(one.get("constructed", false)):
		_line_in(_right, end_line(one), 15, INK)
	_line_in(_right, summary_line(one), 16, GOLD)
	for line in hint_lines(one):
		_line_in(_right, line, 15, INK)
	var p: Dictionary = two["plan"]
	if not bool(p.get("split", false)):
		if targets().size() >= 2:     # (one target: the hint above says so already)
			_line_in(_right, tx("h_no_split") % tx("x_" + String(p.get("reason", P07HuntSplit.P_NONE))), 17, GOLD)
		return
	_line_in(_right, tx("h_split") % [target_name(StringName(String(p["primary"]))), target_name(StringName(String(p["secondary"])))], 17, GOLD)
	for line in stage_lines(two):
		_line_in(_right, line, 15, INK)
	for line in point_lines(two):
		_line_in(_right, line, 14, DIM)
	if not bool(two.get("constructed", false)):
		_line_in(_right, end_line(two), 15, INK)
	_line_in(_right, summary_line(two), 16, GOLD)
	var verdict := verdict_line(two)
	if verdict != "":
		_line_in(_right, verdict, 16, GOLD)


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	_refresh_list()
	_refresh_right()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0     # results start at the top
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := _list.get_parent() as ScrollContainer
	if is_instance_valid(_anchor) and _anchor.is_inside_tree():
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
