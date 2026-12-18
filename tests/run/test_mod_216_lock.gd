## MOD-216 单件锁定与同类批量锁定（[Mod216Config] [Mod216Lock] [Mod216Run]），真实 MetaState 仓库 / ItemStash / 原 ItemActions.lock、lock_same：
## 逐 UID 对照真实动作与保存读回；单件、全锁、混合、同名不同定义、不同容器、钉住、基石、替换同号实例、连续点击、批量关；
## 旧确认不命中新件，重报不反向解锁，失败不部分修改；记容器刷新与回调次数，不写收藏；出售只读对照。
extends RefCounted

const P := preload("res://core/run/mod_216/mod216_lock.gd")


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


## 显示名相同、定义不同的两件（没有就退回任意另一件可进仓库的）
static func _twin_names(c: TestSupport.Content) -> Array:
	var by := {}
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d == null or not MetaState.keeps(d) or d.shape == null:
			continue
		var n := String(d.display_name)
		if by.has(n) and by[n] != String(d.id):
			return [by[n], String(d.id), true]
		by[n] = String(d.id)
	return ["knife", "dagger", false]


static func _add(m: MetaState, c: TestSupport.Content, id: String, into: ItemContainer = null) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(StringName(id)), 0)
	inst.uid = m.allocate_uid()
	if into == null:
		m.warehouse.try_add(inst, true)
	else:
		(into as ItemStash).insert(inst)
	return inst


## 仓库里 n 把刀（同定义，不同 UID）
static func _meta(c: TestSupport.Content, n: int) -> Array:
	var m := MetaState.new(c.meta_rules)
	var out: Array = []
	for i in n:
		out.append(_add(m, c, "knife"))
	return [m, out]


static func _locks(m: MetaState) -> String:
	return JSON.stringify(m.warehouse.to_dict())


static func _counter(con: ItemContainer) -> Dictionary:
	var box := {"changed": 0, "after": 0}
	con.changed.connect(func() -> void: box["changed"] = int(box["changed"]) + 1)
	return box


static func run_config(t: TestCase) -> void:
	t.begin("MOD-216 · 配置：只有批量入口 items.lock_same（缺省开）；非布尔只停批量；未知键留")
	t.eq(Mod216Config.from({}).batch_why(), "", "缺省开")
	t.eq(Mod216Config.from({"items.lock_same": false}).batch_why(), "off", "关")
	var bad := Mod216Config.from({"items.lock_same": "x", "zz": 1})
	t.eq([bad.batch_why(), bad.unknown], ["invalid", {"zz": 1}], "非布尔只停批量；未知键留")


static func run_one(t: TestCase) -> void:
	t.begin("MOD-216 · 单件：与原 ItemActions.lock 逐 UID 一样；刷新一次、回调一次；同号重发不动；连续点击旧单不反向解锁；保存读回")
	var c := _c()
	var pa := _meta(c, 2)
	var pb := _meta(c, 2)
	var a: MetaState = pa[0]
	var b: MetaState = pb[0]
	var ia: ItemInstance = pa[1][0]
	var ib: ItemInstance = pb[1][0]
	var ka := _counter(a.warehouse)
	var kb := _counter(b.warehouse)
	var cb := {"n": 0}
	var after := func() -> void: cb["n"] = int(cb["n"]) + 1
	var lk := P.look_one(ia, a.warehouse)
	t.eq([bool(lk["ok"]), bool(lk["target"])], [true, true], "目标：锁")
	var book := P.new_book()
	t.eq(P.confirm(a.warehouse, Mod216Config.from({}), book, lk, "c1", after)["why"], "", "锁")
	ItemActions.lock(ib, b.warehouse, Callable()).run.call()
	t.eq(_locks(a), _locks(b), "与原单件锁一样")
	t.eq([int(ka["changed"]), int(cb["n"])], [int(kb["changed"]), 1], "容器刷新次数同原（%d），回调一次" % int(kb["changed"]))
	var m1 := _locks(a)
	t.eq([P.confirm(a.warehouse, Mod216Config.from({}), book, lk, "c1", after)["why"], _locks(a), int(cb["n"])], [P.PREFIX + P.X_DONE, m1, 1], "同号重发：原回执，不动、不再回调")
	t.eq([String(P.confirm(a.warehouse, Mod216Config.from({}), book, lk, "c2", after)["why"]).begins_with(P.PREFIX + P.X_STALE), ia.is_locked_by_player()], [true, true], "连续点击（旧单换号）：拒，仍锁着")
	ItemActions.lock(ib, b.warehouse, Callable()).run.call()
	t.check(not ib.is_locked_by_player(), "对照：原入口第二下翻回解锁")
	var lk2 := P.look_one(ia, a.warehouse)
	t.eq([bool(lk2["target"]), P.confirm(a.warehouse, Mod216Config.from({}), book, lk2, "c3")["why"], ia.is_locked_by_player()], [false, "", false], "新单才解锁")
	P.confirm(a.warehouse, Mod216Config.from({}), book, P.look_one(ia, a.warehouse), "c4")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), c.items, c.meta_rules)
	t.check(back.warehouse.get_item(ia.uid).is_locked_by_player() and not back.warehouse.get_item((pa[1][1] as ItemInstance).uid).is_locked_by_player(), "保存读回：锁的那件锁着、另一件没锁")


static func run_same(t: TestCase) -> void:
	t.begin("MOD-216 · 同类：混合 → 全锁；全锁 → 全解；与原 lock_same 一样；同名不同定义、不同容器不动；关批量单件照常、已有锁不解")
	var c := _c()
	var pa := _meta(c, 3)
	var pb := _meta(c, 3)
	var a: MetaState = pa[0]
	var b: MetaState = pb[0]
	(pa[1][1] as ItemInstance).set_locked(true)
	(pb[1][1] as ItemInstance).set_locked(true)
	var tw := _twin_names(c)
	var oa := _add(a, c, String(tw[1]))
	_add(b, c, String(tw[1]))
	var ground := ItemStash.new(77)
	var ga := _add(a, c, "knife", ground)
	var cfg := Mod216Config.from({})
	var lk := P.look_same(pa[1][0], a.warehouse, cfg)
	t.eq([bool(lk["ok"]), bool(lk["target"]), (lk["rows"] as Array).size()], [true, true, 3], "混合：目标全锁，3 行（只这个容器、只这个定义）")
	var r := P.confirm(a.warehouse, cfg, P.new_book(), lk, "s1")
	ItemActions.lock_same(pb[1][0], b.warehouse).run.call()
	t.eq(r["why"], "", "全锁")
	t.eq(_locks(a), _locks(b), "与原 lock_same 一样")
	t.eq((r["receipt"]["uids"] as Array).size(), 2, "实际改了 2 件（原来锁着的那件不动）")
	t.check(not oa.is_locked_by_player(), "%s定义不同（%s）：不动" % ["同名" if bool(tw[2]) else "", String(tw[1])])
	t.check(not ga.is_locked_by_player(), "不同容器的同定义：不动")
	var lk2 := P.look_same(pa[1][0], a.warehouse, cfg)
	t.eq([bool(lk2["target"]), P.confirm(a.warehouse, cfg, P.new_book(), lk2, "s2")["why"]], [false, ""], "全锁 → 全解")
	ItemActions.lock_same(pb[1][0], b.warehouse).run.call()
	t.eq(_locks(a), _locks(b), "与原一样")
	P.confirm(a.warehouse, cfg, P.new_book(), P.look_same(pa[1][0], a.warehouse, cfg), "s3")
	var off := Mod216Config.from({"items.lock_same": false})
	t.eq(P.look_same(pa[1][0], a.warehouse, off)["why"], P.PREFIX + P.X_BATCH_OFF, "关批量：同类拒")
	t.eq(P.confirm(a.warehouse, off, P.new_book(), lk2, "s4")["why"], P.PREFIX + P.X_BATCH_OFF, "关批量：旧同类单也拒")
	t.check((pa[1] as Array).all(func(i: ItemInstance) -> bool: return i.is_locked_by_player()), "关批量不解已有的锁")
	var one := P.look_one(pa[1][2], a.warehouse)
	t.eq([P.confirm(a.warehouse, off, P.new_book(), one, "s5")["why"], (pa[1][2] as ItemInstance).is_locked_by_player()], ["", false], "关批量：单件照常")


static func run_guards(t: TestCase) -> void:
	t.begin("MOD-216 · 钉住（单件灰、批量跳过；原 lock_same 会翻）、基石（解不开）、替换同号实例（旧单不命中新件、整单不改）、不写收藏、出售只读对照")
	var c := _c()
	var pa := _meta(c, 3)
	var pb := _meta(c, 3)
	var a: MetaState = pa[0]
	var b: MetaState = pb[0]
	(pa[1][2] as ItemInstance).set_pinned(true)
	(pb[1][2] as ItemInstance).set_pinned(true)
	var cfg := Mod216Config.from({})
	t.eq(P.look_one(pa[1][2], a.warehouse)["why"], P.PREFIX + P.X_PINNED, "钉住：单件灰")
	t.eq(P.look_same(pa[1][2], a.warehouse, cfg)["why"], P.PREFIX + P.X_PINNED, "从钉住那件点同类：灰（原 pinned_guard）")
	var lk := P.look_same(pa[1][0], a.warehouse, cfg)
	t.eq([(lk["rows"] as Array).size(), (lk["skipped"] as Array).size()], [2, 1], "批量：2 行，钉住的跳过")
	P.confirm(a.warehouse, cfg, P.new_book(), lk, "g1")
	t.check(not (pa[1][2] as ItemInstance).is_locked_by_player(), "钉住的没被锁")
	ItemActions.lock_same(pb[1][0], b.warehouse).run.call()
	t.check((pb[1][2] as ItemInstance).is_locked_by_player(), "对照：原 lock_same 把钉住的也锁了（差异见记录）")
	var st := (pa[1][1] as ItemInstance)
	st.set_stone(true)
	t.eq(P.look_one(st, a.warehouse)["why"], P.PREFIX + P.X_STONE, "基石：解不开，单件灰")
	# 替换同号实例
	var q := _meta(c, 2)
	var m: MetaState = q[0]
	var lq := P.look_same(q[1][0], m.warehouse, cfg)
	var old: ItemInstance = q[1][1]
	m.warehouse.remove(old.uid)
	var fresh := ItemInstance.create(c.items.get_def(&"knife"), 0)
	fresh.uid = old.uid
	m.warehouse.try_add(fresh, true)
	var before := _locks(m)
	var r := P.confirm(m.warehouse, cfg, P.new_book(), lq, "g2")
	t.eq([String(r["why"]), _locks(m)], [P.PREFIX + P.X_STALE + ":%d" % old.uid, before], "换了同号实例：旧单不命中新件，整单不改（第一行也没锁）")
	# 不写收藏；出售只读
	ItemFavorites.attach(m)
	var fav := JSON.stringify(m.favorites)
	var l1 := P.look_one(q[1][0], m.warehouse)
	P.confirm(m.warehouse, cfg, P.new_book(), l1, "g3")
	t.eq(JSON.stringify(m.favorites), fav, "不写收藏")
	t.check(not ItemActions.sell(q[1][0], 5, func(_u: int) -> int: return 0).enabled, "出售对照：锁了的灰（只读）")
	t.eq(ItemActions.same_kind(q[1][0], m.warehouse).filter(func(i: ItemInstance) -> bool: return not i.is_locked_by_player()).size(), 1, "出售同类对照：只剩没锁的 1 件")


static func run_book(t: TestCase) -> void:
	t.begin("MOD-216 · 回执本：同号异单拒；两轮存读一致；读回后同号仍原回执；旧档空本；没请求号拒")
	var c := _c()
	var pa := _meta(c, 2)
	var a: MetaState = pa[0]
	var cfg := Mod216Config.from({})
	var book := P.new_book()
	var lk := P.look_one(pa[1][0], a.warehouse)
	P.confirm(a.warehouse, cfg, book, lk, "b1")
	t.eq(P.confirm(a.warehouse, cfg, book, P.look_one(pa[1][1], a.warehouse), "b1")["why"], P.PREFIX + P.X_MISMATCH, "同号异单拒")
	var back := Mod216Run.round_trip(cfg, book)
	t.eq(JSON.stringify(Mod216Run.round_trip(back[0], back[1])[1]), JSON.stringify(back[1]), "两轮一致")
	t.eq(P.confirm(a.warehouse, back[0], back[1], lk, "b1")["why"], P.PREFIX + P.X_DONE, "读回后同号：原回执")
	t.eq(JSON.stringify(Mod216Run.restore({})[1]), JSON.stringify(P.new_book()), "旧档空本")
	t.eq(P.confirm(a.warehouse, cfg, book, lk, "")["why"], P.PREFIX + P.X_NO_RID, "没请求号拒")
