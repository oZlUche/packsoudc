## P07-T04 nature trial window ("护己与接枝"). Marked "practice only". Left: the heal sample and the foe's trait, what
## heals when, what the foe strikes, what the nature rule has (Sheltering Bark's guard, Reaping) and whether the foe takes
## wither; [Try it] opens one line of goal and can be folded away, the choices stay; keep the renewal or graft half of it
## to the foe. Right, only after [Fight]: heal by heal on the original path and the chosen one side by side (the Health
## really restored, the renewal it gave each way, what went to the foe and what the foe really took), the grafted heal's
## four reads on one line, then back to the original path for the guard, the reaping and the foe's wither so the cost is
## plain, and (goal open) whether one heal both left renewal and made the foe really take wither, or the gap. [Hint] adds
## one level per press (which heal really gave enough renewal, then how much the foe took and what can change), never
## changes a choice. [Again] fights the same choice again, [Undo], [Reset], [Back] (focus goes back to the opener). Every
## change clears the result and the hints. Nothing is saved.
class_name P07TrialNatureWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 480, 586)
const REPORT_RECT := Rect2(526, 60, 632, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")

const TEXT := {
	"title": {"zh": "自然 · 护己与接枝（演练）", "en": "Nature · keep or graft (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现", "en": "Practice only, does not affect a real run · no score, reward or discovery"},
	"g_heal": {"zh": "治疗样本", "en": "Heal"},
	"h_ten": {"zh": "一瓶 10", "en": "One draught of 10"},
	"h_five": {"zh": "一瓶 5", "en": "One draught of 5"},
	"h_regen": {"zh": "持续回复 10", "en": "Regeneration of 10"},
	"h_one": {"zh": "只缺 1 点", "en": "Only 1 missing"},
	"h_full": {"zh": "满血喝药", "en": "Drink at full"},
	"h_later": {"zh": "先小后大", "en": "Small, then big"},
	"h_twice": {"zh": "连喝两瓶", "en": "Two draughts"},
	"g_foe": {"zh": "对手特性", "en": "Foe"},
	"f_plain": {"zh": "普通", "en": "Plain"},
	"f_guard": {"zh": "带%s", "en": "With %s"},
	"f_harvest": {"zh": "带%s", "en": "With %s"},
	"f_immune": {"zh": "不受%s", "en": "Takes no %s"},
	"x_potion": {"zh": "第 %s 秒喝药，治疗 %s", "en": "Drink at %s s, heals %s"},
	"x_regen": {"zh": "第 %s 秒起 %s 秒内持续回复共 %s（逐跳结算）", "en": "From %s s, %s s of regeneration, %s in all (settled each beat)"},
	"x_blow": {"zh": "第 %s 秒打你 %s", "en": "hits you for %s at %s s"},
	"x_foe": {"zh": "对手：生命 %s；%s", "en": "Foe: Health %s; %s"},
	"x_no_blow": {"zh": "不出手", "en": "does not strike"},
	"x_me": {"zh": "你的生命 %s", "en": "Your Health %s"},
	"x_rule": {"zh": "每实回 1 点生命得 1 层%s（满血那部分不算）", "en": "1 %s per Health really restored (nothing over full)"},
	"x_guard": {"zh": "%s：每 %s 秒用掉%s换护甲", "en": "%s: every %s s, %s turns into armour"},
	"x_harvest": {"zh": "%s：第 %s 秒按对手%s的 %s%% 收割", "en": "%s: at %s s, reaps %s%% of the foe's %s"},
	"x_immune": {"zh": "对手不受%s", "en": "The foe takes no %s"},
	"r_graft": {"zh": "接枝：每战第一笔实回产生至少 %s 层%s的治疗，一半（向下取整）转给对手作%s，其余留下；只得 1 层或满血不耗这次机会；之后的治疗不再接枝。", "en": "Graft: each fight, the first heal that really gives at least %s %s sends half (rounded down) to the foe as %s and keeps the rest; one stack or a heal at full does not use the chance; later heals are not grafted."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：同一笔治疗既给你留下%s，又让对手实际收到%s。", "en": "Goal: one heal both leaves you %s and makes the foe really take %s."},
	"g_choice": {"zh": "这一战", "en": "This fight"},
	"k_keep": {"zh": "保留新生", "en": "Keep the Rebirth"},
	"k_graft": {"zh": "接枝：转一半给对手", "en": "Graft: half to the foe"},
	"k_fight": {"zh": "打一场对照", "en": "Fight"},
	"k_again": {"zh": "原条件重试", "en": "Again"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重置", "en": "Reset"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好治疗样本、对手特性和这一战的做法，点【打一场对照】", "en": "Not fought yet: pick the heal, the foe and this fight's choice, then press Fight"},
	"tag": {"zh": "实战（真实对战，同一种子）", "en": "Real fight (same seed both times)"},
	"c_time": {"zh": "治疗", "en": "Heal"},
	"c_real": {"zh": "实回", "en": "Restored"},
	"c_base": {"zh": "原样新生", "en": "Original"},
	"c_mine": {"zh": "你的选择", "en": "Your choice"},
	"c_move": {"zh": "转出 · 实收", "en": "Sent · taken"},
	"c_at_potion": {"zh": "%s 秒 · 喝药", "en": "%s s · draught"},
	"c_at_regen": {"zh": "%s 秒 · 回复", "en": "%s s · regen"},
	"c_stacks": {"zh": "%s 层", "en": "%s"},
	"c_none": {"zh": "—", "en": "—"},
	"x_no_real": {"zh": "满血：治疗实回 0，不得%s", "en": "At full: the heal restored 0, no %s"},
	"x_four": {"zh": "第 %s 秒这一笔：实回 %s · %s %s 层 · 转出 %s · 对手实收 %s", "en": "At %s s: restored %s · %s %s · sent %s · the foe took %s"},
	"x_back": {"zh": "切回原样比较：", "en": "Back to the original:"},
	"x_cmp_guard": {"zh": "%s（%s 秒）：原样 %s 层换 %s 护甲 · 你的选择 %s 层换 %s 护甲", "en": "%s (%s s): original %s into %s armour · yours %s into %s armour"},
	"x_cmp_guard_none": {"zh": "%s：这一战没轮到", "en": "%s: did not come this fight"},
	"x_cmp_harvest": {"zh": "%s（%s 秒）：原样收割 %s · 你的选择 %s", "en": "%s (%s s): reaping %s as is · %s yours"},
	"x_cmp_harvest_none": {"zh": "%s：这一战没轮到", "en": "%s: did not come this fight"},
	"x_cmp_wither": {"zh": "对手%s：原样 %s · 你的选择 %s", "en": "The foe's %s: original %s · yours %s"},
	"x_cmp_end": {"zh": "结局：原样 %s · 你的选择 %s", "en": "End: original %s · yours %s"},
	"o_foe_down": {"zh": "对手 %s 秒倒下", "en": "foe down at %s s"},
	"o_time": {"zh": "打满 %s 秒", "en": "full %s s"},
	"v_met": {"zh": "达成：第 %s 秒那一笔给你留下 %s 层%s，对手实际收到 %s 层%s。还可以换一种做法再试。", "en": "Done: the heal at %s s left you %s %s and the foe really took %s %s. You can still try another way."},
	"v_miss": {"zh": "还差：%s", "en": "Not yet: %s"},
	"g_kept": {"zh": "这一战保留了新生，和原样一样", "en": "the renewal was kept: the same as the original"},
	"g_no_heal": {"zh": "这一战没有治疗", "en": "no heal this fight"},
	"g_full": {"zh": "治疗都在满血时，没有实回，不得新生", "en": "every heal came at full: nothing restored, no renewal"},
	"g_one_stack": {"zh": "实回只够 1 层，不接枝，机会留着", "en": "the heal gave only one stack: no graft, the chance is kept"},
	"g_no_target": {"zh": "没有能接收的对手", "en": "no foe to take it"},
	"g_immune": {"zh": "对手不受枯萎，没有转出", "en": "the foe is immune to Wither: nothing was sent"},
	"g_not_taken": {"zh": "转出了，但对手一层都没收到", "en": "sent, but the foe took none"},
	"h_title": {"zh": "提示 %d/%d", "en": "Hint %d/%d"},
	"h_no_real": {"zh": "原样这一战没有一笔实回生命（%s 笔治疗都在满血时）", "en": "On the original path no heal really restored Health (%s heals, all at full)"},
	"h_heal_row": {"zh": "第 %s 秒实回 %s，得 %s 层%s", "en": "At %s s %s restored, %s stacks%s"},
	"h_enough": {"zh": "（第一笔够 2 层）", "en": " (the first with two or more)"},
	"h_landed": {"zh": "这一战转出 %s 层，对手实际收到 %s 层", "en": "This fight sent %s and the foe really took %s"},
	"h_immune": {"zh": "这个对手不受%s，不会转出", "en": "This foe takes no %s, so nothing is sent"},
	"h_no_target": {"zh": "那一笔时对手已经不在", "en": "The foe was gone by that heal"},
	"h_could_take": {"zh": "原样对手身上本场共落了 %s 层%s：它能接收", "en": "On the original path the foe took %s %s in all: it can take it"},
	"h_try_graft": {"zh": "可以调的：这一战的做法", "en": "What you can change: this fight's choice"},
	"h_change_heal": {"zh": "可以调的：治疗样本", "en": "What you can change: the heal"},
	"h_change_foe": {"zh": "可以调的：对手特性", "en": "What you can change: the foe"},
}

var heal := P07TrialNature.H_TEN
var foe := P07TrialNature.F_PLAIN
var graft := true
var goal_open := false
var result: Dictionary = {}
var hint_level := 0
var history: Array = []
var heal_keys: Dictionary = {}
var foe_keys: Dictionary = {}
var choice_keys: Dictionary = {}
var try_key: Button = null
var fight_key: Button = null
var again_key: Button = null
var undo_key: Button = null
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
var _anchor: Control = null
var _keep_left := 0
var _to_hint := false


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func open(host: Node, at: String = P07TrialNature.H_TEN) -> P07TrialNatureWindow:
	if host == null:
		return null
	var w := P07TrialNatureWindow.new()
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
	controls = UiTheme.hbox(8)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	fight_key = UiTheme.make_stone_button(tx("k_fight"), fight)
	again_key = UiTheme.make_stone_button(tx("k_again"), again)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [fight_key, again_key, undo_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_enter(at)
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
func choice() -> Dictionary:
	return {"heal": heal, "foe": foe, "graft": graft}


## The heal's start: a plain foe, grafted
func _enter(at: String) -> void:
	heal = at if at in P07TrialNature.HEALS else P07TrialNature.H_TEN
	foe = P07TrialNature.F_PLAIN
	graft = true
	_clear_result()
	_refresh()
	_keep_left = 0


func _clear_result() -> void:
	result = {}
	hint_level = 0


func _changing() -> void:
	history.append(choice())
	_clear_result()


func pick_heal(at: String) -> void:
	if _closed or at == heal or not (at in P07TrialNature.HEALS):
		return
	_changing()
	_enter(at)
	_anchor = heal_keys.get(heal, null)


func pick_foe(f: String) -> void:
	if _closed or f == foe or not (f in P07TrialNature.TRAITS):
		return
	_changing()
	foe = f
	_refresh()
	_anchor = foe_keys.get(f, null)


func pick_graft(on: bool) -> void:
	if _closed or on == graft:
		return
	_changing()
	graft = on
	_refresh()
	_anchor = choice_keys.get(on, null)


func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	if not goal_open:
		hint_level = 0
	_refresh()
	_anchor = try_key


func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07TrialNature.attempt(heal, foe, graft)
	hint_level = 0
	_refresh()
	return result


func again() -> Dictionary:
	if _closed or result.is_empty():
		return {}
	return fight()


func undo() -> void:
	if _closed or history.is_empty():
		return
	var c: Dictionary = history.pop_back()
	heal = String(c["heal"])
	foe = String(c["foe"])
	graft = bool(c["graft"])
	_clear_result()
	_refresh()


func reset() -> void:
	if _closed:
		return
	history.clear()
	_enter(heal)


func hint() -> void:
	if not can_hint():
		return
	hint_level += 1
	_refresh()
	_to_hint = true


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and not bool(result.get("met", false)) and hint_level < P07TrialNature.HINT_MAX


func close_window() -> void:
	if _closed:
		return
	_closed = true
	_clear_result()
	history.clear()
	if on_close.is_valid():
		on_close.call()
	hide()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.focus_mode != Control.FOCUS_NONE:
		_focus_back.grab_focus()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return num(fp)


static func _f(v: float) -> String:
	return num(StatMath.from_float(v))


static func renewal() -> String:
	return P07NatureGraftWindow.renewal()


static func wither() -> String:
	return P07NatureGraftWindow.wither()


static func card(short: String) -> String:
	return P07NatureGraftWindow.card(short)


func _sep() -> String:
	return "、" if UiText.lang == "zh" else ", "


func _zh() -> bool:
	return UiText.lang == "zh"


static func foe_name(f: String) -> String:
	match f:
		P07TrialNature.F_GUARD:
			return tx("f_guard") % card("guard")
		P07TrialNature.F_HARVEST:
			return tx("f_harvest") % card("reap")
		P07TrialNature.F_IMMUNE:
			return tx("f_immune") % wither()
	return tx("f_plain")


## What heals when (rated, as the sample gives it)
func heal_lines() -> Array[String]:
	var out: Array[String] = []
	var f := P07TrialNature.facts(heal, foe)
	for h in f["heals"]:
		if String(f["source"]) == P07NatureGraftPractice.SOURCE_REGEN:
			out.append(tx("x_regen") % [secs(int(h[0])), _f(P07NatureGraftPractice.REGEN_SEC), _f(float(h[1]))])
		else:
			out.append(tx("x_potion") % [secs(int(h[0])), _f(float(h[1]))])
	return out


func foe_line() -> String:
	var f := P07TrialNature.facts(heal, foe)
	var blows: PackedStringArray = []
	for b in f["blows"]:
		blows.append(tx("x_blow") % ([secs(int(b[0])), _f(float(b[1]))] if _zh() else [_f(float(b[1])), secs(int(b[0]))]))
	return tx("x_foe") % [_f(float(f["foe_hp"])), _sep().join(blows) if not blows.is_empty() else tx("x_no_blow")]


func rule_lines() -> Array[String]:
	var f := P07TrialNature.facts(heal, foe)
	var out: Array[String] = [tx("x_me") % _f(float(f["hp"])), tx("x_rule") % renewal()]
	if not (f["guard"] as Dictionary).is_empty():
		out.append(tx("x_guard") % [card("guard"), _f(float(f["guard"]["every"])), renewal()])
	if not (f["harvest"] as Dictionary).is_empty():
		var hv: Dictionary = f["harvest"]
		out.append(tx("x_harvest") % ([card("reap"), _f(float(hv["at"])), wither(), _f(float(hv["percent"]))] if _zh() else [card("reap"), _f(float(hv["at"])), _f(float(hv["percent"])), wither()]))
	if bool(f["immune"]):
		out.append(tx("x_immune") % wither())
	return out


## One heal row: [time, restored, original renewal, yours, sent · taken]
func row_cells(r: Dictionary) -> Array[String]:
	var at := tx("c_at_regen" if String(r["reason"]) == String(BattleEvent.REASON_REGEN) else "c_at_potion") % secs(int(r["t"]))
	var moved := tx("c_none") if int(r["move"]) == 0 else "%d · %d" % [int(r["move"]), int(r["landed"])]
	return [at, num(int(r["heal"])), tx("c_stacks") % str(int(r["base_n"])), tx("c_stacks") % str(int(r["n"])), moved]


func four_line(a: Dictionary) -> String:
	var g: Dictionary = a.get("grafted", {})
	if g.is_empty():
		return ""
	return tx("x_four") % [secs(int(g["t"])), num(int(g["heal"])), renewal(), str(int(g["n"])), str(int(g["move"])), str(int(g["landed"]))]


func end_cell(t: int, r: Dictionary) -> String:
	return tx("o_foe_down") % secs(t) if int(r.get("winner", -1)) == 0 else tx("o_time") % secs(t)


## Back on the original path: the guard / the reaping (when this fight has them), the foe's wither, the end
func compare_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var f := P07TrialNature.facts(heal, foe)
	if not (f["guard"] as Dictionary).is_empty():
		var gb: Array = a["guard"]["base"]
		var gc: Array = a["guard"]["chosen"]
		if gb.is_empty():
			out.append(tx("x_cmp_guard_none") % card("guard"))
		else:
			var c: Array = gc[0] if not gc.is_empty() else [int(gb[0][0]), 0, 0]
			out.append(tx("x_cmp_guard") % [card("guard"), secs(int(gb[0][0])), str(int(gb[0][1])), num(int(gb[0][2])), str(int(c[1])), num(int(c[2]))])
	if not (f["harvest"] as Dictionary).is_empty():
		var hb: Array = a["harvest"]["base"]
		var hc: Array = a["harvest"]["chosen"]
		if hb.is_empty():
			out.append(tx("x_cmp_harvest_none") % card("reap"))
		else:
			out.append(tx("x_cmp_harvest") % [card("reap"), secs(int(hb[0])), str(int(hb[1])), str(int(hc[1])) if not hc.is_empty() else tx("c_none")])
	out.append(tx("x_cmp_wither") % [wither(), str(int(a["wither"][0])), str(int(a["wither"][1]))])
	out.append(tx("x_cmp_end") % [end_cell(int(a["end"][0]), a["base"]), end_cell(int(a["end"][1]), a["chosen"])])
	return out


func verdict_line(a: Dictionary) -> String:
	if bool(a.get("met", false)):
		var g: Dictionary = a["grafted"]
		return tx("v_met") % [secs(int(g["t"])), str(int(g["keep"])), renewal(), str(int(g["landed"])), wither()]
	var parts: PackedStringArray = []
	for gp in a.get("gaps", []):
		parts.append(tx("g_" + String(gp)))
	return tx("v_miss") % ("，" if _zh() else ", ").join(parts)


func hint_lines(a: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for level in range(1, hint_level + 1):
		for raw in P07TrialNature.hint(a, level):
			var h := raw as Dictionary
			var key := String(h["key"])
			match key:
				"no_real":
					out.append(tx("h_no_real") % str(int(h["rated"])))
				"heal_row":
					out.append(tx("h_heal_row") % [secs(int(h["t"])), num(int(h["heal"])), str(int(h["n"])), tx("h_enough") if bool(h["enough"]) else ""])
				"landed":
					out.append(tx("h_landed") % [str(int(h["move"])), str(int(h["landed"]))])
				"immune":
					out.append(tx("h_immune") % wither())
				"could_take":
					out.append(tx("h_could_take") % [str(int(h["wither"])), wither()])
				_:
					out.append(tx("h_" + key))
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
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _refresh_list() -> void:
	_clear(_list)
	heal_keys.clear()
	foe_keys.clear()
	choice_keys.clear()
	_line_in(_list, tx("g_heal"), 17, GOLD)
	var row := _flow(_list, "Heals")
	for h in P07TrialNature.HEALS:
		var at := h
		heal_keys[h] = _chip(row, tx("h_" + h), h == heal, func(): pick_heal(at))
	_line_in(_list, tx("g_foe"), 17, GOLD)
	var fr := _flow(_list, "Foes")
	for f in P07TrialNature.TRAITS:
		var at := f
		foe_keys[f] = _chip(fr, foe_name(f), f == foe, func(): pick_foe(at))
	for line in heal_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, foe_line(), 15, INK)
	for line in rule_lines():
		_line_in(_list, line, 14, DIM)
	var goal_row := _flow(_list, "Goal")
	try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
	goal_row.add_child(try_key)
	if goal_open:
		_line_in(_list, tx("goal") % [renewal(), wither()], 16, GOLD)
	_line_in(_list, tx("g_choice"), 17, GOLD)
	var c := _flow(_list, "Choice")
	choice_keys[false] = _chip(c, tx("k_keep"), not graft, func(): pick_graft(false))
	choice_keys[true] = _chip(c, tx("k_graft"), graft, func(): pick_graft(true))
	_line_in(_list, tx("r_graft") % ([str(P07NatureGraft.MIN_GAIN), renewal(), wither()]), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	_line_in(_right, tx("tag"), 15, DIM)
	if (result["rows"] as Array).is_empty():
		_line_in(_right, tx("x_no_real") % renewal(), 15, GOLD)
	else:
		var grid := UiTheme.grid(5, 8)
		grid.name = "Heals"
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.add_child(grid)
		for text in [tx("c_time"), tx("c_real"), tx("c_base"), tx("c_mine"), tx("c_move")]:
			_line_in(grid, text, 15, GOLD)
		for raw in result["rows"]:
			var r := raw as Dictionary
			var ink := GOOD if int(r["landed"]) > 0 else (GOLD if int(r["move"]) > 0 else INK)
			for text in row_cells(r):
				_line_in(grid, text, 14, ink)
	var four := four_line(result)
	if four != "":
		_line_in(_right, four, 16, GOLD)
	_line_in(_right, tx("x_back"), 15, DIM)
	for line in compare_lines(result):
		_line_in(_right, line, 15, INK)
	if not goal_open:
		return
	_line_in(_right, verdict_line(result), 16, GOOD if bool(result["met"]) else GOLD)
	if hint_level > 0:
		_line_in(_right, tx("h_title") % [hint_level, P07TrialNature.HINT_MAX], 15, GOLD)
		for line in hint_lines(result):
			_line_in(_right, line, 15, INK)


func _refresh_keys() -> void:
	again_key.disabled = result.is_empty()
	undo_key.disabled = history.is_empty()
	hint_key.disabled = not can_hint()
	hint_key.visible = goal_open


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	_to_hint = false
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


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
