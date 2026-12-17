## QA-Action-Ledger#probe-focus（Codex 答 #1699）：探头块能付的档和「确认」可用键盘 —— 灰着的跳过；只移焦点不改档、不扣时；
## 选档（回车）后签就地换成深底、焦点留在这枚签上，再移到「确认」回车才付；焦点是签外一圈独立的框，已选是底色。
## 保存失败退回后焦点回原目标的「确认」，连续失败仍在它上面，撤去挡写后回车只付一次；「确认」不能按就回这一行仍能按的档，
## 不跳到别的敌人那一行；开着弹窗（[param focus] 假）不动焦点。键盘 = 焦点链（[method Control.find_next_valid_focus]）+ 对焦点键发 pressed。
extends RefCounted

const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TF := preload("res://tests/ui/test_p07_andreus_ten_flow.gd")
const W := preload("res://tests/run/test_qa_ten_write.gd")
const WU := preload("res://tests/ui/test_qa_ten_write_ui.gd")


static func _owner(n: Node) -> Control:
	return n.get_viewport().gui_get_focus_owner() if n != null and n.is_inside_tree() else null


## Tab：从当前焦点往下走一格，跳过不接焦点的
static func _tab(n: Node) -> Control:
	var at := _owner(n)
	var next := at.find_next_valid_focus() if at != null else null
	if next != null:
		next.grab_focus()
	return next


## 回车：按下焦点所在的键
static func _enter(n: Node) -> void:
	var at := _owner(n) as BaseButton
	if at != null and not at.disabled:
		at.pressed.emit()


## 出发、站到目标旁边、欠着的选牌选掉；返回 [游戏, 目标点号]（找不到 = []）
static func _ready_box(root: Window) -> Array:
	WU._unstale()
	var got := TF._beside(root, true)
	if got.is_empty():
		return []
	WU._settle(got[0])
	return [got[0], (got[3] as MapNode).id]


static func frame_keyboard(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-18 探头块键盘：能付的档与「确认」进焦点链、灰的跳过；移焦点不改档不扣时；回车选档、再到「确认」回车；失败后焦点回「确认」，撤去后只付一次（中英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var got := _ready_box(root)
		t.check(not got.is_empty(), "%s：出发、站到目标旁边" % lang)
		if got.is_empty():
			continue
		var g: Node = got[0]
		var tid: int = got[1]
		var flow: GameFlow = g.flow
		var box: P07AndreusTenProbe = g.base().probe_box()
		var row := box.row_of(tid) if box != null else {}
		if row.is_empty():
			t.check(false, "%s：探头块和目标一行" % lang)
			R._free(g)
			continue
		var keys: Array = row["keys"]
		var ok := row["ok"] as Button
		var modes: Array = []
		for k in keys:
			modes.append((k as Button).focus_mode if not (k as Button).disabled else -1)
		t.eq([modes, ok.focus_mode, ok.disabled], [[Control.FOCUS_ALL, Control.FOCUS_ALL, Control.FOCUS_ALL], Control.FOCUS_NONE, true],
			"%s：三档都能付、都进焦点链；「确认」没选档时灰着、跳过" % lang)
		t.eq([ok.has_theme_stylebox_override("focus"), (keys[0] as Button).has_theme_stylebox_override("focus")], [true, true],
			"%s：档和确认都有焦点外框" % lang)
		var clock0 := flow.run.travel.clock.total
		(keys[0] as Button).grab_focus()
		var hop := _tab(box)
		t.eq([hop == keys[1], PickKey.is_on(keys[0]), PickKey.is_on(keys[1]), ok.disabled, flow.run.travel.clock.total],
			[true, false, false, true, clock0], "%s：Tab 从「付 1」到「付 2」：没选档、确认仍灰、没扣时" % lang)
		_enter(box)
		keys = row["keys"]
		var at := _owner(box)
		t.eq([at == keys[1], String(at.name) if at != null else "", PickKey.is_on(keys[1]), PickKey.is_on(keys[0]), ok.disabled, ok.focus_mode,
			flow.run.travel.clock.total], [true, "Pay2", true, false, false, Control.FOCUS_ALL, clock0],
			"%s：回车选「付 2」：这枚换成深底、焦点留在它上面、确认亮起进焦点链、还没扣时" % lang)
		_tab(box)
		_tab(box)
		t.eq(_owner(box) == ok, true, "%s：再 Tab 两下（付 3 → 确认）" % lang)
		t.check(flow.save(), "%s：先存一次" % lang)
		var tmp := W._block(t, flow)
		var map1 = g.base()
		_enter(box)
		var map2 = g.base()
		box = map2.probe_box() if map2 != null else null
		row = box.row_of(tid) if box != null else {}
		var ok2: Button = row.get("ok", null)
		t.eq([map2 != map1, ok2 != null and _owner(box) == ok2, flow.run.travel.clock.total, PickKey.is_on(row["keys"][1]) if not row.is_empty() else false],
			[true, true, clock0, true], "%s：回车确认、写档失败：地图重建，焦点回这个目标的「确认」，选的还是「付 2」，没扣时" % lang)
		_enter(box)
		var map3 = g.base()
		box = map3.probe_box() if map3 != null else null
		row = box.row_of(tid) if box != null else {}
		var ok3: Button = row.get("ok", null)
		t.eq([map3 != map2, ok3 != null and _owner(box) == ok3, flow.run.travel.clock.total], [true, true, clock0],
			"%s：再回车、再失败：焦点仍在「确认」，仍没扣时" % lang)
		W._unblock(t, tmp)
		_enter(box)
		t.eq([flow.run.travel.clock.total - clock0, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid))], [2, 2],
			"%s：撤去挡写再回车：只付一次（走 2 步的时间、已探 2）" % lang)
		g.base().refresh()
		box = g.base().probe_box()
		row = box.row_of(tid) if box != null else {}
		t.eq([row.get("keys", []).size(), (row["ok"] as Button).visible if not row.is_empty() else true], [0, false],
			"%s：付成了这一行只写「已探」，没有档和确认" % lang)
		R._free(g)
	UiText.lang = was


static func frame_back_to(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-18 失败回焦的退路：「确认」不能按就回这一行仍能按的档，不跳到别的敌人那一行；开着弹窗不动焦点")
	var was := UiText.lang
	UiText.lang = "zh"
	var got := _ready_box(root)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		UiText.lang = was
		return
	var g: Node = got[0]
	var tid: int = got[1]
	var box: P07AndreusTenProbe = g.base().probe_box()
	var row := box.row_of(tid) if box != null else {}
	if row.is_empty():
		t.check(false, "探头块和目标一行")
		R._free(g)
		UiText.lang = was
		return
	box.failed(tid, 4)     # 构造：选一档付不了的点数（4，超出 1～3）→ 确认灰着
	var keys: Array = row["keys"]
	t.eq([(row["ok"] as Button).disabled, _owner(box) == keys[0]], [true, true], "确认灰着：焦点回这一行第一枚能按的档（付 1）")
	box.failed(tid, 3)
	t.eq(_owner(box) == row["ok"], true, "能按：焦点回确认")
	(row["keys"][0] as Button).grab_focus()
	box.failed(tid, 2, false)
	t.eq(_owner(box) == row["keys"][0], true, "开着弹窗（focus 假）：焦点不动")
	var others: Array = []
	for id in P07AndreusTen.targets_near(g.flow.run, g.flow.run.travel.current_id):
		if (id as MapNode).id != tid and not box.row_of((id as MapNode).id).is_empty():
			others.append(box.row_of((id as MapNode).id)["ok"])
	box.failed(tid, 4)
	t.check(not others.has(_owner(box)), "退路不落到别的敌人那一行的确认（旁边还有 %d 个目标）" % others.size())
	R._free(g)
	UiText.lang = was


## r2 用真按键：经视口送按下、松开（[method Viewport.push_input]），不直接发 pressed
static func _key(n: Node, code: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = down
		n.get_viewport().push_input(ev)


## 地图这一屏里眼下还能接键盘焦点的键，不在 [param top] 里的个数（看实际生效的焦点方式，含整枝停用）
static func _outside(map: Control, top: Control) -> int:
	var n := 0
	var stack: Array[Node] = [map]
	while not stack.is_empty():
		var at: Node = stack.pop_back()
		stack.append_array(at.get_children())
		var c := at as Control
		if c == null or c == top or not c.is_visible_in_tree() or c.get_focus_mode_with_override() == Control.FOCUS_NONE:
			continue
		if top == null or not top.is_ancestor_of(c):
			n += 1
	return n


## 欠一次升级选牌（加经验直到欠着）
static func _owe_pick(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	var guard := 0
	while lv != null and lv.pending() <= 0 and guard < 40:
		lv.gain(50.0, &"test")
		guard += 1
	return lv != null and lv.pending() > 0


## 选掉欠着的牌、持回十牌、收起选牌窗；收起的遮罩当场移出树（真机里是这一帧末尾 free 时移出，触发同一个钩子）
static func _close_pick(g: Node) -> void:
	var run: RunState = g.flow.run
	var lv := LevelModule.of(run)
	var guard := 0
	while lv != null and lv.pending() > 0 and guard < 12 and lv.pick(0) != &"":
		guard += 1
	WU.TT._hold(run, TF.CARDS)
	var map = g.base()
	var shade: Control = map._level_pick
	map._drop_level_pick()
	if shade != null and shade.get_parent() == map:
		map.remove_child(shade)


static func frame_modal(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger probe-focus r2 · 写档失败重建后弹出升级选牌：Tab 落不到背后的探头块和读数，回车付不出；关了选牌窗才能选、确认只付一次（中英，真按键）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var got := _ready_box(root)
		t.check(not got.is_empty(), "%s：出发、站到目标旁边" % lang)
		if got.is_empty():
			continue
		var g: Node = got[0]
		var tid: int = got[1]
		var flow: GameFlow = g.flow
		var box: P07AndreusTenProbe = g.base().probe_box()
		var row := box.row_of(tid) if box != null else {}
		if row.is_empty():
			t.check(false, "%s：探头块和目标一行" % lang)
			R._free(g)
			continue
		var clock0 := flow.run.travel.clock.total
		(row["keys"][0] as Button).grab_focus()
		_key(box, KEY_TAB)
		_key(box, KEY_ENTER)
		row = box.row_of(tid)
		t.eq([String(_owner(box).name) if _owner(box) != null else "", PickKey.is_on(row["keys"][1]), flow.run.travel.clock.total],
			["Pay2", true, clock0], "%s：真按键 Tab、回车选「付 2」，焦点留在它上面，没扣时" % lang)
		_key(box, KEY_TAB)
		_key(box, KEY_TAB)
		t.eq(_owner(box) == row["ok"], true, "%s：再 Tab 两下到「确认」" % lang)
		t.check(flow.save(), "%s：先存一次" % lang)
		var tmp := W._block(t, flow)
		t.check(_owe_pick(flow.run), "%s：再欠一次升级选牌" % lang)
		var map1 = g.base()
		_key(box, KEY_ENTER)
		var map2 = g.base()
		if map2 != null and map2._level_pick == null:
			map2.show_level_pick()
		var top: Control = map2._level_pick if map2 != null else null
		box = map2.probe_box() if map2 != null else null
		row = box.row_of(tid) if box != null else {}
		t.eq([map2 != map1, top != null, map2.shade_open() if map2 != null else false, flow.run.travel.clock.total,
			PickKey.is_on(row["keys"][1]) if not row.is_empty() else false], [true, true, true, clock0, true],
			"%s：回车确认、写档失败：地图重建、选牌窗开着；探头仍选着「付 2」，没扣时" % lang)
		if top == null or row.is_empty():
			W._unblock(t, tmp)
			R._free(g)
			continue
		var ok := row["ok"] as Button
		var o := _owner(box)
		t.eq([o == null or top.is_ancestor_of(o), _outside(map2, top), ok.get_focus_mode_with_override(),
			(row["keys"][1] as Button).get_focus_mode_with_override()], [true, 0, Control.FOCUS_NONE, Control.FOCUS_NONE],
			"%s：选牌窗开着：焦点不在背后；整屏能接焦点的只剩选牌窗里的；探头档和「确认」实际不接焦点" % lang)
		root.gui_release_focus()
		var strays: Array = []
		for i in 6:
			_key(box, KEY_TAB)
			var f := _owner(box)
			if f != null and map2.is_ancestor_of(f) and not top.is_ancestor_of(f):
				strays.append(String(f.name))
			if f != null and not map2.is_ancestor_of(f):
				f.release_focus()     # 测试树里别的套件留下的控件（真机里没有）：放掉，接着从无焦点按
		var f2 := _owner(box)
		if f2 == null or top.is_ancestor_of(f2):
			_key(box, KEY_ENTER)
		t.eq([strays, flow.run.travel.clock.total, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid))], [[], clock0, 0],
			"%s：从无焦点按六下 Tab：一次也没落到背后（读数、探头）；回车没付" % lang)
		W._unblock(t, tmp)
		ok.pressed.emit()
		(row["keys"][0] as Button).pressed.emit()
		t.eq([flow.run.travel.clock.total, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid)), PickKey.is_on(row["keys"][1]),
			PickKey.is_on(row["keys"][0])], [clock0, 0, true, false],
			"%s：撤去挡写、选牌窗仍开着：背后的「确认」和「付 1」就算被按下也不算 —— 没付、没改档" % lang)
		_close_pick(g)
		t.eq([map2.shade_open(), ok.get_focus_mode_with_override(), (row["keys"][0] as Button).get_focus_mode_with_override(), _outside(map2, null) > 0],
			[false, Control.FOCUS_ALL, Control.FOCUS_ALL, true], "%s：选牌窗收了：探头档和「确认」重新接焦点" % lang)
		ok.grab_focus()
		_key(box, KEY_ENTER)
		t.eq([flow.run.travel.clock.total - clock0, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid))], [2, 2],
			"%s：关窗后焦点到「确认」回车：只付一次（走 2 步的时间、已探 2）" % lang)
		R._free(g)
	UiText.lang = was
