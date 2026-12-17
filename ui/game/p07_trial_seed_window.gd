## P07-T13 gardener window ("吃掉两份，留下三种"). Marked "practice only", a fixed search sample. Left: the card
## (06P2 held or not), the known start, every piece as a key (name, where it came from, the chapter, carried or eaten,
## counting or why not; two pears of the same name are two keys); pressing one picks it and shows a preview only (the
## shield before and after, the seeds before and after, or why it cannot be eaten); [Eat it] eats it with the real
## rule, [Cancel] drops the pick. Below, the boundary keys (search n3, search n2, end the chapter). [Try it] opens the
## goal. Right: the kinds that count now with their reason, the shield now and as the real fight gives it, the seeds
## kept, the same acts with and without the card side by side (the shield after each), what was eaten, then (goal
## open) met or what is missing. [Hint] adds one level (what is missing; then the two pears and this chapter's
## order). [Retry] the same start, [Undo] the last act, [Back] (focus goes back to the opener). Nothing is saved.
class_name P07TrialSeedWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_seed.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 596, 586)
const REPORT_RECT := Rect2(636, 60, 522, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "花匠 · 吃掉两份，留下三种（演练）", "en": "Gardener · eat two, keep three (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 固定搜索样本", "en": "Practice only · no score, reward or discovery · a fixed search sample"},
	"g_card": {"zh": "持牌", "en": "Card"},
	"k_card_on": {"zh": "持%s", "en": "Hold %s"},
	"k_card_off": {"zh": "不持牌", "en": "No card"},
	"known": {"zh": "已知：这是固定搜索样本。第一章只搜了自然点 %s，亲手采到大南瓜、红果串、山梨；开局另有自带黑豆、自带蜜柚和别人送的山梨。下一战的临时盾按在计的作物种类，每种 %s 点。",
		"en": "Known: a fixed search sample. In chapter one only the natural point %s was searched: a big pumpkin, a red berry cluster and a mountain pear picked by hand; you also brought a black bean and a honey pomelo, and were given a mountain pear. The next fight's temporary shield is %s a counting crop kind."},
	"rule": {"zh": "%s：本章在计的作物被吃掉或下锅时，前两种留下种类（不生成物品），之后仍按在计算。", "en": "%s: when a counting crop is eaten or cooked this chapter, the first two kinds keep their seed (no item is made) and still count."},
	"g_pieces": {"zh": "手里和吃掉的（点一下只预览）", "en": "In hand and eaten (a press only previews)"},
	"piece": {"zh": "#%s %s · %s · 第 %s 章 · %s", "en": "#%s %s · %s · ch%s · %s"},
	"src_natural": {"zh": "亲采", "en": "picked"},
	"src_plain": {"zh": "亲搜", "en": "searched"},
	"src_own": {"zh": "自带", "en": "brought"},
	"src_gift": {"zh": "赠送", "en": "gift"},
	"src_shop": {"zh": "买的", "en": "bought"},
	"src_made": {"zh": "做的", "en": "made"},
	"st_counts": {"zh": "在计", "en": "counts"},
	"st_eaten": {"zh": "已吃", "en": "eaten"},
	"st_held": {"zh": "还在手里", "en": "still carried"},
	"st_gone": {"zh": "不在手", "en": "gone"},
	"st_not": {"zh": "不计", "en": "uncounted"},
	"pv": {"zh": "预览 #%s %s（%s）：%s；盾 %s → %s；留籽 %s → %s", "en": "Preview #%s %s (%s): %s; shield %s → %s; seeds %s → %s"},
	"pv_counted": {"zh": "现在在计", "en": "counting now"},
	"pv_not": {"zh": "现在不计", "en": "not counting now"},
	"pv_no": {"zh": "预览 #%s %s：%s", "en": "Preview #%s %s: %s"},
	"k_eat": {"zh": "吃下", "en": "Eat it"},
	"k_cancel": {"zh": "取消", "en": "Cancel"},
	"g_more": {"zh": "边界", "en": "Boundaries"},
	"k_search": {"zh": "再搜 %s", "en": "Search %s"},
	"k_end": {"zh": "结束本章", "en": "End the chapter"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：依次生吃两种不同的本章亲采作物，留下两种籽，再加仍带着的大南瓜共三种，下一战盾仍是 %s。两种顺序都算。",
		"en": "Goal: eat raw two different crops picked this chapter, keep two seeds, and with the big pumpkin still carried have three kinds: the next fight's shield stays %s. Either order counts."},
	"k_retry": {"zh": "原条件重试", "en": "Retry"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_kinds": {"zh": "在计的种类（%s）", "en": "Kinds that count (%s)"},
	"r_kind": {"zh": "%s · %s", "en": "%s · %s"},
	"why_natural": {"zh": "本章亲采，还带着", "en": "picked this chapter, carried"},
	"why_p2": {"zh": "留籽", "en": "seed kept"},
	"why_other": {"zh": "其他牌", "en": "another card"},
	"r_over": {"zh": "超过四种不再加：%s", "en": "Past four kinds: %s"},
	"r_none": {"zh": "无", "en": "none"},
	"r_shield": {"zh": "下一战临时盾：%s（按原模型实打一场：%s）", "en": "Next fight's shield: %s (the real fight gives %s)"},
	"r_seeds": {"zh": "本章留籽：%s", "en": "Seeds this chapter: %s"},
	"r_chapter": {"zh": "第 %s 章", "en": "Chapter %s"},
	"r_paths": {"zh": "同样的动作，每步之后的盾", "en": "The same acts, the shield after each"},
	"c_plain": {"zh": "不持牌", "en": "No card"},
	"c_card": {"zh": "持留籽", "en": "With the card"},
	"r_ate": {"zh": "吃掉：%s", "en": "Eaten: %s"},
	"ate_row": {"zh": "#%s %s（%s，%s）", "en": "#%s %s (%s, %s)"},
	"ate_kept": {"zh": "留了籽", "en": "seed kept"},
	"ate_counted": {"zh": "在计但没留籽", "en": "counted, no seed"},
	"ate_not": {"zh": "不计", "en": "did not count"},
	"v_met": {"zh": "达成：吃了 %s 种，留籽 %s 种，大南瓜还带着，下一战盾 %s。", "en": "Met: %s kinds eaten, %s seeds kept, the big pumpkin carried, shield %s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_two": {"zh": "在计时吃掉的亲采作物只有 %s 种（要 %s 种）", "en": "only %s kinds eaten while counting (needs %s)"},
	"g_seeds": {"zh": "留籽 %s 种（要 %s 种）", "en": "%s seeds (needs %s)"},
	"g_pumpkin": {"zh": "大南瓜不在手或不在计", "en": "the big pumpkin is not carried or not counting"},
	"g_shield": {"zh": "下一战盾 %s，低于 %s", "en": "shield %s, below %s"},
	"r_not_edible": {"zh": "不能生吃", "en": "cannot be eaten raw"},
	"r_gone": {"zh": "已经不在手里了", "en": "not in hand any more"},
	"r_not_here": {"zh": "没有这一份", "en": "no such piece"},
	"r_no_pick": {"zh": "先点一份", "en": "Pick a piece first"},
	"r_no_act": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_searched": {"zh": "这里本章搜过了", "en": "Searched here already this chapter"},
	"r_last_chapter": {"zh": "演练没有下一章了", "en": "The practice has no next chapter"},
	"r_other_chapter": {"zh": "不是这一章的点", "en": "Not a point of this chapter"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_two": {"zh": "缺：在计时吃掉的亲采作物只有 %s 种，要 %s 种。", "en": "Missing: only %s kinds eaten while counting; %s needed."},
	"h_seeds": {"zh": "缺：留籽 %s 种，要 %s 种。", "en": "Missing: %s seeds, %s needed."},
	"h_no_card": {"zh": "缺：没持%s，吃掉的不会留籽（%s / %s）。", "en": "Missing: without %s nothing eaten keeps a seed (%s / %s)."},
	"h_pumpkin": {"zh": "缺：大南瓜要留在手里。", "en": "Missing: keep the big pumpkin."},
	"h_shield": {"zh": "缺：下一战盾 %s，要 %s。", "en": "Missing: shield %s, %s needed."},
	"h_pear": {"zh": "山梨 #%s：%s，第 %s 章，%s，%s。", "en": "Mountain pear #%s: %s, chapter %s, %s, %s."},
	"h_order": {"zh": "这一章留籽的先后：%s。只有本章亲采、在计时吃掉的才留籽。", "en": "Seeds this chapter in order: %s. Only crops picked this chapter and eaten while counting keep a seed."},
}

var trial: Dictionary = {}
var message := ""
var piece_keys: Dictionary = {}
var card_keys: Array = []
var more_keys: Dictionary = {}
var eat_key: Button = null
var cancel_key: Button = null
var end_key: Button = null
var try_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _snap: Dictionary = {}
var _res: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _focus_name := ""


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, card := true, room := Vector2.ZERO) -> P07TrialSeedWindow:
	if host == null:
		return null
	var w := P07TrialSeedWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(card)
	return w


func start(card: bool) -> void:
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
	var badge := Label.new()
	badge.position = Vector2(26, 12)
	badge.size = Vector2(1128, 36)
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(badge, 18, GOLD)
	badge.text = tx("badge")
	bg.add_child(badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	retry_key = UiTheme.make_stone_button(tx("k_retry"), retry)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [retry_key, undo_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	window_input.connect(_handle)
	trial = T.fresh(card)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	if _room.x > 0.0:
		available.x = minf(available.x, _room.x)
	if _room.y > 0.0:
		available.y = minf(available.y, _room.y)
	var f := minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)
	if _room != Vector2.ZERO and f < 1.0:
		# a capped room: scale the panel itself (an embedded window's own content scale was seen not to shrink its
		# drawing under xvfb, which then got cut off)
		content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		stone.set_anchors_preset(Control.PRESET_TOP_LEFT)
		stone.size = Vector2(DESIGN)
		stone.scale = Vector2(f, f)
	var px := Vector2i(Vector2(DESIGN) * f)
	popup_centered(px)
	size = px     # headless, an embedded window was seen left at 1 x 1 after a popup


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
## Apply a core op: on a refusal the trial stays and the reason shows. [param focus] names the key to take the
## keyboard after the rebuild ("piece:<uid>", "eat", "card", "more:<key>", "end", "try")
func _apply(r: Dictionary, focus := "") -> bool:
	if _closed:
		return false
	if bool(r["ok"]):
		trial = r["trial"]
		message = ""
	else:
		message = reason(String(r["why"]))
	_focus_name = focus
	_refresh()
	return bool(r["ok"])


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	match parts[0]:
		"piece":
			return piece_keys.get(int(parts[1]), null)
		"eat":
			return eat_key if eat_key != null and not eat_key.disabled else null
		"card":
			return card_keys[0] if bool(trial.get("card", true)) and not card_keys.is_empty() else (card_keys[1] if card_keys.size() > 1 else null)
		"more":
			return more_keys.get(parts[1], null)
		"end":
			return end_key
		"try":
			return try_key
	return null


func pick(uid: int) -> bool:
	return _apply(T.pick(trial, uid), "piece:%d" % uid)


func confirm() -> bool:
	var uid := int(trial.get("pick", 0))
	return _apply(T.confirm(trial), "piece:%d" % uid)


func cancel() -> bool:
	var uid := int(trial.get("pick", 0))
	return _apply(T.cancel(trial), "piece:%d" % uid)


func search(key: String) -> bool:
	return _apply(T.search(trial, key), "more:" + key)


func end_chapter() -> bool:
	return _apply(T.end_chapter(trial), "end")


func set_card(on: bool) -> bool:
	if on == bool(trial["card"]):
		return false
	return _apply(T.switch_card(trial), "card")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial))


func toggle_goal() -> void:
	_apply(T.show_goal(trial, not bool(trial["goal"])), "try")


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_hint = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return not bool(_res.get("met", false))


func close_window() -> void:
	if _closed:
		return
	_closed = true
	trial = {}
	if on_close.is_valid():
		on_close.call()
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed


func _handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_window()
		set_input_as_handled()
#endregion


#region texts
static func card_name() -> String:
	return "【留籽】" if lang() == "zh" else "Keep the Seed"


static func reason(why: String) -> String:
	var key := "r_" + why
	return tx(key) if TEXT.has(key) else why


static func item(id: String) -> String:
	var d := R.def_of(id)
	return Names.of(d, lang()) if d != null else id


static func src(s: String) -> String:
	return tx("src_" + s) if TEXT.has("src_" + s) else s


func snapshot() -> Dictionary:
	return _snap


func result() -> Dictionary:
	return _res


func piece_text(row: Dictionary) -> String:
	var st := tx("st_counts") if bool(row["counts"]) else (tx("st_eaten") if String(row["gone"]) == "eaten" else (tx("st_gone") if not bool(row["held"]) else tx("st_not")))
	return tx("piece") % [str(int(row["uid"])), item(String(row["id"])), src(String(row["src"])), str(int(row["ch"])), st]


func preview_line() -> String:
	var pv: Dictionary = _snap.get("preview", {})
	if pv.is_empty():
		return ""
	var nm := item(String(pv["id"]))
	if String(pv["why"]) != "":
		return tx("pv_no") % [str(int(pv["uid"])), nm, reason(String(pv["why"]))]
	return tx("pv") % [str(int(pv["uid"])), nm, src(String(pv["src"])), tx("pv_counted") if bool(pv["counted"]) else tx("pv_not"),
		str(int(pv["from"])), str(int(pv["to"])), str((pv["seeds_before"] as Array).size()), str((pv["seeds_after"] as Array).size())]


func _names(ids: Array) -> String:
	if ids.is_empty():
		return tx("r_none")
	return ("、" if lang() == "zh" else ", ").join(PackedStringArray(ids.map(func(i): return item(String(i)))))


func kind_lines() -> Array[String]:
	var out: Array[String] = []
	for k in _snap["kinds"]:
		var w := String(k["why"])
		var why := tx("why_natural") if w == R.R_NATURAL else (tx("why_p2") if w == R.R_P2 else tx("why_other"))
		out.append(tx("r_kind") % [item(String(k["id"])), why])
	return out


func path_rows() -> Array:
	var p: Dictionary = _res["paths"]
	var steps := " → "
	return [[tx("c_plain"), steps.join(PackedStringArray((p["plain"] as Array).map(func(x): return str(x))))],
		[tx("c_card"), steps.join(PackedStringArray((p["card"] as Array).map(func(x): return str(x))))]]


func ate_line() -> String:
	var parts: PackedStringArray = []
	for e in _res["eaten"]:
		var st := tx("ate_kept") if bool(e["kept"]) else (tx("ate_counted") if bool(e["counted"]) else tx("ate_not"))
		parts.append(tx("ate_row") % [str(int(e["uid"])), item(String(e["id"])), src(String(e["src"])), st])
	return tx("r_ate") % (tx("r_none") if parts.is_empty() else ("；" if lang() == "zh" else "; ").join(parts))


func verdict_line() -> String:
	if bool(_res["met"]):
		return tx("v_met") % [str((_res["kinds_eaten"] as Array).size()), str((_res["seeds"] as Array).size()), str(int(_res["pool"]))]
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_TWO:
				parts.append(tx("g_two") % [str((_res["kinds_eaten"] as Array).size()), str(T.SEEDS)])
			T.G_SEEDS:
				parts.append(tx("g_seeds") % [str((_res["seeds"] as Array).size()), str(T.SEEDS)])
			T.G_PUMPKIN:
				parts.append(tx("g_pumpkin"))
			T.G_SHIELD:
				parts.append(tx("g_shield") % [str(int(_res["pool"])), str(T.SHIELD)])
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial, int(trial["hint"])):
		var h := raw as Dictionary
		var a: Array = h["args"]
		match String(h["key"]):
			"h_two", "h_seeds", "h_shield":
				out.append(tx(String(h["key"])) % [str(a[0]), str(a[1])])
			"h_no_card":
				out.append(tx("h_no_card") % [card_name(), str(a[0]), str(a[1])])
			"h_pear":
				var where := tx("st_held") if bool(a[3]) else (tx("st_eaten") if String(a[4]) == "eaten" else tx("st_gone"))
				out.append(tx("h_pear") % [str(a[0]), src(String(a[1])), str(a[2]), where, tx("st_counts") if bool(a[5]) else tx("st_not")])
			"h_order":
				out.append(tx("h_order") % _names(a[0]))
			_:
				out.append(tx(String(h["key"])))
	return out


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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.focus_mode = Control.FOCUS_ALL     # chips here take the keyboard too
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _key(text: String, cb: Callable, primary := false) -> Button:
	return UiTheme.make_stone_button(text, cb, primary)


func _refresh_list() -> void:
	_clear(_list)
	card_keys.clear()
	piece_keys.clear()
	more_keys.clear()
	_line_in(_list, tx("g_card"), 17, GOLD)
	var cr := _flow(_list, "Card")
	card_keys.append(_chip(cr, tx("k_card_on") % card_name(), bool(trial["card"]), func(): set_card(true)))
	card_keys.append(_chip(cr, tx("k_card_off"), not bool(trial["card"]), func(): set_card(false)))
	_line_in(_list, tx("known") % [T.POINT, str(int(R.NUMBERS["per_kind"]))], 15, INK)
	_line_in(_list, tx("rule") % card_name(), 15, INK)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	var box := UiTheme.vbox(4)
	box.name = "Pieces"
	_list.add_child(box)
	for row in _snap["rows"]:
		var uid := int(row["uid"])
		var b := _key(piece_text(row), func(): pick(uid))
		b.toggle_mode = true
		b.set_pressed_no_signal(uid == int(_snap["pick"]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# a long line must not widen the column over the report: trim it, the full line stays as the tooltip
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size.x = 1.0
		b.tooltip_text = b.text
		box.add_child(b)
		piece_keys[uid] = b
	var pv := preview_line()
	if pv != "":
		_line_in(_list, pv, 15, GOLD)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var er := _flow(_list, "Eat")
	eat_key = _key(tx("k_eat"), confirm, true)
	cancel_key = _key(tx("k_cancel"), cancel)
	er.add_child(eat_key)
	er.add_child(cancel_key)
	var pvd: Dictionary = _snap.get("preview", {})
	eat_key.disabled = pvd.is_empty() or String(pvd["why"]) != ""
	cancel_key.disabled = pvd.is_empty()
	_line_in(_list, tx("g_more"), 17, GOLD)
	var mr := _flow(_list, "More")
	for k in T.MORE:
		var at := k
		var b := _key(tx("k_search") % at, func(): search(at))
		b.disabled = (_snap["searched"] as Array).has(at) or int(_snap["chapter"]) != 1
		mr.add_child(b)
		more_keys[at] = b
	end_key = _key(tx("k_end"), end_chapter)
	end_key.disabled = int(_snap["chapter"]) != 1
	mr.add_child(end_key)
	var goal_row := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % str(T.SHIELD), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	_line_in(_right, tx("r_chapter") % str(int(_res["chapter"])), 15, DIM)
	_line_in(_right, tx("r_kinds") % str((_snap["kinds"] as Array).size()), 16, GOLD)
	for line in kind_lines():
		_line_in(_right, line, 15, INK)
	if not (_res["over"] as Array).is_empty():
		_line_in(_right, tx("r_over") % _names((_res["over"] as Array).map(func(o): return String(o["id"]))), 15, DIM)
	_line_in(_right, tx("r_shield") % [str(int(_res["shield"])), str(int(_res["pool"]))], 15, INK)
	_line_in(_right, tx("r_seeds") % _names(_res["seeds"]), 15, INK)
	_line_in(_right, tx("r_paths"), 16, GOLD)
	var grid := UiTheme.grid(2, 12)
	grid.name = "Compare"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(grid)
	for r in path_rows():
		_line_in(grid, String(r[0]), 15, DIM)
		_line_in(grid, String(r[1]), 15, INK)
	_line_in(_right, ate_line(), 15, INK)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, verdict_line(), 16, GOOD if bool(_res["met"]) else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty()
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
		return
	_snap = T.snapshot(trial)
	_res = T.result(trial)
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_to_hint = false
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_anchor = _msg_label if _msg_label != null else _key_of(_focus_name)
	var f := _key_of(_focus_name)
	if f != null and f.is_inside_tree() and f.focus_mode != Control.FOCUS_NONE:
		f.grab_focus()
	_follow = 6
	set_process(true)


## The key that has the keyboard now (inside this window)
func focused() -> Control:
	return gui_get_focus_owner()


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	if _to_hint:
		var rs := _right.get_parent() as ScrollContainer
		rs.scroll_vertical = int(rs.get_v_scroll_bar().max_value)
		if _follow <= 0:
			_to_hint = false
	var sc := _list.get_parent() as ScrollContainer
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
