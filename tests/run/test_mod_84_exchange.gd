## MOD-84 返程整批换（07S1）与单件拆（07S3）分开管（[Mod84Config] [Mod84Exchange] [Mod84Run]），全部在 L2-08 原演练 + MOD-69 上跑：
## 报价只读；换、拆、留按批号 + 版本 + 原 UID 集 + 目标提交，互斥结清、一次落地；关一项不吞另一项，全关时旧待选仍能留，
## 新批不停下等选；最高档缺料、同名不同件、绿换两白合计卖价不超原物；报价后关项、战后恢复、连点两种选择、
## 存档失败后重试，核原件去向、新 UID、地面数，不能二换或重抽。
extends RefCounted

const C := preload("res://tests/run/test_p07_scavenger_return_cards.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const AT := 4


static func _cfg(raw := {}) -> Mod84Config:
	return Mod84Config.from(raw)


static func _back(p: P07ScavengerReturnPractice, cfg: Mod84Config) -> Dictionary:
	Mod84Exchange.step(p, cfg, AT)
	Mod84Exchange.step(p, cfg, 0)
	return Mod84Exchange.step(p, cfg, AT)


static func _open(cards: Array, s: int, cfg: Mod84Config) -> P07ScavengerReturnPractice:
	var p := P.open(M.LOOP, cards, {"seed": s})
	_back(p, cfg)
	return p


static func _where(p: P07ScavengerReturnPractice, u: int) -> String:
	return String(p.record["trace"][str(u)]["where"])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-84 · 配置：两键默认开；坏值只停本项；未知键留；返程五键交 MOD-19")
	t.check(Mod84Keys.present(), "L2-08 原演练与 MOD-69 在")
	t.eq(_cfg().off_keys(), [] as Array[String], "默认全开")
	var bad := _cfg({"return.swap": 1, "return.judge": false, "zz": 1})
	t.eq([bad.why_off(Mod84Keys.SWAP), bad.on(Mod84Keys.SPLIT), bad.c19.on(Mod19Keys.JUDGE), bad.unknown], ["invalid", true, false, {"zz": 1}], "坏值只停 swap，split 照开")
	t.eq(Mod84Config.from({}, false).why_off(Mod84Keys.SPLIT), "absent", "原演练不在")
	t.eq(Mod84Config.from_dict(JSON.parse_string(JSON.stringify(_cfg({"return.split": false}).to_dict()))).off_keys(), ["return.split"] as Array[String], "读回一致")
	t.eq([Mod84Keys.card(Mod84Keys.SWAP), Mod84Keys.card(Mod84Keys.SPLIT)], ["07S1", "07S3"], "牌")


static func run_quote(t: TestCase) -> void:
	t.begin("MOD-84 · 报价：换来的是本批最高档普通工料；拆的是绿件、两件同类白、合计卖价不超原物；看报价不动演练")
	var sp := C.split_seed()
	var p := _open([K.S1, K.S3], sp, _cfg())
	var before := JSON.stringify(p.to_dict())
	var q := Mod84Exchange.quote(p, _cfg())
	t.eq(JSON.stringify(p.to_dict()), before, "报价前后一字不变")
	var top := 0
	for u in q["uids"]:
		top = maxi(top, int(p.record["trace"][str(int(u))]["rarity"]))
	var d := M.items().get_def(StringName(String(q["swap"]["id"])))
	t.eq([q["why"], R.class_of(d), d.rarity, q["swap"]["why"]], ["", R.C_CRAFT, top, ""], "换：最高档 %d 的普通工料" % top)
	t.check(not (q["split"] as Dictionary).is_empty(), "有可拆的绿件")
	for u in q["split"]:
		var o: Dictionary = q["split"][u]
		var row: Dictionary = p.record["trace"][str(int(u))]
		var cls_ok := true
		for id in o["pair"]:
			var wd := M.items().get_def(StringName(String(id)))
			cls_ok = cls_ok and R.class_of(wd) == String(row["cls"]) and wd.rarity == 0
		t.eq([int(row["rarity"]), cls_ok, int(o["sum"]) <= int(o["price"])], [1, true, true], "%d 号：绿件，两件同类白，%d ≤ %d" % [int(u), int(o["sum"]), int(o["price"])])


static func run_swap_once(t: TestCase) -> void:
	t.begin("MOD-84 · 换：原件去向、新 UID、地面一件；连点换或拆 = 已结清，不能二换")
	var s := C.split_seed()
	var p := _open([K.S1, K.S3], s, _cfg())
	var book := Mod84Exchange.new_book()
	var q := Mod84Exchange.quote(p, _cfg())
	var gave: Array = q["uids"]
	var r := Mod84Exchange.swap(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]}))
	var nu := int(r["uid"])
	t.eq([r["why"], int(r["landed"]), C.ids_on(p.ground_of(AT)), String(p.record["trace"][str(nu)]["how"])], ["", 1, [q["swap"]["id"]], "swap"], "换成一件，落地一件")
	var gone := true
	for u in gave:
		gone = gone and _where(p, int(u)) == "gone:swapped"
	t.check(gone and not gave.has(nu), "原件都换掉，新 UID 不在原集里")
	var u0 := int((q["split"] as Dictionary).keys()[0])
	var r2 := Mod84Exchange.swap(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]}))
	var r3 := Mod84Exchange.split(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"uid": u0, "pair": q["split"][u0]["pair"]}))
	var r4 := Mod84Exchange.keep(p, _cfg(), book, Mod84Exchange.ticket_of(q))
	t.eq([r2["why"], r3["why"], r4["why"], p.ground_of(AT).item_count()], [Mod84Exchange.X_SETTLED, Mod84Exchange.X_SETTLED, Mod84Exchange.X_SETTLED, 1], "连点：都是已结清，地上还是一件")


static func run_split_keep_other(t: TestCase) -> void:
	t.begin("MOD-84 · 关一项不吞另一项：关换时拆照常；关拆时换照常；报价后关项 = 本项拒、另一项与留照常")
	var s := C.split_seed()
	var off1 := _cfg({"return.swap": false})
	var p := _open([K.S1, K.S3], s, off1)
	var book := Mod84Exchange.new_book()
	var q := Mod84Exchange.quote(p, off1)
	t.eq([q["why"], q["swap"]["why"], q["split_why"]], ["", "disabled", ""], "关换：等选照停（拆还在），换不报价")
	var u0 := int((q["split"] as Dictionary).keys()[0])
	var n0 := (q["uids"] as Array).size()
	t.eq(Mod84Exchange.swap(p, off1, book, Mod84Exchange.ticket_of(q, {"id": "clay_bowls"}))["why"], "disabled", "换：拒")
	var r := Mod84Exchange.split(p, off1, book, Mod84Exchange.ticket_of(q, {"uid": u0, "pair": q["split"][u0]["pair"]}))
	t.eq([r["why"], int(r["landed"]), _where(p, u0), (r["uids"] as Array).size(), p.ground_of(AT).item_count()], ["", n0 + 1, "gone:split", 2, n0 + 1], "拆：绿件去掉、两件新白、整批一次落地")
	var off3 := _cfg({"return.split": false})
	var a := _open([K.S1, K.S3], s, off3)
	var qa := Mod84Exchange.quote(a, off3)
	t.eq([qa["why"], qa["split_why"], qa["swap"]["why"]], ["", "disabled", ""], "关拆：换照报")
	t.eq(Mod84Exchange.swap(a, off3, Mod84Exchange.new_book(), Mod84Exchange.ticket_of(qa, {"id": qa["swap"]["id"]}))["why"], "", "换照常")
	var b := _open([K.S1, K.S3], s, _cfg())
	var qb := Mod84Exchange.quote(b, _cfg())
	var both := _cfg({"return.swap": false, "return.split": false})
	var bk := Mod84Exchange.new_book()
	var ub := int((qb["split"] as Dictionary).keys()[0])
	t.eq([Mod84Exchange.swap(b, both, bk, Mod84Exchange.ticket_of(qb, {"id": qb["swap"]["id"]}))["why"],
		Mod84Exchange.split(b, both, bk, Mod84Exchange.ticket_of(qb, {"uid": ub, "pair": qb["split"][ub]["pair"]}))["why"]], ["disabled", "disabled"], "报价后两项都关：换、拆都拒")
	var k := Mod84Exchange.keep(b, both, bk, Mod84Exchange.ticket_of(qb))
	t.eq([k["why"], int(k["landed"]), C.uids_on(b.ground_of(AT))], ["", (qb["uids"] as Array).size(), qb["uids"]], "旧待选仍能原样留下，原件落地")


static func run_all_off(t: TestCase) -> void:
	t.begin("MOD-84 · 两项都关：新批不停下等选，直接落地 = 未持；持牌原位不动")
	var s := C.split_seed()
	var both := _cfg({"return.swap": false, "return.split": false})
	var p := P.open(M.LOOP, [K.S1, K.S3], {"seed": s})
	var picks0 := JSON.stringify(p.picks)
	var r := _back(p, both)
	var none := P.open(M.LOOP, [], {"seed": s})
	C.back(none)
	t.eq([bool(r["pending"]), C.ids_on(p.ground_of(AT)), r["choice"]["why"]], [false, C.ids_on(none.ground_of(AT)), P.X_NO_PENDING], "不等选，落地与未持一样")
	t.eq([JSON.stringify(p.picks) == picks0, p.holds(K.S1), p.holds(K.S3)], [true, true, true], "持牌原样")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-84 · 回执核对：版本或原 UID 集不对 = stale；目标不对 = target；最高档缺料 = no_swap；拒了都不动")
	var s := C.split_seed()
	var p := _open([K.S1, K.S3], s, _cfg())
	var book := Mod84Exchange.new_book()
	var q := Mod84Exchange.quote(p, _cfg())
	var before := JSON.stringify(p.to_dict())
	var bad_ver := Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]})
	bad_ver["ver"] = "x"
	var bad_uids := Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]})
	(bad_uids["uids"] as Array).append(999)
	var u0 := int((q["split"] as Dictionary).keys()[0])
	var wrong_pair: Array = (q["split"][u0]["pair"] as Array).duplicate()
	wrong_pair.reverse()
	var whites: Array = (q["uids"] as Array).filter(func(x: int) -> bool: return int(p.record["trace"][str(x)]["rarity"]) == 0)
	var res := [Mod84Exchange.swap(p, _cfg(), book, bad_ver)["why"], Mod84Exchange.swap(p, _cfg(), book, bad_uids)["why"],
		Mod84Exchange.swap(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"id": "no_such"}))["why"],
		Mod84Exchange.split(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"uid": u0, "pair": wrong_pair}))["why"] if wrong_pair != q["split"][u0]["pair"] else Mod84Exchange.X_TARGET]
	if not whites.is_empty():
		res.append(Mod84Exchange.split(p, _cfg(), book, Mod84Exchange.ticket_of(q, {"uid": int(whites[0]), "pair": q["split"][u0]["pair"]}))["why"])
	else:
		res.append(Mod84Exchange.X_TARGET)
	t.eq(res, [Mod84Exchange.X_STALE, Mod84Exchange.X_STALE, Mod84Exchange.X_TARGET, Mod84Exchange.X_TARGET, Mod84Exchange.X_TARGET], "版本、UID 集、换的目标、拆的两件、白件")
	t.eq(JSON.stringify(p.to_dict()), before, "拒了演练一字不变")
	var pl: Dictionary = p.pool.duplicate(true)
	(pl[R.C_CRAFT] as Array)[1] = []
	(pl[R.C_CRAFT] as Array)[0] = []
	p.pool = pl
	var q2 := Mod84Exchange.quote(p, _cfg())
	t.eq([q2["swap"]["why"], Mod84Exchange.swap(p, _cfg(), book, Mod84Exchange.ticket_of(q2, {"id": ""}))["why"]], [P.X_NO_SWAP, P.X_NO_SWAP], "最高档没有普通工料：不报换，提交也拒")


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-84 · 同名不同件：拆成两件同名白，各有新 UID，各记来路；按 UID 拆，不按名字")
	var s := C.split_seed()
	var p := _open([K.S3], s, _cfg())
	var q0 := Mod84Exchange.quote(p, _cfg())
	var u0 := int((q0["split"] as Dictionary).keys()[0])
	var cls := String(p.record["trace"][str(u0)]["cls"])
	var pl: Dictionary = p.pool.duplicate(true)
	var cheapest := ""
	for id in (pl[cls] as Array)[0]:
		if cheapest == "" or C.sell(String(id)) < C.sell(cheapest):
			cheapest = String(id)
	(pl[cls] as Array)[0] = [cheapest]
	p.pool = pl
	var q := Mod84Exchange.quote(p, _cfg())
	t.check((q["split"] as Dictionary).has(u0), "只剩一种白：仍可拆（%s × 2）" % cheapest)
	if (q["split"] as Dictionary).has(u0):
		var r := Mod84Exchange.split(p, _cfg(), Mod84Exchange.new_book(), Mod84Exchange.ticket_of(q, {"uid": u0, "pair": q["split"][u0]["pair"]}))
		var us: Array = r["uids"]
		t.eq([q["split"][u0]["pair"], us.size(), int(us[0]) != int(us[1]), int(p.record["trace"][str(int(us[1]))]["from"])], [[cheapest, cheapest], 2, true, u0], "两件同名，两个 UID，都记从 %d 拆来" % u0)


static func run_held(t: TestCase) -> void:
	t.begin("MOD-84 · 战中暂存：遭遇里命中不弹选择、不报价；遭遇结束后才等选，再按报价提交")
	var s := C.split_seed()
	var p := P.open(M.LOOP, [K.S1, K.S3], {"seed": s})
	Mod84Exchange.step(p, _cfg(), AT)
	Mod84Exchange.step(p, _cfg(), 0)
	p.set_encounter(AT)
	var r := Mod84Exchange.step(p, _cfg(), AT)
	t.eq([bool(r["held"]), String(p.batch(0)["state"]), r["choice"]["why"], Mod84Exchange.quote(p, _cfg(), 0)["why"], p.ground_of(AT).item_count()],
		[true, "held", P.X_NO_PENDING, Mod84Exchange.X_HELD, 0], "遭遇中：暂存，不报价，地上没有")
	var e := Mod84Exchange.end_encounter(p, _cfg())
	t.eq([e["choice"]["why"], String(p.batch(0)["state"])], ["", "choose"], "遭遇结束：等选")
	var q: Dictionary = e["choice"]
	var w := Mod84Exchange.swap(p, _cfg(), Mod84Exchange.new_book(), Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"]}))
	t.eq([w["why"], C.ids_on(p.ground_of(AT))], ["", [q["swap"]["id"]]], "战后照报价换")
	var both := _cfg({"return.swap": false, "return.split": false})
	var a := P.open(M.LOOP, [K.S1, K.S3], {"seed": s})
	Mod84Exchange.step(a, both, AT)
	Mod84Exchange.step(a, both, 0)
	a.set_encounter(AT)
	Mod84Exchange.step(a, both, AT)
	var ea := Mod84Exchange.end_encounter(a, both)
	t.eq([ea["choice"]["why"], String(a.batch(0)["state"]), a.ground_of(AT).item_count()], [P.X_NO_PENDING, "landed", (a.batch(0)["uids"] as Array).size()], "两项都关：遭遇结束直接落地")


static func run_retry(t: TestCase) -> void:
	t.begin("MOD-84 · 存档失败重试：回到存前重交同一回执 = 同一件、同一 UID、同样地面；同号重发 = 原回执，不重抽")
	var s := C.split_seed()
	var p := _open([K.S1, K.S3], s, _cfg())
	var book := Mod84Exchange.new_book()
	var saved := JSON.stringify(Mod84Run.save(p, _cfg(), book))
	var q := Mod84Exchange.quote(p, _cfg())
	var tk := Mod84Exchange.ticket_of(q, {"id": q["swap"]["id"], "rid": "r1"})
	var r := Mod84Exchange.swap(p, _cfg(), book, tk)
	var after := JSON.stringify(p.to_dict())
	var again := Mod84Exchange.swap(p, _cfg(), book, tk)
	t.eq([again.get("replay", false), int(again["uid"]), JSON.stringify(p.to_dict()) == after], [true, int(r["uid"]), true], "同号重发：原回执，演练不动")
	var back := Mod84Run.restore(JSON.parse_string(saved))
	var p2: P07ScavengerReturnPractice = back[0]
	var r2 := Mod84Exchange.swap(p2, back[1], back[2], tk)
	t.eq([r2["why"], int(r2["uid"]), C.ids_on(p2.ground_of(AT)), JSON.stringify(p2.to_dict())], ["", int(r["uid"]), C.ids_on(p.ground_of(AT)), after], "存失败回到存前：重交结果一字不差")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-84 · 两轮存读：等选中存读一字不差，报价一样；旧档无 mod84 = 两项都开")
	var s := C.split_seed()
	var cfg := _cfg({"return.split": false})
	var p := _open([K.S1, K.S3], s, cfg)
	var book := Mod84Exchange.new_book()
	var a := Mod84Run.round_trip(p, cfg, book)
	var b := Mod84Run.round_trip(a[0], a[1], a[2])
	t.eq([JSON.stringify(Mod84Run.save(b[0], b[1], b[2])), JSON.stringify(Mod84Exchange.quote(b[0], b[1]))], [JSON.stringify(Mod84Run.save(p, cfg, book)), JSON.stringify(Mod84Exchange.quote(p, cfg))], "两轮读回一字不差")
	var old := Mod84Run.restore(JSON.parse_string(JSON.stringify(Mod69Run.save(p, cfg.c19))))
	t.eq((old[1] as Mod84Config).off_keys(), [] as Array[String], "旧档：两项都开")
