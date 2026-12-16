## P07-L2-06 yield practice window. Marked "practice only". Left: the group (one instant, edge cases), the sample (your
## starting stamina in the first group), in the first group the placing order, who gives way to whom and one card that
## works on a broken combo; what your weapons, stamina, foe and the skill god's combo are, and the rule in three lines.
## Right, after [Fight both]: every instant your weapons took a turn, as is and with the yield, side by side (who went in
## the original order, what each paid, who missed for want of stamina, who gave way, each one's next ready time, the
## stamina and the combo after the instant), then the combo's account (damage, the combo at the end, breaks and what they
## cleared, what Steady Hand kept, Zanshin's extra fires, Artless Art's true damage, missed and given-way turns); then by
## time what the yield did or why it did not, whether the fights stayed the same, and what was found.
## Keys: [Fight both], [Start over], [Back]. Nothing is saved. Opened by tools/p07/p07_skill_yield.gd and tests only.
class_name P07SkillYieldWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
## The card a sample is named after
const SAMPLE_CARD := {"a2_steady": "steady", "a2_zanshin": "zanshin"}
## The table's first column (instant or row name), design pixels
const FIRST_COL := 124.0

const TEXT := {
	"title": {"zh": "技巧 · 让手（演练）", "en": "Skill · give way (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与数值只供演练", "en": "Practice only, does not affect a real run · foes and numbers for the practice only"},
	"g_group": {"zh": "演练", "en": "Practice"},
	"grp_a1": {"zh": "同一刻", "en": "One instant"},
	"grp_a2": {"zh": "边界", "en": "Edge cases"},
	"g_scene": {"zh": "样本", "en": "Sample"},
	"s_a1_five": {"zh": "耐力 5", "en": "Stamina 5"},
	"s_a1_seven": {"zh": "耐力 7", "en": "Stamina 7"},
	"s_a1_one": {"zh": "耐力 1", "en": "Stamina 1"},
	"s_a1_three": {"zh": "耐力 3", "en": "Stamina 3"},
	"s_a2_third": {"zh": "第三件同时就绪", "en": "A third one due too"},
	"s_a2_step": {"zh": "晚一步就绪", "en": "Due a step later"},
	"s_a2_second": {"zh": "第二次同时就绪", "en": "Due together again"},
	"s_a2_same": {"zh": "指定同一件", "en": "The same one named twice"},
	"s_a2_swap": {"zh": "指定后换了装备", "en": "Swapped after naming"},
	"s_a2_zero": {"zh": "零消耗", "en": "Costs nothing"},
	"s_a2_steady": {"zh": "带%s", "en": "With %s"},
	"s_a2_zanshin": {"zh": "带%s", "en": "With %s"},
	"s_a2_preview": {"zh": "先演练再照常", "en": "Practice, then as is"},
	"g_order": {"zh": "摆放", "en": "Placing"},
	"k_order": {"zh": "%s先放", "en": "%s first"},
	"g_pair": {"zh": "让手", "en": "Give way"},
	"k_pair": {"zh": "%s让给%s", "en": "%s gives way to %s"},
	"g_card": {"zh": "看断连的牌", "en": "Cards that watch a broken combo"},
	"k_none": {"zh": "无牌", "en": "No card"},
	"f_weapon": {"zh": "%s（第 %s 件）：耐力 %s，每 %s 秒，伤害 %s", "en": "%s (placed %s): stamina %s, every %s s, damage %s"},
	"f_swapped": {"zh": "；指定之后换成了一件同样的", "en": "; swapped for another like it after naming"},
	"f_stamina": {"zh": "你的耐力 %s，开战是满的，每秒回 %s", "en": "Your stamina %s, full at the start, %s back a second"},
	"f_foe": {"zh": "对手：生命 %s，不出手", "en": "Foe: Health %s, does not strike"},
	"f_skill": {"zh": "技巧：武器每出手一次叠 1 层%s；耐力不够没出手就清零", "en": "Skill: each time a weapon strikes, 1 %s; a weapon missing its turn for want of stamina clears it"},
	"f_ready": {"zh": "%s：开战 %s 层%s", "en": "%s: %s %s at the start"},
	"f_steady": {"zh": "%s：清零时留下 %s 层", "en": "%s: a break leaves %s stacks"},
	"f_zanshin": {"zh": "%s：清零时 %s 件武器额外出手一次", "en": "%s: a break makes %s weapon strike once more"},
	"f_clumsy": {"zh": "%s：清零时按层数的 %s%% 打真实伤害", "en": "%s: a break deals %s%% of the stacks as true damage"},
	"f_no_cards": {"zh": "恩赐：没有", "en": "Boons: none"},
	"f_length": {"zh": "这一战打 %s 秒", "en": "This fight runs %s s"},
	"f_borrowed": {"zh": "借样：武器的耐力消耗、冷却与伤害（不暴击）、你的耐力与回复、对手是借来的，只供对照；出手先后、%s与恩赐是真的", "en": "Borrowed: the weapons' stamina costs, cooldowns and damage (no crits), your stamina and its recovery, and the foe are for the comparison only; the order of turns, the %s and the boons are real"},
	"r_1": {"zh": "开战前指定让手的和接手的两件武器。两件同时就绪、原顺序让手的先动、各自都付得起但合计付不起、没有第三件同时就绪时：让手的这一次不出手，接手的照常出手。每战最多一次。", "en": "Before the fight, name the weapon that gives way and the one that takes the turn. When both are due together, the one giving way would go first, each could pay alone but not both, and nothing else is due: the one giving way lets this turn go and the other strikes as usual. Once a fight."},
	"r_2": {"zh": "让手的照常进入冷却：不付耐力、不叠%s，也不算耐力不够没出手。接手的照常付耐力、攻击、叠%s。不会补打。", "en": "The one giving way starts its cooldown as usual: it pays nothing, adds no %s and is no miss for want of stamina. The other pays, strikes and adds %s as usual. Nothing is struck for free."},
	"r_3": {"zh": "额外、调用或连带的出手不算机会；没有同时就绪就不让，不改速度、不对齐时间。", "en": "Extra, called or chained strikes make no chance; if they are not due together nothing happens: no speed is changed and no times are lined up."},
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好样本和谁让给谁，点“打一场对照”：同一个对手，照常和让手各打一场。", "en": "Not fought yet: pick the sample and who gives way, then press Fight both: the same foe, once as is and once giving way."},
	"h_time": {"zh": "时刻", "en": "Instant"},
	"h_base": {"zh": "照常", "en": "As is"},
	"h_yield": {"zh": "让手", "en": "Giving way"},
	"c_time": {"zh": "%s 秒", "en": "%s s"},
	"t_fired": {"zh": "%s出手，付 %s，%s %s，下次 %s 秒", "en": "%s strikes, pays %s, %s %s, next at %s s"},
	"t_free": {"zh": "%s额外出手，不付耐力，%s %s", "en": "%s strikes again, pays nothing, %s %s"},
	"t_skipped": {"zh": "%s耐力不够，错过出手，%s %s，下次 %s 秒", "en": "%s lacks stamina, misses its turn, %s %s, next at %s s"},
	"t_yield": {"zh": "%s让出这一次，不付耐力，%s %s，下次 %s 秒", "en": "%s lets this turn go, pays nothing, %s %s, next at %s s"},
	"t_state": {"zh": "→ 耐力 %s · %s %s", "en": "→ stamina %s · %s %s"},
	"t_break": {"zh": "（断连，清掉 %s 层）", "en": " (broken, %s cleared)"},
	"c_none": {"zh": "—", "en": "—"},
	"row_dealt": {"zh": "造成伤害", "en": "Damage dealt"},
	"row_combo": {"zh": "%s（打完）", "en": "%s at the end"},
	"row_breaks": {"zh": "断连", "en": "Breaks"},
	"c_breaks": {"zh": "%s 次，清掉 %s 层", "en": "%s, %s cleared"},
	"c_no_break": {"zh": "没有", "en": "none"},
	"row_kept": {"zh": "%s留下", "en": "%s kept"},
	"c_layers": {"zh": "%s 层", "en": "%s"},
	"row_free": {"zh": "%s额外出手", "en": "%s extra strikes"},
	"c_times": {"zh": "%s 次", "en": "%s"},
	"row_pure": {"zh": "%s真实伤害", "en": "%s true damage"},
	"row_stamina": {"zh": "耐力（打完）", "en": "Stamina at the end"},
	"row_missed": {"zh": "耐力不够错过", "en": "Turns missed for stamina"},
	"row_yielded": {"zh": "让出", "en": "Turns let go"},
	"g_time": {"zh": "让手这一场，按时间：", "en": "The giving-way fight, by time:"},
	"l_closed": {"zh": "这一战不让：%s", "en": "Not this fight: %s"},
	"l_yield": {"zh": "%s 秒 · 这一次，%s让给了%s：耐力 %s，%s要 %s、%s要 %s，合计不够；%s下次 %s 秒", "en": "%s s · This time %s gave way to %s: stamina %s, %s needs %s and %s needs %s, not enough for both; %s next at %s s"},
	"l_found": {"zh": "%s 秒 · %s付 %s，剩 %s，%s接上", "en": "%s s · %s pays %s, %s left, the %s goes on"},
	"l_missed": {"zh": "%s 秒 · %s还是没能出手", "en": "%s s · %s still did not strike"},
	"l_pass": {"zh": "%s 秒 · 两件同时就绪，不让：%s", "en": "%s s · both due together, no giving way: %s"},
	"l_not_together": {"zh": "两件武器还没有同时就绪。", "en": "The two weapons were never due together."},
	"w_not_together": {"zh": "两件武器还没有同时就绪", "en": "the two weapons were never due together"},
	"w_third": {"zh": "还有第三件同时就绪", "en": "a third one is due too"},
	"w_zero_cost": {"zh": "有一件不耗耐力", "en": "one of them costs no stamina"},
	"w_short_yielder": {"zh": "耐力 %s，%s自己都付不起", "en": "stamina %s, %s cannot pay even alone"},
	"w_short_receiver": {"zh": "耐力 %s，%s自己付不起", "en": "stamina %s, %s cannot pay alone"},
	"w_both_afford": {"zh": "耐力 %s，两件都付得起", "en": "stamina %s pays for both"},
	"w_used": {"zh": "这一战已经让过", "en": "already given way this fight"},
	"w_order": {"zh": "%s排在%s前面，先动的不是让手的那件", "en": "%s comes before %s; the one to go first is not the one giving way"},
	"w_same_item": {"zh": "让手的和接手的是同一件", "en": "the same weapon is named twice"},
	"w_missing": {"zh": "指定的武器不在这一战里", "en": "a named weapon is not in this fight"},
	"w_not_weapon": {"zh": "有一件不是武器", "en": "one of them is not a weapon"},
	"w_not_cooldown": {"zh": "有一件不是按冷却自己出手的", "en": "one of them does not strike on its own cooldown"},
	"w_not_auto": {"zh": "有一件只在被调用时出手", "en": "one of them strikes only when called"},
	"w_not_plain": {"zh": "有一件除了耐力还有别的消耗", "en": "one of them costs more than stamina"},
	"w_no_skill": {"zh": "没有技巧之神的%s", "en": "no skill god's %s"},
	"chk_same": {"zh": "两场一模一样：这一战没有让手", "en": "Both fights are the same: no giving way this fight"},
	"chk_split": {"zh": "两场在 %s 秒前一模一样；之后的差别来自让手", "en": "Both fights were the same until %s s; what differs after comes from giving way"},
	"chk_preview": {"zh": "先演练过一次让手，再打的照常这一场与单独打的一模一样：原顺序与次数没有被改", "en": "After the giving way was practised once, the as-is fight is the same as fought alone: the order and the counts are untouched"},
	"chk_preview_bad": {"zh": "先演练过一次让手，照常这一场变了", "en": "After the giving way was practised once, the as-is fight changed"},
	"v_found": {"zh": "本次演练满足发现条件：%s 秒，%s让给了%s，%s付 %s 耐力并出手", "en": "This practice meets the discovery condition: at %s s %s gave way to %s, and %s paid %s stamina and struck"},
	"v_not": {"zh": "不满足发现条件：%s", "en": "The discovery condition is not met: %s"},
	"v_missed": {"zh": "让了，但%s没能出手", "en": "given way, but %s did not strike"},
}

## The group, sample, placing order, who gives way and the card
var group := P07SkillYieldPractice.GROUP_A1
var scene := "a1_five"
var order := P07SkillYieldPractice.ORDER_KNIFE
var yielder := "knife"
var card := P07SkillYieldPractice.CARD_NONE
## The last [method P07SkillYieldPractice.play] ({} = not fought); with "preview_same" for the preview sample
var result: Dictionary = {}
var group_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var order_keys: Dictionary = {}
var pair_keys: Dictionary = {}
var card_keys: Dictionary = {}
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
static func open(host: Node, at: String = "a1_five") -> P07SkillYieldWindow:
	if host == null:
		return null
	var w := P07SkillYieldWindow.new()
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
## The group: its first sample
func pick_group(g: String) -> void:
	if _closed or not (g in P07SkillYieldPractice.GROUPS):
		return
	pick_scene(P07SkillYieldPractice.scenes_of(g)[0])
	_anchor = group_keys.get(g, null)


## The sample: the knife placed first and giving way to the sword, no card, nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if P07SkillYieldPractice.SCENES.has(at) else "a1_five"
	group = P07SkillYieldPractice.group_of(scene)
	order = P07SkillYieldPractice.ORDER_KNIFE
	yielder = "knife"
	card = P07SkillYieldPractice.CARD_NONE
	result = {}
	_refresh()
	_keep_left = 0
	_anchor = scene_keys.get(scene, null)


## The placing order (first group only)
func pick_order(o: String) -> void:
	if _closed or group != P07SkillYieldPractice.GROUP_A1 or not P07SkillYieldPractice.ORDERS.has(o):
		return
	order = o
	result = {}
	_refresh()
	_anchor = order_keys.get(o, null)


## Who gives way (first group only): the knife or the sword; the other takes the turn
func pick_pair(y: String) -> void:
	if _closed or group != P07SkillYieldPractice.GROUP_A1 or not (y in ["knife", "sword"]):
		return
	yielder = y
	result = {}
	_refresh()
	_anchor = pair_keys.get(y, null)


## The card (first group only)
func pick_card(c: String) -> void:
	if _closed or group != P07SkillYieldPractice.GROUP_A1 or not (c in P07SkillYieldPractice.CARD_CHOICES):
		return
	card = c
	result = {}
	_refresh()
	_anchor = card_keys.get(c, null)


## The overrides of the picked order, pair and card ({} in the edge cases)
func tune() -> Dictionary:
	return P07SkillYieldPractice.tune_of(scene, order, yielder, card)


## [Fight both]: as is and giving way, the same foe (practice copies)
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07SkillYieldPractice.play(scene, P07SkillYieldPractice.SEED, tune())
	if bool(row().get("preview", false)):
		result["preview_same"] = P07SkillYieldPractice.preview_same(scene, P07SkillYieldPractice.SEED, tune())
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
## A number to the hundredth at most (regeneration between two close instants can leave 0.05)
static func num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else String.num(v, 2)


## Seconds with as many places as the instant needs (one scheduler step shows as 1.0001)
static func secs(fp: int) -> String:
	if fp % 1000 == 0:
		return "%.1f" % StatMath.to_float(fp)
	return String.num(StatMath.to_float(fp), 4)


## A next ready time: to the hundredth (the instants themselves are said exactly by [method secs])
static func soon(fp: int) -> String:
	if fp % 1000 == 0:
		return "%.1f" % StatMath.to_float(fp)
	return String.num(StatMath.to_float(fp), 2)


static func _f(v: float) -> String:
	return num(StatMath.from_float(v))


static func card_label(short: String) -> String:
	return "【%s】" % P07SkillYieldPractice.card_name(short)


## The combo's shown name, in brackets
static func combo() -> String:
	var def := SkillMomentum.buff_def()
	return "【%s】" % (Names.of(def) if def != null else String(SkillMomentum.BUFF_ID))


static func weapon(short: String) -> String:
	return P07SkillYieldPractice.weapon_name(short)


static func sample_name(s: String) -> String:
	var t := tx("s_" + s)
	return t % card_label(String(SAMPLE_CARD[s])) if SAMPLE_CARD.has(s) else t


## This sample's row with the picked order, pair and card on top
func row() -> Dictionary:
	return P07SkillYieldPractice.tuned(scene, tune())


## Short name of the weapon with [param uid] in run [param out] ("" = none)
static func short_of(out: Dictionary, uid: int) -> String:
	for k in out.get("uids", {}):
		if int(out["uids"][k]) == uid:
			return "sword" if String(k) == "spare" else String(k)
	return ""


static func name_of(out: Dictionary, uid: int) -> String:
	var s := short_of(out, uid)
	return weapon(s) if s != "" else str(uid)


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var r := row()
	var costs: Dictionary = r.get("cost", {})
	var cds: Dictionary = r.get("cd", {})
	var i := 0
	for short in r.get("order", P07SkillYieldPractice.ORDERS[P07SkillYieldPractice.ORDER_KNIFE]):
		var s := String(short)
		i += 1
		var def := P07SkillYieldPractice.items().get_def(StringName(P07SkillYieldPractice.WEAPONS[s]["id"]))
		var dmg := float(def.combat.base_stats.get("damage", 0.0))
		var line := tx("f_weapon") % [weapon(s), str(i), _f(float(costs.get(s, P07SkillYieldPractice.WEAPONS[s]["cost"]))),
			String.num(float(cds.get(s, P07SkillYieldPractice.COOLDOWN)), 4), _f(dmg)]
		if bool(r.get("replaced", false)) and s == String(r.get("receiver", "sword")):
			line += tx("f_swapped")
		out.append(line)
	out.append(tx("f_stamina") % [_f(float(r.get("stamina", 5.0))), _f(float(r.get("regen", 0.0)))])
	out.append(tx("f_foe") % _f(P07SkillYieldPractice.FOE_HP))
	out.append(tx("f_skill") % combo())
	var fx := P07SkillYieldPractice.skill_effect(r.get("cards", {}))
	var any := false
	if fx != null:
		if fx.opening > 0:
			any = true
			out.append(tx("f_ready") % ([card_label("ready"), str(fx.opening), combo()] if UiText.lang == "zh" else [card_label("ready"), str(fx.opening), combo()]))
		if fx.keep_on_reset > 0:
			any = true
			out.append(tx("f_steady") % [card_label("steady"), str(fx.keep_on_reset)])
		if fx.zanshin > 0:
			any = true
			out.append(tx("f_zanshin") % [card_label("zanshin"), str(fx.zanshin)])
		if fx.clumsy_pct > 0.0:
			any = true
			out.append(tx("f_clumsy") % [card_label("clumsy"), _f(fx.clumsy_pct)])
	if not any:
		out.append(tx("f_no_cards"))
	out.append(tx("f_length") % _f(float(r.get("seconds", P07SkillYieldPractice.SECONDS))))
	return out


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


func _text_of(box: Node) -> String:
	var parts: PackedStringArray = []
	for c in box.get_children():
		if c is Label:
			parts.append((c as Label).text)
		elif c is Button:
			parts.append((c as Button).text)
		elif c is Container:
			parts.append(_text_of(c))
	return "\n".join(parts)


## One turn said: who, what, what it paid, the combo once it settled, its next ready time
static func turn_text(out: Dictionary, turn: Array) -> String:
	var who := name_of(out, int(turn[0]))
	var stacks := str(int(turn[5]))
	match String(turn[1]):
		"fired":
			if String(turn[2]) == "free":
				return tx("t_free") % [who, combo(), stacks]
			return tx("t_fired") % [who, num(int(turn[3])), combo(), stacks, soon(int(turn[4]))]
		"skipped":
			return tx("t_skipped") % [who, combo(), stacks, soon(int(turn[4]))]
		"yield":
			return tx("t_yield") % [who, combo(), stacks, soon(int(turn[4]))]
	return who


## The instant [param t] of run [param out]: every turn in order, then the stamina and the combo after the instant
static func instant_text(out: Dictionary, t: int) -> String:
	var turns := P07SkillYieldPractice.turns_full(out, t)
	if turns.is_empty():
		return tx("c_none")
	var lines: PackedStringArray = []
	for x in turns:
		lines.append(turn_text(out, x as Array))
	var state := tx("t_state") % [num(P07SkillYieldPractice.stamina_at(out, t)), combo(), str(P07SkillYieldPractice.combo_at(out, t))]
	var cleared := 0
	for c in out.get("combo", []):
		if int(c[0]) == t and int(c[1]) < 0:
			cleared -= int(c[1])
	if cleared > 0:
		state += tx("t_break") % str(cleared)
	lines.append(state)
	return "\n".join(lines)


## The comparison rows: [[instant or row name, as is, giving way]]
func table_rows() -> Array:
	var rows: Array = []
	if result.is_empty():
		return rows
	var b: Dictionary = result["base"]
	var y: Dictionary = result["yield"]
	for t in P07SkillYieldPractice.instants([b, y]):
		rows.append([tx("c_time") % secs(t), instant_text(b, t), instant_text(y, t)])
	var ba := P07SkillYieldPractice.combo_account(b)
	var ya := P07SkillYieldPractice.combo_account(y)
	rows.append([tx("row_dealt"), num(int(b["dealt_total"])), num(int(y["dealt_total"]))])
	rows.append([tx("row_combo") % combo(), str(int(ba["end"])), str(int(ya["end"]))])
	rows.append([tx("row_breaks"), _breaks(ba), _breaks(ya)])
	var fx := P07SkillYieldPractice.skill_effect(row().get("cards", {}))
	if fx != null and fx.keep_on_reset > 0:
		rows.append([tx("row_kept") % card_label("steady"), tx("c_layers") % str(int(ba["kept"])), tx("c_layers") % str(int(ya["kept"]))])
	if fx != null and fx.zanshin > 0:
		rows.append([tx("row_free") % card_label("zanshin"), tx("c_times") % str(int(ba["free"])), tx("c_times") % str(int(ya["free"]))])
	if fx != null and fx.clumsy_pct > 0.0:
		rows.append([tx("row_pure") % card_label("clumsy"), num(int(ba["pure"])), num(int(ya["pure"]))])
	rows.append([tx("row_stamina"), num(P07SkillYieldPractice.stamina_at(b, int(b["end"]))), num(P07SkillYieldPractice.stamina_at(y, int(y["end"])))])
	rows.append([tx("row_missed"), tx("c_times") % str(int(ba["missed"])), tx("c_times") % str(int(ya["missed"]))])
	rows.append([tx("row_yielded"), tx("c_times") % str(int(ba["yielded"])), tx("c_times") % str(int(ya["yielded"]))])
	return rows


static func _breaks(acc: Dictionary) -> String:
	if int(acc["breaks"]) == 0:
		return tx("c_no_break")
	return tx("c_breaks") % [str(int(acc["breaks"])), str(int(acc["lost"]))]


## A reason said in words (a [P07SkillYield] reason key); [param l] is the line it came with
func why_text(why: String, l: Dictionary = {}) -> String:
	var y: Dictionary = result.get("yield", {})
	var ys := name_of(y, int(y.get("yielder", 0)))
	var rs := name_of(y, int(y.get("receiver", 0)))
	match why:
		"short_yielder":
			return tx("w_short_yielder") % [num(int(l.get("have", 0))), ys]
		"short_receiver":
			return tx("w_short_receiver") % [num(int(l.get("have", 0))), rs]
		"both_afford":
			return tx("w_both_afford") % num(int(l.get("have", 0)))
		"order":
			return tx("w_order") % [rs, ys]
		"no_skill":
			return tx("w_no_skill") % combo()
		"not_together":
			return tx("w_not_together")
	return tx("w_" + why) if TEXT.has("w_" + why) else why


## The giving-way fight's own lines, by time
func time_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var y: Dictionary = result["yield"]
	for raw in y["lines"]:
		var l := raw as Dictionary
		var t := secs(int(l.get("t", 0)))
		match String(l.get("act", "")):
			P07SkillYield.A_CLOSED:
				out.append(tx("l_closed") % why_text(String(l["why"]), l))
			P07SkillYield.A_PASS:
				out.append(tx("l_pass") % [t, why_text(String(l["why"]), l)])
			P07SkillYield.A_YIELD:
				var ys := name_of(y, int(l["yielder"]))
				var rs := name_of(y, int(l["receiver"]))
				out.append(tx("l_yield") % [t, ys, rs, num(int(l["have"])), ys, num(int(l["ny"])), rs, num(int(l["nr"])), ys, soon(int(l["next"]))])
			P07SkillYield.A_FOUND:
				out.append(tx("l_found") % [t, name_of(y, int(l["receiver"])), num(int(l["paid"])), num(int(l["left"])), combo()])
			P07SkillYield.A_MISSED:
				out.append(tx("l_missed") % [t, name_of(y, int(l["receiver"]))])
			P07SkillYield.A_END:
				if String(l.get("why", "")) == String(P07SkillYield.R_NOT_TOGETHER):
					out.append(tx("l_not_together"))
	return out


## The time of the first line where the two fights part (-1 = never)
func parted_at() -> int:
	var bs := String(result["base"]["sig"]).split("\n")
	var ys := String(result["yield"]["sig"]).split("\n")
	for i in maxi(bs.size(), ys.size()):
		if i >= bs.size() or i >= ys.size() or bs[i] != ys[i]:
			var line := ys[i] if i < ys.size() else bs[i]
			return int(line.get_slice("|", 0))
	return -1


func check_line() -> String:
	var at := parted_at()
	if at < 0:
		return tx("chk_same")
	return tx("chk_split") % secs(at)


## The preview sample's own check ("" for the others)
func preview_line() -> String:
	if not result.has("preview_same"):
		return ""
	return tx("chk_preview" if bool(result["preview_same"]) else "chk_preview_bad")


func verdict_line() -> String:
	if result.is_empty():
		return ""
	var y: Dictionary = result["yield"]
	var acc: Dictionary = y["account"]
	if bool(acc["found"]):
		var yl := P07SkillYield.line_of(y["lines"], P07SkillYield.A_YIELD)
		var ys := name_of(y, int(yl["yielder"]))
		var rs := name_of(y, int(yl["receiver"]))
		return tx("v_found") % [secs(int(yl["t"])), ys, rs, rs, num(int(acc["paid"]))]
	if bool(acc["missed"]):
		return tx("v_not") % (tx("v_missed") % name_of(y, int(y["receiver"])))
	var why := String(acc["closed"]) if String(acc["closed"]) != "" else String(acc["end_why"])
	var last: Dictionary = {}
	for l in y["lines"]:
		if String((l as Dictionary).get("act", "")) == P07SkillYield.A_PASS:
			last = l
	return tx("v_not") % why_text(why, last)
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


## QA-Skill-Yield (as QA-Faithless-Scout, QA-Brute-Delay and QA-Nature-Graft): this window's chips only, not the stone
## theme. A chosen chip reads in light ink on its dark stone; every chip takes keyboard focus and shows a gold ring then
func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb) as StoneChip
	b.set_pressed_no_signal(on)
	b.set_state_ink("on", INK)
	b.focus_ring(GOLD)
	flow.add_child(b)
	return b


## The chips the list shows now: "g<group>", "s<sample>", "o<order>", "p<yielder>", "c<card>"
func chips() -> Dictionary:
	var out := {}
	for pair in [["g", group_keys], ["s", scene_keys], ["o", order_keys], ["p", pair_keys], ["c", card_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b) and b is StoneChip:
				out[String(pair[0]) + String(k)] = b
	return out


func _refresh_list() -> void:
	_clear(_list)
	group_keys.clear()
	scene_keys.clear()
	order_keys.clear()
	pair_keys.clear()
	card_keys.clear()
	_line_in(_list, tx("g_group"), 17, GOLD)
	var groups := _flow(_list, "Groups")
	for g in P07SkillYieldPractice.GROUPS:
		var at := g
		group_keys[g] = _chip(groups, tx("grp_" + g), g == group, func(): pick_group(at))
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07SkillYieldPractice.scenes_of(group):
		var at := s
		scene_keys[s] = _chip(samples, sample_name(s), s == scene, func(): pick_scene(at))
	if group == P07SkillYieldPractice.GROUP_A1:
		_line_in(_list, tx("g_order"), 17, GOLD)
		var ok := _flow(_list, "Order")
		for o in [P07SkillYieldPractice.ORDER_KNIFE, P07SkillYieldPractice.ORDER_SWORD]:
			var at: String = o
			var first := String((P07SkillYieldPractice.ORDERS[o] as Array)[0])
			order_keys[o] = _chip(ok, tx("k_order") % weapon(first), o == order, func(): pick_order(at))
		_line_in(_list, tx("g_pair"), 17, GOLD)
		var pk := _flow(_list, "Pair")
		for y in ["knife", "sword"]:
			var at: String = y
			var other := "sword" if y == "knife" else "knife"
			pair_keys[y] = _chip(pk, tx("k_pair") % [weapon(y), weapon(other)], y == yielder, func(): pick_pair(at))
		_line_in(_list, tx("g_card"), 17, GOLD)
		var ck := _flow(_list, "Cards")
		for c in P07SkillYieldPractice.CARD_CHOICES:
			var at: String = c
			card_keys[c] = _chip(ck, tx("k_none") if c == P07SkillYieldPractice.CARD_NONE else card_label(c), c == card, func(): pick_card(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("f_borrowed") % combo(), 14, DIM)
	_line_in(_list, tx("r_1"), 14, DIM)
	_line_in(_list, tx("r_2") % [combo(), combo()], 14, DIM)
	_line_in(_list, tx("r_3"), 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	_grid = UiTheme.grid(3, 8)
	_grid.name = "Table"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_grid)
	for cell in [[tx("h_time"), DIM, false], [tx("h_base"), GOLD, true], [tx("h_yield"), GOLD, true]]:
		_cell(String(cell[0]), cell[1] as Color, 15, bool(cell[2]))
	for r in table_rows():
		var differ := String(r[1]) != String(r[2])
		_cell(String(r[0]), DIM, 15, false)
		_cell(String(r[1]), INK, 15)
		_cell(String(r[2]), GOLD if differ else INK, 15)
	_line_in(_right, tx("g_time"), 16, GOLD)
	for line in time_lines():
		_line_in(_right, line, 15, INK)
	_line_in(_right, check_line(), 14, DIM)
	var pv := preview_line()
	if pv != "":
		_line_in(_right, pv, 14, DIM)
	_line_in(_right, verdict_line(), 16, GOLD)


## A table cell; the first column ([param wide] false) keeps a set width, the two fights share the rest
func _cell(text: String, ink: Color, px: int, wide: bool = true) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_FILL
	label.custom_minimum_size.x = 1.0 if wide else FIRST_COL
	UiTheme.label(label, px, ink)
	label.text = text
	_grid.add_child(label)
	return label


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	_anchor = null
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
	_refresh_list()
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()     # the list is built again: the focus stays on the same chip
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
