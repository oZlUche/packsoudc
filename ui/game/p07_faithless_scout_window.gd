## P07-1V practice window: the P07-1T card pick with 01P3 Hiding Place and 01S3 Peek settled as well. The right column
## adds the bag's gap ([member P07FaithlessScout.hide_spots]), the fight nodes next to you, Peek (its map time first,
## then the first seconds with the bag as it is) and a practice fight start for Hiding Place. Nothing is saved.
class_name P07FaithlessScoutWindow
extends P07FaithlessChoiceWindow

const STEXT := {
	"title": {"zh": "安德烈乌斯 · 藏身与探头（演练）", "en": "Andreus · Hiding Place and Peek (practice)"},
	# Hiding Place on the bag as it is
	"h_ready": {"zh": "藏身：包里留着 2×2 空位，开战就生效", "en": "Hiding Place: a bag keeps a free 2x2 gap; it works when a fight starts"},
	"h_many": {"zh": "（%d 处，只算一次）", "en": " (%d of them, counted once)"},
	"h_no_block": {"zh": "藏身：没有哪只包里留着 2×2 空位，开战不生效", "en": "Hiding Place: no bag keeps a free 2x2 gap; it does nothing this fight"},
	"h_cross_only": {"zh": "藏身：两只包拼出的 2×2 不算，开战不生效", "en": "Hiding Place: a 2x2 gap made by two bags does not count; it does nothing this fight"},
	"h_not_held": {"zh": "藏身：没拿这张牌", "en": "Hiding Place: not taken"},
	"h_paused": {"zh": "藏身：暂停中，不生效", "en": "Hiding Place: paused, does nothing"},
	"k_fill": {"zh": "往空位放一件", "en": "Fill the gap"},
	"k_unfill": {"zh": "放回原处", "en": "Put it back"},
	# fight nodes next to you
	"t_head": {"zh": "身边的战点（走过去之前）", "en": "Fights next to you (before you walk in)"},
	"t_unknown_name": {"zh": "看不清是谁", "en": "cannot tell who"},
	"t_scouted": {"zh": " · 本章探过", "en": " · peeked this chapter"},
	"t_not_normal": {"zh": "%s：只对普通战点", "en": "%s: normal fights only"},
	"t_unknown_foe": {"zh": "%s：对手未知，不能探头", "en": "%s: the foe is unknown, no Peek"},
	"t_visited": {"zh": "%s：已经走过", "en": "%s: walked already"},
	"t_none": {"zh": "身边没有战点", "en": "No fight next to you"},
	# Peek before paying
	"q_cost": {"zh": "探头花 1 点地图时间：倒计时 %d → %d", "en": "Peek takes 1 map time: countdown %d to %d"},
	"q_no_countdown": {"zh": "探头花 1 点地图时间", "en": "Peek takes 1 map time"},
	"q_ends": {"zh": "花掉它倒计时就归零：行动失败", "en": "Paying it runs the countdown out: the run fails"},
	"q_hunters": {"zh": "这之后够得着你的猎手：%s", "en": "Hunters that could reach you after it: %s"},
	"q_again": {"zh": "这一战本章探过：再看不花时间", "en": "Peeked this chapter: looking again is free"},
	"k_scout": {"zh": "探头", "en": "Peek"},
	"k_again": {"zh": "再看一眼", "en": "Look again"},
	"k_fight": {"zh": "开战（演练）", "en": "Fight (practice)"},
	"k_drop": {"zh": "取消", "en": "Cancel"},
	# what Peek shows
	"s_head": {"zh": "按当前摆法估算开场 %d 秒（不计随机效果）", "en": "Opening %d seconds with this layout (random effects excluded)"},     # QA-Faithless-Scout：裁定原文
	"s_same": {"zh": "本章探过：背包和当时一样", "en": "Peeked this chapter: the bag is as it was"},
	"s_changed": {"zh": "本章探过：背包和当时不一样了，下面仍是当时的估算", "en": "Peeked this chapter: the bag has changed since; this is still the first estimate"},
	"s_first_me": {"zh": "先出手：你，%s %s 秒（对手 %s）", "en": "First to strike: you, %s at %s s (the foe: %s)"},
	"s_first_foe": {"zh": "先出手：对手，%s %s 秒（你 %s）", "en": "First to strike: the foe, %s at %s s (you: %s)"},
	"s_first_both": {"zh": "先出手：双方同时，%s 秒", "en": "First to strike: both at once, %s s"},
	"s_first_none": {"zh": "先出手：%s", "en": "First to strike: %s"},
	"s_at": {"zh": "%s 秒", "en": "%s s"},
	"s_short": {"zh": "你首次缺耐：%s %s 秒", "en": "Your first stamina miss: %s at %s s"},
	"s_short_none": {"zh": "你首次缺耐：%s", "en": "Your first stamina miss: %s"},
	"s_loss": {"zh": "预计首次掉血：%s 秒（%s）", "en": "Estimated time to first Health loss: %s s (%s)"},     # QA-Faithless-Scout：藏身算进去之后的
	"s_loss_none": {"zh": "预计首次掉血：%s", "en": "Estimated time to first Health loss: %s"},
	"s_dot": {"zh": "持续伤害", "en": "damage over time"},
	"s_unseen": {"zh": "前 %d 秒内未见", "en": "not seen in the first %d s"},
	"s_unknown": {"zh": "未知", "en": "Unknown"},     # QA-Faithless-Scout：裁定原文
	"s_ended": {"zh": "%s 秒就有一方倒下", "en": "a side falls at %s s"},
	"s_still": {"zh": "这一战还在前面：探头不花偷袭、不加护盾", "en": "The fight is still ahead: Peek spends no ambush and gives no shield"},
	# the practice fight start
	"f_head": {"zh": "开战（演练，不结算）：%s · %s", "en": "Fight (practice, nothing settled): %s · %s"},
	"f_on": {"zh": "藏身生效", "en": "Hiding Place works"},
	"f_off": {"zh": "藏身不生效", "en": "Hiding Place does nothing"},
	"f_hit": {"zh": "%s 秒 %s 扣 %d", "en": "%s s %s costs %d"},
	"f_cut": {"zh": "，藏身挡 %d", "en": ", Hiding Place takes %d"},
	"f_whole": {"zh": "（全挡）", "en": " (all of it)"},
	"f_dot": {"zh": "%s 秒 持续伤害扣 %d（藏身不管）", "en": "%s s damage over time costs %d (not Hiding Place's)"},
	"f_loss": {"zh": "首次实际掉血：%s（不算藏身 %s）", "en": "First Health actually lost: %s (without Hiding Place: %s)"},
	"f_none": {"zh": "前 %d 秒没有会扣血的敌方直接命中", "en": "No enemy direct hit costs Health in the first %d s"},
	# the selected card
	"v_now_hide": {"zh": "现在：%s", "en": "Now: %s"},
	"n_ready": {"zh": "包里留着 2×2 空位，开战就生效", "en": "a bag keeps a free 2x2 gap, it would work"},
	"n_no_block": {"zh": "没有哪只包里留着 2×2 空位", "en": "no bag keeps a free 2x2 gap"},
	"n_cross_only": {"zh": "只有两只包拼出的 2×2，不算", "en": "only two bags together make a 2x2 gap, which does not count"},
	"v_next_hide": {"zh": "下次：每场开战按当时的背包看一次；第一下会扣血的敌方直接命中最多抵 18", "en": "Next: each fight start looks at the bag then; the first enemy direct hit that costs Health loses up to 18"},
	"v_now_scout": {"zh": "现在：身边能探头的普通战点 %d 个", "en": "Now: %d normal fights next to you can be peeked at"},
	"v_next_scout": {"zh": "下次：走向已知对手的普通战点前，花 1 点地图时间看开场 4 秒；同一战点本章只看一次", "en": "Next: before walking into a known normal fight, 1 map time shows the first 4 s; once a fight a chapter"},
	# log
	"l_scout": {"zh": "探头%s：倒计时 −%d", "en": "Peeked at %s: countdown −%d"},
	"l_again": {"zh": "再看%s：不花时间", "en": "Looked at %s again: free"},
	"l_fight": {"zh": "开战演练%s：%s", "en": "Practice fight start %s: %s"},
	"l_fill": {"zh": "把%s放进空位", "en": "Put %s into the gap"},
	"l_unfill": {"zh": "把%s放回原处", "en": "Put %s back"},
	"l_expired": {"zh": "探头时倒计时用完：行动失败", "en": "The countdown ran out on a Peek: the run failed"},
	# answers
	"x_not_held": {"zh": "没拿探头", "en": "Peek not taken"},
	"x_paused": {"zh": "暂停中，不生效", "en": "Paused, does nothing"},
	"x_not_near": {"zh": "不在身边", "en": "Not next to you"},
	"x_unknown_foe": {"zh": "对手未知，不能探头", "en": "The foe is unknown, no Peek"},
	"x_not_normal": {"zh": "只对普通战点", "en": "Normal fights only"},
	"x_visited": {"zh": "已经走过", "en": "Walked already"},
	"x_run_over": {"zh": "这一趟已经结束", "en": "This trip is over"},
	"x_expired": {"zh": "倒计时用完：行动失败", "en": "The countdown ran out: the run failed"},
	"x_no_fill": {"zh": "没有能放的东西或空位", "en": "Nothing to move or nowhere to put it"},
}

## The fight node chosen (-1 = none)
var target := -1
var target_keys: Dictionary = {}
var scout_key: Button = null
var fight_key: Button = null
var drop_key: Button = null
var fill_key: Button = null
## What Peek answered last for [member target] ({} = nothing shown)
var shown: Dictionary = {}
## Frames left to keep the answer just given (a Peek or a practice fight start) at the top of the right column while
## the column settles; [member _anchor] is its first line
var _follow := 0
var _anchor: Control = null
var _peek_at: Control = null
var _fight_at: Control = null


static func stx(key: String) -> String:
	return UiText.pick(STEXT[key], key) if STEXT.has(key) else tx(key)


## Open on [param host] over [param sample] (read only); [param declared] = the explicit faithless choice
static func open_scout(host: Node, sample: RunState, declared: bool = true) -> P07FaithlessScoutWindow:
	if host == null or sample == null:
		return null
	var w := P07FaithlessScoutWindow.new()
	w.plan = P07FaithlessScout.new(sample, declared)
	w.plan.start()
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	super.start()
	title = stx("title")


func sp() -> P07FaithlessScout:
	return plan as P07FaithlessScout


## QA-Faithless-Scout (ruling 2026-12-16): this window's chips only, not the stone theme. A chosen chip reads in light
## ink on its dark stone; every chip here takes keyboard focus and shows a gold ring then, kept on the same chip when
## the columns are built again
func _refresh() -> void:
	var held := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			held = String(k)
	super._refresh()
	keys = chips()
	for k in keys:
		var b := keys[k] as StoneChip
		b.set_state_ink("on", INK)
		b.focus_ring(GOLD)
	if held != "" and keys.has(held) and is_inside_tree():
		(keys[held] as Control).grab_focus()


## The chips the window shows now: "t<node>" fights next to you, "c<card>" cards, "g<n>" generic cards, "u<uid>" tray
func chips() -> Dictionary:
	var out := {}
	for id in target_keys:
		out["t%d" % int(id)] = target_keys[id]
	for cid in card_keys:
		out["c" + String(cid)] = card_keys[cid]
	for i in generic_keys.size():
		out["g%d" % i] = generic_keys[i]
	for uid in tray_keys:
		out["u%d" % int(uid)] = tray_keys[uid]
	for k in out.keys():
		if not is_instance_valid(out[k]) or not (out[k] is StoneChip):
			out.erase(k)
	return out


#region actions
## Choose a fight node next to you
func pick_target(node_id: int) -> void:
	if _closed:
		return
	if node_id != target:
		shown = {}
	target = node_id
	flash = ""
	_refresh()


func drop_target() -> void:
	target = -1
	shown = {}
	_refresh()


## [Peek] / [Look again] on the chosen node
func peek() -> Dictionary:
	if _closed or target < 0:
		return {}
	var q := sp().scout_quote(target)
	var got := sp().scout(target)
	var why := String(got["reason"])
	if why == "":
		shown = got
		if bool(got["again"]):
			log_lines.push_front(stx("l_again") % foe_name(target))
		else:
			log_lines.push_front(stx("l_scout") % [foe_name(target), maxi(0, int(q["cost"]))])
		flash = ""
	else:
		flash = _answer(why)
		if why == P07FaithlessScout.X_EXPIRED:
			log_lines.push_front(stx("l_expired"))
	_refresh()
	_follow = 6 if why == "" else 0
	_anchor = _peek_at
	return got


## [Fight (practice)] on the chosen node: the bag as it is now, Hiding Place against the first hits
func fight() -> Dictionary:
	if _closed or target < 0:
		return {}
	var got := sp().fight_trial(target)
	var why := String(got["reason"])
	if why == "":
		log_lines.push_front(stx("l_fight") % [foe_name(target), stx("f_on") if String(got["why"]) == "" else stx("f_off")])
		flash = ""
	else:
		flash = _answer(why)
	_refresh()
	_follow = 6 if why == "" else 0
	_anchor = _fight_at
	return got


func _process(_delta: float) -> void:
	if _follow <= 0 or _right == null or not is_instance_valid(_anchor):
		return
	_follow -= 1
	(_right.get_parent() as ScrollContainer).scroll_vertical = maxi(0, int(_anchor.position.y) - 6)


## Put the filler into the gap / back
func toggle_fill() -> String:
	if _closed:
		return ""
	var uid := sp().filler()
	var back := sp().fills.has(uid)
	var why := sp().toggle_fill(uid)
	if why == "":
		log_lines.push_front(stx("l_unfill" if back else "l_fill") % item_name(uid))
	flash = _answer(why)
	_refresh()
	return why


func save_and_load() -> Dictionary:
	target = -1
	shown = {}
	return super.save_and_load()


func next_chapter() -> Dictionary:
	target = -1
	shown = {}
	return super.next_chapter()


func restart() -> void:
	target = -1
	shown = {}
	super.restart()


func _answer(reason: String) -> String:
	if reason != "" and STEXT.has("x_" + reason):
		return stx("x_" + reason)
	return super._answer(reason)
#endregion


#region texts
## Seconds from fixed-point time
static func secs(t: int) -> String:
	return "%.1f" % StatMath.to_float(t)


## Who is at [param node_id], as a player sees it
func foe_name(node_id: int) -> String:
	var r := plan.run
	var n := r.map.get_node(node_id) if r != null and r.map != null else null
	if n == null or not EnemyKit.has_enemy(n.content) or NodeTooltip.hides_enemy(r, n):
		return stx("t_unknown_name")
	var def := r.events.enemies.enemy(StringName(String(n.content.get("enemy", "")))) if r.events.enemies != null else null
	return "【%s】" % EnemyKit.title_of(n.content, def)


## An item of a try by its uid (either side)
func try_item(t: Dictionary, uid: int) -> String:
	var id := String((t.get("names", {}) as Dictionary).get(str(uid), ""))
	var def := plan.run.items.get_def(StringName(id)) if plan.run != null and id != "" else null
	return "【%s】" % Names.of(def) if def != null else ""


func hide_line() -> String:
	var why := sp().hide_why()
	if why != "":
		return stx("h_" + why)
	var n := P07FaithlessScout.hide_spots(plan.run.board).size()
	return stx("h_ready") + (stx("h_many") % n if n > 1 else "")


func _seen(state: String, seconds: int) -> String:
	return stx("s_unknown") if state == P07FaithlessScout.R_UNKNOWN else stx("s_unseen") % seconds


## A side's own first strike, next to the other side's: its time, or unseen / unknown
func _side_at(row: Dictionary, seconds: int) -> String:
	return stx("s_at") % secs(int(row["t"])) if String(row["state"]) == P07FaithlessScout.R_SEEN else _seen(String(row["state"]), seconds)


## Peek's lines for what is shown
func peek_lines() -> Array[String]:
	var lines: Array[String] = []
	if shown.is_empty():
		return lines
	var t: Dictionary = shown["try"]
	var n := int(round(float(t.get("seconds", P07FaithlessScout.SCOUT_SEC))))
	if bool(shown.get("again", false)):
		lines.append(stx("s_changed") if bool(shown.get("changed", false)) else stx("s_same"))
	lines.append(stx("s_head") % n)
	var rows := P07FaithlessScout.scout_rows(t)
	var first: Dictionary = rows["first"]
	var me: Dictionary = first["me"]
	var foe: Dictionary = first["foe"]
	match String(first["who"]):
		"me":
			lines.append(stx("s_first_me") % [try_item(t, int(me["uid"])), secs(int(me["t"])), _side_at(foe, n)])
		"foe":
			lines.append(stx("s_first_foe") % [try_item(t, int(foe["uid"])), secs(int(foe["t"])), _side_at(me, n)])
		"both":
			lines.append(stx("s_first_both") % secs(int(first["t"])))
		_:
			lines.append(stx("s_first_none") % _seen(String(first["state"]), n))
	var short: Dictionary = rows["short"]
	if String(short["state"]) == P07FaithlessScout.R_SEEN:
		lines.append(stx("s_short") % [try_item(t, int(short["uid"])), secs(int(short["t"]))])
	else:
		lines.append(stx("s_short_none") % _seen(String(short["state"]), n))
	var loss: Dictionary = rows["loss"]
	if String(loss["state"]) == P07FaithlessScout.R_SEEN:
		lines.append(stx("s_loss") % [secs(int(loss["t"])), stx("s_dot") if bool(loss["dot"]) else try_item(t, int(loss["uid"]))])
	else:
		lines.append(stx("s_loss_none") % _seen(String(loss["state"]), n))
	if String(rows["ended"]["state"]) == P07FaithlessScout.R_SEEN:
		lines.append(stx("s_ended") % secs(int(t["ended"])))
	lines.append(stx("s_still"))
	return lines


## The practice fight start's lines (the last one made, for the chosen node)
func fight_lines() -> Array[String]:
	var lines: Array[String] = []
	var f := sp().fight
	if f.is_empty() or int(f.get("node", -1)) != target:
		return lines
	var t: Dictionary = f["try"]
	var n := int(round(float(t.get("seconds", P07FaithlessScout.FIGHT_SEC))))
	var on := String(f["why"]) == ""
	lines.append(stx("f_head") % [foe_name(target), stx("f_on") if on else stx("f_off")])
	var led: Dictionary = f["with"]
	var shown_rows := 0
	for raw in led["rows"]:
		var row := raw as Dictionary
		if int(row["hp"]) <= 0 and not bool(row["dot"]):
			continue
		if bool(row["dot"]):
			lines.append(stx("f_dot") % [secs(int(row["t"])), StatMath.to_int(int(row["hp"]))])
		else:
			var line := stx("f_hit") % [secs(int(row["t"])), try_item(t, int(row["uid"])), StatMath.to_int(int(row["hp"]))]
			if int(row["cut"]) > 0:
				line += stx("f_cut") % StatMath.to_int(int(row["cut"])) + (stx("f_whole") if int(row["left"]) == 0 else "")
			lines.append(line)
		shown_rows += 1
		if shown_rows >= 3 and (not on or bool(led["used"])):
			break
	if int((f["without"] as Dictionary)["first_loss"]) < 0:
		lines.append(stx("f_none") % n)
	else:
		var with_at := stx("s_at") % secs(int(led["first_loss"])) if int(led["first_loss"]) >= 0 else stx("s_unseen") % n
		lines.append(stx("f_loss") % [with_at, stx("s_at") % secs(int((f["without"] as Dictionary)["first_loss"]))])
	return lines


## Peek's cost before paying, for the chosen node
func quote_lines() -> Array[String]:
	var lines: Array[String] = []
	if target < 0 or not shown.is_empty():
		return lines
	var q := sp().scout_quote(target)
	if String(q["reason"]) != "":
		return lines
	if bool(q["again"]):
		lines.append(stx("q_again"))
		return lines
	if int(q["left"]) >= 0:
		lines.append(stx("q_cost") % [int(q["left"]), int(q["left"]) - int(q["cost"])])
	else:
		lines.append(stx("q_no_countdown"))
	if bool(q["ends"]):
		lines.append(stx("q_ends"))
	if not (q["hunters"] as Array).is_empty():
		lines.append(stx("q_hunters") % "、".join(PackedStringArray(q["hunters"] as Array)))
	return lines


func preview_lines() -> Array[String]:
	if selected != P07FaithlessScout.HIDE and selected != P07FaithlessScout.SCOUT:
		return super.preview_lines()
	var lines: Array[String] = [tx("v_head") % card_name(selected)]
	if selected == P07FaithlessScout.HIDE:
		var why := P07FaithlessScout.board_why(plan.run.board)
		lines.append(stx("v_now_hide") % stx("n_ready" if why == "" else "n_" + why))
		lines.append(stx("v_next_hide"))
	else:
		var ok := sp().targets().filter(func(r: Dictionary) -> bool: return String(r["state"]) == P07FaithlessScout.T_OK).size()
		lines.append(stx("v_now_scout") % ok)
		lines.append(stx("v_next_scout"))
	lines.append(tx("v_cost"))
	return lines
#endregion


#region layout
func _extra_section() -> void:
	_follow = 0     # any redraw starts at the top; Peek and the practice fight ask to follow again after it
	_peek_at = null
	_fight_at = null
	target_keys.clear()
	scout_key = null
	fight_key = null
	drop_key = null
	fill_key = null
	var s := sp()
	_line_in(_right, hide_line(), 16, INK)
	var f := s.filler()
	if f >= 0:
		var row := _flow(_right, "Fill")
		var back := s.fills.has(f)
		fill_key = UiTheme.make_stone_button(stx("k_unfill") if back else stx("k_fill"), toggle_fill)
		fill_key.disabled = not back and P07FaithlessScout.hide_spots(plan.run.board).is_empty()
		row.add_child(fill_key)
	var rows := s.targets()
	_line_in(_right, stx("t_head") if not rows.is_empty() else stx("t_none"), 16, GOLD)
	var flow := _flow(_right, "Targets")
	for r in rows:
		var id := int(r["node"])
		var state := String(r["state"])
		if state == P07FaithlessScout.T_OK or state == P07FaithlessScout.T_DONE:
			var b := StoneChip.make(foe_name(id) + (stx("t_scouted") if state == P07FaithlessScout.T_DONE else ""), func(): pick_target(id))
			b.set_pressed_no_signal(target == id)
			target_keys[id] = b
			flow.add_child(b)
	for r in rows:
		var state := String(r["state"])
		if state != P07FaithlessScout.T_OK and state != P07FaithlessScout.T_DONE:
			_line_in(_right, stx("t_" + state) % foe_name(int(r["node"])), 15, DIM)
	if target >= 0:
		for line in quote_lines():
			_line_in(_right, line, 16, INK)
		var keys := _flow(_right, "Peek")
		var again := bool(s.scout_quote(target)["again"]) or not shown.is_empty()
		scout_key = UiTheme.make_stone_button(stx("k_again") if again else stx("k_scout"), peek)
		scout_key.disabled = s.scout_why(target) != ""
		fight_key = UiTheme.make_stone_button(stx("k_fight"), fight)
		fight_key.disabled = not plan.event.is_empty() or plan.run.is_over()
		drop_key = UiTheme.make_stone_button(stx("k_drop"), drop_target)
		for k in [scout_key, fight_key, drop_key]:
			keys.add_child(k)
		for line in peek_lines():
			var at := _line_in(_right, line, 16, INK)
			if _peek_at == null:
				_peek_at = at
		for line in fight_lines():
			var at := _line_in(_right, line, 16, INK)
			if _fight_at == null:
				_fight_at = at


func _ransom_section() -> void:
	if plan.event.is_empty():
		return
	super._ransom_section()
#endregion
