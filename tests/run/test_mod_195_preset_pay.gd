## MOD-195：出发预设的选用、报价与实际扣款（真 GameFlow.begin，真预设表；隔离局外 / 局档）。
extends RefCounted

const Q := preload("res://core/run/mod_195/mod195_preset_pay.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod195_"


static func flow(tag: String, funds: int = 5000) -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	f.loadouts = GameFlow.load_loadouts()
	f.meta.funds = funds
	MetaSave.write(f.meta, f.meta_path)
	return f


static func find(f: GameFlow, id: StringName) -> LoadoutDef:
	for l in f.loadouts:
		if l != null and l.id == id:
			return l
	return null


## 这一章列得出的第一套某档预设
static func first_of(f: GameFlow, chapter: ChapterDef, tier: StringName) -> LoadoutDef:
	for l in f.presets(chapter):
		if l.tier == tier:
			return l
	return null


static func ch(f: GameFlow) -> ChapterDef:
	return f.chapters[0]


static func go(f: GameFlow, p: LoadoutDef, cash: int = 0, req: String = "r1", extra: int = 0) -> Dictionary:
	var g: Mod195PresetPay = Q.new(f)
	var q := g.quote(ch(f), p, cash, extra)
	var r := g.confirm(ch(f), p, q["ticket"], {"seed": 7}, req)
	r["quote"] = q
	r["g"] = g
	return r


static func run_lists(t: TestCase) -> void:
	t.begin("MOD-195 · 列表与报价：章节指定 / 默认列表；免费、收费、高级、自备分开给价钱、券种、带入价值")
	var f := flow("lists")
	var c := ch(f)
	var paid := first_of(f, c, LoadoutDef.TIER_PAID)
	var free := first_of(f, c, LoadoutDef.TIER_FREE)
	t.not_null(paid, "这一章列得出收费的")
	t.not_null(free, "列得出免费的")
	var g: Mod195PresetPay = Q.new(f)
	var qp := g.quote(c, paid)
	t.eq([qp["ok"], qp["ticket"]["kind"], qp["ticket"]["price"], qp["ticket"]["value"]], [true, Q.PAID, f.preset_price(paid), f.preset_value(paid)], "收费：价钱与带入价值同原算法")
	var qf := g.quote(c, free)
	t.eq([qf["ticket"]["price"], qf["ticket"]["ticket"], qf["ticket"]["value"]], [0, "", 0], "免费：不收钱、不用券、不算预算")
	var qs := g.quote(c, null, 100)
	t.eq([qs["ok"], qs["ticket"]["kind"], qs["ticket"]["cash"]], [true, Q.SELF, 100], "自备：照原路")
	var only := c.duplicate() as ChapterDef
	only.presets = [free.id] as Array[StringName]
	t.eq(f.presets(only), [free] as Array[LoadoutDef], "章节指定只列那一套")
	t.eq(g.quote(only, paid)["why"], Q.NOT_LISTED, "不在这一章的列表：不报")
	S.cleanup(PREFIX + "lists")


static func run_paid(t: TestCase) -> void:
	t.begin("MOD-195 · 收费：恰够、差一点、带现金与付费抢同一笔钱；实扣 = 价钱 + 带入现金，只一次")
	var f := flow("paid")
	var paid := first_of(f, ch(f), LoadoutDef.TIER_PAID)
	var price := f.preset_price(paid)
	f.meta.funds = price - 1
	var g: Mod195PresetPay = Q.new(f)
	t.eq(g.quote(ch(f), paid)["why"], Q.SHORT_FUNDS, "差 1：不报")
	f.meta.funds = price
	var r := go(f, paid, 50)
	t.check(bool(r["ok"]), "恰够：出发")
	t.eq(r["quote"]["ticket"]["cash"], 0, "恰够时想带 50：付完没余钱，现金封到 0")
	t.check(Q.matches(r["quote"]["ticket"], r["receipt"]), "回执对上报价 %s" % [r["receipt"]])
	t.eq(f.meta.funds, 0, "局外钱扣光")
	var again: Dictionary = (r["g"] as Mod195PresetPay).confirm(ch(f), paid, r["quote"]["ticket"], {"seed": 7}, "r1")
	t.check(bool(again["replayed"]), "同一请求号：重放回执")
	t.eq(f.meta.funds, 0, "重复出发不再扣")
	t.eq((r["g"] as Mod195PresetPay).confirm(ch(f), paid, r["quote"]["ticket"], {"seed": 7}, "r2")["why"], Q.BUSY, "换请求号、局还在：不出发")
	S.cleanup(PREFIX + "paid")
	var h := flow("paid2", 10000)
	var p2 := first_of(h, ch(h), LoadoutDef.TIER_PAID)
	var r2 := go(h, p2, 300)
	t.check(bool(r2["ok"]) and Q.matches(r2["quote"]["ticket"], r2["receipt"]), "带 300 现金：局外少 价钱 + 300，钱包 300")
	t.eq(h.meta.funds, 10000 - h.preset_price(p2) - 300, "局外余额")
	S.cleanup(PREFIX + "paid2")


static func run_advanced(t: TestCase) -> void:
	t.begin("MOD-195 · 高级：缺券不报；有券用一张、不扣钱、不算预算；券不退")
	var f := flow("adv")
	var adv := first_of(f, ch(f), LoadoutDef.TIER_ADVANCED)
	if adv == null:
		t.uncovered("这一章不列高级预设")
		S.cleanup(PREFIX + "adv")
		return
	var g: Mod195PresetPay = Q.new(f)
	t.eq(g.quote(ch(f), adv)["why"], Q.NO_TICKET, "缺券")
	f.meta.add_ticket(adv.ticket, 1)
	var r := go(f, adv)
	t.check(bool(r["ok"]) and Q.matches(r["quote"]["ticket"], r["receipt"]), "用一张券出发")
	t.eq([f.meta.ticket_count(adv.ticket), f.meta.funds], [0, 5000], "券 0 张、钱不动")
	f.run.fail(&"mod195_test")
	t.eq(f.meta.ticket_count(adv.ticket), 0, "局败了券也不退")
	S.cleanup(PREFIX + "adv")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-195 · 报价之后变了：同价换品、调价、带入价值改了都拒；缺定义的收费预设不报")
	var f := flow("stale")
	var c := ch(f)
	var paid := first_of(f, c, LoadoutDef.TIER_PAID)
	var g: Mod195PresetPay = Q.new(f)
	var q := g.quote(c, paid)
	var twin := paid.duplicate() as LoadoutDef
	twin.items = paid.items.duplicate()
	twin.items.reverse()
	if twin.items == paid.items:
		twin.items.append(paid.items[0])
	f.loadouts.append(twin)
	var r := g.confirm(c, twin, q["ticket"], {"seed": 7}, "a")
	t.eq([r["why"], r["diff"].has("items")], [Q.STALE, true], "换了清单（同名同档）：拒")
	f.loadouts.erase(twin)
	var funds := f.meta.funds
	f.market().price_mult *= 2.0
	r = g.confirm(c, paid, q["ticket"], {"seed": 7}, "b")
	t.eq([r["why"], r["diff"].has("price")], [Q.STALE, true], "调价：拒")
	f.market().price_mult /= 2.0
	t.eq(f.meta.funds, funds, "拒了不扣")
	var bad := paid.duplicate() as LoadoutDef
	bad.items = paid.items.duplicate()
	bad.items.append(&"no_such_item")
	f.loadouts.append(bad)
	var qb := g.quote(c, bad)
	t.eq([qb["why"], qb["missing"]], [Q.MISSING_DEF, ["no_such_item"]], "缺定义：列出，不报")
	f.loadouts.erase(bad)
	var qe := g.quote(c, paid, 0, 40)
	r = g.confirm(c, paid, q["ticket"].merged({"extra_value": 40}, true), {"seed": 7}, "c")
	t.check(bool(r["ok"]), "仓库带入价值写进报价后出发")
	t.eq(r["receipt"]["value"], int(qe["ticket"]["value"]) + 40, "倒计时拿到的带入值 = 预设 + 仓库")
	S.cleanup(PREFIX + "stale")


static func run_fail(t: TestCase) -> void:
	t.begin("MOD-195 · 出发没成（局档写不进）：钱、券、仓库原样；之后同一张报价再来一次成，只扣一次")
	var f := flow("fail")
	var paid := first_of(f, ch(f), LoadoutDef.TIER_PAID)
	var g: Mod195PresetPay = Q.new(f)
	var q := g.quote(ch(f), paid, 100)
	var held := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	DirAccess.make_dir_recursive_absolute(held)
	var before := JSON.stringify(f.meta.to_dict())
	var r := g.confirm(ch(f), paid, q["ticket"], {"seed": 7}, "x")
	t.eq([r["ok"], r["why"], r["receipt"]], [false, Q.BEGIN_FAILED, {"paid": 0, "tickets_spent": 0}], "失效不扣")
	t.eq(JSON.stringify(f.meta.to_dict()), before, "局外一字不差")
	DirAccess.remove_absolute(held)
	r = g.confirm(ch(f), paid, q["ticket"], {"seed": 7}, "x")
	t.check(bool(r["ok"]) and not bool(r["replayed"]) and Q.matches(q["ticket"], r["receipt"]), "再来一次成了，实扣对上")
	S.cleanup(PREFIX + "fail")


static func run_original(t: TestCase) -> void:
	t.begin("MOD-195 · 原 begin 对照：界面传错价钱 / 券种时原 begin 照收；本卡按报价拒")
	var f := flow("orig")
	var paid := first_of(f, ch(f), LoadoutDef.TIER_PAID)
	var run := f.begin(ch(f), paid, 7, [] as Array[int], null, [], null, &"", 0, -1, 0, 1, &"", paid)
	t.not_null(run, "原 begin：收费预设只收 1 也出发")
	t.eq(f.meta.funds, 5000 - 1, "原 begin：扣的是传进来的 1")
	S.cleanup(PREFIX + "orig")
