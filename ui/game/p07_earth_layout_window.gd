## P07-1M: try the earth card batch just dealt, with this run's own bag, before picking for real. For the
## pick page (line 1 hooks it up; nothing is wired here). Built on the layout trial window (drag, wheel to
## rotate, right click to cancel, hover candidate, undo) with a [P07EarthLayout] practice: the batch in its
## dealt order, the earth cards already taken, the bag as it is (gaps, bags, locks, rotation, the same
## pieces). Click a card: who it helps on the run's layout; move or rotate pieces and every change against
## that layout is listed; click another card and the practice layout stays. Restore layout, undo and back
## are always there. Back (or the title bar close) drops everything and gives focus back to the page.
## If the live run changes (another batch, a pick, moved items, the page leaves) the window drops the
## practice and closes itself at once.
##
##     var why := P07EarthLayout.why_not(run)                      # "" = may open
##     var w := P07EarthLayoutWindow.open(page, run, func(reason: String): ...)
##     # w == null when why != "": nothing opened, the page is as it was.
##     # The callable runs once when the window goes: "" = the player went back,
##     # P07EarthLayout.R_STALE = the live run changed or the page left.
class_name P07EarthLayoutWindow
extends "res://ui/game/layout_trial_window.gd"

## How often the live run is checked between its own signals (seconds)
const CHECK_EVERY := 0.25

## Window text (zh / en). Player words only
const TEXT := {
	"title": {"zh": "大地 · 用这一局的背包试摆", "en": "Earth · Try with this run's bag"},
	"badge": {"zh": "只试摆，返回后再选牌", "en": "Trying only: go back to pick"},
	"bench": {"zh": "拖到这里 = 暂时不放在背包里", "en": "Drop here to take a piece out of the bag"},
	"batch": {"zh": "这一批（第 %d 级，照发出的顺序）：", "en": "This batch (level %d, in the order dealt):"},
	"taken": {"zh": "已拿的大地牌：%s", "en": "Earth cards already taken: %s"},
	"none": {"zh": "无", "en": "none"},
	"restore": {"zh": "恢复原布局", "en": "Restore layout"},
	"hint": {"zh": "点一张牌看它给谁；拖动装备、滚轮旋转，看谁得到、谁失去；换一张牌时摆法保留", "en": "Click a card to see who it helps; drag pieces, wheel to rotate; the layout stays when you switch cards"},
	"pick_hint": {"zh": "点一张牌，看它在这个背包里给谁、给多少。这里不消耗任何次数，也不会替你选牌。", "en": "Click a card to see who it helps in this bag and by how much. Nothing is spent here and nothing is picked for you."},
	"r_card": {"zh": "试摆：%s", "en": "Trying: %s"},
	"r_on_start": {"zh": "按原来的摆法：", "en": "With the layout as it is:"},
	"r_sure": {"zh": "一定有（开战时）：", "en": "For sure (at battle start):"},
	"r_armor": {"zh": "护甲 +%d：%s", "en": "Armor +%d: %s"},
	"r_sky": {"zh": "真实伤害 %d：%s", "en": "True damage %d: %s"},
	"r_maybe": {"zh": "可能（随机）：%s 各 %d 层，每件随机一种：%s", "en": "Maybe (random): %s, %d stacks each, one random kind per piece: %s"},
	"r_none": {"zh": "按这个摆法，没有哪件装备从它拿到护甲、真实伤害或随机增益；效果见下方牌面", "en": "With this layout no piece gets armor, true damage or random boons from it; see the card text below"},
	"r_on_now": {"zh": "按现在的摆法：", "en": "With the layout now:"},
	"r_moved": {"zh": "和原来的摆法相比：", "en": "Compared with the layout as it was:"},
	"r_no_change": {"zh": "挪动过，但谁也没有多拿或少拿", "en": "Pieces moved, but nobody gets more or less"},
	"r_same": {"zh": "和原来的摆法一样", "en": "Same as the layout as it was"},
	"r_piece": {"zh": "%s：%s → %s", "en": "%s: %s → %s"},
	"r_d_armor": {"zh": "护甲 %d → %d", "en": "armor %d → %d"},
	"r_d_sky": {"zh": "真实伤害 %d → %d", "en": "true damage %d → %d"},
	"r_d_boons": {"zh": "随机增益 %d → %d 层", "en": "random boons %d → %d stacks"},
	"r_total": {"zh": "合计：护甲 %d → %d · 真实伤害 %d → %d · 随机增益 %d → %d 件", "en": "Total: armor %d → %d · true damage %d → %d · random boons on %d → %d pieces"},
	"r_layers": {"zh": "现在的分层：%s", "en": "Layers now: %s"},
	"r_note": {"zh": "这只是试摆，不是战报：随机增益抽到哪一种、实际打出多少，要看真正的战斗。返回后照常选牌。", "en": "This is only a try, not a battle report: which random boon comes and what really lands depends on the battle. Go back to pick as usual."},
	"off": {"zh": "不在背包里", "en": "out of the bag"},
	"f_not_in_batch": {"zh": "这张牌不在这一批里", "en": "That card is not in this batch"},
	"f_restored": {"zh": "已回到原来的摆法", "en": "Back to the layout as it was"},
}

## The live run (only read)
var live: RunState = null
## The page the window sits on
var page: Node = null
## Card id -> its key (the batch in dealt order)
var card_keys: Dictionary = {}
var restore_key: Button = null
var back_key: Button = null
## Last short message (refusal or done; cleared by the next action)
var flash := ""
## Why the window went ("" = still open or the player went back)
var gone_reason := ""
var _badge: Label = null
var _cards: HFlowContainer = null
var _taken: Label = null
var _focus: Control = null
var _wait := 0.0
var _gone := false
var _page_left := false
var _on_back := Callable()


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


## Open on [param host] (the pick page) for [param run]'s batch on show. null when
## [method P07EarthLayout.why_not] refuses: nothing is opened and nothing changes.
## [param on_back] runs once when the window goes, with "" (back) or [constant P07EarthLayout.R_STALE]
static func open(host: Node, run: RunState, on_back := Callable()) -> P07EarthLayoutWindow:
	if host == null or not host.is_inside_tree() or P07EarthLayout.why_not(run) != "":
		return null
	var w := P07EarthLayoutWindow.new()
	w.live = run
	w.page = host
	w._on_back = on_back
	w._focus = host.get_viewport().gui_get_focus_owner()
	w.demo = true
	w.done_key = "earth_trial.back"
	host.add_child(w)
	w.start(run)
	w.title = tx("title")
	w._watch(true)
	return w


func _make_trial(run: RunState) -> Trial:
	return P07EarthLayout.open(run)


func practice() -> P07EarthLayout:
	return trial as P07EarthLayout


func is_closed() -> bool:
	return _gone


func _more_controls(bg: Control) -> void:
	_details.visible = false     # the report has no hidden part here
	for child in bg.get_children():
		if child is Label and child != _hint and (child as Label).position == Vector2(26, 478):
			(child as Label).text = tx("bench")
	back_key = controls.get_child(controls.get_child_count() - 1) as Button
	restore_key = UiTheme.make_stone_button(tx("restore"), restore)
	controls.add_child(restore_key)
	controls.move_child(restore_key, 1)
	var scroll := _report.get_parent() as ScrollContainer
	var side := VBoxContainer.new()
	side.name = "Side"
	side.position = scroll.position - Vector2(0, 60)
	side.size = scroll.size + Vector2(0, 60)
	bg.remove_child(scroll)
	bg.add_child(side)
	_badge = Label.new()
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 18, Color("e8c66a"))
	_badge.text = tx("badge")
	_badge.custom_minimum_size = Vector2(side.size.x, 0)
	side.add_child(_badge)
	var head := Label.new()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(head, 17, Color("f6e8cd"))
	head.text = tx("batch") % int(practice().level().current_pick().get("level", 0))
	head.custom_minimum_size = Vector2(side.size.x, 0)
	side.add_child(head)
	_cards = HFlowContainer.new()
	side.add_child(_cards)
	for cid in practice().cards:
		var c: StringName = cid
		var b := StoneChip.make(card_name(c), look_card.bind(c))
		card_keys[c] = b
		_cards.add_child(b)
	_taken = Label.new()
	_taken.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_taken, 16, Color("b9ab92"))
	_taken.custom_minimum_size = Vector2(side.size.x, 0)
	_taken.text = tx("taken") % _taken_names()
	side.add_child(_taken)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(scroll)
	_hint.size.x = 640.0


#region actions
## Click a card: who it helps; the same card again hides it. Returns the report ({} = none)
func look_card(cid: StringName) -> Dictionary:
	if not _alive():
		return {}
	var p := practice()
	var got := {}
	if p.shown == cid:
		p.unlook()
		flash = ""
	else:
		got = p.look(cid)
		flash = "" if not got.is_empty() else (tx("f_not_in_batch") if p.reason == P07EarthLayout.R_NOT_IN_BATCH else "")
	if not _alive():
		return {}
	_refresh()
	return got


## Move a piece (the same path as a drop). Returns whether it moved
func move_piece(uid: int, cell: Vector2i, rot := -1) -> bool:
	if not _alive():
		return false
	var p := practice()
	var inst := p.board.get_item(uid) if p.board.has_item(uid) else p.item(uid)
	var ok := p.move(uid, cell, rot if rot >= 0 else (inst.rotation if inst != null else 0))
	if not _alive():
		return false
	flash = "" if ok else UiText.t(p.reason)
	_refresh()
	return ok


## Back to the run's own layout (the card shown stays)
func restore() -> void:
	if _uid != 0 or not _alive():
		return
	practice().restore()
	flash = tx("f_restored")
	_refresh()


func _undo() -> void:
	if not _alive():
		return
	super()


func _begin(uid: int, offset: Vector2i, members: Array[int]) -> void:
	if not _alive():
		return
	super(uid, offset, members)


## The live run still matches; otherwise the window drops everything and goes ([member gone_reason])
func _alive() -> bool:
	if _gone:
		return false
	if practice() != null and practice().check_live():
		return true
	_leave(P07EarthLayout.R_STALE)
	return false


func _process(delta: float) -> void:
	if _gone:
		return
	_wait += delta
	if _wait >= CHECK_EVERY:
		_wait = 0.0
		_alive()


func _close() -> void:
	_leave("")


## Close once: drop the practice, hand focus back to the page, tell it why
func _leave(why: String) -> void:
	if _gone:
		return
	_gone = true
	gone_reason = why
	var page_ok := not _page_left and page != null and is_instance_valid(page) and page.is_inside_tree()
	_watch(false)
	if trial != null:
		practice().close()
	if is_inside_tree():
		super._close()
	else:
		queue_free()     # already out with its page
	if page_ok and _focus != null and is_instance_valid(_focus) and _focus.is_inside_tree() and _focus.is_visible_in_tree():
		_focus.grab_focus()
	if _on_back.is_valid():
		_on_back.call(why)


## Listen to the live run (a pick, another batch, moved items) and to the page leaving
func _watch(on: bool) -> void:
	var lv := LevelModule.of(live) if live != null else null
	var hooks: Array = []
	if lv != null:
		hooks.append(lv.level_changed)
	if live != null and live.board != null:
		hooks.append(live.board.changed)
	if live != null and live.storage != null:
		hooks.append(live.storage.changed)
	for sig: Signal in hooks:
		if on and not sig.is_connected(_on_live):
			sig.connect(_on_live)
		elif not on and sig.is_connected(_on_live):
			sig.disconnect(_on_live)
	if page != null and is_instance_valid(page):
		if on and not page.tree_exiting.is_connected(_on_page_gone):
			page.tree_exiting.connect(_on_page_gone)
		elif not on and page.tree_exiting.is_connected(_on_page_gone):
			page.tree_exiting.disconnect(_on_page_gone)


func _on_live() -> void:
	_alive()


## The pick page leaves (closed, switched away, freed), taking the window with it: drop the practice at once
func _on_page_gone() -> void:
	_page_left = true
	_leave(P07EarthLayout.R_STALE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and not _gone and live != null:
		_on_page_gone()     # removed with its page (children leave before the page says so)
#endregion


#region text
func card_name(cid: StringName) -> String:
	var lv := practice().level() if practice() != null else null
	var def := lv.card_def(cid) if lv != null else null
	var shown := Names.of(def) if def != null else String(cid)
	return "【%s】" % shown if UiText.lang == "zh" else shown


func card_text(cid: StringName) -> String:
	return Glossary.strip_bbcode(practice().level().card_text(cid))


func _taken_names() -> String:
	var lv := practice().level()
	var r := lv.rules()
	var parts: Array[String] = []
	var ids: Array = lv.taken.keys()
	ids.sort()
	for k in ids:
		var cid := StringName(String(k))
		if r.god_of(cid) == EarthPool.GOD:
			parts.append(card_name(cid))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


func _refresh() -> void:
	super._refresh()
	var p := practice()
	_hint.text = flash if flash != "" else tx("hint")
	for cid in card_keys:
		(card_keys[cid] as Button).set_pressed_no_signal(cid == p.shown)
	if restore_key != null:
		restore_key.disabled = p.board.to_dict() == p.start.to_dict()


## Right column for the layout [param target] (the board, or the hover candidate)
func describe(target: GridInventory) -> String:
	var p := practice()
	var now := P07EarthChoices.effects(p.level(), target)
	grid.earth_roles = now["roles"]
	var lines: Array[String] = []
	if p.shown == &"":
		lines.append(tx("pick_hint"))
	else:
		lines.append(tx("r_card") % card_name(p.shown))
		lines.append(tx("r_on_start"))
		_gain_lines(lines, p.gains(p.start))
		lines.append("")
		if target.to_dict() == p.start.to_dict():
			lines.append(tx("r_same"))
		else:
			lines.append(tx("r_on_now"))
			_gain_lines(lines, p.gains(target))
			lines.append("")
			_change_lines(lines, target)
		lines.append("")
		lines.append(card_text(p.shown))
	lines.append("")
	lines.append(tx("r_layers") % _layers(now))
	lines.append("")
	lines.append(tx("r_note"))
	return "\n".join(lines)


## Who the card helps on a layout: sure numbers first, then the random ones
func _gain_lines(lines: Array[String], rows: Array[Dictionary]) -> void:
	var armor: Array[String] = []
	var sky: Array[String] = []
	var boons: Array[String] = []
	var d_armor := 0
	var d_sky := 0
	for row in rows:
		var who := _who(int(row["uid"]), row["role"])
		if int(row["armor"]) > 0:
			armor.append("%s +%d" % [who, int(row["armor"])])
			d_armor += int(row["armor"])
		if int(row["sky"]) > 0:
			sky.append("%s %d" % [who, int(row["sky"])])
			d_sky += int(row["sky"])
		if int(row["boons"]) > 0:
			boons.append(who)
	var sep := "、" if UiText.lang == "zh" else ", "
	if not armor.is_empty() or not sky.is_empty():
		lines.append(tx("r_sure"))
		if not armor.is_empty():
			lines.append(tx("r_armor") % [d_armor, sep.join(armor)])
		if not sky.is_empty():
			lines.append(tx("r_sky") % [d_sky, sep.join(sky)])
	if not boons.is_empty():
		lines.append(tx("r_maybe") % [sep.join(boons), EarthHeavenPerk.pillar_stacks(practice().picked()), sep.join(P07EarthChoicesWindow._boon_kinds())])
	if armor.is_empty() and sky.is_empty() and boons.is_empty():
		lines.append(tx("r_none"))


## Every piece whose layer or numbers moved since the run's layout, then the totals (card shown)
func _change_lines(lines: Array[String], target: GridInventory) -> void:
	var p := practice()
	var moved: Array[String] = []
	var comma := "，" if UiText.lang == "zh" else ", "
	for row in p.changes(target):
		var was: Dictionary = row["was"]
		var now: Dictionary = row["now"]
		if row["role_was"] == row["role"] and not row["gained"] and not row["lost"]:
			continue
		var bits: Array[String] = []
		for k in ["armor", "sky", "boons"]:
			if int(was.get(k, 0)) != int(now.get(k, 0)):
				bits.append(tx("r_d_" + k) % [int(was.get(k, 0)), int(now.get(k, 0))])
		var head := ("+ " if row["gained"] and not row["lost"] else ("− " if row["lost"] and not row["gained"] else "· "))
		moved.append(head + tx("r_piece") % [_name(row["uid"]), _role_word(row["role_was"]), _role_word(row["role"])]
			+ ("" if bits.is_empty() else comma + comma.join(bits)))
	lines.append(tx("r_moved"))
	if moved.is_empty():
		lines.append(tx("r_no_change"))
	else:
		lines.append_array(moved)
	var a := P07EarthChoices.effects(p.picked(), p.start)
	var b := P07EarthChoices.effects(p.picked(), target)
	var boons_a := int(a["pillars"]) if int(a["stacks"]) > 0 else 0
	var boons_b := int(b["pillars"]) if int(b["stacks"]) > 0 else 0
	lines.append(tx("r_total") % [int(a["armor"]), int(b["armor"]), int(a["sky"]), int(b["sky"]), boons_a, boons_b])


func _who(uid: int, role: Variant) -> String:
	return "%s（%s）" % [_name(uid), _role_word(role)] if UiText.lang == "zh" else "%s (%s)" % [_name(uid), _role_word(role)]


func _layers(now: Dictionary) -> String:
	var parts: Array[String] = []
	var roles: Dictionary = now["roles"]
	var uids: Array = roles.keys()
	uids.sort()
	for uid in uids:
		parts.append("%s %s" % [_name(uid), _role_word(roles[uid])])
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


func _role_word(role: Variant) -> String:
	return UiText.t("tip.role_%s" % role) if StringName(str(role)) != &"" else tx("off")
#endregion
