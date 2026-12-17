## P07-T36 gardener window ("熬一锅汤，保住开场盾"). Marked "practice only". Left: the sample (n4 / n2 / n4 then n2) and
## the plan (06S1 alone, or with 06P2), what is known, the pieces (each with its source, whether it counts and why,
## and the keep places left), the chosen pair's preview (soup_look: nothing changes), then the keys: cook these two and
## fight / fight without a soup / eat the one chosen / clear the choice / the same confirm again; [Try it] opens the
## goal. No card or piece is ever chosen for the player. Right: the original (06S1 alone, no soup), what was done, then
## after the fight the deduction, the keep record, the kinds counted after it, the shield the fight opened with, whether
## the soup was ready and whether it was drunk; with the goal open the verdict; [Hint] adds one level. [When is it drunk]
## shows the A2 comparison (with and without 06P1) and the keep quota spent first. [Retry], [Undo], [Back].
class_name P07TrialSoupWindow
extends Window

const T := preload("res://core/run/faith/p07_trial_soup.gd")
const D := preload("res://core/run/faith/p07_trial_soup_drink.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const W := preload("res://ui/game/p07_gardener_seed_window.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(600, 60, 558, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "花匠 · 熬一锅汤，保住开场盾（演练）", "en": "Gardener · cook a soup, keep the opening shield (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖 · 同一场战斗输入", "en": "Practice only · no score or reward · the same fight input"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"sm_n4": {"zh": "搜 n4", "en": "Search n4"},
	"sm_n2": {"zh": "搜 n2", "en": "Search n2"},
	"sm_n4n2": {"zh": "搜 n4 再搜 n2", "en": "Search n4, then n2"},
	"g_plan": {"zh": "方案（换方案 = 同样本重开）", "en": "Plan (a switch starts the sample again)"},
	"pl_one": {"zh": "只持 %s", "en": "%s alone"},
	"pl_keep": {"zh": "%s + %s", "en": "%s + %s"},
	"known": {"zh": "已知：第 1 章，%s。持有 %s。下一场开战时，每计入一种 3 点临时盾，最多四种。", "en": "Known: chapter 1, %s. Holding %s. At the next fight's start, 3 temporary shield for each kind counted, four kinds at most."},
	"known_pts": {"zh": "已搜 %s", "en": "searched %s"},
	"g_pieces": {"zh": "食材（点选；下锅要两件）", "en": "Pieces (pick; a soup takes two)"},
	"piece": {"zh": "%s（%s）", "en": "%s (%s)"},
	"p_counts": {"zh": "%s · 计入：%s", "en": "%s · counts: %s"},
	"p_not": {"zh": "%s · 不计入：%s", "en": "%s · does not count: %s"},
	"p_gone": {"zh": "%s · %s", "en": "%s · %s"},
	"status": {"zh": "现在计入 %s 种：%s → 开场 %s 盾", "en": "Counted now, kinds %s: %s → opening shield %s"},
	"keep_left": {"zh": "%s 留籽名额：本章还剩 %s 个", "en": "%s keep places left this chapter: %s"},
	"keep_none": {"zh": "没持 %s：下锅、吃掉的种类不再计入", "en": "%s not held: a kind cooked or eaten stops counting"},
	"pv_two": {"zh": "预览（不扣）：下锅后计入 %s 种 → 开场 %s 盾（现在 %s）", "en": "Preview (nothing spent): after the soup, kinds %s → opening shield %s (now %s)"},
	"pv_why": {"zh": "不能下锅：%s", "en": "Cannot cook: %s"},
	"pv_one": {"zh": "已选一件：再选一件下锅，或者生吃这一件。", "en": "One piece chosen: pick another to cook, or eat this one raw."},
	"k_soup": {"zh": "下锅，开战", "en": "Cook these, fight"},
	"k_plain": {"zh": "不下锅，开战", "en": "No soup, fight"},
	"k_eat": {"zh": "生吃这件", "en": "Eat it raw"},
	"k_cancel": {"zh": "清空选择", "en": "Clear choice"},
	"k_resend": {"zh": "同一次确认再发", "en": "Same confirm again"},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"k_drink": {"zh": "什么时候喝到", "en": "When is it drunk"},
	"k_drink_off": {"zh": "收起对照", "en": "Hide comparison"},
	"goal": {"zh": "目标：确实熬成一锅汤，并让这一战开场仍有 9 点临时盾。", "en": "Goal: really cook a soup, and still open this fight with 9 temporary shield."},
	"k_retry": {"zh": "重开", "en": "Retry"},
	"k_undo": {"zh": "退一步", "en": "Step back"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"r_orig": {"zh": "原样（只持 %s，不下锅）：计入 %s 种，开场 %s 盾", "en": "Original (%s alone, no soup): kinds %s, opening shield %s"},
	"r_mine": {"zh": "你的动作：", "en": "What you did:"},
	"r_empty": {"zh": "还没有动作。", "en": "Nothing done yet."},
	"l_eat": {"zh": "生吃 %s · %s · 留籽记录 %s · 现在开场 %s 盾", "en": "Ate %s raw · %s · keep record %s · opening shield now %s"},
	"l_eat_c": {"zh": "吃时计入", "en": "counted when eaten"},
	"l_eat_n": {"zh": "吃时不计入", "en": "did not count when eaten"},
	"l_fight": {"zh": "开战：%s", "en": "Fight: %s"},
	"l_fight_soup": {"zh": "%s 下锅", "en": "%s into the soup"},
	"l_fight_none": {"zh": "不下锅", "en": "no soup"},
	"r_unfought": {"zh": "还没开战。", "en": "No fight yet."},
	"r_gone": {"zh": "扣料：%s", "en": "Deducted: %s"},
	"r_kept": {"zh": "留籽记录（本章）：%s", "en": "Keep record (this chapter): %s"},
	"r_kinds": {"zh": "扣料后计入 %s 种：%s", "en": "Counted after the deduction, kinds %s: %s"},
	"r_open": {"zh": "本战开场实发：%s 点临时盾", "en": "This fight opened with: %s temporary shield"},
	"r_ready": {"zh": "汤：已备好（本战 24 点回复待触发）", "en": "Soup: ready (24 healing waits in this fight)"},
	"r_unready": {"zh": "汤：没熬", "en": "Soup: none cooked"},
	"r_drank": {"zh": "喝到：第 %s 秒生命 %s / %s 低于一半，回 %s", "en": "Drunk: at %s s Health %s / %s fell below half, healed %s"},
	"r_dead": {"zh": "没喝到：倒下时用掉，没有回复", "en": "Not drunk: used up at 0, no healing"},
	"r_undrunk": {"zh": "没喝到：本战生命没低于一半（结束时 %s / %s）", "en": "Not drunk: Health never fell below half (end %s / %s)"},
	"v_met": {"zh": "达成：汤熬成了，开场仍有 %s 盾。", "en": "Met: the soup is cooked, the opening shield is still %s."},
	"v_not": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_soup": {"zh": "没熬汤", "en": "no soup cooked"},
	"g_shield": {"zh": "开场 %s 盾，差 %s 盾", "en": "opening shield %s, %s short"},
	"r_replay": {"zh": "同一次确认：回到第一次结果，没有再扣料或再开战", "en": "The same confirm: the first result, nothing deducted or fought again"},
	"r_old_confirm": {"zh": "旧的确认（重开、换样本或退一步之前的），不认", "en": "An old confirm (before a retry, a switch or a step back); refused"},
	"r_no_confirm": {"zh": "还没有确认过", "en": "Nothing confirmed yet"},
	"r_one_pick": {"zh": "下锅要两件", "en": "A soup takes two pieces"},
	"r_two_picks": {"zh": "已经选了两件", "en": "Two pieces are chosen already"},
	"r_fought": {"zh": "这一份已经开过战；重开再试", "en": "This copy has fought already; retry to try again"},
	"r_eat_one": {"zh": "只选一件才能生吃", "en": "Choose exactly one piece to eat"},
	"r_no_act": {"zh": "没有可退的", "en": "Nothing to step back"},
	"r_hints": {"zh": "提示已全部给出", "en": "All hints shown"},
	"r_bad": {"zh": "没有这个选择", "en": "No such choice"},
	"h_title": {"zh": "提示 %s / 2", "en": "Hint %s / 2"},
	"h_met": {"zh": "已经达成。", "en": "Met already."},
	"h_first": {"zh": "先开一战：只看确认后的扣料和开场。", "en": "Fight first: only the deduction and the opening after a confirm count."},
	"h_soup": {"zh": "差在材料：要两件此刻计入、种类不同的东西下锅，汤才算熬成。", "en": "The materials: two pieces that count now, of two kinds, must go in for a soup."},
	"h_shield": {"zh": "汤熬成了，差在盾：开场差 %s 盾（扣料后只计入 %s 种）。", "en": "The soup is cooked; the shield is short by %s (kinds counted after the deduction: %s)."},
	"h_order": {"zh": "先后：先扣料，再按扣料后仍计入的种类算开场，每种 %s 盾；下锅的种类要靠留籽记录才继续计入，每章只记前两种。", "en": "The order: the deduction comes first, then the opening counts the kinds still counted after it, %s each; a kind put in the pot counts on only through the keep record, the first two kinds a chapter."},
	"d_title": {"zh": "什么时候喝到（同一场输入；无%s / 有%s）", "en": "When is it drunk (same input; without %s / with %s)"},
	"d_plan": {"zh": "开战：计入 %s 种，%s 盾，生命上限 %s，半血 = %s；只有汤和混种会回血", "en": "Start: kinds %s, shield %s, max Health %s, half = %s; only the soup and the mix heal"},
	"d_row": {"zh": "%s · %s：伤前 %s，盾吸收 %s，伤后 %s；汤实回 %s，混种实回 %s；结束 %s", "en": "%s · %s: before %s, shield took %s, after %s; soup healed %s, mix healed %s; end %s"},
	"d_untriggered": {"zh": "未触发", "en": "not triggered"},
	"d_dead": {"zh": "倒下时用掉，未回", "en": "used up at 0, no healing"},
	"d_half": {"zh": "正好半血", "en": "exactly half"},
	"d_below": {"zh": "首次低于半血且存活", "en": "below half once, alive"},
	"d_twice": {"zh": "连续两次低于半血", "en": "below half twice"},
	"d_full": {"zh": "满血结束", "en": "full Health at the end"},
	"d_lethal": {"zh": "致死", "en": "lethal"},
	"d_no": {"zh": "无", "en": "without"},
	"d_yes": {"zh": "有", "en": "with"},
	"d_quota": {"zh": "先吃两种用尽留籽名额再熬汤：留籽 %s，扣料后 %s 种，开场 %s 盾；先熬汤：留籽 %s，%s 种，开场 %s 盾", "en": "Two kinds eaten first, keep places used up, then the soup: keep %s, kinds %s, opening %s; the soup first: keep %s, kinds %s, opening %s"},
}

var trial: Dictionary = {}
var message := ""
var drink_open := false
var sample_keys: Dictionary = {}
var plan_keys: Dictionary = {}
var piece_keys: Dictionary = {}
var soup_key: Button = null
var plain_key: Button = null
var eat_key: Button = null
var cancel_key: Button = null
var resend_key: Button = null
var try_key: Button = null
var drink_key: Button = null
var retry_key: Button = null
var undo_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _res: Dictionary = {}
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _to_end := false
var _room := Vector2.ZERO
var _msg_label: Label = null
var _focus_name := ""
static var _drink: Dictionary = {}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func sep() -> String:
	return "、" if lang() == "zh" else ", "


## [param room] caps the space the window may use (e.g. a narrow page); zero = the whole screen
static func open(host: Node, sample := T.SM_N4, room := Vector2.ZERO) -> P07TrialSoupWindow:
	if host == null:
		return null
	var w := P07TrialSoupWindow.new()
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
## keyboard after the rebuild ("sample:<s>", "plan:<p>", "piece:<uid>", "soup", "plain", "eat", "cancel", "resend",
## "try", "drink")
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
	return b if b != null and is_instance_valid(b) and not b.disabled else null


func _key_of(nm: String) -> Control:
	var parts := nm.split(":", true, 1)
	var found: Control = null
	match parts[0]:
		"sample":
			found = sample_keys.get(parts[1], null)
		"plan":
			found = plan_keys.get(parts[1], null)
		"piece":
			found = piece_keys.get(int(parts[1]), null)
		"soup":
			found = _usable(soup_key)
		"plain":
			found = _usable(plain_key)
		"eat":
			found = _usable(eat_key)
		"cancel":
			found = _usable(cancel_key)
		"resend":
			found = _usable(resend_key)
		"try":
			found = try_key
		"drink":
			found = drink_key
	if found == null and parts[0] != "":
		found = try_key
	return found


func set_sample(key: String) -> bool:
	if key == String(trial["sample"]):
		return false
	return _apply(T.switch_sample(trial, key), "sample:" + key)


func set_plan(key: String) -> bool:
	if key == String(trial["plan"]):
		return false
	return _apply(T.switch_plan(trial, key), "plan:" + key)


func pick(uid: int) -> bool:
	return _apply(T.pick(trial, uid), "piece:%d" % uid)


func cook() -> bool:
	return _apply(T.confirm(trial), "resend")


func fight_plain() -> bool:
	return _apply(T.confirm(T.cancel(trial)["trial"]), "resend")


func eat() -> bool:
	return _apply(T.eat(trial), "try")


func cancel() -> bool:
	return _apply(T.cancel(trial), "try")


func resend(cid := "") -> bool:
	return _apply(T.resend(trial, cid), "resend")


func retry() -> bool:
	return _apply(T.retry(trial))


func undo() -> bool:
	return _apply(T.undo(trial), "try")


func toggle_goal() -> void:
	_apply(T.show_goal(trial, not bool(trial["goal"])), "try")


func toggle_drink() -> void:
	if _closed:
		return
	drink_open = not drink_open
	_focus_name = "drink"
	_refresh()
	_to_end = drink_open


func hint() -> void:
	if not can_hint():
		return
	_apply(T.hint(trial))
	_to_end = true


func can_hint() -> bool:
	if _closed or not bool(trial["goal"]) or int(trial["hint"]) >= 2:
		return false
	return String(_res.get("state", "")) != T.ST_MET


## The id of the last confirm of this copy ("" = none)
func last_confirm() -> String:
	for i in range((trial["acts"] as Array).size() - 1, -1, -1):
		var a: Array = trial["acts"][i]
		if String(a[0]) == "fight":
			return String(a[2])
	return ""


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
	return tx(key) if TEXT.has(key) else W.why_text(why)


static func item(id: String) -> String:
	return W.item_name(id)


static func names(ids: Array) -> String:
	if ids.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for id in ids:
		parts.append(item(String(id)))
	return sep().join(parts)


static func plan_name(key: String) -> String:
	if key == T.PL_KEEP:
		return tx("pl_keep") % [W.card_name(T.S1), W.card_name(T.P2)]
	return tx("pl_one") % W.card_name(T.S1)


static func cards_text(held: Array) -> String:
	if held.is_empty():
		return tx("none")
	var parts: PackedStringArray = []
	for c in held:
		parts.append(W.card_name(String(c)))
	return sep().join(parts)


static func piece_name(p: Dictionary) -> String:
	return tx("piece") % [item(String(p["id"])), W.src_name(String(p["src"]))]


static func piece_line(p: Dictionary) -> String:
	var nm := piece_name(p)
	if not bool(p["held"]):
		return tx("p_gone") % [nm, UiText.pick(W.GONE_TEXT[String(p["gone"])], String(p["gone"])) if W.GONE_TEXT.has(String(p["gone"])) else String(p["gone"])]
	if bool(p["counts"]):
		return tx("p_counts") % [nm, W.reason_text(String(p["why"]))]
	return tx("p_not") % [nm, W.reason_text(String(p["why"]))]


static func hp(v: int) -> String:
	return W.n(v)


func result() -> Dictionary:
	return _res


func _piece(uid: int) -> Dictionary:
	for p in _res["pieces"]:
		if int((p as Dictionary)["uid"]) == uid:
			return p
	return {}


func row_line(row: Dictionary) -> String:
	if String(row["kind"]) == "eat":
		return tx("l_eat") % [item(String(row["id"])), tx("l_eat_c") if bool(row["counted"]) else tx("l_eat_n"), names(row["kept"]),
			str(int(row["shield"]))]
	var soup: Array = row["soup"]
	var what := tx("l_fight_none")
	if not soup.is_empty():
		var parts: PackedStringArray = []
		for u in soup:
			parts.append(piece_name(_piece(int(u))))
		what = tx("l_fight_soup") % sep().join(parts)
	return tx("l_fight") % what


func drank_line(f: Dictionary) -> String:
	if not bool(f["ready"]):
		return tx("r_unready")
	if bool(f["dead"]):
		return tx("r_dead")
	var d: Dictionary = f["drank"]
	if d.is_empty():
		return tx("r_undrunk") % [hp(int(f["hp"])), hp(int(f["max"]))]
	return tx("r_drank") % [W.t_of(int(d["t"])), hp(int(d["hp"])), hp(int(d["max"])), hp(int(d["got"]))]


func verdict_line() -> String:
	if String(_res["state"]) == T.ST_MET:
		return tx("v_met") % str(int(_res["fight"]["open"]))
	var parts: PackedStringArray = []
	for g in _res["gaps"]:
		if String(g) == T.G_SHIELD:
			parts.append(tx("g_shield") % [str(int(_res["fight"]["open"])), str(int(_res["short"]))])
		else:
			parts.append(tx("g_" + String(g)))
	return tx("v_not") % ("；" if lang() == "zh" else "; ").join(parts)


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	for raw in T.hints(trial):
		var key := String(raw[0])
		var a: Array = raw[1]
		match key:
			"h_shield":
				out.append(tx(key) % [str(int(a[0])), str(int(a[1]))])
			"h_order":
				out.append(tx(key) % str(int(a[0])))
			_:
				out.append(tx(key))
	return out


## The A2 comparison, computed once (the same every time)
static func drink() -> Dictionary:
	if _drink.is_empty():
		_drink = {"rows": D.table(), "quota": D.quota()}
	return _drink


static func heal_text(v: int, dead := false) -> String:
	if dead:
		return tx("d_dead")
	return tx("d_untriggered") if v < 0 else hp(v)


func drink_lines() -> Array[String]:
	var dk := drink()
	var out: Array[String] = []
	out.append(tx("d_title") % [W.card_name(T.P1), W.card_name(T.P1)])
	var first: Dictionary = (dk["rows"] as Array)[0]
	out.append(tx("d_plan") % [str(int(first["kinds"])), str(int(first["shield"])), hp(int(first["max"])), hp(int(first["max"]) >> 1)])
	for r in dk["rows"]:
		var d: Dictionary = r
		out.append(tx("d_row") % [tx("d_" + String(d["case"])), tx("d_yes") if bool(d["p1"]) else tx("d_no"), hp(int(d["pre"])),
			hp(int(d["took"])), hp(int(d["after"])), heal_text(int(d["soup"]), bool(d["soup_dead"])), heal_text(int(d["mix"])),
			hp(int(d["end"]))])
	var q: Dictionary = dk["quota"]
	var a: Dictionary = q["eat_first"]
	var b: Dictionary = q["soup_first"]
	out.append(tx("d_quota") % [names(a["kept"]), str(int(a["kinds"])), str(int(a["open"])), names(b["kept"]), str(int(b["kinds"])),
		str(int(b["open"]))])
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


func _key(flow: HFlowContainer, text: String, cb: Callable, off := false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.disabled = off
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	plan_keys.clear()
	piece_keys.clear()
	var sample := String(trial["sample"])
	var picks: Array = trial["picks"]
	var fought := not (_res["fight"] as Dictionary).is_empty()
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var sr := _flow(_list, "Samples")
	for k in T.SAMPLES:
		var at := k
		sample_keys[at] = _chip(sr, tx("sm_" + at), at == sample, func(): set_sample(at))
	_line_in(_list, tx("g_plan"), 17, GOLD)
	var pr := _flow(_list, "Plans")
	for k in T.PLANS:
		var at := k
		plan_keys[at] = _chip(pr, plan_name(at), at == String(trial["plan"]), func(): set_plan(at))
	_line_in(_list, tx("known") % [tx("known_pts") % sep().join(T.SEARCHES[sample]), cards_text(_res["held"])], 15, INK)
	_line_in(_list, tx("g_pieces"), 17, GOLD)
	var fl := _flow(_list, "Pieces")
	for p in _res["pieces"]:
		var d: Dictionary = p
		if not bool(d["held"]):
			continue
		var at := int(d["uid"])
		piece_keys[at] = _chip(fl, piece_name(d), picks.has(at), func(): pick(at))
	for p in _res["pieces"]:
		_line_in(_list, piece_line(p), 14, DIM)
	_line_in(_list, tx("status") % [str(int(_res["kinds"])), names(_res["ids"]), str(int(_res["shield"]))], 15, INK)
	if int(_res["keep_left"]) >= 0:
		_line_in(_list, tx("keep_left") % [W.card_name(T.P2), str(int(_res["keep_left"]))], 15, INK)
	else:
		_line_in(_list, tx("keep_none") % W.card_name(T.P2), 15, DIM)
	var pv: Dictionary = _res["preview"]
	if picks.size() == 1:
		_line_in(_list, tx("pv_one"), 15, INK)
	elif not pv.is_empty():
		if String(pv["why"]) != "":
			_line_in(_list, tx("pv_why") % reason(String(pv["why"])), 15, DIM)
		else:
			_line_in(_list, tx("pv_two") % [str(int(pv["after"]["kinds"])), str(int(pv["after"]["shield"])), str(int(pv["before"]["shield"]))], 15, INK)
	var ar := _flow(_list, "Acts")
	var one_edible := picks.size() == 1 and bool(_piece(int(picks[0])).get("edible", false))
	soup_key = _key(ar, tx("k_soup"), cook, fought or picks.size() != 2)
	plain_key = _key(ar, tx("k_plain"), fight_plain, fought)
	eat_key = _key(ar, tx("k_eat"), eat, fought or not one_edible)
	cancel_key = _key(ar, tx("k_cancel"), cancel, picks.is_empty())
	resend_key = _key(ar, tx("k_resend"), resend, not fought)
	_msg_label = _line_in(_list, message, 15, GOLD) if message != "" else null
	var tr_row := _flow(_list, "Goal")
	try_key = _key(tr_row, tx("k_fold") if bool(trial["goal"]) else tx("k_try"), toggle_goal)
	drink_key = _key(tr_row, tx("k_drink_off") if drink_open else tx("k_drink"), toggle_drink)
	if bool(trial["goal"]):
		_line_in(_list, tx("goal"), 16, GOLD)


func _refresh_right() -> void:
	_clear(_right)
	var o: Dictionary = _res["orig"]
	_line_in(_right, tx("r_orig") % [W.card_name(T.S1), str(int(o["kinds"])), str(int(o["open"]))], 15, DIM)
	_line_in(_right, tx("r_mine"), 16, GOLD)
	if (_res["rows"] as Array).is_empty():
		_line_in(_right, tx("r_empty"), 15, DIM)
	for row in _res["rows"]:
		_line_in(_right, row_line(row), 15, INK)
	var f: Dictionary = _res["fight"]
	if f.is_empty():
		_line_in(_right, tx("r_unfought"), 15, DIM)
	else:
		var gone: PackedStringArray = []
		for g in f["gone"]:
			gone.append(piece_name(_piece(int((g as Dictionary)["uid"]))))
		_line_in(_right, tx("r_gone") % (sep().join(gone) if not gone.is_empty() else tx("none")), 15, INK)
		_line_in(_right, tx("r_kept") % names(f["kept"]), 15, INK)
		_line_in(_right, tx("r_kinds") % [str(int(f["kinds"])), names(f["ids"])], 15, INK)
		_line_in(_right, tx("r_open") % str(int(f["open"])), 15, INK)
		_line_in(_right, tx("r_ready") if bool(f["ready"]) else tx("r_unready"), 15, INK)
		if bool(f["ready"]):
			_line_in(_right, drank_line(f), 15, INK)
	if bool(trial["goal"]) and String(_res["state"]) != T.ST_NONE:
		_line_in(_right, verdict_line(), 16, GOOD if String(_res["state"]) == T.ST_MET else GOLD)
	if bool(trial["goal"]) and int(trial["hint"]) > 0:
		_line_in(_right, tx("h_title") % str(int(trial["hint"])), 15, GOLD)
		for line in hint_lines():
			_line_in(_right, line, 15, INK)
	if drink_open:
		for line in drink_lines():
			_line_in(_right, line, 14, INK)


func _refresh_keys() -> void:
	undo_key.disabled = (trial["acts"] as Array).is_empty()
	retry_key.disabled = (trial["acts"] as Array).is_empty() and (trial["picks"] as Array).is_empty()
	hint_key.visible = bool(trial["goal"])
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null or trial.is_empty():
		return
	_res = T.result(trial)
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_to_end = false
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
	if _to_end:
		var rs := _right.get_parent() as ScrollContainer
		rs.scroll_vertical = int(rs.get_v_scroll_bar().max_value)
		if _follow <= 0:
			_to_end = false
	var sc := _list.get_parent() as ScrollContainer
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
#endregion
