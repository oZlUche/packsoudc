## MOD-58 游走补层与假退必闪共用事件（[Mod58Config] [Mod58Fight] [Mod58Run]）：一份闪避状态，MOD-34 定方案，MOD-54 开战与送事件。
## 本支不含账本、MOD-31、MOD-34：只核不在时只拒不写；配套副本（#1859 MOD-31 与账本、#1885 MOD-34 与 T22 演练）在时跑全部：
## 三份游走 0 / 5 / 10 补到 4 层；T22 持续伤、三段同击、不可闪、单击插在 10 与 39 之间，假退只抵两次可闪攻击、不取样不扣层；
## 普通可闪击阈值两侧；39 / 40 冷却分界；8 层截断；关假退对照原概率；三键各自停用；开战即锁；中途存读、重发、同号开场不多计。
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const RAT := "dodge.rat"
const FEINT := "action.feint"
const LEAN := "dodge.lean"
const BASE := {"stamina": 4, "stamina_max": 10, "light": 0}
const T22_T := {"A": 12, "B": 15, "C": 20, "D": 25}
const T22 := [["A", "dot", 1, 2, -1], ["B", "hit", 3, 9, 99], ["C", "undodgeable", 1, 4, -1], ["D", "hit", 1, 6, 99]]


static func _me(id: String, t: int, hit: bool = true, segments: int = 1) -> Dictionary:
	return {"side": "me", "id": "M-" + id, "t": t, "kind": D.M_OWN, "hit": hit, "segments": segments, "paid": true}


static func _t22() -> Array:
	var out: Array = []
	for r in T22:
		var e := {"side": "foe", "id": "T22-" + String(r[0]), "t": int(T22_T[String(r[0])]), "kind": String(r[1]), "segments": int(r[2]),
			"loss": int(r[3])}
		if int(r[4]) >= 0:
			e["roll"] = int(r[4])
		out.append(e)
	return out


static func _plain(roll: int) -> Dictionary:
	return {"side": "foe", "id": "P30", "t": 30, "kind": D.F_HIT, "segments": 1, "loss": 6, "roll": roll}


## 0 / 5 / 10 三次实付攻击（5 落空）+ T22 四事件 + 30 普通可闪击 + 第二波（now = 39 起，wait = 40 起）
static func _events(roll: int, route: String) -> Array:
	var ev: Array = [_me("w0", 0), _me("w5", 5, false), _me("w10", 10, true, 3)]
	ev.append_array(_t22())
	ev.append(_plain(roll))
	var first := 39 if route == "now" else 40
	ev.append_array([_me("w%d" % first, first), _me("w45", 45), _me("w50", 50)])
	return ev


static func _held(n_scurry: int, n_lean: int = 1) -> Dictionary:
	var on := Mod58Config.from({})
	var s: Dictionary = Mod58Fight.open("slot1", "trip1", on)["state"]
	var i := 0
	for card in ["scurry", "momentum"]:
		for k in (n_scurry if card == "scurry" else n_lean):
			s = Mod58Fight.offer(s, on, "up%d" % i)["state"]
			s = Mod58Fight.pick(s, on, "up%d" % i, card, "pk%d" % i)["state"]
			i += 1
	return s


static func _begin(s: Dictionary, cfg: Mod58Config, choice: String, base: Dictionary = BASE, id: String = "F1") -> Dictionary:
	return Mod58Fight.begin(s, cfg, id, Mod58Fight.ticket(s, cfg, true, choice), true, base)


static func _play(s: Dictionary, evs: Array, id: String = "F1") -> Dictionary:
	var st := s
	for ev in evs:
		st = Mod58Fight.send(st, id, ev)["state"]
	return st


static func _row(s: Dictionary, id: String, ev_id: String) -> Dictionary:
	for r in s["rows"][id]:
		if String(r["id"]) == ev_id:
			return r
	return {}


static func _absent(t: TestCase) -> bool:
	if Mod58Keys.has34() and Mod58Keys.has54():
		return false
	t.eq(Mod58Fight.send({"s54": {"fights": {}}, "rows": {}}, "F1", {})["ok"], false, "配套不在：送事件拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-58 · 账本 / MOD-31 / MOD-34 不在：只拒不写")
	if Mod58Keys.has34() and Mod58Keys.has54():
		t.eq([Mod58Config.from({}).res34.is_empty(), Mod58Config.from({}).c54.c31 != null], [false, true], "配套副本在：读到 MOD-34、MOD-31 配置")
		return
	var cfg := Mod58Config.from({})
	var o := Mod58Fight.open("slot1", "trip1", cfg)
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["why"]], [false, Mod54Keys.WHY_ABSENT], "开局拒")
	var b := Mod58Fight.begin(s, cfg, "F1", {"choice": "plain"}, true, BASE)
	t.eq([b["ok"], b["state"] == s, (s["s54"]["fights"] as Dictionary).size()], [false, true, 0], "开战拒，不写")
	var bf := Mod58Fight.begin(s, cfg, "F1", {"choice": "feint"}, true, BASE)
	t.eq([bf["ok"], bf["why"] if not Mod58Keys.has34() else Mod58Keys.WHY_NO34], [false, Mod58Keys.WHY_NO34], "MOD-34 不在：假退明确拒，不吞成普通")
	t.eq([Mod58Fight.options(s, cfg, true), cfg.feint_on(), cfg.lean_on()], [["plain"], false, true], "只有普通开战；借势不停")


static func run_feint(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-58 · A2 三份游走 1 → 4 层；T22 插在 10 与 39 之间，假退只抵两次可闪攻击，不取样、不扣层")
	var cfg := Mod58Config.from({})
	var s := _held(3)
	var b := _begin(s, cfg, Mod58Fight.FEINT)
	t.eq([b["ok"], b["res"]["held"], b["res"]["sure"], b["res"]["layers"], b["res"]["plan"].has("rat")], [true, 3, 2, 1, false],
		"开战：游走 3 份由 54 从账本读，必闪 2，固有 1 层，方案不带 rat")
	var st := _play(b["state"], _events(20, "wait"))
	var rows: Array = []
	for id in ["M-w0", "M-w5", "M-w10", "T22-A", "T22-B", "T22-C", "T22-D"]:
		var r := _row(st, "F1", id)
		rows.append([id, r["src"], r["draws"], r["trigger"], r["cool"], r["sure"], r["loss"], r["regain"], r["layers"]])
	t.eq(rows, [["M-w0", "", 0, 0, -1, 2, 0, 0, 1], ["M-w5", "", 0, 0, -1, 2, 0, 0, 1], ["M-w10", "", 0, 1, 40, 2, 0, 0, 4],
		["T22-A", D.SRC_SKIP, 0, 0, 40, 2, 2, 0, 4], ["T22-B", D.SRC_SURE, 0, 0, 40, 1, 0, 3, 4],
		["T22-C", D.SRC_SKIP, 0, 0, 40, 1, 4, 0, 4], ["T22-D", D.SRC_SURE, 0, 0, 40, 0, 0, 3, 4]],
		"事件号、来源、取样、触发号、冷却、必闪余量、实损、实回、层数：三段同击一次、不可闪与持续伤不耗必闪")
	var c := Mod58Fight.contrast(st, "F1", _t22())
	t.check(bool(c["same"]), "MOD-34 单跑 T22 对照：来源、取样、实损、实回、必闪逐行一致")


static func run_threshold(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-58 · 必闪用完后普通可闪击阈值两侧；39 / 40 冷却分界；8 层截断")
	var cfg := Mod58Config.from({})
	var rows: Array = []
	for roll in [19, 20]:
		for route in ["now", "wait"]:
			var b := _begin(_held(3), cfg, Mod58Fight.FEINT)
			var st := _play(b["state"], _events(roll, route))
			var p := _row(st, "F1", "P30")
			var f := Mod58Fight.facts(st, "F1")
			rows.append([roll, route, p["pct"], p["src"], p["draws"], p["loss"], p["layers"], f["fired"], f["layers"], f["draws"], f["sure"]])
	t.eq(rows, [[19, "now", 20, D.SRC_CHANCE, 1, 0, 2, 1, 2, 1, 0], [19, "wait", 20, D.SRC_CHANCE, 1, 0, 2, 2, 5, 1, 0],
		[20, "now", 20, D.SRC_ROLL_MISS, 1, 6, 4, 1, 4, 1, 0], [20, "wait", 20, D.SRC_ROLL_MISS, 1, 6, 4, 2, 7, 1, 0]],
		"20%：掷 19 闪过层减半、掷 20 受 6；39 在冷却内不计（只 1 次补层），40 起再满三次补第 2 次")
	var big := _begin(_held(3), cfg, Mod58Fight.FEINT, {"stamina": 4, "stamina_max": 10, "light": 2})
	var sb := _play(big["state"], _events(99, "wait"))
	var w50 := _row(sb, "F1", "M-w50")
	t.eq([big["res"]["layers"], _row(sb, "F1", "M-w10")["layers"], w50["trigger"], w50["layers"]], [3, 6, 2, 8], "轻步 2（30% 掷 99 不闪）：3 → 6 → 补 3 截到 8 层")


static func run_off(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-58 · 关假退对照原概率；停游走不删牌与固有层；停借势不取消必闪；旧假退选择不吞成普通")
	var s := _held(3)
	var on := Mod58Config.from({})
	var no_feint := Mod58Config.without([FEINT])
	t.eq(Mod58Fight.options(s, no_feint, true), ["plain"], "关假退：只有普通开战")
	var old := Mod58Fight.ticket(s, on, true, Mod58Fight.FEINT)
	var bo := Mod58Fight.begin(s, no_feint, "F1", old, true, BASE)
	t.eq([bo["ok"], bo["why"], bo["state"] == s], [false, "mod34:feint_off", true], "开着选的假退、关后开战：拒，不改成普通")
	var bp := _begin(s, no_feint, Mod58Fight.PLAIN)
	var sp := _play(bp["state"], _events(20, "wait"))
	var b := _row(sp, "F1", "T22-B")
	var d := _row(sp, "F1", "T22-D")
	t.eq([b["src"], b["pct"], b["draws"], b["loss"], d["src"], d["loss"], Mod58Fight.facts(sp, "F1")["sure"]],
		[D.SRC_ROLL_MISS, 20, 1, 9, D.SRC_ROLL_MISS, 6, 0], "关假退：B / D 按 20% 取样，掷 99 受 9 与 6")
	t.check(bool(Mod58Fight.contrast(sp, "F1", _t22())["same"]), "与 MOD-34 单跑普通方案逐行一致（来源、取样、实损）")
	var no_rat := Mod58Config.without([RAT])
	var sr := _play(_begin(s, no_rat, Mod58Fight.FEINT)["state"], _events(20, "wait"))
	var fr := Mod58Fight.facts(sr, "F1")
	t.eq([fr["held"], fr["rat_on"], fr["fired"], _row(sr, "F1", "M-w10")["layers"], Mod58Fight.lean_held(sr), fr["sure"]], [3, false, 0, 1, 1, 0],
		"停游走：3 份照持、不补层，固有 1 层，借势与必闪照旧")
	var no_lean := Mod58Config.without([LEAN])
	var sl := _play(_begin(s, no_lean, Mod58Fight.FEINT)["state"], _events(20, "wait"))
	t.eq([_row(sl, "F1", "T22-B")["src"], _row(sl, "F1", "T22-D")["src"], Mod58Fight.facts(sl, "F1")["regain"], Mod58Fight.facts(sl, "F1")["fired"]],
		[D.SRC_SURE, D.SRC_SURE, 0, 2], "停借势：必闪照旧、实回 0，游走照补")


static func run_lock(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-58 · 开战即锁：升级、选牌、跳过、方案均拒；同号开战回原开局，不回满必闪")
	var cfg := Mod58Config.from({})
	var b := _begin(_held(3), cfg, Mod58Fight.FEINT)
	var st := _play(b["state"], _events(20, "wait").slice(0, 5))
	var o := Mod58Fight.offer(st, cfg, "upX")
	var p := Mod58Fight.pick(st, cfg, "up0", "scurry", "pkX")
	var k := Mod58Fight.skip(st, cfg, "upX")
	t.eq([o["why"], p["why"], k["why"], o["state"] == st, Mod58Fight.options(st, cfg, true), Mod58Fight.ticket(st, cfg, true, "feint")["why"]],
		[Mod58Fight.X_BATTLE, Mod58Fight.X_BATTLE, Mod58Fight.X_BATTLE, true, [], Mod58Fight.X_BATTLE], "战中：不弹方案或升级")
	var again := _begin(st, cfg, Mod58Fight.FEINT)
	t.eq([again["ok"], again["res"]["replay"], again["state"] == st, Mod58Fight.facts(st, "F1")["sure"]], [true, true, true, 1],
		"同号再开：原开局，必闪仍是 1")
	var other := _begin(st, cfg, Mod58Fight.PLAIN, BASE, "F2")
	t.eq([other["ok"], other["why"]], [false, Mod58Fight.X_BATTLE], "战中另开一场：拒")
	t.eq(Mod58Fight.end(st, "F2")["why"], Mod58Fight.X_NOT_OPEN, "结束别的场：拒")
	var back: Dictionary = Mod58Fight.end(st, "F1")["state"]
	t.eq(Mod58Fight.offer(back, cfg, "upX")["ok"], true, "回到背包：升级照开")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-58 · 中途两次存读、重复事件与同号开场：不多计、不回满必闪，结果同一口气打完")
	var cfg := Mod58Config.from({RAT: true, LEAN: "yes"})
	var evs := _events(19, "wait")
	var b := _begin(_held(3), cfg, Mod58Fight.FEINT)
	var whole := _play(b["state"], evs)
	var half := _play(b["state"], evs.slice(0, 5))
	var got := Mod58Run.round_trip(half, cfg)
	got = Mod58Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod58Config = got[1]
	t.eq([back["battle"], Mod58Fight.facts(back, "F1")["sure"], c2.lean_on(), Mod58Fight.facts(back, "F1") == Mod58Fight.facts(half, "F1")],
		["F1", 1, false, true], "读回：锁在、必闪余 1、借势坏值按关、事实一致")
	var re := Mod58Fight.send(back, "F1", evs[4])
	t.eq([re["res"]["replay"], re["res"]["draws"], Mod58Fight.facts(re["state"], "F1")["sure"]], [true, 0, 1], "重发 B：原回执，不再耗必闪")
	var st: Dictionary = _begin(re["state"], c2, Mod58Fight.FEINT)["state"]
	for i in range(3, evs.size()):
		st = Mod58Fight.send(st, "F1", evs[i])["state"]
	var a := Mod58Fight.facts(st, "F1")
	var w := Mod58Fight.facts(whole, "F1")
	t.eq([a["layers"], a["fired"], a["sure"], a["draws"], a["loss"], a["regain"], a["count"]],
		[w["layers"], w["fired"], w["sure"], w["draws"], w["loss"], w["regain"], w["count"]], "存读 + 同号开场 + 重送 w10 起：与一口气打完相同")
	var old := Mod58Run.save(half, Mod58Config.from({}))
	old.erase(Mod58Run.KEY)
	t.eq((Mod58Run.restore(old)[1] as Mod58Config).off_keys(), [] as Array[String], "旧档：键按默认")
