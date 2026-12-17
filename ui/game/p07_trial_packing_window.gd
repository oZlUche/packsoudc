## P07-T11 trial window "swap back to your own bag, keep the same goods" (a practice on a copy: nothing is saved, no
## real run, warehouse, rack or codex is touched). Left: the sample, what was built for it, [Try it] (the goal), the
## three bag slots (pick one: the goods on it and the other bag under them light up; swap in an own bag, take it off or
## put a lent one back, each previewed first and done only on [OK]), the goods (pick one, move it a cell or turn it),
## back to the plan, and the trial trip on the copy (the list of what goes and stays before setting out, save and read
## back, extract, settle again, the next trip). Right: the board, every slot, the rack, the lent bags going back to the
## preparation page, the goods, room by hand and on the real board, the preview, and after [Confirm] the verdict and
## what changed against the start; [Hint] two levels; after leaving the ledger number by number and the start against
## the choice. [Undo], [Start over] (the sample's start), [Back] (focus back to the opener).
class_name P07TrialPackingWindow
extends Window

const P := preload("res://core/run/faith/p07_trial_packing.gd")
const PT := preload("res://core/run/faith/p07_trial_packing_trip.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")
const T := preload("res://core/run/faith/p07_loan_layout_trip.gd")

const DESIGN := Vector2i(1180, 740)
const LIST_RECT := Rect2(26, 60, 520, 586)
const REPORT_RECT := Rect2(566, 60, 592, 586)
const INK := Color("f6e8cd")
const GOLD := Color("e8c66a")
const DIM := Color("b9ab92")
const GOOD := Color("a8d08d")
const PAD := 10.0
const CELL := 26
const TINT_LOAN := Color("4f5f72")
const TINT_OWN := Color("8a6a3a")
const TINT_NONE := Color(0, 0, 0, 0.22)
const TINT_GOOD := Color("2c2a26")
const TINT_LIT := Color("c79a2e")
## One step of a good on the board: [dx, dy]
const NUDGE := {"left": Vector2i(-1, 0), "right": Vector2i(1, 0), "up": Vector2i(0, -1), "down": Vector2i(0, 1)}

const TEXT := {
	"title": {"zh": "布鲁图斯 · 换回自己的包，带走同一批货（演练）", "en": "Brutus · swap back to your own bag, keep the same goods (practice)"},
	"badge": {"zh": "仅演练，不影响正式出征 · 不计分、不发奖、不记发现 · 仓库、包架与图鉴都是副本", "en": "Practice · real runs untouched · no score, reward or discovery · warehouse, rack, codex are copies"},
	"g_sample": {"zh": "样本", "en": "Sample"},
	"s_swap": {"zh": "换包", "en": "Swap a bag"},
	"s_full": {"zh": "满盘", "en": "Full bags"},
	"f_who": {"zh": "布鲁图斯 · 老存档副本 · 第 %d 趟出征准备", "en": "Brutus · a copy of an old save · preparing trip %d"},
	"f_run": {"zh": "布鲁图斯 · 老存档副本 · 第 %d 趟已出发（副本）", "en": "Brutus · a copy of an old save · trip %d under way (copy)"},
	"f_over": {"zh": "布鲁图斯 · 老存档副本 · 第 %d 趟已撤离（副本）", "en": "Brutus · a copy of an old save · trip %d extracted (copy)"},
	"f_made_swap": {"zh": "构造：仓库里的%s（%d）横放，压在 A、B 上；%s（%d）放在 C。", "en": "Built for this: the warehouse's %s (%d) lies flat across A and B; the %s (%d) sits in C."},
	"f_made_full": {"zh": "构造：三只包都放满，共 %d 件货，其中 %d 件先构造进仓库副本；包架上另有自购小包。", "en": "Built for this: all three bags are full, %d goods, %d of them first added to the warehouse copy; a bought small bag waits on the rack."},
	"r_rule": {"zh": "包架上的自有包只能原位换下同款的借包。", "en": "An own bag from the rack can only take a lent bag's place if it is the same kind."},
	"k_try": {"zh": "试一试", "en": "Try it"},
	"k_fold": {"zh": "收起目标", "en": "Hide goal"},
	"goal": {"zh": "目标：把 B 换成包架上任一只自有皮革包，A、C 仍借用；同一批货都还在，短剑最后横跨 A、B，空格不少于 %d。", "en": "Goal: make B one of your own leather bags from the rack while A and C stay lent; keep the same goods, end with the shortsword across A and B, and keep at least %d free cells."},
	"g_bags": {"zh": "包（选一只看它托着什么）", "en": "Bags (pick one to see what it holds)"},
	"b_loan": {"zh": "%s 借用", "en": "%s lent"},
	"b_own": {"zh": "%s 自有 %d 号", "en": "%s own %d"},
	"b_none": {"zh": "%s 空", "en": "%s empty"},
	"k_swap": {"zh": "换成自有 %d 号%s", "en": "Swap in own %d (%s)"},
	"k_unload": {"zh": "卸下 %s", "en": "Take %s off"},
	"k_put": {"zh": "放回 %s", "en": "Put %s back"},
	"k_go": {"zh": "确定", "en": "OK"},
	"k_cancel": {"zh": "取消", "en": "Cancel"},
	"g_goods": {"zh": "货（选一件挪动）", "en": "Goods (pick one to move it)"},
	"k_left": {"zh": "← 左", "en": "← Left"},
	"k_right": {"zh": "右 →", "en": "Right →"},
	"k_up": {"zh": "↑ 上", "en": "↑ Up"},
	"k_down": {"zh": "↓ 下", "en": "↓ Down"},
	"k_turn": {"zh": "转向", "en": "Turn"},
	"k_restore": {"zh": "恢复推荐", "en": "Back to the plan"},
	"g_trip": {"zh": "出发试走（副本）", "en": "Trial trip (copy)"},
	"k_depart": {"zh": "出发", "en": "Set out"},
	"k_save": {"zh": "存档并读回", "en": "Save and read back"},
	"k_extract": {"zh": "撤离", "en": "Extract"},
	"k_again": {"zh": "再结算", "en": "Settle again"},
	"k_load": {"zh": "读回存档", "en": "Read the save back"},
	"k_next": {"zh": "下一趟", "en": "Next trip"},
	"k_confirm": {"zh": "确认对照", "en": "Confirm"},
	"k_undo": {"zh": "撤销", "en": "Undo"},
	"k_reset": {"zh": "重来", "en": "Start over"},
	"k_hint": {"zh": "提示", "en": "Hint"},
	"k_back": {"zh": "返回", "en": "Back"},
	"l_loan": {"zh": "%s · 借用%s（本趟 %s）", "en": "%s · lent %s (this trip %s)"},
	"l_own": {"zh": "%s · 自有 %d 号%s", "en": "%s · own %d, %s"},
	"l_none": {"zh": "%s · 没有包", "en": "%s · no bag"},
	"l_holds": {"zh": "，托着：%s", "en": ", holding: %s"},
	"l_rack": {"zh": "包架：%s", "en": "Rack: %s"},
	"x_rack_on": {"zh": "自有 %d 号%s（在 %s 上）", "en": "own %d %s (on %s)"},
	"x_rack": {"zh": "自有 %d 号%s", "en": "own %d %s"},
	"l_off": {"zh": "回准备页（本趟不带）：%s", "en": "Back to the preparation page (not taken this trip): %s"},
	"x_off": {"zh": "借用%s %s", "en": "lent %s %s"},
	"l_good": {"zh": "%s（%d）压在 %s", "en": "%s (%d) on %s"},
	"l_room": {"zh": "空格 %d（真实棋盘 %d）", "en": "Free cells %d (real board %d)"},
	"x_none": {"zh": "没有", "en": "none"},
	"x_no": {"zh": "自有 %d 号", "en": "own %d"},
	"x_and": {"zh": "、", "en": ", "},
	"x_nothing": {"zh": "没有东西", "en": "nothing"},
	"p_swap": {"zh": "预览：%s 换成自有 %d 号%s。%s原地不动%s；借用%s %s 回准备页。不扣不换，按【确定】才换。", "en": "Preview: %s becomes own %d %s. %s stays where it is%s; lent %s %s goes back to the preparation page. Nothing changes until [OK]."},
	"p_also": {"zh": "，%s 也托着", "en": ", %s holds it too"},
	"p_unload": {"zh": "预览：卸下 %s。%s；这只包本趟不带。按【确定】才卸。", "en": "Preview: take %s off. %s; that bag is not taken this trip. Nothing changes until [OK]."},
	"p_move": {"zh": "%s挪到 (%d,%d)", "en": "%s moves to (%d,%d)"},
	"p_empty": {"zh": "里面没有东西", "en": "Nothing inside"},
	"p_stuck": {"zh": "放不下：卸下 %s 后，%s没有地方放。取消或被拒都不丢东西，盘面不变。", "en": "No room: with %s off, %s would have nowhere to go. Cancelling or the refusal loses nothing; the board stays as it is."},
	"p_depart": {"zh": "出发前列明（还没出发）", "en": "Before setting out (not yet)"},
	"p_carry": {"zh": "带上：%s", "en": "Taken along: %s"},
	"x_carry_loan": {"zh": "%s 借用%s", "en": "%s lent %s"},
	"x_carry_own": {"zh": "%s 自有 %d 号%s", "en": "%s own %d %s"},
	"p_left": {"zh": "留在准备页：%s", "en": "Left on the preparation page: %s"},
	"p_rack": {"zh": "包架上留着：%s", "en": "Staying on the rack: %s"},
	"p_goods": {"zh": "带的货：%s", "en": "Goods taken: %s"},
	"p_go": {"zh": "按【确定】出发（副本）。", "en": "[OK] sets out (on the copy)."},
	"n_refused": {"zh": "不能这样做：%s。盘面没有变。", "en": "Can't do that: %s. The board is unchanged."},
	"e_confirm": {"zh": "按【确认对照】看结论。", "en": "Press [Confirm] for the result."},
	"v_met": {"zh": "达成：B 换成了自有 %d 号，A、C 仍借用，同一批货都在，短剑横跨 A、B，空格 %d。", "en": "Done: B is now own %d, A and C are still lent, the same goods are there, the shortsword lies across A and B, %d free cells."},
	"v_miss": {"zh": "还没达成：%s", "en": "Not yet: %s"},
	"v_free": {"zh": "已确认。以下是与起点的对照（目标未展开）。", "en": "Confirmed. What changed against the start (goal not open)."},
	"gap_layout": {"zh": "盘面不合法", "en": "the layout is not legal"},
	"gap_goods": {"zh": "货物变了", "en": "the goods changed"},
	"gap_b_off": {"zh": "B 上没有包", "en": "B has no bag"},
	"gap_b_loan": {"zh": "B 还是借的", "en": "B is still lent"},
	"gap_keep": {"zh": "A、C 要仍是借的", "en": "A and C must stay lent"},
	"gap_sword": {"zh": "短剑没有横跨 A、B", "en": "the shortsword is not across A and B"},
	"gap_room": {"zh": "空格不到 %d", "en": "fewer than %d free cells"},
	"c_head": {"zh": "对照（原样 = 起点）", "en": "Against the start"},
	"c_slot": {"zh": "%s：%s → %s", "en": "%s: %s → %s"},
	"c_back": {"zh": "回准备页：借用%s %s（本趟不带，不是撤离收回）", "en": "Back to the preparation page: lent %s %s (not taken this trip; not a bag taken back on leaving)"},
	"c_own": {"zh": "上盘：自有 %d 号%s，放在 %s", "en": "On the board: own %d %s in %s"},
	"c_same": {"zh": "货物：同一批 %d 件，没有少也没有多", "en": "Goods: the same %d, none missing, none extra"},
	"c_diff": {"zh": "货物：少了 %s，多了 %s", "en": "Goods: missing %s, extra %s"},
	"c_moved": {"zh": "挪动：%s 从 %s 到 %s", "en": "Moved: %s from %s to %s"},
	"c_free": {"zh": "空格：%d → %d", "en": "Free cells: %d → %d"},
	"c_lost": {"zh": "%s 不带：它的 %d 格离开盘面，货占的格数不变，空格就少这 %d 格", "en": "%s not taken: its %d cells leave the board while the goods take as many cells as before, so %d fewer free cells"},
	"h_n": {"zh": "提示 %d/%d　", "en": "Hint %d/%d · "},
	"h_layout": {"zh": "盘面不合法：先撤销到合法的摆法", "en": "The layout is not legal: undo back to a legal one"},
	"h_goods": {"zh": "货物变了：%s", "en": "The goods changed: %s"},
	"h_b_off": {"zh": "看 B：B 上没有包", "en": "Look at B: it has no bag"},
	"h_b_loan": {"zh": "看 B：它还是借的", "en": "Look at B: it is still lent"},
	"h_keep": {"zh": "看 %s：它不该换，应仍借用", "en": "Look at %s: it should stay lent"},
	"h_sword": {"zh": "看短剑：现在只压在 %s 上", "en": "Look at the shortsword: it is only on %s now"},
	"h_room": {"zh": "看空格：现在 %d，要 %d", "en": "Look at the free cells: %d now, %d needed"},
	"h_in_place": {"zh": "同款原位换：包换了，里面和压在上面的东西原地不动，空格不变", "en": "Swapping in place for the same kind: the bag changes, what is in it or on it stays put, the free cells stay"},
	"h_unload": {"zh": "卸下：东西要先另找地方，这只包本趟不带，空格变少", "en": "Taking a bag off: what is in it must find another spot, that bag stays behind this trip, fewer free cells"},
	"h_bridge": {"zh": "短剑要同时压在 A、B 两只包上", "en": "The shortsword must lie on both A and B"},
	"t_run": {"zh": "已出发（副本）：第 %d 张图。", "en": "Under way (copy): map %d."},
	"t_saved": {"zh": "已存档并读回：包和身份不变。", "en": "Saved and read back: the same bags and identities."},
	"t_ledger": {"zh": "撤离去向（先货物，再借包，最后自有包）", "en": "Where everything went (goods, then lent bags, then own bags)"},
	"t_goods": {"zh": "货物", "en": "Goods"},
	"t_loan": {"zh": "随行借包", "en": "Lent bags taken along"},
	"t_left": {"zh": "没带的借包", "en": "Lent bags not taken"},
	"t_own": {"zh": "自有包", "en": "Own bags"},
	"t_row": {"zh": "%s（%d）：%s", "en": "%s (%d): %s"},
	"to_store": {"zh": "进仓库（模拟）", "en": "to the warehouse (simulated)"},
	"to_recover": {"zh": "撤离时收回", "en": "taken back on leaving"},
	"to_left": {"zh": "出发时没带，当场归还", "en": "not taken, returned on setting out"},
	"to_rack": {"zh": "回包架（模拟）", "en": "back to the rack (simulated)"},
	"t_ok": {"zh": "逐号对账：全部对上。货物没有复制，首赠没丢，图鉴只按回仓、回架的各记一次，借包不登记。", "en": "Number by number: everything accounted for. No good copied, no first gift lost, the codex counts only what reached the warehouse or rack, lent bags are not entered."},
	"t_bad": {"zh": "逐号对账有差异：%s", "en": "Differences number by number: %s"},
	"t_start": {"zh": "原样（不换包）的借包去向：%s", "en": "Lent bags if nothing is swapped: %s"},
	"t_chosen": {"zh": "按所选的借包去向：%s", "en": "Lent bags with your choice: %s"},
	"x_loan_to": {"zh": "%s（%d）%s", "en": "%s (%d) %s"},
	"x_semi": {"zh": "；", "en": "; "},
	"t_next": {"zh": "第 %d 趟：新借包 %s；包架可换 %s。本题只看第 1 趟。", "en": "Trip %d: new lent bags %s; own bags offered %s. The goal is about trip 1 only."},
}

var state: Dictionary = {}
var goal_open := false
## The confirmed comparison: {look, compare}
var result: Dictionary = {}
var hint_level := 0
var history: Array = []
## The slot picked on the left ("" = none), the good picked (0 = none)
var slot := ""
var good := 0
## A previewed step waiting for [OK]: {op: swap | unload | depart, slot, own, preview}
var pending: Dictionary = {}
## The last refusal, shown until the next change
var notice := ""
## After extracting: {contrast}
var trip_result: Dictionary = {}
var sample_keys: Dictionary = {}
var slot_keys: Dictionary = {}
var swap_keys: Dictionary = {}
var good_keys: Dictionary = {}
var nudge_keys: Dictionary = {}
var trip_keys: Dictionary = {}
var try_key: Button = null
var unload_key: Button = null
var put_key: Button = null
var go_key: Button = null
var cancel_key: Button = null
var restore_key: Button = null
var confirm_key: Button = null
var undo_key: Button = null
var reset_key: Button = null
var hint_key: Button = null
var back_key: Button = null
var controls: HBoxContainer = null
var board: GridContainer = null
var on_close := Callable()
var _badge: Label = null
var _list: VBoxContainer = null
var _right: VBoxContainer = null
var _closed := false
var _focus_back: Control = null
var _follow := 0
var _anchor: Control = null
var _keep_left := 0
var _reveal: Control = null
var _preview_at: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


## Open on [param host] at sample [param at]; the control that had focus gets it back on close
static func open(host: Node, at: String = P07TrialPacking.S_SWAP) -> P07TrialPackingWindow:
	if host == null:
		return null
	var w := P07TrialPackingWindow.new()
	var vp := host.get_viewport()
	w._focus_back = vp.gui_get_focus_owner() if vp != null else null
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
	UiTheme.label(_badge, 18, GOLD)
	_badge.text = tx("badge")
	bg.add_child(_badge)
	_list = _column(bg, "Choose", LIST_RECT)
	_right = _column(bg, "Result", REPORT_RECT)
	controls = UiTheme.hbox(10)
	controls.position = Vector2(26, 662)
	bg.add_child(controls)
	confirm_key = UiTheme.make_stone_button(tx("k_confirm"), confirm)
	undo_key = UiTheme.make_stone_button(tx("k_undo"), undo)
	reset_key = UiTheme.make_stone_button(tx("k_reset"), reset)
	hint_key = UiTheme.make_stone_button(tx("k_hint"), hint)
	back_key = UiTheme.make_stone_button(tx("k_back"), close_window)
	for k in [confirm_key, undo_key, reset_key, hint_key, back_key]:
		controls.add_child(k)
	close_requested.connect(close_window)
	state = P07TrialPacking.fresh(at if at in P07TrialPacking.ORDER else P07TrialPacking.S_SWAP)
	_changed()
	var vp := get_parent().get_viewport()
	var available := Vector2(vp.get_visible_rect().size) if vp != null else Vector2(DESIGN)
	popup_centered(Vector2i(Vector2(DESIGN) * minf(1.0, minf(available.x / DESIGN.x, available.y / DESIGN.y) * 0.94)))
	confirm_key.grab_focus()


func _column(bg: Control, nm: String, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = nm
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var row := UiTheme.hbox(0)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	var box := UiTheme.vbox(6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	var gap := Control.new()
	gap.custom_minimum_size.x = PAD     # keeps the last character of a line clear of the scroll bar
	row.add_child(gap)
	return box


static func scroll_of(box: Control) -> ScrollContainer:
	return box.get_parent().get_parent() as ScrollContainer if box != null else null


#region actions
func live() -> Dictionary:
	return P07TrialPacking.look(state)


func phase() -> String:
	return P07TrialPackingTrip.phase(state)


## Move to [param res]'s state when the core took it, keeping the old one for [Undo]; a refusal changes nothing and
## its reason is shown
func _take(res: Dictionary, keep: bool = true) -> bool:
	if _closed:
		return false
	if not bool(res.get("ok", false)):
		notice = tx("n_refused") % why_text(String(res.get("why", "")))
		pending = {}
		_refresh()
		return false
	if keep:
		history.append(P07TrialPacking.copy(state))
	state = res["state"]
	_changed()
	return true


## The choice changed: the confirmed comparison, the hints, the preview and the last refusal no longer belong to it
func _changed() -> void:
	result = {}
	hint_level = 0
	pending = {}
	notice = ""
	_refresh()


func pick_sample(at: String) -> void:
	if not at in P07TrialPacking.ORDER or (at == String(state["sample"]) and phase() == T.PREP and P07TrialPackingTrip.trip_no(state) == 1):
		return
	history.clear()
	trip_result = {}
	slot = ""
	good = 0
	_take({"ok": true, "state": P07TrialPacking.fresh(at)}, false)
	_anchor = sample_keys.get(at, null)


## Pick a slot: the goods on it and the other bag under them light up; picking it again lets go
func select_slot(s: String) -> void:
	if _closed:
		return
	slot = "" if slot == s else s
	pending = {}
	notice = ""
	_refresh()
	_anchor = slot_keys.get(s, null)


## [Swap in own N]: preview first (nothing changes); a refusal is shown at once
func ask_swap(own_uid: int) -> void:
	if _closed or slot == "":
		return
	var pv := P07TrialPacking.swap_preview(state, slot, own_uid)
	if not bool(pv["ok"]):
		notice = tx("n_refused") % why_text(String(pv["why"]))
		pending = {}
	else:
		notice = ""
		pending = {"op": "swap", "slot": slot, "own": own_uid, "preview": pv}
	_refresh()
	_anchor = go_key if go_key != null else swap_keys.get(own_uid, null)
	_reveal = _preview_at


## [Take X off]: preview where everything inside would go, or what has no room (then only [Cancel])
func ask_unload() -> void:
	if _closed or slot == "":
		return
	notice = ""
	pending = {"op": "unload", "slot": slot, "preview": P07TrialPacking.unload_preview(state, slot)}
	_refresh()
	_anchor = go_key if go_key != null else cancel_key
	_reveal = _preview_at


func put_back(s: String) -> void:
	_take(P07TrialPacking.put_back(state, s))
	_anchor = slot_keys.get(s, null)


## [Set out]: the list of what goes and what stays, before anything is done
func ask_depart() -> void:
	if _closed or phase() != T.PREP:
		return
	notice = ""
	pending = {"op": "depart", "preview": P07TrialPackingTrip.plan(state)}
	_refresh()
	_anchor = go_key
	_reveal = _right.get_child(_right.get_child_count() - 1) as Control if _right.get_child_count() > 0 else null


## [OK] on the preview
func go() -> void:
	if _closed or pending.is_empty():
		return
	var p := pending
	match String(p["op"]):
		"swap":
			_take(P07TrialPacking.swap(state, String(p["slot"]), int(p["own"])))
		"unload":
			_take(P07TrialPacking.unload(state, String(p["slot"])))     # with no room it is refused: why shown, nothing changes
		"depart":
			if _take(P07TrialPackingTrip.depart(state), false):
				history.clear()
				slot = ""
				good = 0
				_refresh()
	_anchor = slot_keys.get(slot, null) if phase() == T.PREP else trip_keys.get("save", null)


func cancel() -> void:
	if _closed:
		return
	pending = {}
	_refresh()
	_anchor = slot_keys.get(slot, null)


func select_good(uid: int) -> void:
	if _closed:
		return
	good = 0 if good == uid else uid
	pending = {}
	notice = ""
	_refresh()
	_anchor = good_keys.get(uid, null)


func _good_entry() -> Dictionary:
	for e in P07TrialPacking.lay_of(state)["items"]:
		if int(e["uid"]) == good:
			return e
	return {}


## Move the picked good one cell ([param dir] left / right / up / down)
func nudge(dir: String) -> void:
	var e := _good_entry()
	if e.is_empty() or not NUDGE.has(dir):
		return
	_take(P07TrialPacking.move(state, good, (e["at"] as Vector2i) + (NUDGE[dir] as Vector2i), int(e["rot"])))
	_anchor = nudge_keys.get(dir, null)


func turn() -> void:
	var e := _good_entry()
	if e.is_empty():
		return
	_take(P07TrialPacking.move(state, good, e["at"], (int(e["rot"]) + 1) % 4))
	_anchor = nudge_keys.get("turn", null)


func restore() -> void:
	_take(P07TrialPacking.restore(state))
	_anchor = restore_key


func save_load() -> void:
	_take(P07TrialPackingTrip.save_load(state), false)
	notice = tx("t_saved") if notice == "" else notice
	_refresh()
	_anchor = trip_keys.get("extract", null)


func extract() -> void:
	var before := state
	if _take(P07TrialPackingTrip.extract(state), false):
		trip_result = {"contrast": P07TrialPackingTrip.contrast(_prep_of(before))}
		_refresh()
		_reveal = _right.get_child(_right.get_child_count() - 1) as Control if _right.get_child_count() > 0 else null
	_anchor = trip_keys.get("again", null)


## The state as it was on the preparation page (the account before setting out, with that trip's layout)
static func _prep_of(s: Dictionary) -> Dictionary:
	var out := P07TrialPacking.copy(s)
	if s.has("before"):
		var acc: Dictionary = P07TrialPacking.copy(s["before"])
		out["acc"] = acc
	return out


func settle_again() -> void:
	_take(P07TrialPackingTrip.settle_again(state), false)
	_anchor = trip_keys.get("again", null)


func load_again() -> void:
	_take(P07TrialPackingTrip.load_again(state), false)
	_anchor = trip_keys.get("load", null)


func next_trip() -> void:
	if _take(P07TrialPackingTrip.next_trip(state), false):
		history.clear()
		trip_result = {}
	_anchor = reset_key


## [Try it] / [Hide goal]: the goal line opens or folds away; the choice and the comparison stay, the hints go
func toggle_goal() -> void:
	if _closed:
		return
	goal_open = not goal_open
	hint_level = 0
	_refresh()
	_anchor = try_key


func can_confirm() -> bool:
	return not _closed and phase() == T.PREP and P07TrialPackingTrip.trip_no(state) == 1


## [Confirm]: the choice against the sample's start, with the verdict when the goal is open
func confirm() -> Dictionary:
	if not can_confirm():
		return {}
	var now := P07TrialPacking.look(state)
	var start_look := P07TrialPacking.look(P07TrialPacking.fresh(String(state["sample"])))
	result = {"look": now, "compare": P07TrialPacking.compare(start_look, now)}
	hint_level = 0
	_refresh()
	return result


func undo() -> void:
	if _closed or history.is_empty():
		return
	state = history.pop_back()
	_changed()


## [Start over]: the sample's start, trip 1's preparation page; nothing to undo
func reset() -> void:
	if _closed:
		return
	history.clear()
	trip_result = {}
	slot = ""
	good = 0
	state = P07TrialPacking.fresh(String(state["sample"]))
	_changed()


func hint() -> void:
	if not can_hint():
		return
	hint_level = mini(hint_level + 1, P07TrialPacking.HINT_MAX)
	_refresh()
	_reveal = _right.get_child(_right.get_child_count() - 1) as Control if _right.get_child_count() > 0 else null


func can_hint() -> bool:
	return not _closed and goal_open and not result.is_empty() and not bool(result["look"]["met"]) \
		and hint_level < P07TrialPacking.HINT_MAX


func close_window() -> void:
	if _closed:
		return
	_closed = true
	result = {}
	history.clear()
	pending = {}
	if on_close.is_valid():
		on_close.call()
	if is_instance_valid(_focus_back) and _focus_back.is_inside_tree() and _focus_back.is_visible_in_tree():
		_focus_back.grab_focus()
	hide()
	queue_free()


func is_closed() -> bool:
	return _closed
#endregion


#region texts
func item_name(id: StringName) -> String:
	var d := P07TrialPacking.db().get_def(id)
	return Names.of(d, UiText.lang) if d != null else String(id)


func why_text(why: String) -> String:
	return T.text(why, lang())


func _join(parts: Array) -> String:
	return tx("x_and").join(PackedStringArray(parts)) if not parts.is_empty() else tx("x_none")


func _slots_word(on: String) -> String:
	return _join(Array(on.split("+", false))) if on != "" else tx("x_none")


func _goods_word(uids: Array) -> String:
	var names: Array = []
	for uid in uids:
		names.append(_good_name(int(uid)))
	return _join(names) if not names.is_empty() else tx("x_nothing")


func _good_name(uid: int) -> String:
	for e in P07TrialPacking.lay_of(state)["items"]:
		if int(e["uid"]) == uid:
			return item_name(StringName(e["id"]))
	for m in state["made"]:
		if int(m["uid"]) == uid:
			return item_name(StringName(m["id"]))
	return str(uid)


func fact_lines() -> Array[String]:
	var out: Array[String] = []
	var n := P07TrialPackingTrip.trip_no(state)
	var ph := phase()
	if ph == T.RUN:
		out.append(tx("f_run") % n)
	elif ph == T.OVER:
		out.append(tx("f_over") % n)
	else:
		out.append(tx("f_who") % n)
	var made: Array = state["made"]
	if String(state["sample"]) == P07TrialPacking.S_FULL:
		var built := made.filter(func(m): return String(m["src"]) == "made").size()
		out.append(tx("f_made_full") % [made.size(), built])
	else:
		out.append(tx("f_made_swap") % [item_name(P07TrialPacking.SWORD), P07TrialPacking.SWORD_UID, item_name(P07TrialPacking.SALVE),
			P07TrialPacking.SALVE_UID])
	return out


func slot_chip(row: Dictionary) -> String:
	var kind := String(row["kind"])
	if kind == L.LOAN:
		return tx("b_loan") % row["slot"]
	if kind == L.OWN:
		return tx("b_own") % [row["slot"], int(row["no"])]
	return tx("b_none") % row["slot"]


func slot_line(row: Dictionary) -> String:
	var line := ""
	var kind := String(row["kind"])
	if kind == L.LOAN:
		line = tx("l_loan") % [row["slot"], item_name(row["id"]), row["loan"]]
	elif kind == L.OWN:
		line = tx("l_own") % [row["slot"], int(row["no"]), item_name(row["id"])]
	else:
		return tx("l_none") % row["slot"]
	return line + (tx("l_holds") % _goods_word(row["holds"]) if not (row["holds"] as Array).is_empty() else "")


## Own bags by their number (the numbers are fixed names; the rack's own order can shift after a trip)
static func by_no(rows: Array) -> Array:
	var out := rows.duplicate()
	out.sort_custom(func(a, b): return int(a["no"]) < int(b["no"]))
	return out


func rack_line(r: Dictionary) -> String:
	var parts: Array = []
	for e in by_no(r["rack"]):
		if String(e["on"]) != "":
			parts.append(tx("x_rack_on") % [int(e["no"]), item_name(e["id"]), e["on"]])
		else:
			parts.append(tx("x_rack") % [int(e["no"]), item_name(e["id"])])
	return tx("l_rack") % _join(parts)


func off_line(r: Dictionary) -> String:
	var parts: Array = []
	var lay := P07TrialPacking.lay_of(state)
	for e in r["off"]:
		var id := &""
		for o in lay["off"]:
			if int(o["uid"]) == int(e["uid"]):
				id = StringName(o["id"])
		parts.append(tx("x_off") % [item_name(id), e["slot"]])
	return tx("l_off") % _join(parts) if not parts.is_empty() else ""


func goods_lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for g in r["goods"]:
		out.append(tx("l_good") % [item_name(g["id"]), int(g["uid"]), _slots_word("+".join(g["on"]))])
	return out


func room_line(r: Dictionary) -> String:
	return tx("l_room") % [int(r["room"]["free"]), int(r["room"]["real_free"])]


func preview_lines() -> Array[String]:
	var out: Array[String] = []
	if pending.is_empty():
		return out
	var pv: Dictionary = pending["preview"]
	match String(pending["op"]):
		"swap":
			var also := tx("p_also") % _join(Array(pv["carriers"])) if not (pv["carriers"] as PackedStringArray).is_empty() else ""
			var own_id := &"bag_leather"
			for e in P07TrialPacking.rack(state):
				if int(e["uid"]) == int(pending["own"]):
					own_id = e["id"]
			var loan_id := StringName(P07TrialPacking.slot_row(live(), String(pending["slot"]))["id"])
			out.append(tx("p_swap") % [pending["slot"], int(pv["no"]), item_name(own_id), _goods_word(pv["stays"]), also,
				item_name(loan_id), pending["slot"]])
		"unload":
			if bool(pv["ok"]):
				var moves: Array = []
				for m in pv["moves"]:
					moves.append(tx("p_move") % [item_name(m["id"]), (m["to"] as Vector2i).x, (m["to"] as Vector2i).y])
				out.append(tx("p_unload") % [pending["slot"], _join(moves) if not moves.is_empty() else tx("p_empty")])
			else:
				var stuck: Array = []
				for m in pv.get("stuck", []):
					stuck.append(int(m["uid"]))
				out.append(tx("p_stuck") % [pending["slot"], _goods_word(stuck)])
		"depart":
			out.append(tx("p_depart"))
			var carry: Array = []
			for e in pv["carry"]:
				var row := P07TrialPacking.slot_row(live(), String(e["slot"]))
				if String(e["kind"]) == L.LOAN:
					carry.append(tx("x_carry_loan") % [e["slot"], item_name(row["id"])])
				else:
					carry.append(tx("x_carry_own") % [e["slot"], int(e["no"]), item_name(row["id"])])
			out.append(tx("p_carry") % _join(carry))
			var left: Array = []
			for e in pv["left"]:
				left.append(tx("x_carry_loan") % [e["slot"], item_name(_off_id(int(e["uid"])))])
			out.append(tx("p_left") % _join(left))
			var rk: Array = []
			for e in by_no(pv["rack"]):
				rk.append(tx("x_rack") % [int(e["no"]), item_name(e["id"])])
			out.append(tx("p_rack") % _join(rk))
			out.append(tx("p_goods") % _goods_word((pv["goods"] as Array).map(func(g): return int(g["uid"]))))
			out.append(tx("p_go"))
	return out


func _off_id(uid: int) -> StringName:
	for o in P07TrialPacking.lay_of(state)["off"]:
		if int(o["uid"]) == uid:
			return StringName(o["id"])
	return &"bag_leather"


func gap_text(gap: String) -> String:
	if gap == P07TrialPacking.G_ROOM:
		return tx("gap_room") % int(live()["need"])
	return tx("gap_" + gap)


func verdict_line() -> String:
	if result.is_empty():
		return ""
	var r: Dictionary = result["look"]
	if not goal_open:
		return tx("v_free")
	if bool(r["met"]):
		return tx("v_met") % [int(P07TrialPacking.slot_row(r, P07TrialPacking.TARGET)["no"]), int(r["room"]["free"])]
	var gaps: Array = []
	for g in r["gaps"]:
		gaps.append(gap_text(String(g)))
	return tx("v_miss") % _join(gaps)


func _bag_word(b: Dictionary, id: StringName) -> String:
	var kind := String(b["kind"])
	if kind == L.LOAN:
		return tx("x_off") % [item_name(id), b["loan"]]
	if kind == L.OWN:
		return tx("x_rack") % [int(b["no"]), item_name(id)]
	return tx("x_none")


func compare_lines() -> Array[String]:
	var out: Array[String] = []
	if result.is_empty():
		return out
	var c: Dictionary = result["compare"]
	var start_look := P07TrialPacking.look(P07TrialPacking.fresh(String(state["sample"])))
	out.append(tx("c_head"))
	for row in c["slots"]:
		if bool(row["changed"]):
			var id_from := StringName(P07TrialPacking.slot_row(start_look, String(row["slot"]))["id"])
			var id_to := StringName(P07TrialPacking.slot_row(result["look"], String(row["slot"]))["id"])
			out.append(tx("c_slot") % [row["slot"], _bag_word(row["from"], id_from), _bag_word(row["to"], id_to)])
			if String(row["from"]["kind"]) != "" and String(row["to"]["kind"]) == "":
				var n := (P07TrialPacking.slot_row(start_look, String(row["slot"]))["cells"] as Array).size()
				out.append(tx("c_lost") % [row["slot"], n, n])
	for e in c["back"]:
		out.append(tx("c_back") % [item_name(_off_id(int(e["uid"]))), e["loan"]])
	for e in c["own_in"]:
		var id := &"bag_leather"
		for k in P07TrialPacking.rack(state):
			if int(k["uid"]) == int(e["uid"]):
				id = k["id"]
		out.append(tx("c_own") % [int(e["no"]), item_name(id), e["slot"]])
	if bool(c["goods_same"]):
		out.append(tx("c_same") % (result["look"]["goods"] as Array).size())
	else:
		out.append(tx("c_diff") % [_goods_word(c["missing"]), _goods_word(c["extra"])])
	for m in c["moved"]:
		out.append(tx("c_moved") % [item_name(m["id"]), _slots_word(String(m["from"])), _slots_word(String(m["to"]))])
	out.append(tx("c_free") % [int(c["free"][0]), int(c["free"][1])])
	return out


func hint_lines() -> Array[String]:
	var out: Array[String] = []
	if hint_level <= 0 or result.is_empty():
		return out
	for h in P07TrialPacking.hint(result["look"], hint_level):
		out.append((tx("h_n") % [int(h["level"]), P07TrialPacking.HINT_MAX]) + hint_text(h))
	return out


func hint_text(h: Dictionary) -> String:
	match String(h["key"]):
		"goods":
			return tx("h_goods") % _join([_goods_word(h["missing"]), _goods_word(h["extra"])])
		"keep":
			return tx("h_keep") % _join(h["slots"])
		"sword":
			return tx("h_sword") % _slots_word(String(h["on"]))
		"room":
			return tx("h_room") % [int(h["free"]), int(h["need"])]
	return tx("h_" + String(h["key"]))


func to_text(to: String) -> String:
	return tx("to_" + to)


func ledger_lines() -> Array[String]:
	var out: Array[String] = []
	if phase() != T.OVER or (state.get("rows", []) as Array).is_empty():
		return out
	out.append(tx("t_ledger"))
	var group := ""
	for r in P07TrialPackingTrip.ledger(state["rows"]):
		if String(r["group"]) != group:
			group = String(r["group"])
			out.append(tx("t_" + group))
		var nm := item_name(r["id"])
		if String(r["group"]) == P07TrialPackingTrip.ROW_LOAN or String(r["group"]) == P07TrialPackingTrip.ROW_LEFT:
			nm = tx("x_off") % [nm, r["src"]]
		elif String(r["group"]) == P07TrialPackingTrip.ROW_OWN:
			nm = tx("x_rack") % [P07TrialPacking.own_no(state, int(r["uid"])), nm]
		out.append(tx("t_row") % [nm, int(r["uid"]), to_text(String(r["to"]))])
	var c := P07TrialPackingTrip.check(state)
	if P07TrialPackingTrip.check_empty(c):
		out.append(tx("t_ok"))
	else:
		var bad: Array = []
		for k in c:
			if not (c[k] as Array).is_empty():
				bad.append("%s %s" % [k, c[k]])
		out.append(tx("t_bad") % "; ".join(PackedStringArray(bad)))
	if trip_result.has("contrast"):
		var con: Dictionary = trip_result["contrast"]
		out.append(tx("t_start") % loans_to(con["start"]["ledger"]))
		out.append(tx("t_chosen") % loans_to(con["chosen"]["ledger"]))
	return out


## Every lent bag of a ledger with its number and where it went, by slot
func loans_to(rows: Array) -> String:
	var parts: Array = []
	for r in rows:
		var g := String(r["group"])
		if g == P07TrialPackingTrip.ROW_LOAN or g == P07TrialPackingTrip.ROW_LEFT:
			parts.append([String(r["src"]), tx("x_loan_to") % [tx("x_off") % [item_name(r["id"]), r["src"]], int(r["uid"]), to_text(String(r["to"]))]])
	parts.sort_custom(func(a, b): return String(a[0]) < String(b[0]))
	return tx("x_semi").join(PackedStringArray(parts.map(func(e): return String(e[1]))))


func trip_lines() -> Array[String]:
	var out: Array[String] = []
	var n := P07TrialPackingTrip.trip_no(state)
	if phase() == T.RUN:
		out.append(tx("t_run") % int(state["acc"]["trip"]["map"]))
	elif phase() == T.PREP and n > 1:
		var off := P07TrialPackingTrip.offered(state)
		var loans: Array = []
		for e in off["loans"]:
			loans.append("%s %s" % [e["slot"], e["loan"]])
		var owns: Array = []
		for uid in off["owns"]:
			owns.append(tx("x_no") % P07TrialPacking.own_no(state, int(uid)))
		out.append(tx("t_next") % [n, _join(loans), _join(owns)])
	return out


## Every line on the left / right, in order
func list_text() -> String:
	return _texts(_list)


func report_text() -> String:
	return _texts(_right)


static func _texts(box: Node) -> String:
	var out: PackedStringArray = []
	if box == null:
		return ""
	for c in box.get_children():
		if c is Label:
			out.append((c as Label).text)
		elif c is Button:
			out.append((c as Button).text)
		elif c is Container:
			var inner := _texts(c)
			if inner != "":
				out.append(inner)
	return "\n".join(out)


## The board as text rows (what the grid draws): a slot letter on a bag's free cell (upper case lent, lower case own),
## * on a good, a lit good #, . no bag
func board_rows() -> Array[String]:
	var out: Array[String] = []
	var r := live()
	var dims: Vector2i = P07TrialPacking.lay_of(state)["size"]
	var cells := bag_cells()
	var lit := {}
	if slot != "":
		for uid in P07TrialPacking.highlight(r, slot)["items"]:
			lit[int(uid)] = true
	for g in r["goods"]:
		for c in g["cells"]:
			cells[c] = "#" if lit.has(int(g["uid"])) or int(g["uid"]) == good else "*"
	for y in dims.y:
		var line := ""
		for x in dims.x:
			line += String(cells.get(Vector2i(x, y), "."))
		out.append(line)
	return out


## Each bag cell's slot letter (upper case lent, lower case own), goods or not
func bag_cells() -> Dictionary:
	var cells := {}
	for row in live()["slots"]:
		for c in row["cells"]:
			cells[c] = String(row["slot"]) if String(row["kind"]) == L.LOAN else String(row["slot"]).to_lower()
	return cells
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


func _chip(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := StoneChip.make(text, cb)
	b.set_pressed_no_signal(on)
	flow.add_child(b)
	return b


func _key(flow: HFlowContainer, text: String, cb: Callable, off: bool = false) -> Button:
	var b := UiTheme.make_stone_button(text, cb)
	b.disabled = off
	b.focus_mode = Control.FOCUS_ALL
	flow.add_child(b)
	return b


func _toggle(flow: HFlowContainer, text: String, on: bool, cb: Callable) -> Button:
	var b := _key(flow, text, cb)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _refresh_list() -> void:
	_clear(_list)
	sample_keys.clear()
	slot_keys.clear()
	swap_keys.clear()
	good_keys.clear()
	nudge_keys.clear()
	trip_keys.clear()
	unload_key = null
	put_key = null
	go_key = null
	cancel_key = null
	restore_key = null
	try_key = null
	var sample := String(state["sample"])
	var ph := phase()
	var first := P07TrialPackingTrip.trip_no(state) == 1
	_line_in(_list, tx("g_sample"), 17, GOLD)
	var samples := _flow(_list, "Samples")
	for s in P07TrialPacking.ORDER:
		var at := String(s)
		sample_keys[at] = _chip(samples, tx("s_" + at), at == sample, func(): pick_sample(at))
	for line in fact_lines():
		_line_in(_list, line, 15, INK)
	_line_in(_list, tx("r_rule"), 14, DIM)
	if ph == T.PREP and first:
		var goal_row := _flow(_list, "Goal")
		try_key = UiTheme.make_stone_button(tx("k_fold") if goal_open else tx("k_try"), toggle_goal)
		goal_row.add_child(try_key)
		if goal_open:
			_line_in(_list, tx("goal") % int(live()["need"]), 16, GOLD)
	if ph == T.PREP:
		_refresh_bags()
		_refresh_goods()
	_line_in(_list, tx("g_trip"), 17, GOLD)
	var trip := _flow(_list, "Trip")
	if ph == T.PREP:
		trip_keys["depart"] = _key(trip, tx("k_depart"), ask_depart)
	elif ph == T.RUN:
		trip_keys["save"] = _key(trip, tx("k_save"), save_load)
		trip_keys["extract"] = _key(trip, tx("k_extract"), extract)
	elif ph == T.OVER:
		trip_keys["again"] = _key(trip, tx("k_again"), settle_again)
		trip_keys["load"] = _key(trip, tx("k_load"), load_again)
		trip_keys["next"] = _key(trip, tx("k_next"), next_trip)
	if not pending.is_empty():
		var row := _flow(_list, "Pending")
		var can_go := String(pending["op"]) != "unload" or bool(pending["preview"]["ok"])
		if can_go:
			go_key = _key(row, tx("k_go"), go)
		cancel_key = _key(row, tx("k_cancel"), cancel)


func _refresh_bags() -> void:
	var r := live()
	_line_in(_list, tx("g_bags"), 17, GOLD)
	var row := _flow(_list, "Slots")
	for s in r["slots"]:
		var at := String(s["slot"])
		slot_keys[at] = _toggle(row, slot_chip(s), at == slot, func(): select_slot(at))
	restore_key = _key(row, tx("k_restore"), restore)
	if slot == "":
		return
	var picked := P07TrialPacking.slot_row(r, slot)
	var keys := _flow(_list, "SlotKeys")
	if String(picked["kind"]) == "":
		put_key = _key(keys, tx("k_put") % slot, func(): put_back(slot))
		return
	for e in by_no(r["rack"]):
		if String(e["on"]) != "":
			continue
		var uid := int(e["uid"])
		swap_keys[uid] = _key(keys, tx("k_swap") % [int(e["no"]), item_name(e["id"])], func(): ask_swap(uid))
	unload_key = _key(keys, tx("k_unload") % slot, ask_unload)


func _refresh_goods() -> void:
	var r := live()
	_line_in(_list, tx("g_goods"), 17, GOLD)
	var row := _flow(_list, "Goods")
	for g in r["goods"]:
		var uid := int(g["uid"])
		good_keys[uid] = _toggle(row, "%s %d" % [item_name(g["id"]), uid], uid == good, func(): select_good(uid))
	if good == 0:
		return
	var keys := _flow(_list, "Nudge")
	for dir in ["left", "right", "up", "down"]:
		var d := String(dir)
		nudge_keys[d] = _key(keys, tx("k_" + d), func(): nudge(d))
	nudge_keys["turn"] = _key(keys, tx("k_turn"), turn)


func _refresh_right() -> void:
	_clear(_right)
	board = null
	var verdict := verdict_line()
	if verdict != "":
		_line_in(_right, verdict, 16, GOOD if bool(result["look"]["met"]) and goal_open else GOLD)
	if notice != "":
		_line_in(_right, notice, 15, GOLD)
	var r := live()
	if phase() != T.OVER:     # once settled, the ledger below says where everything went
		_draw_board()
		for s in r["slots"]:
			_line_in(_right, slot_line(s), 15, INK)
		_line_in(_right, rack_line(r), 15, INK)
		var off := off_line(r)
		if off != "":
			_line_in(_right, off, 15, INK)
		for line in goods_lines(r):
			_line_in(_right, line, 14, DIM)
		_line_in(_right, room_line(r), 15, INK)
	for line in trip_lines():
		_line_in(_right, line, 15, INK)
	_preview_at = null
	for line in preview_lines():
		var at := _line_in(_right, line, 15, GOLD)
		if _preview_at == null:
			_preview_at = at
	if result.is_empty() and can_confirm():
		_line_in(_right, tx("e_confirm"), 15, DIM)
	for line in compare_lines():
		_line_in(_right, line, 15, INK)
	for line in hint_lines():
		_line_in(_right, line, 15, INK)
	for line in ledger_lines():
		_line_in(_right, line, 15, INK)


## A good sits as a square inside its bag cell's colour, so the bag under it still shows
func _draw_board() -> void:
	var rows := board_rows()
	var under := bag_cells()
	board = GridContainer.new()
	board.name = "Board"
	board.columns = rows[0].length() if not rows.is_empty() else 1
	for y in rows.size():
		var line := rows[y]
		for i in line.length():
			var ch := line[i]
			var bag := String(under.get(Vector2i(i, y), "."))
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(CELL, CELL)
			cell.color = TINT_NONE if bag == "." else (TINT_LOAN if bag == bag.to_upper() else TINT_OWN)
			if ch == "*" or ch == "#":
				var inner := ColorRect.new()
				inner.color = TINT_LIT if ch == "#" else TINT_GOOD
				inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				var inset := 4 if bag != "." else 0
				inner.offset_left = inset
				inner.offset_top = inset
				inner.offset_right = -inset
				inner.offset_bottom = -inset
				cell.add_child(inner)
			var mark := Label.new()
			mark.text = ch.to_upper() if ch != "." and ch != "*" and ch != "#" else ""
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			UiTheme.label(mark, 12, INK)
			cell.add_child(mark)
			board.add_child(cell)
	_right.add_child(board)


func _refresh_keys() -> void:
	if confirm_key == null:
		return
	confirm_key.disabled = not can_confirm()
	undo_key.disabled = history.is_empty()
	hint_key.disabled = not can_hint()


func _refresh() -> void:
	if _list == null:
		return
	_keep_left = scroll_of(_list).scroll_vertical
	_anchor = null
	_reveal = null
	_refresh_list()
	_refresh_right()
	_refresh_keys()
	scroll_of(_right).scroll_vertical = 0
	_follow = 6
	set_process(true)


func _process(_delta: float) -> void:
	if _follow <= 0 or _list == null:
		set_process(false)
		return
	_follow -= 1
	var sc := scroll_of(_list)
	if is_instance_valid(_anchor) and _anchor.is_inside_tree() and sc.is_ancestor_of(_anchor):
		sc.ensure_control_visible(_anchor)
	else:
		sc.scroll_vertical = _keep_left
	var rs := scroll_of(_right)
	if is_instance_valid(_reveal) and _reveal.is_inside_tree() and rs.is_ancestor_of(_reveal):
		rs.ensure_control_visible(_reveal)
#endregion
