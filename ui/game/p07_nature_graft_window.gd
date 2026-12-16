## P07-L2-05 graft practice window. Marked "practice only". Left: the group (one heal, edge cases), the sample, in the
## one-heal group how you are healed (a potion / regeneration) and the situation (no card, Sheltering Bark, Reaping),
## what you, your weapon, the heal and the foe have, the nature god's own numbers and cards, this fight's choice (keep the
## renewal, or give half to the foe) and the rule in three lines. Right, after [Fight both]: every heal of the same fight
## as is and grafted, side by side (Health really restored, renewal gained, renewal turned to wither), the renewal and the
## foe's wither in all (wither it had anyway and wither given apart), the guard and the harvest when the cards are there,
## the Health you lost and how it ended; then by time what was grafted, landed, skipped and why, the next guard, whether
## the heals and the rest of the fight stayed the same, and what was found. Keys: [Fight both], [Start over], [Back].
## Nothing is saved. Opened by tools/p07/p07_nature_graft.gd and tests only.
class_name P07NatureGraftWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const KEEP := "keep"
const GRAFT := "graft"
## The card (or status) a sample is named after
const SAMPLE_CARD := {"a2_cycle": "cycle", "a2_no_guard": "guard", "a2_end": "guard"}
const SAMPLE_STATUS := {"a2_immune": NatureCycle.WITHER}

const TEXT := {
	"title": {"zh": "自然 · 接枝（演练）", "en": "Nature · graft (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与数值只供演练", "en": "Practice only, does not affect a real run · foes and numbers for the practice only"},
	"g_group": {"zh": "演练", "en": "Practice"},
	"grp_a1": {"zh": "同一笔治疗", "en": "One heal"},
	"grp_a2": {"zh": "边界", "en": "Edge cases"},
	"g_scene": {"zh": "样本", "en": "Sample"},
	"s_a1_ten": {"zh": "实回 10", "en": "Heals 10"},
	"s_a1_one": {"zh": "只缺 1", "en": "Missing only 1"},
	"s_a1_full": {"zh": "生命已满", "en": "Health full"},
	"s_a1_five": {"zh": "实回 5", "en": "Heals 5"},
	"s_a1_later": {"zh": "先 1 层后 10 层", "en": "1 stack, then 10"},
	"s_a2_twice": {"zh": "两次都够两层", "en": "Two heals of two or more"},
	"s_a2_cycle": {"zh": "带%s", "en": "With %s"},
	"s_a2_no_guard": {"zh": "没有%s", "en": "No %s"},
	"s_a2_no_target": {"zh": "回血时对手已倒下", "en": "Foe down as you heal"},
	"s_a2_end": {"zh": "%s前打完", "en": "Over before %s"},
	"s_a2_immune": {"zh": "对手不吃%s", "en": "Foe immune to %s"},
	"g_source": {"zh": "治疗", "en": "Healing"},
	"k_potion": {"zh": "药物", "en": "Potion"},
	"k_regen": {"zh": "持续回复", "en": "Regeneration"},
	"g_situation": {"zh": "局面", "en": "Situation"},
	"k_none": {"zh": "无牌", "en": "No card"},
	"k_guard": {"zh": "更需要%s", "en": "%s matters"},
	"k_harvest": {"zh": "更适合%s", "en": "%s can finish"},
	"f_weapon": {"zh": "你的%s：伤害 %s，每 %s 秒", "en": "Your %s: damage %s, every %s s"},
	"f_drain": {"zh": "；按实打伤害的 %s%% 回血", "en": "; heals you %s%% of what it really takes"},
	"f_me": {"zh": "你的生命 %s", "en": "Your Health %s"},
	"f_foe": {"zh": "对手：生命 %s；%s", "en": "Foe: Health %s; %s"},
	"f_blow": {"zh": "第 %s 秒打你 %s", "en": "hits you for %s at %s s"},
	"f_still": {"zh": "不出手", "en": "does not strike"},
	"f_immune": {"zh": "；不吃%s", "en": "; immune to %s"},
	"f_potion": {"zh": "%s：第 %s 秒治疗 %s", "en": "%s: heals %s at %s s"},
	"f_regen": {"zh": "持续回复：第 %s 秒起每秒回 %s，%s 秒", "en": "Regeneration: %s a second from %s s for %s s"},
	"f_no_heal": {"zh": "没有治疗", "en": "No healing"},
	"f_nature": {"zh": "自然：你每实际回 1 点生命得 1 层%s，对手每失 1 点生命得 1 层%s", "en": "Nature: 1 %s for each Health you really restore, 1 %s on the foe for each Health it loses"},
	"f_guard": {"zh": "%s：每 %s 秒把%s换成护甲，每层 %s", "en": "%s: every %s s your %s turns into armour, %s a stack"},
	"f_reap": {"zh": "%s：第 %s 秒按%s的 %s%% 收割，对手生命不高于收割量就倒下", "en": "%s: at %s s, %s%% of the %s is reaped; a foe at or below it goes down"},
	"f_cycle": {"zh": "%s：每 %s 层%s给对手 %s 层%s，反过来也一样", "en": "%s: every %s %s gives the foe %s %s, and back"},
	"f_no_cards": {"zh": "恩赐：没有", "en": "Boons: none"},
	"f_length": {"zh": "这一战打 %s 秒", "en": "This fight runs %s s"},
	"f_borrowed": {"zh": "借样：武器的伤害与冷却、对手的出手、治疗的时刻与数量、生命是借来的，只供对照；新生、枯萎与恩赐是真的", "en": "Borrowed: the weapon's damage and cooldown, the foe's blows, when and how much you are healed, and Health are for the comparison only; the renewal, the wither and the boons are real"},
	"g_choice": {"zh": "这一战", "en": "This fight"},
	"k_keep": {"zh": "保留新生", "en": "Keep the renewal"},
	"k_graft": {"zh": "转一半给对手", "en": "Give half to the foe"},
	"r_1": {"zh": "每战第一笔实际产生至少 %s 层%s的治疗：其中一半（向下取整）转为对手的%s，其余留给自己。治疗量不变。", "en": "Each fight, the first heal that really gives at least %s %s: half of it (rounded down) becomes %s on the foe, the rest stays with you. The heal is unchanged."},
	"r_2": {"zh": "只算实际回的生命：溢出满血的、生命上限变化、%s换来的和身上已有的都不算；只得 1 层的那笔不转，机会留给下一笔。", "en": "Only Health really restored counts: not what goes over full, a raised maximum, what %s gives or what you already have. A heal of one stack is not given; the chance stays for the next."},
	"r_3": {"zh": "转去的%s不经%s换回，不再转，也不治疗；对手不在场就不转，留下的照常。", "en": "The %s given does not come back through %s, is not given again and heals nothing; with no foe there, nothing is given and all stays."},
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好样本和这一战的做法，点“打一场对照”：同一个对手，保留和转出各打一场。", "en": "Not fought yet: pick the sample and this fight's choice, then press Fight both: the same foe, once kept and once given."},
	"h_time": {"zh": "治疗", "en": "Heal"},
	"h_heal": {"zh": "实回", "en": "Restored"},
	"h_keep": {"zh": "保留", "en": "Kept"},
	"h_graft": {"zh": "转出", "en": "Given"},
	"h_mine": {"zh": "%s（你的选择）", "en": "%s (your choice)"},
	"c_heal": {"zh": "%s 秒 · 治疗", "en": "%s s · heal"},
	"c_regen": {"zh": "%s 秒 · 回复", "en": "%s s · regen"},
	"c_renewal": {"zh": "%s +%s", "en": "%s +%s"},
	"c_moved": {"zh": "\n转为%s %s", "en": "\n%s %s to %s"},
	"c_none": {"zh": "—", "en": "—"},
	"row_renewal": {"zh": "%s共得", "en": "%s in all"},
	"row_wither": {"zh": "对手%s", "en": "Foe's %s"},
	"c_wither_moved": {"zh": "%s · 转来 %s", "en": "%s · %s given"},
	"row_guard": {"zh": "%s", "en": "%s"},
	"c_guard": {"zh": "%s 秒用 %s 层换 %s 护甲", "en": "%s s: %s stacks into %s armour"},
	"c_guard_none": {"zh": "没来得及", "en": "never came"},
	"c_guard_empty": {"zh": "%s 秒没有可换的", "en": "%s s: nothing to turn"},
	"row_harvest": {"zh": "%s量", "en": "%s"},
	"c_harvest": {"zh": "%s 秒 %s", "en": "%s at %s s"},
	"row_lost": {"zh": "你失去的生命", "en": "Health you lost"},
	"row_end": {"zh": "结局", "en": "Outcome"},
	"c_foe_down": {"zh": "对手 %s 秒倒下", "en": "foe down at %s s"},
	"c_me_down": {"zh": "你 %s 秒倒下", "en": "you down at %s s"},
	"c_full": {"zh": "打满 %s 秒", "en": "full %s s"},
	"g_time": {"zh": "转出这一场，按时间：", "en": "The given fight, by time:"},
	"l_graft": {"zh": "%s 秒 · 实回 %s，%s 层%s转为%s，留下 %s 层", "en": "%s s · %s restored, %s %s become %s, %s stay"},
	"l_landed": {"zh": "%s 秒 · 对手身上实际落下 %s 层%s", "en": "%s s · %s %s really land on the foe"},
	"l_not_taken": {"zh": "%s 秒 · 对手不吃%s，%s 层没有落下", "en": "%s s · the foe takes no %s; the %s do not land"},
	"l_one": {"zh": "%s 秒 · 实回 %s，只得 %s 层%s，不转，机会留给下一笔", "en": "%s s · %s restored, only %s %s: not given, the chance stays for the next"},
	"l_no_target": {"zh": "%s 秒 · 实回 %s，对手已不在场：%s 层%s照常留下", "en": "%s s · %s restored, the foe is gone: the %s %s all stay"},
	"l_immune": {"zh": "%s 秒 · 实回 %s，对手不吃%s：%s 层%s照常留下", "en": "%s s · %s restored, the foe is immune to %s: the %s %s all stay"},
	"l_guard": {"zh": "%s 秒 · %s用 %s 层%s换 %s 护甲", "en": "%s s · %s turns %s %s into %s armour"},
	"l_reap": {"zh": "%s 秒 · %s收下对手", "en": "%s s · %s takes the foe"},
	"l_closed": {"zh": "这一战转不了：没有自然之神的规则", "en": "Not this fight: no nature rule"},
	"n_guard": {"zh": "接下来一次%s（%s 秒）：少用 %s 层%s，少换 %s 护甲", "en": "The next %s (%s s): %s fewer %s used, %s less armour"},
	"n_guard_same": {"zh": "接下来一次%s（%s 秒）：用的层数和换的护甲一样", "en": "The next %s (%s s): the same stacks used and the same armour"},
	"n_guard_late": {"zh": "%s还没到，战斗就结束了：少留的%s没来得及少换护甲", "en": "The fight was over before %s: the %s not kept never cost any armour"},
	"n_no_guard": {"zh": "这一战没有%s：少留的%s不会少换护甲", "en": "No %s this fight: the %s not kept costs no armour"},
	"n_harvest": {"zh": "%s（%s 秒）：多 %s 层%s，收割量 %s → %s", "en": "%s (%s s): %s more %s, reaping %s → %s"},
	"chk_ok": {"zh": "两场的治疗、伤害、出手一模一样；转出那一场只多了落下的%s", "en": "Both fights healed, dealt and struck the same; the given fight only has the %s that landed"},
	"chk_same": {"zh": "两场一模一样：这一战没有转出的%s落下", "en": "Both fights are the same: no %s given landed this fight"},
	"chk_split": {"zh": "两场的治疗一样，%s 秒前一模一样；之后的差别来自少留的%s", "en": "Both fights healed the same and were the same until %s s; what differs after comes from the %s not kept"},
	"chk_bad": {"zh": "两场的治疗不一样", "en": "The fights' heals differ"},
	"v_found": {"zh": "本次演练满足发现条件：%s 秒那笔实回 %s，%s 层%s转为%s，对手身上实际落下 %s 层", "en": "This practice meets the discovery condition: at %s s, %s restored, %s %s became %s and %s really landed on the foe"},
	"v_not_taken": {"zh": "转出的%s没有落在对手身上：不满足发现条件", "en": "The %s given did not land on the foe: the discovery condition is not met"},
	"v_one": {"zh": "每笔治疗都只得一层%s，没有可转的：不满足发现条件", "en": "Every heal gave only one %s; there was nothing to give: the discovery condition is not met"},
	"v_full": {"zh": "生命已满，没有产生%s：不满足发现条件", "en": "Health was full, no %s came: the discovery condition is not met"},
	"v_no_target": {"zh": "对手已不在场，没人接：%s照常留下，不满足发现条件", "en": "The foe was gone, no one to take it: the %s stayed, the discovery condition is not met"},
	"v_immune": {"zh": "对手不吃%s，没人接：%s照常留下，不满足发现条件", "en": "The foe is immune to %s, no one to take it: the %s stayed, the discovery condition is not met"},
	"v_no_heal": {"zh": "这一战没有治疗：不满足发现条件", "en": "No healing this fight: the discovery condition is not met"},
	"v_keep": {"zh": "你选了保留新生：这一战不转，转出那一场只作对照", "en": "You chose to keep the renewal: nothing is given this fight; the given fight is only for comparison"},
}

## The group, sample, heal source, situation and this fight's choice (KEEP / GRAFT)
var group := P07NatureGraftPractice.GROUP_A1
var scene := "a1_ten"
var source := P07NatureGraftPractice.SOURCE_POTION
var situation := P07NatureGraftPractice.SIT_NONE
var choice := GRAFT
## The last [method P07NatureGraftPractice.play] ({} = not fought)
var result: Dictionary = {}
var group_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var source_keys: Dictionary = {}
var situation_keys: Dictionary = {}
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
static func open(host: Node, at: String = "a1_ten") -> P07NatureGraftWindow:
	if host == null:
		return null
	var w := P07NatureGraftWindow.new()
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
	if _closed or not (g in P07NatureGraftPractice.GROUPS):
		return
	pick_scene(P07NatureGraftPractice.scenes_of(g)[0])
	_anchor = group_keys.get(g, null)


## The sample: a potion, no card, the choice to give, nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if P07NatureGraftPractice.SCENES.has(at) else "a1_ten"
	group = P07NatureGraftPractice.group_of(scene)
	source = P07NatureGraftPractice.SOURCE_POTION
	situation = P07NatureGraftPractice.SIT_NONE
	choice = GRAFT
	result = {}
	_refresh()
	_keep_left = 0
	_anchor = scene_keys.get(scene, null)


## How you are healed (one-heal group only)
func pick_source(s: String) -> void:
	if _closed or group != P07NatureGraftPractice.GROUP_A1 or not (s in P07NatureGraftPractice.SOURCES):
		return
	source = s
	result = {}
	_refresh()
	_anchor = source_keys.get(s, null)


## The situation (one-heal group only)
func pick_situation(s: String) -> void:
	if _closed or group != P07NatureGraftPractice.GROUP_A1 or not (s in P07NatureGraftPractice.SITUATIONS):
		return
	situation = s
	result = {}
	_refresh()
	_anchor = situation_keys.get(s, null)


func pick_choice(c: String) -> void:
	if _closed or not (c in [KEEP, GRAFT]):
		return
	choice = c
	result = {}
	_refresh()
	_anchor = choice_keys.get(c, null)


## The overrides of the picked source and situation ({} in the edge cases)
func tune() -> Dictionary:
	return P07NatureGraftPractice.tune_of(scene, source, situation)


## [Fight both]: kept and given, the same foe (practice copies)
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07NatureGraftPractice.play(scene, P07NatureGraftPractice.SEED, tune())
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


static func _f(v: float) -> String:
	return num(StatMath.from_float(v))


static func card(short: String) -> String:
	return "【%s】" % P07NatureGraftPractice.card_name(short)


## A status's shown name ([constant NatureCycle.RENEWAL] / [constant NatureCycle.WITHER] ...)
static func status(id: StringName) -> String:
	var def := NatureCycle.buff_of(id)
	return Names.of(def) if def != null else String(id)


## The same in brackets
static func st(id: StringName) -> String:
	return "【%s】" % status(id)


static func renewal() -> String:
	return st(NatureCycle.RENEWAL)


static func wither() -> String:
	return st(NatureCycle.WITHER)


static func sample_name(s: String) -> String:
	var t := tx("s_" + s)
	if SAMPLE_CARD.has(s):
		return t % card(String(SAMPLE_CARD[s]))
	if SAMPLE_STATUS.has(s):
		return t % st(SAMPLE_STATUS[s])
	return t


## The nature rule of this sample as the real cards make it
func nature() -> NatureCycle:
	return P07NatureGraftPractice.nature_in(P07NatureGraftPractice.nature_rule(row().get("cards", {})))


## This sample's row with the picked source and situation on top
func row() -> Dictionary:
	return P07NatureGraftPractice.tuned(scene, tune())


func _sep() -> String:
	return "、" if UiText.lang == "zh" else ", "


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var r := row()
	var nums: Array = r.get("me", [20.0, 2.0])
	var weapon := Names.of(P07NatureGraftPractice.items().get_def(P07NatureGraftPractice.WEAPON))
	var wl := tx("f_weapon") % [weapon, _f(float(nums[0])), _f(float(nums[1]))]
	if int(r.get("drain", 0)) > 0:
		wl += tx("f_drain") % str(int(r["drain"]))
	out.append(wl)
	out.append(tx("f_me") % _f(float(r.get("hp", P07NatureGraftPractice.ME_HP))))
	var blows: PackedStringArray = []
	for b in r.get("blows", []):
		blows.append(tx("f_blow") % ([_f(float(b[0])), _f(float(b[1]))] if UiText.lang == "zh" else [_f(float(b[1])), _f(float(b[0]))]))
	var foe := tx("f_foe") % [_f(float(r.get("foe_hp", P07NatureGraftPractice.FOE_HP))), _sep().join(blows) if not blows.is_empty() else tx("f_still")]
	if bool(r.get("immune", false)):
		foe += tx("f_immune") % wither()
	out.append(foe)
	var heals: PackedStringArray = []
	var regen := String(r.get("source", P07NatureGraftPractice.SOURCE_POTION)) == P07NatureGraftPractice.SOURCE_REGEN
	var potion := Names.of(P07NatureGraftPractice.items().get_def(P07NatureGraftPractice.POTION))
	for h in r.get("heals", []):
		if regen:
			var each := _f(float(h[1]) / P07NatureGraftPractice.REGEN_SEC)
			heals.append(tx("f_regen") % ([_f(float(h[0])), each, _f(P07NatureGraftPractice.REGEN_SEC)] if UiText.lang == "zh" else [each, _f(float(h[0])), _f(P07NatureGraftPractice.REGEN_SEC)]))
		else:
			heals.append(tx("f_potion") % ([potion, _f(float(h[0])), _f(float(h[1]))] if UiText.lang == "zh" else [potion, _f(float(h[1])), _f(float(h[0]))]))
	if heals.is_empty():
		out.append(tx("f_no_heal"))
	else:
		out.append_array(heals)
	out.append(tx("f_nature") % [renewal(), wither()])
	var fx := nature()
	var any := false
	if fx.guard_every > 0.0:
		any = true
		out.append(tx("f_guard") % [card("guard"), _f(fx.guard_every), renewal(), _f(fx.guard_per if fx.guard_per > 0.0 else fx.guard_percent / 100.0)])
	if fx.harvest_at > 0.0:
		any = true
		out.append(tx("f_reap") % ([card("reap"), _f(fx.harvest_at), wither(), _f(fx.harvest_percent)] if UiText.lang == "zh" else [card("reap"), _f(fx.harvest_at), _f(fx.harvest_percent), wither()]))
	if fx.cycle_stacks > 0:
		any = true
		out.append(tx("f_cycle") % [card("cycle"), str(fx.cycle_every), renewal(), str(fx.cycle_stacks), wither()])
	if not any:
		out.append(tx("f_no_cards"))
	out.append(tx("f_length") % _f(float(r.get("seconds", P07NatureGraftPractice.SECONDS))))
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


## The given fight's graft line ({} = none)
func graft_line() -> Dictionary:
	return P07NatureGraftPractice.line(result["graft"], P07NatureGraftEffect.A_GRAFT)


## The per-heal rows: [{t, delta, reason, base, kept, moved}] (renewal gained as is / kept in the given fight, wither given)
func heal_rows() -> Array[Dictionary]:
	var g := graft_line()
	var out: Array[Dictionary] = []
	var seen := {}
	for h in result["graft"]["heals"]:
		var t := int(h[0])
		var first := not seen.has(t)
		seen[t] = true
		var moved := int(g.get("move", 0)) if not g.is_empty() and int(g["t"]) == t and first else 0
		out.append({"t": t, "delta": int(h[1]), "reason": String(h[2]),
			"base": P07NatureGraftPractice.gained_at(result["base"], "renewal", t) if first else 0,
			"kept": P07NatureGraftPractice.gained_at(result["graft"], "renewal", t) if first else 0, "moved": moved})
	return out


## Positive stack gains of [param key] in run [param r]
static func gained(r: Dictionary, key: String) -> int:
	var n := 0
	for s in r.get(key, []):
		if int(s[1]) > 0:
			n += int(s[1])
	return n


func _renewal_cell(n: int, moved: int) -> String:
	var s := tx("c_renewal") % [status(NatureCycle.RENEWAL), str(n)]
	if moved > 0:
		s += tx("c_moved") % ([status(NatureCycle.WITHER), str(moved)] if UiText.lang == "zh" else [str(moved), status(NatureCycle.RENEWAL), status(NatureCycle.WITHER)])
	return s


func _guard_cell(r: Dictionary) -> String:
	var gs: Array = r["guards"]
	if gs.is_empty():
		var at := StatMath.from_float(float(roundi(nature().guard_every)))
		return tx("c_guard_empty") % secs(at) if int(r["end"]) >= at else tx("c_guard_none")
	var armor: Array = r["armor"]
	return tx("c_guard") % [secs(int(gs[0][0])), str(int(gs[0][1])), num(int(armor[0][1]) if not armor.is_empty() else 0)]


func _harvest_cell(r: Dictionary) -> String:
	var hv: Array = r["harvest"]
	if hv.is_empty():
		return tx("c_none")
	return tx("c_harvest") % ([secs(int(hv[0])), str(int(hv[1]))] if UiText.lang == "zh" else [str(int(hv[1])), secs(int(hv[0]))])


## The side-by-side rows: [[heal, restored, kept, given], ...]
func table_rows() -> Array:
	var rows: Array = []
	for h in heal_rows():
		rows.append([tx("c_regen" if String(h["reason"]) == String(BattleEvent.REASON_REGEN) else "c_heal") % secs(int(h["t"])), num(int(h["delta"])),
			_renewal_cell(int(h["base"]), 0), _renewal_cell(int(h["kept"]), int(h["moved"]))])
	var b: Dictionary = result["base"]
	var g: Dictionary = result["graft"]
	rows.append([tx("row_renewal") % status(NatureCycle.RENEWAL), num(_healed(b)), str(gained(b, "renewal")), str(gained(g, "renewal"))])
	var landed := int(graft_line().get("landed", 0))
	var wg := gained(g, "wither")
	rows.append([tx("row_wither") % status(NatureCycle.WITHER), "", str(gained(b, "wither")),
		tx("c_wither_moved") % [str(wg - landed), str(landed)] if landed > 0 else str(wg)])
	var fx := nature()
	if fx.guard_every > 0.0:
		rows.append([tx("row_guard") % card("guard"), "", _guard_cell(b), _guard_cell(g)])
	if fx.harvest_at > 0.0:
		rows.append([tx("row_harvest") % card("reap"), "", _harvest_cell(b), _harvest_cell(g)])
	rows.append([tx("row_lost"), "", num(int(b["lost"])), num(int(g["lost"]))])
	rows.append([tx("row_end"), "", end_cell(b), end_cell(g)])
	return rows


static func _healed(r: Dictionary) -> int:
	var n := 0
	for h in r["heals"]:
		n += int(h[1])
	return n


func end_cell(r: Dictionary) -> String:
	match int(r["winner"]):
		0:
			return tx("c_foe_down") % secs(int(r["end"]))
		1:
			return tx("c_me_down") % secs(int(r["end"]))
	return tx("c_full") % _f(float(row().get("seconds", P07NatureGraftPractice.SECONDS)))     # the length picked (the fight's last beat can fall just before it)


## The given fight's own lines, its guards and its reaping, by time, in words
func time_lines() -> Array[String]:
	var g: Dictionary = result["graft"]
	var at: Array = []
	for l in g["lines"]:
		var p := l as Dictionary
		var t := int(p["t"])
		var ts := secs(t)
		match String(p.get("act", "")):
			P07NatureGraftEffect.A_CLOSED:
				at.append([t, tx("l_closed")])
			P07NatureGraftEffect.A_SKIP:
				if String(p["why"]) == P07NatureGraft.G_NO_TARGET:
					at.append([t, tx("l_no_target") % [ts, num(int(p["heal"])), str(int(p["n"])), renewal()]])
				elif String(p["why"]) == P07NatureGraft.G_IMMUNE:
					at.append([t, tx("l_immune") % [ts, num(int(p["heal"])), wither(), str(int(p["n"])), renewal()]])
				else:
					at.append([t, tx("l_one") % [ts, num(int(p["heal"])), str(int(p["n"])), renewal()]])
			P07NatureGraftEffect.A_GRAFT:
				at.append([t, tx("l_graft") % [ts, num(int(p["heal"])), str(int(p["move"])), renewal(), wither(), str(int(p["keep"]))]])
			P07NatureGraftEffect.A_FOUND:
				at.append([t, tx("l_landed") % [ts, str(int(p["landed"])), wither()]])
			P07NatureGraftEffect.A_NOT_TAKEN:
				at.append([t, tx("l_not_taken") % [ts, wither(), str(int(p["move"]))]])
	var armor: Array = g["armor"]
	for i in (g["guards"] as Array).size():
		var gd: Array = g["guards"][i]
		at.append([int(gd[0]), tx("l_guard") % [secs(int(gd[0])), card("guard"), str(int(gd[1])), renewal(), num(int(armor[i][1]) if i < armor.size() else 0)]])
	if int(g["reaped"]) >= 0:
		at.append([int(g["reaped"]), tx("l_reap") % [secs(int(g["reaped"])), card("reap")]])
	var out: Array[String] = []
	var order := range(at.size())
	order.sort_custom(func(a: int, b: int) -> bool: return int(at[a][0]) < int(at[b][0]) or (int(at[a][0]) == int(at[b][0]) and a < b))
	for i in order:
		out.append(String(at[i][1]))
	return out


## The next guard after the graft, in words ("" = nothing grafted)
func guard_line() -> String:
	var gl := graft_line()
	if gl.is_empty():
		return ""
	var fx := nature()
	if fx.guard_every <= 0.0:
		return tx("n_no_guard") % [card("guard"), renewal()]
	var t := int(gl["t"])
	var bg := _guard_after(result["base"], t)
	var gg := _guard_after(result["graft"], t)
	if bg.is_empty() or gg.is_empty():
		return tx("n_guard_late") % [card("guard"), renewal()]
	var less := int(bg["n"]) - int(gg["n"])
	if less == 0:
		return tx("n_guard_same") % [card("guard"), secs(int(gg["t"]))]
	return tx("n_guard") % [card("guard"), secs(int(gg["t"])), str(less), renewal(), num(int(bg["armor"]) - int(gg["armor"]))]


## The first guard of run [param r] after [param t]: {t, n, armor} ({} = none)
static func _guard_after(r: Dictionary, t: int) -> Dictionary:
	var armor: Array = r["armor"]
	for i in (r["guards"] as Array).size():
		var gd: Array = r["guards"][i]
		if int(gd[0]) > t:
			return {"t": int(gd[0]), "n": int(gd[1]), "armor": int(armor[i][1]) if i < armor.size() else 0}
	return {}


## The reaping with and without the graft, in words ("" = no reaping or nothing grafted)
func harvest_line() -> String:
	var gl := graft_line()
	if gl.is_empty() or nature().harvest_at <= 0.0:
		return ""
	var bh: Array = result["base"]["harvest"]
	var gh: Array = result["graft"]["harvest"]
	if bh.is_empty() or gh.is_empty():
		return ""
	var at := int(gh[0])
	var more := P07NatureGraftPractice.stacks_at(result["graft"], "wither", at) - P07NatureGraftPractice.stacks_at(result["base"], "wither", at)
	return tx("n_harvest") % [card("reap"), secs(at), str(more), wither(), str(int(bh[1])), str(int(gh[1]))]


## The time of the first line where the two fights part (-1 = never)
func parted_at() -> int:
	var bs := String(result["base"]["sig"]).split("\n")
	var gs := String(result["graft"]["sig"]).split("\n")
	for i in maxi(bs.size(), gs.size()):
		if i >= bs.size() or i >= gs.size() or bs[i] != gs[i]:
			var line := gs[i] if i < gs.size() else bs[i]
			return int(line.get_slice("|", 0))
	return -1


## The heals of both fights are the same, up to the shorter fight's end
func same_heals() -> bool:
	var bh: Array = result["base"]["heals"]
	var gh: Array = result["graft"]["heals"]
	var end := mini(int(result["base"]["end"]), int(result["graft"]["end"]))
	var cut := func(hs: Array) -> Array: return hs.filter(func(h: Array) -> bool: return int(h[0]) <= end)
	return cut.call(bh) == cut.call(gh)


func check_line() -> String:
	if not same_heals():
		return tx("chk_bad")
	var at := parted_at()
	if at < 0:
		return tx("chk_ok" if int(graft_line().get("landed", 0)) > 0 else "chk_same") % wither()
	return tx("chk_split") % [secs(at), renewal()]


func verdict_line() -> String:
	var acc: Dictionary = result["graft"]["account"]
	if not (acc["closed"] as Dictionary).is_empty():
		return ""
	var f: Dictionary = acc["found"]
	var g: Dictionary = acc["graft"]
	if not f.is_empty() and not g.is_empty():
		return tx("v_found") % [secs(int(g["t"])), num(int(g["heal"])), str(int(g["move"])), renewal(), wither(), str(int(f["landed"]))]
	match String((acc["end"] as Dictionary).get("why", "")):
		P07NatureGraft.E_NOT_TAKEN:
			return tx("v_not_taken") % wither()
		P07NatureGraft.E_ONE:
			return tx("v_one") % renewal()
		P07NatureGraft.E_FULL:
			return tx("v_full") % renewal()
		P07NatureGraft.E_NO_TARGET:
			return tx("v_no_target") % renewal()
		P07NatureGraft.E_IMMUNE:
			return tx("v_immune") % [wither(), renewal()]
	return tx("v_no_heal")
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


## QA-Nature-Graft (as QA-Faithless-Scout and QA-Brute-Delay): this window's chips only, not the stone theme. A chosen chip
## reads in light ink on its dark stone; every chip takes keyboard focus and shows a gold ring then
func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb) as StoneChip
	b.set_pressed_no_signal(on)
	b.set_state_ink("on", INK)
	b.focus_ring(GOLD)
	flow.add_child(b)
	return b


## The chips the list shows now: "g<group>", "s<sample>", "h<healing>", "t<situation>", "c<choice>"
func chips() -> Dictionary:
	var out := {}
	for pair in [["g", group_keys], ["s", scene_keys], ["h", source_keys], ["t", situation_keys], ["c", choice_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b) and b is StoneChip:
				out[String(pair[0]) + String(k)] = b
	return out


func _refresh_list() -> void:
	_clear(_list)
	group_keys.clear()
	scene_keys.clear()
	source_keys.clear()
	situation_keys.clear()
	choice_keys.clear()
	_line_in(_list, tx("g_group"), 17, GOLD)
	var groups := _flow(_list, "Groups")
	for g in P07NatureGraftPractice.GROUPS:
		var at := g
		group_keys[g] = _chip(groups, tx("grp_" + g), g == group, func(): pick_group(at))
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07NatureGraftPractice.scenes_of(group):
		var at := s
		scene_keys[s] = _chip(samples, sample_name(s), s == scene, func(): pick_scene(at))
	if group == P07NatureGraftPractice.GROUP_A1:
		_line_in(_list, tx("g_source"), 17, GOLD)
		var sk := _flow(_list, "Source")
		for s in P07NatureGraftPractice.SOURCES:
			var at := s
			source_keys[s] = _chip(sk, tx("k_" + s), s == source, func(): pick_source(at))
		_line_in(_list, tx("g_situation"), 17, GOLD)
		var tk := _flow(_list, "Situation")
		for s in P07NatureGraftPractice.SITUATIONS:
			var at := s
			var label := tx("k_none")
			if s == P07NatureGraftPractice.SIT_GUARD:
				label = tx("k_guard") % card("guard")
			elif s == P07NatureGraftPractice.SIT_HARVEST:
				label = tx("k_harvest") % card("reap")
			situation_keys[s] = _chip(tk, label, s == situation, func(): pick_situation(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("f_borrowed"), 14, DIM)
	_line_in(_list, tx("g_choice"), 17, GOLD)
	var ck := _flow(_list, "Choice")
	for c in [KEEP, GRAFT]:
		var at: String = c
		choice_keys[c] = _chip(ck, tx("k_" + c), c == choice, func(): pick_choice(at))
	_line_in(_list, tx("r_1") % [str(P07NatureGraft.MIN_GAIN), renewal(), wither()], 14, DIM)
	_line_in(_list, tx("r_2") % card("cycle"), 14, DIM)
	_line_in(_list, tx("r_3") % [wither(), card("cycle")], 14, DIM)


func _refresh_right() -> void:
	_clear(_right)
	_grid = null
	if result.is_empty():
		_line_in(_right, tx("e_none"), 16, INK)
		return
	if choice == KEEP:
		_line_in(_right, tx("v_keep"), 16, GOLD)
	_grid = UiTheme.grid(4, 8)
	_grid.name = "Table"
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right.add_child(_grid)
	var head_keep := tx("h_keep") if choice != KEEP else tx("h_mine") % tx("h_keep")
	var head_graft := tx("h_graft") if choice != GRAFT else tx("h_mine") % tx("h_graft")
	for cell in [[tx("h_time"), DIM], [tx("h_heal"), GOLD], [head_keep, GOLD], [head_graft, GOLD]]:
		_cell(String(cell[0]), cell[1] as Color, 15)
	for r in table_rows():
		var moved := String(r[3]).contains("\n")
		_cell(String(r[0]), DIM, 15)
		_cell(String(r[1]), INK, 15)
		_cell(String(r[2]), INK, 15)
		_cell(String(r[3]), GOLD if moved else INK, 15)
	_line_in(_right, tx("g_time"), 16, GOLD)
	for line in time_lines():
		_line_in(_right, line, 15, INK)
	for extra in [guard_line(), harvest_line()]:
		if String(extra) != "":
			_line_in(_right, String(extra), 15, INK)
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
