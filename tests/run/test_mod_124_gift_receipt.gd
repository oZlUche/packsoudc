## MOD-124 声望赠礼抽取与到账核对（[Mod124Gift] [Mod124Run]），真实 GameFlow、阵营与仓库：
## 固定礼、随机礼、多份应领、无资格、仓满、写失败与写入结果不明；两轮读回核已领数、入库与待入库去向；
## 同号不重掷、同一份重领还是同一个种子；不预抽，预览不动声望与已领数。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_124/mod124_gift.gd")
const Run := preload("res://core/run/mod_124/mod124_run.gd")

const FIXED := &"mod124_fixed"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, "mod124_" + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 100
	return f


static func _clean(tag: String) -> void:
	Support.cleanup("mod124_" + tag)


## 固定礼：每 10 点一份，30 金币 + 两件 [param item]
static func fixed_def(item: String = "iron_ore") -> FactionDef:
	var d := FactionDef.new()
	d.id = FIXED
	d.gift_every = 10
	d.gift_pool.append({"funds": 30, "item": item, "count": 2})
	return d


static func _desk(f: GameFlow, save: String = "S1", fd: FactionDef = null) -> Mod124Gift:
	var desk := M.new(f, save)
	desk.factions[String(FIXED)] = fd if fd != null else fixed_def()
	return desk


static func _wh(f: GameFlow) -> Array:
	var out: Array = []
	for inst in f.meta.warehouse.items():
		out.append([(inst as ItemInstance).uid, String((inst as ItemInstance).def.id)])
	out.sort()
	return out


static func run_fixed_and_random(t: TestCase) -> void:
	t.begin("MOD-124 · 固定礼与随机礼：预览不抽、不动已领数；领取与原 claim_gift（同一种子）逐项一致；多份应领逐份换种子")
	var c := TestSupport.load_content("free_mode")
	ItemInstance.reset_uid_counter()
	var a := _flow(c, "fa")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "fb")
	for f in [a, b]:
		(f as GameFlow).meta.commissions.rep[String(FIXED)] = 25
		(f as GameFlow).meta.commissions.rep["legion"] = 50
	var desk := _desk(b)
	var v := desk.view(FIXED)
	t.eq([v["due"], v["claimed"], b.meta.funds], [2, 0, 100], "view: 2 due, nothing claimed")
	var q := desk.quote(FIXED)
	t.eq([q["why"], q["n"], b.meta.commissions.gifts_claimed.get(String(FIXED), 0), b.meta.funds], ["", 1, 0, 100], "quote rolls nothing")
	var r := desk.claim(q, "g1")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(q["seed"])
	var o := Commissions.claim_gift(a.meta, fixed_def(), a.items, rng)
	t.eq([r["ok"], b.meta.funds, _wh(b), r["receipt"]["funds"]], [true, a.meta.funds, _wh(a), int(o["funds"])], "fixed gift same as original")
	t.eq([(r["receipt"]["stored"] as Dictionary).size(), r["receipt"]["pending"], r["receipt"]["claimed"]], [2, [], 1], "two stored, none pending")
	var q2 := desk.quote(FIXED)
	t.eq([q2["n"], q2["seed"] != q["seed"]], [2, true], "second share: next ordinal, own seed")
	t.eq(desk.claim(q2, "g2")["ok"], true, "second share")
	var rng1 := RandomNumberGenerator.new()
	rng1.seed = int(q2["seed"])
	Commissions.claim_gift(a.meta, fixed_def(), a.items, rng1)
	t.eq(desk.quote(FIXED)["why"], M.X_NONE_DUE, "all claimed")
	var vl := desk.view(&"legion")
	t.eq([vl["due"], (vl["pool"] as Array).size(), (vl["pool"][0] as Dictionary).has("odds")], [2, 1, true], "random gift view lists odds")
	var ql := desk.quote(&"legion")
	var rl := desk.claim(ql, "l1")
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = int(ql["seed"])
	var ol := Commissions.claim_gift(a.meta, Commissions.faction(&"legion"), a.items, rng2)
	t.eq(JSON.stringify(rl["receipt"]["got"]), JSON.stringify(JSON.parse_string(JSON.stringify(ol["got"]))), "random gift: same draw as original with that seed")
	t.eq([_wh(b), b.meta.commissions.rep_of(&"legion")], [_wh(a), 50], "warehouse same, rep untouched")
	_clean("fa")
	_clean("fb")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-124 · 无资格、未知阵营；同号回原回执不重掷、同号换份拒；报价后声望变了拒；跨档拒")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "rf")
	var desk := _desk(f)
	t.eq(desk.quote(FIXED)["why"], M.X_NONE_DUE, "rep 0: none due")
	t.eq(desk.quote(&"pantheon")["why"], M.X_NONE_DUE, "faction without gifts")
	t.eq(desk.quote(&"nobody")["why"], M.X_NO_FACTION, "unknown faction")
	f.meta.commissions.rep[String(FIXED)] = 20
	var q := desk.quote(FIXED)
	var r := desk.claim(q, "r1")
	var funds := f.meta.funds
	var again := desk.claim(q, "r1")
	t.eq([again["why"], f.meta.funds, JSON.stringify(again["receipt"])], [M.X_REPLAY, funds, JSON.stringify(r["receipt"])], "same req: replay, no reroll")
	t.eq(desk.claim(desk.quote(FIXED), "r1")["why"], M.X_REQ_CLASH, "same req, next share")
	var q2 := desk.quote(FIXED)
	f.meta.commissions.rep[String(FIXED)] = 30
	t.eq(desk.claim(q2, "r2")["why"], M.X_STALE, "rep changed after quote")
	t.eq(_desk(f, "S2").claim(desk.quote(FIXED), "r3")["why"], M.X_SAVE, "other save")
	_clean("rf")


static func run_full(t: TestCase) -> void:
	t.begin("MOD-124 · 仓满：放不下的进待入库，副本与真实去向一致；页满时原规则加页")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "fu")
	f.meta.commissions.rep[String(FIXED)] = 10
	var big := ""
	for id in f.items.ids(true):
		var d := f.items.get_def(id)
		if d != null and d.cell_count() >= 4 and MetaState.keeps(d) and not d.has_tag(&"bag"):
			big = String(id)
			break
	# 只换内存里的仓库、规则没换：读档副本按规则大小建仓，与真实去向不同 → 拒且退回
	f.meta.warehouse = Warehouse.new(Vector2i(1, 1), MetaState.WAREHOUSE_ID)
	var desk := _desk(f, "S1", fixed_def(big))
	var x := desk.claim(desk.quote(FIXED), "u0")
	t.eq([x["why"], f.meta.reward_pending.size(), f.meta.commissions.gifts_claimed.get(String(FIXED), 0)], [M.X_MISMATCH, 0, 0], "copy and real differ: refused, restored")
	# 规则也是 1×1：真满
	var rules := (f.meta.rules if f.meta.rules != null else GameFlow.load_meta_rules()).duplicate() as MetaRules
	rules.warehouse_size = Vector2i(1, 1)
	f.meta.rules = rules
	f.meta.warehouse = Warehouse.new(Vector2i(1, 1), MetaState.WAREHOUSE_ID)
	var r := desk.claim(desk.quote(FIXED), "u1")
	t.eq([r["ok"], (r["receipt"]["stored"] as Dictionary).size(), r["receipt"]["pending"], f.meta.reward_pending.size()], [true, 0, [big, big], 2],
		"%s does not fit a 1x1 page: both pending (%s)" % [big, r["why"]])
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, rules, f.tech_defs)
	t.eq([back.reward_pending.size(), back.commissions.gifts_claimed.get(String(FIXED), 0)], [2, 1], "read back: pending kept, claimed 1")
	var g := _flow(c, "fv")
	g.meta.commissions.rep[String(FIXED)] = 10
	var pages := g.meta.warehouse.page_count()
	while true:
		var ore := ItemInstance.create(g.items.get_def(&"iron_ore"), 0)
		ore.uid = g.meta.allocate_uid()
		if not g.meta.warehouse.page(0).try_add(ore):
			break
	var dg := _desk(g)
	var r2 := dg.claim(dg.quote(FIXED), "u2")
	t.eq([r2["ok"], (r2["receipt"]["stored"] as Dictionary).size(), r2["receipt"]["pages"][0], r2["receipt"]["pages"][1] >= pages], [true, 2, pages, true], "page full: stored by original rule (%s)" % r2["why"])
	_clean("fu")
	_clean("fv")


static func run_write_and_recover(t: TestCase) -> void:
	t.begin("MOD-124 · 写失败整份退回、同号重发同一结果；写入不明挂待核，读回没领 → 撤掉、再领同一种子同一结果；读回已领 → 补回执；账本存读")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "wr")
	f.meta.commissions.rep["legion"] = 50
	var desk := _desk(f)
	var q := desk.quote(&"legion")
	var before := JSON.stringify(f.meta.to_dict())
	desk.writer = func() -> Variant: return false
	t.eq([desk.claim(q, "w1")["why"], JSON.stringify(f.meta.to_dict()) == before], [M.X_WRITE, true], "write failed: restored")
	var disk_old := MetaState.from_dict(JSON.parse_string(before), f.items, f.meta.rules, f.tech_defs)
	desk.writer = func() -> Variant: return null
	var u := desk.claim(q, "w1")
	t.eq([u["why"], desk.quote(&"legion")["why"]], [M.X_UNKNOWN, M.X_PENDING], "unknown: pending blocks the faction")
	var book := Run.restore(Run.save(desk.book))
	var d2 := M.new(f, "S1", book)
	var rec := d2.recover(&"legion", disk_old)
	t.eq([rec["state"], f.meta.commissions.gifts_claimed.get("legion", 0)], [M.R_UNWRITTEN, 0], "read back not claimed: unwritten, meta = disk")
	var q2 := d2.quote(&"legion")
	var r := d2.claim(q2, "w1")
	t.eq([q2["seed"], JSON.stringify(r["receipt"]["got"])], [q["seed"], JSON.stringify(u["receipt"]["got"])], "claim again: same seed, same goods")
	var q3 := d2.quote(&"legion")
	d2.writer = func() -> Variant: return null
	var u3 := d2.claim(q3, "w2")
	var disk_new := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
	var rec2 := d2.recover(&"legion", disk_new)
	t.eq([rec2["state"], d2.claim(q3, "w2")["why"], f.meta.commissions.gifts_claimed.get("legion", 0)], [M.R_WRITTEN, M.X_REPLAY, 2], "read back claimed: receipt kept, replay")
	t.eq(JSON.stringify(rec2["receipt"]), JSON.stringify(u3["receipt"]), "recovered receipt = pending one")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
	_clean("wr")
