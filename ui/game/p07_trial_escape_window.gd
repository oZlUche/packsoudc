## P07-T18 Andreus window ("带走两件，留七成脱身机会"). Marked "practice only", the L2-16 sample enemy. Left: the load
## sample (plain, or a constructed extra load: 58, 57, 76, 77 after two one-cell goods) and the seed of the real try,
## what is known (capacity, weight, chances, the sample steals always land), the probe keys (before the first act only;
## practice time, never a chance), the loot as keys (name, instance, cells, weight; a press steals it into picking),
## [Tidy back] for the picked one, this encounter's kept items with a drop key each, the boundary keys (a sample miss,
## face E1 again, no chances left, the fight blocked), [Ask to vanish] (a quote: nothing rolled) with [Confirm] /
## [Cancel], after a try [Send again] / [Read back], and [Try it] to open the goal. Right: the plain way (two one-cell
## goods, no probe), this encounter's items by instance, the cells, the weight and its level, the base, the probe bonus
## and the extra time, the rate (an estimate while picking), then (goal open) met or what is missing; the real try's
## result is listed apart. [Hint] adds one level. [Retry], [Undo], [Back] (focus goes back to the opener).
class_name P07TrialEscapeWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_escape.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const TRY := preload("res://core/run/faith/p07_escape_odds_try.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "安德烈乌斯 · 带走两件，留七成脱身机会（演练）", "en": "Andreus · take two, keep seven in ten (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 样本敌人与偷取", "en": "Practice only · no score or reward · a sample enemy and steals"},
	"g_sample": {"zh": "负重样本", "en": "Load sample"},
	"s_plain": {"zh": "原样", "en": "Plain"},
	"s_w58": {"zh": "构造重 58", "en": "Made 58"},
	"s_w57": {"zh": "构造重 57", "en": "Made 57"},
	"s_w76": {"zh": "构造重 76", "en": "Made 76"},
	"s_w77": {"zh": "构造重 77", "en": "Made 77"},
	"g_seed": {"zh": "判定种子", "en": "Try seed"},
	"seed_": {"zh": "样本种子", "en": "Sample seed"},
	"seed_s69": {"zh": "首掷 69", "en": "First roll 69"},
	"seed_s70": {"zh": "首掷 70", "en": "First roll 70"},
	"known": {"zh": "已知：负重上限 %s，身上原有 %s%s；共享机会 %s 次；持偷取、趁乱脱身。样本偷取一律得手，没有模拟正式偷取抽取。构造样本两件单格后合计 %s。",
		"en": "Known: capacity %s, %s already carried%s; %s shared chances; holds steal and Vanish in the Fuss. Sample steals always land: the real steal draw is not simulated. With two one-cell goods the constructed sample weighs %s."},
	"known_extra": {"zh": "，另加构造负重 %s", "en": ", plus a constructed %s"},
	"g_probe": {"zh": "探头（只在第一手前，只记演练时间，不用共享机会）", "en": "Probe (only before the first act; practice time, no shared chance)"},
	"k_probe": {"zh": "探头 %s", "en": "Probe %s"},
	"probe_paid": {"zh": "已探头 %s，额外时间 %s", "en": "Probed %s, extra time %s"},
	"probe_acted": {"zh": "已经出手，不能再探", "en": "Acted already: no probe now"},
	"g_loot": {"zh": "E1 的东西（点一下偷进选物）", "en": "E1's goods (press to steal into picking)"},
	"loot": {"zh": "%s #%s · %s 格 · 重 %s%s", "en": "%s #%s · %s cells · weight %s%s"},
	"loot_taken": {"zh": " · 已拿", "en": " · taken"},
	"picking": {"zh": "选物中：%s #%s（预计 %s%%）", "en": "Picking: %s #%s (about %s%%)"},
	"k_take": {"zh": "整理回页", "en": "Tidy back"},
	"g_kept": {"zh": "本次带着的", "en": "Kept this encounter"},
	"k_drop": {"zh": "丢掉 #%s", "en": "Drop #%s"},
	"none": {"zh": "无", "en": "none"},
	"g_more": {"zh": "边界", "en": "Boundaries"},
	"k_miss": {"zh": "偷取失手", "en": "Steal misses"},
	"k_face": {"zh": "再次接敌", "en": "Face again"},
	"k_zero": {"zh": "用光次数", "en": "No chances"},
	"k_block": {"zh": "不能开战", "en": "Can't fight"},
	"k_ask": {"zh": "趁乱脱身…", "en": "Vanish…"},
	"k_confirm": {"zh": "确认脱身", "en": "Confirm"},
	"k_cancel": {"zh": "取消", "en": "Cancel"},
	"k_resend": {"zh": "再发一次", "en": "Send again"},
	"k_read": {"zh": "存档读回", "en": "Read back"},
	"ask": {"zh": "报价：趁乱脱身 %s%%，确认才掷，取消不扣。", "en": "Quote: Vanish %s%%; rolled only on confirm, cancel costs nothing."},
	"ask_no": {"zh": "不能试：%s", "en": "Cannot try: %s"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：保留本次拿到的两件不同实例，额外探头最多 %s，整理后趁乱脱身至少 %s%%。", "en": "Goal: keep two different items taken this encounter, probe at most %s extra time, and have at least %s%% once tidied."},
	"k_retry": {"zh": "原条件重试", "en": "Retry"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_plain": {"zh": "原样（两件单格、不探）：%s%%，%s 格，重 %s", "en": "Plain (two one-cell goods, no probe): %s%%, %s cells, weight %s"},
	"r_enc": {"zh": "第 %s 次接敌 · 剩余机会 %s", "en": "Encounter %s · chances left %s"},
	"r_item": {"zh": "%s #%s · %s 格 · 重 %s · %s", "en": "%s #%s · %s cells · weight %s · %s"},
	"r_carried": {"zh": "带着", "en": "carried"},
	"r_dropped": {"zh": "丢了", "en": "dropped"},
	"r_old": {"zh": "（上次遭遇）", "en": " (earlier encounter)"},
	"r_cells": {"zh": "本次累计实格 %s（%s）· 基础 %s%%", "en": "Cells this encounter %s (%s) · base %s%%"},
	"r_load": {"zh": "实际%s", "en": "Real %s"},
	"r_probe": {"zh": "探头 +%s%% · 额外时间 %s", "en": "Probe +%s%% · extra time %s"},
	"r_pct": {"zh": "趁乱脱身 %s%%", "en": "Vanish %s%%"},
	"r_pct_est": {"zh": "趁乱脱身约 %s%%（选物中，只是预计）", "en": "Vanish about %s%% (picking: an estimate only)"},
	"r_try": {"zh": "实际掷出（另列，不算过题）：%s%% 掷 %s → %s", "en": "Rolled (listed apart, not the goal): %s%% rolled %s → %s"},
	"v_met": {"zh": "达成：两件 %s，%s%%，额外时间 %s。", "en": "Met: two items %s, %s%%, extra time %s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"v_busy": {"zh": "还在选物，先整理回页", "en": "still picking: tidy back first"},
	"g_two": {"zh": "本次带着 %s 件（要 %s 件不同的）", "en": "%s items kept (%s different needed)"},
	"g_time": {"zh": "额外时间 %s，超过 %s", "en": "extra time %s, over %s"},
	"g_pct": {"zh": "%s%%，少 %s 个百分点", "en": "%s%%, %s points short"},
	"r_acted": {"zh": "已经出手，不能再探", "en": "Acted already: no probe"},
	"r_paid": {"zh": "已经探过", "en": "Probed already"},
	"r_taken": {"zh": "这件已经拿了", "en": "Taken already"},
	"r_left": {"zh": "共享次数用完了", "en": "No shared chances left"},
	"r_not_page": {"zh": "先整理回页", "en": "Tidy back first"},
	"r_not_picking": {"zh": "没有在选物", "en": "Nothing being picked"},
	"r_not_in_bag": {"zh": "不在包里", "en": "Not carried"},
	"r_unfinished": {"zh": "这次遭遇还没结束", "en": "This encounter is not over"},
	"r_nothing_sent": {"zh": "还没确认过", "en": "Nothing confirmed yet"},
	"r_no_act": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_busy": {"zh": "缺：还在选物，整理回页才按实际算。", "en": "Missing: still picking; tidy back for the real rate."},
	"h_two": {"zh": "缺：本次带着 %s 件，要 %s 件不同的。", "en": "Missing: %s items kept, %s different needed."},
	"h_time": {"zh": "缺：额外时间 %s，最多 %s；多探不再加概率。", "en": "Missing: extra time %s, at most %s; more probing adds nothing."},
	"h_pct": {"zh": "缺：%s%%，要 %s%%。", "en": "Missing: %s%%, %s%% needed."},
	"h_cells": {"zh": "累计格：本次偷到 %s 格（%s），定基础 %s%%；丢掉不减格。", "en": "Cells: %s stolen this encounter (%s) set the base %s%%; a drop does not lower them."},
	"h_load": {"zh": "当前负重：%s，落在%s那一行；丢掉只减重量。", "en": "Load now: %s, the %s row; a drop lowers only the weight."},
	"h_probe": {"zh": "探头：本场付过就加 %s%%，1、2、3 点一样。", "en": "Probe: once paid it adds %s%%; 1, 2 or 3 the same."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var seed_keys: Dictionary = {}
var probe_keys: Dictionary = {}
var loot_keys: Dictionary = {}
var drop_keys: Dictionary = {}
var more_keys: Dictionary = {}
var take_key: Button = null
var ask_key: Button = null
var confirm_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var read_key: Button = null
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
static func open(host: Node, sample := T.S_PLAIN, room := Vector2.ZERO) -> P07TrialEscapeWindow:
	if host == null:
		return null
	var w := P07TrialEscapeWindow.new()
	w._room = room
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
	host.add_child(w)
	w.start(sample)
	return w


func start(sample: String) -> void:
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
	trial = T.fresh(sample)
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
## keyboard after the rebuild ("loot:<key>", "probe:<n>", "take", "drop", "more:<k>", "ask", "confirm", "sample:<k>",
## "seed:<k>", "try")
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


func _usable(k: Variant) -> Control:
	var b := k as Button
	return b if b != null and not b.disabled else null


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	var fallback: Control = _usable(ask_key) if _usable(ask_key) != null else try_key
	match parts[0]:
		"loot":
			var k := _usable(loot_keys.get(parts[1], null))
			return k if k != null else (_usable(take_key) if _usable(take_key) != null else fallback)
		"probe":
			var pk := _usable(probe_keys.get(parts[1], null))
			return pk if pk != null else _usable(loot_keys.get(T.SALVE, null))
		"take":
			return _usable(take_key) if _usable(take_key) != null else fallback
		"drop":
			return fallback
		"more":
			var mk := _usable(more_keys.get(parts[1], null))
			return mk if mk != null else fallback
		"ask":
			return _usable(confirm_key) if _usable(confirm_key) != null else fallback
		"confirm":
			return _usable(resend_key) if _usable(resend_key) != null else fallback
		"sample":
			return sample_keys.get(parts[1], null)
		"seed":
			return seed_keys.get(parts[1], null)
		"try":
			return try_key
	return null


func pay(points: int) -> bool:
	return _apply(T.probe(trial, points), "probe:%d" % points)


func steal(key: String) -> bool:
	return _apply(T.steal(trial, key), "loot:" + key)


func tidy() -> bool:
	return _apply(T.take(trial), "take")


func drop(key: String) -> bool:
	return _apply(T.drop(trial, key), "drop")


func boundary(what: String) -> bool:
	var r: Dictionary
	match what:
		"miss":
			r = T.miss(trial)
		"face":
			r = T.face(trial)
		"zero":
			r = T.zero(trial)
		"block":
			r = T.block(trial)
	return _apply(r, "more:" + what)


func ask() -> bool:
	return _apply(T.ask(trial), "ask")


func confirm() -> bool:
	return _apply(T.confirm(trial), "confirm")


func cancel() -> bool:
	return _apply(T.cancel(trial), "ask")


func resend() -> bool:
	return _apply(T.resend(trial), "confirm")


func read_back() -> bool:
	return _apply(T.read_back(trial), "confirm")


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func set_seed(key: String) -> bool:
	if key == String(trial["seed"]):
		return false
	return _apply(T.switch_seed(trial, key), "seed:" + key)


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
static func reason(why: String) -> String:
	var key := "r_" + why
	if TEXT.has(key):
		return tx(key)
	var t := TRY.text(why, lang())
	return t if not t.contains("%s") else t % why


static func item_name(id: String) -> String:
	var d := P.item_def(id)
	return Names.of(d, lang()) if d != null else id


static func row_name(row: String) -> String:
	return O.text(row, lang())


func snapshot() -> Dictionary:
	return _snap


func result() -> Dictionary:
	return _res


func loot_text(row: Dictionary) -> String:
	return tx("loot") % [item_name(String(row["id"])), str(int(row["uid"])), str(int(row["cells"])), str(int(row["weight"])),
		tx("loot_taken") if bool(row["taken"]) else ""]


func load_line() -> String:
	var r := {"load_why": O.LOAD_BY_LEVEL, "level": int(_res["level"]), "weight": int(_res["weight"]), "capacity": P.CAP}
	return tx("r_load") % O.load_name(r, EncumbranceRules.standard(), lang())


func item_lines() -> Array[String]:
	var out: Array[String] = []
	for row in _res["taken"]:
		var line := tx("r_item") % [item_name(String(row["id"])), str(int(row["uid"])), str(int(row["cells"])), str(int(row["weight"])),
			tx("r_carried") if bool(row["carried"]) else tx("r_dropped")]
		if int(row["enc"]) != int(_res["enc"]):
			line += tx("r_old")
		out.append(line)
	return out


func try_line() -> String:
	var rec: Dictionary = _res["try"]
	if rec.is_empty():
		return ""
	var go := TRY.text(TRY.GO_STAY if bool(rec["ok"]) else TRY.GO_FIGHT, lang())
	return tx("r_try") % [str(int(rec["pct"])), str(int(rec["roll"])), go]


func verdict_line() -> String:
	if bool(_res["met"]):
		var ids := PackedStringArray((_res["kept"] as Array).map(func(k): return "#" + String(k).get_slice("#", 1)))
		return tx("v_met") % [("、" if lang() == "zh" else ", ").join(ids), str(int(_res["pct"])), str(int(_res["time"]))]
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_BUSY:
				parts.append(tx("v_busy"))
			T.G_TWO:
				parts.append(tx("g_two") % [str((_res["kept"] as Array).size()), str(T.NEED_ITEMS)])
			T.G_TIME:
				parts.append(tx("g_time") % [str(int(_res["time"])), str(T.TIME_LIMIT)])
			T.G_PCT:
				parts.append(tx("g_pct") % [str(int(_res["pct"])), str(int(_res["short"]))])
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial, int(trial["hint"])):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_two", "h_time", "h_pct":
				out.append(tx(key) % [str(a[0]), str(a[1])])
			"h_cells":
				out.append(tx(key) % [str(a[0]), O.text(String(a[1]), lang()), str(a[2])])
			"h_load":
				out.append(tx(key) % [str(a[0]), row_name(String(a[1]))])
			"h_probe":
				out.append(tx(key) % str(O.PROBE_BONUS))
			_:
				out.append(tx(key))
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


## A full-width key that trims a long line instead of widening the column (the full line stays as the tooltip)
func _wide(box: Node, text: String, cb: Callable) -> Button:
	var b := _key(text, cb)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.x = 1.0
	b.tooltip_text = text
	box.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	seed_keys.clear()
	probe_keys.clear()
	loot_keys.clear()
	drop_keys.clear()
	more_keys.clear()
	var stage := String(_snap["stage"])
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLE_KEYS:
		var at := k
		sample_keys[at] = _chip(sr, tx("s_" + at), at == String(trial["sample"]), func(): set_sample(at))
	_line_in(_list, tx("g_seed"), 17, GOLD)
	var dr := _flow(_list, "Seeds")
	for k in T.SEED_KEYS:
		var at := k
		seed_keys[at] = _chip(dr, tx("seed_" + at), at == String(trial["seed"]), func(): set_seed(at))
	var extra := int(_snap["extra"])
	_line_in(_list, tx("known") % [str(P.CAP), str(P.BASE_WEIGHT), tx("known_extra") % str(extra) if extra > 0 else "", str(P.WITS),
		str(P.BASE_WEIGHT + 2 + extra)], 15, INK)
	_line_in(_list, tx("g_probe"), 17, GOLD)
	var pr := _flow(_list, "Probe")
	var why := String(_snap["probe_why"])
	for n in [1, 2, 3]:
		var at := int(n)
		var b := _key(tx("k_probe") % str(at), func(): pay(at))
		b.disabled = why != ""
		pr.add_child(b)
		probe_keys[str(at)] = b
	if int(_res["probe"]) > 0:
		_line_in(_list, tx("probe_paid") % [str(int(_res["probe"])), str(int(_res["time"]))], 15, DIM)
	elif why == "acted":
		_line_in(_list, tx("probe_acted"), 15, DIM)
	_line_in(_list, tx("g_loot"), 17, GOLD)
	var lb := UiTheme.vbox(4)
	lb.name = "Loot"
	_list.add_child(lb)
	for row in _snap["loot"]:
		var key := String(row["key"])
		var b := _wide(lb, loot_text(row), func(): steal(key))
		b.disabled = bool(row["taken"]) or stage != "page"
		loot_keys[key] = b
	var cand := String(_res["candidate"])
	if cand != "":
		var lr := P.loot_row(cand)
		_line_in(_list, tx("picking") % [item_name(String(lr["id"])), str(int(lr["uid"])), str(int(_res["pct"]))], 15, GOLD)
	var tdr := _flow(_list, "Tidy")
	take_key = _key(tx("k_take"), tidy, true)
	take_key.disabled = stage != "picking"
	tdr.add_child(take_key)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	_line_in(_list, tx("g_kept"), 17, GOLD)
	var kr := _flow(_list, "Kept")
	var bag: Array = []
	for row in _res["taken"]:
		if bool(row["carried"]):
			bag.append(row)
	if bag.is_empty():
		_line_in(kr, tx("none"), 15, DIM)
	for row in bag:
		var key := String(row["key"])
		var b := _key(tx("k_drop") % str(int(row["uid"])), func(): drop(key))
		b.disabled = not stage in ["page", "forced"]
		kr.add_child(b)
		drop_keys[key] = b
	_line_in(_list, tx("g_more"), 17, GOLD)
	var mr := _flow(_list, "More")
	for k in ["miss", "face", "zero", "block"]:
		var at: String = k
		var b := _key(tx("k_" + at), func(): boundary(at))
		mr.add_child(b)
		more_keys[at] = b
	(more_keys["miss"] as Button).disabled = stage != "page"
	(more_keys["face"] as Button).disabled = not stage in ["escaped", "won", "paid", "none"]
	var ar := _flow(_list, "Ask")
	var q: Dictionary = _snap["quote"]
	ask_key = _key(tx("k_ask"), ask)
	ask_key.disabled = bool(trial["asking"])
	ar.add_child(ask_key)
	confirm_key = null
	cancel_key = null
	if bool(trial["asking"]):
		confirm_key = _key(tx("k_confirm"), confirm, true)
		confirm_key.disabled = String(q["why"]) != ""
		cancel_key = _key(tx("k_cancel"), cancel)
		ar.add_child(confirm_key)
		ar.add_child(cancel_key)
	resend_key = null
	read_key = null
	if not (_res["try"] as Dictionary).is_empty():
		resend_key = _key(tx("k_resend"), resend)
		read_key = _key(tx("k_read"), read_back)
		ar.add_child(resend_key)
		ar.add_child(read_key)
	if bool(trial["asking"]):
		_line_in(_list, tx("ask") % str(int(q["pct"])) if String(q["why"]) == "" else tx("ask_no") % reason(String(q["why"])), 15, GOLD)
	var gr := _flow(_list, "Goal")
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	gr.add_child(try_key)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % [str(T.TIME_LIMIT), str(T.NEED_PCT)], 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var pl: Dictionary = _res["plain"]
	_line_in(_right, tx("r_plain") % [str(int(pl["pct"])), str(int(pl["cells"])), str(int(pl["weight"]))], 15, DIM)
	_line_in(_right, tx("r_enc") % [str(int(_res["enc"])), str(int(_res["left"]))], 16, GOLD)
	for line in item_lines():
		_line_in(_right, line, 15, INK)
	var tier := O.text(O.cell_tier(int(_res["cells"])), lang())
	_line_in(_right, tx("r_cells") % [str(int(_res["cells"])), tier, str(int(_res["base"]))], 15, INK)
	_line_in(_right, load_line(), 15, INK)
	_line_in(_right, tx("r_probe") % [str(int(_res["bonus"])), str(int(_res["time"]))], 15, INK)
	var est := bool(_res["estimate"])
	_line_in(_right, (tx("r_pct_est") if est else tx("r_pct")) % str(int(_res["pct"])), 16, DIM if est else INK)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, verdict_line(), 16, GOOD if bool(_res["met"]) else GOLD)
	var tl := try_line()
	if tl != "":
		_line_in(_right, tl, 15, DIM)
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
	_res = _snap["result"]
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
