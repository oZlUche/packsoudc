## P07-1I practice window: pick one earth card, then try moving a piece. Built on the layout trial
## window (drag, wheel to rotate, right click to cancel, hover candidate, undo) with a
## [P07EarthChoices] practice instead of a real trial. Right column: sample tabs, the batch really drawn
## (click = preview only, click another to compare, click again to hide), confirm, then the report.
## After confirming, pieces may be moved and every change against the layout at confirm time is listed;
## keeping the layout is fine. Start over = the same sample from scratch. Closing or switching sample
## drops the practice. Nothing reaches a run, a save or the pantheon.
class_name P07EarthChoicesWindow
extends "res://ui/game/layout_trial_window.gd"

## Window text (zh / en). Player words only: no internal names
const TEXT := {
	"title": {"zh": "大地 · 选牌与换位（演练）", "en": "Earth · Pick a card, then move (practice)"},
	"badge": {"zh": "本次演练不影响出征", "en": "This practice does not affect your expedition"},
	"bench": {"zh": "拖到这里 = 暂时不放在棋盘上", "en": "Drop here to take a piece off the board"},
	"t_opening": {"zh": "开局", "en": "Opening"},
	"t_same_level": {"zh": "同级", "en": "Same level"},
	"t_upgrade": {"zh": "升级", "en": "Upgrade"},
	"t_pillar": {"zh": "支柱", "en": "Pillar"},
	"t_exhausted": {"zh": "用完", "en": "All taken"},
	"t_select": {"zh": "甄选", "en": "Select"},
	"confirm": {"zh": "确认选这张", "en": "Take this card"},
	"keep": {"zh": "保留原摆法", "en": "Keep layout"},
	"retry": {"zh": "重练", "en": "Start over"},
	"hint_pick": {"zh": "点选只是预览；确认一张牌后才能拖动装备", "en": "A click only previews. Take a card, then move pieces"},
	"hint_move": {"zh": "拖一件装备，看谁得到、谁失去效果；也可以保留原摆法", "en": "Drag a piece to see who gains or loses; keeping the layout is fine"},
	"r_kind_qual": {"zh": "质变 · 第 %d 级 · 这一批 %d 张（这一局实际抽到的）", "en": "Earth card · level %d · %d cards in this batch (as drawn in this run)"},
	"r_kind_generic": {"zh": "质变位 · 第 %d 级 · 大地的质变牌都拿完了，这一位改出 %d 张通用牌", "en": "Earth slot · level %d · every earth card is taken, so this slot offers %d generic cards"},
	"r_kind_normal": {"zh": "普通选牌 · 第 %d 级 · 同一级先选普通牌，选完才到质变位（这一批 %d 张）", "en": "Regular pick · level %d · the regular pick of a level comes before its earth slot (%d cards)"},
	"r_special": {"zh": "这一批是【甄选】，排在质变位前面，不在本演练里，这里不能确认", "en": "This batch is a Select, which comes before the earth slot; it is not part of this practice and cannot be taken here"},
	"r_none": {"zh": "这个样例没有欠着的选牌", "en": "Nothing is owed in this sample"},
	"r_pick_hint": {"zh": "点一张牌，看它在这个摆法下给谁、什么时候生效；点另一张来回对比，再点同一张收起。确认前什么都不消耗。", "en": "Click a card to see who it helps on this layout and when. Click another to compare, click the same one again to hide it. Nothing is spent before you take one."},
	"r_preview": {"zh": "预览：%s", "en": "Preview: %s"},
	"r_armor": {"zh": "护甲（开战时）+%d：%s", "en": "Armor at battle start +%d: %s"},
	"r_sky": {"zh": "真实伤害（开战时）%d：%s", "en": "True damage at battle start %d: %s"},
	"r_boons": {"zh": "随机增益（开战时）：%s，每件 %d 层，各随机一种", "en": "Random boons at battle start: %s, %d stacks each, one random kind per piece"},
	"r_maybe": {"zh": "可能是：%s", "en": "Possible kinds: %s"},
	"r_flat": {"zh": "这张牌开战时不按这个摆法出数，效果见牌面", "en": "This card gives no placement-based numbers at battle start; see the card text"},
	"r_not_report": {"zh": "这只是预览，不是战报：随机增益抽到哪一种、实际打出多少，要看真正的战斗", "en": "This is a preview, not a battle report: which random boon you get and what really lands depends on the battle"},
	"r_layers": {"zh": "现在的分层：%s", "en": "Layers now: %s"},
	"r_chosen": {"zh": "已选：%s（这次演练的选择已用掉）", "en": "Taken: %s (this practice's choice is used)"},
	"r_changed": {"zh": "和确认时的摆法相比：", "en": "Compared with the layout when you took the card:"},
	"r_same": {"zh": "和确认时的摆法一样，没有变化", "en": "Same as when you took the card, nothing changed"},
	"r_piece": {"zh": "%s：%s → %s", "en": "%s: %s → %s"},
	"r_d_armor": {"zh": "护甲 %d → %d", "en": "armor %d → %d"},
	"r_d_sky": {"zh": "真实伤害 %d → %d", "en": "true damage %d → %d"},
	"r_d_boons": {"zh": "随机增益 %d → %d 层", "en": "random boons %d → %d stacks"},
	"r_total": {"zh": "合计：护甲 %d → %d · 真实伤害 %d → %d · 随机增益 %d → %d 件", "en": "Total: armor %d → %d · true damage %d → %d · random boons on %d → %d pieces"},
	"off": {"zh": "不在棋盘上", "en": "off the board"},
	"f_stale": {"zh": "这张牌不在当前这一批里", "en": "That card is not in this batch"},
	"f_done": {"zh": "这次演练已经选过了；想再选请按【重练】", "en": "This practice already took a card; press Start over to pick again"},
	"f_special": {"zh": "甄选不在本演练里", "en": "Select is not part of this practice"},
	"f_empty": {"zh": "没有欠着的选牌", "en": "Nothing is owed"},
	"f_first": {"zh": "先确认一张牌，再换位置", "en": "Take a card first, then move pieces"},
	"f_confirmed": {"zh": "已确认：%s", "en": "Taken: %s"},
	"f_kept": {"zh": "已回到确认时的摆法", "en": "Back to the layout when you took the card"},
	"f_retry": {"zh": "已重练：回到开始的摆法和同一批牌", "en": "Started over: the starting layout and the same batch"},
}
const REFUSALS := {P07EarthChoices.R_STALE: "f_stale", P07EarthChoices.R_DONE: "f_done", P07EarthChoices.R_SPECIAL: "f_special",
	P07EarthChoices.R_EMPTY: "f_empty", P07EarthChoices.R_FIRST: "f_first"}

var _samples: Array = []
## Sample index on show
var at := 0
var tab_keys: Array[Button] = []
## Card id -> chip of the batch on show
var card_keys: Dictionary = {}
var confirm_key: Button = null
var keep_key: Button = null
var retry_key: Button = null
var back_key: Button = null
var _badge: Label = null
var _tabs: HFlowContainer = null
var _cards: HFlowContainer = null
## Last short message (refusal or done)
var flash := ""
## The preview on show ({} = none)
var shown_preview: Dictionary = {}


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


## Open on [param host] with samples [{key, run}] (first one on show)
static func open(host: Node, samples: Array) -> P07EarthChoicesWindow:
	if host == null or samples.is_empty():
		return null
	var w := P07EarthChoicesWindow.new()
	w._samples = samples
	w.demo = true
	w.done_key = "earth_trial.back"
	host.add_child(w)
	w.start(samples[0]["run"])
	w.title = tx("title")
	return w


func _make_trial(run: RunState) -> Trial:
	var sample: Dictionary = _samples[at] if at < _samples.size() else {"key": "", "run": run}
	return P07EarthChoices.new(sample)


func practice() -> P07EarthChoices:
	return trial as P07EarthChoices


func is_closed() -> bool:
	return trial == null or practice().is_closed()


func _more_controls(bg: Control) -> void:
	_details.visible = false     # the report has no hidden part here
	for child in bg.get_children():
		if child is Label and child != _hint and (child as Label).position == Vector2(26, 478):
			(child as Label).text = tx("bench")
	back_key = controls.get_child(controls.get_child_count() - 1) as Button
	var scroll := _report.get_parent() as ScrollContainer
	var side := VBoxContainer.new()
	side.name = "Side"
	side.position = scroll.position - Vector2(0, 60)     # the top line is the hint only; the badge heads this column
	side.size = scroll.size + Vector2(0, 60)
	bg.remove_child(scroll)
	bg.add_child(side)
	_badge = Label.new()
	_badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(_badge, 18, Color("f6e8cd"))
	_badge.text = tx("badge")
	_badge.custom_minimum_size = Vector2(side.size.x, 0)     # wrap at the column width from the first layout pass
	side.add_child(_badge)
	_tabs = HFlowContainer.new()
	side.add_child(_tabs)
	for i in _samples.size():
		var b := StoneChip.make(tx("t_" + String(_samples[i]["key"])), select_sample.bind(i))
		tab_keys.append(b)
		_tabs.add_child(b)
	_cards = HFlowContainer.new()
	side.add_child(_cards)
	var row := HFlowContainer.new()
	confirm_key = UiTheme.make_stone_button(tx("confirm"), func(): confirm_card(practice().shown), true)
	keep_key = UiTheme.make_stone_button(tx("keep"), keep)
	retry_key = UiTheme.make_stone_button(tx("retry"), retry)
	for k in [confirm_key, keep_key, retry_key]:
		row.add_child(k)
	side.add_child(row)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(scroll)
	_hint.size.x = 640.0     # left of the column
	_rebuild_cards()


func _rebuild_cards() -> void:
	if _cards == null:
		return
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	card_keys.clear()
	for cid in practice().batch()["cards"]:
		var c: StringName = cid
		var b := StoneChip.make(card_name(c), look_card.bind(c))
		card_keys[c] = b
		_cards.add_child(b)


## Switch sample: the current practice is dropped, a fresh one starts
func select_sample(i: int) -> void:
	if i < 0 or i >= _samples.size() or _uid != 0:
		return
	practice().close()
	at = i
	_run = _samples[i]["run"]
	trial = _make_trial(_run)
	shown_preview = {}
	flash = ""
	_rebuild_cards()
	_refresh()


## Click on a card: preview it; the same card again hides the preview. Returns the preview ({} = none)
func look_card(cid: StringName) -> Dictionary:
	var p := practice()
	if p.shown == cid and p.chosen == &"":
		p.unlook()
		shown_preview = {}
		flash = ""
	else:
		var got := p.look(cid)
		if got.is_empty():
			flash = _refusal(p.reason)
		else:
			shown_preview = got
			flash = ""
	_refresh()
	return shown_preview


func confirm_card(cid: StringName) -> bool:
	var p := practice()
	var ok := p.confirm_card(cid)
	flash = tx("f_confirmed") % card_name(cid) if ok else _refusal(p.reason)
	if ok:
		shown_preview = {}
	_refresh()
	return ok


## Move a piece (replay / keyboard-free use of the same path as a drop). Keeps its rotation
func move_piece(uid: int, cell: Vector2i) -> bool:
	var p := practice()
	var inst := p.board.get_item(uid) if p.board.has_item(uid) else p.item(uid)
	var ok := p.move(uid, cell, inst.rotation if inst != null else 0)
	flash = "" if ok else (_refusal(p.reason) if REFUSALS.has(p.reason) else UiText.t(p.reason))
	_refresh()
	return ok


func keep() -> void:
	if _uid != 0:
		return
	practice().keep()
	flash = tx("f_kept")
	_refresh()


func retry() -> void:
	if _uid != 0:
		return
	practice().retry()
	shown_preview = {}
	flash = tx("f_retry")
	_rebuild_cards()
	_refresh()


func _begin(uid: int, offset: Vector2i, members: Array[int]) -> void:
	if practice().chosen == &"":
		flash = tx("f_first")
		_hint.text = flash
		return
	super(uid, offset, members)


func _close() -> void:
	if trial != null:
		practice().close()
	super._close()


func _refusal(why: String) -> String:
	return tx(String(REFUSALS.get(why, "f_stale")))


func card_name(cid: StringName) -> String:
	var def := practice().level().card_def(cid) if practice().level() != null else null
	return Names.of(def) if def != null else String(cid)


func card_text(cid: StringName) -> String:
	return Glossary.strip_bbcode(practice().level().card_text(cid))


func _refresh() -> void:
	super._refresh()
	var p := practice()
	_hint.text = flash if flash != "" else tx("hint_move" if p.chosen != &"" else "hint_pick")
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == at)
	var b := p.batch()
	for cid in card_keys:
		var k: Button = card_keys[cid]
		k.set_pressed_no_signal(cid == p.shown or cid == p.chosen)
		k.disabled = (p.chosen != &"" and cid != p.chosen) or b["kind"] == P07EarthChoices.SPECIAL     # the taken card stays lit
	if confirm_key != null:
		confirm_key.disabled = p.shown == &"" or p.chosen != &""
	if keep_key != null:
		keep_key.disabled = p.baseline == null or p.board.to_dict() == p.baseline.to_dict()


## Right column report for the layout [param target] (the board, or the hover candidate)
func describe(target: GridInventory) -> String:
	var p := practice()
	var now := p.measure(target)
	grid.earth_roles = now["roles"]
	var lines: Array[String] = []
	var b := p.batch()
	var n := (b["cards"] as Array).size()
	if p.chosen != &"":
		# What moved comes right under the card name, the card text last, so large text needs no scrolling
		lines.append(tx("r_chosen") % card_name(p.chosen))
		_changes(lines, target)
		lines.append("")
		lines.append(card_text(p.chosen))
	else:
		match String(b["kind"]):
			P07EarthChoices.QUAL:
				lines.append(tx("r_kind_qual") % [int(b["level"]), n])
			P07EarthChoices.GENERIC:
				lines.append(tx("r_kind_generic") % [int(b["level"]), n])
			P07EarthChoices.NORMAL:
				lines.append(tx("r_kind_normal") % [int(b["level"]), n])
			P07EarthChoices.SPECIAL:
				lines.append(tx("r_special"))
			_:
				lines.append(tx("r_none"))
		lines.append("")
		if p.shown != &"" and not shown_preview.is_empty():
			_preview_lines(lines, p.shown)
		elif b["kind"] != P07EarthChoices.SPECIAL and n > 0:
			lines.append(tx("r_pick_hint"))
	lines.append("")
	lines.append(tx("r_layers") % _layers(now))
	return "\n".join(lines)


## What the previewed card adds on this layout, piece by piece (armor and damage on separate lines)
func _preview_lines(lines: Array[String], cid: StringName) -> void:
	lines.append(tx("r_preview") % card_name(cid))
	lines.append(card_text(cid))
	var before: Dictionary = shown_preview["before"]
	var after: Dictionary = shown_preview["after"]
	var armor: Array[String] = []
	var sky: Array[String] = []
	var boons: Array[String] = []
	var per_b: Dictionary = before["per"]
	var per_a: Dictionary = after["per"]
	for uid in per_a:
		var a: Dictionary = per_a[uid]
		var was: Dictionary = per_b.get(uid, {})
		var who := "%s（%s）" % [_name(uid), _role_word(a["role"])] if UiText.lang == "zh" else "%s (%s)" % [_name(uid), _role_word(a["role"])]
		var d_armor := int(a["armor"]) - int(was.get("armor", 0))
		var d_sky := int(a["sky"]) - int(was.get("sky", 0))
		if d_armor > 0:
			armor.append("%s +%d" % [who, d_armor])
		if d_sky > 0:
			sky.append("%s %d" % [who, d_sky])
		if int(a["boons"]) > int(was.get("boons", 0)):
			boons.append(who)
	var sep := "、" if UiText.lang == "zh" else ", "
	var d_total_armor := int(after["armor"]) - int(before["armor"])
	var d_total_sky := int(after["sky"]) - int(before["sky"])
	if not armor.is_empty():
		lines.append(tx("r_armor") % [d_total_armor, sep.join(armor)])
	if not sky.is_empty():
		lines.append(tx("r_sky") % [d_total_sky, sep.join(sky)])
	if not boons.is_empty():
		lines.append(tx("r_boons") % [sep.join(boons), int(after["stacks"])])
		lines.append(tx("r_maybe") % sep.join(_boon_kinds()))
	if armor.is_empty() and sky.is_empty() and boons.is_empty():
		lines.append(tx("r_flat"))
	lines.append(tx("r_not_report"))


## Every piece whose layer or numbers moved since confirm time, then the totals
func _changes(lines: Array[String], target: GridInventory) -> void:
	var p := practice()
	var rows := p.changes(target)
	var moved: Array[String] = []
	for row in rows:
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
			+ ("" if bits.is_empty() else ("，" if UiText.lang == "zh" else ", ") + ("，" if UiText.lang == "zh" else ", ").join(bits)))
	if moved.is_empty():
		lines.append(tx("r_same"))
	else:
		lines.append(tx("r_changed"))
		lines.append_array(moved)
	var a := p.measure(p.baseline)
	var b := p.measure(target)
	var boons_a := int(a["pillars"]) if int(a["stacks"]) > 0 else 0
	var boons_b := int(b["pillars"]) if int(b["stacks"]) > 0 else 0
	lines.append(tx("r_total") % [int(a["armor"]), int(b["armor"]), int(a["sky"]), int(b["sky"]), boons_a, boons_b])


func _layers(now: Dictionary) -> String:
	var parts: Array[String] = []
	var roles: Dictionary = now["roles"]
	var uids: Array = roles.keys()
	uids.sort()
	for uid in uids:
		parts.append("%s %s" % [_name(uid), _role_word(roles[uid])])
	return ("、" if UiText.lang == "zh" else ", ").join(parts)


func _role_word(role: Variant) -> String:
	return UiText.t("tip.role_%s" % role) if StringName(str(role)) != &"" else tx("off")


## The kinds a random boon can be (the same table the pillar card draws from)
static func _boon_kinds() -> Array[String]:
	var out: Array[String] = []
	for k in NatureCyclePerk.BENEFIT:
		out.append(StatAxes.name_of(k, int(NatureCyclePerk.BENEFIT[k])))
	return out
