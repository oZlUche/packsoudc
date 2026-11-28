extends SceneTree
## 测试 v9.65（PR #1044）：苗圃默认作物 + 可播种的种苗。纸条亮灰与原因、【种下】从仓库 / 食材仓库扣种苗、真拖种苗进地（鼠标按下—移动—松开）、种下的拖不出来。参数 <outdir> <lang>
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Support := preload("res://tests/run/flow_support.gd")
var out := ""
var _s: Control
var _f := 0
var _n := 0
var _bad := 0
var _q: Array = []
var _wait := 0
var _yam: ItemInstance = null
var _pear: ItemInstance = null


func L(s: String) -> void:
	print("NS1044 " + s)


func shot(name_: String) -> void:
	_n += 1
	root.get_texture().get_image().save_png("%s/ns1044_%02d_%s.png" % [out, _n, name_])


func _ev_at(p_canvas: Vector2, pressed: int) -> void:
	var p: Vector2 = root.get_final_transform() * p_canvas
	Input.warp_mouse(p)
	if pressed < 0:
		var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; m.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(m)
		return
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT; b.pressed = pressed == 1; b.position = p; b.global_position = p
	if pressed == 1: b.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(b)


func _click(c: Control) -> void:
	var p := c.global_position + c.size * 0.5
	_ev_at(p, -1); _ev_at(p, 1); _ev_at(p, 0)


func _wh_view() -> InventoryView:
	for n in root.find_children("*", "InventoryView", true, false):
		var v := n as InventoryView
		if v.is_visible_in_tree() and v.inventory == _s.flow.meta.warehouse.page(0): return v
	return null


func _item_center(v: InventoryView, uid: int) -> Vector2:
	return v.get_global_transform() * v.item_rect(uid).get_center()


## 拖到 [param c] 那一格当原点：保持抓着的那一点在道具里的相对位置
func _drop_at(src: InventoryView, uid: int, dst: InventoryView, c: Vector2i) -> Vector2:
	var r := src.item_rect(uid)
	var grab := r.get_center() - r.position     # 抓在正中（源视图的本地像素）
	var frac := grab / src.cell_px
	return dst.get_global_transform() * (dst.cell_origin_px(c) + frac * dst.cell_px)


func _cell_center(v: InventoryView, c: Vector2i) -> Vector2:
	return v.get_global_transform() * (v.cell_origin_px(c) + Vector2(v.cell_px, v.cell_px) * 0.5)


func _slips() -> String:
	var p = _s.nursery_panel()
	var o := []
	for b in p.find_children("Sow_*", "", true, false):
		var crop := String(b.name).split("_", true, 2)[2]
		var why := p.find_child("Why_" + crop, true, false) as Label
		o.append("%s【%s】%s%s" % [p.crop_name(StringName(crop)), b.text, "灰" if b.disabled else "亮", ("「%s」" % why.text) if why != null and why.visible else ""])
	return "；".join(o)


func _group(g: String) -> void:
	var b = _s.nursery_panel().find_child("Group_" + g, true, false)
	if b != null: _click(b)
	else: L("（没有 Group_%s 键）" % g); _s.nursery_panel().show_group(StringName(g))


func _count(meta: MetaState, id: StringName) -> String:
	var w := 0; var s := 0
	for it in meta.warehouse.items(): if (it as ItemInstance).def.id == id: w += 1
	if meta.canteen != null and meta.canteen.store != null:
		for it in meta.canteen.store.items(): if (it as ItemInstance).def.id == id: s += 1
	return "仓库 %d、食材仓库 %d" % [w, s]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "/tmp"
	UiText.lang = a[1] if a.size() > 1 else "zh"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	Support.pass_tutorials(f)
	f.meta.commissions.arrived["growers"] = 1
	f.meta.commissions.grants[String(Canteen.ID)] = true     # 测试辅助：食堂开着（食材作物才能种）
	f.sync_commissions()
	f.report_commission(&"growers_first_bed")
	# 测试辅助：仓库放一个山药、一个山梨；食材仓库放一个山药
	_yam = ItemInstance.create(f.items.get_def(&"mountain_yam"), 0); _yam.uid = f.meta.allocate_uid()
	_pear = ItemInstance.create(f.items.get_def(&"mountain_pear"), 0); _pear.uid = f.meta.allocate_uid()
	L("放进仓库：山药 %s、山梨 %s" % [str(f.meta.warehouse.try_add(_yam, true)), str(f.meta.warehouse.try_add(_pear, true))])
	var y2 := ItemInstance.create(f.items.get_def(&"mountain_yam"), 0); y2.uid = f.meta.allocate_uid()
	L("放进食材仓库：山药 %s" % str(f.meta.canteen.store.try_add(y2, true) if f.meta.canteen != null and f.meta.canteen.store != null else "没有食材仓库"))
	L("可播种标签：山药 %s、山梨 %s、短剑 %s" % [str(f.items.get_def(&"mountain_yam").tags.has(&"plantable")), str(f.items.get_def(&"mountain_pear").tags.has(&"plantable")), str(f.items.get_def(&"shortsword").tags.has(&"plantable"))])
	_s = W178._screen(f, root)
	_s.show_tab("nursery")
	var dis := func():
		if _s._arrival != null:
			L("先点掉弹窗：%s" % _s._arrival.name)
			var k = _s._arrival.find_child("Key_0", true, false)
			if k != null: _click(k)
	_q = [[dis, 20], [dis, 20], [dis, 20], [dis, 20],
		[func():
			L("药材栏：%s" % _slips())
			shot("herb_slips")
			_group("staple"), 20],
		[func():
			L("主食栏：%s" % _slips())
			L("山药 %s" % _count(_s.flow.meta, &"mountain_yam"))
			shot("staple_slips")
			var b = _s.nursery_panel().find_child("Sow_*_mountain_yam", true, false)
			if b == null:
				for x in _s.nursery_panel().find_children("Sow_*", "", true, false):
					if String(x.name).ends_with("mountain_yam"): b = x
			if b != null and not b.disabled: _click(b)
			else: L("BAD 山药的【种下】不在或灰着"); _bad += 1, 20],
		[func():
			var n: Nursery = _s.flow.meta.nursery
			L("点山药【种下】后：地里 %d 株；山药 %s；纸条：%s" % [n.plants(0).size(), _count(_s.flow.meta, &"mountain_yam"), _slips()])
			shot("after_sow_yam"), 10],
		[func():
			var n: Nursery = _s.flow.meta.nursery
			L("再点一次山药【种下】（应扣下一件）")
			for x in _s.nursery_panel().find_children("Sow_*", "", true, false):
				if String(x.name).ends_with("mountain_yam"):
					L("　　键 %s" % ("灰" if x.disabled else "亮"))
					if not x.disabled: _click(x)
			, 20],
		[func():
			var n: Nursery = _s.flow.meta.nursery
			L("第二次后：地里 %d 株；山药 %s；纸条：%s" % [n.plants(0).size(), _count(_s.flow.meta, &"mountain_yam"), _slips()])
			_group("fruit"), 20],
		[func():
			L("水果栏：%s" % _slips())
			var wv := _wh_view(); var fv: InventoryView = _s.nursery_panel().field_view
			if wv == null or fv == null or not _s.flow.meta.warehouse.has_item(_pear.uid): L("BAD 拖不了：仓库视图 %s、地 %s" % [str(wv != null), str(fv != null)]); _bad += 1; return
			var free := Vector2i(-1, -1)
			for y in fv.inventory.size.y:
				for x in fv.inventory.size.x:
					if free.x < 0 and fv.inventory.can_place_item(_pear, Vector2i(x, y), 0): free = Vector2i(x, y)
			set_meta("to", free)
			var from := _item_center(wv, _pear.uid); var to := _drop_at(wv, _pear.uid, fv, free)
			set_meta("to_px", to)
			L("拖山梨：仓库 %s → 地里格 %s（%s）" % [str(from), str(free), str(to)])
			_ev_at(from, -1); _ev_at(from, 1)
			for i in 8: _ev_at(from.lerp(to, (i + 1) / 8.0), -1)
			, 3],
		[func():
			shot("dragging_pear")
			if has_meta("to_px"): _ev_at(get_meta("to_px"), 0)
			, 30],
		[func():
			var n: Nursery = _s.flow.meta.nursery
			var g: GridInventory = n.field(0)
			var here := g.has_item(_pear.uid)
			L("松手后：山梨在地里 %s（格 %s）；还在仓库 %s；在生长 %s；地里 %d 株；纸条：%s" % [str(here), str(_pear.origin) if here else "-", str(_s.flow.meta.warehouse.has_item(_pear.uid)),
				str(n.growth.get(_pear.uid, "-")), n.plants(0).size(), _slips()])
			if not here: _bad += 1
			shot("after_drag_pear")
			# 再拖它出来：应拖不动
			var fv: InventoryView = _s.nursery_panel().field_view
			var wv := _wh_view()
			if here and wv != null:
				var from := _item_center(fv, _pear.uid)
				var to := wv.get_global_transform() * (wv.size * 0.5)
				_ev_at(from, -1); _ev_at(from, 1)
				for i in 8: _ev_at(from.lerp(to, (i + 1) / 8.0), -1)
				_ev_at(to, 0)
			, 30],
		[func():
			var g: GridInventory = _s.flow.meta.nursery.field(0)
			L("往外拖种下的山梨后：还在地里 %s；仓库里 %s" % [str(g.has_item(_pear.uid)), str(_s.flow.meta.warehouse.has_item(_pear.uid))])
			if not g.has_item(_pear.uid): _bad += 1
			# 拖一件不能种的（短剑）进地：应进不去
			var sw := ItemInstance.create(_s.flow.items.get_def(&"shortsword"), 0); sw.uid = _s.flow.meta.allocate_uid()
			_s.flow.meta.warehouse.try_add(sw, true); _s.flow.meta.changed.emit(); set_meta("sw", sw.uid), 20],
		[func():
			var wv := _wh_view(); var fv: InventoryView = _s.nursery_panel().field_view
			var uid: int = get_meta("sw")
			if wv == null or not _s.flow.meta.warehouse.has_item(uid): L("（短剑不在仓库视图里）"); return
			var free := Vector2i(-1, -1)
			var inst: ItemInstance = _s.flow.meta.warehouse.get_item(uid)
			for y in fv.inventory.size.y:
				for x in fv.inventory.size.x:
					if free.x < 0 and fv.inventory.can_place_item(inst, Vector2i(x, y), 0): free = Vector2i(x, y)
			var from := _item_center(wv, uid); var to := _drop_at(wv, uid, fv, free)
			_ev_at(from, -1); _ev_at(from, 1)
			for i in 8: _ev_at(from.lerp(to, (i + 1) / 8.0), -1)
			_ev_at(to, 0), 30],
		[func():
			var uid: int = get_meta("sw")
			L("拖短剑进地后：地里有它 %s；仓库里有它 %s" % [str(_s.flow.meta.nursery.field(0).has_item(uid)), str(_s.flow.meta.warehouse.has_item(uid))])
			if _s.flow.meta.nursery.field(0).has_item(uid): _bad += 1
			shot("after_drag_sword"), 5],
		[func(): L("完 bad=%d" % _bad); W178._cleanup(); quit(0), 1],
	]


func _process(_d: float) -> bool:
	_f += 1
	if _f < 30: return false
	if _f > 4000: L("超时"); quit(1); return true
	if _wait > 0: _wait -= 1; return false
	if _q.is_empty(): return false
	var a: Array = _q.pop_front()
	(a[0] as Callable).call()
	_wait = int(a[1])
	return false
