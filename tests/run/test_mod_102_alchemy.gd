## MOD-102 炼金分解预览与确认（[Mod102Config] [Mod102Alchemy] [Mod102Run]），真实 GameFlow 仓库 / 食材仓库 / 尘与原 Alchemy 规则：
## 混合可分解与受限项（锁着的、不在的）、同名替换、重复 UID、关项后确认、材料状态变化、中断重试；
## 与原 dissolve_items 逐件对照（选中的件和尘一样）；拒绝不消耗；读回重放不重复发放；单关炼金不影响已有尘的打造补料。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const A354 := preload("res://tests/meta/test_alchemy_354.gd")
const PREFIX := "mod102_"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 1000
	A354._open(f)
	return f


static func _add(f: GameFlow, id: StringName, pantry := false) -> int:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	var ok := f.meta.canteen.store.try_add(inst) if pantry else f.meta.warehouse.try_add(inst)
	return inst.uid if ok else -1


## 同一份内容的两份存档（a = 原 GameFlow，b = 本层），各放同样几件。返回 [a, b, uids{name: uid}]
static func _pair(tag: String) -> Array:
	var c := TestSupport.load_content("free_mode")
	var out: Array = []
	var uids := {}
	for side in ["a", "b"]:
		ItemInstance.reset_uid_counter()
		var f := _flow(c, tag + side)
		for row in [["ore1", &"iron_ore", false], ["ore2", &"iron_ore", false], ["knife", &"broadsword", false], ["maul", &"flame_meteor_maul", false],
				["arrows", &"arrows", false], ["root", &"sour_wheat", true]]:
			uids[row[0]] = _add(f, row[1], row[2])
		f.meta.warehouse.get_item(int(uids["knife"])).set_locked(true)
		out.append(f)
	out.append(uids)
	return out


static func _done(tag: String) -> void:
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func _cfg(raw := {}) -> Mod102Config:
	return Mod102Config.from(raw)


static func _m(f: GameFlow) -> Array:
	return [f.meta.dust, f.meta.funds, JSON.stringify(f.meta.warehouse.to_dict()), JSON.stringify(f.meta.canteen.store.to_dict())]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-102 · 配置：camp.alchemy 默认开；false 关；非布尔只停炼金；其余 camp.* 交 MOD-05；未知键留")
	t.check(Mod102Keys.present(), "MOD-05 在")
	t.check(_cfg().on(), "默认开")
	t.eq(_cfg({"camp.alchemy": false}).why_off(), Mod05CampKeys.WHY_OFF, "关")
	var bad := _cfg({"camp.alchemy": 2, "camp.smithy": false, "zz": 1})
	t.eq([bad.why_off(), Mod05CampKeys.on(bad.s05, Mod05CampKeys.SMITHY), bad.unknown], ["invalid", false, {"zz": 1}], "坏值只停炼金；锻造交 MOD-05")
	t.eq(Mod102Config.from({}, false).why_off(), "absent", "MOD-05 不在")
	t.check(not Mod102Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"camp.alchemy": false}).to_dict()))).on(), "读回一致")


static func run_match(t: TestCase) -> void:
	t.begin("MOD-102 · 混合清单：原规则选中的件和尘逐项对得上；锁着的、不在的列出跳过；预览只读；确认与原 dissolve_items 同")
	var p := _pair("m")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	t.check(int(u["root"]) > 0 and b.meta.canteen.store.has_item(int(u["root"])), "酸麦在食材仓库")
	var req := [u["ore1"], u["knife"], u["maul"], u["arrows"], u["root"], 99999]
	var cfg := _cfg()
	var m0 := _m(b)
	var pv := Mod102Alchemy.preview(b, cfg, req)
	t.eq(_m(b), m0, "预览只读")
	t.check(pv["ok"], "预览过了：%s" % pv["why"])
	var orig: Dictionary = a.alchemy_preview(req)
	t.eq([pv["count"], pv["value"], pv["dust"], pv["funds"]], [orig["count"], orig["value"], orig["dust"], orig["funds"]], "合计 = 原 alchemy_preview（同一请求）")
	t.eq((pv["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"])), [u["ore1"], u["maul"], u["arrows"], u["root"]], "选中：原规则能丢的四件（含食材仓库）")
	t.eq(pv["skipped"], [{"uid": u["knife"], "why": Alchemy.WHY_LOCKED}, {"uid": 99999, "why": Mod102Alchemy.SKIP_GONE}], "跳过：锁着的刀、不在的号")
	var maul: Dictionary = (pv["rows"] as Array)[1]
	t.check(bool(maul["capped"]) and int(maul["one"]) == int(maul["cap"]), "大锤按封顶单算")
	var p_loss: float = pv["loss"]
	var each := 0
	for r in pv["rows"]:
		t.eq(int(r["one"]), Alchemy.dust_of_one(b.meta.warehouse.get_item(int(r["uid"])) if r["src"] == "warehouse" else b.meta.canteen.store.get_item(int(r["uid"])), p_loss, b.items), "单件尘 %s" % r["def"])
		each += int(r["value"])
	t.eq(each, int(pv["value"]), "逐件尘值之和 = 合计尘值")
	var book := Mod102Alchemy.new_book()
	var r1 := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "d1")
	var ga := a.dissolve_items(req)
	t.eq([r1["why"], r1["receipt"]["count"], r1["receipt"]["dust"]], ["", ga["count"], ga["dust"]], "确认：件数、尘与原 dissolve_items 同")
	t.eq(_m(b), _m(a), "两份存档一样（尘、仓库、食材仓库）")
	t.check(b.meta.warehouse.has_item(int(u["ore2"])) and b.meta.warehouse.has_item(int(u["knife"])), "同名另一件、锁着的刀都还在")
	var back := MetaSave.from_text(FileAccess.get_file_as_string(String(Support.paths(PREFIX + "mb")["meta"])), b.items, b.meta_rules)
	t.check(back != null and back.dust == b.meta.dust, "原服务存了档")
	_done("m")


static func run_dup_swap(t: TestCase) -> void:
	t.begin("MOD-102 · 重复 UID 拒（原服务静默去重）；同名替换、挪位、材料状态变化、解锁都算过期；拒绝不消耗")
	var p := _pair("s")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod102Alchemy.new_book()
	var d := Mod102Alchemy.preview(b, cfg, [u["ore1"], u["ore1"]])
	t.eq([d["ok"], d["why"]], [false, Mod102Alchemy.PREFIX + Mod102Alchemy.X_DUP + ":%d" % int(u["ore1"])], "重复 UID 拒")
	t.eq(int(b.alchemy_preview([u["ore1"], u["ore1"]])["count"]), 1, "对照：原服务算一件")
	# 同名替换：预览 ore1 后把它换成同名新的一件（新 uid 补到原号上不可能，故换成另一件同名放回原位）
	var pv := Mod102Alchemy.preview(b, cfg, [u["ore1"], u["root"]])
	var old := b.meta.warehouse.get_item(int(u["ore1"]))
	var page := b.meta.warehouse.page_of(old.uid)
	var at := old.origin
	b.meta.warehouse.remove(old.uid)
	var twin := ItemInstance.create(b.items.get_def(&"iron_ore"), 0)
	twin.uid = old.uid     # 同号同名、另一件（换件）
	twin.state["mod102_tag"] = 1
	b.meta.warehouse.place(twin, at, 0, page)
	var m1 := _m(b)
	var r := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "s1")
	t.eq(r["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_STALE, "同号换成同名另一件：过期")
	t.eq([_m(b), book["jobs"].size()], [m1, 0], "拒绝不消耗、不记账")
	b.meta.warehouse.remove(twin.uid)
	b.meta.warehouse.place(old, at, 0, page)
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "s1b")["why"], "", "放回原件：照常确认")
	# 挪位：同一件换个空格
	var pv2 := Mod102Alchemy.preview(b, cfg, [u["ore2"]])
	var o2 := b.meta.warehouse.get_item(int(u["ore2"]))
	var pg2 := b.meta.warehouse.page_of(o2.uid)
	var at2 := o2.origin
	b.meta.warehouse.remove(o2.uid)
	var moved := false
	for y in 8:
		for x in 8:
			if not moved and Vector2i(x, y) != at2 and b.meta.warehouse.place(o2, Vector2i(x, y), 0, pg2):
				moved = true
	t.check(moved and o2.origin != at2, "挪到同页另一格")
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv2["ticket"], "s2")["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_STALE, "挪位：过期")
	# 材料状态变化：箭捆少了几支 → 尘值变
	var arrows := b.meta.warehouse.get_item(int(u["arrows"]))
	var pv3 := Mod102Alchemy.preview(b, cfg, [u["arrows"]])
	arrows.state[WearProfile.CHARGES_KEY] = 1
	var m3 := _m(b)
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv3["ticket"], "s3")["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_STALE, "材料状态变：过期")
	t.eq(_m(b), m3, "不消耗")
	var fresh := Mod102Alchemy.preview(b, cfg, [u["arrows"]])
	t.eq(int(fresh["dust"]), int(b.alchemy_preview([u["arrows"]])["dust"]), "重新预览 = 原服务新数")
	# 解锁：跳过的变成能丢 → 清单变了
	var pv4 := Mod102Alchemy.preview(b, cfg, [u["knife"], u["maul"]])
	b.meta.warehouse.get_item(int(u["knife"])).set_locked(false)
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv4["ticket"], "s4")["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_STALE, "解锁：清单变了，过期")
	b.meta.warehouse.get_item(int(u["knife"])).set_locked(true)
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv4["ticket"], "s4")["why"], "", "锁回去：照旧单确认")
	_done("s")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-102 · 关项后确认：旧报价不替代确认，拒绝不消耗；单关炼金后已有尘照常补料打造；再开照旧单确认")
	var p := _pair("o")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var book := Mod102Alchemy.new_book()
	var pv := Mod102Alchemy.preview(b, _cfg(), [u["ore1"]])
	t.check(pv["ok"], "开着预览")
	var off := _cfg({"camp.alchemy": false})
	var m0 := _m(b)
	var r := Mod102Alchemy.confirm(b, off, book, pv["ticket"], "o1")
	t.eq(r["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_OFF + ":" + Mod05CampKeys.WHY_OFF, "关后确认：拒")
	t.eq([_m(b), book["jobs"].size()], [m0, 0], "拒绝不消耗、不记账")
	t.eq(Mod102Alchemy.preview(b, off, [u["ore1"]])["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_OFF + ":" + Mod05CampKeys.WHY_OFF, "关着预览也拒")
	t.eq(Mod102Alchemy.confirm(b, _cfg({"camp.alchemy": "x"}), book, pv["ticket"], "o1")["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_OFF + ":invalid", "坏值：只停炼金")
	t.eq(Mod102Alchemy.confirm(b, _cfg(), book, pv["ticket"], "o2")["why"], "", "再开：照旧单确认")
	# 已有的尘：再关炼金，照常用来补料打造（camp.smithy 开）；仓库还剩一块铁矿石，补一块铁矿石 + 一根橡木
	b.meta.dust += 100
	b.meta.funds = 200
	b.meta.facility_levels[Smithy.ID] = 1
	b.smith_recipes = SmithRecipeDef.load_all()
	b.meta.mark_forged(&"smith_warhammer")
	var host := Mod05CampHost.new(b, off.s05)
	var fill := {"iron_ore": 1, "oak_log": 1}
	var cost := Alchemy.dust_cost(SmithRecipeDef.find(b.smith_recipes, &"smith_warhammer"), b.items, fill)
	var before := b.meta.dust
	t.eq(host.forge(&"smith_warhammer", fill), "", "关炼金：尘补料照打")
	t.check(cost > 0 and before - b.meta.dust == cost, "扣 %d 尘" % cost)
	t.eq(Mod102Alchemy.preview(b, off, [u["ore2"]])["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_OFF + ":" + Mod05CampKeys.WHY_OFF, "炼金仍关")
	_done("o")


static func run_interrupt(t: TestCase) -> void:
	t.begin("MOD-102 · 中断重试：调原服务前断 → 重试照常落账一次；落账后、写回执前断 → 重试补回执不再发；对不上 = 待核")
	var p := _pair("i")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod102Alchemy.new_book()
	var pv := Mod102Alchemy.preview(b, cfg, [u["ore1"]])
	var m0 := _m(b)
	var s1 := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "i1", {"stop": "before"})
	t.eq([s1["why"], _m(b), book["jobs"]["i1"]["state"]], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_PENDING + ":stopped", m0, "pending"], "原服务前断：没动，记 pending")
	var back := Mod102Run.round_trip(cfg, book)
	var r1 := Mod102Alchemy.confirm(b, back[0], back[1], pv["ticket"], "i1")
	var ga := a.dissolve_items([u["ore1"]])
	t.eq([r1["why"], r1["receipt"]["dust"], _m(b)], ["", ga["dust"], _m(a)], "读回重试：落账一次，与原服务同")
	book = back[1]
	var pv2 := Mod102Alchemy.preview(b, cfg, [u["ore2"]])
	var s2 := Mod102Alchemy.confirm(b, cfg, book, pv2["ticket"], "i2", {"stop": "after"})
	t.eq(s2["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_PENDING + ":stopped", "落账后断")
	var m2 := _m(b)
	var back2 := Mod102Run.round_trip(cfg, book)
	var r2 := Mod102Alchemy.confirm(b, back2[0], back2[1], pv2["ticket"], "i2")
	t.eq([r2["why"], bool(r2["receipt"].get("recovered", false)), _m(b)], ["", true, m2], "重试：认出已落账，补回执，不再发尘")
	a.dissolve_items([u["ore2"]])
	t.eq(_m(b), _m(a), "与原服务各分一次同")
	var r3 := Mod102Alchemy.confirm(b, back2[0], back2[1], pv2["ticket"], "i2")
	t.eq([r3["why"], _m(b)], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_DONE, m2], "再发：原回执")
	# 对不上：pending 后尘被别处改了
	var book3 := Mod102Alchemy.new_book()
	var pv3 := Mod102Alchemy.preview(b, cfg, [u["arrows"]])
	Mod102Alchemy.confirm(b, cfg, book3, pv3["ticket"], "i3", {"stop": "before"})
	b.meta.dust += 5
	var m4 := _m(b)
	t.eq([Mod102Alchemy.confirm(b, cfg, book3, pv3["ticket"], "i3")["why"], _m(b)], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_PENDING, m4], "件在、尘变了：待核，不发")
	_done("i")


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-102 · 读回重放：两轮存读后同号同单 = 原回执、不重复发放；同号异单 = mismatch；无请求号拒；旧档无 mod102 = 开、空本")
	var p := _pair("r")
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := _cfg()
	var book := Mod102Alchemy.new_book()
	var pv := Mod102Alchemy.preview(b, cfg, [u["ore1"], u["root"]])
	t.eq(Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "")["why"], Mod102Alchemy.PREFIX + Mod102Alchemy.X_NO_RID, "无请求号拒")
	var r := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "r1")
	t.eq(r["why"], "", "落账")
	var m1 := _m(b)
	var once := Mod102Run.round_trip(cfg, book)
	var twice := Mod102Run.round_trip(once[0], once[1])
	t.eq(JSON.stringify(twice[1]), JSON.stringify(once[1]), "两轮存读一致")
	t.eq(twice[1], book, "读回 = 原本（整数还原）")
	var again := Mod102Alchemy.confirm(b, twice[0], twice[1], pv["ticket"], "r1")
	t.eq([again["why"], again["receipt"]["dust"], _m(b)], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_DONE, r["receipt"]["dust"], m1], "读回重放：原回执，不重复发放")
	var other := Mod102Alchemy.preview(b, cfg, [u["ore2"]])
	t.eq([Mod102Alchemy.confirm(b, twice[0], twice[1], other["ticket"], "r1")["why"], _m(b)], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_MISMATCH, m1], "同号异单：拒")
	var legacy := Mod102Run.restore({})
	t.check((legacy[0] as Mod102Config).on() and (legacy[1]["jobs"] as Dictionary).is_empty(), "旧档：开、空本")
	_done("r")


static func run_guarded(t: TestCase) -> void:
	t.begin("MOD-102 · 危险项：要危险确认的（宝物一类）标在行上；没过原确认入口 = 拒、零消耗；过了与原 dissolve_items 同")
	var p := _pair("g")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var geo := {}
	for f in [a, b]:
		geo[f] = _add(f, &"amethyst_geode")
	t.eq(geo[a], geo[b], "两边同号")
	var cfg := _cfg()
	var book := Mod102Alchemy.new_book()
	var req := [u["ore1"], geo[b]]
	var pv := Mod102Alchemy.preview(b, cfg, req)
	t.eq((pv["rows"] as Array).map(func(row: Dictionary) -> bool: return bool(row["guarded"])), [false, true], "晶洞标 guarded（原 Alchemy.guarded）")
	var m0 := _m(b)
	var r := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "g1")
	t.eq([r["why"], r["guarded"], _m(b), book["jobs"].size()], [Mod102Alchemy.PREFIX + Mod102Alchemy.X_GUARDED, [geo[b]], m0, 0], "没过危险确认：拒，零消耗，不记账")
	var ok := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "g1", {"guarded_ok": true})
	var ga := a.dissolve_items(req)
	t.eq([ok["why"], ok["receipt"]["dust"], _m(b)], ["", ga["dust"], _m(a)], "过了：与原服务同")
	_done("g")
