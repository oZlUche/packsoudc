## MOD-59 求饶成交与共享次数统一记账（[Mod59Ransom] [Mod59Run]）：从共享账本 battle_over 败局进求饶，托盘与账本同一余次、
## 同一钱包副本；讨价真成交才交 A_HAGGLE + IN_DEAL 一次；普通结清走原 ransom_done，不二次结束。
## 原价 100、钱包 40、余 1、只交 A（40）：四种开关组合的实付、余次、物品；另测未成交、取消、重复实例、零次原价抵物、
## 过期报价、写失败、两轮读回、换敌。账本（MOD-31 配套）不在时每项都拒 mod59:ledger_absent、什么都不写。
extends RefCounted

const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")

const A := {"key": "A", "value": 40, "ordinary": true}
const BOTH := {"neg": true, "haggle": true}


static func _absent(t: TestCase) -> bool:
	if Mod59Keys.present():
		return false
	t.eq([Mod59Ransom.lose({}, 40)["why"], Mod59Ransom.check({})], [Mod59Keys.WHY_ABSENT, Mod59Keys.WHY_ABSENT], "账本不在：拒，什么都不写")
	return true


## 账本走到败局：每场伏击扣 1，前几场打赢，最后一场打输，余 [param left]（3 - 伏击场数，至少一场）
static func _ledger_lost(left: int, foe: String = "foe") -> Dictionary:
	var L: Variant = Mod59Keys.ledger()
	var s: Dictionary = L.fresh("run1")
	var n := maxi(1, 3 - left)
	for i in n:
		s = L.enter(s, "%s%d" % [foe, i])["state"]
		var e: Dictionary = s["enc"]
		s = L.request(s, {"req": "amb%d" % i, "enc": int(e["no"]), "ver": int(s["ver"]), "act": "ambush"})["state"]
		if i < n - 1:
			s = L.battle_over(s, true)["state"]
	return s


static func _st(left: int = 1, coins: int = 40) -> Dictionary:
	return Mod59Ransom.lose(_ledger_lost(left), coins)["state"]


static func _cfg(off: Array) -> Mod37Config:
	return Mod37Config.without(off)


static func _q(st: Dictionary, tray: Array, req: String = "r1", haggle_on: bool = true) -> Dictionary:
	return {"req": req, "enc": int((st["bind"] as Dictionary)["enc"]), "price": 100, "tray": tray, "cards": BOTH, "haggle_on": haggle_on}


static func run_ledger_names(t: TestCase) -> void:
	t.begin("MOD-59 · 账本常量与败局入口")
	if _absent(t):
		return
	var L: Variant = Mod59Keys.ledger()
	var m: Dictionary = (L as GDScript).get_script_constant_map()
	t.eq([m["ST_RANSOM"], m["ST_NONE"], m["ST_DONE"], m["A_HAGGLE"], m["IN_DEAL"], m["O_DEAL"]],
		[Mod59Keys.ST_RANSOM, Mod59Keys.ST_NONE, Mod59Keys.ST_DONE, Mod59Keys.A_HAGGLE, Mod59Keys.IN_DEAL, Mod59Keys.O_DEAL], "同名常量一致")
	var lost := _ledger_lost(1)
	var r := Mod59Ransom.lose(lost, 40)
	var st: Dictionary = r["state"]
	t.eq([r["ok"], (st["ledger"] as Dictionary)["enc"]["stage"], (st["ransom"] as Dictionary)["left"], (st["ransom"] as Dictionary)["coins"], st["bind"]["enemy"]],
		[true, "ransom", 1, 40, "foe1"], "battle_over(false) 进求饶：副本余次 = 账本 1、钱包 40、绑定 foe1")
	var fresh: Dictionary = L.fresh("run1")
	t.eq(Mod59Ransom.lose(fresh, 40)["res"]["ledger_why"], "not_battle", "没打仗：账本拒，不开求饶")
	var won: Dictionary = L.battle_over(lost.duplicate(true), true)["state"]
	t.eq(Mod59Ransom.lose(won, 40)["why"], Mod59Ransom.X_LEDGER, "打赢了：没有求饶")
	var wf := Mod59Ransom.lose(lost, 40, false)
	t.eq([wf["why"], (lost["enc"] as Dictionary)["stage"]], [Mod59Ransom.X_WRITE, "done"], "写失败：账本仍是战斗刚结束")


static func run_four(t: TestCase) -> void:
	t.begin("MOD-59 · A2 原价 100、钱包 40、余 1、只交 A（40）：四种组合")
	if _absent(t):
		return
	# 关的项, 成交, 实付, 账本与托盘余次, 讨价记账次数
	var rows := [[[], true, 0, 0, 1], [[Mod37Keys.HAGGLE], true, 40, 1, 0], [[Mod37Keys.NEG], true, 20, 0, 1],
		[[Mod37Keys.NEG, Mod37Keys.HAGGLE], false, 0, 1, 0]]
	for row in rows:
		var st := _st()
		var cfg := _cfg(row[0])
		var lk := Mod59Ransom.look(st, cfg, _q(st, [A]))
		var out := Mod59Ransom.deal(st, cfg, _q(st, [A]), lk)
		var f := Mod59Ransom.facts(out["state"])
		var res: Dictionary = out["res"]
		t.eq([out["ok"], int(res.get("paid", 0)), f["ledger_left"], f["ransom_left"], f["haggles"]], [row[1], row[2], row[3], row[3], row[4]],
			"关 %s：成 %s 付 %d、账本与托盘同余 %d、讨价记账 %d 次" % [str(row[0]), str(row[1]), row[2], row[3], row[4]])
		if row[1]:
			t.eq([res["given"], f["stage"], f["ransom_done"], f["coins"]], [["A"], "none", 1, 40 - int(row[2])], "A 交出，原 ransom_done 一次，遭遇结束")
		else:
			t.eq([out["why"], f["stage"], f["ransom_done"], f["coins"], f["haggles"]], ["short", "ransom", 0, 40, 0], "钱不够：A 留着、账本仍在求饶、什么都不交")
	var sp := _st()
	var plain := Mod59Ransom.deal(sp, _cfg([]), _q(sp, [A], "p1", false))
	t.eq([plain["res"]["paid"], Mod59Ransom.facts(plain["state"])["ledger_left"], Mod59Ransom.facts(plain["state"])["haggles"]], [40, 1, 0], "全开但没开讨价：付 40、不扣、不交请求")


static func run_same_as_37(t: TestCase) -> void:
	t.begin("MOD-59 · 托盘部分与 MOD-37 单独算一致")
	if _absent(t):
		return
	for off in [[], [Mod37Keys.NEG], [Mod37Keys.HAGGLE]]:
		var st := _st()
		var mine := Mod59Ransom.deal(st, _cfg(off), _q(st, [A]))
		var alone := Mod37Tray.deal(R.fresh(1, 40), _cfg(off), _q(st, [A]))
		t.eq(JSON.stringify((mine["state"] as Dictionary)["ransom"]), JSON.stringify(alone["state"]), "关 %s：托盘副本同 MOD-37" % str(off))


static func run_no_deal(t: TestCase) -> void:
	t.begin("MOD-59 · 未成交、取消、重复实例：账本不交请求")
	if _absent(t):
		return
	var st := _st()
	var before := JSON.stringify(st)
	var c := Mod59Ransom.cancel(st)
	t.eq([c["ok"], c["res"]["cancelled"], JSON.stringify(c["state"]) == before], [true, true, true], "取消：什么都不变，仍在求饶")
	var dup := Mod59Ransom.deal(st, _cfg([]), _q(st, [A, A]))
	t.eq([dup["why"], JSON.stringify(dup["state"]) == before], ["dup", true], "同一件 A 放两次：拒 dup，账本不动")
	var short := Mod59Ransom.deal(_st(1, 10), _cfg([Mod37Keys.HAGGLE]), _q(st, [A]))
	t.eq([short["why"], Mod59Ransom.facts(short["state"])["stage"]], ["short", "ransom"], "钱包 10 仅谈判：差钱拒，账本仍在求饶")
	var L: Variant = Mod59Keys.ledger()
	var led: Dictionary = st["ledger"]
	var nd: Dictionary = L.request(led, {"req": "x", "enc": int(st["bind"]["enc"]), "ver": int(led["ver"]), "act": "haggle", "input": "no_deal"})
	t.eq([nd["why"], (nd["state"] as Dictionary)["left"]], ["no_deal", 1], "对照：账本自己收到 no_deal 也不扣")
	var ok := Mod59Ransom.deal(c["state"], _cfg([]), _q(st, [A]))
	t.eq([ok["ok"], ok["res"]["paid"]], [true, 0], "取消后照常成交")


static func run_zero_left(t: TestCase) -> void:
	t.begin("MOD-59 · 零次仍可原价抵物")
	if _absent(t):
		return
	var st := _st(0)
	var lk := Mod59Ransom.look(st, _cfg([]), _q(st, [A]))
	t.eq([lk["haggle_why"], lk["coins"], lk["ledger_left"]], ["no_left", 40, 0], "余 0：讨价不能开，谈判后要付 40")
	var out := Mod59Ransom.deal(st, _cfg([]), _q(st, [A]), lk)
	var f := Mod59Ransom.facts(out["state"])
	t.eq([out["ok"], out["res"]["paid"], f["ledger_left"], f["haggles"], f["ransom_done"], out["res"]["given"]], [true, 40, 0, 0, 1, ["A"]], "付 40、A 交出、不扣、结一次")
	var st2 := _st(0)
	var plain := Mod59Ransom.deal(st2, _cfg([Mod37Keys.NEG]), {"req": "z", "enc": int(st2["bind"]["enc"]), "price": 100, "tray": [A], "cards": BOTH, "haggle_on": true})
	t.eq([plain["why"], Mod59Ransom.facts(plain["state"])["stage"]], ["short", "ransom"], "余 0 且谈判关：原价抵 A 后差 60，拒，仍在求饶")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-59 · 过期报价、镜像对不上")
	if _absent(t):
		return
	var st := _st()
	var lk := Mod59Ransom.look(st, _cfg([]), _q(st, [A]))
	var off := Mod59Ransom.deal(st, _cfg([Mod37Keys.HAGGLE]), _q(st, [A]), lk)
	t.eq([off["why"], off["fresh"]["coins"], Mod59Ransom.facts(off["state"])["ledger_left"]], [Mod59Ransom.X_STALE, 40, 1], "预览后关讨价：拒，附新预览付 40，不按更高实付成交")
	var L: Variant = Mod59Keys.ledger()
	var rested := st.duplicate(true)
	rested["ledger"] = L.rest(st["ledger"], "rest1")["state"]
	t.eq([Mod59Ransom.look(rested, _cfg([]), _q(st, [A]))["why"], Mod59Ransom.deal(rested, _cfg([]), _q(st, [A]))["why"]],
		[Mod59Ransom.X_MIRROR, Mod59Ransom.X_MIRROR], "账本被另一笔改了余次（休息 +1）：预览与确认都拒 mirror")
	var bumped := st.duplicate(true)
	(bumped["ledger"] as Dictionary)["ver"] = int(st["ledger"]["ver"]) + 1
	t.eq(Mod59Ransom.deal(bumped, _cfg([]), _q(st, [A]), lk)["why"], Mod59Ransom.X_STALE, "账本版本变了：旧预览拒")
	var q := _q(st, [A])
	q["enc"] = 99
	t.eq(Mod59Ransom.deal(st, _cfg([]), q)["why"], Mod59Ransom.X_STALE, "请求属于别的遭遇：拒")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-59 · 写失败：旧状态原样，同号重发")
	if _absent(t):
		return
	var st := _st()
	var before := JSON.stringify(st)
	var wf := Mod59Ransom.deal(st, _cfg([]), _q(st, [A]), {}, false)
	t.eq([wf["why"], JSON.stringify(wf["state"]) == before], [Mod59Ransom.X_WRITE, true], "写失败：账本、托盘、钱包都不动")
	var again := Mod59Ransom.deal(st, _cfg([]), _q(st, [A]))
	var f := Mod59Ransom.facts(again["state"])
	t.eq([again["ok"], again["res"]["paid"], f["ledger_left"], f["haggles"], f["ransom_done"]], [true, 0, 0, 1, 1], "同号重发：成交一次，讨价记一次")


static func run_once(t: TestCase) -> void:
	t.begin("MOD-59 · 重发只回首次、已结束不二次结束")
	if _absent(t):
		return
	var st := _st()
	var out := Mod59Ransom.deal(st, _cfg([]), _q(st, [A]))
	var s2: Dictionary = out["state"]
	var rep := Mod59Ransom.deal(s2, _cfg([Mod37Keys.NEG]), _q(st, [A]))
	t.eq([rep["ok"], rep["res"]["replay"], rep["res"]["paid"], JSON.stringify(rep["state"]) == JSON.stringify(s2)], [true, true, 0, true], "同号重发（开关再变）：只回原结果")
	var other := Mod59Ransom.deal(s2, _cfg([]), _q(st, [A], "r2"))
	t.eq([other["why"], Mod59Ransom.facts(other["state"])["ransom_done"]], [Mod59Ransom.X_ENDED, 1], "别的号再结：拒 ended，ransom_done 仍一次")
	t.eq(Mod59Ransom.cancel(s2)["why"], Mod59Ransom.X_ENDED, "结束后不能再取消")


static func run_round_trip(t: TestCase) -> void:
	t.begin("MOD-59 · 两轮读回")
	if _absent(t):
		return
	var st := _st()
	var cfg := _cfg([Mod37Keys.NEG])
	var back: Array = Mod59Run.round_trip(st, cfg)
	back = Mod59Run.round_trip(back[0], back[1])
	t.eq([JSON.stringify(back[0]) == JSON.stringify(st), (back[1] as Mod37Config).off_keys()], [true, ["ransom.neg"] as Array[String]], "成交前两轮：状态与开关不变")
	var direct := Mod59Ransom.deal(st, cfg, _q(st, [A]))
	var loaded := Mod59Ransom.deal(back[0], back[1], _q(st, [A]))
	t.eq(JSON.stringify(loaded["res"]), JSON.stringify(direct["res"]), "读回后成交 = 直接成交（付 20、余 0）")
	var after: Array = Mod59Run.round_trip(loaded["state"], back[1])
	after = Mod59Run.round_trip(after[0], after[1])
	var rep := Mod59Ransom.deal(after[0], after[1], _q(st, [A]))
	t.eq([rep["res"]["replay"], rep["res"]["paid"], Mod59Ransom.deal(after[0], after[1], _q(st, [A], "r9"))["why"]], [true, 20, Mod59Ransom.X_ENDED], "成交后两轮：同号只回原结果，别的号拒 ended")
	t.eq(Mod59Run.restore({})[1].off_keys(), [] as Array[String], "旧档没有 mod37 开关 = 全开")


static func run_new_enemy(t: TestCase) -> void:
	t.begin("MOD-59 · 换敌")
	if _absent(t):
		return
	var L: Variant = Mod59Keys.ledger()
	var st := _st(2)
	var first := Mod59Ransom.deal(st, _cfg([]), _q(st, [A]))
	var led: Dictionary = (first["state"] as Dictionary)["ledger"]
	t.eq(int(led["left"]), 1, "第一个敌人：讨价成交，余 2 → 1")
	led = L.enter(led, "boss")["state"]
	led = L.request(led, {"req": "f2", "enc": int(led["enc"]["no"]), "ver": int(led["ver"]), "act": "fight"})["state"]
	var st2: Dictionary = Mod59Ransom.lose(led, 40)["state"]
	t.eq([st2["bind"]["enemy"], (st2["ransom"] as Dictionary)["left"], (st2["ransom"] as Dictionary)["deals"]], ["boss", 1, {}], "换敌败局：新副本余次跟账本 1，旧成交不带过来")
	t.eq(Mod59Ransom.deal(st2, _cfg([]), _q(st, [A]))["why"], Mod59Ransom.X_STALE, "旧遭遇的请求发到新敌人：拒")
	var mixed := st2.duplicate(true)
	mixed["bind"] = (st["bind"] as Dictionary).duplicate()
	t.eq(Mod59Ransom.check(mixed), Mod59Ransom.X_ENEMY, "副本绑定的是旧敌人、账本是新敌人：拒 enemy_changed")
	var out := Mod59Ransom.deal(st2, _cfg([]), _q(st2, [A], "r1"))
	t.eq([out["ok"], out["res"]["paid"], Mod59Ransom.facts(out["state"])["ledger_left"], Mod59Ransom.facts(out["state"])["haggles"]], [true, 0, 0, 2], "新敌人同号 r1 是新请求：讨价再记一次，余 0")
