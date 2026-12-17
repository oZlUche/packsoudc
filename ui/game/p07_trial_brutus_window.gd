## P07-T15 Brutus window ("赶到战场还要带足货"). Marked "practice only", a constructed road. Left: the sample keys
## (the card's road, D goods of 20 / 22, and the A2 comparisons), what is known (capacity, body weight, cards, gold),
## the road as a row of node keys (start, A, B, C, D; a neighbour key walks there, the current one is pressed), a
## legend of the nodes and roads, where Brutus is now (weight, light or not, store and count, gold), a quote for each
## neighbour (nothing moves), the goods lying here (take one; at most one on the whole road), 03S2 arm / cancel when
## held, [Start the fight] at D, and [Try it] to open the goal. Right: the original way (take at C), each step with its
## departure weight, its time, whether the arrival counted and the store after, the pickup and the fight, the time
## against the limit and the opening shield (a preview until the fight starts), then (goal open) met or what is
## missing. [Hint] adds one level (against the original and what is missing; then the rule and every step). [Retry]
## the same sample, [Undo] the last act, [Back] (focus goes back to the opener). Nothing is saved.
class_name P07TrialBrutusWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_brutus.gd")
const ROAD := preload("res://core/run/faith/p07_trial_brutus_road.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const NODE_NAMES := ["S", "A", "B", "C", "D"]

const TEXT := {
	"title": {"zh": "布鲁图斯 · 赶到战场还要带足货（演练）", "en": "Brutus · get there light, carry enough (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 构造的路与货物", "en": "Practice only · no score or reward · a constructed road and goods"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_road": {"zh": "C、D 各 21", "en": "21 at C and D"},
	"s_d20": {"zh": "D 货 20", "en": "D goods 20"},
	"s_d22": {"zh": "D 货 22", "en": "D goods 22"},
	"s_short": {"zh": "B 是商店", "en": "B is a shop"},
	"s_half": {"zh": "身上 32", "en": "32 on body"},
	"s_portal": {"zh": "A→B 传送", "en": "A→B portal"},
	"s_free": {"zh": "C→D 免费", "en": "C→D free"},
	"s_dash": {"zh": "疾走 · 长路", "en": "Dash · road 2"},
	"s_dash1": {"zh": "疾走 · 短路", "en": "Dash · road 1"},
	"s_poor": {"zh": "疾走 · 缺钱", "en": "Dash · 2 gold"},
	"known": {"zh": "已知：负重上限 %s（布鲁图斯原值），身上固定 %s；持 %s；金 %s。C、D 的货物与空位是样本，不改实局拾取、容量或硬上限。步费按出发时的重量结算，开场盾按开战时的重量。",
		"en": "Known: capacity %s (Brutus's own), %s on the body; holds %s; gold %s. The goods at C and D and the free room are samples: real pickups, capacity and the hard cap are unchanged. A step is billed at the weight it leaves with, the opening shield at the weight the fight starts with."},
	"g_road": {"zh": "路（点相邻的点走过去）", "en": "The road (press a neighbour to walk there)"},
	"n_start": {"zh": "起点", "en": "start"},
	"n_pool": {"zh": "普通点", "en": "normal node"},
	"n_shop": {"zh": "商店", "en": "shop"},
	"n_end": {"zh": "终点（开战）", "en": "the end (fight)"},
	"legend": {"zh": "%s：%s", "en": "%s: %s"},
	"goods_at": {"zh": "（货 %s）", "en": " (goods %s)"},
	"road": {"zh": "%s→%s %s", "en": "%s→%s %s"},
	"road_portal": {"zh": "传送 %s", "en": "portal %s"},
	"roads": {"zh": "每段耗时：%s", "en": "Each road: %s"},
	"here": {"zh": "现在在 %s · 负重 %s/%s（%s）· 存次 %s · 已计 %s/3 · 金 %s", "en": "At %s · load %s/%s (%s) · stored %s · counted %s/3 · gold %s"},
	"light": {"zh": "低于半载", "en": "below half"},
	"heavy": {"zh": "不低于半载", "en": "half or more"},
	"quote": {"zh": "去 %s：耗时 %s%s%s", "en": "To %s: time %s%s%s"},
	"q_fee": {"zh": "，付 %s 金", "en": ", pay %s gold"},
	"q_no": {"zh": "去 %s：%s", "en": "To %s: %s"},
	"g_goods": {"zh": "这里的货物", "en": "Goods here"},
	"k_pick": {"zh": "取货 %s", "en": "Take %s"},
	"no_goods": {"zh": "这里没有货物", "en": "No goods here"},
	"k_arm": {"zh": "疾走（%s 金）", "en": "Dash (%s gold)"},
	"k_disarm": {"zh": "取消疾走", "en": "Cancel dash"},
	"armed": {"zh": "下一步疾走：付 %s 金，基础耗时减 1（最低 1），存次不动。", "en": "Next step dashes: %s gold, base time -1 (at least 1), the store stays."},
	"k_fight": {"zh": "开战", "en": "Start the fight"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：走完四步到 D，耗时不超过 %s，开战时由负重取得至少 %s 盾。",
		"en": "Goal: walk the four steps to D in at most %s time and start the fight with at least %s shield from the load."},
	"k_retry": {"zh": "原条件重试", "en": "Retry"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"r_orig": {"zh": "原样（在 C 取货）：耗时 %s，开场盾 %s，存次 %s", "en": "The original (take at C): time %s, shield %s, stored %s"},
	"r_steps": {"zh": "你的做法", "en": "Your way"},
	"c_step": {"zh": "步", "en": "Step"},
	"c_weight": {"zh": "出发重量", "en": "Leaves at"},
	"c_time": {"zh": "耗时", "en": "Time"},
	"c_count": {"zh": "计数", "en": "Count"},
	"c_store": {"zh": "存次", "en": "Stored"},
	"row_step": {"zh": "%s→%s", "en": "%s→%s"},
	"row_dash": {"zh": "%s（疾走 %s 金）", "en": "%s (dash %s gold)"},
	"row_pick": {"zh": "在 %s 取货 %s → %s", "en": "Took %s at %s → %s"},
	"row_fight": {"zh": "在 %s 开战：%s/%s → 开场盾 %s", "en": "Fight at %s: %s/%s → opening shield %s"},
	"none_yet": {"zh": "还没走", "en": "Not moved yet"},
	"r_sum": {"zh": "耗时 %s（限 %s）· 开场盾 %s", "en": "Time %s (limit %s) · opening shield %s"},
	"r_preview": {"zh": "预览：还没开战，按现在 %s/%s 算盾 %s", "en": "Preview: no fight yet; at %s/%s the shield would be %s"},
	"v_met": {"zh": "达成：耗时 %s，开场盾 %s。", "en": "Met: time %s, opening shield %s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_end": {"zh": "没到 D", "en": "D not reached"},
	"g_time": {"zh": "耗时 %s，超过 %s", "en": "time %s, over %s"},
	"g_shield": {"zh": "开场盾 %s，低于 %s", "en": "shield %s, below %s"},
	"cnt_": {"zh": "计入", "en": "counted"},
	"cnt_not_held": {"zh": "没持牌", "en": "no card"},
	"cnt_not_walk": {"zh": "非步行", "en": "not walked"},
	"cnt_not_light": {"zh": "不轻装", "en": "not light"},
	"cnt_special": {"zh": "非普通点", "en": "not normal"},
	"cnt_seen": {"zh": "去过", "en": "seen"},
	"cnt_stored": {"zh": "已存着", "en": "stored"},
	"p2_": {"zh": "抵扣 1", "en": "cut 1"},
	"p2_none": {"zh": "", "en": ""},
	"p2_not_normal": {"zh": "非步行，存次留着", "en": "not walked, store kept"},
	"p2_not_light": {"zh": "不轻装，存次留着", "en": "not light, store kept"},
	"p2_s2": {"zh": "疾走，存次留着", "en": "dash, store kept"},
	"p2_chapter": {"zh": "本章已兑现 3 次", "en": "3 cashed this chapter"},
	"p2_zero": {"zh": "本就免费，存次留着", "en": "free already, store kept"},
	"r_fought": {"zh": "已经开战，不能再动", "en": "The fight has started"},
	"r_one_only": {"zh": "全程至多取一份货物", "en": "At most one good on the whole road"},
	"r_not_end": {"zh": "只能在 D 开战", "en": "The fight starts only at D"},
	"r_no_act": {"zh": "没有可撤销的", "en": "Nothing to undo"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_no_dash": {"zh": "没持疾走", "en": "Dash is not held"},
	"r_not_armed": {"zh": "没有要取消的", "en": "Nothing to cancel"},
	"r_armed": {"zh": "已经准备疾走", "en": "Dash is armed already"},
	"r_no_road": {"zh": "不相邻", "en": "not a neighbour"},
	"r_not_here": {"zh": "这里没有这份货", "en": "Not here"},
	"r_not_light": {"zh": "不低于半载，不能疾走", "en": "half load or more: no dash"},
	"r_no_gain": {"zh": "这一步基础耗时已是 1，疾走没有收益，不收费", "en": "this step costs 1 already: no gain, no fee"},
	"r_no_gold": {"zh": "金不够，不收费", "en": "too little gold, nothing taken"},
	"r_over_hard": {"zh": "超过样本上限，走不动", "en": "over the sample cap: no move"},
	"r_not_held": {"zh": "没持这张牌", "en": "that card is not held"},
	"r_not_normal": {"zh": "传送不能用牌", "en": "no card on a portal"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "都满足了。", "en": "All met."},
	"h_diff": {"zh": "原样耗时 %s、开场盾 %s；你的做法耗时 %s、开场盾 %s。", "en": "The original: time %s, shield %s; your way: time %s, shield %s."},
	"h_end": {"zh": "缺：还没到 D。", "en": "Missing: D not reached."},
	"h_time": {"zh": "缺：耗时 %s，要不超过 %s。", "en": "Missing: time %s, at most %s."},
	"h_shield": {"zh": "缺：开场盾 %s，要 %s。", "en": "Missing: shield %s, %s needed."},
	"h_rule": {"zh": "步费看出发时的重量，盾看开战时的重量：先轻装走到，再取货开战。", "en": "A step is billed at the weight it leaves with, the shield at the weight the fight starts with: walk light, then take the goods and fight."},
	"h_step": {"zh": "到 %s：出发 %s，耗时 %s%s；%s。", "en": "To %s: left at %s, time %s%s; %s."},
}

var trial: Dictionary = {}
var message := ""
var sample_keys: Dictionary = {}
var node_keys: Dictionary = {}
var pick_keys: Dictionary = {}
var dash_key: Button = null
var fight_key: Button = null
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
static func open(host: Node, sample := ROAD.S_ROAD, room := Vector2.ZERO) -> P07TrialBrutusWindow:
	if host == null:
		return null
	var w := P07TrialBrutusWindow.new()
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
## keyboard after the rebuild ("node:<id>", "sample:<key>", "pick:<key>", "dash", "fight", "try")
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
		"node":
			var k: Button = node_keys.get(int(parts[1]), null)
			if k != null and k.disabled:
				return node_keys.get(int(_snap.get("here", 0)), null)
			return k
		"sample":
			return sample_keys.get(parts[1], null)
		"pick":
			var p: Button = pick_keys.get(parts[1], null)
			return p if p != null and not p.disabled else node_keys.get(int(_snap.get("here", 0)), null)
		"dash":
			return dash_key
		"fight":
			return fight_key
		"try":
			return try_key
	return null


func walk(to: int) -> bool:
	return _apply(T.step(trial, to), "node:%d" % to)


func take(key: String) -> bool:
	return _apply(T.pick(trial, key), "pick:" + key)


func fight() -> bool:
	return _apply(T.fight(trial), "fight")


func toggle_dash() -> bool:
	return _apply(T.disarm(trial) if bool(trial["dash"]) else T.arm(trial), "dash")


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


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
static func card_names(held: Array) -> String:
	return ("、" if lang() == "zh" else ", ").join(PackedStringArray(held))


static func reason(why: String) -> String:
	var key := "r_" + why
	return tx(key) if TEXT.has(key) else why


static func node_name(id: int) -> String:
	return tx("n_start") if id == ROAD.START else String(NODE_NAMES[clampi(id, 0, NODE_NAMES.size() - 1)])


static func count_text(why: String) -> String:
	return tx("cnt_" + why) if TEXT.has("cnt_" + why) else why


static func p2_text(why: String) -> String:
	return tx("p2_" + why) if TEXT.has("p2_" + why) else why


func snapshot() -> Dictionary:
	return _snap


func result() -> Dictionary:
	return _res


func legend_line() -> String:
	var parts: PackedStringArray = []
	var types: Dictionary = _snap["types"]
	var origins: Dictionary = _snap["origins"]
	for id in range(1, ROAD.END + 1):
		var kind := tx("n_end") if id == ROAD.END else (tx("n_pool") if String(origins[id]) == "pool" else (tx("n_shop") if String(types[id]) == "shop" else String(types[id])))
		var g := ""
		for gd in _snap["goods"]:
			if int(gd["home"]) == id:
				g = tx("goods_at") % str(int(gd["weight"]))
		parts.append(tx("legend") % [node_name(id), kind + g])
	return ("；" if lang() == "zh" else "; ").join(parts)


func roads_line() -> String:
	var parts: PackedStringArray = []
	for e in _snap["roads"]:
		var cost := str(int(e[2]))
		parts.append(tx("road") % [node_name(int(e[0])), node_name(int(e[1])), tx("road_portal") % cost if String(e[3]) == "portal" else cost])
	return tx("roads") % ("，" if lang() == "zh" else ", ").join(parts)


func here_line() -> String:
	var p2: Dictionary = {"stored": int(_res["stored"]), "count": int(_res["counted"])}
	return tx("here") % [node_name(int(_snap["here"])), str(int(_snap["weight"])), str(int(_snap["cap"])),
		tx("light") if bool(_snap["light"]) else tx("heavy"), str(p2["stored"]), str(p2["count"]), str(int(_snap["gold"]))]


func quote_lines() -> Array[String]:
	var out: Array[String] = []
	for q in _snap["next"]:
		var to := node_name(int(q["to"]))
		if String(q["why"]) != "":
			out.append(tx("q_no") % [to, reason(String(q["why"]))])
			continue
		var p2 := p2_text(String(q["p2"]))
		var fee := tx("q_fee") % str(int(q["fee"])) if int(q["fee"]) > 0 else ""
		out.append(tx("quote") % [to, str(int(q["time"])), fee, ("（%s）" if lang() == "zh" else " (%s)") % p2 if p2 != "" else ""])
	return out


func step_rows() -> Array:
	var out: Array = []
	for row in _res["rows"]:
		match String(row["act"]):
			"step":
				var nm := tx("row_step") % [node_name(int(row["from"])), node_name(int(row["to"]))]
				if bool(row["dash"]):
					nm = tx("row_dash") % [nm, str(int(row["fee"]))]
				var t := str(int(row["time"]))
				var p2 := p2_text(String(row["p2"]))
				if p2 != "":
					t += ("（%s）" if lang() == "zh" else " (%s)") % p2
				out.append([nm, str(int(row["weight"])), t, count_text(String(row["count"])), str(int(row["stored"]))])
			"pick":
				var line := tx("row_pick") % ([node_name(int(row["at"])), str(int(row["good"])), str(int(row["weight"]))] if lang() == "zh" else [str(int(row["good"])), node_name(int(row["at"])), str(int(row["weight"]))])
				out.append([line])
			"fight":
				out.append([tx("row_fight") % [node_name(int(row["at"])), str(int(row["weight"])), str(int(_res["cap"])), str(int(row["shield"]))]])
	return out


func verdict_line() -> String:
	if bool(_res["met"]):
		return tx("v_met") % [str(int(_res["time"])), str(int(_res["shield"]))]
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		match String(g):
			T.G_END:
				parts.append(tx("g_end"))
			T.G_TIME:
				parts.append(tx("g_time") % [str(int(_res["time"])), str(int(_res["limit"]))])
			T.G_SHIELD:
				parts.append(tx("g_shield") % [str(int(_res["shield"])), str(T.SHIELD)])
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial, int(trial["hint"])):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_diff":
				out.append(tx(key) % [str(a[0]), str(a[1]), str(a[2]), str(a[3])])
			"h_time", "h_shield":
				out.append(tx(key) % [str(a[0]), str(a[1])])
			"h_step":
				var p2 := p2_text(String(a[3]))
				out.append(tx("h_step") % [node_name(int(a[0])), str(a[1]), str(a[2]), ("，" + p2 if lang() == "zh" else ", " + p2) if p2 != "" else "", count_text(String(a[4]))])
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


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	node_keys.clear()
	pick_keys.clear()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in ROAD.SAMPLE_KEYS:
		var at := k
		sample_keys[at] = _chip(sr, tx("s_" + at), at == String(trial["sample"]), func(): set_sample(at))
	_line_in(_list, tx("known") % [str(int(_snap["cap"])), str(int(_res["body"])), card_names(_snap["held"]), str(int(_snap["gold"]))], 15, INK)
	_line_in(_list, tx("g_road"), 17, GOLD)
	var nr := _flow(_list, "Road")
	var here := int(_snap["here"])
	var fought := bool(_res["fought"])
	for id in range(ROAD.START, ROAD.END + 1):
		var to := id
		var b := StoneChip.make(node_name(id), func(): walk(to))
		b.focus_mode = Control.FOCUS_ALL
		b.set_pressed_no_signal(id == here)
		b.disabled = fought or absi(id - here) != 1
		nr.add_child(b)
		node_keys[id] = b
	_line_in(_list, legend_line(), 15, DIM)
	_line_in(_list, roads_line(), 15, DIM)
	_line_in(_list, here_line(), 15, INK)
	if not fought:
		for line in quote_lines():
			_line_in(_list, line, 15, INK)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	_line_in(_list, tx("g_goods"), 17, GOLD)
	var gr := _flow(_list, "Goods")
	var ground: Array = _snap["ground"]
	if ground.is_empty():
		_line_in(gr, tx("no_goods"), 15, DIM)
	for g in ground:
		var key := String(g["key"])
		var b := _key(tx("k_pick") % str(int(g["weight"])), func(): take(key))
		b.disabled = fought
		gr.add_child(b)
		pick_keys[key] = b
	var ar := _flow(_list, "Act")
	dash_key = null
	if (_snap["held"] as Array).has("03S2"):
		dash_key = _key(tx("k_disarm") if bool(trial["dash"]) else tx("k_arm") % str(int(R.NUMBERS["s2_fee"])), toggle_dash)
		dash_key.disabled = fought
		ar.add_child(dash_key)
	fight_key = _key(tx("k_fight"), fight, true)
	fight_key.disabled = fought or here != ROAD.END
	ar.add_child(fight_key)
	try_key = _key(tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	ar.add_child(try_key)
	if bool(trial["dash"]):
		_line_in(_list, tx("armed") % str(int(R.NUMBERS["s2_fee"])), 15, GOLD)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal") % [str(int(_res["limit"])), str(T.SHIELD)], 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["original"]
	_line_in(_right, tx("r_orig") % [str(int(o["time"])), str(int(o["shield"])), str(int(o["stored"]))], 15, DIM)
	_line_in(_right, tx("r_steps"), 16, GOLD)
	var rows := step_rows()
	if rows.is_empty():
		_line_in(_right, tx("none_yet"), 15, DIM)
	else:
		var grid := UiTheme.grid(5, 10)
		grid.name = "Steps"
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(grid)
		for h in ["c_step", "c_weight", "c_time", "c_count", "c_store"]:
			_line_in(grid, tx(h), 14, DIM)
		for r in rows:
			if (r as Array).size() == 5:
				for i in 5:
					_line_in(grid, String(r[i]), 15, INK)
		for r in rows:
			if (r as Array).size() == 1:
				_line_in(_right, String(r[0]), 15, INK)
	var shield := int(_res["shield"]) if bool(_res["fought"]) else int(_res["preview"])
	_line_in(_right, tx("r_sum") % [str(int(_res["time"])), str(int(_res["limit"])), str(shield)], 16, INK)
	if not bool(_res["fought"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, tx("r_preview") % [str(int(_res["weight"])), str(int(_res["cap"])), str(int(_res["preview"]))], 15, DIM)
	if bool(trial["goal"]) and bool(_res["fought"]):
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
