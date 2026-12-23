## P07-1C demo window: the trial window ([LayoutTrialWindow]: drag, wheel rotate, right-click cancel,
## hover candidates, undo) over [P07EarthDemo]'s two sandboxes, switched by two tabs:
## - free trial: lent shields (badge), rule toggle original / trial, beneficiary outlined on the board,
##   own block and extra block apart, the original-vs-trial comparison; never sends a discovery.
## - simulated run: the practice save (badge), explicit simulated settle / next pick / accept / skip /
##   defeat-restart, preference toggle only after discovery. Discovery is never a button effect.
## Opened only by tools/p07/earth_demo.gd (no pantheon entry). Demo text lives in [constant TEXT];
## UiText.t returns an unknown key as is, so the base class shows those strings unchanged.
class_name P07EarthDemoWindow
extends "res://ui/game/layout_trial_window.gd"

const FREE := 0
const SIM := 1
const REPORT_TOP := 124.0

const TEXT := {
	"title": {"zh": "大地 · 双盾试摆演示（借用 · 演示）", "en": "Earth · two-shield trial demo (lent · demo)"},
	"bench": {"zh": "暂存（拖出棋盘的盾在这里）", "en": "Set aside (shields dragged off the board)"},
	"tab_free": {"zh": "免费试摆", "en": "Free trial"},
	"tab_sim": {"zh": "模拟远征", "en": "Simulated run"},
	"rule_key": {"zh": "试用：分担守护", "en": "Trial: share the guard"},
	"badge_free": {"zh": "借", "en": "L"},
	"badge_sim": {"zh": "模", "en": "S"},
	"gets": {"zh": "受益", "en": "gets"},
	"lead_free": {"zh": "借用演示：两面盾都是借来的，只在这扇窗里摆。不进背包、不进存档，也不会算作发现。",
		"en": "Lent demo: both shields are lent and only live in this window. Not your items, not saved, never counted as a discovery."},
	"rule_orig": {"zh": "规则：原规则（支柱给自己 +1，给贴着的一面盾 +1）", "en": "Rule: original (a pillar gives itself +1 and one touching shield +1)"},
	"rule_trial": {"zh": "规则：试用「分担守护」（支柱把自己那 +1 也交给同一面邻盾，总数不变）",
		"en": "Rule: trial \"share the guard\" (the pillar also hands its own +1 to that same neighbour; total unchanged)"},
	"tag_lent": {"zh": "借用", "en": "lent"},
	"tag_sim": {"zh": "模拟", "en": "simulated"},
	"tag_layer": {"zh": "大地守护", "en": "earth guard"},
	"block": {"zh": "本体格挡 %s   额外 %s   合计 %s", "en": "Own block %s   extra %s   total %s"},
	"benefit": {"zh": "受益：%s，额外 %s", "en": "Gets it: %s, extra %s"},
	"compare": {"zh": "对照：原规则 %s → 试用 %s", "en": "Compare: original %s → trial %s"},
	"why_unknown_source": {"zh": "%s 不在棋盘上，没有守护可分", "en": "%s is off the board: no guard to share"},
	"why_ground": {"zh": "%s 在大地：只给自己 +2，不传给别的盾", "en": "%s is on ground: it gives itself +2 and passes nothing on"},
	"why_dome": {"zh": "%s 在穹顶：大地守护在这里不起作用", "en": "%s is in the dome: the earth guard does nothing there"},
	"why_no_neighbour": {"zh": "%s 是支柱，但没有贴着另一面参战的盾", "en": "%s is a pillar but touches no other fighting shield"},
	"why_other": {"zh": "这一处没有可分担的守护", "en": "Nothing to share here"},
	"note_free": {"zh": "撤销、重置、关窗都只丢掉这份借用布局；这里不会发现任何东西。", "en": "Undo, reset and closing only drop this lent layout; nothing here counts toward a discovery."},
	"lead_sim": {"zh": "模拟远征（演练档）：下面的战斗、选牌、战败都是模拟事件，只记在这份演练档里，关窗即销毁。",
		"en": "Simulated run (practice save): battles, picks and defeats here are simulated events kept only in this practice save; closing the window destroys it."},
	"run": {"zh": "第 %d 趟 · 本趟附加选项：%s", "en": "Run %d · extra option this run: %s"},
	"extra_on": {"zh": "分担守护（已加入）", "en": "share the guard (joined)"},
	"extra_off": {"zh": "无", "en": "none"},
	"found_no": {"zh": "发现：还没有", "en": "Discovery: not yet"},
	"found_yes": {"zh": "发现：已发现「分担守护」 · 下一趟：%s", "en": "Discovery: \"share the guard\" found · next run: %s"},
	"pref_on": {"zh": "加入", "en": "join"},
	"pref_off": {"zh": "关闭", "en": "off"},
	"st_wait": {"zh": "还没有邻盾受益过", "en": "No neighbour has benefited yet"},
	"st_offerable": {"zh": "邻盾受益过：之后的选牌可能出现试用选项", "en": "A neighbour has benefited: a later pick may offer the trial"},
	"st_offer": {"zh": "选牌：出现试用选项，可以接受或跳过", "en": "Pick: the trial is offered; accept or skip"},
	"st_trial": {"zh": "本趟已接受试用：结算按试用规则", "en": "Trial accepted this run: settles use the trial rule"},
	"next_send": {"zh": "下一次模拟战斗结算会发送：%s", "en": "The next simulated settle sends: %s"},
	"send_normal": {"zh": "普通传递，%s 实得 +%d", "en": "normal transfer, %s really gets +%d"},
	"send_trial": {"zh": "试用传递，%s 比原规则多 +%d", "en": "trial transfer, %s gets +%d over the original rule"},
	"send_self": {"zh": "只给了自己（不算）", "en": "itself only (does not count)"},
	"recent": {"zh": "最近的模拟事件：", "en": "Recent simulated events:"},
	"row": {"zh": "模拟 · %s → %s", "en": "Sim · %s → %s"},
	"note_sim": {"zh": "演练档的盾是它自己的模拟装备；结算只在这里重放，不进正式选牌和存档。",
		"en": "The practice save's shields are its own simulated kit; settles replay only here, never in real picks or saves."},
	"b_settle": {"zh": "模拟战斗结算", "en": "Simulate battle settle"},
	"b_pick": {"zh": "下一次选牌", "en": "Next pick"},
	"b_accept": {"zh": "接受试用", "en": "Accept trial"},
	"b_skip": {"zh": "跳过", "en": "Skip"},
	"b_defeat": {"zh": "战败重开", "en": "Defeat, restart"},
	"b_prefer": {"zh": "下一趟加入试用", "en": "Join trial next run"},
	"k_run_start": {"zh": "出发", "en": "set out"},
	"k_run_end": {"zh": "战败", "en": "defeat"},
	"k_transfer": {"zh": "战斗结算", "en": "battle settle"},
	"k_pick_window": {"zh": "选牌", "en": "pick"},
	"k_accept": {"zh": "接受", "en": "accept"},
	"k_skip": {"zh": "跳过", "en": "skip"},
	"k_set_prefer": {"zh": "设置下一趟", "en": "next-run setting"},
	"r_offerable": {"zh": "记下：之后可出现试用", "en": "noted: may offer later"},
	"r_discovered": {"zh": "发现「分担守护」", "en": "discovered \"share the guard\""},
	"r_self_only": {"zh": "只给自己，不算", "en": "itself only, not counted"},
	"r_no_gain": {"zh": "没有增益，不算", "en": "no gain, not counted"},
	"r_offer": {"zh": "出现试用选项", "en": "trial offered"},
	"r_no_offer": {"zh": "没有试用选项", "en": "no offer"},
	"r_accepted": {"zh": "已接受试用", "en": "trial accepted"},
	"r_skipped": {"zh": "已跳过", "en": "skipped"},
	"r_stale_window": {"zh": "选项已过", "en": "offer gone"},
	"r_prefer_set": {"zh": "已设置", "en": "set"},
	"r_run_started": {"zh": "开始", "en": "started"},
	"r_run_ended": {"zh": "本趟结束", "en": "run over"},
	"r_already_discovered": {"zh": "已经发现过", "en": "already found"},
	"r_already_accepted": {"zh": "已经接受过", "en": "already accepted"},
	"r_not_accepted": {"zh": "没接受试用", "en": "trial not accepted"},
	"r_not_discovered": {"zh": "还没发现", "en": "not found yet"},
	"r_duplicate": {"zh": "重复", "en": "duplicate"},
}

var core: P07EarthDemo = null
var route := FREE
var tab_keys: Array[Button] = []
var reset_key: Button = null
var rule_key: Button = null
## Simulated-run keys by name: settle / pick / accept / skip / defeat / prefer
var sim_keys: Dictionary = {}
## The shield outlined as the beneficiary right now (EMPTY_UID = none)
var benefit_uid := GridInventory.EMPTY_UID
var _free_row: HFlowContainer = null
var _sim_row: HFlowContainer = null
var _mark: Control = null


## Demo text in the current language
static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Open on [param host]; null when the shield is missing from content
static func open(host: Node, items: ItemDatabase, tag: String = "demo") -> P07EarthDemoWindow:
	if host == null or not P07EarthDemo.available(items):
		return null
	var w := P07EarthDemoWindow.new()
	w.core = P07EarthDemo.new(items, tag)
	w.demo = true
	w.done_key = "earth_trial.back"
	host.add_child(w)
	w.start(w.core.free._run)
	return w


func _make_trial(_run_unused: RunState) -> Trial:
	return core.free


func _title_key() -> String:
	return tx("title")


func _bench_key() -> String:
	return tx("bench")


func _more_controls(bg: Control) -> void:
	reset_key = UiTheme.make_stone_button(UiText.t("earth_trial.reset"), reset)
	controls.add_child(reset_key)
	controls.move_child(reset_key, 1)
	var tabs := UiTheme.hbox(10)
	tabs.name = "Routes"
	tabs.position = Vector2(682, 72)
	tabs.size = Vector2(470, 0)
	bg.add_child(tabs)
	for i in 2:
		var r := i
		var b := StoneChip.toggle(tx("tab_free" if i == FREE else "tab_sim"), func(): show_route(r))
		tab_keys.append(b)
		tabs.add_child(b)
	var scroll := _report.get_parent() as Control
	scroll.position = Vector2(682, REPORT_TOP)
	scroll.size = Vector2(475, 396)
	_free_row = _row(bg, "FreeKeys")
	rule_key = StoneChip.toggle(tx("rule_key"), _flip_rule)
	_free_row.add_child(rule_key)
	_sim_row = _row(bg, "SimKeys")
	for pair in [["settle", "b_settle", _settle], ["pick", "b_pick", _pick_card], ["accept", "b_accept", _accept],
			["skip", "b_skip", _skip], ["defeat", "b_defeat", _defeat]]:
		var b := UiTheme.make_stone_button(tx(pair[1]), pair[2])
		sim_keys[pair[0]] = b
		_sim_row.add_child(b)
	var pref := StoneChip.toggle(tx("b_prefer"), _flip_prefer)
	sim_keys["prefer"] = pref
	_sim_row.add_child(pref)
	_mark = Control.new()
	_mark.name = "BenefitMark"
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_child(_mark)
	_mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mark.draw.connect(_draw_mark)
	_name_shields()
	_dress_route()


func _row(bg: Control, node_name: String) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = node_name
	row.position = Vector2(682, 530)
	row.size = Vector2(470, 0)
	bg.add_child(row)
	row.minimum_size_changed.connect(_place_rows)
	return row


## The visible key row sits on the bottom line of the undo / back row and the report fills the rest
## (large English text wraps the simulated-run keys to more lines)
func _place_rows() -> void:
	var row := _free_row if route == FREE else _sim_row
	if row == null or controls == null:
		return
	var bottom := controls.position.y + controls.get_combined_minimum_size().y
	var h := row.get_combined_minimum_size().y
	row.size.y = h
	row.position.y = bottom - h
	(_report.get_parent() as Control).size.y = maxf(120.0, row.position.y - 8.0 - REPORT_TOP)


## "Steel Round Shield A" / "... B" for both sandboxes
func _name_shields() -> void:
	for t in [core.free, core.practice]:
		var a := P07EarthDemo.guard_uid(t)
		var b := P07EarthDemo.other_uid(t)
		_names[a] = Names.of_item(t.item(a)) + " A"
		_names[b] = Names.of_item(t.item(b)) + " B"


func current() -> Trial:
	return core.free if route == FREE else core.practice


## Switch between the free trial and the simulated run (not while dragging)
func show_route(r: int) -> void:
	if _uid != 0 or core == null or core.is_closed():
		_dress_route()
		return
	route = r
	trial = current()
	_run = trial._run
	_dress_route()
	_refresh()


func _dress_route() -> void:
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == route)
	_free_row.visible = route == FREE
	_sim_row.visible = route == SIM
	_place_rows()
	var badges := {}
	for uid in trial._items:
		badges[uid] = tx("badge_free" if route == FREE else "badge_sim")
	grid.badges = badges
	grid.queue_redraw()


func reset() -> void:
	if _uid != 0:
		return
	P07EarthDemo.reset_trial(trial)
	_refresh()


func _flip_rule() -> void:
	if _uid == 0:
		core.set_shared(not core.shared)
	_refresh()


#region simulated run keys
func _settle() -> void:
	_act(func(): return core.settle())


func _pick_card() -> void:
	_act(func(): return core.next_pick())


func _accept() -> void:
	_act(func(): return core.accept())


func _skip() -> void:
	_act(func(): return core.skip())


func _defeat() -> void:
	_act(func(): return core.defeat_restart().back())


func _flip_prefer() -> void:
	_act(func(): return core.set_prefer(not core.prefer()))


var _flash := ""


func _act(step: Callable) -> void:
	if _uid != 0 or core == null or core.is_closed() or route != SIM:
		_refresh()
		return
	_flash = _row_text(step.call())
	_refresh()
#endregion


func _refresh() -> void:
	super._refresh()
	if core == null or core.is_closed():
		return
	if _flash != "":
		_hint.text = _flash
		_flash = ""
	reset_key.disabled = trial._history.is_empty() and P07EarthDemo.at_start(trial)
	rule_key.set_pressed_no_signal(core.shared)
	var offered := core.offer_open()
	(sim_keys["pick"] as Button).disabled = offered
	(sim_keys["accept"] as Button).disabled = not offered
	(sim_keys["skip"] as Button).disabled = not offered
	var pref := sim_keys["prefer"] as Button
	pref.disabled = not core.discovered()
	pref.set_pressed_no_signal(core.prefer())


func _close() -> void:
	super._close()
	if core != null:
		core.close()


#region report
func _rule_on() -> bool:
	return core.shared if route == FREE else core.trial_on()


func _shield_name(uid: int) -> String:
	var t := current()
	var tags: Array[String] = [tx("tag_lent" if route == FREE else "tag_sim")]
	if TempLayers.held(t.item(uid)):
		tags.append(tx("tag_layer"))
	return "%s（%s）" % [_name(uid), " · ".join(tags)] if UiText.lang == "zh" else "%s (%s)" % [_name(uid), ", ".join(tags)]


static func _plus(n: int) -> String:
	return "%+d" % n


## "a" when unchanged, else "a ↑ b" / "a ↓ b"
static func _pair(a: int, b: int, signed: bool) -> String:
	var f := func(n: int) -> String: return _plus(n) if signed else str(n)
	if a == b:
		return f.call(a)
	return "%s %s %s" % [f.call(a), "↑" if b > a else "↓", f.call(b)]


func describe(target: GridInventory) -> String:
	if core == null or core.is_closed():
		return ""
	var t := current()
	var a := P07EarthDemo.guard_uid(t)
	var b := P07EarthDemo.other_uid(t)
	var on := _rule_on()
	var now := P07EarthDemo.blocks(t.board, a, on)
	var next := P07EarthDemo.blocks(target, a, on)
	var s := P07EarthDemo.share(target, a, on)
	var reason := String(s["reason"])
	var moves := reason == P07EarthShare.REASON_SHARED or reason == P07EarthShare.REASON_DISABLED
	var roles := EarthHeaven.roles(target, true)
	grid.earth_roles = roles
	_set_benefit(int(s["target_uid"]) if moves else GridInventory.EMPTY_UID)
	var lines: Array[String] = []
	lines.append(tx("lead_free" if route == FREE else "lead_sim"))
	if route == SIM:
		lines.append("")
		_sim_state(lines, target)
	lines.append("")
	lines.append(tx("rule_trial" if on else "rule_orig"))
	for uid in [a, b]:
		var role: StringName = roles.get(uid, &"")
		var where := UiText.t("tip.role_%s" % role) if role != &"" else UiText.t("earth_trial.off_board")
		lines.append("%s · %s" % [_shield_name(uid), where])
		if next.has(uid):
			var n: Dictionary = next[uid]
			var o: Dictionary = now.get(uid, n)
			lines.append("   " + tx("block") % [str(int(n["body"])), _pair(int(o["extra"]), int(n["extra"]), true), _pair(int(o["total"]), int(n["total"]), false)])
	lines.append("")
	if moves:
		var tgt := int(s["target_uid"])
		var got: Dictionary = s["after"] if reason == P07EarthShare.REASON_SHARED else s["before"]
		lines.append(tx("benefit") % [_name(tgt), _plus(int(got.get(tgt, 0)))])
		var orig := P07EarthDemo.blocks(target, a, false)
		var tri := P07EarthDemo.blocks(target, a, true)
		lines.append(tx("compare") % [_extras(orig, [a, tgt]), _extras(tri, [a, tgt])])
	else:
		var why := "why_" + reason
		lines.append((tx(why) % _name(a)) if TEXT.has(why) else tx("why_other"))
	lines.append("")
	if route == SIM:
		_recent(lines)
		lines.append("\n" + tx("note_sim"))
	else:
		lines.append(tx("note_free"))
	return "\n".join(lines)


func _extras(table: Dictionary, uids: Array) -> String:
	var parts: Array[String] = []
	for uid in uids:
		parts.append("%s %s" % [_name(uid).right(1), _plus(int((table.get(uid, {"extra": 0}) as Dictionary)["extra"]))])
	return ("、" if UiText.lang == "zh" else ", ").join(parts)


func _sim_state(lines: Array[String], target: GridInventory) -> void:
	lines.append(tx("run") % [core.run_no, tx("extra_on" if core.run_extra else "extra_off")])
	if core.discovered():
		lines.append(tx("found_yes") % tx("pref_on" if core.prefer() else "pref_off"))
	else:
		lines.append(tx("found_no"))
		if core.offer_open():
			lines.append(tx("st_offer"))
		elif core.trial_on():
			lines.append(tx("st_trial"))
		else:
			lines.append(tx("st_offerable" if bool(core.save.get("offerable", false)) else "st_wait"))
	var p := core.battle_preview(target)
	var send := tx("send_self")
	if bool(p["to_other"]):
		var tgt := int((p["share"] as Dictionary)["target_uid"])
		send = tx("send_trial" if p["mode"] == "trial" else "send_normal") % [_name(tgt), int(p["gain"])]
	lines.append(tx("next_send") % send)


func _recent(lines: Array[String]) -> void:
	var rows := core.events
	var from := 0 if _expanded else maxi(0, rows.size() - 5)
	lines.append(tx("recent"))
	for i in range(from, rows.size()):
		lines.append(_row_text(rows[i]))


func _row_text(row: Dictionary) -> String:
	var k := "k_" + String(row.get("kind", ""))
	var r := "r_" + String(row.get("reason", ""))
	return tx("row") % [tx(k) if TEXT.has(k) else String(row.get("kind", "")), tx(r) if TEXT.has(r) else String(row.get("reason", ""))]
#endregion


#region beneficiary outline
func _set_benefit(uid: int) -> void:
	if benefit_uid != uid:
		benefit_uid = uid
	if _mark != null:
		_mark.queue_redraw()


func _draw_mark() -> void:
	if benefit_uid == GridInventory.EMPTY_UID or grid.inventory == null or not grid.inventory.has_item(benefit_uid):
		return
	var r := grid.item_rect(benefit_uid).grow(-3.0)
	_mark.draw_rect(r, UiPalette.GOOD, false, 3.0)
	var font := UiPalette.cjk_font()
	var text := tx("gets")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 8.0
	var plate := Rect2(r.position + Vector2(3.0, r.size.y - 21.0), Vector2(w, 18.0))
	_mark.draw_rect(plate, UiPalette.GOOD, true)
	_mark.draw_string(font, plate.position + Vector2(4.0, 14.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("101216"))
#endregion
