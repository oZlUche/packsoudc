class_name P07PantheonGroupsWindow
extends P07PantheonPlayWindow
## P07-L1-13 万神院「免费演练」分组目录：在 L1-06 目录窗（[P07PantheonPlayWindow]）之上加一排组键（神明 / 无信角色），
## 只显示当前组的行；每一行仍是原来那一项（同一 ID、同一【演练】、同一演练窗），多写一句「要选：……」。
## A2：神明组再加压怒、接枝、让手，无信角色组再加占星师、拾荒者（[constant P07PantheonGroups.EXTRA]），各开各的演练窗。
## 点【演练】：记下这一次窗口的组、滚动位置；演练窗关掉后回到那一组、那一格、那一行的【演练】。
## 那一项回来时已经不能演练了（开关关了、定义没了）：拿掉那一行，焦点给同组最近的一项；同组空了就换到另一组，组键也拿掉，
## 全空只剩【返回】。只读：不写账号、偏好或任何存档。
## MOD-29：行、组、资格改读 [Mod18PracticeRules]（马库斯两项各有开关：[member practice_cfg] + 只能关的 [member practice_dev]）；
## 马库斯两项经 [Mod18PracticeHost] 开窗（打开服务注入 [member opener]，缺 = [method P07PantheonMarcusOpen.open]）。
## 演练窗关掉回来时按当前资格同步：失效的行和空组拿掉，重新可用的行和组按原顺序补回（不自动开演练窗），滚动与焦点留在原处。

## 正在看的组
var group: StringName = &""
var _bar: HBoxContainer = null
var _group_keys := {}
## MOD-29：马库斯两项的开关配置（键 → 值，可缺可坏）与开发覆盖（只能关）；回目录时现读
var practice_cfg: Dictionary = {}
var practice_dev: Dictionary = {}
## MOD-29：马库斯两项的打开服务 (宿主, ID) → Window；缺 = 原开窗入口
var opener: Callable = Callable()
var host18: Mod18PracticeHost = null


## 在 [param host]（万神院页）上开分组目录。候选开关关着 / 没有能演练的身份 = null
static func open_groups(host: Node, p_flow: GameFlow, p_cfg: Dictionary = {}, p_dev: Dictionary = {}, p_opener: Callable = Callable()) -> P07PantheonGroupsWindow:
	if host == null or p_flow == null or not Mod18PracticeRules.open(p_flow, Mod18PracticeKeys.resolve(p_cfg, p_dev)):
		return null
	var w := P07PantheonGroupsWindow.new()
	w.flow = p_flow
	w.practice_cfg = p_cfg
	w.practice_dev = p_dev
	w.opener = p_opener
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
	for g in Mod18PracticeRules.groups(flow, res()):
		_bar.add_child(_group_key(g))
	for id in ids():
		_choice(id)
	var first: StringName = group_ids()[0] if not _group_keys.is_empty() else &""
	set_group(first, false)     # 第一下焦点由 L1-06 的开窗给（第一项就在神明组）


## MOD-29：此刻的开关解析
func res() -> Dictionary:
	return Mod18PracticeKeys.resolve(practice_cfg, practice_dev)


func _host18() -> Mod18PracticeHost:
	if host18 == null:
		host18 = Mod18PracticeHost.new(flow, {}, {}, opener if opener.is_valid() else P07PantheonMarcusOpen.open)
	host18.cfg = practice_cfg.duplicate(true)
	host18.dev = practice_dev.duplicate(true)
	return host18


func _group_key(g: StringName) -> Button:
	var k := StoneChip.entry(P07PantheonGroups.tx("g_" + String(g)), set_group.bind(g))
	k.name = "Group_" + String(g)
	k.focus_mode = Control.FOCUS_ALL
	_group_keys[g] = k
	return k


func _choice(id: StringName) -> void:
	var lead := row(id).find_child("Line", true, false) as Label
	var choice := UiTheme.fixed_color(UiTheme.make_label(P07PantheonGroups.tx("choice") % P07PantheonGroups.tx("c_" + String(id)), 18, GOLD), GOLD)
	choice.name = "Choice"
	choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead.get_parent().add_child(choice)


## 行：L1-06 五项 + A2 加的项，按 MOD-18 开关拿掉停用的马库斯那一项（[method Mod18PracticeRules.all_rows]）
func _source() -> Array[Dictionary]:
	return Mod18PracticeRules.all_rows(flow, res())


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
	if P07PantheonMarcus.IDS.has(id):     # L1-23 马库斯两项；MOD-29：按下时现读资格，经 MOD-18 路由开一扇
		var got := _host18().open(host, id, ids())
		return got["window"] as Window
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


## 演练窗关掉了：重读资格，拿掉失效的行与空组、补回重新可用的；回到原来的组与滚动位置，焦点回那一项，失效就给同组最近的一项
func _back() -> void:
	var id := practice_id
	var g := group
	practice = null
	practice_id = &""
	if host18 != null and host18.open_id != &"":
		host18.close()     # MOD-29：MOD-18 路由收回（目录关着也收）
	if _closed or not is_inside_tree():
		return
	_prune()
	_reveal()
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


## 资格现读：不能再演练的行和变空的组键拿掉（不留点不了的按钮）；候选开关关了 = 全拿掉。
## MOD-29：重新可用的行和组按原顺序补回（只补入口，不开演练窗）；行的顺序同 [method _source]
func _prune() -> void:
	var rows: Array[Dictionary] = []
	if Mod18PracticeRules.open(flow, res()):     # 演练期间候选开关关了：全部拿掉，只剩【返回】
		rows = _source()
	var alive: Array[StringName] = []
	for r in rows:
		alive.append(StringName(String(r["id"])))
	for id in ids():
		if not alive.has(id):
			var old := row(id)
			old.get_parent().remove_child(old)
			old.queue_free()
			_keys.erase(id)
	var order := {}
	for r in rows:
		var id := StringName(String(r["id"]))
		if not _keys.has(id):
			_list.add_child(_row(r))
			_choice(id)
		order[id] = _keys[id]
	_keys = order     # 键的顺序 = 目录顺序（ids() 按它排）
	var at := 0
	for id in ids():
		_list.move_child(row(id), at)
		at += 1
	for g in group_ids():
		if not ids().any(func(x: StringName) -> bool: return P07PantheonGroups.group_of(x) == g):
			var k := group_key(g)
			_bar.remove_child(k)
			k.queue_free()
			_group_keys.erase(g)
	var keys := {}
	for g in P07PantheonGroups.GROUPS:
		if not ids().any(func(x: StringName) -> bool: return P07PantheonGroups.group_of(x) == g):
			continue
		if not _group_keys.has(g):
			_bar.add_child(_group_key(g))
		keys[g] = _group_keys[g]
		_bar.move_child(keys[g] as Node, keys.size() - 1)
	_group_keys = keys


## MOD-29：关整组目录时 MOD-18 路由一起收回（演练窗没有自己的关法、没离开树时也收）
func close_window() -> void:
	super.close_window()
	if host18 != null and host18.open_id != &"":
		host18.close()
