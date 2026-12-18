## MOD-209 初次领取起始包（[Mod209Config] [Mod209Grant] [Mod209Run]），真实 MetaState / BagRack / 原 grant_bags，合成标识与包清单（不接角色）：
## 与原 grant_starting_bags 对照包架、UID 序列、变更通知与已领标记；同包多只、重复选择、旧档已领、缺定义、非包、
## 副本插不全、真包架插到一半失败（整批退回、不耗资格）、提示关、换档与两轮读回；借包与首次套装、其余存档不动。
extends RefCounted

const P := preload("res://core/run/mod_209/mod209_grant.gd")


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


## {bag_a, bag_b: 包架收的两种包, not_bag: 一件非包}
static func _defs(c: TestSupport.Content) -> Dictionary:
	var out := {}
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d == null:
			continue
		if BagRack.holds(d):
			if not out.has("bag_a"):
				out["bag_a"] = String(d.id)
			elif not out.has("bag_b"):
				out["bag_b"] = String(d.id)
		elif not d.is_bag and not out.has("not_bag"):
			out["not_bag"] = String(d.id)
	return out


static func _meta(c: TestSupport.Content) -> MetaState:
	var m := MetaState.new(c.meta_rules)
	m.grant([c.items.get_def(StringName(_defs(c)["not_bag"]))])     # 仓库里先有一件（首次套装之类）：本层不碰
	return m


static func _ref(key: StringName, ids: Array) -> CharacterDef:
	var ch := CharacterDef.new()
	ch.id = key
	var bags: Array[StringName] = []
	for x in ids:
		bags.append(StringName(String(x)))
	ch.starting_bags = bags
	return ch


static func _m(m: MetaState) -> Array:
	var d := m.to_dict()
	return [JSON.stringify(d.get("bags")), d.get("next_uid"), JSON.stringify(d.get("bag_grants"))]


static func _rest(m: MetaState) -> String:
	var d := m.to_dict()
	for k in ["bags", "next_uid", "bag_grants"]:
		d.erase(k)
	return JSON.stringify(d)


static func _count(m: MetaState) -> Dictionary:
	var box := {"n": 0}
	m.changed.connect(func() -> void: box["n"] = int(box["n"]) + 1)
	return box


static func run_config(t: TestCase) -> void:
	t.begin("MOD-209 · 配置：只有可选领取提示 bag.grant_notice（缺省开）；非布尔只停提示；未知键留")
	t.eq(Mod209Config.from({}).notice_why(), "", "缺省开")
	t.eq(Mod209Config.from({"bag.grant_notice": false}).notice_why(), "off", "关")
	var bad := Mod209Config.from({"bag.grant_notice": 2, "zz": 1})
	t.eq([bad.notice_why(), bad.unknown], ["invalid", {"zz": 1}], "非布尔只停提示；未知键留")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-209 · 与原 grant_starting_bags 对照：同包多只 + 另一种；包架、UID 序列、变更通知次数、已领标记一样；其余存档不动")
	var c := _c()
	var d := _defs(c)
	t.check(d.has("bag_a") and d.has("bag_b") and d.has("not_bag"), "有两种包、一件非包")
	var ids := [d["bag_a"], d["bag_a"], d["bag_b"]]
	var a := _meta(c)
	var b := _meta(c)
	var rest := _rest(a)
	var ca := _count(a)
	var cb := _count(b)
	var p := P.plan(a, c.items, &"mod209_k1", ids)
	t.eq([bool(p["ok"]), int(p["given"]), (p["uids"] as Array).size(), _m(a)], [true, 3, 3, _m(b)], "预演：三只，真包架不动")
	t.eq(int(ca["n"]), 0, "预演不发变更通知")
	var r := P.grant(a, c.items, Mod209Config.from({}), P.new_book(), &"mod209_k1", ids, "g1")
	var n := b.grant_starting_bags(_ref(&"mod209_k1", ids), c.items)
	t.eq([r["why"], int(r["receipt"]["given"]), n], ["", 3, 3], "发三只，原也三只")
	t.eq(_m(a), _m(b), "包架、uid 计数、已领标记同原")
	t.eq(r["receipt"]["uids"], p["uids"], "UID 序列 = 预演")
	t.eq(int(ca["n"]), int(cb["n"]), "变更通知次数同原（%d）" % int(cb["n"]))
	t.eq(a.rack.count_of(StringName(d["bag_a"])), 2, "同包两只")
	t.eq(_rest(a), rest, "仓库（首次套装）与其余存档不动")
	t.eq(r["notice"], {"given": 3, "skipped": 0}, "提示开：给数")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-209 · 重复选择、旧档已领、换档：同号 = 原回执；换号 = 已领不重发；旧档 bag_grants 照认；另一档各领各的；两轮读回")
	var c := _c()
	var d := _defs(c)
	var ids := [d["bag_a"]]
	var a := _meta(c)
	var cfg := Mod209Config.from({})
	var book := P.new_book()
	P.grant(a, c.items, cfg, book, &"mod209_k", ids, "g1")
	var m1 := _m(a)
	t.eq([P.grant(a, c.items, cfg, book, &"mod209_k", ids, "g1")["why"], _m(a)], [P.PREFIX + P.X_DONE, m1], "同号：原回执，不重发")
	t.eq([P.grant(a, c.items, cfg, book, &"mod209_k", ids, "g2")["why"], _m(a)], [P.PREFIX + P.X_ALREADY, m1], "换号（重复选择）：已领，不重发")
	t.eq(P.grant(a, c.items, cfg, book, &"mod209_k", [d["bag_b"]], "g1")["why"], P.PREFIX + P.X_MISMATCH, "同号异单拒")
	var old := _meta(c)
	old.bag_grants.append(&"mod209_k")
	var mo := _m(old)
	t.eq([P.grant(old, c.items, cfg, P.new_book(), &"mod209_k", ids, "g1")["why"], _m(old)], [P.PREFIX + P.X_ALREADY, mo], "旧档已领：不发")
	var other := _meta(c)
	t.eq(P.grant(other, c.items, cfg, book, &"mod209_k2", ids, "h1")["why"], "", "换档：另一档自己的标识照发")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())), c.items, c.meta_rules)
	t.eq([P.grant(back, c.items, cfg, P.new_book(), &"mod209_k", ids, "g9")["why"], _m(back)], [P.PREFIX + P.X_ALREADY, _m(a)], "读档重启：已领照认，不重发")
	var rb := Mod209Run.round_trip(cfg, book)
	var rb2 := Mod209Run.round_trip(rb[0], rb[1])
	t.eq(JSON.stringify(rb2[1]), JSON.stringify(rb[1]), "回执本两轮一致")
	t.eq(P.grant(a, c.items, rb2[0], rb2[1], &"mod209_k", ids, "g1")["why"], P.PREFIX + P.X_DONE, "读回后同号：原回执")
	t.eq(JSON.stringify(Mod209Run.restore({})[1]), JSON.stringify(P.new_book()), "旧档没有 mod209：空本")
	t.eq(P.grant(a, c.items, cfg, book, &"", ids, "z")["why"], P.PREFIX + P.X_NO_KEY, "没标识拒")
	t.eq(P.grant(a, c.items, cfg, book, &"k", ids, "")["why"], P.PREFIX + P.X_NO_RID, "没请求号拒")


static func run_rows(t: TestCase) -> void:
	t.begin("MOD-209 · 缺定义、非包：照原样跳过、逐行报告；全清单都发不了 = 不记已领（原入口会记）")
	var c := _c()
	var d := _defs(c)
	var ids := [d["bag_a"], "mod209_no_such_bag", d["not_bag"]]
	var a := _meta(c)
	var b := _meta(c)
	var r := P.grant(a, c.items, Mod209Config.from({}), P.new_book(), &"mod209_r", ids, "g1")
	b.grant_starting_bags(_ref(&"mod209_r", ids), c.items)
	t.eq([r["why"], int(r["receipt"]["given"])], ["", 1], "发一只")
	t.eq(_m(a), _m(b), "与原一样（跳过缺定义与非包）")
	t.eq((r["receipt"]["rows"] as Array).map(func(x: Dictionary) -> String: return String(x["why"])), ["", "missing_def", "not_bag"], "逐行报告")
	t.eq(r["notice"], {"given": 1, "skipped": 2}, "提示带跳过数")
	var e := _meta(c)
	var m0 := _m(e)
	var bad := ["mod209_no_such_bag", d["not_bag"]]
	t.eq([P.grant(e, c.items, Mod209Config.from({}), P.new_book(), &"mod209_e", bad, "g1")["why"], _m(e)], [P.PREFIX + P.X_NOTHING, m0], "全不能发：不发、不记已领")
	var f := _meta(c)
	f.grant_starting_bags(_ref(&"mod209_e", bad), c.items)
	t.check(f.bag_grants.has(&"mod209_e"), "对照：原入口这时也记了已领（差异见记录）")


static func run_partial(t: TestCase) -> void:
	t.begin("MOD-209 · 插入失败：副本插不全 = 整批不发不记；真包架插到一半 = 整批退回（包架、uid 计数）不耗资格；之后照常领一次")
	var c := _c()
	var d := _defs(c)
	var ids := [d["bag_a"], d["bag_a"], d["bag_b"]]
	var a := _meta(c)
	a.rack.capacity = 2
	var m0 := _m(a)
	var r := P.grant(a, c.items, Mod209Config.from({}), P.new_book(), &"mod209_p", ids, "g1")
	t.eq([r["why"], int(r["plan"]["given"]), _m(a)], [P.PREFIX + P.X_ROOM, 2, m0], "包架只收得下 2：整批不发、不记已领")
	var o := _meta(c)
	o.rack.capacity = 2
	o.grant_starting_bags(_ref(&"mod209_p", ids), c.items)
	t.check(o.bag_grants.has(&"mod209_p") and o.rack.item_count() == 2, "对照：原入口发 2 只、丢 1 只、已记已领")
	var b := _meta(c)
	var mb := _m(b)
	var cb := _count(b)
	var book := P.new_book()
	var r2 := P.grant(b, c.items, Mod209Config.from({}), book, &"mod209_p", ids, "g1", {"fail_after": 1})
	t.eq([r2["why"], int(r2["inserted"]), _m(b), b.rack.capacity], [P.PREFIX + P.X_ROLLBACK + ":partial", 1, mb, 0], "真包架插到一半：退回，包架与 uid 计数同前，没记已领")
	t.check(not b.bag_grants.has(&"mod209_p") and not (book["done"] as Dictionary).has("g1"), "资格没耗、没留回执")
	var r3 := P.grant(b, c.items, Mod209Config.from({}), book, &"mod209_p", ids, "g2")
	var tw := _meta(c)
	tw.grant_starting_bags(_ref(&"mod209_p", ids), c.items)
	t.eq([r3["why"], _m(b)], ["", _m(tw)], "退回后再领：一次，与原正常领一样（UID 不跳号）")
	t.check(int(cb["n"]) >= 1, "退回与重领发过变更通知")


static func run_notice_off(t: TestCase) -> void:
	t.begin("MOD-209 · 提示关 / 非布尔：不给提示，一次性授予照常")
	var c := _c()
	var d := _defs(c)
	var a := _meta(c)
	var b := _meta(c)
	var ra := P.grant(a, c.items, Mod209Config.from({"bag.grant_notice": false}), P.new_book(), &"mod209_n", [d["bag_a"]], "g1")
	var rb := P.grant(b, c.items, Mod209Config.from({"bag.grant_notice": "x"}), P.new_book(), &"mod209_n", [d["bag_a"]], "g1")
	t.eq([ra["why"], ra["notice"], String(ra["receipt"]["notice_off"])], ["", {}, "off"], "关：照发、没提示")
	t.eq([rb["why"], rb["notice"], String(rb["receipt"]["notice_off"])], ["", {}, "invalid"], "非布尔：只停提示")
	t.eq(_m(a), _m(b), "两边一样")
