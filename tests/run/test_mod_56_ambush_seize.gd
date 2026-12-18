## MOD-56 偷袭与迎战按实际乘机份数开战（[Mod56Config] [Mod56Start] [Mod56Run]）：背包牌走 MOD-53，选单与开战走 MOD-51。
## 本支不含 MOD-30 / MOD-31 / MOD-53：只核不在时只拒不写；配套副本（#1856 MOD-30、#1859 MOD-31 与账本、#1900 MOD-53）
## 在时跑全部：零 / 一 / 两份 × 三键八组合 × 普通 / 抢先、迎战满血、确认前换牌与抢先资格改变刷新、禁止自报份数、
## 开战即锁背包、同号重放按首次回执、换敌、拒单不扣、首击落空 / 追加 / 闪过、账本不在不虚构一份、两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const AMBUSH := "action.ambush"
const CARD := "card.seize"
const WAIT := "combat.wait_hit"


static func _combos() -> Array:
	var out: Array = []
	for a in [false, true]:
		for c in [false, true]:
			for w in [false, true]:
				var off: Array = []
				if a:
					off.append(AMBUSH)
				if c:
					off.append(CARD)
				if w:
					off.append(WAIT)
				out.append(off)
	return out


static func _open(cfg: Mod56Config, opts: Dictionary = {}) -> Dictionary:
	return Mod56Start.open("slot1", "trip1", cfg, opts)["state"]


## 用全开配置从背包普通升级拿 [param n] 份乘机
static func _held(n: int, opts: Dictionary = {}) -> Dictionary:
	var on := Mod56Config.from({})
	var s := _open(on, opts)
	for i in n:
		s = Mod56Start.offer(s, on, "up%d" % i)["state"]
		s = Mod56Start.pick(s, on, "up%d" % i, "seize", "pk%d" % i)["state"]
	return s


static func _absent(t: TestCase) -> bool:
	if Mod56Keys.present() and Mod56Keys.has53():
		return false
	t.eq(Mod56Start.go({"fights": {}}, Mod56Config.from({}), {"id": "ambush"}, "r1")["ok"], false, "配套不在：确认拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-56 · MOD-30 / MOD-53 不在：只拒不写，不虚构份数")
	if Mod56Keys.present():
		t.eq([Mod56Keys.has53(), Mod56Config.from({}).c53 != null], [true, true], "配套副本在：读到 MOD-53 配置")
		return
	var cfg := Mod56Config.from({})
	var o := Mod56Start.open("slot1", "trip1", cfg)
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["why"], Mod56Start.held(s), Mod56Start.src(s)], [false, Mod51Keys.WHY_ABSENT, 0, Mod56Start.SRC_ABSENT], "开局拒，份数 0")
	var g := Mod56Start.go(s, cfg, {"id": "ambush"}, "r1")
	t.eq([g["ok"], g["why"], g["res"]["cost"], g["state"] == s], [false, Mod51Keys.WHY_ABSENT, 0, true], "确认拒：不扣、不开战")
	var p := Mod56Start.offer(s, cfg, "up0")
	t.eq([p["ok"], p["why"], p["state"] == s], [false, Mod56Keys.WHY_NO53, true], "背包拒")
	t.eq([cfg.c53 == null, cfg.c51.c41.on(WAIT)], [true, true], "MOD-53 配置不在；乘机效果照 MOD-41")


static func run_copies(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · A2 零 / 一 / 两份 × 三键八组合 × 普通 / 抢先：份数在确认时从账本读，显式交 MOD-51")
	var rows: Array = []
	var want: Array = []
	var contrast_ok := true
	for n in [0, 1, 2]:
		var s := _held(n)
		for off in _combos():
			var cfg := Mod56Config.without(off)
			for rush in [false, true]:
				var it := Mod56Start.look(s, cfg, "ambush", {"want_rush": rush})
				if off.has(AMBUSH):
					var g0 := Mod56Start.go(s, cfg, Mod56Start.look(s, Mod56Config.from({}), "ambush", {"want_rush": rush}), "r1")
					rows.append([n, off, rush, it["why"], g0["ok"], g0["why"], g0["res"]["cost"], g0["state"] == s])
					want.append([n, off, rush, "disabled", false, "disabled", 0, true])
					continue
				var g := Mod56Start.go(s, cfg, it, "r1")
				var f: Dictionary = g["res"]["fight"]
				var eff: int = 0 if off.has(WAIT) else n
				rows.append([n, off, rush, it["held"], g["ok"], g["res"]["cost"], g["res"]["left"], f["pick"], f["left"], f["actual"],
					f["first_wait"], f["eff"], g["res"]["held"]])
				want.append([n, off, rush, n, true, 1, 2, "rush" if rush else "plain", 160 if rush else 140, "me" if rush else "foe",
					eff * (8 if rush else 4), eff, n])
				contrast_ok = contrast_ok and bool(g["res"]["contrast"].get("same", false))
	t.eq(rows, want, "份数、确认、付 1、余 2、路线、敌余、先动、首击乘机（一份 4 / 8，两份 8 / 16，零份或关效果 0）")
	t.check(contrast_ok, "每场与 MOD-53 独立对照（同份数）逐事件一致")
	var on := Mod56Config.from({})
	var no_card := Mod56Config.without([CARD])
	var s2 := _held(2)
	var o := Mod56Start.offer(s2, no_card, "upX")
	var pk := Mod56Start.pick(o["state"], no_card, "upX", "seize", "pkX")
	t.eq([pk["ok"], Mod56Start.held(o["state"]), Mod56Start.held(s2)], [false, 2, 2], "关乘机供选：新牌拒，已持两份不撤")
	t.eq(Mod56Start.look(s2, no_card, "ambush")["eff"], 2, "关供选不关效果")
	t.eq(Mod56Start.look(s2, Mod56Config.without([WAIT]), "ambush")["eff"], 0, "关效果：预览 0 份生效")
	t.check(Mod56Start.look(_held(0), on, "ambush")["held"] == 0, "未持：0 份，不落到默认一份")


static func run_fight(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 普通迎战：满血起步、不扣、按实际先后手与实持结算乘机")
	var rows: Array = []
	for n in [0, 1, 2]:
		for off in [[], [WAIT], [AMBUSH]]:
			var cfg := Mod56Config.without(off)
			var s := _held(n)
			var g := Mod56Start.go(s, cfg, Mod56Start.look(s, cfg, "fight"), "f1")
			var f: Dictionary = g["res"]["fight"]
			rows.append([n, off, g["ok"], g["res"]["cost"], g["res"]["left"], f["pick"], f["left"], f["cut"], f["actual"], f["copies"],
				f["first_wait"] > 0, (g["state"]["s51"]["rec41"]["fights"] as Dictionary).size(), g["res"]["contrast"]])
	var want: Array = []
	for n in [0, 1, 2]:
		for off in [[], [WAIT], [AMBUSH]]:
			want.append([n, off, true, 0, 3, "fight", 200, 0, "foe", n, n > 0 and not off.has(WAIT), 0, {}])
	t.eq(rows, want, "迎战：付 0、余 3、敌 200、先动敌、份数照实持；关偷袭不挡迎战；不进 MOD-41 记录、不作偷袭对照")


static func run_stale(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 确认前换牌、抢先资格改变：刷新方案，不扣不开战；禁止自报份数")
	var cfg := Mod56Config.from({})
	var s := _held(1)
	var it := Mod56Start.look(s, cfg, "ambush")
	var more := Mod56Start.offer(s, cfg, "upN")["state"] as Dictionary
	more = Mod56Start.pick(more, cfg, "upN", "seize", "pkN")["state"]
	var g := Mod56Start.go(more, cfg, it, "r1")
	t.eq([g["ok"], g["why"], g["res"]["cost"], g["state"] == more, g["res"]["fresh"]["held"]], [false, Mod56Start.X_STALE, 0, true, 2],
		"显示 1 份、确认前又拿 1 份：拒，新方案 2 份")
	var g2 := Mod56Start.go(more, cfg, g["res"]["fresh"], "r1")
	t.eq([g2["ok"], g2["res"]["fight"]["first_wait"], g2["res"]["left"]], [true, 8, 2], "按新方案：两份 +8，只扣一次")
	var shown := Mod56Start.look(s, cfg, "ambush", {"want_rush": true})
	var lost := Mod56Start.go(s, cfg, shown, "r2", {"rush_ok": false})
	t.eq([shown["plan"], lost["ok"], lost["why"], lost["res"]["fresh"]["plan"], lost["state"] == s], ["rush", false, Mod56Start.X_STALE, "plain", true],
		"已展示抢先、确认时资格已失：刷新为普通，不暗改成交")
	var plain := Mod56Start.look(s, cfg, "ambush", {"want_rush": true, "rush_ok": false})
	var gp := Mod56Start.go(s, cfg, plain, "r3", {"rush_ok": true})
	t.eq([plain["plan"], gp["ok"], gp["res"]["fight"]["pick"], gp["res"]["fight"]["left"]], ["plain", true, "plain", 140],
		"显示时已无资格：按普通展示和提交，确认时资格恢复也不改成抢先")
	var own := Mod56Start.go(s, cfg, it, "r4", {"wait": 3})
	t.eq([own["ok"], own["why"], own["res"]["cost"], own["state"] == s], [false, Mod56Start.X_SELF, 0, true], "主机自报份数：拒")
	var walked := s.duplicate(true)
	var p := Mod51Start.prac(walked["s51"])
	p.call("request", "free", "e1", int(p.call("ver")))
	p.call("walk", "B")
	p.call("walk", "E")
	walked["s51"]["prac"] = (p.get("st") as Dictionary).duplicate(true)
	var gw := Mod56Start.go(walked, cfg, it, "r5")
	t.eq([gw["ok"], gw["why"], gw["res"]["cost"]], [false, Mod51Start.X_STALE, 0], "跨遭遇的旧方案：MOD-51 拒，不扣")


static func run_lock(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 开战即锁背包；同号重发按首次回执；换敌拒；拒单不扣不开战")
	var cfg := Mod56Config.from({})
	var s := _held(1)
	var it := Mod56Start.look(s, cfg, "ambush")
	var g := Mod56Start.go(s, cfg, it, "r1")
	var b: Dictionary = g["state"]
	t.eq([b["battle"], (b["s51"]["rec41"]["fights"] as Dictionary).size()], ["r1", 1], "开战一次，锁定")
	var o := Mod56Start.offer(b, cfg, "upB")
	var pk := Mod56Start.pick(b, cfg, "up0", "seize", "pkB")
	t.eq([o["why"], o["state"] == b, pk["why"], pk["state"] == b, Mod56Start.look(b, cfg, "fight")["why"]],
		[Mod56Start.X_BATTLE, true, Mod56Start.X_BATTLE, true, Mod56Start.X_BATTLE], "战中：供选、选牌、新行动均拒，账本不动")
	var other := Mod56Start.go(b, cfg, Mod56Start.look(s, cfg, "fight"), "r2")
	t.eq([other["ok"], other["why"], other["res"]["cost"]], [false, Mod56Start.X_BATTLE, 0], "战中另开一场：拒")
	var re := Mod56Start.go(b, Mod56Config.without([WAIT, AMBUSH]), it, "r1")
	t.eq([re["ok"], re["res"]["replay"], re["res"]["fight"]["first_wait"], re["state"] == b], [true, true, 4, true],
		"战中同号重发：首次回执（关键后也不重算），不扣、不开战")
	t.eq(Mod56Start.end(b, "r9")["why"], Mod56Start.X_NOT_OPEN, "结束别的请求：拒")
	var back: Dictionary = Mod56Start.end(b, "r1")["state"]
	var o2 := Mod56Start.offer(back, cfg, "upB")
	var p2 := Mod56Start.pick(o2["state"], cfg, "upB", "seize", "pkB")
	t.eq([o2["ok"], p2["ok"], Mod56Start.held(p2["state"])], [true, true, 2], "回到背包：升级机会照开，拿第二份")
	var re2 := Mod56Start.go(p2["state"], cfg, it, "r1")
	t.eq([re2["res"]["replay"], re2["res"]["held"], re2["res"]["fight"]["first_wait"], re2["res"]["left"]], [true, 1, 4, 2],
		"换牌后同号：仍按首次回执（1 份 +4），余次不变")
	var moved := (p2["state"] as Dictionary).duplicate(true)
	moved["s51"]["prac"]["enemy"]["inst"] = 2
	moved["s51"]["prac"]["enc"]["no"] = 2
	var mv := Mod56Start.go(moved, cfg, it, "r1")
	t.eq([mv["ok"], mv["why"], mv["res"]["cost"], mv["state"] == moved], [false, Mod56Start.X_STALE, 0, true], "换敌后重发：拒")
	var zero := _held(1, {"left": 0})
	var gz := Mod56Start.go(zero, cfg, {"id": "ambush", "enemy": 1, "enc": 1, "stage": "arrive", "hands": 0, "cost": 1, "pct": -1}, "r1")
	t.eq([gz["ok"], gz["res"]["cost"], gz["state"] == zero, gz["state"]["battle"]], [false, 0, true, ""], "余量零硬发：拒，不锁不开战")


static func run_scenes(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 首击落空、追加、闪过敌击：乘机只给首次自主命中，不提前耗掉")
	var cfg := Mod56Config.from({})
	var rows: Array = []
	for n in [1, 2]:
		for scene in [T.SC_MISS, T.SC_EXTRA, T.SC_DODGED, T.SC_DOT]:
			var s := _held(n)
			var g := Mod56Start.go(s, cfg, Mod56Start.look(s, cfg, "ambush"), "r1", {"scene": scene})
			var f: Dictionary = g["res"]["fight"]
			var o := Mod41Fight.fight(cfg.c51.c41, Mod41Fight.fresh_rec(), {"scene": scene, "wait": n})
			t.eq([f["lines"] == o["lines"], f["waits"] == o["waits"], g["res"]["contrast"]["same"]], [true, true, true],
				"%s × %d 份：逐事件同 MOD-41 与 MOD-53 对照" % [scene, n])
			var before := 0
			for l in f["lines"]:
				if int(l["t"]) < int(f["first_hit"]) and String(l["side"]) == "me":
					before += int(l["wait"])
			rows.append([scene, n, f["first_hit"], f["first_wait"], before])
	t.eq(rows.map(func(r: Array) -> int: return int(r[4])), [0, 0, 0, 0, 0, 0, 0, 0], "首次命中之前的自主出手不带乘机")
	t.eq(rows.filter(func(r: Array) -> bool: return String(r[0]) == T.SC_DODGED).map(func(r: Array) -> int: return int(r[3])), [4, 8],
		"敌已出手被闪仍算出手：一份 +4，两份 +8")


static func run_no53(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 账本不在（状态里没有 MOD-53 一段）：背包拒，开战显式 0 份，迎战照走")
	var cfg := Mod56Config.from({})
	var s := _held(2)
	s["s53"] = {}
	t.eq([Mod56Start.held(s), Mod56Start.src(s), Mod56Start.offer(s, cfg, "up9")["why"]], [0, Mod56Start.SRC_ABSENT, Mod56Keys.WHY_NO53],
		"份数 0、来源 absent、背包拒")
	var g := Mod56Start.go(s, cfg, Mod56Start.look(s, cfg, "ambush"), "r1")
	t.eq([g["ok"], g["res"]["held"], g["res"]["fight"]["eff"], g["res"]["fight"]["first_wait"], g["res"]["contrast"]], [true, 0, 0, 0, {}],
		"偷袭：0 份，不虚构一份，无对照")
	var gf := Mod56Start.go(s, cfg, Mod56Start.look(s, cfg, "fight"), "f1")
	t.eq([gf["ok"], gf["res"]["fight"]["left"], gf["res"]["fight"]["copies"]], [true, 200, 0], "普通迎战保留，0 份")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-56 · 两次读回：账本、演练、开战回执、战斗锁、键（含坏值）；读回后同号重放")
	var cfg := Mod56Config.from({WAIT: "yes", CARD: true, AMBUSH: true})
	var s := _held(2)
	var it := Mod56Start.look(s, cfg, "ambush", {"want_rush": true})
	var g := Mod56Start.go(s, cfg, it, "r1")
	var got := Mod56Run.round_trip(g["state"], cfg)
	got = Mod56Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod56Config = got[1]
	t.eq([Mod56Start.facts(back) == Mod56Start.facts(g["state"]), back["battle"], Mod56Start.held(back), c2.c51.c41.why_off(WAIT)],
		[true, "r1", 2, "invalid"], "读回一致：锁仍在、两份、坏值按关")
	t.eq(Mod56Start.offer(back, c2, "upZ")["why"], Mod56Start.X_BATTLE, "读回后仍锁")
	var again := Mod56Start.go(back, Mod56Config.from({}), it, "r1")
	t.eq([again["res"]["replay"], again["res"]["fight"]["first_wait"], again["state"]["s51"]["prac"]["left"]], [true, 0, 2],
		"读回后同号：首次回执（坏值关效果 0），不扣")
	var old := Mod56Run.save(s, Mod56Config.from({}))
	old.erase(Mod56Run.KEY)
	t.eq((Mod56Run.restore(old)[1] as Mod56Config).off_keys(), [] as Array[String], "旧档：键按默认")
