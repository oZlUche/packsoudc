## P07-L2-13 the "escape at a fixed battle point, or what else" practice window. Marked "practice only".
## Left: the hero (Andreus or Marcus), the cards held (01S4, 01S5, 01S3), copies of 踩点, sample switches (an enemy
## with nothing on it, a fight that cannot start, a hidden enemy, a narrow page); the page's choices from
## [P07ActionChoice] (greyed with their reason; a narrow page folds the act group into one 「行动」 menu); the confirm
## panel (what it costs, the chance, where it leads, the line under a leave choice) with confirm and cancel; the item
## a theft landed on (take it), tidying (drop, done), the map after an escape (challenge again, walk to A or B, back
## to E), the observation (look at 1/2/3 for free, then pay), the same confirm sent again or from an older page,
## another enemy, save, read back, undo, sample routes.
## Right: the encounter, the enemy, the last result, every choice on the page and why not, the next hand, what is
## carried, the history.
## Keys: [Start over], [Back]; the pad's back (ui_cancel) closes the confirm panel, then the act menu, then the look,
## then the window. Nothing is saved outside the window. Opened by tools/p07/p07_action_choice.gd and tests.
class_name P07ActionChoiceWindow
extends Window

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 560, 586)
const REPORT_RECT := Rect2(606, 60, 552, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const WARN := Color("e89a6a")

const CARDS: Array[String] = ["01S4", "01S5", "01S3"]
const ROLES: Array[String] = ["andreus", "marcus"]
const OPTS: Array[String] = ["empty", "blocked", "hidden", "narrow"]
const ROUTE_KEYS: Array[String] = ["first", "observe", "caught", "stay", "marcus", "marcus_fail", "empty"]
const CAUGHT_SEED := 20261217

const TEXT := {
	"title": {"zh": "固定战点 · 逃跑与行动选择（演练）", "en": "Fixed battle point · flee or act (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 地图、敌人、物品落点与倒计时为样本", "en": "Practice only, no real run · the map, enemy, item draws and countdown are samples"},
	"k_restart": {"zh": "重新开始", "en": "Start over"},
	"k_back": {"zh": "返回", "en": "Back"},
	"g_hero": {"zh": "角色与持牌", "en": "Hero and cards"},
	"role_andreus": {"zh": "安德烈乌斯", "en": "Andreus"},
	"role_marcus": {"zh": "马库斯", "en": "Marcus"},
	"card_01S4": {"zh": "01S4 假退", "en": "01S4 Feint back"},
	"card_01S5": {"zh": "01S5 趁乱脱身", "en": "01S5 Vanish in the Fuss"},
	"card_01S3": {"zh": "01S3 探头", "en": "01S3 Peek"},
	"tread": {"zh": "踩点 %d 份", "en": "Scouted %d"},
	"opt_empty": {"zh": "敌人身上没东西", "en": "Enemy carries nothing"},
	"opt_blocked": {"zh": "不能开战", "en": "Fight blocked"},
	"opt_hidden": {"zh": "隐藏敌情", "en": "Enemy hidden"},
	"opt_narrow": {"zh": "窄屏", "en": "Narrow page"},
	"g_page": {"zh": "战前选择", "en": "Before the fight"},
	"chances": {"zh": "随机应变 %d/%d · 本次已偷 %d 件", "en": "Wits %d/%d · stolen this time %d"},
	"menu": {"zh": "行动 %d/%d", "en": "Actions %d/%d"},
	"key_pct_cost": {"zh": "%s %d%%（%s）", "en": "%s %d%% (%s)"},
	"key_cost": {"zh": "%s（%s）", "en": "%s (%s)"},
	"free": {"zh": "免费", "en": "free"},
	"cost": {"zh": "耗 %d 次", "en": "%d Wit"},
	"greyed": {"zh": "%s：%s", "en": "%s: %s"},
	"g_confirm": {"zh": "确认：%s", "en": "Confirm: %s"},
	"cf_cost": {"zh": "费用：%s（随机应变 %d → %d）", "en": "Cost: %s (Wits %d → %d)"},
	"cf_free": {"zh": "费用：免费", "en": "Cost: free"},
	"cf_pct": {"zh": "成功率 %d%%", "en": "Chance %d%%"},
	"cf_to": {"zh": "去向：%s", "en": "Then: %s"},
	"k_yes": {"zh": "确认", "en": "Confirm"},
	"k_no": {"zh": "取消", "en": "Cancel"},
	"g_pick": {"zh": "偷到了", "en": "Stolen"},
	"item": {"zh": "%s（%d 格，重 %d）", "en": "%s (cells %d, weight %d)"},
	"k_take": {"zh": "拿走", "en": "Take it"},
	"g_tidy": {"zh": "整理（丢掉的不退次数、不回到敌人身上）", "en": "Tidy (what is dropped gives nothing back)"},
	"k_drop": {"zh": "丢掉 %s", "en": "Drop %s"},
	"k_tidy_done": {"zh": "整理完，回到这一页", "en": "Done, back to the page"},
	"g_map": {"zh": "A — E — B · 你在 %s · 倒计时 %d", "en": "A — E — B · you are at %s · countdown %d"},
	"stay_line": {"zh": "已脱身 · 敌人仍在", "en": "Got away · the enemy is still there"},
	"k_again": {"zh": "再次挑战", "en": "Challenge again"},
	"k_walk": {"zh": "走到 %s", "en": "Walk to %s"},
	"g_probe": {"zh": "01S3 探头：观察这个敌人（看不花，付了才算）", "en": "01S3 Peek: watch this enemy (looking is free, paying counts)"},
	"probe_n": {"zh": "观察 %d", "en": "Watch %d"},
	"probe_line": {"zh": "观察 %d · 倒计时 %d → %d · 敌方首击 %.1f → %.1f 秒 · 已知出口最短路 %d", "en": "Watch %d · countdown %d → %d · enemy's first move %.1f → %.1f s · shortest known way out %d"},
	"probe_short": {"zh": "付了之后倒计时不够走到已知出口", "en": "After paying, the countdown will not reach the known way out"},
	"k_probe": {"zh": "付倒计时观察", "en": "Pay the countdown and watch"},
	"g_check": {"zh": "重复与过期（检查用）", "en": "Repeat and stale (checks)"},
	"k_same": {"zh": "同一次确认再发", "en": "Send the same confirm again"},
	"k_old": {"zh": "旧页面上的确认再发", "en": "Send a confirm from the older page"},
	"g_tools": {"zh": "其他", "en": "Other"},
	"k_swap": {"zh": "换一个敌人", "en": "Another enemy"},
	"k_save": {"zh": "存档", "en": "Save"},
	"k_load": {"zh": "读档", "en": "Read back"},
	"k_undo": {"zh": "撤回", "en": "Undo"},
	"g_routes": {"zh": "样本路线", "en": "Sample routes"},
	"route_first": {"zh": "偷一手回原页", "en": "One hand, back to the page"},
	"route_observe": {"zh": "观察后第二手", "en": "Second hand after watching"},
	"route_caught": {"zh": "第二手失手", "en": "Caught on the second hand"},
	"route_stay": {"zh": "溜走后留在原点", "en": "Slip away, stay on the point"},
	"route_marcus": {"zh": "马库斯逃跑", "en": "Marcus flees"},
	"route_marcus_fail": {"zh": "马库斯没跑掉", "en": "Marcus does not get away"},
	"route_empty": {"zh": "敌人身上没东西", "en": "An enemy with nothing"},
	"status": {"zh": "第 %d 次接敌 · 第 %d 个敌人 · 倒计时 %d · 负重 %d/%d（%s）", "en": "Encounter %d · enemy %d · countdown %d · load %d/%d (%s)"},
	"load_0": {"zh": "轻装", "en": "light"},
	"load_1": {"zh": "吃力", "en": "strained"},
	"load_2": {"zh": "超重", "en": "heavy"},
	"foe_shown": {"zh": "敌人 %d 生命", "en": "Enemy: %d Health"},
	"foe_hidden": {"zh": "敌情未显示", "en": "Enemy not shown"},
	"g_rows": {"zh": "本页每个选择（只读快照）", "en": "Every choice on the page (read-only snapshot)"},
	"row_ok": {"zh": "%s · %s · %s", "en": "%s · %s · %s"},
	"row_pct": {"zh": "%d%%", "en": "%d%%"},
	"next_hand": {"zh": "下一手：对这个敌人第 %d 手 %d%%（踩点 %d 份%s）", "en": "Next hand: this enemy's hand %d at %d%% (scouted %d%s)"},
	"with_insight": {"zh": "，有洞察", "en": ", with insight"},
	"g_carried": {"zh": "随身", "en": "Carried"},
	"dropped": {"zh": "丢掉了：%s", "en": "Dropped: %s"},
	"none": {"zh": "无", "en": "none"},
	"g_log": {"zh": "经过", "en": "What happened"},
	"m_pick": {"zh": "%s %d%%：取样 %d，偷到 %s", "en": "%s %d%%: rolled %d, got %s"},
	"m_forced": {"zh": "%s %d%%：取样 %d，失手了，只能迎战", "en": "%s %d%%: rolled %d, caught: you must fight"},
	"m_stay_roll": {"zh": "%s %d%%：取样 %d，脱身了，敌人仍在", "en": "%s %d%%: rolled %d, got away; the enemy stays"},
	"m_fail_roll": {"zh": "%s %d%%：取样 %d，没跑掉，开战", "en": "%s %d%%: rolled %d, not away: the fight starts"},
	"m_stay": {"zh": "%s：脱身了，敌人仍在", "en": "%s: got away; the enemy stays"},
	"m_battle": {"zh": "%s：进入战斗（演练到此为止）", "en": "%s: into the fight (the practice stops here)"},
	"m_refused": {"zh": "没有发出：%s", "en": "Not sent: %s"},
	"m_empty": {"zh": "它身上没有能偷的，没有花次数", "en": "Nothing on it to steal; nothing spent"},
	"m_replay": {"zh": "同一次确认，结果不变：%s", "en": "The same confirm; the same result: %s"},
	"m_stale": {"zh": "这是旧页面上的确认，没有发出", "en": "That confirm was made on an older page; not sent"},
	"m_cancel": {"zh": "已取消，什么都没变", "en": "Cancelled; nothing changed"},
	"m_saved": {"zh": "已存档", "en": "Saved"},
	"m_no_save": {"zh": "还没有存档", "en": "Nothing saved yet"},
	"m_loaded": {"zh": "已读回，与存档时一致", "en": "Read back, as it was saved"},
	"m_nothing": {"zh": "没有可撤回的", "en": "Nothing to undo"},
	"m_probe": {"zh": "观察 %d：倒计时 %d，洞察 %d 层", "en": "Watched %d: countdown %d, insight %d"},
	"m_took": {"zh": "拿走了 %s", "en": "Took %s"},
	"m_drop": {"zh": "丢掉了 %s", "en": "Dropped %s"},
	"m_back": {"zh": "回到这一页", "en": "Back to the page"},
	"m_again": {"zh": "再次挑战：新的一次接敌", "en": "Challenge again: a new encounter"},
	"m_walk": {"zh": "走到 %s，倒计时 %d", "en": "Walked to %s, countdown %d"},
	"m_swap": {"zh": "换了一个敌人", "en": "Another enemy"},
	"m_no": {"zh": "不行：%s", "en": "Not possible: %s"},
	"x_stale": {"zh": "旧页面", "en": "older page"},
	"x_not_here": {"zh": "这一页没有这个选择", "en": "not on this page"},
	"x_no_stage": {"zh": "现在不是时候", "en": "not now"},
	"x_no_item": {"zh": "没带着它", "en": "not carried"},
	"x_no_card": {"zh": "没有探头", "en": "no Peek"},
	"x_probed": {"zh": "这个敌人已经观察过", "en": "this enemy was watched already"},
	"x_acted": {"zh": "已经对它动过手", "en": "something was already done to it"},
	"x_time": {"zh": "倒计时不够", "en": "not enough countdown"},
	"x_bad": {"zh": "走不过去", "en": "no way there"},
}

var st: Dictionary = {}
var practice: P07ActionChoicePractice = null
var saved: Dictionary = {}
var message := ""

var setup_keys: Dictionary = {}
var act_keys: Dictionary = {}
var menu_keys: Dictionary = {}
var confirm_keys: Dictionary = {}
var pick_keys: Dictionary = {}
var drop_keys: Dictionary = {}
var map_keys: Dictionary = {}
var probe_keys: Dictionary = {}
var check_keys: Dictionary = {}
var tool_keys: Dictionary = {}
var route_keys: Dictionary = {}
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
var _opened_with := ""


static func tx(key: String) -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(UiText.lang, row.get("zh", key)))


static func rt(key: String) -> String:
	return R.text(key, "en" if UiText.lang == "en" else "zh")


static func why_text(why: String) -> String:
	if TEXT.has("x_" + why):
		return tx("x_" + why)
	return rt(why)


static func item_name(key: String) -> String:
	var d := P.item_def(key)
	return Names.of(d, UiText.lang) if d != null else key


static func item_line(key: String) -> String:
	return tx("item") % [item_name(key), P.cells_of(key), P.weight_of(key)]


static func act_name(act: String) -> String:
	return rt(act)


static func open(host: Node, at: String = "") -> P07ActionChoiceWindow:
	if host == null:
		return null
	var w := P07ActionChoiceWindow.new()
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
	_opened_with = at
	_begin(at)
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


static func _blank() -> Dictionary:
	return {"opts": {"role": R.ANDREUS, "cards": ["01S4", "01S5", "01S3"], "tread": 0, "seed": P.SEED, "empty": false,
		"blocked": false, "hidden": false}, "narrow": false, "menu": false, "acts": [], "sel": "", "at": -1, "req_n": 0,
		"look": 0, "last_req": [], "preset": ""}


func _begin(at: String) -> void:
	saved = {}
	message = ""
	if ROUTE_KEYS.has(at):
		pick_route(at)
		return
	st = _blank()
	_replay()


func _practice_opts() -> Dictionary:
	var o: Dictionary = st["opts"]
	return {"role": o["role"], "cards": o["cards"], "tread": o["tread"], "seed": o["seed"], "empty": o["empty"],
		"fight_why": "blocked" if bool(o["blocked"]) else "", "foe_shown": not bool(o["hidden"])}


func _replay(draw_now: bool = true) -> void:
	practice = P.open(_practice_opts())
	var kept: Array = []
	for a in st["acts"]:
		var v := practice.ver()
		_apply(practice, a)
		if practice.ver() != v:
			kept.append(a)
	st["acts"] = kept
	if draw_now:
		_refresh()


## One act on a practice; returns the result (a dictionary for requests, a reason string otherwise)
static func _apply(p: P07ActionChoicePractice, a: Array) -> Variant:
	match String(a[0]):
		"req":
			return p.request(String(a[1]), String(a[2]), int(a[3]))
		"take":
			return p.take()
		"drop":
			return p.drop(String(a[1]))
		"back":
			return p.tidy_done()
		"again":
			return p.rechallenge()
		"walk":
			return p.walk(String(a[1]))
		"swap":
			return p.swap_enemy()
		"probe":
			return p.probe(int(a[1]), String(a[2]), int(a[3]))
	return P.X_BAD


func _act(a: Array) -> Variant:
	var v := practice.ver()
	var res: Variant = _apply(practice, a)
	if practice.ver() != v:
		(st["acts"] as Array).append(a)
	message = _message_of(a, res)
	_refresh()
	return res


func _message_of(a: Array, res: Variant) -> String:
	if res is Dictionary:
		var r: Dictionary = res
		if String(a[0]) == "probe":
			if not bool(r["ok"]):
				return tx("m_stale") if String(r["why"]) == P.X_STALE else tx("m_no") % why_text(String(r["why"]))
			var pg := practice.page()
			return tx("m_probe") % [int(r["n"]), int(pg["countdown"]), int(practice.snapshot()["insight"])]
		if bool(r.get("replay", false)):
			var copy := r.duplicate()
			copy["replay"] = false
			return tx("m_replay") % _result_text(copy)
		return _result_text(r)
	var why := String(res)
	if why != R.X_OK:
		return tx("m_no") % why_text(why)
	match String(a[0]):
		"take":
			return tx("m_took") % item_name(String(practice.page()["carried"].back()))
		"drop":
			return tx("m_drop") % item_name(String(a[1]))
		"back":
			return tx("m_back")
		"again":
			return tx("m_again")
		"walk":
			return tx("m_walk") % [String(a[1]), int(practice.page()["countdown"])]
		"swap":
			return tx("m_swap")
	return ""


func _result_text(r: Dictionary) -> String:
	var act := String(r["act"])
	if not bool(r["ok"]):
		if String(r["why"]) == P.X_STALE:
			return tx("m_stale")
		if String(r["why"]) == R.X_EMPTY and act == R.A_STEAL:
			return tx("m_empty")
		return tx("m_refused") % why_text(String(r["why"]))
	var nm := act_name(act)
	match String(r["outcome"]):
		"pick":
			return tx("m_pick") % [nm, int(r["pct"]), int(r["roll"]), item_name(String(r["got"]))]
		"forced":
			return tx("m_forced") % [nm, int(r["pct"]), int(r["roll"])]
		"stay":
			if int(r["roll"]) >= 0:
				return tx("m_stay_roll") % [nm, int(r["pct"]), int(r["roll"])]
			return tx("m_stay") % nm
		"battle":
			if int(r["roll"]) >= 0:
				return tx("m_fail_roll") % [nm, int(r["pct"]), int(r["roll"])]
			return tx("m_battle") % nm
	return ""


#region acts
func set_role(r: String) -> void:
	if _closed or not ROLES.has(r) or String(st["opts"]["role"]) == r:
		return
	st["opts"]["role"] = r
	st["acts"] = []
	st["sel"] = ""
	st["preset"] = ""
	message = ""
	_replay()


func toggle_card(c: String) -> void:
	if _closed or not CARDS.has(c):
		return
	var cards: Array = st["opts"]["cards"]
	if cards.has(c):
		cards.erase(c)
	else:
		cards.append(c)
	st["sel"] = ""
	st["preset"] = ""
	_replay()


func set_tread(n: int) -> void:
	if _closed or n < 0 or n > R.TREAD_MAX:
		return
	st["opts"]["tread"] = n
	st["preset"] = ""
	_replay()


func toggle_opt(o: String) -> void:
	if _closed or not OPTS.has(o):
		return
	if o == "narrow":
		st["narrow"] = not bool(st["narrow"])
		st["menu"] = false
		_refresh()
		return
	st["opts"][o] = not bool(st["opts"][o])
	st["sel"] = ""
	st["preset"] = ""
	_replay()


func toggle_menu() -> void:
	if _closed or not bool(st["narrow"]):
		return
	st["menu"] = not bool(st["menu"])
	_refresh()


## Press a choice: the confirm panel opens on this page's version (nothing is sent yet)
func choose(act: String) -> void:
	if _closed:
		return
	var r := practice.row(act)
	if r.is_empty() or String(r["why"]) != R.X_OK:
		return
	st["sel"] = act
	st["at"] = practice.ver()
	st["menu"] = false
	message = ""
	_refresh()


func confirm() -> void:
	if _closed or String(st["sel"]) == "":
		return
	st["req_n"] = int(st["req_n"]) + 1
	var req := "q%d" % int(st["req_n"])
	var act := String(st["sel"])
	var at := int(st["at"])
	st["sel"] = ""
	st["last_req"] = [act, req, at]
	_act(["req", act, req, at])


func cancel() -> void:
	if _closed or String(st["sel"]) == "":
		return
	st["sel"] = ""
	message = tx("m_cancel")
	_refresh()


## Send the last confirm again, same request (a double press, a repeated packet)
func resend_same() -> void:
	var last: Array = st["last_req"]
	if _closed or last.is_empty():
		return
	_act(["req", last[0], last[1], last[2]])


## Send a new confirm made on the page the last one was made on (a late reply from an older page)
func resend_old() -> void:
	var last: Array = st["last_req"]
	if _closed or last.is_empty():
		return
	st["req_n"] = int(st["req_n"]) + 1
	_act(["req", last[0], "q%d" % int(st["req_n"]), last[2]])


func take_now() -> void:
	if not _closed:
		_act(["take"])


func drop_now(key: String) -> void:
	if not _closed:
		_act(["drop", key])


func tidy_done() -> void:
	if not _closed:
		_act(["back"])


func again_now() -> void:
	if not _closed:
		_act(["again"])


func walk_now(to: String) -> void:
	if not _closed:
		_act(["walk", to])


func swap_now() -> void:
	if not _closed:
		_act(["swap"])


func look_probe(n: int) -> void:
	if _closed:
		return
	st["look"] = 0 if int(st["look"]) == n else n
	_refresh()


func probe_now() -> void:
	if _closed or int(st["look"]) <= 0:
		return
	st["req_n"] = int(st["req_n"]) + 1
	var n := int(st["look"])
	st["look"] = 0
	_act(["probe", n, "q%d" % int(st["req_n"]), practice.ver()])


func save_now() -> void:
	if _closed:
		return
	saved = {"st": st.duplicate(true), "p": practice.round_trip().to_dict()}
	message = tx("m_saved")
	_refresh()


func load_saved() -> void:
	if _closed:
		return
	if saved.is_empty():
		message = tx("m_no_save")
		_refresh()
		return
	st = (saved["st"] as Dictionary).duplicate(true)
	practice = P.from_dict(saved["p"])
	message = tx("m_loaded")
	_refresh()


func undo() -> void:
	if _closed:
		return
	var acts: Array = st["acts"]
	if acts.is_empty():
		message = tx("m_nothing")
		_refresh()
		return
	acts.pop_back()
	st["sel"] = ""
	message = ""
	_replay()


## The pad's back: the confirm panel, then the act menu, then the look, then the window
func go_back() -> void:
	if _closed:
		return
	if String(st["sel"]) != "":
		cancel()
	elif bool(st["menu"]):
		st["menu"] = false
		_refresh()
	elif int(st["look"]) > 0:
		st["look"] = 0
		_refresh()
	else:
		close_window()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		set_input_as_handled()


func pick_route(route: String) -> void:
	if _closed or not ROUTE_KEYS.has(route):
		return
	st = _blank()
	st["preset"] = route
	var o: Dictionary = st["opts"]
	match route:
		"observe":
			o["tread"] = 3
		"caught":
			o["seed"] = CAUGHT_SEED
		"marcus":
			o["role"] = "marcus"
			o["cards"] = []
		"marcus_fail":
			o["role"] = "marcus"
			o["cards"] = []
			o["seed"] = CAUGHT_SEED
		"empty":
			o["empty"] = true
	practice = P.open(_practice_opts())
	var steps: Array = []
	match route:
		"first":
			steps = [["req", R.A_STEAL], ["take"], ["back"]]
		"observe":
			steps = [["probe", 2], ["req", R.A_STEAL], ["take"], ["back"]]
		"caught":
			steps = [["req", R.A_STEAL], ["take"], ["back"], ["req", R.A_STEAL]]
		"stay":
			steps = [["req", R.A_STEAL], ["take"], ["back"], ["req", R.A_SLIP]]
		"marcus", "marcus_fail":
			steps = [["req", R.A_FLEE]]
		"empty":
			steps = [["req", R.A_STEAL]]
	var res: Variant = null
	var last: Array = []
	for s in steps:
		var a: Array = s.duplicate()
		if String(a[0]) in ["req", "probe"]:
			st["req_n"] = int(st["req_n"]) + 1
			a.insert(2, "q%d" % int(st["req_n"]))
			a.append(practice.ver())
			if String(a[0]) == "req":
				st["last_req"] = [a[1], a[2], a[3]]
		var v := practice.ver()
		res = _apply(practice, a)
		if practice.ver() != v:
			(st["acts"] as Array).append(a)
		last = a
	message = _message_of(last, res) if not last.is_empty() else ""
	_refresh()


func restart() -> void:
	if _closed:
		return
	_begin(_opened_with)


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
static func key_text(r: Dictionary) -> String:
	var nm := act_name(String(r["id"]))
	var cost := tx("free") if int(r["cost"]) == 0 else tx("cost") % int(r["cost"])
	if int(r["pct"]) >= 0:
		return tx("key_pct_cost") % [nm, int(r["pct"]), cost]
	if String(r["id"]) in [R.A_FIGHT, R.A_FEINT]:
		return nm
	return tx("key_cost") % [nm, cost]


func confirm_lines() -> Array[String]:
	var res: Array[String] = []
	var act := String(st["sel"])
	if act == "":
		return res
	var r := practice.row(act)
	if r.is_empty():
		return res
	res.append(tx("g_confirm") % act_name(act))
	var left := int(practice.page()["left"])
	if int(r["cost"]) > 0:
		res.append(tx("cf_cost") % [tx("cost") % int(r["cost"]), left, left - int(r["cost"])])
	else:
		res.append(tx("cf_free"))
	if int(r["pct"]) >= 0:
		res.append(tx("cf_pct") % int(r["pct"]))
	var to := String(r["to"])
	res.append(tx("cf_to") % rt("steal_to" if to == R.TO_STEAL else to))
	if act == R.A_AMBUSH:
		res.append(rt("left_hp") % int(r["left_hp"]) if r.has("left_hp") else rt("cut"))
	var note := R.note_of(r)
	if note != "":
		res.append(rt(note))
	return res


func status_lines() -> Array[String]:
	var res: Array[String] = []
	var pg := practice.page()
	var lv := R.load_row(int(pg["weight"]), int(pg["capacity"]), true)
	res.append(tx("status") % [int(pg["no"]), int(pg["inst"]), int(pg["countdown"]), int(pg["weight"]), int(pg["capacity"]), tx("load_%d" % lv)])
	var snap := practice.snapshot()
	res.append(tx("foe_shown") % int(snap["foe_hp"]) if bool(snap["foe_shown"]) else tx("foe_hidden"))
	if bool(pg["stay"]):
		res.append(tx("stay_line"))
	return res


func row_lines() -> Array[String]:
	var res: Array[String] = []
	for r in R.actions(practice.snapshot()):
		var nm := act_name(String(r["id"]))
		if String(r["why"]) != R.X_OK:
			res.append(tx("greyed") % [nm, rt(String(r["why"]))])
			continue
		var bits: Array[String] = []
		if int(r["pct"]) >= 0:
			bits.append(tx("row_pct") % int(r["pct"]))
		bits.append(tx("free") if int(r["cost"]) == 0 else tx("cost") % int(r["cost"]))
		res.append(tx("row_ok") % [nm, " ".join(bits), rt("steal_to" if String(r["to"]) == R.TO_STEAL else String(r["to"]))])
	return res


func next_hand_line() -> String:
	if not practice.andreus():
		return ""
	var s := practice.snapshot()
	var hand := int(s["enemy_hands"]) + 1
	return tx("next_hand") % [hand, R.steal_pct(hand, int(s["tread"]), int(s["insight"]) > 0), int(s["tread"]),
		tx("with_insight") if int(s["insight"]) > 0 else ""]


func log_lines() -> Array[String]:
	var res: Array[String] = []
	for a in st["acts"]:
		var line := String(a[0])
		match String(a[0]):
			"req":
				line = act_name(String(a[1]))
			"probe":
				line = tx("probe_n") % int(a[1])
			"take":
				line = tx("k_take")
			"drop":
				line = tx("k_drop") % item_name(String(a[1]))
			"back":
				line = tx("k_tidy_done")
			"again":
				line = tx("k_again")
			"walk":
				line = tx("k_walk") % String(a[1])
			"swap":
				line = tx("k_swap")
		res.append("%d. %s" % [res.size() + 1, line])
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable, disabled: bool = false) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	var fs := UiTheme.sz(StoneChip.FONT_SIZE)
	var need := 0.0
	for f in [UiPalette.cjk_font(), UiPalette.cjk_font_bold()]:
		need = maxf(need, (f as Font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	b.custom_minimum_size.x = ceilf(need + StoneChip.PAD_X * 2.0 + 4.0)
	(b as StoneChip).set_state_ink("on", INK)
	b.disabled = disabled
	(b as StoneChip).focus_ring(GOLD if not disabled else Color(0, 0, 0, 0))     # QA-Action-Feint：能按的签拿键盘焦点、拿着画金框；置灰的不拿（Tab 走到的 = 能提交的）
	flow.add_child(b)
	return b


func _all_keys() -> Array:
	return [["s", setup_keys], ["a", act_keys], ["m", menu_keys], ["q", confirm_keys], ["p", pick_keys], ["d", drop_keys],
		["w", map_keys], ["o", probe_keys], ["c", check_keys], ["t", tool_keys], ["r", route_keys]]


## The keys shown now, by group letter and key
func chips() -> Dictionary:
	var res := {}
	for pair in _all_keys():
		for k in (pair[1] as Dictionary):
			var b: Variant = (pair[1] as Dictionary)[k]
			if is_instance_valid(b):
				res[String(pair[0]) + str(k)] = b
	return res


func _setup_group() -> void:
	var o: Dictionary = st["opts"]
	_line_in(_list, tx("g_hero"), 17, GOLD)
	var hf := _flow(_list, "Hero")
	for r in ROLES:
		var rr := r
		setup_keys["role:" + r] = _chip(hf, tx("role_" + r), String(o["role"]) == r, func(): set_role(rr))
	if String(o["role"]) == R.ANDREUS:
		var cf := _flow(_list, "Cards")
		for c in CARDS:
			var cc := c
			setup_keys["card:" + c] = _chip(cf, tx("card_" + c), (o["cards"] as Array).has(c), func(): toggle_card(cc))
		var tf := _flow(_list, "Tread")
		for n in R.TREAD_MAX + 1:
			var nn := n
			setup_keys["tread:%d" % n] = _chip(tf, tx("tread") % n, int(o["tread"]) == n, func(): set_tread(nn))
	var of := _flow(_list, "Opts")
	for k in OPTS:
		var kk := k
		var on := bool(st["narrow"]) if k == "narrow" else bool(o[k])
		setup_keys["opt:" + k] = _chip(of, tx("opt_" + k), on, func(): toggle_opt(kk))


func _page_group() -> void:
	var pg := practice.page()
	_line_in(_list, tx("g_page"), 17, GOLD)
	if practice.andreus():
		_line_in(_list, tx("chances") % [int(pg["left"]), int(pg["cap"]), int(pg["stolen"])], 15, INK)
	var rows := R.actions(practice.snapshot())
	var narrow := bool(st["narrow"])
	var af := _flow(_list, "Acts")
	var greyed: Array[String] = []
	var acts_n := 0
	for r in rows:
		if narrow and String(r["group"]) == R.G_ACT:
			acts_n += 1
			continue
		_act_key(af, r, greyed)
	if narrow and acts_n > 0:
		menu_keys["menu"] = _chip(af, tx("menu") % [int(pg["left"]), int(pg["cap"])], bool(st["menu"]), toggle_menu)
		if bool(st["menu"]):
			var mf := _flow(_list, "Menu")
			for r in rows:
				if String(r["group"]) == R.G_ACT:
					_act_key(mf, r, greyed)
	for g in greyed:
		_line_in(_list, g, 13, DIM)


func _act_key(flow: HFlowContainer, r: Dictionary, greyed: Array[String]) -> void:
	var id := String(r["id"])
	var ok := String(r["why"]) == R.X_OK
	act_keys[id] = _chip(flow, key_text(r), String(st["sel"]) == id, func(): choose(id), not ok)
	if not ok:
		greyed.append(tx("greyed") % [act_name(id), rt(String(r["why"]))])


func _confirm_group() -> void:
	var lines := confirm_lines()
	if lines.is_empty():
		return
	_line_in(_list, lines[0], 17, GOLD)
	for i in range(1, lines.size()):
		_line_in(_list, lines[i], 15, WARN if i == lines.size() - 1 and R.note_of(practice.row(String(st["sel"]))) != "" else INK)
	var qf := _flow(_list, "Confirm")
	confirm_keys["yes"] = _chip(qf, tx("k_yes"), false, confirm)
	confirm_keys["no"] = _chip(qf, tx("k_no"), false, cancel)
	_reveal_at = qf


func _stage_group() -> void:
	var pg := practice.page()
	match practice.stage():
		R.ST_PICK:
			_line_in(_list, tx("g_pick"), 17, GOLD)
			_line_in(_list, item_line(String(pg["got"])), 15, INK)
			var pf := _flow(_list, "Pick")
			pick_keys["take"] = _chip(pf, tx("k_take"), false, take_now)
			_reveal_at = pf
	if practice.stage() in [R.ST_TIDY, R.ST_BACK, R.ST_FORCED] and not bool(pg["stay"]) and not (pg["carried"] as Array).is_empty():
		_line_in(_list, tx("g_tidy"), 15, GOLD)
		var df := _flow(_list, "Tidy")
		for k in pg["carried"]:
			var kk := String(k)
			drop_keys[kk] = _chip(df, tx("k_drop") % item_name(kk), false, func(): drop_now(kk))
		if practice.stage() == R.ST_TIDY:
			pick_keys["back"] = _chip(df, tx("k_tidy_done"), false, tidy_done)
			_reveal_at = df
	if bool(pg["stay"]) or String(pg["pos"]) != "E":
		_line_in(_list, tx("g_map") % [String(pg["pos"]), int(pg["countdown"])], 17, GOLD)
		if bool(pg["stay"]):
			_line_in(_list, tx("stay_line"), 15, INK)
		var wf := _flow(_list, "Map")
		if String(pg["pos"]) == "E":
			map_keys["again"] = _chip(wf, tx("k_again"), false, again_now)
			for to in ["A", "B"]:
				var tt: String = to
				map_keys[to] = _chip(wf, tx("k_walk") % to, false, func(): walk_now(tt))
		else:
			map_keys["E"] = _chip(wf, tx("k_walk") % "E", false, func(): walk_now("E"))


func _probe_group() -> void:
	if not practice.andreus() or not (st["opts"]["cards"] as Array).has(P.PROBE_CARD):
		return
	if String(practice.probe_look(1)["why"]) in [P.X_NO_CARD, P.X_PROBED, P.X_ACTED]:
		return     # once per enemy, before anything is done to it: afterwards the group is gone
	_line_in(_list, tx("g_probe"), 15, GOLD)
	var of := _flow(_list, "Probe")
	for n in [1, 2, 3]:
		var nn: int = n
		probe_keys[n] = _chip(of, tx("probe_n") % n, int(st["look"]) == n, func(): look_probe(nn))
	var look_n := int(st["look"])
	if look_n <= 0:
		return
	var look := practice.probe_look(look_n)
	_line_in(_list, tx("probe_line") % [look_n, int(look["countdown"]), int(look["after"]), float(look["first"]), float(look["first_after"]), int(look["way_out"])], 13, INK)
	if bool(look["short"]):
		_line_in(_list, tx("probe_short"), 13, WARN)
	if String(look["why"]) != R.X_OK:
		_line_in(_list, tx("m_no") % why_text(String(look["why"])), 13, DIM)
		return
	var gf := _flow(_list, "ProbeGo")
	probe_keys["go"] = _chip(gf, tx("k_probe"), false, probe_now)
	_reveal_at = gf


func _tail_groups() -> void:
	if not (st["last_req"] as Array).is_empty():
		_line_in(_list, tx("g_check"), 15, GOLD)
		var cf := _flow(_list, "Check")
		check_keys["same"] = _chip(cf, tx("k_same"), false, resend_same)
		check_keys["old"] = _chip(cf, tx("k_old"), false, resend_old)
	_line_in(_list, tx("g_tools"), 15, GOLD)
	var tf := _flow(_list, "Tools")
	tool_keys["swap"] = _chip(tf, tx("k_swap"), false, swap_now)
	tool_keys["save"] = _chip(tf, tx("k_save"), false, save_now)
	tool_keys["load"] = _chip(tf, tx("k_load"), false, load_saved)
	tool_keys["undo"] = _chip(tf, tx("k_undo"), false, undo)
	_line_in(_list, tx("g_routes"), 15, GOLD)
	var rf := _flow(_list, "Routes")
	for r in ROUTE_KEYS:
		var rk := r
		route_keys[r] = _chip(rf, tx("route_" + r), String(st["preset"]) == r, func(): pick_route(rk))


func _refresh_list() -> void:
	_clear(_list)
	for pair in _all_keys():
		(pair[1] as Dictionary).clear()
	_reveal_at = null
	_setup_group()
	_page_group()
	_confirm_group()
	_stage_group()
	_probe_group()
	_tail_groups()


func _refresh_right() -> void:
	_clear(_right)
	if message != "":
		_line_in(_right, message, 17, GOLD)
	for line in status_lines():
		_line_in(_right, line, 15, INK)
	_line_in(_right, tx("g_rows"), 17, GOLD)
	for line in row_lines():
		_line_in(_right, line, 13, INK)
	var nh := next_hand_line()
	if nh != "":
		_line_in(_right, nh, 13, DIM)
	var pg := practice.page()
	_line_in(_right, tx("g_carried"), 17, GOLD)
	var carried: Array[String] = []
	for k in pg["carried"]:
		carried.append(item_line(String(k)))
	_line_in(_right, "、".join(carried) if UiText.lang != "en" and not carried.is_empty() else (", ".join(carried) if not carried.is_empty() else tx("none")), 13, INK)
	var dropped: Array[String] = []
	for k in practice.st["dropped"]:
		dropped.append(item_name(String(k)))
	if not dropped.is_empty():
		_line_in(_right, tx("dropped") % ", ".join(dropped), 13, DIM)
	var hist := log_lines()
	if not hist.is_empty():
		_line_in(_right, tx("g_log"), 17, GOLD)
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
