## P07-1L practice window: what banning ONE earth card for now does to an actual pick. Marked "practice
## only, does not affect the run" and "this sample only". Left: the 1H draft (real card names, protected
## and not-drawable reasons, one card at most, restore default) and its drawable range. Right: after
## [Trial draw], the default batch and the banned-for-now batch side by side from the same start
## ([P07EarthPoolDraw]: two independent copies of the sample, real LevelModule draw), the swapped cards
## or "the same batch", each card with its effect; [Reroll both] rerolls both sides or neither (with the
## reason) and shows the batch before and the rerolls left on each side. Fold / unfold keeps the
## result; changing the draft, the sample or [Start over] drops both sides; closing drops everything.
## Samples that are not an undealt earth normal pick are read only, with the reason. Opened only by
## tools/p07/earth_pool_draw.gd and tests (no pantheon entry). Text lives in [constant TEXT]; the
## protection and not-drawable reasons reuse [P07EarthPoolPreviewWindow]'s.
class_name P07EarthPoolDrawWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 148, 440, 498)
const REPORT_RECT := Rect2(486, 148, 672, 498)
const ROW_A_Y := 56.0
const ROW_B_Y := 100.0
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const SIDES: Array[String] = [P07EarthPoolDraw.DEFAULT, P07EarthPoolDraw.BANNED]

const TEXT := {
	"title": {"zh": "大地 · 禁用一张后试抽（演练）", "en": "Earth · trial draw with one card banned (practice)"},
	"badge": {"zh": "仅演练，不影响出征 · 结果只对这份样例有效", "en": "Practice only, does not affect the run · this sample only"},
	"row_a": {"zh": "可试抽：", "en": "Can draw:"},
	"row_b": {"zh": "只读：", "en": "Read only:"},
	# samples
	"s_fresh": {"zh": "刚升级", "en": "Just levelled"},
	"s_no_rerolls": {"zh": "没有重选", "en": "No rerolls"},
	"s_last": {"zh": "大地只剩一张", "en": "One earth card left"},
	"s_dealt": {"zh": "已摆出", "en": "Dealt"},
	"s_qual": {"zh": "质变位", "en": "Qual slot"},
	"s_generic": {"zh": "质变拿完", "en": "Quals done"},
	"s_repick": {"zh": "改信重选", "en": "Repick"},
	"s_select": {"zh": "甄选", "en": "Select"},
	"s_faithless": {"zh": "无信者", "en": "Faithless"},
	"d_fresh": {"zh": "第 4 级，拿过【磐石】，还欠 3 次普通选牌", "en": "level 4, Bedrock taken, 3 normal picks owed"},
	"d_no_rerolls": {"zh": "同上，但没有重选次数", "en": "as above, but no rerolls"},
	"d_last": {"zh": "同上，但别的大地普通牌都已移除", "en": "as above, every other earth normal card removed"},
	"d_dealt": {"zh": "同上，下一批已经摆在眼前", "en": "as above, the next batch is already on display"},
	"d_qual": {"zh": "第 6 级，普通选牌都选完了，下一次是质变位", "en": "level 6, normal picks done, a qual slot is next"},
	"d_generic": {"zh": "同上，但质变和升级全拿完", "en": "as above, every qual and upgrade taken"},
	"d_repick": {"zh": "改信后还欠一次基础牌重选", "en": "one base-card repick owed after a faith change"},
	"d_select": {"zh": "【甄选】的三件材料正等着挑", "en": "the three Select materials are waiting"},
	"d_faithless": {"zh": "这一局不奉神", "en": "this run follows no god"},
	# read-only reasons
	"o_not_earth": {"zh": "这份样例奉的不是大地之神，没有大地牌可以禁用。这里只看，不试抽。", "en": "This sample does not follow the earth god: no earth card to ban. Read only, no trial draw."},
	"o_no_pick": {"zh": "现在不欠选牌。这里只看，不试抽。", "en": "No pick is owed right now. Read only, no trial draw."},
	"o_dealt": {"zh": "下一批已经摆出来了，摆出来的牌保持原样。这里只看，不试抽。", "en": "The next batch is already on display and stays as it is. Read only, no trial draw."},
	"o_special": {"zh": "下一次先挑【甄选】的材料，不是普通选牌，按它自己的规则来。这里只看，不试抽。", "en": "Select's materials come first; that is not a normal pick and keeps its own rules. Read only, no trial draw."},
	"o_repick": {"zh": "改信后的重选还没选完，按重选的规则来。这里只看，不试抽。", "en": "Faith-change repicks are still owed and keep their own rules. Read only, no trial draw."},
	"o_qual": {"zh": "下一次是质变位，暂时禁用只作用在普通选牌上。这里只看，不试抽。", "en": "A qual slot is next; a ban for now only applies to normal picks. Read only, no trial draw."},
	"o_generic": {"zh": "下一次是质变位，质变都拿完了改出通用牌，暂时禁用管不到。这里只看，不试抽。", "en": "A qual slot is next and shows generic cards (every qual taken); a ban does not apply. Read only, no trial draw."},
	"o_ban": {"zh": "%s现在不能禁用（%s），先恢复默认。", "en": "%s cannot be banned now (%s); restore default first."},
	# left column
	"h_options": {"zh": "可以暂时禁用（点名字选，再点一次取消）", "en": "May be banned for now (click a name, again to cancel)"},
	"h_protected": {"zh": "受保护，不能禁用", "en": "Protected, cannot be banned"},
	"n_none": {"zh": "现在没有能安全禁用的大地牌，只能看默认结果。", "en": "No earth card can be safely banned right now; only the default result."},
	"l_no_draft": {"zh": "草稿：没有禁用（两边会完全一样）", "en": "Draft: nothing banned (both sides will be the same)"},
	"l_draft": {"zh": "草稿：暂时禁用%s（这次最多 %d 张）", "en": "Draft: %s banned for now (at most %d this time)"},
	"l_effect": {"zh": "%s的效果：%s", "en": "%s does: %s"},
	"l_default": {"zh": "默认可抽：%d 张（大地 %d · 通用 %d）", "en": "Default drawable: %d (earth %d · generic %d)"},
	"l_after": {"zh": "禁用后可抽：%d 张（大地 %d · 通用 %d）", "en": "Drawable with the ban: %d (earth %d · generic %d)"},
	# right column
	"r_sample": {"zh": "样例：%s（%s）", "en": "Sample: %s (%s)"},
	"r_pick": {"zh": "下一次普通选牌：第 %d 级，每次摆 %d 张，重选还有 %d 次", "en": "Next normal pick: level %d, shows %d cards, %d rerolls left"},
	"r_none": {"zh": "还没有试抽：点【对照试抽】，两边从同一份样例各抽这一批。", "en": "No trial draw yet: press Trial draw and both sides draw this batch from the same sample."},
	"r_folded": {"zh": "结果已收起，点【展开结果】还是这一批。", "en": "Result folded; Unfold shows the same batch."},
	"c_default": {"zh": "默认", "en": "Default"},
	"c_banned": {"zh": "暂时禁用%s", "en": "%s banned for now"},
	"c_banned_none": {"zh": "暂时禁用：没有", "en": "Banned for now: none"},
	"c_before": {"zh": "重选之前：%s", "en": "Before the reroll: %s"},
	"c_left": {"zh": "重选还有 %d 次", "en": "Rerolls left: %d"},
	"c_left_used": {"zh": "重选：%d 次 → %d 次", "en": "Rerolls left: %d → %d"},
	"c_card": {"zh": "%s", "en": "%s"},
	"x_same": {"zh": "两边这一批完全一样。", "en": "Both sides show exactly the same batch."},
	"x_same_ban": {"zh": "两边这一批完全一样：%s这一批本来就没出现。", "en": "Both sides show exactly the same batch: %s was not in it anyway."},
	"x_gone": {"zh": "默认有、禁用这边没有：%s", "en": "In the default batch only: %s"},
	"x_came": {"zh": "禁用这边换来：%s", "en": "In the banned batch instead: %s"},
	"x_note": {"zh": "这只是这份样例的这一次结果，不能预告真正出征时抽到什么。改禁用、换样例或重练都会丢掉两边的结果，关掉窗口全部丢掉。",
		"en": "This is only this sample's result this time; it does not tell what a real run will draw. Changing the ban, the sample or starting over drops both sides; closing drops everything."},
	# keys
	"draw": {"zh": "对照试抽", "en": "Trial draw"},
	"reroll": {"zh": "再选一次", "en": "Reroll both"},
	"fold": {"zh": "收起结果", "en": "Fold"},
	"unfold": {"zh": "展开结果", "en": "Unfold"},
	"restore": {"zh": "恢复默认", "en": "Restore default"},
	"retry": {"zh": "重练", "en": "Start over"},
	"back": {"zh": "返回", "en": "Back"},
	# one-line answers
	"f_rerolled": {"zh": "两边各重选了一次", "en": "Both sides rerolled once"},
	"f_no_rerolls": {"zh": "%s那边没有重选次数了：两边都没换，次数都没扣", "en": "%s has no reroll left: neither side changed, nothing used"},
	"f_no_cards": {"zh": "%s那边没有牌可换：两边都没换，次数都没扣", "en": "%s shows no card to reroll: neither side changed, nothing used"},
	"f_not_drawn": {"zh": "先点【对照试抽】", "en": "Press Trial draw first"},
	"f_dropped_draw": {"zh": "两边的试抽结果已丢掉，再点【对照试抽】从样例重新抽", "en": "Both trial results dropped; Trial draw starts again from the sample"},
	"f_retry": {"zh": "已重练：两边的试抽结果已丢掉", "en": "Started over: both trial results dropped"},
	"f_unknown": {"zh": "找不到这张牌，草稿没有改动", "en": "No such card; draft unchanged"},
	"f_generic": {"zh": "%s是通用牌，不在这次可禁用的范围，草稿没有改动", "en": "%s is a generic card, not bannable here; draft unchanged"},
	"f_protected": {"zh": "%s受保护（%s），草稿没有改动", "en": "%s is protected (%s); draft unchanged"},
	"f_unavailable": {"zh": "%s现在抽不到（%s），草稿没有改动", "en": "%s is not drawable now (%s); draft unchanged"},
	"f_cancel": {"zh": "取消了禁用%s", "en": "No longer banning %s"},
	"f_restored": {"zh": "已恢复默认", "en": "Default restored"},
	"f_switched": {"zh": "换了样例：%s在这里不能禁用，草稿恢复默认", "en": "Sample switched: %s cannot be banned here, draft back to default"},
}

## Samples in tab order: [{key, run}] (first [member row_a] can draw); the window only reads them
var samples: Array = []
## How many tabs go on the first row
var row_a := 3
## Shown sample index
var at := 0
var draft: P07EarthPoolPreview.Draft = null
var trial: P07EarthPoolDraw = null
## Result folded (kept, not shown)
var folded := false
## Option keys of the shown sample: card id -> Button
var option_keys: Dictionary = {}
var tab_keys: Array[Button] = []
var draw_key: Button = null
var reroll_key: Button = null
var fold_key: Button = null
var restore_key: Button = null
var retry_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
## Side -> its column (VBox) on the right
var columns: Dictionary = {}
var on_close := Callable()
## Last action's one-line answer (top of the right column; cleared by the next action)
var flash := ""
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _head: Label = null
var _diff: Label = null
var _cols: HBoxContainer = null
var _foot: Label = null
var _closed := false


static func tx(key: String) -> String:
	if TEXT.has(key):
		return UiText.pick(TEXT[key], key)
	return P07EarthPoolPreviewWindow.tx(key)


## Open on [param host] over [param p_samples] ([{key, run}]); null when there is nothing to show
static func open(host: Node, p_samples: Array, p_row_a: int = 3) -> P07EarthPoolDrawWindow:
	if host == null or p_samples.is_empty():
		return null
	var w := P07EarthPoolDrawWindow.new()
	w.samples = p_samples
	w.row_a = p_row_a
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	draft = P07EarthPoolPreview.Draft.new(lv())
	trial = P07EarthPoolDraw.new(samples[at])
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
	_badge = _label(bg, Vector2(26, 12), Vector2(1128, 36), 20, GOLD)
	_badge.text = tx("badge")
	for row in 2:
		var tabs := UiTheme.hbox(10)
		tabs.name = "SamplesA" if row == 0 else "SamplesB"
		tabs.position = Vector2(26, ROW_A_Y if row == 0 else ROW_B_Y)
		bg.add_child(tabs)
		var lead := Label.new()
		UiTheme.label(lead, 17, INK)
		lead.text = tx("row_a" if row == 0 else "row_b")
		lead.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tabs.add_child(lead)
		for i in samples.size():
			if (i < row_a) != (row == 0):
				continue
			var k := i
			var b := StoneChip.make(tx("s_" + String(samples[i]["key"])), func(): select_sample(k))
			tab_keys.append(b)
			tabs.add_child(b)
	var left := ScrollContainer.new()
	left.name = "Draft"
	left.position = LIST_RECT.position
	left.size = LIST_RECT.size
	left.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(left)
	_list = UiTheme.vbox(6)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_list)
	var right := ScrollContainer.new()
	right.name = "Trial"
	right.position = REPORT_RECT.position
	right.size = REPORT_RECT.size
	right.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(right)
	_right = UiTheme.vbox(10)
	_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(_right)
	_head = _line_in(_right, "", 18, INK)
	_diff = _line_in(_right, "", 18, GOLD)
	_cols = UiTheme.hbox(16)
	_cols.name = "Sides"
	_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_cols)
	for side in SIDES:
		var col := UiTheme.vbox(4)
		col.name = side.capitalize()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		_cols.add_child(col)
		columns[side] = col
	_foot = _line_in(_right, "", 17, INK)
	controls = UiTheme.hbox(12)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	draw_key = UiTheme.make_stone_button(tx("draw"), trial_draw)
	reroll_key = UiTheme.make_stone_button(tx("reroll"), reroll_both)
	fold_key = UiTheme.make_stone_button(tx("fold"), toggle_fold)
	restore_key = UiTheme.make_stone_button(tx("restore"), restore_default)
	retry_key = UiTheme.make_stone_button(tx("retry"), retry)
	back_key = UiTheme.make_stone_button(tx("back"), close_window)
	for k in [draw_key, reroll_key, fold_key, restore_key, retry_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_refresh()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


## The shown sample's run (read only)
func sample_run() -> RunState:
	return samples[at]["run"] as RunState if at >= 0 and at < samples.size() else null


## The shown sample's level module (read only)
func lv() -> LevelModule:
	var r := sample_run()
	return LevelModule.of(r) if r != null else null


#region actions
## Click a card name: choose / cancel / replace (1H draft). A change drops both trial sides
func pick(cid: StringName) -> Dictionary:
	if _closed:
		return {}
	var was := draft.ban
	var got := draft.pick(cid)
	match String(got["reason"]):
		P07EarthPoolPreview.R_PREVIEW:
			flash = ""
		P07EarthPoolPreview.R_DEFAULT:
			flash = tx("f_cancel") % card_name(was)
		P07EarthPoolPreview.R_PROTECTED:
			flash = tx("f_protected") % [card_name(cid), why_text(String(got["why"]), cid)]
		P07EarthPoolPreview.R_UNAVAILABLE:
			flash = tx("f_unavailable") % [card_name(cid), why_text(String(got["why"]), cid)]
		P07EarthPoolPreview.R_NOT_EARTH_CARD:
			flash = tx("f_generic") % card_name(cid)
		_:
			flash = tx("f_unknown")
	_follow_draft()
	_refresh()
	return got


## Back to no ban (drops both trial sides)
func restore_default() -> void:
	if _closed:
		return
	draft.clear()
	flash = tx("f_restored")
	_follow_draft()
	_refresh()


## Show sample [param i]: both trial sides go, the draft is re-validated there. Returns the dropped id
func select_sample(i: int) -> StringName:
	if _closed or i < 0 or i >= samples.size():
		return &""
	at = i
	var dropped := draft.rebind(lv())
	trial.rebind(samples[at])
	trial.set_ban(draft.ban)
	folded = false
	flash = tx("f_switched") % card_name(dropped) if dropped != &"" else ""
	_refresh()
	return dropped


## [Trial draw]: both sides draw this batch from fresh copies of the sample. {reason, why}
func trial_draw() -> Dictionary:
	if _closed:
		return {"reason": P07EarthPoolDraw.R_CLOSED, "why": ""}
	folded = false
	var got := trial.draw()
	flash = ""     # a refusal is already said at the top of the column
	_refresh()
	return got


## [Reroll both]: both sides or neither. {reason, side}
func reroll_both() -> Dictionary:
	if _closed:
		return {"reason": P07EarthPoolDraw.R_CLOSED, "side": ""}
	var got := trial.reroll()
	match String(got["reason"]):
		"":
			flash = tx("f_rerolled")
			folded = false
		P07EarthPoolDraw.X_NONE_LEFT:
			flash = tx("f_no_rerolls") % side_name(String(got["side"]))
		P07EarthPoolDraw.X_NO_CARDS:
			flash = tx("f_no_cards") % side_name(String(got["side"]))
		_:
			flash = tx("f_not_drawn")
	_refresh()
	return got


## Fold / unfold the result (kept either way)
func toggle_fold() -> void:
	if _closed or not trial.drawn():
		return
	folded = not folded
	flash = ""
	_refresh()


## [Start over]: both sides go; the draft stays
func retry() -> void:
	if _closed:
		return
	trial.discard()
	folded = false
	flash = tx("f_retry")
	_refresh()


## Close: the draft and both copies are dropped (nothing is kept anywhere)
func close_window() -> void:
	if _closed:
		return
	_closed = true
	if trial != null:
		trial.close()
	if draft != null:
		draft.close()
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed


## The draft changed: the trial follows it (both sides dropped when there was a result)
func _follow_draft() -> void:
	if trial.ban == draft.ban:
		return
	var had := trial.drawn()
	trial.set_ban(draft.ban)
	folded = false
	if had:
		flash = (flash + "\n" if flash != "" else "") + tx("f_dropped_draw")
#endregion


#region text
func card_name(cid: StringName) -> String:
	var def: RunBuffDef = lv().card_def(cid) if lv() != null else null
	var shown := Names.of(def) if def != null else ""
	return "【%s】" % shown if shown != "" and UiText.lang == "zh" else (shown if shown != "" else String(cid))


## The card's effect line, no BBCode
func effect_of(cid: StringName) -> String:
	return Glossary.strip_bbcode(lv().card_text(cid)) if lv() != null else ""


func side_name(side: String) -> String:
	if side == P07EarthPoolDraw.DEFAULT:
		return tx("c_default")
	return tx("c_banned") % card_name(trial.ban) if trial.ban != &"" else tx("c_banned_none")


func _names(ids: Array) -> String:
	var parts: PackedStringArray = []
	for cid in ids:
		parts.append(card_name(StringName(cid)))
	return ("、" if UiText.lang == "zh" else ", ").join(parts) if not parts.is_empty() else tx("none")


## Why this sample is read only (or why the draft card cannot be banned), in player words
func read_only_text(got: Dictionary) -> String:
	var reason := String(got.get("reason", ""))
	if reason == P07EarthPoolDraw.R_BAN:
		var why := String(got.get("detail", got.get("why", "")))
		return tx("o_ban") % [card_name(trial.ban), why_text(why, trial.ban)]
	if reason == P07EarthPoolDraw.R_CLOSED:
		return ""
	return tx("o_" + reason)


## A protection (P_*) or not-drawable ([method EarthPool.why_not]) reason in player words
func why_text(why: String, cid: StringName) -> String:
	match why:
		P07EarthPoolPreview.P_QUAL, P07EarthPoolPreview.P_UPGRADE, P07EarthPoolPreview.P_FORCED, P07EarthPoolPreview.P_REPICK, P07EarthPoolPreview.P_LAST:
			return tx("p_" + why)
		P07EarthPoolPreview.P_PREREQ:
			return tx("p_prereq") % _names(_needed(cid))
		P07EarthPoolPreview.P_GUARANTEED:
			return tx("p_guaranteed") % card_name(StringName(String(lv().rules().card(cid).get("guaranteed_by", ""))))
		P07EarthPoolPreview.P_SHORT:
			return tx("p_short") % int(draft.info.get("choices", 3))
		"removed", "taken", "max", "other_god":
			return tx("u_" + why)
	var tail := why.get_slice(":", 1)
	if why.begins_with("after:"):
		return tx("u_after") % card_name(StringName(tail))
	if why.begins_with("base:"):
		return tx("u_base") % card_name(StringName(tail))
	if why.begins_with("excluded_by:"):
		return tx("u_excluded") % card_name(StringName(tail))
	if why.begins_with("when:"):
		return tx("u_when")
	if why.begins_with("requires:"):
		return tx("u_requires")
	return tx("u_other")


func _needed(cid: StringName) -> Array:
	for row in draft.info.get("rows", []):
		if StringName(row["id"]) == cid:
			return row["needed_by"]
	return []


## Everything the left column says
func list_text() -> String:
	var parts: PackedStringArray = []
	if _list != null:
		for c in _list.get_children():
			if c is Label:
				parts.append((c as Label).text)
			for k in c.get_children():
				if k is Button:
					parts.append((k as Button).text)
	return "\n".join(parts)


## Everything the right column says (head, both columns, foot)
func report_text() -> String:
	var parts: PackedStringArray = [_head.text, _diff.text]
	for side in SIDES:
		for c in (columns[side] as Node).get_children():
			if c is Label:
				parts.append((c as Label).text)
	parts.append(_foot.text)
	return "\n".join(parts)


## One column's text
func column_text(side: String) -> String:
	var parts: PackedStringArray = []
	for c in (columns[side] as Node).get_children():
		if c is Label:
			parts.append((c as Label).text)
	return "\n".join(parts)


func _head_text() -> String:
	var lines: Array[String] = []
	if flash != "":
		lines.append(flash)
		lines.append("")
	var key := String(samples[at]["key"])
	lines.append(tx("r_sample") % [tx("s_" + key), tx("d_" + key)])
	var ok := trial.check()
	if String(ok["reason"]) != "":
		lines.append(read_only_text(ok))
		return "\n".join(lines)
	var l := lv()
	lines.append(tx("r_pick") % [int(l.current_pick().get("level", 0)), l.rules().choices, l.rerolls_left()])
	if not trial.drawn():
		lines.append(tx("r_none"))
	elif folded:
		lines.append(tx("r_folded"))
	return "\n".join(lines)


## What changed between the two sides (shown above the columns)
func _diff_text() -> String:
	if not trial.drawn() or folded:
		return ""
	var d := trial.diff()
	if bool(d["same"]):
		return tx("x_same_ban") % card_name(trial.ban) if trial.ban != &"" else tx("x_same")
	return "\n".join([tx("x_gone") % _names(d["gone"]), tx("x_came") % _names(d["came"])])


func _foot_text() -> String:
	return tx("x_note") if trial.drawn() else ""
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


func _refresh_list() -> void:
	_clear(_list)
	option_keys.clear()
	var s: Dictionary = draft.info
	if not bool(s.get("earth", false)):
		_line_in(_list, tx("n_not_earth"), 17, INK)
		return
	_line_in(_list, tx("h_options"), 17, GOLD)
	var options: Array = s.get("options", [])
	if options.is_empty():
		_line_in(_list, tx("n_none"), 16, DIM)
	var flow := HFlowContainer.new()
	flow.name = "Options"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(flow)
	for cid in options:
		var id := StringName(cid)
		var b := StoneChip.make(card_name(id), func(): pick(id))
		b.set_pressed_no_signal(draft.ban == id)
		option_keys[id] = b
		flow.add_child(b)
	var res := draft.result()
	var r := lv().rules()
	var before: Array = res.get("before", [])
	if draft.ban == &"":
		_line_in(_list, tx("l_no_draft"), 17, GOLD)
	else:
		_line_in(_list, tx("l_draft") % [card_name(draft.ban), P07EarthPoolPreview.LIMIT], 17, GOLD)
		_line_in(_list, tx("l_effect") % [card_name(draft.ban), effect_of(draft.ban)], 16, INK)
	_line_in(_list, tx("l_default") % [before.size(), _earth_n(r, before), before.size() - _earth_n(r, before)], 16, INK)
	if draft.ban != &"":
		var after: Array = res.get("after", [])
		_line_in(_list, tx("l_after") % [after.size(), _earth_n(r, after), after.size() - _earth_n(r, after)], 16, INK)
	var guarded: Array[String] = []
	for row in s.get("rows", []):
		if String(row["state"]) == P07EarthPoolPreview.PROTECTED and String(row["pool"]) == "normal":
			var cid := StringName(row["id"])
			guarded.append(tx("row") % [card_name(cid), why_text(String(row["reason"]), cid)])
	if not guarded.is_empty():
		_line_in(_list, tx("h_protected"), 17, GOLD)
		for line in guarded:
			_line_in(_list, line, 16, DIM)


func _refresh_sides() -> void:
	for side in SIDES:
		_clear(columns[side])
	_cols.visible = trial.drawn() and not folded
	if not _cols.visible:
		return
	for side in SIDES:
		var col: VBoxContainer = columns[side]
		var row: Dictionary = trial.sides[side]
		_line_in(col, side_name(side), 18, GOLD)
		if bool(row["rerolled"]):
			_line_in(col, tx("c_before") % _names(row["before"]), 15, DIM)
		for cid in row["now"]:
			var id := StringName(cid)
			var name_line := _line_in(col, tx("c_card") % card_name(id), 17, GOLD if id == trial.ban else INK)
			name_line.name = "Card"
			_line_in(col, effect_of(id), 15, DIM)
		var left := int(row["rerolls_left"])
		_line_in(col, tx("c_left_used") % [int(row["left_before"]), left] if bool(row["rerolled"]) else tx("c_left") % left, 15, INK)


func _refresh() -> void:
	if _list == null or draft == null:
		return
	for i in tab_keys.size():
		tab_keys[i].set_pressed_no_signal(i == at)
	_refresh_list()
	_refresh_sides()
	_head.text = _head_text()
	_diff.text = _diff_text()
	_diff.visible = _diff.text != ""
	_foot.text = _foot_text()
	_foot.visible = _foot.text != ""
	var can := String(trial.check()["reason"]) == ""
	draw_key.disabled = not can or trial.drawn()
	reroll_key.disabled = not trial.drawn() or folded
	fold_key.disabled = not trial.drawn()
	fold_key.text = tx("unfold") if folded else tx("fold")
	restore_key.disabled = draft.ban == &""
	retry_key.disabled = not trial.drawn()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	(_list.get_parent() as ScrollContainer).scroll_vertical = 0


static func _earth_n(r: LevelRules, ids: Array) -> int:
	var n := 0
	for cid in ids:
		if r.god_of(StringName(cid)) == EarthPool.GOD:
			n += 1
	return n
#endregion
