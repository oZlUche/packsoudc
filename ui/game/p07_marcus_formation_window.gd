## P07-L2-09 Marcus's phalera formation practice window. Marked "practice only".
## Left: the scene (A1 layouts, A2 order cases; constructed ones are marked), the layout (switch the two shields, the
## weapons in a row or not), the board as it lies (gold: the phalera, ringed: the four cells touching it), fight 1
## (bronze) or fight 5 (silver), the cards held at the five qual slots, the picks of the before-fight cards (02S1 two
## weapons, 02S2 a shield, 02S3 a weapon and 0.5 / 1 s, 02S4 an order), the layout to compare against, the held cards'
## rules.
## Right: the fight's result; before / after the change of layout at fight 1 and fight 5; where each of your hits in the
## first 6 s comes from; what the foe's hits met; the stamina that was due and that came back, and what really changed
## against the same fight with no card; the cards' own record.
## Keys: [Start over], [Back]. Nothing is saved. Opened by tools/p07/p07_marcus_formation.gd and tests only.
class_name P07MarcusFormationWindow
extends Window

const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const K := preload("res://core/run/faith/p07_marcus_formation_cards.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
## Your hits and the foe's hits shown: the first this many seconds
const HITS_UPTO := 6.0
const MAX_HELD := 5

const TEXT := {
	"title": {"zh": "马库斯 · 军功牌布阵（演练）", "en": "Marcus · phalera formation (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 对手与标了构造的数值只供演练", "en": "Practice only, no effect on a real run · the foe and constructed numbers are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_scene": {"zh": "看布局", "en": "Layouts"},
	"g_order": {"zh": "调顺序", "en": "Order"},
	"g_layout": {"zh": "摆法", "en": "Layout"},
	"legend": {"zh": "金色：军功牌 · 红：武器 · 蓝：盾 · 金框：贴军功牌的四格 · 角标：已指定", "en": "Gold: the phalera · red: weapon · blue: shield · gold frame: the four cells touching it · corner mark: picked"},
	"touch": {"zh": "上 %s · 下 %s · 左 %s · 右 %s · 只碰角 %s", "en": "Up %s · down %s · left %s · right %s · corner only %s"},
	"none": {"zh": "无", "en": "none"},
	"g_fight": {"zh": "场次", "en": "Fight"},
	"fight_1": {"zh": "首战（铜）", "en": "Fight 1 (bronze)"},
	"fight_5": {"zh": "第五战（银）", "en": "Fight 5 (silver)"},
	"g_held": {"zh": "持牌（明确无信，五个质变位，每位一张）", "en": "Cards held (explicitly faithless, five qual slots, one each)"},
	"slot": {"zh": "%d 级 %s", "en": "Lv %d %s"},
	"generic": {"zh": "通用", "en": "Generic"},
	"full": {"zh": "五个质变位都满了", "en": "All five qual slots are taken"},
	"g_s1": {"zh": "【齐步】选两件武器", "en": "In Step: two weapons"},
	"g_s2": {"zh": "【守住阵线】选一面盾", "en": "Hold the Line: a shield"},
	"g_s3": {"zh": "【错开】选一把武器与延后", "en": "Stagger: a weapon and the delay"},
	"g_s4": {"zh": "【接力】先后次序", "en": "Relay: the order"},
	"k_unset": {"zh": "不指定", "en": "None"},
	"sec": {"zh": "%s 秒", "en": "%s s"},
	"g_before": {"zh": "换位对照：和哪种摆法比", "en": "Compare with layout"},
	"status": {"zh": "%s · %s · %s · 我方生命 %s · 对手生命 %s · 剩余耐力 %s", "en": "%s · %s · %s · your Health %s · foe Health %s · stamina left %s"},
	"g_cmp": {"zh": "换位前后", "en": "Before and after the change"},
	"cmp_row": {"zh": "%s %s → %s：前 6 秒伤害 %s → %s，12 秒伤害 %s → %s，受伤 %s → %s", "en": "%s %s → %s: damage in 6 s %s → %s, in 12 s %s → %s, taken %s → %s"},
	"g_hits": {"zh": "每击来源（前 6 秒）", "en": "Where each hit comes from (first 6 s)"},
	"hit": {"zh": "%s 秒 %s：%s → %s", "en": "%s s %s: %s → %s"},
	"src_base": {"zh": "基础 %s", "en": "base %s"},
	"src_pct": {"zh": "军功牌 +%d%%", "en": "phalera +%d%%"},
	"src_cover": {"zh": "【交叉掩护】+%s", "en": "Cross Cover +%s"},
	"src_step": {"zh": "【齐步】+%s", "en": "In Step +%s"},
	"src_relay": {"zh": "【接力】+%s", "en": "Relay +%s"},
	"src_crit": {"zh": "暴击", "en": "crit"},
	"src_stopped": {"zh": "被挡下，加成收回", "en": "stopped, bonus taken back"},
	"missed": {"zh": "%s 秒 %s：耐力不够，没出手", "en": "%s s %s: not enough stamina, no fire"},
	"kind_extra": {"zh": "（追加）", "en": " (extra)"},
	"kind_chain": {"zh": "（反击）", "en": " (counter)"},
	"g_taken": {"zh": "挨打（前 6 秒）", "en": "Hits on you (first 6 s)"},
	"taken": {"zh": "%s 秒 %s → %s", "en": "%s s %s → %s"},
	"tk_raw": {"zh": "原始 %s", "en": "raw %s"},
	"tk_block": {"zh": "格挡 %s", "en": "block %s"},
	"tk_shield": {"zh": "开场盾 %s", "en": "opening shield %s"},
	"tk_hold": {"zh": "【守住阵线】%s", "en": "Hold the Line %s"},
	"foe": {"zh": "对手", "en": "foe"},
	"g_back": {"zh": "耐力返还", "en": "Stamina back"},
	"back_row": {"zh": "%s 秒 %s：应返 %s，实返 %s", "en": "%s s %s: due %s, came %s"},
	"back_none": {"zh": "这一场没有返还", "en": "Nothing came back this fight"},
	"back_sum": {"zh": "合计应返 %s，实返 %s", "en": "Due %s in all, came %s"},
	"real": {"zh": "与同场无牌比：自主出手 %d / %d，缺耐错过 %d / %d，剩余耐力 %s / %s，12 秒伤害 %s / %s", "en": "Against the same fight with no card: autonomous fires %d / %d, missed for stamina %d / %d, stamina left %s / %s, damage in 12 s %s / %s"},
	"g_log": {"zh": "牌的记录", "en": "The cards' record"},
	"log_none": {"zh": "没有特别的记录", "en": "Nothing to note"},
	"l_pair": {"zh": "%s 秒【整队】%s + %s 成对（第 %d 对）", "en": "%s s Dress Ranks %s + %s pair (%d)"},
	"l_note": {"zh": "%s 秒【换阵】%s 付 %s，只登记", "en": "%s s Change Formation %s paid %s, only noted"},
	"l_swap": {"zh": "%s 秒【换阵】%s → %s（第 %d 次）", "en": "%s s Change Formation %s → %s (%d)"},
	"l_stagger": {"zh": "【错开】%s 第一次出手 %s → %s 秒", "en": "Stagger: %s first fires at %s → %s s"},
	"l_stagger_back": {"zh": "%s 秒【错开】%s 首次实付 %s", "en": "%s s Stagger: %s first paid %s"},
	"l_relay": {"zh": "%s 秒【接力】%s → %s 依序，第二击 +%s", "en": "%s s Relay %s → %s in order, second hit +%s"},
	"l_miss": {"zh": "%s 秒【接力】前两击是 %s，不合所选，落空", "en": "%s s Relay: the first two hits were %s, not the order picked"},
	"l_closed": {"zh": "%s 本场不生效：%s", "en": "%s does not play this fight: %s"},
	"l_guard_off": {"zh": "%s 秒【守纪】格挡加成撤下", "en": "%s s Discipline block bonus off"},
	"l_undo": {"zh": "%s 秒 %s 被挡下，加成收回", "en": "%s s %s was stopped, bonus taken back"},
	"l_dropped": {"zh": "选好之后取下了 %s", "en": "%s taken off after the picks"},
	"m_full": {"zh": "五个质变位都满了，先放下一张", "en": "All five slots are taken; drop a card first"},
}

const CARD_TEXT := {
	"02P1": [{"zh": "整队", "en": "Dress Ranks"}, {"zh": "每战两件不同武器先后自主命中，返 3 耐力并清空这对，最多 4 次；同一件连打只等另一件。", "en": "Each fight, two different weapons' autonomous hits one after the other give 3 stamina back and clear the pair, 4 times at most; one weapon twice only waits."}],
	"02P2": [{"zh": "守纪", "en": "Discipline"}, {"zh": "军功牌旁每面不同盾给 6 开场盾，最多两面；旁边还有武器时，前 5 秒格挡 +2。", "en": "Each different shield next to the phalera gives 6 opening shield, two at most; with a weapon next to it as well, block +2 for the first 5 s."}],
	"02P3": [{"zh": "换阵", "en": "Change Formation"}, {"zh": "每战前 3 次由不同于上次的武器成功自主支付时返 2 耐力；第一件只登记，连续同件不返。", "en": "Each fight, the first 3 successful autonomous payments by another weapon than the last give 2 stamina back; the first is only noted, the same one again gives nothing."}],
	"02P4": [{"zh": "交叉掩护", "en": "Cross Cover"}, {"zh": "军功牌左右或上下两侧各有一件不同武器时，前 6 秒这两件自主直接伤害 +10%；两轴各自算，同件不叠。", "en": "With a different weapon on each side of the phalera, left and right or up and down, those two deal +10% autonomous direct damage for the first 6 s; each axis on its own, one item never twice."}],
	"02S1": [{"zh": "齐步", "en": "In Step"}, {"zh": "战前选两件贴军功牌的不同武器，各自首次自主命中 +5 直接伤害。", "en": "Before the fight, pick two different weapons touching the phalera: each one's first autonomous hit +5 direct damage."}],
	"02S2": [{"zh": "守住阵线", "en": "Hold the Line"}, {"zh": "战前选一面贴军功牌的盾，首次将扣血的直接伤害减去基础格挡的 2 倍，最多减 16，最低 0。", "en": "Before the fight, pick a shield touching the phalera: the first direct hit that would take Health loses twice its base block, 16 at most, never below 0."}],
	"02S3": [{"zh": "错开", "en": "Stagger"}, {"zh": "战前指定一把普通定时武器，初动延后 0.5 或 1 秒，首次自主实付返至多 4 耐力。", "en": "Before the fight, pick a normal timed weapon: its first fire comes 0.5 or 1 s later, and its first autonomous payment comes back, 4 at most."}],
	"02S4": [{"zh": "接力", "en": "Relay"}, {"zh": "战前指定两件不同武器的先后次序，前两次自主命中依这个次序时第二击 +8 直接伤害，否则落空。", "en": "Before the fight, set an order for two different weapons: if the first two autonomous hits follow it, the second +8 direct damage; otherwise nothing."}],
}

const LAYOUT_TEXT := {
	"line": {"zh": "横排", "en": "Line"}, "corner": {"zh": "转角", "en": "Corner"}, "off": {"zh": "错角", "en": "Off"},
	"hook": {"zh": "钩形", "en": "Hook"}, "apart": {"zh": "盾远", "en": "Shields away"}, "bare": {"zh": "无军功牌", "en": "No phalera"},
	"twin": {"zh": "双剑", "en": "Twin swords"}, "solo": {"zh": "单剑", "en": "One sword"},
}

const SCENE_TEXT := {
	"a1_line": {"zh": "横排", "en": "Line"}, "a1_corner": {"zh": "转角", "en": "Corner"}, "a1_off": {"zh": "错角", "en": "Off"},
	"a1_hook": {"zh": "钩形", "en": "Hook"}, "a1_step": {"zh": "齐步", "en": "In Step"}, "a1_hold": {"zh": "守线", "en": "Hold"},
	"a1_all": {"zh": "四张同持", "en": "All four"}, "a1_bare": {"zh": "无军功牌", "en": "No phalera"},
	"a2_pair": {"zh": "成对", "en": "Pairs"}, "a2_pair_wait": {"zh": "同件等待", "en": "One waits"},
	"a2_pair_full": {"zh": "满耐（构造）", "en": "Full (constructed)"}, "a2_swap": {"zh": "换手", "en": "Changes"},
	"a2_swap_same": {"zh": "同件连付", "en": "Same twice"}, "a2_short": {"zh": "缺耐（构造）", "en": "Short (constructed)"},
	"a2_stagger": {"zh": "错开 0.5", "en": "Stagger 0.5"}, "a2_stagger_late": {"zh": "错开 1", "en": "Stagger 1"},
	"a2_relay": {"zh": "接力", "en": "Relay"}, "a2_relay_miss": {"zh": "接力落空", "en": "Relay missed"},
	"a2_relay_aab": {"zh": "A→A→B", "en": "A→A→B"}, "a2_relay_flip": {"zh": "错开换序", "en": "Stagger flips"},
	"a2_twin": {"zh": "同时就绪", "en": "Ready at once"}, "a2_extra": {"zh": "追加（构造）", "en": "Extra (constructed)"},
	"a2_counter": {"zh": "反击（构造）", "en": "Counter (constructed)"}, "a2_cancel": {"zh": "被挡（构造）", "en": "Stopped (constructed)"},
	"a2_gear": {"zh": "换装", "en": "Gear change"}, "a2_edges": {"zh": "5/6 秒边界", "en": "5 / 6 s edges"},
}

const WHY_TEXT := {
	"no_phalera": {"zh": "没有军功牌", "en": "no phalera"},
	"none": {"zh": "没选或已不在背包", "en": "not picked or no longer on the board"},
	"not_next": {"zh": "没贴着军功牌", "en": "not touching the phalera"},
	"not_weapon": {"zh": "不是武器", "en": "not a weapon"},
	"not_shield": {"zh": "不是盾", "en": "not a shield"},
	"same": {"zh": "两次选了同一件", "en": "the same item twice"},
	"not_timed": {"zh": "不是普通定时武器", "en": "not a normal timed weapon"},
	"no_block": {"zh": "这面盾没有基础格挡", "en": "this shield has no base block"},
	"no_shield": {"zh": "军功牌旁没有盾", "en": "no shield next to the phalera"},
}

var state: Dictionary = {}
## The fight shown now ([method P07MarcusFormationPractice.play]) and its comparisons
var out: Dictionary = {}
var effect: Dictionary = {}
var compare: Array = []
var built: Dictionary = {}
var message := ""

var scene_keys: Dictionary = {}
var layout_keys: Dictionary = {}
var fight_keys: Dictionary = {}
var card_keys: Dictionary = {}
var pick_keys: Dictionary = {}
var before_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var board_view: P07MarcusFormationBoard = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _keep_left := 0
var _opened_with := "a1_line"


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func why_text(why: String) -> String:
	return UiText.pick(WHY_TEXT[why], why) if WHY_TEXT.has(why) else why


static func card_name(id: String) -> String:
	if id == K.GENERIC:
		return tx("generic")
	return "【%s】" % UiText.pick(CARD_TEXT[id][0], id) if CARD_TEXT.has(id) else id


static func card_rule(id: String) -> String:
	return UiText.pick(CARD_TEXT[id][1], "") if CARD_TEXT.has(id) else ""


static func layout_name(l: String) -> String:
	return UiText.pick(LAYOUT_TEXT[l], l) if LAYOUT_TEXT.has(l) else l


static func scene_name(s: String) -> String:
	return UiText.pick(SCENE_TEXT[s], s) if SCENE_TEXT.has(s) else s


static func n(v: int) -> String:
	var f := StatMath.to_float(v)
	return str(int(round(f))) if absf(f - round(f)) < 0.005 else ("%.2f" % f).rstrip("0").rstrip(".")


static func t_of(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


static func open(host: Node, at: String = "a1_line") -> P07MarcusFormationWindow:
	if host == null:
		return null
	var w := P07MarcusFormationWindow.new()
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
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS     # one line: the columns start right under it
	UiTheme.label(_badge, 20, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Report", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	restart_key = UiTheme.make_stone_button(tx("k_restart"), restart)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [restart_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	_opened_with = at if P.has_scene(at) else "a1_line"
	pick_scene(_opened_with)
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
## A scene: its layout, cards and picks (and its own constructed numbers, if any)
func pick_scene(s: String) -> void:
	if _closed or not P.has_scene(s):
		return
	state = P.state_of(s, int(state.get("fight", 1)))
	message = ""
	_replay()


func pick_layout(l: String) -> void:
	if _closed or not P.LAYOUTS.has(l):
		return
	if l != String(state["layout"]):
		state["before"] = String(state["layout"])
	state["layout"] = l
	_replay()


func pick_before(l: String) -> void:
	if _closed or not P.LAYOUTS.has(l):
		return
	state["before"] = l
	_replay()


func pick_fight(fight: int) -> void:
	if _closed or not P.FIGHTS.has(fight):
		return
	state["fight"] = fight
	_replay()


## Hold or drop a card (five at most)
func toggle_card(c: String) -> void:
	if _closed or not F.CARDS.has(c):
		return
	var held: Array = state["held"]
	message = ""
	if held.has(c):
		held.erase(c)
	elif held.size() >= MAX_HELD:
		message = tx("m_full")
	else:
		held.append(c)
	_replay()


## A pick: s1 / s4 [a, b] (keys), s2 / s3 a key, s3_sec a delay; an empty value clears it
func set_pick(k: String, v: Variant) -> void:
	if _closed:
		return
	if P._unset(v):
		state.erase(k)
	else:
		state[k] = (v as Array).duplicate() if v is Array else v
	_replay()


func restart() -> void:
	if _closed:
		return
	state = {}
	pick_scene(_opened_with)


func close_window() -> void:
	if _closed:
		return
	_closed = true
	if on_close.is_valid():
		on_close.call()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed


## The tune the state plays with
func tune() -> Dictionary:
	return P.tune_of(state)


func _replay() -> void:
	var tn := tune()
	var fight := int(state["fight"])
	effect = P.effect_of(String(state["scene"]), fight, tn)
	out = effect["with"]
	var row := P.row_of(String(state["scene"]))
	built = P.board_of(String(state["layout"]), fight, row.get("moves", {}), row.get("own", {}))
	for k in out.get("dropped", []):
		(built["board"] as GridInventory).remove(int((built["keys"] as Dictionary).get(k, 0)))
	compare = []
	var before := String(state.get("before", "corner"))
	for f in P.FIGHT_ORDER:
		var b := P.play(String(state["scene"]), f, P.tune_of(state, before))
		var a := out if f == fight else P.play(String(state["scene"]), f, tn)
		compare.append({"fight": f, "before": b, "after": a})
	_refresh()
#endregion


#region texts
## Item numbers by key (in the order they were placed: 1, 2, ...); the phalera has none
func numbers() -> Dictionary:
	var keys: Array = (built.get("keys", {}) as Dictionary).keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(built["keys"][a]) < int(built["keys"][b]))
	var res := {}
	var i := 1
	for k in keys:
		res[String(k)] = i
		i += 1
	return res


## "1 Short sword" for a key of the board ("" for none)
func item_label(key: String) -> String:
	if key == "":
		return tx("none")
	var nums := numbers()
	var row: Dictionary = P.LAYOUTS.get(String(state.get("layout", "line")), {})
	var def := P.items().get_def(StringName(String((row.get(key, [""]) as Array)[0])))
	var nm := Names.of(def) if def != null else key
	return "%d %s" % [int(nums.get(key, 0)), nm] if nums.has(key) else nm


func _key_of_uid(uid: int) -> String:
	for k in out.get("keys", {}):
		if int(out["keys"][k]) == uid:
			return String(k)
	return ""


func _label_of_uid(uid: int) -> String:
	return item_label(_key_of_uid(uid))


## The weapon / shield keys of the board, in number order
func keys_by(tag: StringName) -> Array[String]:
	var res: Array[String] = []
	var nums := numbers()
	var keys: Array = nums.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(nums[a]) < int(nums[b]))
	for k in keys:
		var def := F.def_of(built["board"] as GridInventory, int(built["keys"][k]))
		if def != null and (F.is_weapon(def) if tag == F.WEAPON else F.is_shield(def)):
			res.append(String(k))
	return res


func touch_line() -> String:
	var c := F.contacts(built["board"] as GridInventory)
	var cells: Array = []
	for d in F.DIRS:
		cells.append(_label_by_built(int(c["dirs"][d])))
	var diag: PackedStringArray = []
	for u in c["diag"]:
		diag.append(_label_by_built(int(u)))
	cells.append("、".join(diag) if not diag.is_empty() else tx("none"))
	return tx("touch") % cells


func _label_by_built(uid: int) -> String:
	if uid == 0:
		return tx("none")
	for k in built["keys"]:
		if int(built["keys"][k]) == uid:
			return item_label(String(k))
	return tx("none")


func slots_line() -> String:
	var parts: PackedStringArray = []
	var picks := K.picks_for(state["held"])
	for p in picks:
		parts.append(tx("slot") % [int(p["slot"]), card_name(String(p["card"]))])
	var i := picks.size()
	while i < K.SLOTS.size():
		parts.append(tx("slot") % [K.SLOTS[i], card_name(K.GENERIC)])
		i += 1
	return " · ".join(parts)


func status_line() -> String:
	return tx("status") % [scene_name(String(state["scene"])), tx("fight_%d" % int(state["fight"])), layout_name(String(state["layout"])), n(int(out["my_hp"])),
		n(int(out["foe_hp"])), n(int(out["stamina"]))]


func compare_lines() -> Array[String]:
	var res: Array[String] = []
	for row in compare:
		var b: Dictionary = row["before"]
		var a: Dictionary = row["after"]
		res.append(tx("cmp_row") % [tx("fight_%d" % int(row["fight"])), layout_name(String(state.get("before", ""))), layout_name(String(state["layout"])),
			n(P.dealt(b, 6.0)), n(P.dealt(a, 6.0)), n(P.dealt(b)), n(P.dealt(a)), n(P.taken_total(b)), n(P.taken_total(a))])
	return res


func _kind_of(t: int, key: String) -> String:
	for f in out["fires"]:
		if int(f[0]) == t and String(f[1]) == key:
			return String(f[2])
	return ""


func hit_lines() -> Array[String]:
	var rows: Array = []
	for h in out["hits"]:
		if int(h["t"]) < StatMath.from_float(HITS_UPTO):
			rows.append([int(h["t"]), 0, h])
	for x in out["skipped"]:
		if int(x[0]) < StatMath.from_float(HITS_UPTO):
			rows.append([int(x[0]), 1, {"t": int(x[0]), "key": String(x[1]), "short": String(x[2])}])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	var res: Array[String] = []
	for r in rows:
		var h: Dictionary = r[2]
		if int(r[1]) == 1:
			res.append(tx("missed") % [t_of(int(h["t"])), item_label(String(h["key"]))])
			continue
		var parts: PackedStringArray = [tx("src_base") % n(int(h["base"]))]
		if int(h["pct"]) != 0:
			parts.append(tx("src_pct") % roundi(StatMath.to_float(int(h["pct"])) * 100.0))
		for f in ["cover", "step", "relay"]:
			if int(h[f]) != 0:
				parts.append(tx("src_" + f) % n(int(h[f])))
		if bool(h["crit"]):
			parts.append(tx("src_crit"))
		if bool(h.get("undo", false)):
			parts.append(tx("src_stopped"))
		var key := String(h["key"])
		var who := item_label(key)
		match _kind_of(int(h["t"]), key):
			"extra":
				who += tx("kind_extra")
			"chain":
				who += tx("kind_chain")
		res.append(tx("hit") % [t_of(int(h["t"])), who, "、".join(parts), n(int(h["amount"]))])
	return res


func taken_lines() -> Array[String]:
	var res: Array[String] = []
	for h in out["taken"]:
		if int(h["t"]) >= StatMath.from_float(HITS_UPTO):
			break
		var parts: PackedStringArray = [tx("tk_raw") % n(int(h["raw"])), tx("tk_block") % n(int(h["block"]))]
		if int(h["shield"]) != 0:
			parts.append(tx("tk_shield") % n(int(h["shield"])))
		if int(h["hold"]) != 0:
			parts.append(tx("tk_hold") % n(int(h["hold"])))
		res.append(tx("taken") % [t_of(int(h["t"])), "、".join(parts), n(int(h["amount"]))])
	return res


func back_lines() -> Array[String]:
	var res: Array[String] = []
	for r in effect.get("rows", []):
		res.append(tx("back_row") % [t_of(int(r["t"])), card_name(String(r["card"])), n(int(r["want"])), n(int(r["got"]))])
	if res.is_empty():
		res.append(tx("back_none"))
	else:
		res.append(tx("back_sum") % [n(int(effect["want"])), n(int(effect["got"]))])
	res.append(tx("real") % [int(effect["fires"][0]), int(effect["fires"][1]), int(effect["skipped"][0]), int(effect["skipped"][1]),
		n(int(effect["stamina"][0])), n(int(effect["stamina"][1])), n(int(effect["dealt"][0])), n(int(effect["dealt"][1]))])
	return res


func log_lines() -> Array[String]:
	var res: Array[String] = []
	var plan: Dictionary = out.get("plan", {})
	for pair in [[F.S1, "s1_why"], [F.S2, "s2_why"], [F.S3, "s3_why"], [F.S4, "s4_why"]]:
		var why := String(plan.get(pair[1], ""))
		if why != "":
			res.append(tx("l_closed") % [card_name(String(pair[0])), why_text(why)])
	for k in out.get("dropped", []):
		res.append(tx("l_dropped") % item_label(String(k)))
	for l in out["lines"]:
		var d := l as Dictionary
		var t := t_of(int(d["t"]))
		match String(d["act"]):
			E.A_PAIR:
				res.append(tx("l_pair") % [t, _label_of_uid(int(d["with"])), _label_of_uid(int(d["uid"])), int(d["n"])])
			E.A_SWAP_NOTE:
				res.append(tx("l_note") % [t, _label_of_uid(int(d["uid"])), n(int(d["paid"]))])
			E.A_SWAP:
				res.append(tx("l_swap") % [t, _label_of_uid(int(d["from"])), _label_of_uid(int(d["uid"])), int(d["n"])])
			E.A_STAGGER:
				res.append(tx("l_stagger") % [_label_of_uid(int(d["uid"])), t_of(int(d["from"])), t_of(int(d["to"]))])
			E.A_STAGGER_BACK:
				res.append(tx("l_stagger_back") % [t, _label_of_uid(int(d["uid"])), n(int(d["paid"]))])
			E.A_RELAY:
				res.append(tx("l_relay") % [t, _label_of_uid(int(d["first"])), _label_of_uid(int(d["uid"])), n(int(d["add"]))])
			E.A_RELAY_MISS:
				var seen: PackedStringArray = []
				for u in d["seen"]:
					seen.append(_label_of_uid(int(u)))
				res.append(tx("l_miss") % [t, " → ".join(seen)])
			E.A_CLOSED:
				res.append(tx("l_closed") % [card_name(String(d["card"])), why_text(String(d["why"]))])
			E.A_GUARD_OFF:
				res.append(tx("l_guard_off") % t)
			E.A_UNDO:
				res.append(tx("l_undo") % [t, _label_of_uid(int(d["uid"]))])
	if res.is_empty():
		res.append(tx("log_none"))
	return res


func list_text() -> String:
	return _text_of(_list)


func report_text() -> String:
	return _text_of(_right)


static func _text_of(box: Node) -> String:
	var res: Array = []
	if box == null:
		return ""
	for nd in box.find_children("*", "", true, false):
		if nd is Label:
			res.append((nd as Label).text)
		elif nd is Button:
			res.append((nd as Button).text)
	return "\n".join(res)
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)     # wide enough for the regular face it draws unpressed, not only the bold
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	flow.add_child(b)
	return b


## The chips shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in [["s", scene_keys], ["l", layout_keys], ["f", fight_keys], ["c", card_keys], ["p", pick_keys], ["b", before_keys]]:
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func _refresh_list() -> void:
	_clear(_list)
	for d in [scene_keys, layout_keys, fight_keys, card_keys, pick_keys, before_keys]:
		d.clear()
	_line_in(_list, tx("g_layout"), 17, GOLD)
	var lf := _flow(_list, "Layouts")
	for l in P.LAYOUT_ORDER:
		var ly := l
		layout_keys[l] = _chip(lf, layout_name(l), l == String(state["layout"]), func(): pick_layout(ly))
	board_view = P07MarcusFormationBoard.new()
	_list.add_child(board_view)
	var marks: Array = []
	var nums := {}
	var by_key := numbers()
	for k in by_key:
		nums[int(built["keys"][k])] = by_key[k]
	for k in ["s1", "s4"]:
		for key in state.get(k, []):
			marks.append(int((built["keys"] as Dictionary).get(key, 0)))
	for k in ["s2", "s3"]:
		if state.has(k):
			marks.append(int((built["keys"] as Dictionary).get(state[k], 0)))
	board_view.show_board(built, nums, marks)
	_line_in(_list, tx("legend"), 13, DIM)
	_line_in(_list, touch_line(), 14, INK)
	_line_in(_list, tx("g_fight"), 17, GOLD)
	var ff := _flow(_list, "Fights")
	for f in P.FIGHT_ORDER:
		var fi := f
		fight_keys[f] = _chip(ff, tx("fight_%d" % f), f == int(state["fight"]), func(): pick_fight(fi))
	_line_in(_list, tx("g_held"), 17, GOLD)
	var cf := _flow(_list, "Cards")
	for c in F.CARDS:
		var cid := c
		card_keys[c] = _chip(cf, card_name(c), (state["held"] as Array).has(c), func(): toggle_card(cid))
	_line_in(_list, slots_line(), 13, DIM)
	_picks()
	_line_in(_list, tx("g_before"), 17, GOLD)
	var bf := _flow(_list, "Before")
	for l in P.LAYOUT_ORDER:
		if l == String(state["layout"]):
			continue
		var ly := l
		before_keys[l] = _chip(bf, layout_name(l), l == String(state.get("before", "")), func(): pick_before(ly))
	for group in [[tx("g_scene"), P.A1_SCENES, "SceneA1"], [tx("g_order"), P.A2_SCENES, "SceneA2"]]:
		_line_in(_list, String(group[0]), 17, GOLD)
		var sf := _flow(_list, String(group[2]))
		for s in group[1]:
			var sc := String(s)
			scene_keys[sc] = _chip(sf, scene_name(sc), sc == String(state["scene"]), func(): pick_scene(sc))
	for c in F.CARDS:
		if (state["held"] as Array).has(c):
			_line_in(_list, "%s %s" % [card_name(c), card_rule(c)], 13, DIM)


## The before-fight cards' picks (only for the held ones)
func _picks() -> void:
	var held: Array = state["held"]
	var weapons := keys_by(F.WEAPON)
	if held.has(F.S1):
		_line_in(_list, tx("g_s1"), 15, GOLD)
		var fl := _flow(_list, "PickS1")
		_pick_chip(fl, "s1:-", tx("k_unset"), not state.has("s1"), "s1", [])
		for i in weapons.size():
			for j in range(i + 1, weapons.size()):
				var pair := [weapons[i], weapons[j]]
				var on: bool = state.has("s1") and (state["s1"] as Array).has(pair[0]) and (state["s1"] as Array).has(pair[1])
				_pick_chip(fl, "s1:%s+%s" % pair, "%s + %s" % [item_label(pair[0]), item_label(pair[1])], on, "s1", pair)
	if held.has(F.S2):
		_line_in(_list, tx("g_s2"), 15, GOLD)
		var fl := _flow(_list, "PickS2")
		_pick_chip(fl, "s2:-", tx("k_unset"), not state.has("s2"), "s2", "")
		for k in keys_by(F.SHIELD):
			_pick_chip(fl, "s2:" + k, item_label(k), String(state.get("s2", "")) == k, "s2", k)
	if held.has(F.S3):
		_line_in(_list, tx("g_s3"), 15, GOLD)
		var fl := _flow(_list, "PickS3")
		_pick_chip(fl, "s3:-", tx("k_unset"), not state.has("s3"), "s3", "")
		for k in weapons:
			_pick_chip(fl, "s3:" + k, item_label(k), String(state.get("s3", "")) == k, "s3", k)
		for sec in F.S3_DELAYS:
			var on := is_equal_approx(float(state.get("s3_sec", F.S3_DELAYS[0])), sec)
			_pick_chip(fl, "sec:%s" % sec, tx("sec") % str(sec), on, "s3_sec", sec)
	if held.has(F.S4):
		_line_in(_list, tx("g_s4"), 15, GOLD)
		var fl := _flow(_list, "PickS4")
		_pick_chip(fl, "s4:-", tx("k_unset"), not state.has("s4"), "s4", [])
		for a in weapons:
			for b in weapons:
				if a == b:
					continue
				var pair := [a, b]
				var on: bool = state.get("s4", []) == pair
				_pick_chip(fl, "s4:%s>%s" % pair, "%s → %s" % [item_label(a), item_label(b)], on, "s4", pair)


func _pick_chip(fl: HFlowContainer, id: String, text: String, on: bool, k: String, v: Variant) -> void:
	pick_keys[id] = _chip(fl, text, on, func(): set_pick(k, v))


## The report's sections in the order shown: an order scene puts the stamina and the cards' record first
func sections() -> Array[String]:
	if String(P.row_of(String(state["scene"])).get("group", "")) == P.GROUP_A2:
		return ["g_back", "g_log", "g_hits", "g_taken", "g_cmp"]
	return ["g_cmp", "g_hits", "g_taken", "g_back", "g_log"]


func _refresh_right() -> void:
	_clear(_right)
	_line_in(_right, status_line(), 16, INK)
	if message != "":
		_line_in(_right, message, 16, GOLD)
	for g in sections():
		_line_in(_right, tx(g), 17, GOLD)
		var rows: Array[String] = []
		match g:
			"g_cmp":
				rows = compare_lines()
			"g_hits":
				rows = hit_lines()
			"g_taken":
				rows = taken_lines()
			"g_back":
				rows = back_lines()
			"g_log":
				rows = log_lines()
		for s in rows:
			_line_in(_right, s, 14, DIM if g == "g_log" else INK)


func _refresh() -> void:
	if _list == null or out.is_empty():
		return
	_keep_left = (_list.get_parent() as ScrollContainer).scroll_vertical
	var focused := ""
	var keys := chips()
	for k in keys:
		if (keys[k] as Control).has_focus():
			focused = String(k)
	_refresh_list()
	_refresh_right()
	keys = chips()
	if focused != "" and keys.has(focused) and is_inside_tree():
		(keys[focused] as Control).grab_focus()
	(_right.get_parent() as ScrollContainer).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	(_list.get_parent() as ScrollContainer).scroll_vertical = _keep_left
#endregion
