## P07-L2-14 the shared chances practice window: what each action pays, rests, and the normal upgrade's seven
## character cards, with the whole operation history. Marked "practice only".
## Left: the encounter (face E1 or E2, challenge again, walk off), the page's actions (greyed with their reason) and
## the confirm panel (confirm, withdraw), taking and tidying, the fight's end and the ransom (haggle with or without a
## deal), the checks (the same confirm again, one from an older page, the next write fails), rest (a new rest, the same
## rest again, a cancelled rest), the normal upgrade (open the next one, the seven cards with their previews and three
## normal cards, skip, the same pick again), and map, faith, save, read back, a new run, an old save.
## Right: Wits and the encounter, the copies, every upgrade with its id and before / after, the two records, the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) withdraws a pending choice first, then closes the window.
## Nothing is saved outside the window. Opened by tools/p07/p07_action_ledger.gd and tests.
class_name P07ActionLedgerWindow
extends Window

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")
const PAGE_ACTS: Array[String] = [L.A_FREE, L.A_SLIP, L.A_CHAOS, L.A_FIGHT, L.A_FEINT, L.A_AMBUSH, L.A_STEAL]
const HIST_MAX := 16

const TEXT := {
	"title": {"zh": "随机应变 · 留一手与休息补次（演练）", "en": "Wits · keep one back and rests (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 敌人、偷取结果与升级都是样本", "en": "Practice only, no real run · enemies, steal results and upgrades are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_enc": {"zh": "接敌", "en": "Encounter"},
	"k_e": {"zh": "面对 %s", "en": "Face %s"},
	"k_again": {"zh": "再次挑战", "en": "Challenge again"},
	"k_off": {"zh": "走开", "en": "Walk off"},
	"g_page": {"zh": "战前选择", "en": "Before the fight"},
	"k_act": {"zh": "%s（%s）", "en": "%s (%s)"},
	"free": {"zh": "免费", "en": "free"},
	"cost": {"zh": "耗 %d 次", "en": "%d Wits"},
	"greyed": {"zh": "%s：%s", "en": "%s: %s"},
	"g_confirm": {"zh": "确认：%s", "en": "Confirm: %s"},
	"cf_cost": {"zh": "代价：%s（随机应变 %d → %d）", "en": "Cost: %s (Wits %d → %d)"},
	"cf_free": {"zh": "代价：不耗次数", "en": "Cost: no Wits"},
	"k_yes": {"zh": "确认", "en": "Confirm"},
	"k_no": {"zh": "撤回", "en": "Withdraw"},
	"g_after": {"zh": "之后", "en": "After"},
	"k_take": {"zh": "拿走", "en": "Take it"},
	"k_tidy": {"zh": "整理完", "en": "Done tidying"},
	"k_drop": {"zh": "丢掉 %s", "en": "Drop %s"},
	"k_won": {"zh": "打赢", "en": "Won"},
	"k_lost": {"zh": "落败", "en": "Lost"},
	"k_deal": {"zh": "讨价成交", "en": "Haggle: deal"},
	"k_nodeal": {"zh": "讨价未成交", "en": "Haggle: no deal"},
	"k_settle": {"zh": "求饶了结", "en": "Settle the ransom"},
	"g_check": {"zh": "重复与失败", "en": "Repeats and failures"},
	"k_same": {"zh": "同一确认再发", "en": "Same confirm again"},
	"k_old": {"zh": "旧页确认", "en": "Confirm from an older page"},
	"k_fail": {"zh": "下次写入失败", "en": "Next write fails"},
	"g_rest": {"zh": "休息", "en": "Rest"},
	"k_rest": {"zh": "休息", "en": "Rest"},
	"k_rest_again": {"zh": "同一休息再回调", "en": "Same rest again"},
	"k_rest_cancel": {"zh": "取消休息", "en": "Cancel a rest"},
	"g_up": {"zh": "普通升级", "en": "Normal upgrade"},
	"k_up": {"zh": "升一级", "en": "Level up"},
	"k_skip": {"zh": "跳过", "en": "Skip"},
	"k_pick_again": {"zh": "同一选择再发", "en": "Same pick again"},
	"up_open": {"zh": "%s：选一张（角色牌与普通牌合选一张）", "en": "%s: take one (character and normal cards together)"},
	"generic": {"zh": "普通牌", "en": "Normal cards"},
	"g_tools": {"zh": "其他", "en": "Other"},
	"k_map": {"zh": "换图", "en": "Next map"},
	"k_faith": {"zh": "改信", "en": "Change faith"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读档", "en": "Load"},
	"k_new": {"zh": "新一趟", "en": "New run"},
	"k_old_save": {"zh": "旧档（剩 1 次）", "en": "Old save (1 left)"},
	"status": {"zh": "%s · 遭遇 %d · %s · 地图 %s · 信仰 %s", "en": "%s · encounter %d · %s · map %s · faith %s"},
	"no_faith": {"zh": "无", "en": "none"},
	"g_counts": {"zh": "角色牌份数", "en": "Character cards held"},
	"g_ups": {"zh": "升级记录", "en": "Upgrades"},
	"up_line": {"zh": "%s · %s%s", "en": "%s · %s%s"},
	"up_change": {"zh": "（%d/%d → %d/%d）", "en": " (%d/%d → %d/%d)"},
	"st_open": {"zh": "待选", "en": "open"},
	"st_picked": {"zh": "选了 %s", "en": "took %s"},
	"st_skipped": {"zh": "跳过", "en": "skipped"},
	"g_records": {"zh": "两类记录", "en": "The two records"},
	"rec_enemy": {"zh": "敌人 %s：已偷 %d 手，失去 %s%s", "en": "Enemy %s: %d hands stolen, lost %s%s"},
	"rec_empty": {"zh": "，已知没东西", "en": ", known empty"},
	"rec_enc": {"zh": "本次接敌：已偷 %d 件，%d 格，逃跑尝试 %d 次，下一手第 %d 手", "en": "This encounter: %d stolen, %d cells, %d tries, next hand %d"},
	"g_hist": {"zh": "操作历史", "en": "History"},
	"none": {"zh": "无", "en": "none"},
	"m_ok": {"zh": "完成", "en": "Done"},
	"m_no": {"zh": "不行：%s", "en": "Not possible: %s"},
	"m_replay": {"zh": "同一请求，结果不变：%s", "en": "Same request, same result: %s"},
	"m_saved": {"zh": "已存档", "en": "Saved"},
	"m_fail_on": {"zh": "下次写入会失败", "en": "The next write will fail"},
	"x_no_up": {"zh": "没有待选的升级", "en": "no open upgrade"},
	"x_no_save": {"zh": "还没存档", "en": "nothing saved"},
	"x_no_item": {"zh": "没带东西", "en": "nothing carried"},
	"o_battle": {"zh": "开战", "en": "into the fight"},
	"o_stay": {"zh": "留在原点", "en": "stays on the point"},
	"o_pick": {"zh": "偷到了，选物", "en": "landed, pick"},
	"o_forced": {"zh": "失手，只能迎战", "en": "caught, must fight"},
	"o_deal": {"zh": "成交", "en": "deal"},
	"h_enter": {"zh": "接敌 #%d：%s", "en": "Encounter #%d: %s"},
	"h_act": {"zh": "#%d %s：%s，付 %d，%d/%d", "en": "#%d %s: %s, paid %d, %d/%d"},
	"h_empty": {"zh": "#%d 偷取：没有能偷的，不付", "en": "#%d steal: nothing to take, nothing paid"},
	"h_took": {"zh": "#%d 拿走", "en": "#%d took it"},
	"h_tidied": {"zh": "#%d 整理完回原页", "en": "#%d tidied, back on the page"},
	"h_drop": {"zh": "#%d 丢掉 %s（不退）", "en": "#%d dropped %s (nothing back)"},
	"h_won": {"zh": "#%d 打赢，敌人记录清掉", "en": "#%d won, enemy record cleared"},
	"h_lost": {"zh": "#%d 落败求饶", "en": "#%d lost, begging"},
	"h_ransom_done": {"zh": "#%d 求饶了结", "en": "#%d ransom settled"},
	"h_walk_off": {"zh": "#%d 走开，敌人仍在", "en": "#%d walked off, the enemy stays"},
	"h_withdraw": {"zh": "#%d 撤回 %s，不付", "en": "#%d withdrew %s, nothing paid"},
	"h_rest": {"zh": "休息 %s：+%d，%d/%d", "en": "Rest %s: +%d, %d/%d"},
	"h_up": {"zh": "升级 %s 开出 %d 张角色牌", "en": "Upgrade %s shows %d character cards"},
	"h_pick": {"zh": "升级 %s 选了 %s，%d/%d", "en": "Upgrade %s took %s, %d/%d"},
	"h_skip": {"zh": "升级 %s 跳过", "en": "Upgrade %s skipped"},
	"h_switch_map": {"zh": "换图 → %s", "en": "Map → %s"},
	"h_switch_faith": {"zh": "改信 → %s", "en": "Faith → %s"},
	"h_new_run": {"zh": "新一趟 %s：3/3", "en": "New run %s: 3/3"},
	"h_old_save": {"zh": "旧档读入：剩 %d 次，不补满", "en": "Old save: %d left, not topped up"},
	"stage_none": {"zh": "未接敌", "en": "no encounter"}, "stage_arrive": {"zh": "初到", "en": "arrived"},
	"stage_pick": {"zh": "选物中", "en": "picking"}, "stage_tidy": {"zh": "整理中", "en": "tidying"},
	"stage_back": {"zh": "回原页", "en": "back on the page"}, "stage_forced": {"zh": "强制迎战", "en": "caught"},
	"stage_done": {"zh": "已结束", "en": "over"}, "stage_ransom": {"zh": "落败求饶", "en": "begging"},
	"a_ambush": {"zh": "偷袭", "en": "Ambush"}, "a_steal": {"zh": "偷取", "en": "Steal"}, "a_slip": {"zh": "溜走", "en": "Slip away"},
	"a_free": {"zh": "逃跑", "en": "Flee"}, "a_flee": {"zh": "逃跑", "en": "Flee"}, "a_chaos": {"zh": "趁乱脱身", "en": "Vanish in the Fuss"},
	"a_fight": {"zh": "开战", "en": "Fight"}, "a_feint": {"zh": "假退迎战", "en": "Fight, feint back"}, "a_haggle": {"zh": "讨价", "en": "Haggle"},
}

var practice: P07ActionLedgerPractice = null
var message := ""
var enc_keys: Dictionary = {}
var act_keys: Dictionary = {}
var confirm_keys: Dictionary = {}
var stage_keys: Dictionary = {}
var check_keys: Dictionary = {}
var rest_keys: Dictionary = {}
var up_keys: Dictionary = {}
var tool_keys: Dictionary = {}
var restart_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _follow := 0
var _reveal_at: Control = null


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


static func why_text(why: String) -> String:
	if TEXT.has("x_" + why):
		return tx("x_" + why)
	if C.REASONS.has(why):
		return C.text(why, lang())
	return L.text(why, lang())


static func act_name(act: String) -> String:
	return tx("a_" + act)


static func item_name(key: String) -> String:
	var d := P.item_def(key)
	return Names.of(d, UiText.lang) if d != null else key


static func card_name(card: String) -> String:
	if C.CARDS.has(card):
		return C.name_of(card, lang())
	var path := "res://data/run_buffs/%s.tres" % card
	var d: Resource = load(path) if ResourceLoader.exists(path) else null
	return Names.of(d, UiText.lang) if d != null else card


static func open(host: Node) -> P07ActionLedgerWindow:
	if host == null:
		return null
	var w := P07ActionLedgerWindow.new()
	host.add_child(w)
	w.start()
	return w


func start() -> void:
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
	_badge.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
	restart()
	var available := Vector2(get_parent().get_viewport().get_visible_rect().size)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bg.add_child(sc)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	return box


#region actions
func restart() -> void:
	if _closed:
		return
	practice = P.open()
	message = ""
	_refresh()


## Show the result of a practice step
func _did(step: Dictionary) -> Dictionary:
	message = _result_text(step)
	_refresh()
	return step


func _result_text(step: Dictionary) -> String:
	var res: Dictionary = step.get("res", {})
	if bool(res.get("replay", false)):
		var o := String(res.get("outcome", ""))
		var what := tx("o_" + o) if o != "" and TEXT.has("o_" + o) else (card_name(String(res.get("pick", ""))) if res.has("pick") else tx("m_ok"))
		return tx("m_replay") % what
	if not bool(step.get("ok", false)):
		return tx("m_no") % why_text(String(step.get("why", "")))
	var out := String(res.get("outcome", ""))
	if out != "" and TEXT.has("o_" + out):
		return "%s：%s" % [act_name(String(res.get("act", ""))), tx("o_" + out)] if UiText.lang != "en" else "%s: %s" % [act_name(String(res.get("act", ""))), tx("o_" + out)]
	return tx("m_ok")


func face(which: String) -> Dictionary:
	return _did(practice.enter(which))


func again_now() -> Dictionary:
	return _did(practice.rechallenge())


func off_now() -> Dictionary:
	return _did(practice.walk_off())


func choose(act: String) -> Dictionary:
	return _did(practice.select(act))


func confirm() -> Dictionary:
	return _did(practice.confirm())


func withdraw() -> Dictionary:
	return _did(practice.withdraw())


func take_now() -> Dictionary:
	return _did(practice.take())


func tidy_now() -> Dictionary:
	return _did(practice.tidy())


func drop_now() -> Dictionary:
	return _did(practice.drop())


func won_now() -> Dictionary:
	return _did(practice.won())


func lost_now() -> Dictionary:
	return _did(practice.lost())


func haggle_now(deal: bool) -> Dictionary:
	return _did(practice.haggle(deal))


func settle_now() -> Dictionary:
	return _did(practice.ransom_done())


func resend_same() -> Dictionary:
	return _did(practice.resend_same())


func resend_old() -> Dictionary:
	return _did(practice.resend_old())


func toggle_fail() -> void:
	practice.toggle_fail()
	message = tx("m_fail_on") if practice.fail_next else tx("m_ok")
	_refresh()


func rest_now() -> Dictionary:
	return _did(practice.rest())


func rest_again() -> Dictionary:
	return _did(practice.rest_again())


func rest_cancel() -> Dictionary:
	return _did(practice.rest_cancel())


func level_up() -> Dictionary:
	return _did(practice.level_up())


func pick(card: String) -> Dictionary:
	return _did(practice.pick(card))


func pick_again() -> Dictionary:
	return _did(practice.pick_again())


func skip_now() -> Dictionary:
	return _did(practice.skip())


func map_now() -> Dictionary:
	return _did(practice.switch_map())


func faith_now() -> Dictionary:
	return _did(practice.switch_faith())


func save_now() -> void:
	practice.save()
	message = tx("m_saved")
	_refresh()


func load_now() -> Dictionary:
	return _did(practice.load_saved())


func new_run() -> Dictionary:
	return _did(practice.new_run())


func old_save() -> Dictionary:
	return _did(practice.old_save(1))


func go_back() -> void:
	if String(L.enc(practice.s)["sel"]) != "":
		withdraw()
		return
	close_window()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		set_input_as_handled()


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
#endregion


#region texts
static func act_key_text(act: String) -> String:
	var cost := int(L.COST.get(act, 0))
	return tx("k_act") % [act_name(act), tx("free") if cost == 0 else tx("cost") % cost]


func confirm_lines() -> Array[String]:
	var res: Array[String] = []
	var s := practice.s
	var act := String(L.enc(s)["sel"])
	if act == "":
		return res
	res.append(tx("g_confirm") % act_name(act))
	var cost := int(L.COST.get(act, 0))
	if cost > 0:
		res.append(tx("cf_cost") % [tx("cost") % cost, int(s["left"]), int(s["left"]) - cost])
	else:
		res.append(tx("cf_free"))
	return res


func status_lines() -> Array[String]:
	var s := practice.s
	var e := L.enc(s)
	var f := String(s.get("faith", ""))
	return [tx("status") % [L.text("chances", lang()) % [int(s["left"]), int(s["cap"])], int(e["no"]),
		tx("stage_" + String(e["stage"])), String(s.get("map", "")), f if f != "" else tx("no_faith")]]


func count_line() -> String:
	var bits: Array[String] = []
	for card in C.CARDS:
		bits.append("%s %d" % [C.name_of(card, lang()), C.copies(practice.s, card)])
	return " · ".join(bits)


func up_lines() -> Array[String]:
	var res: Array[String] = []
	for u in C.snapshot(practice.s)["ups"]:
		var st := String(u["state"])
		var what := tx("st_open") if st == C.UP_OPEN else (tx("st_skipped") if st == C.UP_SKIPPED else tx("st_picked") % card_name(String(u["pick"])))
		var change := ""
		if st == C.UP_PICKED:
			var b: Dictionary = u["before"]
			var a: Dictionary = u["after"]
			change = tx("up_change") % [int(b["left"]), int(b["cap"]), int(a["left"]), int(a["cap"])]
		res.append(tx("up_line") % [String(u["id"]), what, change])
	return res


func record_lines() -> Array[String]:
	var res: Array[String] = []
	var s := practice.s
	for which in ["E1", "E2"]:
		var foe := L.enemy(s, practice.enemy_key(which))
		if foe.is_empty():
			continue
		var lost_items: Array[String] = []
		for k in foe.get("taken", []):
			lost_items.append(item_name(String(k)))
		res.append(tx("rec_enemy") % [which, int(foe.get("hands", 0)), ("、" if UiText.lang != "en" else ", ").join(lost_items) if not lost_items.is_empty() else tx("none"),
			tx("rec_empty") if bool(foe.get("known_empty", false)) else ""])
	var e := L.enc(s)
	if String(e["stage"]) != L.ST_NONE:
		res.append(tx("rec_enc") % [int(e["stolen"]), int(e["cells"]), (e["tried"] as Array).size(), L.next_hand(s)])
	return res


static func hist_line(h: Array) -> String:
	var tag := String(h[0])
	match tag:
		"enter":
			return tx("h_enter") % [int(h[1]), String(h[2]).get_slice(":", 3)]
		"empty", "took", "tidied", "won", "lost", "ransom_done", "walk_off":
			return tx("h_" + tag) % int(h[1])
		"drop":
			return tx("h_drop") % [int(h[1]), item_name(String(h[2]))]
		"withdraw":
			return tx("h_withdraw") % [int(h[1]), act_name(String(h[2]))]
		"rest":
			return tx("h_rest") % [String(h[1]), int(h[2]), int(h[3]), int(h[4])]
		"up":
			return tx("h_up") % [String(h[1]), int(h[3])]
		"pick":
			return tx("h_pick") % [String(h[1]), card_name(String(h[2])), int(h[3]), int(h[4])]
		"skip":
			return tx("h_skip") % String(h[1])
		"switch":
			var to := String(h[2])
			return tx("h_switch_" + String(h[1])) % (to if to != "" else tx("no_faith"))
		"new_run":
			return tx("h_new_run") % String(h[1])
		"old_save":
			return tx("h_old_save") % int(h[1])
	if L.ACTS.has(tag):
		var out := String(h[3])
		return tx("h_act") % [int(h[1]), act_name(tag), tx("o_" + out) if TEXT.has("o_" + out) else out, int(h[2]), int(h[4]), int(h[5])]
	return tag


func hist_lines() -> Array[String]:
	var res: Array[String] = []
	var all: Array = practice.s["hist"]
	var from := maxi(0, all.size() - HIST_MAX)
	for i in range(from, all.size()):
		res.append("%d. %s" % [i + 1, hist_line(all[i])])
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


#region drawing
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


func _chip(flow: HFlowContainer, text: String, cb: Callable, disabled: bool = false, on: bool = false) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	b.disabled = disabled
	flow.add_child(b)
	return b


func _all_keys() -> Array:
	return [["e", enc_keys], ["a", act_keys], ["q", confirm_keys], ["g", stage_keys], ["c", check_keys], ["r", rest_keys],
		["u", up_keys], ["t", tool_keys]]


## The keys shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in _all_keys():
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func _enc_group() -> void:
	var s := practice.s
	_line_in(_list, tx("g_enc"), 17, GOLD)
	var f := _flow(_list, "Enc")
	var st := L.stage(s)
	var can_enter := st == L.ST_NONE
	for which in ["E1", "E2"]:
		enc_keys[which] = _chip(f, tx("k_e") % which, face.bind(which), not can_enter)
	var stay := st == L.ST_DONE and String(L.enc(s)["outcome"]) == L.O_STAY
	enc_keys["again"] = _chip(f, tx("k_again"), again_now, not stay)
	enc_keys["off"] = _chip(f, tx("k_off"), off_now, not stay)


func _page_group() -> void:
	var s := practice.s
	if L.stage(s) == L.ST_NONE:
		return
	_line_in(_list, tx("g_page"), 17, GOLD)
	_line_in(_list, L.text("chances", lang()) % [int(s["left"]), int(s["cap"])], 15, INK)
	var f := _flow(_list, "Page")
	var greyed: Array[String] = []
	var sel := String(L.enc(s)["sel"])
	for act in PAGE_ACTS:
		var why := L.why_not(s, act)
		act_keys[act] = _chip(f, act_key_text(act), choose.bind(act), why != L.X_OK or sel != "", sel == act)
		if why != L.X_OK and why != L.X_ENDED:
			greyed.append(tx("greyed") % [act_name(act), why_text(why)])
	for line in greyed:
		_line_in(_list, line, 13, DIM)
	if sel != "":
		for line in confirm_lines():
			_line_in(_list, line, 15, WARN if line == confirm_lines()[0] else INK)
		var q := _flow(_list, "Confirm")
		confirm_keys["yes"] = _chip(q, tx("k_yes"), confirm)
		confirm_keys["no"] = _chip(q, tx("k_no"), withdraw)
		_reveal_at = q


func _after_group() -> void:
	var s := practice.s
	var st := L.stage(s)
	var e := L.enc(s)
	var show_drop := st in [L.ST_TIDY, L.ST_BACK, L.ST_FORCED] and not practice.carried.is_empty()
	var fight := st == L.ST_DONE and String(e["outcome"]) == L.O_BATTLE
	if not (st in [L.ST_PICK, L.ST_TIDY, L.ST_RANSOM] or show_drop or fight):
		return
	_line_in(_list, tx("g_after"), 17, GOLD)
	var f := _flow(_list, "After")
	if st == L.ST_PICK:
		stage_keys["take"] = _chip(f, tx("k_take"), take_now)
	if st == L.ST_TIDY:
		stage_keys["tidy"] = _chip(f, tx("k_tidy"), tidy_now)
	if show_drop:
		stage_keys["drop"] = _chip(f, tx("k_drop") % item_name(String(practice.carried.back())), drop_now)
	if fight:
		stage_keys["won"] = _chip(f, tx("k_won"), won_now)
		stage_keys["lost"] = _chip(f, tx("k_lost"), lost_now)
	if st == L.ST_RANSOM:
		var why := L.why_not(s, L.A_HAGGLE)
		stage_keys["deal"] = _chip(f, tx("k_deal"), haggle_now.bind(true), why != L.X_OK)
		stage_keys["nodeal"] = _chip(f, tx("k_nodeal"), haggle_now.bind(false))
		stage_keys["settle"] = _chip(f, tx("k_settle"), settle_now)
		if why != L.X_OK:
			_line_in(_list, tx("greyed") % [tx("k_deal"), why_text(why)], 13, DIM)
	_reveal_at = f


func _check_group() -> void:
	_line_in(_list, tx("g_check"), 17, GOLD)
	var f := _flow(_list, "Check")
	var none := practice.last_q.is_empty()
	check_keys["same"] = _chip(f, tx("k_same"), resend_same, none)
	check_keys["old"] = _chip(f, tx("k_old"), resend_old, none)
	check_keys["fail"] = _chip(f, tx("k_fail"), toggle_fail, false, practice.fail_next)


func _rest_group() -> void:
	_line_in(_list, tx("g_rest"), 17, GOLD)
	var f := _flow(_list, "Rest")
	rest_keys["rest"] = _chip(f, tx("k_rest"), rest_now)
	rest_keys["again"] = _chip(f, tx("k_rest_again"), rest_again, practice.last_rest == "")
	rest_keys["cancel"] = _chip(f, tx("k_rest_cancel"), rest_cancel)


func _up_group() -> void:
	var s := practice.s
	_line_in(_list, tx("g_up"), 17, GOLD)
	var id := practice.open_up_id()
	var f := _flow(_list, "Up")
	up_keys["up"] = _chip(f, tx("k_up"), level_up, id != "")
	up_keys["again"] = _chip(f, tx("k_pick_again"), pick_again, (s["up_order"] as Array).is_empty())
	if id == "":
		return
	var rec: Dictionary = (s["ups"] as Dictionary)[id]
	_line_in(_list, tx("up_open") % id, 15, WARN)
	var ctx := practice.ctx()
	for card in rec["offer"]:
		var cf := _flow(_list, "Card_" + String(card))
		up_keys[String(card)] = _chip(cf, C.name_of(String(card), lang()), pick.bind(String(card)))
		_line_in(_list, C.preview_text(s, String(card), lang(), ctx), 13, INK)
	_line_in(_list, C.text("sample", lang()), 13, DIM)
	_line_in(_list, tx("generic"), 15, INK)
	var gf := _flow(_list, "Generic")
	for g in rec["generic"]:
		up_keys[String(g)] = _chip(gf, card_name(String(g)), pick.bind(String(g)))
	var sk := _flow(_list, "Skip")
	up_keys["skip"] = _chip(sk, tx("k_skip"), skip_now)
	_reveal_at = sk


func _tool_group() -> void:
	_line_in(_list, tx("g_tools"), 17, GOLD)
	var f := _flow(_list, "Tools")
	tool_keys["map"] = _chip(f, tx("k_map"), map_now)
	tool_keys["faith"] = _chip(f, tx("k_faith"), faith_now)
	tool_keys["save"] = _chip(f, tx("k_save"), save_now)
	tool_keys["load"] = _chip(f, tx("k_load"), load_now, practice.saved == "")
	tool_keys["new"] = _chip(f, tx("k_new"), new_run)
	tool_keys["old"] = _chip(f, tx("k_old_save"), old_save)


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	_reveal_at = null
	_enc_group()
	_page_group()
	_after_group()
	_up_group()
	_rest_group()
	_check_group()
	_tool_group()


func _refresh_right() -> void:
	_clear(_right)
	if message != "":
		_line_in(_right, message, 17, GOLD)
	for line in status_lines():
		_line_in(_right, line, 15, INK)
	_line_in(_right, tx("g_counts"), 17, GOLD)
	_line_in(_right, count_line(), 13, INK)
	var ups := up_lines()
	if not ups.is_empty():
		_line_in(_right, tx("g_ups"), 17, GOLD)
		for line in ups:
			_line_in(_right, line, 13, INK)
	var recs := record_lines()
	if not recs.is_empty():
		_line_in(_right, tx("g_records"), 17, GOLD)
		for line in recs:
			_line_in(_right, line, 13, INK)
	var hist := hist_lines()
	if not hist.is_empty():
		_line_in(_right, tx("g_hist"), 17, GOLD)
		for line in hist:
			_line_in(_right, line, 13, DIM)


func _refresh() -> void:
	if _closed or _list == null:
		return
	var keys := chips()
	var focused := ""
	for k in keys:
		var b := keys[k] as Control
		if is_instance_valid(b) and b.has_focus():
			focused = k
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
	var sc := _list.get_parent() as ScrollContainer
	if _reveal_at != null and is_instance_valid(_reveal_at):
		sc.ensure_control_visible(_reveal_at)
#endregion
