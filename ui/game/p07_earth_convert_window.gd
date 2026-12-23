## P07-1J practice window: change faith at an altar, then redraw. Marked as practice (confirming only changes
## this practice run). Tabs = samples. Left: the bag (the same bag before and after, read only). Right: the faith
## now, what stays and what follows the god, the opened temples to follow (click = preview on a throwaway copy,
## click again or Cancel = nothing changes), Convert, then the batches one by one (click a card to read it, Take this
## card), and the before / after check when everything is redrawn. Start over = the sample from scratch; closing or
## switching sample drops the practice. Never draws before converting, never reaches a run, a save or the pantheon.
## Opened only by tools/p07/earth_convert.gd and tests. Text lives in [constant TEXT].
class_name P07EarthConvertWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const BAG_AREA := Rect2(26, 168, 520, 340)
const SIDE_RECT := Rect2(574, 128, 582, 532)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")

## Window text (zh / en). Player words only
const TEXT := {
	"title": {"zh": "改信与补选（演练）", "en": "Change faith, then redraw (practice)"},
	"badge": {"zh": "演练：确认只改这份演练局，不影响出征", "en": "Practice: confirming only changes this practice run, not your expedition"},
	"bag": {"zh": "背包（改信前后是同一个背包）", "en": "Bag (the same bag before and after)"},
	"t_earth_brute": {"zh": "大地改奉蛮神", "en": "Earth to Brute"},
	"t_brute_earth": {"zh": "蛮神改奉大地", "en": "Brute to Earth"},
	"t_faithless": {"zh": "无信者", "en": "Faithless"},
	"t_closed": {"zh": "改信未开放", "en": "Not unlocked"},
	"t_only_one": {"zh": "只开了一座", "en": "One temple only"},
	"t_locked": {"zh": "还没上图", "en": "Not on the map"},
	"t_converted": {"zh": "已改过一次", "en": "Already converted"},
	"to": {"zh": "改奉：", "en": "Follow:"},
	"confirm": {"zh": "确认改信", "en": "Convert"},
	"cancel": {"zh": "取消", "en": "Cancel"},
	"take": {"zh": "选这张", "en": "Take this card"},
	"retry": {"zh": "重练", "en": "Start over"},
	"back": {"zh": "返回", "en": "Back"},
	"none": {"zh": "无", "en": "none"},
	"generic": {"zh": "通用", "en": "generic"},
	"faithless": {"zh": "无信者", "en": "Faithless"},
	"sep": {"zh": "、", "en": ", "},
	"times": {"zh": "%s ×%d", "en": "%s ×%d"},
	"owned": {"zh": "%s（%s）", "en": "%s (%s)"},
	# hints
	"h_pick_god": {"zh": "点一位神先看会失去什么，再取消或确认改信", "en": "Click a god to see what goes, then Cancel or Convert"},
	"h_pick_card": {"zh": "点一张牌看牌面，再按「选这张」", "en": "Click a card to read it, then Take this card"},
	"h_done": {"zh": "补选完了，右边是改信前后的对照", "en": "All redrawn; the before / after check is on the right"},
	"h_refused": {"zh": "这个样例不能改信，右边写了原因", "en": "This sample cannot convert; the reason is on the right"},
	# before converting
	"r_now": {"zh": "当前信仰：%s · %d 级", "en": "Faith now: %s · level %d"},
	"r_keep": {"zh": "改信保留：等级、经验、通用牌（%s）、背包里的 %d 件东西、这座神坛用没用过", "en": "Converting keeps: level, XP, generic cards (%s), the %d things in your bag, whether this altar was used"},
	"r_follow": {"zh": "跟着%s的牌：%s", "en": "Cards that follow %s: %s"},
	"r_temp": {"zh": "%s挂着【%s】，是%s给的临时效果", "en": "%s carries %s, a temporary effect from %s"},
	"r_altar_used": {"zh": "这座神坛已经献祭过；改信不占它的机会", "en": "This altar was already used for an offering; converting does not need it"},
	"r_on_display": {"zh": "正摆着待选的牌：%s", "en": "Cards on display now: %s"},
	"r_no_peek": {"zh": "改信前不显示下一批会抽到什么", "en": "What the next draw holds is not shown before converting"},
	# preview
	"r_p_head": {"zh": "改奉%s会：", "en": "Following %s would:"},
	"r_p_lose": {"zh": "拿掉：%s", "en": "Remove: %s"},
	"r_p_keep": {"zh": "保留：%d 级、经验、通用牌（%s）、背包 %d 件", "en": "Keep: level %d, XP, generic cards (%s), %d things in the bag"},
	"r_p_stop": {"zh": "停掉：%s的【%s】", "en": "Stop: %s's %s"},
	"r_p_void": {"zh": "作废：正摆着的 %s", "en": "Drop: the cards on display (%s)"},
	"r_p_clear": {"zh": "清空：跟着%s攒下的进度", "en": "Clear: progress built up with %s"},
	"r_p_redraw": {"zh": "补选：质变 %d 次、基础牌 %d 次，先质变后基础", "en": "Redraw: %d qual picks first, then %d base picks"},
	"r_p_more": {"zh": "补选完照常还欠：普通选牌 %d 次", "en": "Regular picks still owed after that, as before: %d"},
	"r_p_once": {"zh": "一局只能改一次，改了不能改回。现在只是预览，还没有改", "en": "Once per run, no changing back. This is only a preview; nothing has changed"},
	# redrawing
	"r_d_head": {"zh": "已改奉%s（只在这份演练局里）", "en": "Now following %s (in this practice run only)"},
	"r_d_progress": {"zh": "补选进度：质变 %d/%d · 基础牌 %d/%d", "en": "Redraw: qual %d/%d · base %d/%d"},
	"r_d_regular": {"zh": "补选完还欠普通选牌 %d 次", "en": "Regular picks still owed after that: %d"},
	"k_repick_qual": {"zh": "这一批：补选质变，从%s的质变牌里出", "en": "This batch: redraw a qual from %s's quals"},
	"k_repick_base": {"zh": "这一批：补选基础牌，从%s的基础牌里出", "en": "This batch: redraw a base card from %s's base cards"},
	"k_normal": {"zh": "这一批：普通选牌（第 %d 级），通用牌和神的牌混着出", "en": "This batch: regular pick (level %d), generic and god cards mixed"},
	"k_qual": {"zh": "这一批：质变位（第 %d 级）", "en": "This batch: qual slot (level %d)"},
	"k_generic": {"zh": "这一批：质变位（第 %d 级），没有神的质变牌，改从通用牌里选一张", "en": "This batch: qual slot (level %d); with no god's quals it offers generic cards"},
	"k_special": {"zh": "这一批是特殊选择，按抽到的原样摆出", "en": "This batch is a special choice, shown as drawn"},
	"k_none": {"zh": "现在没有要选的牌", "en": "No pick owed now"},
	"r_cards": {"zh": "这一批 %d 张：%s", "en": "%d cards: %s"},
	"r_look": {"zh": "【%s】%s", "en": "%s: %s"},
	# finished
	"r_f_head": {"zh": "改信完成：%s → %s", "en": "Converted: %s → %s"},
	"r_f_bag": {"zh": "背包核对：原来的 %d 件都在（%s）", "en": "Bag check: all %d things are still there (%s)"},
	"r_f_gone": {"zh": "背包核对：少了 %s", "en": "Bag check: missing %s"},
	"r_f_new": {"zh": "新得 %d 件：%s（新拿的牌给的）", "en": "New: %d (%s), given by cards taken now"},
	"r_f_new_none": {"zh": "改信没有多给东西，原有的也没有重发", "en": "Converting gave nothing extra and gave nothing again"},
	"r_f_stopped": {"zh": "%s的【%s】已停：那是%s给的临时效果", "en": "%s's %s has stopped: it came from %s"},
	"r_f_level": {"zh": "等级 %d、经验不变", "en": "Level %d and XP unchanged"},
	"r_f_kept": {"zh": "保留的通用牌：%s", "en": "Generic cards kept: %s"},
	"r_f_lost": {"zh": "拿掉：%s", "en": "Removed: %s"},
	"r_f_gained": {"zh": "新拿：%s", "en": "Taken now: %s"},
	"r_f_altar": {"zh": "这座神坛用没用过，和改信前一样", "en": "This altar's used state is as before"},
	"r_f_once": {"zh": "不能改回：%s", "en": "No changing back: %s"},
	# cannot convert
	"r_fl_head": {"zh": "无信者：这一局不奉神 · %d 级", "en": "Faithless: no god this run · level %d"},
	"r_fl_why": {"zh": "不能改信：%s。无信者没有可以改掉的信仰，也不会列进改信的目标", "en": "Cannot convert: %s. The faithless have no faith to change and are never a target"},
	"r_refused": {"zh": "不能改信：%s", "en": "Cannot convert: %s"},
	"n_closed": {"zh": "万神院还没开放改信：真正的神坛上不会出现这一项", "en": "The pantheon has not unlocked converting; a real altar does not show it"},
	"n_only_one": {"zh": "开放的神殿只有%s这一座", "en": "%s is the only opened temple"},
	"n_locked": {"zh": "还没站到图上（比如还在挑出生点）", "en": "Not on the map yet (still picking a spawn point)"},
	"n_converted": {"zh": "这一局已经改过一次", "en": "This run already converted once"},
	# flashes
	"f_same": {"zh": "%s就是现在奉的神", "en": "%s is already your god"},
	"f_not_target": {"zh": "%s不在可以改奉的神里", "en": "%s is not one you can follow here"},
	"f_before": {"zh": "先决定改不改信，再补选", "en": "Decide on converting first"},
	"f_stale": {"zh": "这张不在这一批里", "en": "That card is not in this batch"},
	"f_no_pick": {"zh": "现在没有要选的牌", "en": "No pick owed now"},
	"f_closed": {"zh": "演练已经关了", "en": "The practice is closed"},
	"f_cancel": {"zh": "已取消，什么也没改", "en": "Cancelled; nothing changed"},
	"f_picked": {"zh": "选了【%s】", "en": "Took %s"},
	"f_retry": {"zh": "重新开始：回到这个样例的原样", "en": "Started over from the sample"},
}

var samples: Array = []
var at := 0
var practice: P07EarthConvert = null
## The last action's one line (shown under the bag)
var flash := ""
## The card whose text is shown (&"" = none)
var shown_card: StringName = &""
var on_close := Callable()
var grid := InventoryView.new()
var tab_keys: Array[Button] = []
var target_keys := {}
var card_keys := {}
var confirm_key: Button = null
var cancel_key: Button = null
var take_key: Button = null
var retry_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var _badge: Label = null
var _hint: Label = null
var _head: Label = null
var _report: Label = null
var _targets: HFlowContainer = null
var _cards: HFlowContainer = null
var _actions: HFlowContainer = null
var _side: VBoxContainer = null
var _closed := false


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Open on [param host] over [param p_samples] ([{key, run}]); null when there is nothing to show
static func open(host: Node, p_samples: Array) -> P07EarthConvertWindow:
	if host == null or p_samples.is_empty():
		return null
	var w := P07EarthConvertWindow.new()
	w.samples = p_samples
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	practice = P07EarthConvert.new(samples[at])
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
	_badge = _label(bg, Vector2(26, 10), Vector2(1128, 30), 19, GOLD)
	_badge.text = tx("badge")
	var tabs := HFlowContainer.new()
	tabs.name = "Samples"
	tabs.position = Vector2(26, 44)
	tabs.size = Vector2(1128, 78)     # two rows at large text
	bg.add_child(tabs)
	for i in samples.size():
		var b := StoneChip.make(tx("t_" + String(samples[i]["key"])), select_sample.bind(i))
		tab_keys.append(b)
		tabs.add_child(b)
	_label(bg, Vector2(BAG_AREA.position.x, BAG_AREA.position.y - 40), Vector2(BAG_AREA.size.x, 36), 17, INK).text = tx("bag")
	var board := practice.run().board
	var inside := BAG_AREA.size - Vector2.ONE * BoardFrame.box("player", false).content_margin_left * 2
	grid.cell_px = minf(56.0, minf(inside.x / board.size.x, inside.y / board.size.y))
	grid.inventory = board
	var frame := BoardFrame.wrap(grid, "player")
	frame.name = "Bag"
	bg.add_child(frame)
	frame.size = grid.size + Vector2.ONE * frame.inset() * 2
	frame.position = BAG_AREA.position + (BAG_AREA.size - frame.size) * 0.5
	_hint = _label(bg, Vector2(26, BAG_AREA.end.y + 8), Vector2(BAG_AREA.size.x, 120), 17, INK)
	_side = VBoxContainer.new()
	_side.name = "Side"
	_side.position = SIDE_RECT.position
	_side.size = SIDE_RECT.size
	bg.add_child(_side)
	_head = Label.new()
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_head.custom_minimum_size = Vector2(SIDE_RECT.size.x, 0)     # wrap at the column width from the first layout pass
	UiTheme.label(_head, 18, GOLD)
	_side.add_child(_head)
	_targets = HFlowContainer.new()
	_targets.name = "Targets"
	_side.add_child(_targets)
	_actions = HFlowContainer.new()
	var row := _actions
	row.name = "Actions"
	confirm_key = UiTheme.make_stone_button(tx("confirm"), func(): confirm_convert(practice.shown), true)
	cancel_key = UiTheme.make_stone_button(tx("cancel"), cancel)
	row.add_child(confirm_key)
	row.add_child(cancel_key)
	_side.add_child(row)
	_cards = HFlowContainer.new()
	_cards.name = "Cards"
	_side.add_child(_cards)
	var take_row := HFlowContainer.new()
	take_key = UiTheme.make_stone_button(tx("take"), take, true)
	take_row.add_child(take_key)
	_side.add_child(take_row)
	var scroll := ScrollContainer.new()
	scroll.name = "Report"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(scroll)
	_report = Label.new()
	_report.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.label(_report, 18, INK)
	scroll.add_child(_report)
	controls = UiTheme.hbox(14)
	controls.position = Vector2(26, 646)
	bg.add_child(controls)
	retry_key = UiTheme.make_stone_button(tx("retry"), retry)
	back_key = UiTheme.make_stone_button(tx("back"), close_practice, true)
	controls.add_child(retry_key)
	controls.add_child(back_key)
	close_requested.connect(close_practice)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


#region actions
## Switch sample: the current practice is dropped, a fresh one starts
func select_sample(i: int) -> void:
	if _closed or i < 0 or i >= samples.size():
		return
	practice.close()
	at = i
	practice = P07EarthConvert.new(samples[i])
	flash = ""
	shown_card = &""
	_refresh()


## Click a god: preview converting (again = hide). Returns the practice's answer
func look_god(god: StringName) -> Dictionary:
	if _closed:
		return {"reason": P07EarthConvert.R_CLOSED}
	var got := practice.look(god)
	var why := String(got["reason"])
	flash = "" if why == "" or why == "hidden" else _why_text(why, god)
	_refresh()
	return got


## Convert to [param god] (the Convert key passes the previewed god). Returns the practice's answer
func confirm_convert(god: StringName) -> Dictionary:
	if _closed:
		return {"reason": P07EarthConvert.R_CLOSED, "line": ""}
	var got := practice.confirm(god)
	var why := String(got["reason"])
	flash = String(got["line"]) if why == "" else _why_text(why, god)
	shown_card = &""
	_refresh()
	return got


## Hide the preview; nothing changes
func cancel() -> void:
	if _closed:
		return
	practice.cancel()
	flash = tx("f_cancel")
	_refresh()


## Click a card: show its text (again = hide). Nothing is taken
func look_card(cid: StringName) -> void:
	if _closed:
		return
	shown_card = &"" if shown_card == cid else cid
	flash = ""
	_refresh()


## Take the card whose text is shown. Returns the practice's answer
func take() -> Dictionary:
	if _closed:
		return {"reason": P07EarthConvert.R_CLOSED, "card": &""}
	var got := practice.pick(shown_card)
	var why := String(got["reason"])
	flash = tx("f_picked") % card_name(shown_card) if why == "" else _why_text(why, shown_card)
	shown_card = &""
	_refresh()
	return got


## Start this sample again from scratch
func retry() -> void:
	if _closed:
		return
	practice.retry()
	flash = tx("f_retry")
	shown_card = &""
	_refresh()


## Close: the practice is dropped (nothing is kept anywhere)
func close_practice() -> void:
	if _closed:
		return
	_closed = true
	if practice != null:
		practice.close()
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region words
func god_name(god: StringName) -> String:
	if god == &"":
		return tx("faithless")
	var run := practice.run() if practice != null else null
	var def: FaithDef = run.faith_defs.get(god, null) if run != null else null
	return Names.of(def) if def != null else String(god)


func card_name(cid: StringName) -> String:
	var lv := practice.level() if practice != null else null
	var def := lv.card_def(cid) if lv != null else null
	return Names.of(def) if def != null else String(cid)


func card_text(cid: StringName) -> String:
	var lv := practice.level() if practice != null else null
	return Glossary.strip_bbcode(lv.card_text(cid)) if lv != null else ""


func item_name(uid: int) -> String:
	var run := practice.run() if practice != null else null
	if run == null:
		return str(uid)
	for inst: ItemInstance in run._owned_now():
		if inst.uid == uid:
			return Names.of_item(inst)
	return str(uid)


## Card names with counts ("A, B ×2"); [param counts] = {cid: n}
func _cards_text(counts: Dictionary) -> String:
	var parts: Array[String] = []
	for k in counts:
		var n := int(counts[k])
		parts.append(card_name(StringName(String(k))) if n <= 1 else tx("times") % [card_name(StringName(String(k))), n])
	return tx("sep").join(parts) if not parts.is_empty() else tx("none")


func _names(ids: Array) -> String:
	var parts: Array[String] = []
	for c in ids:
		parts.append(card_name(StringName(String(c))))
	return tx("sep").join(parts) if not parts.is_empty() else tx("none")


func _items_text(uids: Array) -> String:
	var parts: Array[String] = []
	for u in uids:
		parts.append(item_name(int(u)))
	return tx("sep").join(parts) if not parts.is_empty() else tx("none")


func _why_text(why: String, subject: StringName) -> String:
	match why:
		P07EarthConvert.R_SAME:
			return tx("f_same") % god_name(subject)
		P07EarthConvert.R_NOT_TARGET:
			return tx("f_not_target") % god_name(subject)
		P07EarthConvert.R_BEFORE:
			return tx("f_before")
		P07EarthConvert.R_STALE:
			return tx("f_stale")
		P07EarthConvert.R_NO_PICK:
			return tx("f_no_pick")
		P07EarthConvert.R_CLOSED:
			return tx("f_closed")
	return why     # the altar's own words
#endregion


#region report
## The right column below the keys
func report_text() -> String:
	var p := practice
	if p == null or p.run() == null:
		return ""
	var lines: Array[String] = []
	if p.finished():
		_final_lines(lines)
	elif p.converted_to != &"":
		_redraw_lines(lines)
	elif p.faith() == &"":
		_faithless_lines(lines)
	elif p.refusal() != "":
		_refused_lines(lines)
	else:
		_before_lines(lines)
	return "\n".join(lines)


func _head_text() -> String:
	var p := practice
	if p.faith() == &"":
		return tx("r_fl_head") % p.level().level()
	return tx("r_now") % [god_name(p.faith()), p.level().level()]


## What follows the god and what stays, from the practice run as it is now
func _now_lines(lines: Array[String]) -> void:
	var p := practice
	var run := p.run()
	var lv := p.level()
	var god_cards := {}
	var generic := {}
	for k in lv.taken:
		var cid := StringName(String(k))
		if p.owner(cid) == p.faith() and p.faith() != &"":
			god_cards[cid] = int(lv.taken[k])
		elif p.owner(cid) == &"":
			generic[cid] = int(lv.taken[k])
	lines.append(tx("r_follow") % [god_name(p.faith()), _cards_text(god_cards)])
	lines.append(tx("r_keep") % [_cards_text(generic), run._owned_now().size()])
	for inst: ItemInstance in run._owned_now():
		var kind := StringName(String(TempLayers.of(inst).get("kind", "")))
		if kind == TempLayers.EARTH_GUARD:
			lines.append(tx("r_temp") % [Names.of_item(inst), UiText.t("build.guard"), god_name(StringName(String(TempLayers.of(inst).get("faith", ""))))])
	if not p.altar().used.is_empty():
		lines.append(tx("r_altar_used"))


## Before converting: what follows the god and what stays; with a preview shown, the preview comes first
## (what was clicked reads without scrolling) and replaces the keep / stop lines it repeats
func _before_lines(lines: Array[String]) -> void:
	var p := practice
	var shown_cards: Array = p.batch()["cards"]
	if p.shown == &"":
		_now_lines(lines)
		if not shown_cards.is_empty():
			lines.append(tx("r_on_display") % _names(shown_cards))
		lines.append(tx("r_no_peek"))
		return
	var info := p.preview_info
	lines.append(tx("r_p_head") % god_name(p.shown))
	lines.append(tx("r_p_lose") % _cards_text(info["lost"]))
	lines.append(tx("r_p_keep") % [p.level().level(), _cards_text(info["kept"]), (info["items_kept"] as Array).size()])
	for uid in info["temp_stopped"]:
		lines.append(tx("r_p_stop") % [item_name(uid), UiText.t("build.guard")])
	if not (info["old_offer"] as Array).is_empty():
		lines.append(tx("r_p_void") % _names(info["old_offer"]))
	if bool(info["old_state"]):
		lines.append(tx("r_p_clear") % god_name(info["old"]))
	lines.append(tx("r_p_redraw") % [int(info["repick_qual"]), int(info["repick_base"])])
	if int(info["regular"]) > 0:
		lines.append(tx("r_p_more") % int(info["regular"]))
	lines.append(tx("r_p_once"))
	lines.append("")
	if not shown_cards.is_empty():
		lines.append(tx("r_on_display") % _names(shown_cards))
	lines.append(tx("r_no_peek"))


func _batch_lines(lines: Array[String], b: Dictionary) -> void:
	var p := practice
	var cards: Array = b["cards"]
	match b["kind"]:
		P07EarthConvert.REPICK_QUAL:
			lines.append(tx("k_repick_qual") % god_name(p.faith()))
		P07EarthConvert.REPICK_BASE:
			lines.append(tx("k_repick_base") % god_name(p.faith()))
		P07EarthConvert.NORMAL:
			lines.append(tx("k_normal") % int(b["level"]))
		P07EarthConvert.QUAL:
			lines.append(tx("k_qual") % int(b["level"]))
		P07EarthConvert.GENERIC:
			lines.append(tx("k_generic") % int(b["level"]))
		P07EarthConvert.SPECIAL:
			lines.append(tx("k_special"))
		_:
			lines.append(tx("k_none"))
			return
	var parts: Array[String] = []
	for c in cards:
		var god := p.owner(c)
		parts.append(tx("owned") % [card_name(c), god_name(god) if god != &"" else tx("generic")])
	lines.append(tx("r_cards") % [cards.size(), tx("sep").join(parts)])
	if shown_card != &"" and cards.has(shown_card):
		lines.append("")
		lines.append(tx("r_look") % [card_name(shown_card), card_text(shown_card)])


func _redraw_lines(lines: Array[String]) -> void:
	var p := practice
	var ci := p.convert_info
	var left := p.left()
	lines.append(tx("r_d_progress") % [int(ci["repick_qual"]) - int(left["repick_qual"]), int(ci["repick_qual"]),
		int(ci["repick_base"]) - int(left["repick_base"]), int(ci["repick_base"])])
	if int(left["regular"]) > 0:
		lines.append(tx("r_d_regular") % int(left["regular"]))
	lines.append("")
	_batch_lines(lines, p.batch())


func _final_lines(lines: Array[String]) -> void:
	var p := practice
	var f := p.final_report()
	lines.append(tx("r_f_head") % [god_name(f["old"]), god_name(f["new"])])
	if (f["items_gone"] as Array).is_empty():
		lines.append(tx("r_f_bag") % [(f["items_kept"] as Array).size(), _items_text(f["items_kept"])])
	else:
		lines.append(tx("r_f_gone") % _items_text(f["items_gone"]))
	if (f["items_new"] as Array).is_empty():
		lines.append(tx("r_f_new_none"))
	else:
		lines.append(tx("r_f_new") % [(f["items_new"] as Array).size(), _items_text(f["items_new"])])
	for uid in f["temp_stopped"]:
		lines.append(tx("r_f_stopped") % [item_name(uid), UiText.t("build.guard"), god_name(f["old"])])
	lines.append(tx("r_f_level") % p.level().level())
	lines.append(tx("r_f_kept") % _cards_text(f["kept"]))
	lines.append(tx("r_f_lost") % _cards_text(f["lost"]))
	lines.append(tx("r_f_gained") % _cards_text(f["gained"]))
	if bool(f["altar_same"]):
		lines.append(tx("r_f_altar"))
	lines.append(tx("r_f_once") % String(f["refusal"]))


func _faithless_lines(lines: Array[String]) -> void:
	var p := practice
	lines.append(tx("r_fl_why") % p.refusal())
	lines.append("")
	_batch_lines(lines, p.batch())


func _refused_lines(lines: Array[String]) -> void:
	var p := practice
	lines.append(tx("r_refused") % p.refusal())
	match String(p.key):
		"closed":
			lines.append(tx("n_closed"))
		"only_one":
			lines.append(tx("n_only_one") % god_name(p.faith()))
		"locked":
			lines.append(tx("n_locked"))
		"converted":
			lines.append(tx("n_converted"))
	lines.append("")
	_now_lines(lines)
#endregion


#region layout
func _label(parent_node: Node, pos: Vector2, box: Vector2, px: int, ink: Color) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = box
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.label(label, px, ink)
	parent_node.add_child(label)
	return label


func _refresh() -> void:
	if practice == null or _side == null:
		return
	var p := practice
	grid.inventory = p.run().board if p.run() != null else null
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == at)
	_head.text = _head_text() if p.run() != null else ""
	for child in _targets.get_children():
		_targets.remove_child(child)
		child.queue_free()
	target_keys.clear()
	var lead := Label.new()
	UiTheme.label(lead, 17, INK)
	lead.text = tx("to")
	lead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_targets.add_child(lead)
	var refused := p.refusal() != ""
	for god in p.targets():
		var g: StringName = god
		var b := StoneChip.make(god_name(g), look_god.bind(g))
		b.set_pressed_no_signal(p.shown == g)
		b.disabled = refused
		target_keys[g] = b
		_targets.add_child(b)
	confirm_key.disabled = p.shown == &"" or p.why_not(p.shown) != ""
	cancel_key.disabled = p.shown == &""
	_actions.visible = p.waiting()     # converted or cannot convert: no Convert / Cancel
	_targets.visible = p.converted_to == &""
	for child in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	card_keys.clear()
	var b2 := p.batch() if not p.waiting() else {"cards": []}
	for cid in b2["cards"]:
		var c: StringName = cid
		var k := StoneChip.make(card_name(c), look_card.bind(c))
		k.set_pressed_no_signal(shown_card == c)
		card_keys[c] = k
		_cards.add_child(k)
	take_key.disabled = shown_card == &"" or not card_keys.has(shown_card)
	take_key.get_parent().visible = not card_keys.is_empty()
	_report.text = report_text()
	(_report.get_parent() as ScrollContainer).scroll_vertical = 0
	if flash != "":
		_hint.text = flash
	elif p.finished():
		_hint.text = tx("h_done")
	elif not card_keys.is_empty():
		_hint.text = tx("h_pick_card")
	elif p.waiting():
		_hint.text = tx("h_pick_god")
	else:
		_hint.text = tx("h_refused")
#endregion
