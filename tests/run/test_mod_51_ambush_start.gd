## MOD-51 偷袭选单到首击自动结算（[Mod51Config] [Mod51Start] [Mod51Run]），L2-13 固定战点演练 + MOD-41 乘机首击。
## 本支不含 MOD-30 与 L2-13 演练：只核不在时只拒不写；配套副本（#1856 a7f159cd4 的 core/run/mod_30/ 与演练）在时跑全部：
## T26 普通偷袭敌余 140 敌先动乘机 +4、抢先敌余 160 我先动 +8、关乘机两路 0 且先后手与削血不变；关偷袭、已取、余量零、
## 过期不伤不扣；普通迎战满血另走；同请求重放不扣不开战；换敌拒；抢先无资格、同刻顺序、首击落空；两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const AMBUSH := "action.ambush"
const WAIT := "combat.wait_hit"


static func _open(cfg: Mod51Config, opts: Dictionary = {}) -> Dictionary:
	return Mod51Start.open("slot1", "trip1", cfg, opts)["state"]


## 显示偷袭并确认
static func _go(s: Dictionary, cfg: Mod51Config, req: String, q: Dictionary = {}, act := "ambush") -> Dictionary:
	return Mod51Start.go(s, cfg, Mod51Start.look(s, cfg, act), req, q)


## 演练里直接做一步（原服务），状态换上
static func _prac(s: Dictionary, step: Callable) -> Dictionary:
	var p := Mod51Start.prac(s)
	step.call(p)
	var out := s.duplicate(true)
	out["prac"] = (p.get("st") as Dictionary).duplicate(true)
	return out


static func _absent(t: TestCase) -> bool:
	if Mod51Keys.present():
		return false
	t.eq(Mod51Start.look({"prac": {}}, Mod51Config.from({}), "ambush")["why"], Mod51Keys.WHY_ABSENT, "MOD-30 不在：显示拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-51 · MOD-30 与演练不在：只拒不写")
	if Mod51Keys.present():
		t.check(Mod51Config.from({}).c30 != null, "配套副本在：读到 MOD-30 配置")
		return
	var cfg := Mod51Config.from({})
	var o := Mod51Start.open("slot1", "trip1", cfg)
	t.eq([o["ok"], o["why"], (o["state"]["prac"] as Dictionary).is_empty()], [false, Mod51Keys.WHY_ABSENT, true], "开局拒")
	var g := Mod51Start.go(o["state"], cfg, {"id": "ambush"}, "r1")
	t.eq([g["ok"], g["why"], g["res"]["cost"], g["state"] == o["state"], (g["state"]["rec41"]["fights"] as Dictionary).size()],
		[false, Mod51Keys.WHY_ABSENT, 0, true, 0], "确认拒：不扣、不开战")
	t.eq([cfg.c30 == null, cfg.c41.on(WAIT)], [true, true], "MOD-30 配置不在；乘机照 MOD-41")


static func run_main(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · A2 普通偷袭 140 敌先动 +4；抢先 160 我先动 +8；关乘机两路 0，先后手与削血不变")
	var rows: Array = []
	for off in [[], [WAIT]]:
		var cfg := Mod51Config.without(off)
		for rush in [false, true]:
			var s := _open(cfg)
			var it := Mod51Start.look(s, cfg, "ambush")
			t.eq([it["why"], it["cost"]], ["", 1], "显示：可选，费用 1")
			var g := Mod51Start.go(s, cfg, it, "r1", {"want_rush": rush, "rush_ok": true})
			var f: Dictionary = g["res"]["fight"]
			rows.append([g["ok"], g["res"]["cost"], g["res"]["left"], f["pick"], f["left"], f["actual"], f["first_wait"], f["eff"]])
	t.eq(rows, [[true, 1, 2, "plain", 140, "foe", 4, 1], [true, 1, 2, "rush", 160, "me", 8, 1],
		[true, 1, 2, "plain", 140, "foe", 0, 0], [true, 1, 2, "rush", 160, "me", 0, 0]],
		"开/关乘机 × 普通/抢先：确认、付、余次、路线、敌余、先动、首击乘机、有效份数")
	var all := Mod51Config.from({})
	var same := Mod41Fight.fight(all.c41, Mod41Fight.fresh_rec(), {"want_rush": true, "rush_ok": true, "wait": 1})
	var mine: Dictionary = _go(_open(all), all, "r1", {"want_rush": true})["res"]["fight"]
	t.eq([mine["lines"] == same["lines"], mine["waits"] == same["waits"]], [true, true], "逐事件与 MOD-41 原服务一致")


static func run_refuse(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · 关偷袭、已取、余量零、过期：不伤不扣，不开战")
	var cfg := Mod51Config.from({})
	var s := _open(cfg)
	var it := Mod51Start.look(s, cfg, "ambush")
	var off := Mod51Config.without([AMBUSH])
	t.eq(Mod51Start.look(s, off, "ambush")["why"], "disabled", "关偷袭：显示不列")
	var g := Mod51Start.go(s, off, it, "r1")
	t.eq([g["ok"], g["why"], g["res"]["cost"], g["state"] == s], [false, "disabled", 0, true], "显示后关偷袭：拒，不扣不开战")
	var stolen := _prac(s, func(p: Object) -> void:
		p.call("request", "steal", "s1", int(p.call("ver")))
		p.call("take")
		p.call("tidy_done"))
	t.eq([stolen["prac"]["enc"]["hits"], Mod51Start.look(stolen, cfg, "ambush")["why"]], [1, "stolen"], "已取：偷袭不可选")
	var g2 := Mod51Start.go(stolen, cfg, it, "r2")
	t.eq([g2["ok"], g2["why"], g2["res"]["cost"], g2["state"] == stolen], [false, "stale", 0, true], "已取后发旧凭据：拒")
	var zero := _open(cfg, {"left": 0})
	t.eq(Mod51Start.look(zero, cfg, "ambush")["why"], "left", "余量零：偷袭不可选")
	var gz := Mod51Start.go(zero, cfg, {"id": "ambush", "enemy": 1, "enc": 1, "stage": "arrive", "hands": 0, "cost": 1, "pct": -1}, "r3")
	t.eq([gz["ok"], gz["res"]["cost"], gz["state"] == zero, (gz["state"]["rec41"]["fights"] as Dictionary).size()], [false, 0, true, 0],
		"余量零硬发：拒，不开战")
	t.eq(Mod51Start.go(s, cfg, {}, "r4")["why"], "no_intent", "没有凭据：拒")


static func run_fight(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · 普通迎战另走：满血、不扣、乘机照开关，不借 T26 的普通偷袭")
	for off in [[], [WAIT]]:
		var cfg := Mod51Config.without(off)
		var g := _go(_open(cfg), cfg, "f1", {}, "fight")
		var f: Dictionary = g["res"]["fight"]
		var plain := Mod41Fight.fight(cfg.c41, Mod41Fight.fresh_rec(), {"wait": 1})
		t.eq([g["ok"], g["res"]["cost"], g["res"]["left"], f["pick"], f["left"], f["cut"], f["actual"], f["first_wait"]],
			[true, 0, 3, "fight", 200, 0, "foe", 0 if off.size() > 0 else 4], "迎战：付 0，敌 200，敌先动")
		t.eq([plain["left"], f["left"] != plain["left"], (g["state"]["rec41"]["fights"] as Dictionary).size()], [140, true, 0],
			"与普通偷袭（140）分开，不进 MOD-41 记录")
		t.check(not (f["lines"] as Array).any(func(l: Dictionary) -> bool: return String(l["side"]) == "raid"), "没有偷袭那一行")


static func run_replay(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · 已付同请求重放不扣不开战；换敌、跨遭遇拒")
	var cfg := Mod51Config.from({})
	var s := _open(cfg)
	var it := Mod51Start.look(s, cfg, "ambush")
	var g := Mod51Start.go(s, cfg, it, "r1")
	var again := Mod51Start.go(g["state"], Mod51Config.without([WAIT, AMBUSH]), it, "r1")
	t.eq([again["ok"], again["res"]["replay"], again["res"]["fight"]["first_wait"], again["state"] == g["state"]], [true, true, 4, true],
		"同号：首次回执（关键后也不重算），不扣、不再开战")
	var other := g["state"].duplicate(true) as Dictionary
	other["prac"]["enemy"]["inst"] = 2
	other["prac"]["enc"]["no"] = 2
	var re := Mod51Start.go(other, cfg, it, "r1")
	t.eq([re["ok"], re["why"], re["res"]["cost"], re["state"] == other], [false, Mod51Start.X_STALE, 0, true], "换敌后重发：拒")
	var walked := _prac(s, func(p: Object) -> void:
		p.call("request", "free", "e1", int(p.call("ver")))
		p.call("walk", "B")
		p.call("walk", "E"))
	t.eq([walked["prac"]["enc"]["no"], Mod51Start.go(walked, cfg, it, "r9")["why"]], [2, Mod51Start.X_STALE], "跨遭遇的旧凭据：拒")
	var it2 := Mod51Start.look(walked, cfg, "ambush")
	var g2 := Mod51Start.go(walked, cfg, it2, "r9")
	t.eq([g2["ok"], g2["res"]["cost"], g2["res"]["fight"]["left"]], [true, 1, 140], "新遭遇的新凭据：照开战")


static func run_scenes(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · 抢先无资格、同刻顺序、首击落空、闪过敌击")
	var cfg := Mod51Config.from({})
	var no_rush: Dictionary = _go(_open(cfg), cfg, "r1", {"want_rush": true, "rush_ok": false})["res"]["fight"]
	t.eq([no_rush["pick"], no_rush["left"], no_rush["actual"], no_rush["first_wait"]], ["plain", 140, "foe", 4], "抢先无资格：走普通")
	var rows: Array = []
	for scene in [T.SC_TIE_FOE, T.SC_TIE_ME, T.SC_MISS, T.SC_DODGED]:
		var f: Dictionary = _go(_open(cfg), cfg, "r1", {"scene": scene, "want_rush": true})["res"]["fight"]
		var o := Mod41Fight.fight(cfg.c41, Mod41Fight.fresh_rec(), {"scene": scene, "want_rush": true})
		t.eq([f["lines"] == o["lines"], f["waits"] == o["waits"]], [true, true], "%s：逐事件同 MOD-41" % scene)
		rows.append([scene, f["actual"], f["first_hit"], f["first_wait"]])
	t.eq(rows, [[T.SC_TIE_FOE, "foe", 12, 4], [T.SC_TIE_ME, "me", 12, 8], [T.SC_MISS, "me", 30, 4], [T.SC_DODGED, "me", 9, 8]],
		"场景、先动、首次命中时刻、首击乘机")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-51 · 两次读回：演练、MOD-41 记录、本层回执、键（含坏值）；读回后同号重放")
	var cfg := Mod51Config.from({WAIT: "yes", AMBUSH: true})
	var s := _open(cfg)
	var it := Mod51Start.look(s, cfg, "ambush")
	var g := Mod51Start.go(s, cfg, it, "r1", {"want_rush": true})
	var got := Mod51Run.round_trip(g["state"], cfg)
	got = Mod51Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod51Config = got[1]
	t.eq([Mod51Start.facts(back) == Mod51Start.facts(g["state"]), c2.c41.why_off(WAIT), c2.c30.on(&"action.ambush")],
		[true, "invalid", true], "读回一致")
	var again := Mod51Start.go(back, c2, it, "r1")
	t.eq([again["res"]["replay"], again["res"]["fight"]["first_wait"], again["state"]["prac"]["left"]], [true, 0, 2],
		"读回后同号：首次回执（坏值关乘机 0），不扣")
	var old := Mod51Run.save(s, Mod51Config.from({}))
	old.erase(Mod51Run.KEY)
	t.eq((Mod51Run.restore(old)[1] as Mod51Config).off_keys(), [] as Array[String], "旧档：键按默认")
