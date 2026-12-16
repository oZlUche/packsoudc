## P07-L2-02 carry-the-light practice window. Marked "practice only". Left: the group (one weapon day to night, two
## weapons in turn), the sample (plain foe, ends by day, flat block, higher block at night, out of stamina; one borrowed
## 40 / 80 comparison), what you and the foe have, the receiver (the pair: either weapon), this fight's choice (keep as is,
## or give up the basic day bonus once), and the rule in three lines. Right, after [Fight both]: the same fight as is and
## carried, side by side (the day's first hit, the receiver's first night hit, total dealt, how it ended), then by time
## what was given, passed, taken or lost and why, what it really did to the foe, whether strikes, random draws and night
## haste stayed the same, and what was found. Keys: [Fight both], [Start over], [Back]. Nothing is saved. Opened by
## tools/p07/p07_sun_carry.gd and tests only.
class_name P07SunCarryWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const KEEP := "keep"
const CARRY := "carry"

const TEXT := {
	"title": {"zh": "日神 · 借明（演练）", "en": "Sun · carry the light (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与数值只供演练", "en": "Practice only, does not affect a real run · foes and numbers for the practice only"},
	"g_group": {"zh": "演练", "en": "Practice"},
	"grp_single": {"zh": "单件跨昼夜", "en": "One weapon, day to night"},
	"grp_pair": {"zh": "两件交替", "en": "Two weapons in turn"},
	"g_scene": {"zh": "样本", "en": "Sample"},
	"s_s_even": {"zh": "常规对手", "en": "Plain foe"},
	"s_s_short": {"zh": "白昼本可打完", "en": "Could end by day"},
	"s_s_guard": {"zh": "夜里格挡更高", "en": "Higher block at night"},
	"s_s_drained": {"zh": "耐力见底", "en": "Out of stamina"},
	"s_p_a1": {"zh": "借样：日击 40、夜击 80", "en": "Borrowed: 40 by day, 80 at night"},
	"s_p_even": {"zh": "常规对手", "en": "Plain foe"},
	"s_p_short": {"zh": "白昼就打完", "en": "Over by day"},
	"s_p_block": {"zh": "固定格挡", "en": "Flat block"},
	"s_p_guard": {"zh": "夜里格挡更高", "en": "Higher block at night"},
	"f_weapon": {"zh": "%s：伤害 %s，每 %s 秒", "en": "%s: damage %s, every %s s"},
	"f_stamina": {"zh": "你的耐力 %s，每秒回 %s", "en": "Your stamina %s, %s a second"},
	"f_foe": {"zh": "对手：生命 %s，不出手", "en": "Foe: Health %s, never strikes"},
	"f_block": {"zh": "格挡 %s", "en": "block %s"},
	"f_night": {"zh": "格挡白天 %s、夜里 %s", "en": "block %s by day, %s at night"},
	"f_borrowed": {"zh": "借样：两件的伤害与冷却是借来的，只供对照", "en": "Borrowed: both weapons' damage and cooldown are borrowed for the comparison"},
	"f_clock": {"zh": "白昼 %s 秒、黑夜 %s 秒轮替：白昼伤害 +%s%%，黑夜急速 +%s%%；打 %s 秒", "en": "Day %s s and night %s s in turn: +%s%% damage by day, +%s%% haste at night; %s s fight"},
	"g_recv": {"zh": "接收者", "en": "Receiver"},
	"g_choice": {"zh": "这一战", "en": "This fight"},
	"k_keep": {"zh": "保持原样", "en": "Keep as is"},
	"k_carry": {"zh": "让出一次白昼增伤", "en": "Give up the day bonus once"},
	"r_1": {"zh": "每个白昼，第一下打中的武器让出基础的 %s%% 白昼增伤，存成一笔固定伤害，最多存一笔。", "en": "Each day, the first weapon to hit gives up the basic +%s%% day damage as one fixed amount; only one is kept."},
	"r_2": {"zh": "紧接着的黑夜里，接收者第一下打中时加上这一笔：不再吃暴击，不算火伤，也不多出手。", "en": "In the night right after, the receiver's first hit adds it: no second crit, not fire, no extra strike."},
	"r_3": {"zh": "别的武器先打中不会截走；到下一个白昼或战斗结束还没用上就作废。黑夜急速不变。", "en": "Other weapons do not take it; unused by the next day or the end of the fight, it is lost. Night haste is unchanged."},
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好接收者和这一战的做法，点“打一场对照”：同一个对手，原样和借明各打一场。", "en": "Not fought yet: pick the receiver and this fight's choice, then press Fight both: the same foe, once as is and once carried."},
	"h_keep": {"zh": "原样", "en": "As is"},
	"h_carry": {"zh": "借明", "en": "Carried"},
	"h_mine": {"zh": "%s（你的选择）", "en": "%s (your choice)"},
	"row_day": {"zh": "白昼第一下", "en": "Day's first hit"},
	"row_night": {"zh": "接收者夜里第一下", "en": "Receiver's first night hit"},
	"row_dealt": {"zh": "共打出", "en": "Total dealt"},
	"row_end": {"zh": "结局", "en": "Outcome"},
	"c_none": {"zh": "没有", "en": "none"},
	"c_down": {"zh": "%s 秒倒下", "en": "down at %s s"},
	"c_full": {"zh": "打满 %s 秒", "en": "full %s s"},
	"g_time": {"zh": "借明这一场，按时间：", "en": "The carried fight, by time:"},
	"l_give": {"zh": "%s 秒 · %s 白昼让出 %s（%s → %s）", "en": "%s s · %s gives up %s by day (%s → %s)"},
	"l_pass": {"zh": "%s 秒 · %s 夜里先打中，没有截走", "en": "%s s · %s hit first at night and did not take it"},
	"l_cash": {"zh": "%s 秒 · %s 夜里拿到 %s（%s → %s）", "en": "%s s · %s takes %s at night (%s → %s)"},
	"l_crit": {"zh": "，这一下暴击", "en": ", a crit"},
	"l_less": {"zh": "对手少掉 %s", "en": "the foe lost %s less"},
	"l_more": {"zh": "对手多掉 %s", "en": "the foe lost %s more"},
	"l_same": {"zh": "被挡下，对手掉的一样", "en": "blocked: the foe lost the same"},
	"l_over": {"zh": "这一下对手照样倒下，掉的一样", "en": "the foe fell to this hit either way and lost the same"},
	"l_lapse_day": {"zh": "%s 秒 · 又到白昼，%s 没用上：%s", "en": "%s s · day again, %s unused: %s"},
	"l_lapse_end": {"zh": "%s 秒 · 战斗结束，%s 没用上", "en": "%s s · the fight ended, %s unused"},
	"l_idle": {"zh": "夜里它一直停手", "en": "it never struck that night"},
	"l_nohit": {"zh": "夜里它没打中", "en": "it did not land a hit that night"},
	"l_skip": {"zh": "%s 秒 · %s 这一下没让：%s", "en": "%s s · %s did not give this hit: %s"},
	"y_stopped": {"zh": "被挡下", "en": "it was stopped"},
	"y_unsure": {"zh": "这一下的伤害分不清", "en": "its damage can not be split"},
	"y_no_share": {"zh": "没有白昼增伤", "en": "no day bonus on it"},
	"l_closed": {"zh": "这一战借不了：%s", "en": "Not this fight: %s"},
	"x_no_sun": {"zh": "没有日夜", "en": "no day and night"},
	"x_always_day": {"zh": "黑夜不会来", "en": "the night never comes"},
	"x_always_night": {"zh": "白昼不会来", "en": "the day never comes"},
	"x_overlap": {"zh": "有时同时算白昼和黑夜", "en": "some moments count as day and night at once"},
	"x_clock_stop": {"zh": "入夜后武器停手", "en": "weapons rest at night"},
	"x_no_basic": {"zh": "没有基础白昼增伤可让", "en": "no basic day bonus to give"},
	"x_no_receiver": {"zh": "没有选接收者", "en": "no receiver picked"},
	"x_receiver_gone": {"zh": "接收者不在或不会自己出手", "en": "the receiver is not there or does not strike by itself"},
	"sum": {"zh": "白昼一共少打 %s，夜里多打 %s：%s", "en": "%s less by day, %s more at night: %s"},
	"n_even": {"zh": "打平", "en": "even"},
	"n_up": {"zh": "净多 %s", "en": "%s more in all"},
	"n_down": {"zh": "净少 %s", "en": "%s less in all"},
	"o_later": {"zh": "借明让对手晚 %s 秒倒下", "en": "Carried, the foe fell %s s later"},
	"o_sooner": {"zh": "借明让对手早 %s 秒倒下", "en": "Carried, the foe fell %s s sooner"},
	"chk_ok": {"zh": "两场的出手时刻、随机抽取都一样；黑夜急速 +%s%% 没变", "en": "Both fights struck at the same moments with the same random draws; night haste +%s%% unchanged"},
	"chk_bad": {"zh": "两场的出手或随机不一样", "en": "The fights' strikes or random draws differ"},
	"v_found": {"zh": "发现：夜里那一下因为这一笔真的多打了 %s", "en": "Found: that night hit really did %s more because of it"},
	"v_zero": {"zh": "拿到了，可被挡下，对手没多掉：不算发现", "en": "Taken, but blocked: the foe lost nothing more, not a discovery"},
	"v_over": {"zh": "拿到了，可那一下对手照样倒下，没多掉：不算发现", "en": "Taken, but the foe fell to that hit either way and lost nothing more: not a discovery"},
	"v_lost": {"zh": "让出的没用上：不算发现", "en": "What was given went unused: not a discovery"},
	"v_keep": {"zh": "你选了保持原样：这一战不让出，借明只作对照", "en": "You chose to keep as is: nothing is given this fight; the carried fight is only for comparison"},
}

## The group, sample, receiver ("a" / "b") and this fight's choice (KEEP / CARRY)
var group := P07SunCarryPractice.GROUP_SINGLE
var scene := "s_even"
var recv := "a"
var choice := CARRY
## The last [method P07SunCarryPractice.compare] ({} = not fought)
var result: Dictionary = {}
var group_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var recv_keys: Dictionary = {}
var choice_keys: Dictionary = {}
var fight_key: Button = null
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _grid: GridContainer = null
var _closed := false
var _follow := 0
var _anchor: Control = null
var _keep_left := 0


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## Open on [param host] at sample [param at]
static func open(host: Node, at: String = "s_even") -> P07SunCarryWindow:
	if host == null:
		return null
	var w := P07SunCarryWindow.new()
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
## The group: its first sample, the receiver back to the default (the pair: the heavier weapon), the choice to carry
func pick_group(g: String) -> void:
	if _closed or not (g in P07SunCarryPractice.GROUPS):
		return
	pick_scene(P07SunCarryPractice.scenes_of(g)[0])
	_anchor = group_keys.get(g, null)


## The sample: the receiver back to the default, the choice to carry, nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if P07SunCarryPractice.SCENES.has(at) else "s_even"
	group = P07SunCarryPractice.group_of(scene)
	recv = "b" if group == P07SunCarryPractice.GROUP_PAIR else "a"
	choice = CARRY
	result = {}
	_refresh()
	_keep_left = 0
	_anchor = scene_keys.get(scene, null)


func pick_recv(k: String) -> void:
	if _closed or not (k in P07SunCarryPractice.keys_of(scene)):
		return
	recv = k
	result = {}
	_refresh()
	_anchor = recv_keys.get(k, null)


func pick_choice(c: String) -> void:
	if _closed or not (c in [KEEP, CARRY]):
		return
	choice = c
	result = {}
	_refresh()
	_anchor = choice_keys.get(c, null)


## [Fight both]: as is and carried, the same foe (practice copies)
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07SunCarryPractice.compare(scene, recv)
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
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else "%.1f" % v


static func secs(fp: int) -> String:
	return "%.1f" % StatMath.to_float(fp)


## Weapon [param k]'s name in this sample
func weapon_name(k: String) -> String:
	var d := P07SunCarryPractice.weapon_def(scene, k)
	return Names.of(d) if d != null else k


## The weapon of uid [param uid] in fight [param r]
func name_of(r: Dictionary, uid: int) -> String:
	var k := P07SunCarryPractice.key_of(r, uid)
	return weapon_name(k) if k != "" else "?"


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	for k in P07SunCarryPractice.keys_of(scene):
		var d := P07SunCarryPractice.weapon_def(scene, k)
		var cd := 0.0
		for r in d.combat.rules:
			if (r as AbilityRule).cadence is CooldownCadence:
				cd = ((r as AbilityRule).cadence as CooldownCadence).seconds
				break
		out.append(tx("f_weapon") % [weapon_name(k), num(StatMath.from_float(float(d.combat.base_stats.get("damage", 0.0)))), num(StatMath.from_float(cd))])
	var row: Dictionary = P07SunCarryPractice.SCENES[scene]
	if row.has("stamina"):
		out.append(tx("f_stamina") % [num(StatMath.from_float(float(row["stamina"]))), num(StatMath.from_float(float(row.get("regen_stamina", 0.0))))])
	var foe := tx("f_foe") % num(StatMath.from_float(float(row.get("hp", 0.0))))
	if float(row.get("block", 0.0)) > 0.0:
		foe += (" · " + tx("f_block") % num(StatMath.from_float(float(row["block"]))))
	if bool(row.get("shield", false)):
		var g := _night_block(row)
		foe += (" · " + tx("f_night") % [num(g.x), num(g.y)])
	out.append(foe)
	var sun := P07SunCarryPractice.sun_effect(P07SunCarryPractice.sun_rule())
	out.append(tx("f_clock") % [num(StatMath.from_float(sun.day_sec)), num(StatMath.from_float(sun.night_sec)), num(StatMath.from_float(sun.day_damage)),
		num(StatMath.from_float(sun.night_haste)), num(StatMath.from_float(P07SunCarryPractice.seconds_of(scene)))])
	return out


## The foe's block by day and at night (its shield, and the veil on top at night), as its own rule fills it in
static func _night_block(row: Dictionary) -> Vector2i:
	var shield := P07SunCarryPractice.items().get_def(P07SunCarryPractice.SHIELD)
	var day := StatMath.from_float(float(shield.combat.base_stats.get("block", 0.0)))
	var add := StatMath.from_float(float(roundi(StatMath.to_float(day) * float(row.get("veil", 0.0)) / 100.0)))
	return Vector2i(day, day + add)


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


## The side-by-side rows: [[name, as is, carried], ...] (the first day's give, the first night's take)
func table_rows() -> Array:
	var keep: Dictionary = result["keep"]
	var carry: Dictionary = result["carry"]
	var acc: Dictionary = carry["account"]
	var rows: Array = []
	var gives: Array = acc["gives"]
	if gives.is_empty():
		rows.append([tx("row_day"), tx("c_none"), tx("c_none")])
	else:
		var g := gives[0] as Dictionary
		rows.append([tx("row_day"), num(int(g["raw_before"])), num(int(g["raw_after"]))])
	var cashes: Array = acc["cashes"]
	var night := _first_night_hit(keep)
	if cashes.is_empty():
		var v := num(int(night["raw"])) if not night.is_empty() else tx("c_none")
		rows.append([tx("row_night"), v, v])
	else:
		var k := cashes[0] as Dictionary
		rows.append([tx("row_night"), num(int(k["raw_before"])), num(int(k["raw_after"]))])
	rows.append([tx("row_dealt"), num(int(keep["dealt"])), num(int(carry["dealt"]))])
	rows.append([tx("row_end"), end_cell(keep), end_cell(carry)])
	return rows


## The receiver's first hit in the first night of [param r] ({} = none)
func _first_night_hit(r: Dictionary) -> Dictionary:
	var sun := P07SunCarryPractice.sun_effect(P07SunCarryPractice.sun_rule())
	var from := StatMath.from_float(sun.day_sec)
	var to := from + StatMath.from_float(sun.night_sec)
	for h in r["hits"]:
		var hit := h as Dictionary
		if String(hit["key"]) == recv and int(hit["t"]) >= from and int(hit["t"]) < to:
			return hit
	return {}


func end_cell(r: Dictionary) -> String:
	if int(r["dead_at"]) >= 0:
		return tx("c_down") % secs(int(r["dead_at"]))
	return tx("c_full") % secs(int(r["end"]))


## The carried fight's lines, by time, in words
func time_lines() -> Array[String]:
	var carry: Dictionary = result["carry"]
	var out: Array[String] = []
	var landed := {}
	for raw in carry["lines"]:
		var l := raw as Dictionary
		if String(l["act"]) == String(P07SunCarry.A_LANDED):
			landed["%s/%d" % [String(l["of"]), int(l["t"])]] = l
	for raw in carry["lines"]:
		var l := raw as Dictionary
		var t := secs(int(l["t"]))
		match StringName(String(l["act"])):
			P07SunCarry.A_CLOSED:
				out.append(tx("l_closed") % tx("x_" + String(l["why"])))
			P07SunCarry.A_GIVE:
				var line := tx("l_give") % [t, name_of(carry, int(l["uid"])), num(int(l["diff"])), num(int(l["raw_before"])), num(int(l["raw_after"]))]
				out.append(line + _crit(l) + _effect(landed.get("give/%d" % int(l["t"]), {})))
			P07SunCarry.A_PASS:
				out.append(tx("l_pass") % [t, name_of(carry, int(l["uid"]))])
			P07SunCarry.A_CASH:
				var line := tx("l_cash") % [t, name_of(carry, int(l["uid"])), num(int(l["diff"])), num(int(l["raw_before"])), num(int(l["raw_after"]))]
				out.append(line + _crit(l) + _effect(landed.get("cash/%d" % int(l["t"]), {})))
			P07SunCarry.A_LAPSE:
				if String(l["why"]) == String(P07SunCarry.L_DAY_AGAIN):
					out.append(tx("l_lapse_day") % [secs(int(l["at"])), num(int(l["diff"])), tx("l_idle") if int(l["seen"]) == 0 else tx("l_nohit")])
				else:
					out.append(tx("l_lapse_end") % [secs(int(l["at"])), num(int(l["diff"]))])
			P07SunCarry.A_SKIP:
				out.append(tx("l_skip") % [t, name_of(carry, int(l["uid"])), tx("y_" + String(l["why"]))])
	return out


func _crit(l: Dictionary) -> String:
	return tx("l_crit") if bool(l.get("crit", false)) else ""


func _effect(l: Dictionary) -> String:
	if l.is_empty():
		return ""
	var c := int(l["change"])
	var sep := "；" if UiText.lang == "zh" else "; "
	if c > 0:
		return sep + tx("l_more") % num(c)
	if c < 0:
		return sep + tx("l_less") % num(-c)
	return sep + tx("l_over" if _overkill(l) else "l_same")


## A landed step that changed nothing because the target had no room left for the difference (it fell to the hit either
## way), not because the hit was stopped
static func _overkill(l: Dictionary) -> bool:
	return int(l.get("change", 0)) == 0 and int(l.get("final", 0)) != int(l.get("final_other", 0))


func sum_line() -> String:
	var acc: Dictionary = result["carry"]["account"]
	var net := int(acc["gain"]) + int(acc["loss"])
	var tail := tx("n_even") if net == 0 else (tx("n_up") % num(net) if net > 0 else tx("n_down") % num(-net))
	return tx("sum") % [num(-int(acc["loss"])), num(int(acc["gain"])), tail]


func outcome_line() -> String:
	var a := int(result["keep"]["dead_at"])
	var b := int(result["carry"]["dead_at"])
	if a < 0 or b < 0 or a == b:
		return ""
	return tx("o_later") % secs(b - a) if b > a else tx("o_sooner") % secs(a - b)


func check_line() -> String:
	var ch: Dictionary = result["checks"]
	if bool(ch["fires_same"]) and bool(ch["rolls_same"]) and bool(ch["same_as_base"]):
		return tx("chk_ok") % num(StatMath.from_float(P07SunCarryPractice.sun_effect(P07SunCarryPractice.sun_rule()).night_haste))
	return tx("chk_bad")


func verdict_line() -> String:
	var acc: Dictionary = result["carry"]["account"]
	if String(acc["closed"]) != "":
		return ""
	if bool(acc["discovered"]):
		return tx("v_found") % num(int(acc["gain"]))
	if int(acc["cashed"]) > 0:
		for raw in result["carry"]["lines"]:
			var l := raw as Dictionary
			if String(l["act"]) == String(P07SunCarry.A_LANDED) and String(l["of"]) == String(P07SunCarry.A_CASH) and _overkill(l):
				return tx("v_over")
		return tx("v_zero")
	return tx("v_lost")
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
	group_keys.clear()
	scene_keys.clear()
	recv_keys.clear()
	choice_keys.clear()
	_line_in(_list, tx("g_group"), 17, GOLD)
	var groups := _flow(_list, "Groups")
	for g in P07SunCarryPractice.GROUPS:
		var at := g
		group_keys[g] = _chip(groups, tx("grp_" + g), g == group, func(): pick_group(at))
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07SunCarryPractice.scenes_of(group):
		var at := s
		scene_keys[s] = _chip(samples, tx("s_" + s), s == scene, func(): pick_scene(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	if P07SunCarryPractice.is_borrowed(scene):
		_line_in(_list, tx("f_borrowed"), 14, DIM)
	_line_in(_list, tx("g_recv"), 17, GOLD)
	var rk := _flow(_list, "Receiver")
	for k in P07SunCarryPractice.keys_of(scene):
		var at := k
		recv_keys[k] = _chip(rk, weapon_name(k), k == recv, func(): pick_recv(at))
	_line_in(_list, tx("g_choice"), 17, GOLD)
	var ck := _flow(_list, "Choice")
	for c in [KEEP, CARRY]:
		var at: String = c
		choice_keys[c] = _chip(ck, tx("k_" + c), c == choice, func(): pick_choice(at))
	var basic := num(StatMath.from_float(P07SunCarry.basic()))
	_line_in(_list, tx("r_1") % basic, 14, DIM)
	_line_in(_list, tx("r_2"), 14, DIM)
	_line_in(_list, tx("r_3"), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	if choice == KEEP:
		_line_in(_right, tx("v_keep"), 16, GOLD)
	_grid = GridContainer.new()
	_grid.name = "Table"
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_theme_constant_override("v_separation", 4)
	_right.add_child(_grid)
	var head_keep := tx("h_keep") if choice != KEEP else tx("h_mine") % tx("h_keep")
	var head_carry := tx("h_carry") if choice != CARRY else tx("h_mine") % tx("h_carry")
	for cell in [["", DIM], [head_keep, GOLD], [head_carry, GOLD]]:
		_cell(String(cell[0]), cell[1] as Color, 15)
	for row in table_rows():
		_cell(String(row[0]), DIM, 15)
		_cell(String(row[1]), INK, 15)
		_cell(String(row[2]), INK, 15)
	_line_in(_right, tx("g_time"), 16, GOLD)
	for line in time_lines():
		_line_in(_right, line, 15, INK)
	var acc: Dictionary = result["carry"]["account"]
	if String(acc["closed"]) == "":
		_line_in(_right, sum_line(), 16, GOLD)
	var o := outcome_line()
	if o != "":
		_line_in(_right, o, 15, INK)
	_line_in(_right, check_line(), 14, DIM)
	var v := verdict_line()
	if v != "":
		_line_in(_right, v, 16, GOLD)


func _cell(text: String, ink: Color, px: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.custom_minimum_size.x = 1.0
	UiTheme.label(label, px, ink)
	label.text = text
	_grid.add_child(label)
	return label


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
