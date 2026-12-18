## MOD-61 开战与背包升级共用行动账本（[Mod61Battle] [Mod61Run]）：一份真实账本（MOD-53 状态里的 P07ActionLedger）同时管
## 开战扣次与背包升级，演练余量只作镜像。敌血 200：持一份乘机，普通偷袭敌余 140、敌先、首击 +4；抢先敌余 160、己先、
## 首击 +8；两路余 3 → 2；迎战不扣；余 0 拒偷袭仍可迎战。实付后留一手资格、战中拒选、换牌 / 失去抢先的旧方案、同号重发、
## 换敌、写失败、两轮读回、战果只结一次。付款源不在：偷袭拒、不虚付，迎战 0 份照走（MOD-30 在而 MOD-53 缺时用真实 open）。
## 不改 MOD-56 原套。
extends RefCounted

const ON := {}


static func _cfg() -> Mod56Config:
	return Mod56Config.from(ON)


## 选单在、付款源在：完整配套；否则各项只核拒（返回 true 时本项结束）
static func _skip(t: TestCase, need_payer: bool = true) -> bool:
	if not Mod61Keys.present():
		t.eq(Mod61Battle.go({"s56": {}}, Mod56Config.from({}), {"id": "ambush"}, "r1")["why"], Mod61Battle.X_ABSENT, "选单不在：确认拒，什么都不写")
		return true
	if need_payer and not Mod61Keys.payer():
		var st: Dictionary = Mod61Battle.open("slot1", "trip1", _cfg())["state"]
		var g := Mod61Battle.go(st, _cfg(), {"id": "ambush"}, "r1")
		t.eq([g["why"], g["res"]["cost"], g["state"] == st], [Mod61Keys.WHY_PAYER, 0, true], "付款源不在：偷袭拒，不虚付")
		return true
	return false


## 持 [param n] 份乘机（背包普通升级）
static func _st(n: int = 1) -> Dictionary:
	var cfg := _cfg()
	var st: Dictionary = Mod61Battle.open("slot1", "trip1", cfg)["state"]
	for i in n:
		st = Mod61Battle.offer(st, cfg, "up%d" % i)["state"]
		st = Mod61Battle.pick(st, cfg, "up%d" % i, "seize", "pk%d" % i)["state"]
	return st


static func _led(st: Dictionary) -> Dictionary:
	return Mod61Battle.ledger_of(st["s56"])


## 偷袭一场并打赢、换下一个敌人
static func _ambush_won(st: Dictionary, req: String) -> Dictionary:
	var cfg := _cfg()
	var g := Mod61Battle.go(st, cfg, Mod61Battle.look(st, cfg, "ambush"), req)
	var e := Mod61Battle.end(g["state"], req, true)
	return Mod61Battle.next_enemy(e["state"])["state"]


static func run_names(t: TestCase) -> void:
	t.begin("MOD-61 · 账本常量、一份账本")
	if _skip(t):
		return
	var m: Dictionary = (Mod61Keys.ledger() as GDScript).get_script_constant_map()
	t.eq([m["ST_NONE"], m["ST_DONE"], m["O_STAY"], m["O_BATTLE"], m["A_AMBUSH"], m["A_FIGHT"]],
		[Mod61Keys.ST_NONE, Mod61Keys.ST_DONE, Mod61Keys.O_STAY, Mod61Keys.O_BATTLE, Mod51Start.A_AMBUSH, Mod51Start.A_FIGHT], "同名常量一致")
	var o := Mod61Battle.open("slot1", "trip1", _cfg(), {"left": 1})
	t.eq([o["res"]["payer"], o["res"]["left"], int(_led(o["state"])["left"])], [true, 3, 3], "演练自带余 1 也按账本 3/3 投影")


static func run_ambush(t: TestCase) -> void:
	t.begin("MOD-61 · A2 敌血 200、一份乘机：普通 140 敌先 +4，抢先 160 己先 +8，两路 3 → 2")
	if _skip(t):
		return
	var rows: Array = []
	for rush in [false, true]:
		var st := _st(1)
		var cfg := _cfg()
		var it := Mod61Battle.look(st, cfg, "ambush", {"want_rush": rush})
		var g := Mod61Battle.go(st, cfg, it, "r1")
		var f: Dictionary = g["res"]["fight"]
		var fx := Mod61Battle.facts(g["state"])
		var lf: Dictionary = fx["ledger"]
		rows.append([rush, g["ok"], it["held"], g["res"]["cost"], g["res"]["ledger_cost"], f["left"], f["actual"], f["first_wait"],
			lf["left"], fx["prac_left"], lf["spent"], lf["acts"].get("ambush", 0), lf["stage"], lf["enemy"]])
	t.eq(rows, [[false, true, 1, 1, 1, 140, "foe", 4, 2, 2, 1, 1, "done", "slot1@trip1@1"],
		[true, true, 1, 1, 1, 160, "me", 8, 2, 2, 1, 1, "done", "slot1@trip1@1"]], "费用、敌余、先动、首击、账本与演练同余 2、账本记一次偷袭、同一敌人")


static func run_fight(t: TestCase) -> void:
	t.begin("MOD-61 · 迎战不扣")
	if _skip(t):
		return
	var st := _st(1)
	var g := Mod61Battle.go(st, _cfg(), Mod61Battle.look(st, _cfg(), "fight"), "f1")
	var lf: Dictionary = Mod61Battle.facts(g["state"])["ledger"]
	t.eq([g["ok"], g["res"]["cost"], g["res"]["fight"]["left"], g["res"]["fight"]["actual"], lf["left"], lf["spent"], lf["acts"].get("fight", 0)],
		[true, 0, 200, "foe", 3, 0, 1], "迎战：付 0、敌 200、敌先，账本余 3、未花、记一次迎战")


static func run_zero(t: TestCase) -> void:
	t.begin("MOD-61 · 余 0 拒偷袭，仍可迎战")
	if _skip(t):
		return
	var st := _st(0)
	for i in 3:
		st = _ambush_won(st, "a%d" % i)
	t.eq([int(_led(st)["left"]), Mod61Battle.facts(st)["prac_left"]], [0, 0], "三场偷袭后账本与演练都余 0")
	var it := Mod61Battle.look(st, _cfg(), "ambush")
	var g := Mod61Battle.go(st, _cfg(), Mod56Start.look(st["s56"], _cfg(), "ambush"), "a9")
	t.eq([it["why"] != "", g["ok"], g["res"]["cost"], g["state"] == st], [true, false, 0, true], "偷袭：显示不可选，确认拒，零改动")
	var f := Mod61Battle.go(st, _cfg(), Mod61Battle.look(st, _cfg(), "fight"), "f9")
	t.eq([f["ok"], f["res"]["cost"], int(_led(f["state"])["left"]), f["res"]["fight"]["left"]], [true, 0, 0, 200], "迎战照走，不扣")


static func run_keep(t: TestCase) -> void:
	t.begin("MOD-61 · 实付后留一手资格")
	if _skip(t):
		return
	var cfg := _cfg()
	var paid := _ambush_won(_st(0), "a1")
	var o := Mod61Battle.offer(paid, cfg, "upK")
	t.check((o["res"]["offer"] as Array).has("keep"), "偷袭实付过：之后开的升级有留一手")
	var k := Mod61Battle.pick(o["state"], cfg, "upK", "keep", "pkK")
	var fx := Mod61Battle.facts(k["state"])
	t.eq([fx["ledger"]["left"], fx["ledger"]["cap"], int(Mod61Battle.project(k["state"]["s56"])["s51"]["prac"]["left"]),
		int(Mod61Battle.project(k["state"]["s56"])["s51"]["prac"]["cap"])], [3, 4, 3, 4], "选留一手：账本 2/3 → 3/4，演练镜像跟上")
	var st := _st(0)
	var g := Mod61Battle.go(st, cfg, Mod61Battle.look(st, cfg, "fight"), "f1")
	var e := Mod61Battle.end(g["state"], "f1", true)
	var o2 := Mod61Battle.offer(e["state"], cfg, "upF")
	t.eq([(o2["res"]["offer"] as Array).has("keep"), Mod61Battle.facts(o2["state"])["ledger"]["first_spend_up"]], [false, -1], "只迎战（没花）：不出留一手")


static func run_lock(t: TestCase) -> void:
	t.begin("MOD-61 · 战中拒选，匹配的 end 才解锁，战果只结一次")
	if _skip(t):
		return
	var cfg := _cfg()
	var st := _st(1)
	var g := Mod61Battle.go(st, cfg, Mod61Battle.look(st, cfg, "ambush"), "r1")
	var s1: Dictionary = g["state"]
	var o := Mod61Battle.offer(s1, cfg, "upX")
	var p := Mod61Battle.pick(s1, cfg, "up0", "seize", "pkY")
	var g2 := Mod61Battle.go(s1, cfg, Mod61Battle.look(s1, cfg, "fight"), "r2")
	t.eq([o["why"], p["why"], g2["why"], o["state"] == s1, g2["state"] == s1], [Mod56Start.X_BATTLE, Mod56Start.X_BATTLE, Mod56Start.X_BATTLE, true, true], "战中：供选、选牌、另开一场都拒，零改动")
	t.eq(Mod61Battle.end(s1, "rX", true)["why"], Mod56Start.X_NOT_OPEN, "不匹配的 end：拒")
	var e := Mod61Battle.end(s1, "r1", true)
	var lf: Dictionary = Mod61Battle.facts(e["state"])["ledger"]
	t.eq([e["ok"], lf["acts"].get("won", 0), lf["stage"], Mod61Battle.offer(e["state"], cfg, "upX")["ok"]], [true, 1, "none", true], "end：解锁，账本结一次胜，背包可开")
	var e2 := Mod61Battle.end(e["state"], "r1", false)
	t.eq([e2["why"], e2["state"] == e["state"], e2["res"]["first"]], [Mod56Start.X_NOT_OPEN, true, {"won": true}], "同一场再结（改成输）：拒，战果不变")
	var lost := Mod61Battle.end(s1, "r1", false)
	t.eq(Mod61Battle.facts(lost["state"])["ledger"]["stage"], "ransom", "打输：账本进求饶（交 MOD-59）")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-61 · 换牌或失去抢先后的旧方案")
	if _skip(t):
		return
	var cfg := _cfg()
	var st := _st(1)
	var it := Mod61Battle.look(st, cfg, "ambush", {"want_rush": true})
	var more: Dictionary = Mod61Battle.pick(Mod61Battle.offer(st, cfg, "upM")["state"], cfg, "upM", "seize", "pkM")["state"]
	var g := Mod61Battle.go(more, cfg, it, "r1")
	t.eq([g["why"], g["res"]["cost"], g["res"]["fresh"]["held"], g["state"] == more], [Mod56Start.X_STALE, 0, 2, true], "看后再拿一份：旧方案拒，新方案 2 份，账本不动")
	var g2 := Mod61Battle.go(st, cfg, it, "r1", {"rush_ok": false})
	t.eq([g2["why"], int(_led(g2["state"])["left"]), g2["state"] == st], [Mod56Start.X_STALE, 3, true], "确认时抢先资格已失：拒，不扣")


static func run_replay_enemy(t: TestCase) -> void:
	t.begin("MOD-61 · 同号重发、换敌")
	if _skip(t):
		return
	var cfg := _cfg()
	var st := _st(1)
	var it := Mod61Battle.look(st, cfg, "ambush")
	var g := Mod61Battle.go(st, cfg, it, "r1")
	var again := Mod61Battle.go(g["state"], cfg, it, "r1")
	t.eq([again["ok"], again["res"]["replay"], again["state"] == g["state"], int(_led(again["state"])["left"])], [true, true, true, 2], "同号重发：首次回执，不再扣")
	var e := Mod61Battle.end(g["state"], "r1", true)
	var nx: Dictionary = Mod61Battle.next_enemy(e["state"])["state"]
	var old := Mod61Battle.go(nx, cfg, it, "r1")
	t.eq([old["why"], old["state"] == nx], [Mod56Start.X_STALE, true], "换敌后旧请求：拒")
	var g2 := Mod61Battle.go(nx, cfg, Mod61Battle.look(nx, cfg, "ambush"), "r2")
	var lf: Dictionary = Mod61Battle.facts(g2["state"])["ledger"]
	t.eq([g2["ok"], lf["left"], lf["enemy"], lf["acts"].get("enter", 0), lf["acts"].get("ambush", 0)], [true, 1, "slot1@trip1@2", 2, 2], "新敌人：账本开新一场，再扣一次，余 1")
	var bad := st.duplicate(true)
	var L: Variant = Mod61Keys.ledger()
	bad["s56"]["s53"]["ledger"] = L.enter(_led(st), "other")["state"]
	t.eq(Mod61Battle.go(bad, cfg, it, "r1")["why"], Mod61Battle.X_ENEMY, "账本这一场是别的敌人：拒")


static func run_write(t: TestCase) -> void:
	t.begin("MOD-61 · 写失败零改动，同号重试只扣一次")
	if _skip(t):
		return
	var cfg := _cfg()
	var st := _st(1)
	var it := Mod61Battle.look(st, cfg, "ambush")
	var w := Mod61Battle.go(st, cfg, it, "r1", {}, false)
	t.eq([w["why"], w["state"] == st], [Mod61Battle.X_WRITE, true], "写失败：账本、演练、背包锁都不动")
	var g := Mod61Battle.go(st, cfg, it, "r1")
	var lf: Dictionary = Mod61Battle.facts(g["state"])["ledger"]
	t.eq([g["ok"], lf["left"], lf["acts"].get("ambush", 0), g["state"]["s56"]["battle"]], [true, 2, 1, "r1"], "重试：成交一次")
	var ew := Mod61Battle.end(g["state"], "r1", true, false)
	t.eq([ew["why"], ew["state"] == g["state"]], [Mod61Battle.X_WRITE, true], "结束写失败：仍锁、账本仍在战斗")


static func run_round_trip(t: TestCase) -> void:
	t.begin("MOD-61 · 两轮读回")
	if _skip(t):
		return
	var cfg := _cfg()
	var st := _st(1)
	var it := Mod61Battle.look(st, cfg, "ambush")
	var g := Mod61Battle.go(st, cfg, it, "r1")
	var back: Array = Mod61Run.round_trip(g["state"], cfg)
	back = Mod61Run.round_trip(back[0], back[1])
	t.eq(JSON.stringify(back[0]) == JSON.stringify(g["state"]), true, "战中两轮读回：状态不变")
	var rep := Mod61Battle.go(back[0], back[1], it, "r1")
	t.eq([rep["res"]["replay"], int(_led(rep["state"])["left"]), Mod61Battle.offer(back[0], back[1], "upX")["why"]], [true, 2, Mod56Start.X_BATTLE], "读回后同号只回首次、背包仍锁")
	var e := Mod61Battle.end(back[0], "r1", true)
	var e2: Array = Mod61Run.round_trip(e["state"], back[1])
	e2 = Mod61Run.round_trip(e2[0], e2[1])
	t.eq([Mod61Battle.end(e2[0], "r1", true)["why"], Mod61Battle.facts(e2[0])["ledger"]["acts"].get("won", 0)], [Mod56Start.X_NOT_OPEN, 1], "结束后两轮读回：不能再结，战果一次")


## MOD-30 在、付款源（账本 / MOD-53）不在：真实 open，零份；偷袭拒、不虚付；迎战照走
static func run_no_payer(t: TestCase) -> void:
	t.begin("MOD-61 · 付款源不在：偷袭不虚付，迎战 0 份照走")
	if _skip(t, false):
		return
	var cfg := _cfg()
	var st: Dictionary = Mod61Battle.open("slot1", "trip1", cfg)["state"]
	if Mod61Keys.payer():
		(st["s56"] as Dictionary)["s53"] = {}     # 完整配套里模拟付款源不在
	t.eq([Mod61Battle.has_payer(st), Mod56Start.held(st["s56"]), Mod61Battle.look(st, cfg, "ambush")["why"]], [false, 0, Mod61Keys.WHY_PAYER], "真实 open：0 份，偷袭显示付款源不在")
	var g := Mod61Battle.go(st, cfg, Mod56Start.look(st["s56"], cfg, "ambush"), "r1")
	t.eq([g["why"], g["res"]["cost"], g["state"] == st, int(st["s56"]["s51"]["prac"]["left"])], [Mod61Keys.WHY_PAYER, 0, true, 3], "偷袭确认拒，演练余量不动（不虚付）")
	var f := Mod61Battle.go(st, cfg, Mod61Battle.look(st, cfg, "fight"), "f1")
	t.eq([f["ok"], f["res"]["cost"], f["res"]["held"], f["res"]["fight"]["left"], f["res"]["fight"]["first_wait"], int(f["state"]["s56"]["s51"]["prac"]["left"])],
		[true, 0, 0, 200, 0, 3], "迎战：0 份、不扣、敌 200")
	var e := Mod61Battle.end(f["state"], "f1", true)
	t.eq([e["ok"], Mod61Battle.end(e["state"], "f1", true)["why"]], [true, Mod56Start.X_NOT_OPEN], "无账本也只结一次")
