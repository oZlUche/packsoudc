class_name P07PantheonGroupsWindow
extends P07PantheonPlayWindow
## P07-L1-13 万神院「免费演练」分组目录：在 L1-06 目录窗（[P07PantheonPlayWindow]）之上加一排组键（神明 / 无信角色），
## 只显示当前组的行；每一行仍是原来那一项（同一 ID、同一【演练】、同一演练窗），多写一句「要选：……」。
## A2：神明组再加压怒、接枝、让手，无信角色组再加占星师、拾荒者（[constant P07PantheonGroups.EXTRA]），各开各的演练窗。
## 点【演练】：记下这一次窗口的组、滚动位置；演练窗关掉后回到那一组、那一格、那一行的【演练】。
## 那一项回来时已经不能演练了（开关关了、定义没了）：拿掉那一行，焦点给同组最近的一项；同组空了就换到另一组，组键也拿掉，
## 全空只剩【返回】。只读：不写账号、偏好或任何存档。
## P07-T07：底下多一个「想试什么？」（初次两项都开不了就不给），开出目标选单（[P07PantheonTrialsEntries]）：
## 目录让开，选单里连续试大地双盾与狩猎；选单返回 / Esc，或试摆的标题栏关闭结束整组，都回到目录原来的组、滚动，
## 焦点回「想试什么？」。关目录时选单与试摆一起关。

## 正在看的组
var group: StringName = &""
## P07-T07「想试什么？」（初次全空 = null）
var trials_key: Button = null
## 选单开着时 [member practice_id] 记这个
const TRIALS := &"trials"
var _bar: HBoxContainer = null
var _group_keys := {}


## 在 [param host]（万神院页）上开分组目录。候选开关关着 / 没有能演练的身份 = null
static func open_groups(host: Node, p_flow: GameFlow) -> P07PantheonGroupsWindow:
	if host == null or not P07PantheonGroups.open(p_flow):
		return null
	var w := P07PantheonGroupsWindow.new()
	w.flow = p_flow
	host.add_child(w)
	w.start()
	return w


func start() -> void:
	super.start()
	name = "PantheonPlay"     # 同 L1-06：入口与测试认同一个名字
	_bar = UiTheme.hbox(10)
	_bar.name = "Groups"
	_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	var col := _scroll.get_parent()
	col.add_child(_bar)
	col.move_child(_bar, _scroll.get_index())
	for g in P07PantheonGroups.groups(flow):
		var k := StoneChip.entry(P07PantheonGroups.tx("g_" + String(g)), set_group.bind(g))
		k.name = "Group_" + String(g)
		k.focus_mode = Control.FOCUS_ALL
		_bar.add_child(k)
		_group_keys[g] = k
	for id in ids():
		var lead := row(id).find_child("Line", true, false) as Label
		var choice := UiTheme.fixed_color(UiTheme.make_label(P07PantheonGroups.tx("choice") % P07PantheonGroups.tx("c_" + String(id)), 18, GOLD), GOLD)
		choice.name = "Choice"
		choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lead.get_parent().add_child(choice)
	var first: StringName = P07PantheonGroups.groups(flow)[0] if not _group_keys.is_empty() else &""
	set_group(first, false)     # 第一下焦点由 L1-06 的开窗给（第一项就在神明组）
	if P07PantheonTrials.open(flow):     # P07-T07：初次全空不给
		trials_key = UiTheme.make_stone_button(P07PantheonTrials.tx("key"), open_trials, false, Vector2(180, 52), 20)
		trials_key.name = P07PantheonTrials.KEY_NAME
		var foot := back_key.get_parent()
		foot.add_child(trials_key)
		foot.move_child(trials_key, back_key.get_index())


## P07-T07：开「想试什么？」选单：同开演练，目录先让开；选单走了（返回、Esc、整组结束）回来。返回选单（开不了 = null）
func open_trials() -> Window:
	if _closed or practice != null or trials_key == null or not trials_key.visible:
		return null
	var host := get_parent()
	_keep_scroll = _scroll.scroll_vertical
	exclusive = false
	hide()
	var w := P07PantheonTrialsEntries.open_picker(host, flow)
	if w == null:
		_reveal()
		return null
	practice = w
	practice_id = TRIALS
	w.tree_exiting.connect(_back, CONNECT_ONE_SHOT)
	return w


## 关目录：开着的选单连同它的试摆一起关（选单的关法是返回）
func close_window() -> void:
	var picker := practice as P07TrialPickerWindow
	if picker != null and not _closed:
		practice = null
	super.close_window()
	if picker != null and is_instance_valid(picker) and not picker.is_queued_for_deletion():
		picker.close_back()


## 行：L1-06 五项 + A2 加的项（[method P07PantheonGroups.all_rows]）
func _source() -> Array[Dictionary]:
	return P07PantheonGroups.all_rows(flow)


## A2 加的项开各自的演练窗（原样，从卡面指定的那一组场景开）；原五项照 L1-06
func _open_window(host: Node, id: StringName) -> Window:
	match id:
		P07PantheonGroups.BRUTE:
			return P07BruteDelayWindow.open(host, P07PantheonGroups.AT[id])
		P07PantheonGroups.NATURE:
			return P07NatureGraftWindow.open(host, P07PantheonGroups.AT[id])
		P07PantheonGroups.SKILL:
			return P07SkillYieldWindow.open(host, P07PantheonGroups.AT[id])
		P07PantheonGroups.STAR:
			return P07StarRerollWindow.open(host)
		P07PantheonGroups.SCAVENGER:
			return P07ScavengerReturnWindow.open(host)
	if P07PantheonMarcus.IDS.has(id):     # L1-23 马库斯两项
		return P07PantheonMarcusOpen.open(host, id)
	return super._open_window(host, id)


## 换到 [param g] 组：只显示这一组的行，组键按下；[param to_top] = 滚回顶上、焦点给这一组第一项（点组键时）
func set_group(g: StringName, to_top: bool = true) -> void:
	if not _group_keys.has(g):
		return
	group = g
	for k in _group_keys:
		(_group_keys[k] as Button).set_pressed_no_signal(k == g)
	for id in ids():
		row(id).visible = P07PantheonGroups.group_of(id) == g
	if to_top:
		_scroll.scroll_vertical = 0
		var key := _first_key()
		if key != null:
			key.grab_focus()


func group_key(g: StringName) -> Button:
	return _group_keys.get(g, null) as Button


## 组键（按顺序）
func group_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for k in _group_keys:
		out.append(StringName(String(k)))
	return out


## 当前组看得见的行（按顺序）
func shown() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in ids():
		if P07PantheonGroups.group_of(id) == group:
			out.append(id)
	return out


func _first_key() -> Button:
	var s := shown()
	return try_key(s[0]) if not s.is_empty() else back_key


## 开 [param id] 的演练前先停在它那一组（键盘或测试直接按到别组的行也一样），再按 L1-06 的走法开
func open_practice(id: StringName) -> Window:
	if not _closed and practice == null and _keys.has(id) and P07PantheonGroups.group_of(id) != group:
		set_group(P07PantheonGroups.group_of(id), false)
	return super.open_practice(id)


## 演练窗关掉了：重读资格，拿掉失效的行与空组；回到原来的组与滚动位置，焦点回那一项，失效就给同组最近的一项
func _back() -> void:
	var id := practice_id
	var g := group
	practice = null
	practice_id = &""
	if _closed or not is_inside_tree():
		return
	_prune()
	_reveal()
	if id == TRIALS:     # P07-T07：选单回来：原来的组（还在的话）、原滚动，焦点回「想试什么？」
		if _group_keys.has(g):
			set_group(g, false)
		elif not group_ids().is_empty():
			set_group(group_ids()[0], false)
		_scroll.scroll_vertical = _keep_scroll
		(trials_key if trials_key != null and trials_key.visible else back_key).grab_focus()
		return
	var to := P07PantheonGroups.nearest(id, ids())
	if to == &"" and not _group_keys.has(g):
		var left := group_ids()
		if not left.is_empty():
			set_group(left[0], true)
			return
		back_key.grab_focus()
		return
	set_group(g, false)
	_scroll.scroll_vertical = _keep_scroll
	var key := try_key(to) if to != &"" else back_key
	key.grab_focus()


## 资格现读：不能再演练的行和变空的组键拿掉（不留点不了的按钮）；候选开关关了 = 全拿掉
func _prune() -> void:
	var alive: Array[StringName] = []
	if P07PantheonGroups.open(flow):     # 演练期间候选开关关了：全部拿掉，只剩【返回】
		for r in P07PantheonGroups.all_rows(flow):
			alive.append(StringName(String(r["id"])))
	for id in ids():
		if not alive.has(id):
			var r := row(id)
			r.get_parent().remove_child(r)
			r.queue_free()
			_keys.erase(id)
	for g in group_ids():
		if not ids().any(func(x: StringName) -> bool: return P07PantheonGroups.group_of(x) == g):
			var k := group_key(g)
			_bar.remove_child(k)
			k.queue_free()
			_group_keys.erase(g)
	if trials_key != null:     # P07-T07：候选关了，「想试什么？」也不给（两项都开不了时仍给，选单里写明并留返回）
		trials_key.visible = P07PantheonGroups.open(flow)
