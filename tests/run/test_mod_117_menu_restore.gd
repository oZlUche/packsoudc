## MOD-117 食堂套用菜单与缺料预览（[Mod117Menu] [Mod117Run]），真实 GameFlow 与食堂：
## 预览不搬物、留锅 / 退库 / 取料 / 缺格逐项与原 load_menu 一致；同名菜单删除后索引前移、相同食材换实例、缺一格、手工换锅、已吃、
## 存读、写失败；停备饭锅不动，停吃饭仍可整理；确认后实例总数守恒。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const M := preload("res://core/run/mod_117/mod117_menu.gd")
const Run := preload("res://core/run/mod_117/mod117_run.gd")


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, "mod117_" + tag)
	Support.pass_tutorials(f)
	C355._open(f)
	return f


static func _clean(tag: String) -> void:
	Support.cleanup("mod117_" + tag)


static func _put(f: GameFlow, id: StringName, at: Vector2i = Vector2i(-1, -1)) -> int:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	if at.x >= 0:
		f.meta.canteen.pot.place(inst, at, 0)
	else:
		f.meta.canteen.store.try_add(inst)
	return inst.uid


## 收一份「山薯 (0,0) + 野莓 (2,0) + 野莓 (3,0)」，再把锅倒回仓库；锅里另放一个酸麦 (0,3)
static func _menu(f: GameFlow, p_name: String = "a") -> Array:
	var u := [_put(f, &"mountain_yam", Vector2i(0, 0)), _put(f, &"wild_berry", Vector2i(2, 0)), _put(f, &"wild_berry", Vector2i(3, 0))]
	f.meta.canteen.save_menu(p_name)
	f.meta.canteen.empty_pot()
	u.append(_put(f, &"sour_wheat", Vector2i(0, 3)))
	return u


static func _layout(f: GameFlow) -> String:
	return JSON.stringify([M._sorted(M._grid_of(f.meta.canteen.pot)), M._sorted(M._grid_of(f.meta.canteen.store))])


static func _on() -> Dictionary:
	return K.snapshot({})


static func run_preview_and_apply(t: TestCase) -> void:
	t.begin("MOD-117 · 预览不搬物；留锅 / 退库 / 取料与原 canteen_load_menu 一致；实例总数守恒；上次摆法同样可预演")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var a := _flow(c, "pa")
	var ua := _menu(a)
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "pb")
	var ub := _menu(b)
	t.eq(ua, ub, "same uids both sides")
	var desk := M.new(b, _on(), "S1")
	var before := _layout(b)
	var q := desk.quote(M.SRC_MENU, 0)
	t.eq([q["why"], q["sim"]["take"], q["sim"]["back"], q["sim"]["keep"], q["sim"]["gaps"]], ["", ub.slice(0, 3), [ub[3]], [], []], "preview: take 3, wheat back")
	t.eq(_layout(b), before, "preview moves nothing")
	var r := desk.apply(q, "q1")
	var g := a.canteen_load_menu(0)
	t.eq([r["ok"], r["receipt"]["gaps"], _layout(b), b.meta.canteen.active], [true, [], _layout(a), a.meta.canteen.active], "same as original load_menu")
	t.eq(M._uids(b.meta.canteen), [ub[0], ub[1], ub[2], ub[3]], "instances conserved")
	t.eq(g.size(), 0, "original: no gaps either")
	# 上次摆法：记下这一锅，倒回仓库，再按上次预演
	b.meta.canteen.record_eaten()
	b.meta.canteen.empty_pot()
	var ql := desk.quote(M.SRC_LAST)
	t.eq([ql["why"], (ql["sim"]["take"] as Array).size(), ql["sim"]["active"]], ["", 3, -1], "last layout preview")
	t.eq(desk.apply(ql, "q2")["ok"], true, "last layout applied")
	_clean("pa")
	_clean("pb")


static func run_index_and_identity(t: TestCase) -> void:
	t.begin("MOD-117 · 同名菜单删前面一份后索引前移：旧预览拒；相同食材换实例、手工换锅：旧预览过期；缺一格照原样标出")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "ix")
	var u := _menu(f, "饭")
	_put(f, &"mountain_yam", Vector2i(1, 1))
	f.meta.canteen.save_menu("饭")     # 同名第二份：酸麦 (0,3) + 山薯 (1,1)
	f.meta.canteen.empty_pot()
	var desk := M.new(f, _on(), "S1")
	var q0 := desk.quote(M.SRC_MENU, 0)
	f.meta.canteen.delete_menu(0)
	t.eq([desk.apply(q0, "d1")["why"], f.meta.canteen.pot.item_count()], [M.X_MENU_CHANGED, 0], "index 0 now another same-name menu: refused")
	var q1 := desk.quote(M.SRC_MENU, 1)
	t.eq(q1["why"], M.X_NO_MENU, "index past end: no menu")
	# 换实例：仓库里一个野莓换成另一个野莓
	var qa := desk.quote(M.SRC_MENU, 0)
	f.meta.canteen.delete_menu(0)
	f.meta.canteen.pot.clear()
	var u2 := _menu(f, "a")
	var qb := desk.quote(M.SRC_MENU, 0)
	t.eq(qa["digest"] == qb["digest"], false, "different menu content: different digest")
	var berry: ItemInstance = f.meta.canteen.store.get_item(u2[1])
	f.meta.canteen.store.remove(berry.uid)
	var twin := _put(f, &"wild_berry")
	t.eq(desk.apply(qb, "s1")["why"], M.X_STALE, "same food, other instance: stale")
	t.eq(f.meta.canteen.store.has_item(twin), true, "nothing moved")
	# 缺一格：仓库里的野莓只留一个
	for inst in f.meta.canteen.store.items():
		var it := inst as ItemInstance
		if it.def.id == &"wild_berry" and it.uid != twin:
			f.meta.canteen.store.remove(it.uid)
	var qc := desk.quote(M.SRC_MENU, 0)
	t.eq([(qc["sim"]["gaps"] as Array).size(), qc["sim"]["gaps"][0]["id"]], [1, "wild_berry"], "one cell short")
	# 手工换锅：预览后把酸麦挪一格
	var wheat: ItemInstance = f.meta.canteen.pot.get_item(u2[3])
	f.meta.canteen.pot.remove(wheat.uid)
	f.meta.canteen.pot.place(wheat, Vector2i(1, 3), 0)
	t.eq(desk.apply(qc, "s2")["why"], M.X_STALE, "pot changed by hand: stale")
	var qd := desk.quote(M.SRC_MENU, 0)
	var n0 := M._uids(f.meta.canteen)
	var r := desk.apply(qd, "s3")
	t.eq([r["ok"], (r["receipt"]["gaps"] as Array).size(), M._uids(f.meta.canteen)], [true, 1, n0], "applied with one gap, conserved")
	t.eq(u.size(), 4, "first menu uids")
	_clean("ix")


static func run_gates(t: TestCase) -> void:
	t.begin("MOD-117 · 停备饭：拒且锅不动；停吃饭：仍可整理；开过饭：拒；跨档、同号换预览")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "gt")
	_menu(f)
	var before := _layout(f)
	var off := M.new(f, K.snapshot({K.CANTEEN_COOK: false}), "S1")
	t.eq([off.quote(M.SRC_MENU, 0)["why"], _layout(f)], [M.X_OFF, before], "cook off: refused, pot kept")
	var desk := M.new(f, _on(), "S1")
	var q := desk.quote(M.SRC_MENU, 0)
	t.eq(off.apply(q, "o1")["why"], M.X_OFF, "cook off at apply: refused")
	t.eq(M.new(f, _on(), "S2").apply(q, "o2")["why"], M.X_SAVE, "other save")
	var eat_off := M.new(f, K.snapshot({K.CANTEEN_EAT: false}), "S1")
	var r := eat_off.apply(eat_off.quote(M.SRC_MENU, 0), "e1")
	t.eq(r["ok"], true, "eat off: still arranges")
	t.eq(eat_off.apply(eat_off.quote(M.SRC_MENU, 0), "e1")["why"], M.X_REQ_CLASH, "same req, other ticket")
	t.check(f.meta.canteen.eat(), "eat")
	t.eq([desk.quote(M.SRC_MENU, 0)["why"], desk.apply(q, "e2")["why"]], [M.X_EATEN, M.X_EATEN], "eaten: refused")
	_clean("gt")


static func run_save_and_write(t: TestCase) -> void:
	t.begin("MOD-117 · 写失败整份退回、同号重发成功；账本存读后同号回原回执；读档后的预览与读档前同一印章")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "sw")
	_menu(f)
	var desk := M.new(f, _on(), "S1")
	var q := desk.quote(M.SRC_MENU, 0)
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
	var keep := f.meta
	f.meta = back
	t.eq(desk.quote(M.SRC_MENU, 0)["stamp"], q["stamp"], "same stamp after load")
	f.meta = keep
	var before := _layout(f)
	desk.writer = func() -> bool: return false
	t.eq([desk.apply(q, "w1")["why"], _layout(f), (desk.book["reqs"] as Dictionary).size()], [M.X_WRITE, before, 0], "write failed: restored, no receipt")
	desk.writer = Callable()
	var r := desk.apply(q, "w1")
	t.eq(r["ok"], true, "retry same req ok")
	var b2 := Run.restore(Run.save(desk.book))
	var d2 := M.new(f, _on(), "S1", b2)
	var again := d2.apply(q, "w1")
	t.eq([again["why"], JSON.stringify(again["receipt"])], [M.X_REPLAY, JSON.stringify(r["receipt"])], "replay after save/load")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
	_clean("sw")
