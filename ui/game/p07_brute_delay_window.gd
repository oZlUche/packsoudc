## P07-L2-04 held-rage practice window. Marked "practice only". Left: the group (rhythm comparison, edge cases), the
## sample, in the rhythm group how you strike (fast / slow) and how long the fight runs (full / ended early), what you,
## your weapon and the foe have, the rage's own numbers and cards, this fight's choice (keep as is, or hold half the
## rage) and the rule in three lines. Right, after [Fight both]: every own hit of the same fight as is and held, side by
## side (stacks working, stacks held back, damage, the change), the total and how it ended, then by time what was
## gained, split, held, brought in or lost and why, the sum, whether gains, strikes, free strikes and random draws stayed
## the same, and what was found. Keys: [Fight both], [Start over], [Back]. Nothing is saved. Opened by
## tools/p07/p07_brute_delay.gd and tests only.
class_name P07BruteDelayWindow
extends Window

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const KEEP := "keep"
const HOLD := "held"
## The card a sample is named after
const SAMPLE_CARD := {"a2_blood": "blood", "a2_lasting": "lasting", "a2_linger": "linger"}

const TEXT := {
	"title": {"zh": "蛮神 · 压怒（演练）", "en": "Brute · hold the rage (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与数值只供演练", "en": "Practice only, does not affect a real run · foes and numbers for the practice only"},
	"g_group": {"zh": "演练", "en": "Practice"},
	"grp_a1": {"zh": "节奏对照", "en": "Rhythm"},
	"grp_a2": {"zh": "边界", "en": "Edge cases"},
	"g_scene": {"zh": "样本", "en": "Sample"},
	"s_a1_fast": {"zh": "借样：一次得 8 层", "en": "Borrowed: 8 stacks at once"},
	"s_a1_odd": {"zh": "借样：一次得 5 层", "en": "Borrowed: 5 stacks at once"},
	"s_a1_bare": {"zh": "没有按怒气增伤的牌", "en": "No per-stack damage card"},
	"s_a2_block": {"zh": "第一下被全挡", "en": "First blow fully blocked"},
	"s_a2_one": {"zh": "只得一层", "en": "Only one stack"},
	"s_a2_second": {"zh": "第二笔才够两层", "en": "Only the second gain is two"},
	"s_a2_overlap": {"zh": "两笔重叠", "en": "Two gains overlap"},
	"s_a2_edge": {"zh": "出手恰逢到期", "en": "Hits right at the ends"},
	"s_a2_dead": {"zh": "进入前倒下", "en": "Down before it comes in"},
	"s_a2_end": {"zh": "提前打完", "en": "Over early"},
	"s_a2_blood": {"zh": "带%s", "en": "With %s"},
	"s_a2_lasting": {"zh": "带%s", "en": "With %s"},
	"s_a2_linger": {"zh": "带%s", "en": "With %s"},
	"g_rhythm": {"zh": "出手", "en": "Striking"},
	"k_fast": {"zh": "快手：每 %s 秒", "en": "Fast: every %s s"},
	"k_slow": {"zh": "慢手：每 %s 秒", "en": "Slow: every %s s"},
	"g_length": {"zh": "时长", "en": "Length"},
	"k_full": {"zh": "打满 %s 秒", "en": "Full %s s"},
	"k_early": {"zh": "%s 秒提前结束", "en": "Ends at %s s"},
	"f_weapon": {"zh": "你的%s：伤害 %s，每 %s 秒", "en": "Your %s: damage %s, every %s s"},
	"f_me": {"zh": "你的生命 %s", "en": "Your Health %s"},
	"f_block": {"zh": "格挡 %s", "en": "block %s"},
	"f_foe": {"zh": "对手：生命 %s；%s", "en": "Foe: Health %s; %s"},
	"f_blow": {"zh": "第 %s 秒打你 %s", "en": "hits you for %s at %s s"},
	"f_rage": {"zh": "怒气：每掉 %s 点生命得 1 层，持续 %s 秒", "en": "Rage: 1 stack per %s Health lost, lasts %s s"},
	"f_per": {"zh": "每层伤害 +%s%%", "en": "+%s%% damage per stack"},
	"f_strike": {"zh": "%s每积 %s 层出手一次", "en": "%s strikes once every %s stacks"},
	"f_cards": {"zh": "恩赐：%s", "en": "Boons: %s"},
	"f_no_cards": {"zh": "恩赐：没有", "en": "Boons: none"},
	"f_length": {"zh": "这一战打 %s 秒", "en": "This fight runs %s s"},
	"f_borrowed": {"zh": "借样：武器的伤害与冷却、对手的出手、生命和格挡是借来的，只供对照；怒气与恩赐是真的", "en": "Borrowed: the weapon's damage and cooldown, the foe's blows, Health and block are for the comparison only; the rage and the boons are real"},
	"g_choice": {"zh": "这一战", "en": "This fight"},
	"k_keep": {"zh": "保持原样", "en": "Keep as is"},
	"k_held": {"zh": "压一半怒气", "en": "Hold half the rage"},
	"r_1": {"zh": "每战只动第一笔真正受伤得到、至少 %s 层的怒气：其中一半（向下取整）暂存，其余即时生效。", "en": "Each fight, only the first rage gain of at least %s stacks really taken from damage: half of it (rounded down) is held, the rest works at once."},
	"r_2": {"zh": "暂存的在原持续时间过半时进入，再持续原来那么久；其余怒气各走自己的时钟。", "en": "The held part comes in when half the rage's time has passed and lasts its full time from then; every other gain keeps its own clock."},
	"r_3": {"zh": "得层只记一次：进入不算再受伤，不算进%s，不续期也不再生；战斗结束还没用上就作废，不带到下一战。", "en": "The gain counts once: coming in is not another wound, adds nothing to %s, is not refreshed and does not come back; unused by the fight's end, it is lost, not carried to the next fight."},
	"k_fight": {"zh": "打一场对照", "en": "Fight both"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"e_none": {"zh": "还没打：选好样本和这一战的做法，点“打一场对照”：同一个对手，原样和压怒各打一场。", "en": "Not fought yet: pick the sample and this fight's choice, then press Fight both: the same foe, once as is and once held."},
	"h_time": {"zh": "出手", "en": "Hit"},
	"h_keep": {"zh": "原样", "en": "As is"},
	"h_held": {"zh": "压怒", "en": "Held"},
	"h_change": {"zh": "增量", "en": "Change"},
	"h_mine": {"zh": "%s（你的选择）", "en": "%s (your choice)"},
	"c_at": {"zh": "%s 秒", "en": "%s s"},
	"c_hit": {"zh": "%s 层 · %s", "en": "%s stacks · %s"},
	"c_wait": {"zh": "\n暂存 %s", "en": "\n%s held"},
	"c_none": {"zh": "—", "en": "—"},
	"row_dealt": {"zh": "共打出", "en": "Total dealt"},
	"row_end": {"zh": "结局", "en": "Outcome"},
	"c_foe_down": {"zh": "对手 %s 秒倒下", "en": "foe down at %s s"},
	"c_me_down": {"zh": "你 %s 秒倒下", "en": "you down at %s s"},
	"c_full": {"zh": "打满 %s 秒", "en": "full %s s"},
	"g_time": {"zh": "压怒这一场，按时间：", "en": "The held fight, by time:"},
	"l_gain": {"zh": "%s 秒 · 得 %s 层怒气", "en": "%s s · %s stacks of rage"},
	"l_split": {"zh": "%s 秒 · 这一笔压一半：%s 层即时生效到 %s 秒，%s 层暂存到 %s 秒进入", "en": "%s s · this gain is held in half: %s stacks work now until %s s, %s held until %s s"},
	"l_skip_one": {"zh": "%s 秒 · 这一笔只有 %s 层，不压", "en": "%s s · only %s stack in this gain, not held"},
	"l_skip_hate": {"zh": "%s 秒 · 不封顶的那 %s 层不压", "en": "%s s · the uncapped %s not held"},
	"l_enter": {"zh": "%s 秒 · 暂存的 %s 层进入，持续到 %s 秒", "en": "%s s · the %s held stacks come in, until %s s"},
	"l_now_end": {"zh": "%s 秒 · 即时那部分散了", "en": "%s s · the part working at once fades"},
	"l_held_end": {"zh": "%s 秒 · 暂存那部分散了", "en": "%s s · the held part fades"},
	"l_found": {"zh": "%s 秒 · 这一击按层多算 %s，对手实际多掉%s", "en": "%s s · the held stacks add %s to this hit; the foe really loses %s more"},
	"l_no_effect": {"zh": "%s 秒 · 这一击没打进去，不算", "en": "%s s · this hit did not land; it does not count"},
	"l_no_same": {"zh": "%s 秒 · 这一击按层多算 %s，去掉暂存的层对手也掉得一样多，不算", "en": "%s s · the held stacks add %s to this hit, but the foe loses just as much without them; it does not count"},
	"l_no_unsure": {"zh": "%s 秒 · 这一击按层多算 %s，不计入发现", "en": "%s s · the held stacks add %s to this hit; not counted as a discovery"},
	"p_hp": {"zh": "生命 %s", "en": "%s Health"},
	"p_armor": {"zh": "护甲 %s", "en": "%s Armor"},
	"p_and": {"zh": "、", "en": " and "},
	"p_bonus": {"zh": "对护甲多扣 %d%%", "en": "%d%% more against Armor"},
	"l_lapse_dead": {"zh": "%s 秒 · 暂存的 %s 层还没进入，你已倒下", "en": "%s s · you are down before the %s held stacks come in"},
	"l_lapse_end": {"zh": "%s 秒 · 战斗结束，暂存的 %s 层没进入，不带到下一战", "en": "%s s · the fight is over before the %s held stacks come in; nothing is carried over"},
	"l_closed": {"zh": "这一战压不了：%s", "en": "Not this fight: %s"},
	"x_refresh": {"zh": "%s让每次受伤都重新计时", "en": "%s restarts the clock on every wound"},
	"x_linger": {"zh": "%s让散去的怒气再生", "en": "%s brings fading rage back"},
	"x_capped": {"zh": "怒气有上限", "en": "the rage is capped"},
	"x_no_duration": {"zh": "怒气不会散", "en": "the rage never fades"},
	"x_no_rage": {"zh": "没有怒气", "en": "no rage"},
	"l_plain": {"zh": "原样：怒气 %s 秒散时，下一击还没到（%s 秒）", "en": "As is: the rage fades at %s s before the next hit (%s s)"},
	"sum": {"zh": "压下时少打 %s，进入后多打 %s：%s", "en": "%s less while held back, %s more once in: %s"},
	"n_even": {"zh": "打平", "en": "even"},
	"n_up": {"zh": "净多 %s", "en": "%s more in all"},
	"n_down": {"zh": "净少 %s", "en": "%s less in all"},
	"chk_ok": {"zh": "两场受伤得怒气的次数和层数、出手时刻、随机抽取都一样", "en": "Both fights gained the same rage from the same wounds, struck at the same moments with the same random draws"},
	"chk_strikes": {"zh": "；%s都出手 %s 次", "en": "; %s struck %s times in both"},
	"chk_same": {"zh": "两场一模一样（这一战没有压怒）", "en": "Both fights are the same (nothing was held this fight)"},
	"chk_bad": {"zh": "两场的得层、出手或随机不一样", "en": "The fights' gains, strikes or random draws differ"},
	"v_found": {"zh": "本次演练满足发现条件：%s 秒那一击，原样的怒气已经散了，暂存的层让对手多掉%s", "en": "This practice meets the discovery condition: at %s s the rage would have faded, and the held stacks made the foe lose %s more"},
	"v_no_hit": {"zh": "暂存的层进来了，可原样散去后没有一击因此多打：不满足发现条件", "en": "The held stacks came in, but no hit after the rage would have faded did more: the discovery condition is not met"},
	"v_bare": {"zh": "现在没有按怒气增伤的效果：层数变了，伤害没变，不满足发现条件", "en": "Nothing here does more damage per stack: the stacks changed, the damage did not. The discovery condition is not met"},
	"v_not_in": {"zh": "暂存的层没能进入：不满足发现条件", "en": "The held stacks never came in: the discovery condition is not met"},
	"v_no_split": {"zh": "这一战没有压下怒气：不满足发现条件", "en": "No rage was held this fight: the discovery condition is not met"},
	"v_keep": {"zh": "你选了保持原样：这一战不压，压怒只作对照", "en": "You chose to keep as is: nothing is held this fight; the held fight is only for comparison"},
}

## The group, sample, rhythm, length and this fight's choice (KEEP / HOLD)
var group := P07BruteDelayPractice.GROUP_A1
var scene := "a1_fast"
var rhythm := P07BruteDelayPractice.RHYTHM_FAST
var length := P07BruteDelayPractice.LENGTH_FULL
var choice := HOLD
## The last [method P07BruteDelayPractice.play] ({} = not fought)
var result: Dictionary = {}
var group_keys: Dictionary = {}
var scene_keys: Dictionary = {}
var rhythm_keys: Dictionary = {}
var length_keys: Dictionary = {}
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
static func open(host: Node, at: String = "a1_fast") -> P07BruteDelayWindow:
	if host == null:
		return null
	var w := P07BruteDelayWindow.new()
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
	if _closed or not (g in P07BruteDelayPractice.GROUPS):
		return
	pick_scene(P07BruteDelayPractice.picks_of(g)[0])
	_anchor = group_keys.get(g, null)


## The sample: fast, full length, the choice to hold, nothing fought
func pick_scene(at: String) -> void:
	if _closed:
		return
	scene = at if P07BruteDelayPractice.SCENES.has(at) else "a1_fast"
	group = P07BruteDelayPractice.group_of(scene)
	rhythm = P07BruteDelayPractice.RHYTHM_FAST
	length = P07BruteDelayPractice.LENGTH_FULL
	choice = HOLD
	result = {}
	_refresh()
	_keep_left = 0
	_anchor = scene_keys.get(scene, null)


## How you strike (rhythm group only)
func pick_rhythm(r: String) -> void:
	if _closed or group != P07BruteDelayPractice.GROUP_A1 or not P07BruteDelayPractice.RHYTHMS.has(r):
		return
	rhythm = r
	result = {}
	_refresh()
	_anchor = rhythm_keys.get(r, null)


## How long the fight runs (rhythm group only)
func pick_length(l: String) -> void:
	if _closed or group != P07BruteDelayPractice.GROUP_A1 or not P07BruteDelayPractice.LENGTHS.has(l):
		return
	length = l
	result = {}
	_refresh()
	_anchor = length_keys.get(l, null)


func pick_choice(c: String) -> void:
	if _closed or not (c in [KEEP, HOLD]):
		return
	choice = c
	result = {}
	_refresh()
	_anchor = choice_keys.get(c, null)


## The overrides of the picked rhythm and length ({} in the edge cases)
func tune() -> Dictionary:
	return P07BruteDelayPractice.tune_of(scene, rhythm, length)


## [Fight both]: as is and held, the same foe (practice copies)
func fight() -> Dictionary:
	if _closed:
		return {}
	result = P07BruteDelayPractice.play(scene, P07BruteDelayPractice.SEED, tune())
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


## QA-Brute-Delay: what a hit line reckons the held stacks add (damage, else the armour bonus in percent)
static func reckoned(line: Dictionary) -> String:
	var d := int(line.get("delta", 0))
	return num(d) if d > 0 or int(line.get("armor", 0)) <= 0 else tx("p_bonus") % int(line["armor"])


## QA-Brute-Delay: what the target really lost more in a found hit: "Health x", "Armor y" or both
static func really(line: Dictionary) -> String:
	var parts: Array[String] = []
	if int(line.get("lost", 0)) > 0:
		parts.append(tx("p_hp") % num(int(line["lost"])))
	if int(line.get("shield", 0)) > 0:
		parts.append(tx("p_armor") % num(int(line["shield"])))
	return tx("p_and").join(parts) if not parts.is_empty() else num(0)


static func signed(fp: int) -> String:
	if fp == 0:
		return "0"
	return ("+" if fp > 0 else "-") + num(absi(fp))


static func _f(v: float) -> String:
	return num(StatMath.from_float(v))


static func card(short: String) -> String:
	return "【%s】" % P07BruteDelayPractice.card_name(short)


## The rage of this sample as the real cards make it
func rage() -> BruteRage:
	return P07BruteDelayPractice.rage_in(P07BruteDelayPractice.rage_rule(P07BruteDelayPractice.cards_of(scene)))


## This sample's row with the picked rhythm and length on top
func row() -> Dictionary:
	var r := P07BruteDelayPractice.row_of(scene).duplicate()
	r.merge(tune(), true)
	return r


static func sample_name(s: String) -> String:
	var t := tx("s_" + s)
	return t % card(String(SAMPLE_CARD[s])) if SAMPLE_CARD.has(s) else t


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var r := row()
	var nums: Array = r.get("me", [40.0, 2.0])
	var weapon := Names.of(P07BruteDelayPractice.items().get_def(P07BruteDelayPractice.WEAPON))
	out.append(tx("f_weapon") % [weapon, _f(float(nums[0])), _f(float(nums[1]))])
	var me := tx("f_me") % _f(float(r.get("hp", P07BruteDelayPractice.ME_HP)))
	if float(r.get("block", 0.0)) > 0.0:
		me += (" · " + tx("f_block") % _f(float(r["block"])))
	out.append(me)
	var blows: PackedStringArray = []
	for b in r.get("blows", []):
		blows.append(tx("f_blow") % ([_f(float(b[0])), _f(float(b[1]))] if UiText.lang == "zh" else [_f(float(b[1])), _f(float(b[0]))]))
	out.append(tx("f_foe") % [_f(float(r.get("foe_hp", P07BruteDelayPractice.FOE_HP))), ("、" if UiText.lang == "zh" else ", ").join(blows)])
	var fx := rage()
	var rl := tx("f_rage") % [_f(fx.hp_per_stack), _f(fx.duration_sec)]
	if fx.damage_per > 0.0:
		rl += ("；" if UiText.lang == "zh" else "; ") + tx("f_per") % _f(fx.damage_per)
	out.append(rl)
	if fx.strike_every > 0:
		out.append(tx("f_strike") % [card("blood"), str(fx.strike_every)])
	var names: PackedStringArray = []
	var cards := P07BruteDelayPractice.cards_of(scene)
	for k in cards:
		names.append(card(String(k)))
	out.append(tx("f_cards") % ("、" if UiText.lang == "zh" else ", ").join(names) if not names.is_empty() else tx("f_no_cards"))
	out.append(tx("f_length") % _f(float(r.get("seconds", P07BruteDelayPractice.SECONDS))))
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


## The held fight's hit lines, in order (one per own hit; none when closed)
func hit_lines() -> Array[Dictionary]:
	return P07BruteDelayPractice.lines(result["held"], P07BruteDelayEffect.A_HIT)


## Whether this sample's rage has a per-stack damage source (else no damage change is claimed)
func has_source() -> bool:
	var acc: Dictionary = result["held"]["account"]
	var opened: Dictionary = acc["open"]
	return not (opened.get("sources", []) as Array).is_empty() if not opened.is_empty() else not P07BruteDelay.sources_of(rage()).is_empty()


## The per-hit rows: [{t, base, held, wait, change, found}] (base / held = the hit dicts of each fight, {} = none)
func hit_rows() -> Array[Dictionary]:
	var bh: Array = result["base"]["hits"]
	var hh: Array = result["held"]["hits"]
	var hl := hit_lines()
	var found := int((result["held"]["account"]["found"] as Dictionary).get("at", -1))
	var out: Array[Dictionary] = []
	for i in maxi(bh.size(), hh.size()):
		var b: Dictionary = bh[i] if i < bh.size() else {}
		var h: Dictionary = hh[i] if i < hh.size() else {}
		var t := int(h.get("t", b.get("t", 0)))
		var wait := int(hl[i].get("held", 0)) if i < hl.size() else 0
		var change := int(h["raw"]) - int(b["raw"]) if not b.is_empty() and not h.is_empty() and int(b["t"]) == int(h["t"]) else 0
		out.append({"t": t, "base": b, "held": h, "wait": wait, "change": change, "found": found == t and not h.is_empty()})
	return out


func _hit_cell(h: Dictionary, wait: int) -> String:
	if h.is_empty():
		return tx("c_none")
	var s := tx("c_hit") % [str(int(h["stacks"])), num(int(h["raw"]))]
	return s + (tx("c_wait") % str(wait) if wait > 0 else "")


## The side-by-side rows: [[hit, as is, held, change], ...]
func table_rows() -> Array:
	var rows: Array = []
	var src := has_source()
	for r in hit_rows():
		rows.append([tx("c_at") % secs(int(r["t"])), _hit_cell(r["base"], 0), _hit_cell(r["held"], int(r["wait"])),
			signed(int(r["change"])) if src and not (r["base"] as Dictionary).is_empty() and not (r["held"] as Dictionary).is_empty() else tx("c_none")])
	var dealt_b := dealt(result["base"])
	var dealt_h := dealt(result["held"])
	rows.append([tx("row_dealt"), num(dealt_b), num(dealt_h), signed(dealt_h - dealt_b)])
	rows.append([tx("row_end"), end_cell(result["base"]), end_cell(result["held"]), ""])
	return rows


## What a fight really took off the foe (fixed point)
static func dealt(r: Dictionary) -> int:
	var s := 0
	for h in r["hits"]:
		s += int((h as Dictionary)["amount"])
	return s


func end_cell(r: Dictionary) -> String:
	match int(r["winner"]):
		0:
			return tx("c_foe_down") % secs(int(r["end"]))
		1:
			return tx("c_me_down") % secs(int(r["end"]))
	return tx("c_full") % _f(float(row().get("seconds", P07BruteDelayPractice.SECONDS)))     # the length picked (the fight's last beat can fall just before it)


## The held fight's gains and its own lines, by time, in words
func time_lines() -> Array[String]:
	var held: Dictionary = result["held"]
	var out: Array[String] = []
	for raw in held["log"]:
		var e := raw as BattleEvent
		if e == null or e.name != BattleEvent.EFFECT_RESOLVED:
			continue
		var t := secs(e.time)
		var p := e.payload
		if e.side == 0 and String(p.get("effect", "")) == String(SkillMomentum.MECHANIC) and String(p.get("key", "")) == "brute_strike":
			out.append(tx("l_gain") % [t, str(int(p.get("count", 0)))])
			continue
		if String(p.get("effect", "")) != P07BruteDelay.KEY:
			continue
		match String(p.get("act", "")):
			P07BruteDelayEffect.A_CLOSED:
				out.append(tx("l_closed") % closed_why(String(p["why"])))
			P07BruteDelayEffect.A_SPLIT:
				out.append(tx("l_split") % [t, str(int(p["now"])), secs(int(p["now_end"])), str(int(p["later"])), secs(int(p["due"]))])
			P07BruteDelayEffect.A_SKIP:
				out.append(tx("l_skip_hate" if String(p["why"]) == P07BruteDelay.G_HATE else "l_skip_one") % [t, str(int(p["n"]))])
			P07BruteDelayEffect.A_ENTER:
				out.append(tx("l_enter") % [t, str(int(p["n"])), secs(int(p["end"]))])
			P07BruteDelayEffect.A_NOW_END:
				out.append(tx("l_now_end") % t)
			P07BruteDelayEffect.A_HELD_END:
				out.append(tx("l_held_end") % t)
			P07BruteDelayEffect.A_FOUND:
				if has_source():
					out.append(tx("l_found") % [secs(int(p["at"])), reckoned(p), really(p)])
			P07BruteDelayEffect.A_NO_EFFECT:
				match String(p.get("why", "")):
					P07BruteDelayEffect.W_SAME:
						out.append(tx("l_no_same") % [secs(int(p["at"])), reckoned(p)])
					P07BruteDelayEffect.W_UNSURE:
						out.append(tx("l_no_unsure") % [secs(int(p["at"])), reckoned(p)])
					_:
						out.append(tx("l_no_effect") % secs(int(p["at"])))
			P07BruteDelayEffect.A_LAPSE:
				out.append(tx("l_lapse_dead" if String(p["why"]) == P07BruteDelay.L_DEAD else "l_lapse_end") % [t, str(int(p["later"]))])
	return out


func closed_why(why: String) -> String:
	match why:
		String(P07BruteDelay.R_REFRESH):
			return tx("x_refresh") % card("lasting")
		String(P07BruteDelay.R_LINGER):
			return tx("x_linger") % card("linger")
	return tx("x_" + why)


## As is: when the split gain's rage faded and when the next hit came ("" = it was still up, or nothing was split)
func plain_line() -> String:
	var sp: Dictionary = result["held"]["account"]["split"]
	if sp.is_empty():
		return ""
	var fade := int(sp["now_end"])
	for h in result["base"]["hits"]:
		if int((h as Dictionary)["t"]) >= fade:
			return tx("l_plain") % [secs(fade), secs(int(h["t"]))] if int(h["stacks"]) < int(sp["n"]) else ""
	return ""


func sum_line() -> String:
	var acc: Dictionary = result["held"]["account"]
	var net := int(acc["got"]) - int(acc["gave"])
	var tail := tx("n_even") if net == 0 else (tx("n_up") % num(net) if net > 0 else tx("n_down") % num(-net))
	return tx("sum") % [num(int(acc["gave"])), num(int(acc["got"])), tail]


## The two fights gained the same, struck the same and drew the same
func same_fight() -> bool:
	var b: Dictionary = result["base"]
	var h: Dictionary = result["held"]
	var tb: Array = (b["hits"] as Array).map(func(x: Dictionary) -> int: return int(x["t"]))
	var th: Array = (h["hits"] as Array).map(func(x: Dictionary) -> int: return int(x["t"]))
	return b["gains"] == h["gains"] and b["rolls"] == h["rolls"] and int(b["strikes"]) == int(h["strikes"]) and tb == th


func check_line() -> String:
	var acc: Dictionary = result["held"]["account"]
	if not (acc["closed"] as Dictionary).is_empty():
		return tx("chk_same") if String(result["base"]["sig"]) == String(result["held"]["sig"]) else tx("chk_bad")
	if not same_fight():
		return tx("chk_bad")
	var s := tx("chk_ok")
	if int(result["held"]["strikes"]) > 0:
		s += tx("chk_strikes") % [card("blood"), str(int(result["held"]["strikes"]))]
	return s


func verdict_line() -> String:
	var acc: Dictionary = result["held"]["account"]
	if not (acc["closed"] as Dictionary).is_empty():
		return ""
	var f: Dictionary = acc["found"]
	if not f.is_empty() and has_source():
		return tx("v_found") % [secs(int(f["at"])), really(f)]
	var end := P07BruteDelayPractice.line(result["held"], P07BruteDelayEffect.A_END)
	match String(end.get("why", "")):
		P07BruteDelayEffect.E_NO_SOURCE:
			return tx("v_bare")
		P07BruteDelayEffect.E_NOT_IN:
			return tx("v_not_in")
		P07BruteDelayEffect.E_NO_SPLIT:
			return tx("v_no_split")
	return tx("v_no_hit")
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


## QA-Brute-Delay (as QA-Faithless-Scout, ruling 2026-12-16): this window's chips only, not the stone theme. A chosen chip
## reads in light ink on its dark stone; every chip takes keyboard focus and shows a gold ring then
func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb) as StoneChip
	b.set_pressed_no_signal(on)
	b.set_state_ink("on", INK)
	b.focus_ring(GOLD)
	flow.add_child(b)
	return b


## The chips the list shows now: "g<group>", "s<sample>", "r<rhythm>", "l<length>", "c<choice>"
func chips() -> Dictionary:
	var out := {}
	for pair in [["g", group_keys], ["s", scene_keys], ["r", rhythm_keys], ["l", length_keys], ["c", choice_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b) and b is StoneChip:
				out[String(pair[0]) + String(k)] = b
	return out


func _refresh_list() -> void:
	_clear(_list)
	group_keys.clear()
	scene_keys.clear()
	rhythm_keys.clear()
	length_keys.clear()
	choice_keys.clear()
	_line_in(_list, tx("g_group"), 17, GOLD)
	var groups := _flow(_list, "Groups")
	for g in P07BruteDelayPractice.GROUPS:
		var at := g
		group_keys[g] = _chip(groups, tx("grp_" + g), g == group, func(): pick_group(at))
	_line_in(_list, tx("g_scene"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07BruteDelayPractice.picks_of(group):
		var at := s
		scene_keys[s] = _chip(samples, sample_name(s), s == scene, func(): pick_scene(at))
	if group == P07BruteDelayPractice.GROUP_A1:
		_line_in(_list, tx("g_rhythm"), 17, GOLD)
		var rk := _flow(_list, "Rhythm")
		for r in [P07BruteDelayPractice.RHYTHM_FAST, P07BruteDelayPractice.RHYTHM_SLOW]:
			var at: String = r
			rhythm_keys[r] = _chip(rk, tx("k_" + r) % _f(float(P07BruteDelayPractice.RHYTHMS[r])), r == rhythm, func(): pick_rhythm(at))
		_line_in(_list, tx("g_length"), 17, GOLD)
		var lk := _flow(_list, "Length")
		for l in [P07BruteDelayPractice.LENGTH_FULL, P07BruteDelayPractice.LENGTH_EARLY]:
			var at: String = l
			length_keys[l] = _chip(lk, tx("k_" + l) % _f(float(P07BruteDelayPractice.LENGTHS[l])), l == length, func(): pick_length(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("f_borrowed"), 14, DIM)
	_line_in(_list, tx("g_choice"), 17, GOLD)
	var ck := _flow(_list, "Choice")
	for c in [KEEP, HOLD]:
		var at: String = c
		choice_keys[c] = _chip(ck, tx("k_" + c), c == choice, func(): pick_choice(at))
	_line_in(_list, tx("r_1") % str(P07BruteDelay.MIN_GAIN), 14, DIM)
	_line_in(_list, tx("r_2"), 14, DIM)
	_line_in(_list, tx("r_3") % card("blood"), 14, DIM)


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
	var head_held := tx("h_held") if choice != HOLD else tx("h_mine") % tx("h_held")
	for cell in [[tx("h_time"), DIM], [head_keep, GOLD], [head_held, GOLD], [tx("h_change"), GOLD]]:
		_cell(String(cell[0]), cell[1] as Color, 15)
	var rows := table_rows()
	var hr := hit_rows()
	for i in rows.size():
		var r: Array = rows[i]
		var found := i < hr.size() and bool(hr[i]["found"]) and has_source()
		_cell(String(r[0]), DIM, 15)
		_cell(String(r[1]), INK, 15)
		_cell(String(r[2]), INK, 15)
		_cell(String(r[3]), GOLD if found else INK, 15)
	var p := plain_line()
	if p != "":
		_line_in(_right, p, 15, INK)
	_line_in(_right, tx("g_time"), 16, GOLD)
	for line in time_lines():
		_line_in(_right, line, 15, INK)
	var acc: Dictionary = result["held"]["account"]
	if (acc["closed"] as Dictionary).is_empty() and has_source() and not (acc["split"] as Dictionary).is_empty():
		_line_in(_right, sum_line(), 16, GOLD)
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
