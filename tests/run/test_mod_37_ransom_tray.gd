## MOD-37 谈判加抵 / 讨个价支出两个开关（[Mod37Config] [Mod37Tray] [Mod37Run]），全部在 L2-16 原 plan / deal 上跑：
## 默认全开与原服务逐字一致；原价 100、钱包 40、机会 1，只交 A（40）：全开付 0 余 0、仅谈判付 40 余 1、仅讨价付 20 余 0、
## 全关钱不够 A、B 都在；只交 B（70）开谈判多抵不找零、不扣机会；同价先入、重复实例、钱包 39、原价 2、零机会、撤回；
## 预览后关项拒并刷新、不按更高实付成交；已成交重发只回原结果；两次读回。
extends RefCounted

const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const A := {"key": "A", "value": 40, "ordinary": true}
const B := {"key": "B", "value": 70, "ordinary": true}
const BOTH := {"neg": true, "haggle": true}


static func _cfg(off: Array) -> Mod37Config:
	return Mod37Config.without(off)


static func _q(tray: Array, req: String = "r1", price: int = 100, haggle_on: bool = true) -> Dictionary:
	return {"req": req, "price": price, "tray": tray, "cards": BOTH, "haggle_on": haggle_on}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-37 · 配置：未设置开；false 关；非布尔只停本项；原服务不在 = absent")
	t.check(Mod37Keys.present(), "L2-16：求饶账在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod37Config.from({"ransom.neg": 1, "zz": true})
	t.eq([c.reasons[Mod37Keys.NEG], c.on(Mod37Keys.HAGGLE), c.unknown.has("zz")], ["invalid", true, true], "坏值只停本项，未知键留着不启用")
	t.eq(Mod37Config.from({}, false).reasons[Mod37Keys.HAGGLE], "absent", "原服务不在")
	t.eq(Mod37Config.from_dict(Mod37Config.from({"ransom.haggle": false}).to_dict()).off_keys(), ["ransom.haggle"] as Array[String], "读回一致")


static func run_all_on_same(t: TestCase) -> void:
	t.begin("MOD-37 · 全开 = 原 plan / deal")
	for tray in [[A], [B], [A, B], []]:
		var s := R.fresh(1, 40)
		var mine := Mod37Tray.deal(s, _cfg([]), _q(tray))
		var orig := R.deal(s, _q(tray))
		t.eq(JSON.stringify([mine["ok"], mine["why"], mine["state"], mine["res"]]), JSON.stringify([orig["ok"], orig["why"], orig["state"], orig["res"]]), "托盘 %s：同原" % JSON.stringify(tray.map(func(r: Dictionary) -> String: return String(r["key"]))))


static func run_four(t: TestCase) -> void:
	t.begin("MOD-37 · A2 原价 100、钱包 40、机会 1，只交 A（40）")
	var rows := [[[], true, 0, 0, 60], [[Mod37Keys.HAGGLE], true, 40, 1, 20], [[Mod37Keys.NEG], true, 20, 0, 40],
		[[Mod37Keys.NEG, Mod37Keys.HAGGLE], false, 0, 1, 0]]
	for row in rows:
		var s := R.fresh(1, 40)
		var out := Mod37Tray.deal(s, _cfg(row[0]), _q([A]))
		var rc := Mod37Tray.receipt(s, out, _q([A]), ["A", "B"])
		t.eq([rc["ok"], rc["paid"], rc["left"], rc["saved"]], [row[1], row[2], row[3], row[4]], "关 %s：成 %s 付 %d 余 %d 省 %d（相对两牌都不算的 60）" % [str(row[0]), str(row[1]), row[2], row[3], row[4]])
		if not row[1]:
			t.eq([rc["why"], rc["fates"], (out["state"] as Dictionary)["coins"]], ["short", {"A": "kept", "B": "kept"}, 40], "全关：还差钱，A、B 都在，钱包不动")
		else:
			t.eq([rc["fates"], rc["req"], rc["quote_full"]], [{"A": "given", "B": "kept"}, "r1", 0], "A 交出、B 留着，成交号 r1，全开报价 0")
	var lk := Mod37Tray.look(R.fresh(1, 40), _cfg([Mod37Keys.HAGGLE]), _q([A]))
	t.eq([lk["haggle_why"], lk["off"]], ["off", {"haggle": "disabled"}], "讨价关着：原因 off，与没牌分开")


static func run_overpay(t: TestCase) -> void:
	t.begin("MOD-37 · 只交 B（70）开谈判：多抵不找零、不扣机会")
	for off in [[], [Mod37Keys.HAGGLE]]:
		var s := R.fresh(1, 40)
		var out := Mod37Tray.deal(s, _cfg(off), _q([B]))
		var rc := Mod37Tray.receipt(s, out, _q([B]), ["A", "B"])
		t.eq([rc["ok"], rc["paid"], rc["left"], rc["waste"], out["res"]["neg_extra"]], [true, 0, 1, 5, 35], "关 %s：付 0、余 1、多 5 不找零" % str(off))
	var s2 := R.fresh(1, 40)
	var rc2 := Mod37Tray.receipt(s2, Mod37Tray.deal(s2, _cfg([Mod37Keys.NEG]), _q([B])), _q([B]), ["B"])
	t.eq([rc2["paid"], rc2["left"]], [0, 0], "谈判关：70 + 讨价 40 抵足，扣 1 次")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-37 · 同价先入、重复实例、钱包 39、原价 2、零机会、撤回")
	var a2 := {"key": "A2", "value": 40, "ordinary": true}
	var lk := Mod37Tray.look(R.fresh(1, 40), _cfg([]), _q([A, a2]))
	t.eq([lk["top_key"], lk["neg_extra"]], ["A", 20], "同价取先放的 A")
	var s := R.fresh(1, 40)
	var d := Mod37Tray.deal(s, _cfg([]), _q([A, A]))
	t.eq([d["ok"], d["why"], JSON.stringify(d["state"]) == JSON.stringify(s)], [false, "dup", true], "同一实例两次：原服务前拒，账不动")
	t.eq(Mod37Tray.look(s, _cfg([]), _q([A, A]))["why"], "dup", "预览也给 dup")
	var s39 := R.fresh(1, 39)
	t.eq(Mod37Tray.deal(s39, _cfg([Mod37Keys.HAGGLE]), _q([A]))["why"], "short", "钱包 39、仅谈判要 40：还差 1")
	t.eq(Mod37Tray.deal(s39, _cfg([]), _q([A]))["state"]["coins"], 39, "钱包 39 全开：付 0")
	var p2 := Mod37Tray.look(R.fresh(1, 40), _cfg([]), _q([], "r1", 2))
	t.eq([p2["haggle_why"], p2["use"], p2["coins"]], ["no_saving", 0, 2], "原价 2：讨价省不了，不扣")
	var z := R.fresh(0, 40)
	var oz := Mod37Tray.deal(z, _cfg([]), _q([A]))
	t.eq([oz["ok"], oz["res"]["haggle_why"], oz["state"]["coins"], oz["state"]["left"]], [true, "no_left", 0, 0], "零机会：照常求饶（谈判照抵），付 40")
	var w := R.fresh(1, 40)
	Mod37Tray.look(w, _cfg([]), _q([A]))
	t.eq([w["left"], w["coins"], (w["deals"] as Dictionary).size()], [1, 40, 0], "预览后撤回：什么都不扣")


static func run_stale_replay(t: TestCase) -> void:
	t.begin("MOD-37 · 预览后关项：拒并刷新；不按更高实付成交；已成交重发只回原结果")
	var s := R.fresh(1, 40)
	var lk := Mod37Tray.look(s, _cfg([]), _q([A]))
	t.eq(lk["coins"], 0, "全开预览付 0")
	var st := Mod37Tray.deal(s, _cfg([Mod37Keys.HAGGLE]), _q([A]), lk)
	t.eq([st["ok"], st["why"], st["fresh"]["coins"], st["fresh"]["off"], JSON.stringify(st["state"]) == JSON.stringify(s)], [false, "stale", 40, {"haggle": "disabled"}, true], "关讨价：拒，新预览付 40，账不动")
	var ok := Mod37Tray.deal(s, _cfg([Mod37Keys.HAGGLE]), _q([A]), st["fresh"])
	t.eq([ok["ok"], ok["state"]["coins"], ok["state"]["left"]], [true, 0, 1], "按新预览确认：付 40 余 1")
	var again := Mod37Tray.deal(ok["state"], _cfg([]), _q([A]), lk)
	t.eq([again["ok"], again["res"]["replay"], again["res"]["coins"], again["state"]["coins"]], [true, true, 40, 0], "同号重发（开关又变）：只回原结果")
	t.eq(Mod37Tray.deal(ok["state"], _cfg([]), _q([A], "r2"))["why"], "done", "这一张天平已成交：别的号拒")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-37 · 两次读回：账状态、开关（含坏值）、成交重发")
	var cfg := Mod37Config.from({"ransom.neg": false, "ransom.haggle": "x"})
	var s := R.fresh(1, 40)
	var out := Mod37Tray.deal(s, cfg, _q([A]))
	t.eq([out["why"], out["state"]["coins"]], ["short", 40], "两项都停：还差钱")
	var got := Mod37Run.round_trip(out["state"], cfg)
	got = Mod37Run.round_trip(got[0], got[1])
	t.eq([JSON.stringify(got[0]) == JSON.stringify(out["state"]), (got[1] as Mod37Config).off_keys(), (got[1] as Mod37Config).reasons[Mod37Keys.HAGGLE]], [true, cfg.off_keys(), "invalid"], "状态与开关读回")
	var done := Mod37Tray.deal(s, _cfg([]), _q([A]))
	got = Mod37Run.round_trip(done["state"], _cfg([]))
	got = Mod37Run.round_trip(got[0], got[1])
	var re := Mod37Tray.deal(got[0], got[1], _q([A]))
	t.eq([re["res"]["replay"], re["res"]["coins"], re["state"]["coins"], re["state"]["left"]], [true, 0, 40, 0], "读回后同号：原结果，不再扣")
	t.eq((Mod37Run.restore({"ransom": s})[1] as Mod37Config).off_keys(), [] as Array[String], "旧档：全开")
