## MOD-101 仓库单件、整包、批量卖出共用确认（[Mod101Config] [Mod101Sale] [Mod101Run]），真实 GameFlow 仓库 / 包架 / 余额：
## 同名不同件、选择重复、整包与批量重叠、预览后换件 / 挪位 / 改价 / 加锁、扣件失败、读回重发；
## 与原 sell_item / sell_bag / sell_selected 逐件对照；过期与失败不丢物不加钱，成交只入账一次；单关卖出保留估价与购买，单关集市仍能卖。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod101_"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 1000
	f.meta.facility_levels[Market.ID] = 1
	return f


static func _add(f: GameFlow, id: StringName) -> int:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	var ok := f.meta.rack.insert(inst) if BagRack.holds(inst.def) else f.meta.warehouse.try_add(inst)
	return inst.uid if ok else -1


## 同一份内容的两份存档（a = 原 GameFlow，b = 本层），各放同样几件。返回 [a, b, uids{name: uid}]
static func _pair(tag: String) -> Array:
	var c := TestSupport.load_content("free_mode")
	var out: Array = []
	var uids := {}
	for side in ["a", "b"]:
		ItemInstance.reset_uid_counter()
		var f := _flow(c, tag + side)
		for row in [["sword1", &"broadsword"], ["sword2", &"broadsword"], ["salve", &"salve"], ["root", &"bitter_root"], ["axe", &"battle_axe"], ["bag", &"bag_leather"]]:
			uids[row[0]] = _add(f, row[1])
		out.append(f)
	out.append(uids)
	return out


static func _done(tag: String) -> void:
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func _cfg(raw := {}) -> Mod101Config:
	return Mod101Config.from(raw)


static func _m(f: GameFlow) -> Array:
	return [f.meta.funds, JSON.stringify(f.meta.warehouse.to_dict()), JSON.stringify(f.meta.rack.to_save())]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-101 · 配置：camp.sell 默认开；坏值只停本项；camp.* 交 MOD-05；未知键留")
	t.check(Mod101Keys.present(), "MOD-05 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认开")
	var bad := _cfg({"camp.sell": 2, "camp.market": false, "zz": 1})
	t.eq([bad.why_off(Mod101Keys.SELL), Mod05CampKeys.on(bad.s05, Mod05CampKeys.MARKET), bad.unknown], ["invalid", false, {"zz": 1}], "坏值只停卖出；集市交 MOD-05")
	t.eq(Mod101Config.from({}, false).why_off(Mod101Keys.SELL), "absent", "MOD-05 不在")
	t.eq(Mod101Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"camp.sell": false}).to_dict()))).off_keys(), ["camp.sell"] as Array[String], "读回一致")


static func run_three(t: TestCase) -> void:
	t.begin("MOD-101 · 三种入口与原逐件同价：预览只读；确认一次入账；同号重发原回执、同号异单拒")
	var p := _pair("t")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	t.check(int(u["bag"]) > 0 and b.meta.rack.has_item(int(u["bag"])), "皮包在包架")
	var cfg := _cfg()
	var book := Mod101Sale.new_book()
	var m0 := _m(b)
	var pv := Mod101Sale.preview(b, cfg, [{"kind": "item", "uid": u["sword1"]}])
	t.eq([pv["ok"], pv["total"], _m(b)], [true, MetaState.sell_price_of(b.meta.warehouse.get_item(int(u["sword1"])), b.sell_ratio()), m0], "单件预览：原估价，不搬件")
	var r := Mod101Sale.confirm(b, cfg, book, pv["ticket"], "s1")
	a.sell_item(int(u["sword1"]))
	t.eq([r["why"], _m(b)], ["", _m(a)], "单件：与原 sell_item 同")
	t.check(b.meta.warehouse.has_item(int(u["sword2"])), "同名另一件还在")
	var pb := Mod101Sale.preview(b, cfg, [{"kind": "bag", "uid": u["bag"]}])
	Mod101Sale.confirm(b, cfg, book, pb["ticket"], "s2")
	a.sell_bag(int(u["bag"]))
	t.eq(_m(b), _m(a), "整包：与原 sell_bag 同")
	b.meta.warehouse.get_item(int(u["axe"])).set_locked(true)
	a.meta.warehouse.get_item(int(u["axe"])).set_locked(true)
	b.meta.toggle_favorite(&"salve")
	a.meta.toggle_favorite(&"salve")
	var ids := [u["sword2"], u["salve"], u["root"], u["axe"], 99999]
	var pc := Mod101Sale.preview(b, cfg, [{"kind": "batch", "uids": ids}])
	var rc := Mod101Sale.confirm(b, cfg, book, pc["ticket"], "s3")
	var ga := a.sell_selected(ids)
	t.eq([_m(b), rc["receipt"]["total"], rc["receipt"]["uids"].size()], [_m(a), ga["funds"], ga["count"]], "批量：与原 sell_selected 同（锁、收藏、没有的跳过）")
	t.eq(pc["skipped"].map(func(s: Dictionary) -> String: return s["why"]), ["favorite", "locked", "gone"], "跳过原因")
	var m1 := _m(b)
	t.eq([Mod101Sale.confirm(b, cfg, book, pc["ticket"], "s3")["why"], _m(b)], [Mod101Sale.PREFIX + Mod101Sale.X_DONE, m1], "同号重发：原回执，不再入账")
	t.eq(Mod101Sale.confirm(b, cfg, book, pv["ticket"], "s3")["why"], Mod101Sale.PREFIX + Mod101Sale.X_MISMATCH, "同号异单")
	_done("t")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-101 · 拒因：选择重复、单件与批量重叠、锁着、券 / 独一、空单；都不动")
	var p := _pair("r")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var m0 := _m(b)
	var w := func(lines: Array) -> String: return String(Mod101Sale.preview(b, cfg, lines)["why"])
	t.eq(w.call([{"kind": "batch", "uids": [u["salve"], u["salve"]]}]), "mod101:duplicate:%d" % u["salve"], "批量里同一件两次")
	t.eq(w.call([{"kind": "item", "uid": u["root"]}, {"kind": "batch", "uids": [u["sword1"], u["root"]]}]), "mod101:duplicate:%d" % u["root"], "单件与批量重叠")
	t.eq(w.call([{"kind": "bag", "uid": u["bag"]}, {"kind": "batch", "uids": [u["bag"]]}]), "mod101:duplicate:%d" % u["bag"], "整包与批量重叠")
	t.eq(w.call([{"kind": "bag", "uid": u["salve"]}]), "mod101:gone:%d" % u["salve"], "仓库件当包卖：包架没有")
	b.meta.warehouse.get_item(int(u["axe"])).set_locked(true)
	t.eq(w.call([{"kind": "item", "uid": u["axe"]}]), "mod101:locked:%d" % u["axe"], "单件锁着")
	t.eq(w.call([{"kind": "batch", "uids": [u["axe"]]}]), "mod101:empty", "批量全被跳过：空单")
	var uq := b.items.get_def(&"salve").duplicate() as ItemDef
	uq.id = &"mod101_unique"
	uq.tags = uq.tags.duplicate()
	uq.tags.append(ItemDef.UNIQUE)
	b.items.register(uq)
	var tk := _add(b, &"mod101_unique")
	t.eq(w.call([{"kind": "item", "uid": tk}]), "mod101:unique:%d" % tk, "独一的不卖")
	t.eq(Mod101Sale.preview(b, cfg, [{"kind": "batch", "uids": [tk, u["salve"]]}])["skipped"], [{"uid": tk, "why": "unique"}], "批量里独一的跳过")
	t.eq(w.call([{"kind": "zz"}]), "mod101:bad_line", "坏入口")
	b.meta.warehouse.remove(tk)
	t.eq(_m(b)[0], m0[0], "余额没动")
	_done("r")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-101 · 预览后换件 / 挪位 / 改价 / 加锁：确认拒，不丢物不加钱")
	var p := _pair("s")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod101Sale.new_book()
	var lines := [{"kind": "batch", "uids": [u["sword1"], u["salve"]]}]
	var pv := Mod101Sale.preview(b, cfg, lines)
	var s1 := b.meta.warehouse.remove(int(u["sword1"]))
	var n := ItemInstance.create(s1.def, 0)
	n.uid = b.meta.allocate_uid()
	b.meta.warehouse.place(n, s1.origin, s1.rotation, 0)
	var m1 := _m(b)
	t.eq([Mod101Sale.confirm(b, cfg, book, pv["ticket"], "x1")["why"], _m(b)], [Mod101Sale.PREFIX + Mod101Sale.X_STALE, m1], "同名换件（新 UID）：过期")
	b.meta.warehouse.remove(n.uid)
	b.meta.warehouse.place(s1, s1.origin, s1.rotation, 0)
	t.eq(Mod101Sale.confirm(b, cfg, book, pv["ticket"], "x2")["why"], "", "换回原件：照常")
	var pv2 := Mod101Sale.preview(b, cfg, [{"kind": "item", "uid": u["root"]}])
	var root := b.meta.warehouse.get_item(int(u["root"]))
	var at := root.origin
	b.meta.warehouse.remove(root.uid)
	b.meta.warehouse.try_add(root)
	if root.origin == at:
		b.meta.warehouse.remove(root.uid)
		b.meta.warehouse.place(root, Vector2i(9, 7), 0, 0)
	t.eq(Mod101Sale.confirm(b, cfg, book, pv2["ticket"], "x3")["why"], Mod101Sale.PREFIX + Mod101Sale.X_STALE, "挪了位置：过期")
	var pv3 := Mod101Sale.preview(b, cfg, [{"kind": "item", "uid": u["root"]}])
	b.meta_rules = b.meta_rules.duplicate() if b.meta_rules != null else MetaRules.new()
	b.meta_rules.sell_ratio = 0.25
	t.eq(Mod101Sale.confirm(b, cfg, book, pv3["ticket"], "x4")["why"], Mod101Sale.PREFIX + Mod101Sale.X_STALE, "改价（回收比例变了）：过期")
	var pv4 := Mod101Sale.preview(b, cfg, [{"kind": "item", "uid": u["root"]}])
	root.set_locked(true)
	var m4 := _m(b)
	t.eq([Mod101Sale.confirm(b, cfg, book, pv4["ticket"], "x5")["why"], _m(b)], ["mod101:locked:%d" % u["root"], m4], "预览后加锁：按原条件拒")
	t.eq((book["sales"] as Dictionary).keys(), ["x2"], "只有成交的那单有回执")
	_done("s")


static func run_fail(t: TestCase) -> void:
	t.begin("MOD-101 · 扣件失败：已扣的按原位放回（仓库页、位置、朝向；包架顺序），余额不动，不记回执；重交照常")
	var p := _pair("f")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod101Sale.new_book()
	_add(b, &"bag_leather")
	_add(a, &"bag_leather")
	var lines := [{"kind": "bag", "uid": u["bag"]}, {"kind": "batch", "uids": [u["sword1"], u["sword2"], u["root"]]}]
	var pv := Mod101Sale.preview(b, cfg, lines)
	var m0 := _m(b)
	var r := Mod101Sale.confirm(b, cfg, book, pv["ticket"], "f1", {"fail_after": 3})
	t.eq([r["why"], r["put_back"], _m(b), book["sales"]], [Mod101Sale.PREFIX + Mod101Sale.X_REMOVE, 3, m0, {}], "扣到第 4 件失败：3 件放回，一字不差")
	var ok := Mod101Sale.confirm(b, cfg, book, pv["ticket"], "f1")
	a.sell_bag(int(u["bag"]))
	a.sell_selected([u["sword1"], u["sword2"], u["root"]])
	t.eq([ok["why"], _m(b)], ["", _m(a)], "重交：与原逐件卖同")
	_done("f")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-101 · 单关卖出：三入口都拒，估价与购买照常；单关集市：仍能卖")
	var p := _pair("k")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var off := _cfg({"camp.sell": false})
	var m0 := _m(b)
	for lines in [[{"kind": "item", "uid": u["salve"]}], [{"kind": "bag", "uid": u["bag"]}], [{"kind": "batch", "uids": [u["root"]]}]]:
		t.eq([Mod101Sale.preview(b, off, lines)["why"], _m(b)], ["mod101:off:disabled", m0], "关卖出：%s 拒" % lines[0]["kind"])
	var h := Mod05CampHost.new(b, off.s05)
	var def := b.items.get_def(&"salve")
	t.eq(h.price_of(def), Market.price_of(b.market(), def), "关卖出：估价照算")
	var id := Market.catalogue(b.market(), b.items, Market.stall(&"remedy"), 1)[0]
	t.eq(h.buy_listed(&"remedy", id), "", "关卖出：购买照常")
	var mk := _cfg({"camp.market": false})
	t.eq(Mod05CampHost.new(b, mk.s05).sell_item(int(u["salve"])), -1, "对照：原 MOD-05 宿主关集市就不卖")
	var pv := Mod101Sale.preview(b, mk, [{"kind": "item", "uid": u["salve"]}])
	t.eq(Mod101Sale.confirm(b, mk, Mod101Sale.new_book(), pv["ticket"], "m1")["why"], "", "本层关集市仍能卖")
	_done("k")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-101 · 读回重发：回执本存读一字不差；读回后重发同号 = 原回执，不再入账")
	var p := _pair("v")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod101Sale.new_book()
	b.meta.warehouse.get_item(int(u["axe"])).set_locked(true)
	var pv := Mod101Sale.preview(b, cfg, [{"kind": "batch", "uids": [u["sword1"], u["axe"]]}])
	Mod101Sale.confirm(b, cfg, book, pv["ticket"], "v1")
	var back := Mod101Run.round_trip(cfg, book)
	t.eq([back[1], (back[0] as Mod101Config).to_dict()], [book, cfg.to_dict()], "一字不差（整数不变浮点）")
	var m := _m(b)
	var tk := JSON.parse_string(JSON.stringify(pv["ticket"])) as Dictionary
	t.eq([Mod101Sale.confirm(b, back[0], back[1], tk, "v1")["why"], _m(b)], [Mod101Sale.PREFIX + Mod101Sale.X_DONE, m], "读回后重发：原回执")
	var old := Mod101Run.restore({})
	t.eq([(old[0] as Mod101Config).off_keys(), old[1]], [[] as Array[String], Mod101Sale.new_book()], "旧档无 mod101：全开、空回执本")
	_done("v")
