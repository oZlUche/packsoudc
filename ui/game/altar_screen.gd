## 神坛屏（093，作者定）：休息处的「神坛」选项打开（只在激活了信仰时才有）。
##
## 上面一眼看到当前信仰与阶；中间是祭品台（把道具拖上来；至少满足一条献祭规矩的才收），
## 「献祭」按钮在台上有东西时亮起并预览经验值增长与阶的变化；
## 到了等级解锁的特殊操作在右边一列按钮。反馈：**献祭和特殊操作二选一**，做了哪个这个休息处的神坛都关了；
## 神坛和休息是两份独立的机会，互不占用。「返回」= 回地图；没用过就还能再开。
extends GameScreen

const TABLE_ID := 4
## 乙 石碑：石祭台（定尺寸 344 × 438，祭品台的框放在台面上 `board_frame_at`）
const ALTAR_TABLE_ART := "altar/altar_table"
## 石签、下拉灰着时的字色：灰图中心透明、字直接落在深色碑面上，墨灰看不见（UI替换美术 10-22：对碑面约 3.3:1）
const STELE_DISABLED_INK := Color("c8ced1")

var _node: MapNode = null
var _table: GridInventory = null
var _table_view: InventoryView
var _head: Label
var _preview := ""
var _offer_btn: Button
var _compress_btn: Button = null
var _action_btns: Array = []
var _actions_box: VBoxContainer = null
var _actions_faith: StringName = &"?"
var _inv: InventoryPanelScript = null
var _convert_pick: OptionButton = null


func open(payload: Dictionary) -> void:
	_node = payload.get("node", null)
	var run := flow.run
	var def := run.active_faith()
	var panel := _centered_panel(Vector2(0, 0), 16, OverlayFrame.SKIN_STELE)     # 乙 石碑：整扇窗是碑，碑顶石槽里嵌神徽
	if def != null:
		_overlay_frame.emblem = UiTheme.art_cached("faith/%s" % def.id)
	var col := _vbox(10)
	panel.add_child(col)
	_head = _frame_title("")     # 157：标题在石板框的标题条上
	_close_corner(UiText.t("altar.back_tip"), to_map)     # 作者 12-05：右上角 ×，原来献祭键旁的「返回」删了
	# 226 批二：顶上的说明删了，献祭品与规矩进「献祭」的悬浮窗
	var row := _hbox(24)
	col.add_child(row)

	var left := _vbox(8)
	row.add_child(left)
	left.add_child(HeaderTag.new(UiText.t("altar.table")))     # 226 批二：段头签
	_table = GridInventory.new(Vector2i(4, 4), TABLE_ID, false)
	_table.transit = true
	_table_view = InventoryView.make(_table, font)
	_table_view.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_table_view)
	var table_frame := BoardFrame.wrap(_table_view)     # 227：素框 + 格缝
	_seat_on_altar(left, table_frame)
	# 226 批三：预览行并进「献祭」按钮第二行；「把祭品拖上台来」空态不写（preview_text 仍读得到）
	var buttons := _hbox(8)
	_offer_btn = ScrollKey.primary(UiText.t("altar.offer"), offer, true)     # 乙 石刻：主键压蜡封，预览是第二行小字
	KeyWalk.risky(_offer_btn)
	_offer_btn.disabled = true
	_offer_btn.tooltip_text = UiText.t("altar.intro") + ((UiText.t("altar.offerings") % def.offerings_summary()) if def != null and not def.offerings.is_empty() else "")
	buttons.add_child(_offer_btn)
	if EarthHeavenPerk.can_compress_any(run):     # 大地之神【压缩】：台上的压成大地结晶，不占献祭
		_compress_btn = ScrollKey.make(UiText.t("altar.compress"), compress)
		_compress_btn.tooltip_text = UiText.t("altar.compress_tip") % EarthHeavenPerk.CRYSTAL_VALUE
		buttons.add_child(_compress_btn)
	left.add_child(buttons)
	_add_joint_key(buttons)
	# 特殊操作（按等级刷；献祭升了级当场多出来）
	_actions_box = _vbox(6)
	left.add_child(_actions_box)

	_inv = _mount_bag(row, _table_view, _table)     # 棋盘上双击 → 祭品台；226 批一：回话走告示层
	_table_view.item_double_clicked.connect(func(_v: ContainerView, uid: int): take_back(uid))
	_tip_double(_table_view, "act.take_back")     # 230
	_tip_quick(_inv, "act.offer", func(inst: ItemInstance) -> String:
		var d := flow.run.active_faith()
		return "" if d == null or d.accepts_offering(inst.def) or EarthHeavenPerk.can_compress(flow.run, inst) else UiText.t("altar.rejected") % [Names.of(inst.def), Names.of(d)])
	_drag.drop_filter = func(inst: ItemInstance, target: ItemContainer) -> bool:
		if target != _table:
			return true
		var d := flow.run.active_faith()
		return d != null and (d.accepts_offering(inst.def) or EarthHeavenPerk.can_compress(flow.run, inst)) and _altar_open() and not inst.is_locked_by_player()     # 230：锁住的不献
	_table.changed.connect(_refresh)
	run.faith_power.changed.connect(func(_id: StringName, _p: int): _refresh())
	var field := FieldBagModule.of(run)
	if field != null:
		field.prayed.connect(_prayed)     # BAG-FIELD-01：行愿袋挑好了赐福
	_refresh()


## 行愿袋赐福落定：台上的东西先回背包，和神坛自己的赐福一样收屏
func _prayed(line: String) -> void:
	for inst in _table.items().duplicate():
		take_back((inst as ItemInstance).uid)
	say(line)
	flow.save()
	flow.close_altar()


#region JOINT-03 神坛上的联合服务
var _joint_key: Button = null
var _joint_panel: JointPanel = null


## 「献祭」旁边那颗：这一趟带的是晶石献仪或灯下施食、还没用过时在
func _add_joint_key(row: Control) -> void:
	var mod := JointModule.of(flow.run)
	if mod == null or not mod.alive() or not JointServices.is_altar(mod.service):
		return
	_joint_key = ScrollKey.make(JointServices.name_of(mod.service), use_joint)
	_joint_key.name = "JointKey"
	row.add_child(_joint_key)
	flow.run.board.changed.connect(_sync_joint)


func _sync_joint() -> void:
	if _joint_key == null:
		return
	_close_joint()     # 背包动过了，挑好的可能已经不在
	var mod := JointModule.of(flow.run)
	var why := mod.why_not()
	_joint_key.visible = mod.alive()
	_joint_key.disabled = why != ""
	_joint_key.tooltip_text = why if why != "" else JointServices.text_of(mod.service, mod.tier)


## 翻开小纸片（再点合上）。台上的东西先回背包，晶石和食物才挑得到
func use_joint() -> void:
	if _joint_panel != null:
		_close_joint()
		return
	for inst in _table.items().duplicate():
		take_back((inst as ItemInstance).uid)
	var mod := JointModule.of(flow.run)
	if mod.why_not() != "":
		return
	_joint_panel = JointPanel.new(mod)
	_joint_panel.done.connect(_joint_done)
	add_child(_joint_panel)
	_joint_panel.global_position = _table_view.global_position - Vector2(24, 28)     # 盖在空着的祭品台上，背包看得全


func joint_panel() -> JointPanel:
	return _joint_panel


func _close_joint() -> void:
	if _joint_panel != null:
		_joint_panel.queue_free()
		_joint_panel = null


func _joint_done(said: String) -> void:
	_close_joint()
	if said == "":
		return
	if not _altar_open():     # 晶石献仪占掉了这座神坛的机会：和神坛自己的赐福一样收屏
		_prayed(said)
		return
	say(said)
	flow.save()
	_rebuild_actions()
	_refresh()
#endregion


#region 公开动作
## 祭品台上的东西回棋盘（放不下到地上）
func take_back(uid: int) -> bool:
	var inst := _table.get_item(uid)
	if inst == null:
		return false
	return _take_to_player(_table, uid) != ""


## 把棋盘 / 地上的一件放上祭品台（不能献的不收）。测试直接调
## 乙 石碑：祭品台的框摆在石祭台图（`altar/altar_table`，定尺寸）台面上的固定位置，图垫在框下面；没图照旧只有框
func _seat_on_altar(column: Control, table_frame: BoardFrame) -> void:
	var art := UiTheme.art_cached(ALTAR_TABLE_ART)
	if art == null:
		return
	var stand := Control.new()
	stand.name = "AltarTable"
	stand.custom_minimum_size = art.get_size()
	stand.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pic := TextureRect.new()
	pic.texture = art
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stand.add_child(pic)
	var at := table_frame.get_index()
	column.remove_child(table_frame)
	stand.add_child(table_frame)
	var off: Array = UiTheme.art_meta(ALTAR_TABLE_ART).get("board_frame_at", [36, 86])
	table_frame.position = Vector2(float(off[0]), float(off[1]))
	column.add_child(stand)
	column.move_child(stand, at)


func put_on_table(uid: int) -> bool:
	var run := flow.run
	var def := run.active_faith()
	var from := run.holder_of(uid)
	if from == null or def == null or not _altar_open():
		return false
	var inst := from.get_item(uid)
	if inst != null and inst.is_locked_by_player():
		say(UiText.t("item.locked_no") % Names.of(inst.def))     # 230
		return false
	if inst == null or not (def.accepts_offering(inst.def) or EarthHeavenPerk.can_compress(run, inst)):
		say(UiText.t("altar.rejected") % [Names.of(inst.def) if inst != null else "?", Names.of(def)])
		return false
	return InventoryService.transfer_auto(from, uid, _table)


## 台上献祭的预览：{"points"（这一批按规矩算的点数）, "xp"（实际能进的经验值：每座神坛有上限，乘难度系数）, "count"}
func preview() -> Dictionary:
	var run := flow.run
	var def := run.active_faith()
	var out := {"points": 0, "count": 0}
	if def == null:
		return out
	for inst in _table.items():
		var n: int = preload("res://core/run/scavenger_bundle.gd").units(inst)
		out["points"] = int(out["points"]) + def.offering_value((inst as ItemInstance).def) * n
		out["count"] = int(out["count"]) + n
	var lv := LevelModule.of(run)
	var room := int(out["points"])
	if lv != null:
		room = mini(room, maxi(0, lv.rules().offering_cap - int(_node.content.get("altar_offered", 0)) if _node != null else lv.rules().offering_cap))
		out["xp"] = roundi(float(room) * lv.mult())
	else:
		out["xp"] = room
	return out


## 按「献祭」：台上的全部销毁换经验值
func offer() -> Dictionary:
	var insts: Array = _table.items().duplicate()
	if insts.is_empty() or not _altar_open():
		return {"points": 0, "count": 0}
	var altar := AltarModule.of(flow.run)
	var got: Dictionary = altar.offer(insts, _node) if altar != null else {"points": 0, "count": 0}
	if int(got["count"]) > 0:
		for inst in insts:
			if flow.run.active_faith().offering_value((inst as ItemInstance).def) > 0:     # 只为【压缩】放上来的留在台上
				_table.remove((inst as ItemInstance).uid)
		flow.save()
		say(UiText.t("setup.list_sep").join(got["log"]))
	_refresh()
	return got


## 大地之神【压缩】：台上能压的压成一摞大地结晶（放进背包，放不下放地上），不占这座神坛的献祭。返回压出几个
func compress() -> int:
	var run := flow.run
	if not _altar_open() or not EarthHeavenPerk.can_compress_any(run):
		return 0
	var insts: Array = []
	var n := 0
	for raw in _table.items().duplicate():
		if EarthHeavenPerk.can_compress(run, raw as ItemInstance):
			insts.append(raw)
			n += EarthHeavenPerk.crystals_for(raw as ItemInstance)
	if insts.is_empty():
		return 0
	for inst in insts:
		_table.remove((inst as ItemInstance).uid)
	EarthHeavenPerk.compress(run, insts)
	flow.save()
	say(UiText.t("altar.compressed") % n)
	_refresh()
	return n


## 做一个特殊操作（挑了选项的按下拉里的）
func special(perk: FaithPerk) -> String:
	var option: StringName = &""
	for b in _action_btns:
		if (b as Button).has_meta("pick") and (b as Button).text == perk.altar_label():
			var pick: OptionButton = (b as Button).get_meta("pick")
			var opts: Array = pick.get_meta("options")
			if pick.get_selected() >= 0 and pick.get_selected() < opts.size():
				option = opts[pick.get_selected()]
	# 台上还有东西先退回去，别把人家的东西吞了
	for inst in _table.items().duplicate():
		take_back((inst as ItemInstance).uid)
	var line := AltarModule.of(flow.run).special(perk, _node, option) if AltarModule.of(flow.run) != null else ""
	if line != "":
		say(line)
		flow.save()
		if not perk.altar_spends() or AltarModule.of(flow.run).pilgrim_left():     # FACTION-02：不占机会的做完、巡礼那一次还没用，都留在神坛上
			_rebuild_actions()
			_refresh()
			return line
		flow.close_altar()
	return line


## 396【改信】：改奉另一位解锁了的神（下拉里选的那位；不给就取下拉当前项）。不关神坛
func convert_to(god: StringName = &"") -> String:
	var altar := AltarModule.of(flow.run)
	if altar == null:
		return ""
	if god == &"" and _convert_pick != null and _convert_pick.get_selected() >= 0:
		var opts: Array = _convert_pick.get_meta("options")
		god = opts[_convert_pick.get_selected()]
	var line := altar.convert_faith(god)
	if line == "":
		return ""
	say(line)
	flow.save()
	var def := flow.run.active_faith()
	if def != null and _overlay_frame != null:
		_overlay_frame.emblem = UiTheme.art_cached("faith/%s" % def.id)
	_actions_faith = &"?"     # 牌和信物都换了，特殊操作那一列按新神重画
	_refresh()
	return line


## 返回：台上的东西先回背包
func to_map() -> bool:
	for inst in _table.items().duplicate():
		take_back((inst as ItemInstance).uid)
	flow.close_altar()
	return true


func escape() -> bool:
	if _joint_panel != null:
		_close_joint()
		return true
	if altar_preview() != null:
		altar_preview().cancel()     # P07-1N：先收起预览
		return true
	return to_map()


func head_text() -> String:
	return _head.text if _head != null else ""


func preview_text() -> String:
	return _preview
#endregion


## 特殊操作那一列：到了等级的才有按钮；等级变了重画
func _rebuild_actions() -> void:
	var run := flow.run
	UiTheme.clear_children(_actions_box)
	_action_btns.clear()
	var actions := (AltarModule.of(run).actions() if AltarModule.of(run) != null else [])
	if actions.is_empty() and not run.faith_convert:
		return
	_actions_box.add_child(HSeparator.new())
	_add_convert_row()
	for p in actions:
		var perk := p as FaithPerk
		var beside := _actions_box.get_node_or_null("ConvertRow") as HBoxContainer if perk is PilgrimPerk else null
		var arow := beside if beside != null else _hbox(6)     # FACTION-02：巡礼并进【改信】那一行，不再往下加一行（会顶出屏幕）
		var b := StoneChip.make(perk.altar_label(), func(): special(perk))     # 乙 石刻：特殊操作是石签（不切换，点了就做）
		b.toggle_mode = false
		if b is StoneChip:
			(b as StoneChip).set_state_ink("disabled", STELE_DISABLED_INK)
		var why := perk.altar_available(run, _node)
		b.disabled = why != "" or not AltarModule.of(run).can_do(perk)
		b.set_meta("perk", perk)
		b.tooltip_text = why if why != "" else perk.describe() + "\n" + UiText.t("altar.actions")     # 226 批二：「特殊操作（二选一……）」那行删了，括号里的话进按钮悬浮窗
		arow.add_child(b)
		if not perk.altar_options().is_empty():
			var pick := OptionButton.new()
			for i in perk.altar_options().size():
				var t: StringName = perk.altar_options()[i]
				var label := perk.altar_option_label(t)     # 188 补充一：效果自己给字（蛮神献祭的二选一）
				if label == "":
					label = String(MapNodeStyle.of(t)["label"]) if MapNodeTypes.has(t) else String(t)
				pick.add_item(label, i)
			pick.set_meta("options", perk.altar_options())
			UiTheme.dress_chip_option(pick, 16, STELE_DISABLED_INK)
			arow.add_child(pick)
			b.set_meta("pick", pick)
		_action_btns.append(b)
		if beside == null:
			_actions_box.add_child(arow)


## 【改信】那一行：石签 + 能改成的神（下拉）；不能改时灰着，悬浮窗写原因
func _add_convert_row() -> void:
	var run := flow.run
	_convert_pick = null
	if not run.faith_convert:
		return
	var altar := AltarModule.of(run)
	var why := altar.convert_refusal() if altar != null else UiText.t("altar.convert_none")
	var arow := _hbox(6)
	arow.name = "ConvertRow"
	var b := StoneChip.make(UiText.t("altar.convert"), _convert_pressed)     # P07-1N：大地试用时先「查看改信」
	b.name = "Convert"
	b.toggle_mode = false
	if b is StoneChip:
		(b as StoneChip).set_state_ink("disabled", STELE_DISABLED_INK)
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else UiText.t("altar.convert_tip")
	arow.add_child(b)
	var targets := altar.convert_targets() if altar != null else ([] as Array[StringName])
	if not targets.is_empty():
		var pick := OptionButton.new()
		pick.name = "ConvertPick"
		for i in targets.size():
			var d := run.faith_defs.get(targets[i], null) as FaithDef
			pick.add_item(Names.of(d) if d != null else String(targets[i]), i)
		pick.set_meta("options", targets)
		pick.disabled = why != ""
		UiTheme.dress_chip_option(pick, 16, STELE_DISABLED_INK)
		arow.add_child(pick)
		_convert_pick = pick
		pick.item_selected.connect(func(_i: int): _label_convert(b))
	_label_convert(b)
	_actions_box.add_child(arow)


## P07-1N：这块神坛屏所在的点（预览核对用；没有 = -1）
func altar_node_id() -> int:
	return _node.id if _node != null else -1


## P07-1N：下拉里现在选的那位
func convert_target() -> StringName:
	if _convert_pick == null or _convert_pick.get_selected() < 0:
		return &""
	var opts: Array = _convert_pick.get_meta("options")
	return opts[_convert_pick.get_selected()]


## P07-1N：开发试用开着、来源或目标是大地时，改信键写「查看改信」；其余照旧
func _label_convert(b: Button) -> void:
	b.text = P07AltarPreview.tx("look") if P07AltarPreview.applies(flow, convert_target()) else UiText.t("altar.convert")


## P07-1N：改信键。要先看取舍就开预览（已开着不重开），否则原操作一步完成
func _convert_pressed() -> void:
	var god := convert_target()
	if P07AltarPreview.applies(flow, god):
		if altar_preview() == null:
			P07AltarPreview.open(self, god)
		return
	convert_to()


## P07-1N：开着的那一块预览（没有 = null）
func altar_preview() -> P07AltarPreview:
	for layer in get_children():
		if layer is CanvasLayer and not layer.is_queued_for_deletion():
			for c in layer.get_children():
				if c is P07AltarPreview and not c.is_queued_for_deletion():
					return c
	return null


func _refresh() -> void:
	_sync_joint()
	var run := flow.run
	var def := run.active_faith()
	if _actions_box != null and run.active_faith_id() != _actions_faith:
		_actions_faith = run.active_faith_id()
		_rebuild_actions()
	if def == null:
		_head.text = UiText.t("altar.no_faith")
		_offer_btn.disabled = true
		return
	_head.text = UiText.t("altar.head") % Names.of(def)
	var p := preview()
	var open_ := _altar_open()
	_offer_btn.disabled = int(p["points"]) <= 0 or not open_
	var line := ""
	if not open_:
		_preview = UiText.t("altar.used")
		line = UiText.t("altar.used_short")
	elif int(p["count"]) == 0:
		_preview = UiText.t("altar.drag_hint")
	else:
		_preview = UiText.tn("altar.preview", int(p["count"])) % [int(p["count"]), int(p.get("xp", 0))]
		line = UiText.tn("altar.offer_line", int(p["count"])) % [int(p["count"]), int(p.get("xp", 0))]
	ScrollKey.show_sub(_offer_btn, UiText.t("altar.offer"), line)
	if _compress_btn != null:
		_compress_btn.disabled = not open_ or not _table.items().any(func(i: ItemInstance) -> bool: return EarthHeavenPerk.can_compress(run, i))
	for b in _action_btns:
		(b as Button).disabled = (b as Button).disabled or not AltarModule.of(run).can_do((b as Button).get_meta("perk"))     # 【改信】不在这里面：用过的神坛也能改


## 101：神坛是一局的模块（没装 = 这一局没有神坛）
func _altar_open() -> bool:
	var altar := AltarModule.of(flow.run)
	return altar != null and altar.is_open()
