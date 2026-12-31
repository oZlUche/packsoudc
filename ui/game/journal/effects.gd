## 记录册选牌。只读本局状态，旧值和新值取同一时刻的背包、金币和层数。
extends VBoxContainer

const Wealth := preload("res://core/run/roles/collector_wealth.gd")
const Bundle := preload("res://core/run/scavenger_bundle.gd")
const PAPER_TEXT := Color("ddc7aa")
const STAT := Color("acbfb7")
const RESULT := Color("ffce80")
const ARROW_GAP := 10

const LINEAR := [&"card_carry", &"card_vitality", &"card_hp_flat", &"card_hp_pct", &"card_regen",
	&"card_stamina_flat", &"card_stamina_pct", &"card_weapon_damage", &"card_weapon_haste",
	&"card_weapon_cost", &"card_crit_chance", &"card_crit_damage"]

var _width: float
var _terms: Array
var _rank: int
var replaces_now := false
var _new_values: Array[Label] = []


func _init(level: LevelModule, cid: StringName, body: RichTextLabel, width: float) -> void:
	name = "Effects"
	_width = width
	_terms = body.get_meta(&"card_terms")
	_rank = level.count_of(cid) + 1
	UiTheme.spacing(self, 0)
	var run := level.run_state()
	if not _specific(run, cid):
		_from_face(body.get_meta(&"card_text"), body.get_meta(&"card_most"), cid)
	elif run.board != null and cid in [&"card_gardener_sides", &"card_collector_gilded", &"card_scavenger_sort"]:
		run.board.changed.connect(_refresh.bind(run, cid), CONNECT_DEFERRED)
	_align_values()


func _refresh(run: RunState, cid: StringName) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_new_values.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_specific(run, cid)
	for child in get_children():
		PickSheet._quiet(child)
	_align_values()


func _align_values() -> void:
	# 以这一张牌最宽的新值对齐所有行的短箭头。
	var widest := 0.0
	for label in _new_values:
		widest = maxf(widest, label.get_combined_minimum_size().x)
	for label in _new_values:
		label.custom_minimum_size.x = widest


func _specific(run: RunState, cid: StringName) -> bool:
	if run == null or _rank > 3 or _rank < 1:
		return false
	var zh := UiText.lang == "zh"
	var balance := run.wallet.balance if run.wallet != null else 0
	match cid:
		&"card_brutus_grit":
			_condition("每失去 1 点体力" if zh else "Per Vitality lost")
			var rate := func(n): return "+%d%%" % preload("res://core/run/brutus_grit_road.gd")._rate(n)
			_stat("生命上限" if zh else "Max Health", rate)
			_stat("耐力回复" if zh else "Stamina regen", rate)
		&"card_scavenger_sort":
			var rows := Bundle.sort_preview(run)
			if rows.is_empty():
				return false
			_condition("每摞可装的零件数量" if zh else "Parts per stack")
			for row in rows:
				var color := UiText.t("gallery.rarity_%d" % row.rarity)
				var fmt := "%d 件" if zh else "%d"
				_row(color + ("零件" if zh else " parts"), fmt % row.before, fmt % row.after)
		&"card_gardener_sides":
			if run.board == null:
				return false
			var fruits := {}
			for item: ItemInstance in run.board.items():
				if not item.is_benched() and GardenerCards.crop_of(item.def) != &"" and FoodModule.is_fruit(item.def):
					fruits[item.def.id] = true
			var count := mini(fruits.size(), GardenerCards.SIDES_MAX)
			_condition(("可直接吃的水果计 %d 种，最多 3 种" if zh else "Edible fruit types: %d (max 3)") % count)
			_stat("首击伤害" if zh else "First hit", func(n): return "+%d%%" % (count * GardenerCards.SIDES_HIT[n]))
			_stat("耐力消耗" if zh else "Stamina cost", func(n): return "−%d%%" % (count * GardenerCards.SIDES_PCT[n]))
			_rule()
			_note(("每场武器首击，每种伤害 +%d%%。\n首次耗耐力时，每种减耗 %d%%。" if zh else "Per type each battle: +%d%% on the first weapon attack, −%d%% cost on the first one that spends stamina.") % [GardenerCards.SIDES_HIT[_rank], GardenerCards.SIDES_PCT[_rank]])
		&"card_collector_gilded":
			var worth := preload("res://core/run/role_rules.gd").rank(run, "worth") > 0
			if worth:
				balance += int(Wealth.CollectorExhibit.appraise(run.board)["value"])
			var basis := ("（含展品估值）" if zh else " incl. exhibits") if worth else ""
			_condition(("开战时按 %d 金币计算%s" if zh else "At battle start: %d coins%s") % [balance, basis])
			_stat("获得护甲" if zh else "Armor gained", func(n): return "+%d" % floori(balance * Wealth.GILDED_PERMILLE * n / 1000.0))
			_note("每层获得金币数 3% 的护甲。\n不消耗金币。" if zh else "Gain 3% of that amount as Armor per stack. No coins spent.")
		&"card_collector_throw":
			_condition("下次开战时，对手受到真实伤害" if zh else "Deal true damage at the start of the next battle.")
			_stat("消费转伤比例" if zh else "Spend ratio", func(n): return "%d%%" % Wealth.TIERS[n - 1])
			_note("按消费时的层数计算。" if zh else "Uses the rank when spending.")
		&"card_merchant_weigh":
			var step := MerchantCommon.weigh_step(run)
			_condition(("开战时，按现有 %d 金币计算" if zh else "At battle start with %d coins") % balance)
			_stat("武器伤害" if zh else "Weapon damage", func(n): return "+%d%%" % (step * n))
			_row("加成上限" if zh else "Cap", "", "+%d%%" % (MerchantCommon.WEIGH_MAX * _rank), true)
			_rule()
			_row(("每 %d 金币" if zh else "Per %d coins") % MerchantCommon.WEIGH_COINS, "", "+%d%%" % _rank, true)
			replaces_now = true
		&"card_gardener_stroll":
			_condition("每吃满指定数量的食物" if zh else "Each time you eat this many foods")
			_stat("所需食物" if zh else "Food needed", func(n): return ("%d 件" if zh else "%d") % GardenerCards.STROLL_NEED[n])
			_note("返还 1 点倒计时。" if zh else "Recover 1 countdown point.")
		&"card_tamer_whistle":
			_condition("所有宠物首次出手" if zh else "First action of every pet")
			_stat("提前时间" if zh else "Time saved", func(n): return ("%.1f 秒" if zh else "%.1f s") % (n * TamerCards.WHISTLE_SEC))
			_note("最早在开战时出手。" if zh else "No earlier than the start of battle.")
			replaces_now = true
		_:
			return false
	return true


## 普通数值沿用牌面分句。档数和层数对得上才比较，不能把每层的数误当累计值。
func _from_face(raw: String, most: int, cid: StringName) -> void:
	# 只对确认逐层相加的基础牌换算总量，保留原本的百分号、正负号和小数。
	if cid in LINEAR:
		var hit := RegEx.create_from_string(r"^(.+?)\s+([+−-]\d+(?:\.\d+)?)(%?)$").search(raw.strip_edges())
		if hit != null:
			var amount := hit.get_string(2).replace("−", "-").to_float()
			var fmt := "%+d" if is_equal_approx(amount, roundf(amount)) else "%+.1f"
			_stat(hit.get_string(1), func(n): return (fmt % (amount * n)) + hit.get_string(3))
			return
	var blocks := CardFace.parse(raw)
	if CardFace.row_count(blocks) == 0:
		return
	for block in blocks:
		if block.kind == "row" and block.base != "" and cid != &"card_scavenger_clean":
			return
		if block.kind not in ["when", "row", "note", "text"]:
			return
		if block.kind == "row" and (block.name == "" or (not block.steps.is_empty() and (most != block.steps.size() or _rank > most))):
			return
	for block in blocks:
		match block.kind:
			"when":
				if cid == &"card_scavenger_clean":
					_condition("拆分时，可能多得 1 件零件" if UiText.lang == "zh" else "Get 1 extra part when dismantling")
				else:
					_condition(block.text)
			"row":
				var suffix := "" if block.unit == "" else " " + str(block.unit)
				if cid == &"card_scavenger_clean":
					block.name = "额外掉落概率" if UiText.lang == "zh" else "Extra part chance"
				if block.steps.is_empty():
					_row(block.name, "", block.value + suffix)
				else:
					var lead := str(block.value).left(1)
					_stat(block.name, func(n):
						var amount := str(block.steps[n-1])
						if n > 1 and lead in ["+", "−", "×"] and amount.left(1).is_valid_int():
							amount = lead + amount
						return amount + suffix)
			_:
				_note(block.text)


func _stat(caption: String, at: Callable) -> void:
	_row(caption, at.call(_rank - 1) if _rank > 1 else "", at.call(_rank))


func _rule() -> void:
	var rule := ColorRect.new()
	rule.color = Color("c4a47b60")
	rule.custom_minimum_size = Vector2(_width, 1.3)     # 界面缩小到 0.8 倍时，1 像素的线会落空
	var slot := CenterContainer.new()
	slot.custom_minimum_size.y = 10
	slot.add_child(rule)
	add_child(slot)


func _condition(text: String) -> void:
	_text(text, 20)
	_rule()


func _note(text: String) -> void:
	_text(text, 18)


func _text(text: String, px: int) -> void:
	var line := UiTheme.rich_block(_width, px, Glossary.mark_rich(text, _terms))
	line.size.x = _width
	UiTheme.rich_ink(line, PAPER_TEXT, 0)
	add_child(line)


func _row(caption: String, old: String, result: String, minor := false) -> void:
	var px := 19 if minor else preload("res://ui/game/journal/slip.gd").FONT_SIZE
	var row := UiTheme.hbox(ARROW_GAP)
	row.size.x = _width
	row.custom_minimum_size.y = UiTheme.sz(28 if minor else 35)
	if minor:
		var indent := Control.new()
		indent.custom_minimum_size.x = 10
		row.add_child(indent)
	var label := UiTheme.make_label(caption, px, PAPER_TEXT if minor else STAT)
	if not minor:
		label.theme_type_variation = UiTheme.LABEL_BOLD
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	if old != "" and _rank > 1:
		row.add_child(UiTheme.make_label(old, px, PAPER_TEXT))
		var arrow := Control.new()
		arrow.custom_minimum_size.x = 5
		arrow.draw.connect(_arrow.bind(arrow))
		row.add_child(arrow)
	var target := UiTheme.make_label(result, px, PAPER_TEXT if minor else RESULT)
	target.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(target)
	if not minor:
		_new_values.append(target)
	label.size.x = _width
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(row)
	if is_inside_tree():
		_give_line(label, row)
	else:
		label.ready.connect(_give_line.bind(label, row), CONNECT_ONE_SHOT | CONNECT_DEFERRED)


## 名字要在数旁边折成三行以上：名字自己占整行，数放到下一行
func _give_line(label: Label, row: HBoxContainer) -> void:
	if label.get_parent() != row:
		return
	var beside := _width
	for part: Control in row.get_children():
		if part != label:
			beside -= part.get_combined_minimum_size().x + ARROW_GAP
	var font := label.get_theme_font(&"font")
	var px := label.get_theme_font_size(&"font_size")
	var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var tall := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, beside, px, -1, breaks).y
	if tall < font.get_height(px) * 2.5:     # 按真折出来的行数算，每行末尾会空一点
		return
	row.remove_child(label)
	label.custom_minimum_size.x = _width
	add_child(label)
	move_child(label, row.get_index())
	row.alignment = BoxContainer.ALIGNMENT_END


static func _arrow(on: Control) -> void:
	var y := on.size.y * 0.5
	on.draw_polyline(PackedVector2Array([Vector2(0, y-5), Vector2(5, y), Vector2(0, y+5)]), Color("a9957e"), 1.0, true)
