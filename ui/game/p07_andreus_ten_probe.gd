## P07-L1-18 A1：地图上的「探头」（安德烈乌斯持 01S3）。站在已知、未交战的固定战点旁边时，每个目标一行：洞察几层、
## 付 1／2／3 点的键；选了点数先给看代价（倒计时从几到几、洞察从几到几），再按「确认」才付。走开、目标打完了就收掉。
## 底部居中，在「已脱身」那块上面。付的事交 [method GameFlow.ten_probe]（倒计时、猎手、判负走原路）。
## QA-Action-Ledger probe-focus（Codex 答 #1699）：能付的档和「确认」进键盘顺序（灰着的跳过）。档位键是 [PickKey]：已选深底浅字、
## 焦点一圈暗金外框、悬停只换边线；「确认」只加同样的焦点外框（[FocusRing]）。只移焦点不改档、不扣时，选了档要另按「确认」
class_name P07AndreusTenProbe
extends PanelContainer

const KEY_SIZE := Vector2(72, 34)
const OK_SIZE := Vector2(110, 34)
const BOTTOM := 150.0

var flow: GameFlow = null
var _rows: Dictionary = {}     # 目标点号 → {node, head, keys, ok, line, note}
var _pick: Dictionary = {}     # 目标点号 → 选的点数
## QA-Action-Ledger probe-focus r2：地图上开着遮罩弹窗时为真（地图给；没给 = 不拦）。档位、「确认」被按下时先看它，
## 开着就不选档、不付（失败重建后程序自己选回原档走 [method failed]，不受它管）
var blocked := Callable()


func _init(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "TenProbe"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var col := VBoxContainer.new()
	col.name = "Rows"
	add_child(col)
	var run := flow.run
	for t in P07AndreusTen.targets_near(run, run.travel.current_id):
		col.add_child(_row(t))
	resized.connect(_place)


## 地图这一刻要不要这块：持探头、站在至少一个目标旁边、地图上空着
static func wanted(run: RunState) -> bool:
	if not P07AndreusTen.holds(run, P07AndreusTen.PROBE) or run.travel == null or run.phase != RunState.Phase.ON_MAP:
		return false
	if not run.events.pending_battle.is_empty() or not run.events.pending.is_empty():
		return false
	return not P07AndreusTen.targets_near(run, run.travel.current_id).is_empty()


func _row(t: MapNode) -> Control:
	var run := flow.run
	var box := VBoxContainer.new()
	box.name = "Probe_%d" % t.id
	var head := UiTheme.hbox(10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(head)
	var title := UiTheme.make_label(_title(t), 15, UiTheme.INK)
	title.name = "Head"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(title)
	var keys: Array[Button] = []
	var paid := P07AndreusTen.probe_paid(run, t)
	if paid > 0:
		var done := UiTheme.make_label(P07AndreusTen.tx("probe_done") % paid, 14, UiTheme.INK)
		done.name = "Done"
		head.add_child(done)
	else:
		for n in range(1, 4):
			var k := _pay_key(t, n, false)
			head.add_child(k)
			keys.append(k)
	var ok := UiTheme.flat_key(P07AndreusTen.tx("probe_ok"), UiTheme.PAPER, LevelPickPanel.KEY_LINE, LevelPickPanel.KEY_HOVER,
		UiTheme.INK, OK_SIZE, 14)
	ok.name = "Confirm"
	ok.disabled = true
	FocusRing.add(ok)     # QA-Action-Ledger probe-focus：灰着不进键盘顺序，亮了才进
	ok.visible = paid <= 0
	ok.pressed.connect(_tap_ok.bind(t.id))
	head.add_child(ok)
	var line := UiTheme.make_label("", 13, UiTheme.INK)
	line.name = "Cost"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.visible = false
	box.add_child(line)
	var note := UiTheme.make_label("", 13, UiTheme.INK_WARN)     # QA-Action-Ledger ten-write：写档没成功的那一句
	note.name = "SaveNote"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.visible = false
	box.add_child(note)
	_rows[t.id] = {"node": t, "head": head, "keys": keys, "ok": ok, "line": line, "note": note}
	return box


## 「付 n」一枚签（[param on] = 这一档是现在选的）。付不了的灰着、悬停说为什么、不进键盘顺序
func _pay_key(t: MapNode, n: int, on: bool) -> Button:
	var why := P07AndreusTen.probe_why(flow.run, t, n)
	var k := PickKey.make(P07AndreusTen.tx("probe_key") % n, on and why == "", KEY_SIZE, 14)
	k.name = "Pay%d" % n
	if why != "":
		k.disabled = true
		k.tooltip_text = P07AndreusTen.tx(why)
		k.focus_mode = Control.FOCUS_NONE
	k.pressed.connect(_tap_pay.bind(t.id, n))
	return k


func _title(t: MapNode) -> String:
	var parts: Array[String] = [P07AndreusTen.tx("probe_head")]
	var m := P07AndreusTen.marks(flow.run, t)
	if m > 0:
		parts.append(P07AndreusTen.tx("marks") % m)
	parts.append(P07AndreusTen.tx("insight") % P07AndreusTen.insight(flow.run, t))
	return " · ".join(parts)


## 选点数：选中的那枚换成深底（签就地重造，焦点留在同名的签上），给看代价，「确认」亮起
func choose(target: int, n: int) -> Dictionary:
	if not _rows.has(target):
		return {}
	var row: Dictionary = _rows[target]
	var head := row["head"] as Control
	var keep := PickKey.focused_name(head)
	var keys: Array = row["keys"]
	for i in keys.size():
		var old := keys[i] as Button
		var at := old.get_index()
		var fresh := _pay_key(row["node"], i + 1, i + 1 == n)
		head.remove_child(old)
		old.queue_free()
		head.add_child(fresh)
		head.move_child(fresh, at)
		keys[i] = fresh
	PickKey.refocus(head, keep)
	var q := P07AndreusTen.probe_quote(flow.run, row["node"], n)
	var line := row["line"] as Label
	if int(q["left"]) >= 0:
		line.text = P07AndreusTen.tx("probe_cost") % [int(q["left"]), int(q["after"]), int(q["insight"]),
			int(q["insight"]) + int(q["gain"])]
	else:
		line.text = P07AndreusTen.tx("probe_cost_free") % [int(q["insight"]), int(q["insight"]) + int(q["gain"])]
	var first := P07AndreusTen.foe_first(flow.run, row["node"])     # 预演：敌方首击从几秒到几秒
	if first >= 0:
		line.text += " · " + P07AndreusTen.tx("first_at") % [P07AndreusTen._secs(first + P07AndreusTenInsight.delay_of(int(q["insight"]))),
			P07AndreusTen._secs(first + P07AndreusTenInsight.delay_of(int(q["insight"]) + int(q["gain"])))]
	line.visible = true
	(row["ok"] as Button).disabled = String(q["why"]) != ""
	FocusRing.sync(row["ok"])
	_pick[target] = n
	return q


## 「确认」：付选好的点数（"" = 付了；这块随地图刷新重建。写档没成功 = 地图整页重建，新的这块见 [method failed]）
func confirm(target: int) -> String:
	if not _pick.has(target) or not _rows.has(target):
		return P07AndreusTen.X_RANGE
	var ok := (_rows[target] as Dictionary)["ok"] as Button
	if ok.disabled:
		return P07AndreusTen.X_RANGE
	ok.disabled = true
	var why := flow.ten_probe(target, int(_pick[target]))
	if why != "":
		ok.disabled = false
	return why


## QA-Action-Ledger ten-write：上一次「确认」写档没成功、整局已退回付之前（这块随地图重建）：选回原来的点数、写「保存失败，本次操作
## 未生效。请重试。」。不自动重试；再失败还是这一句，付成了这块重建就没了。
## probe-focus：[param focus] 为真（地图上没开着弹窗）时焦点回这个目标的「确认」；它不能按就回这一行仍能按的档（选中的优先），
## 这一行都不能按就不动焦点 —— 不跳到别的敌人那一行
func failed(target: int, n: int, focus: bool = true) -> void:
	if not _rows.has(target):
		return
	choose(target, n)
	var row: Dictionary = _rows[target]
	var note := row["note"] as Label
	note.text = P07AndreusTen.tx(P07AndreusTen.X_SAVE)
	note.visible = true
	if not focus:
		return
	var to := _back_to(row)
	if to == null:
		return
	if to.is_visible_in_tree():
		to.grab_focus()
	else:
		to.grab_focus.call_deferred()


func _back_to(row: Dictionary) -> Button:
	var ok := row["ok"] as Button
	if not ok.disabled and ok.focus_mode != Control.FOCUS_NONE:
		return ok
	var spare: Button = null
	for k in row["keys"]:
		var b := k as Button
		if b.disabled or b.focus_mode == Control.FOCUS_NONE:
			continue
		if PickKey.is_on(b):
			return b
		if spare == null:
			spare = b
	return spare


func _busy() -> bool:
	return blocked.is_valid() and bool(blocked.call())


func _tap_pay(target: int, n: int) -> void:
	if not _busy():
		choose(target, n)


func _tap_ok(target: int) -> void:
	if not _busy():
		confirm(target)


func _ready() -> void:
	_place()


func _place() -> void:
	var host := get_parent_area_size()
	position = Vector2((host.x - size.x) / 2.0, host.y - size.y - BOTTOM)


func row_of(target: int) -> Dictionary:
	return _rows.get(target, {})
