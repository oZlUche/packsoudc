## MOD-49 背包负重与假退共用一场闪避（[Mod49Config] [Mod49Fight] [Mod49Run]）。开场数值走 MOD-33（本支自带），
## 方案与战中走 MOD-34。本支不含 MOD-34：只核开场数值照算、固定方案与战中事件只拒不写；配套副本（#1885 1d22d3567 的
## core/run/mod_34/ 与 p07_trial_dodge）在时跑全部：T24 换轻四份轻步（常驻 20、五层、45%）接 T22 四个事件，
## 必闪只耗 B、D，不取样、不减层，耐力 4 → 10；关借势仍实损 6、不回耐；掷 44 / 45 余层 2 / 5、下击 30% / 45%；
## 四键 16 组、两种 25%；无牌、普通开战、换货改方案旧单、重复事件、两次读回后改键。
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")

const HELD := {"feint": true, "lean": 1, "hide": true, "light": 4}
const BASE := {"stamina": 4, "stamina_max": 10}
## T22 的四个事件：持续伤、三段同击、不可闪、单击（取样 99）
const EVENTS: Array = [{"id": "A", "kind": "dot", "loss": 2}, {"id": "B", "kind": "hit", "segments": 3, "loss": 9, "roll": 99},
	{"id": "C", "kind": "undodgeable", "loss": 4}, {"id": "D", "kind": "hit", "loss": 6, "roll": 99}]


static func _cfg(off: Array = []) -> Mod49Config:
	return Mod49Config.without(off)


static func _bag() -> Dictionary:
	return T.swap_light(T.fresh())["state"]


static func _st(held: Dictionary = HELD, scene: int = 1) -> Dictionary:
	return Mod49Fight.open("save1", 1, scene, _bag(), held, BASE)


static func _absent(t: TestCase) -> bool:
	if Mod49Keys.present34():
		return false
	var st := _st()
	t.eq(Mod49Fight.fix(st, _cfg(), Mod49Fight.ticket(st, _cfg()))["why"], Mod49Keys.WHY_ABSENT, "MOD-34 不在：固定方案拒，本项在配套副本跑")
	return true


## 选方案、确认、送事件：{fix, st, rows}
static func _run(cfg: Mod49Config, choice: String, events: Array, held: Dictionary = HELD) -> Dictionary:
	var st := _st(held)
	var c := Mod49Fight.choose(st, cfg, choice)
	if bool(c["ok"]):
		st = c["st"]
	var f := Mod49Fight.fix(st, cfg, Mod49Fight.ticket(st, cfg))
	var rows: Array = []
	if bool(f["ok"]):
		st = f["st"]
		for ev in events:
			var r := Mod49Fight.send(st, ev)
			st = r["st"]
			rows.append(r["res"])
	return {"fix": f, "st": st, "rows": rows}


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-49 · MOD-34 不在：开场数值照 MOD-33 算；只有普通开战；固定方案与事件都拒，什么都不写")
	if Mod49Keys.present34():
		t.check(_cfg().ready34, "配套副本：MOD-34 在，本项只在不含 MOD-34 的分支上核")
		return
	var cfg := _cfg()
	var st := _st()
	var sv := Mod49Fight.start_of(st, cfg)
	t.eq([int(sv["hide"]), int(sv["layers"]), int(sv["pct"])], [20, 5, 45], "换轻四份轻步：常驻 20、五层、45%")
	t.eq(Mod49Fight.options(st, cfg), ["plain"], "只有普通开战")
	var f := Mod49Fight.fix(st, cfg, Mod49Fight.ticket(st, cfg))
	t.eq(f["why"], Mod49Keys.WHY_ABSENT, "固定方案拒")
	t.eq(var_to_str(f["st"]), var_to_str(st), "不写")
	t.eq(Mod49Fight.send(st, EVENTS[0])["why"], Mod49Fight.X_NOT_LOCKED, "没锁不送事件")
	t.eq(cfg.why(Mod49Keys.FEINT), "absent", "假退键 absent")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-49 · 配置：一份表拆两边；缺键 = 开；坏值只停本项；开发覆盖只能关；未知键留着不启用；读回")
	var c := _cfg()
	for key in Mod49Keys.ORDER:
		if Mod49Keys.of34(key) and not c.ready34:
			continue
		t.check(c.on(key), "默认开：%s" % key)
	var d := Mod49Config.from({"dodge.hide": "x", "zz.future": 1}, {"dodge.light_step": false, "dodge.hide": true})
	t.check(not d.on(Mod49Keys.HIDE), "躲藏坏值只停本项")
	t.eq(d.why(Mod49Keys.HIDE), "bad_value", "原因 bad_value")
	t.check(not d.on(Mod49Keys.LIGHT), "开发覆盖关轻步")
	t.eq(d.why(Mod49Keys.LIGHT), "dev_off", "原因 dev_off")
	t.eq(d.unknown.get("zz.future"), 1, "未知键原样留")
	var e := Mod49Config.from({"dodge.hide": false}, {"dodge.hide": true})
	t.check(not e.on(Mod49Keys.HIDE), "开发覆盖不能打开")
	if d.ready34:
		var f := Mod49Config.from({"dodge.lean": "y"})
		t.check(not f.on(Mod49Keys.LEAN) and f.on(Mod49Keys.FEINT), "借势坏值只停本项")
	var back := Mod49Run.round_trip(_st(), d)
	t.eq((back[1] as Mod49Config).keys(), d.keys(), "读回开关不变")


static func run_start(t: TestCase) -> void:
	t.begin("MOD-49 A1 · 开场：MOD-33 的有效常驻与额外层，固有一层不重复；两种 25%")
	var st := _st()
	var all := Mod49Fight.start_of(st, _cfg())
	t.eq([int(all["hide"]), int(all["base_layers"]), int(all["extra_layers"]), int(all["layers"]), int(all["pct"])], [20, 1, 4, 5, 45], "全开：常驻 20，固有 1 + 额外 4 = 五层，45%")
	var noh := Mod49Fight.start_of(st, _cfg([Mod49Keys.HIDE]))
	t.eq([int(noh["hide"]), int(noh["layers"]), int(noh["pct"])], [0, 5, 25], "关躲藏：常驻 0、五层，25%")
	var nol := Mod49Fight.start_of(st, _cfg([Mod49Keys.LIGHT]))
	t.eq([int(nol["hide"]), int(nol["layers"]), int(nol["pct"])], [20, 1, 25], "关轻步：常驻 20、只剩固有一层，25%")
	var heavy := Mod49Fight.open("save1", 1, 1, T.fresh(), HELD, BASE)
	t.check(int(Mod49Fight.start_of(heavy, _cfg())["pct"]) < 45, "不换轻：实重多 1，常驻低于 20")
	if _absent(t):
		return
	var f := Mod49Fight.fix(st, _cfg(), Mod49Fight.ticket(st, _cfg()))
	t.eq([int(f["res"]["layers"]), int(f["res"]["pct"]), int(f["st"]["fight"]["layers"])], [5, 45, 5], "交 MOD-34 后仍是五层 45%（没加成六层）")


static func run_feint(t: TestCase) -> void:
	t.begin("MOD-49 A2 · 必闪之后的第一击：B、D 必闪不取样不减层，耐力 4 → 10；关借势实损 6 不回耐；掷 44 / 45")
	if _absent(t):
		return
	var r := _run(_cfg(), "feint", EVENTS)
	t.eq([int(r["fix"]["res"]["sure"]), int(r["fix"]["res"]["pct"])], [2, 45], "假退：两次必闪，开场 45%")
	var src: Array = []
	var draws := 0
	var loss := 0
	for x in r["rows"]:
		src.append(String(x["src"]))
		draws += int(x["draws"])
		loss += int(x["loss"])
	t.eq(src, ["skip", "sure", "skip", "sure"], "必闪只耗 B、D")
	t.eq(draws, 0, "不取样")
	t.eq(int(r["st"]["fight"]["layers"]), 5, "五层不减")
	t.eq([int(r["rows"][1]["stamina_now"]), int(r["rows"][3]["stamina_now"])], [7, 10], "耐力 4 → 7 → 10（回满）")
	t.eq(loss, 6, "实损 6（持续伤 2 + 不可闪 4）")
	var nl := _run(_cfg([Mod49Keys.LEAN]), "feint", EVENTS)
	var nloss := 0
	for x in nl["rows"]:
		nloss += int(x["loss"])
	t.eq([nloss, int(nl["st"]["fight"]["stamina"]), int(nl["st"]["fight"]["sure"])], [6, 4, 0], "关借势：仍实损 6，不回耐，必闪照用")
	for c in [[44, true, 2, 30], [45, false, 5, 45]]:
		var e := Mod49Fight.send(r["st"], {"id": "E", "kind": "hit", "loss": 6, "roll": c[0]})
		t.eq([bool(e["res"]["dodged"]), int(e["res"]["pct"]), int(e["res"]["layers_now"]), int(e["res"]["next"]), int(e["res"]["draws"])],
			[c[1], 45, c[2], c[3], 1], "必闪后第一击掷 %d：%s，余 %d 层，下击 %d%%" % [c[0], "闪过" if c[1] else "命中", c[2], c[3]])


static func run_combos(t: TestCase) -> void:
	t.begin("MOD-49 A2 · 四键 16 组（假退方案；假退关 = 拒、可另选普通）：开场、取样、实损、回耐、下一击")
	if _absent(t):
		return
	var seen := {}
	for mask in 16:
		var off: Array = []
		for i in 4:
			if mask & (1 << i):
				off.append(Mod49Keys.ORDER[i])
		var cfg := _cfg(off)
		var feint_on := not Mod49Keys.FEINT in off
		var r := _run(cfg, "feint", EVENTS)
		var choice := "feint"
		if not feint_on:
			t.eq(Mod49Fight.choose(_st(), cfg, "feint")["why"], Mod49Fight.X_CHOICE, "%s：假退不在选项" % str(off))
			choice = "plain"
		t.check(bool(r["fix"]["ok"]), "%s：普通开战 / 假退都能开场" % str(off))
		var hide := 0 if Mod49Keys.HIDE in off else 20
		var layers := 1 if Mod49Keys.LIGHT in off else 5
		t.eq([String(r["fix"]["res"]["choice"]), int(r["fix"]["res"]["hide"]), int(r["fix"]["res"]["layers"])], [choice, hide, layers], "%s：方案、常驻、层" % str(off))
		var draws := 0
		var regain := 0
		for x in r["rows"]:
			draws += int(x["draws"])
			regain += int(x["stamina"])
		var lean := not Mod49Keys.LEAN in off
		t.eq(draws, 0 if feint_on else 2, "%s：取样次数" % str(off))
		t.eq(regain, (6 if feint_on else 0) if lean else 0, "%s：回耐（普通开战 99 都没闪过）" % str(off))
		seen[str(off)] = int(r["fix"]["res"]["pct"])
	t.eq(seen.size(), 16, "16 组各跑一次")
	t.eq([seen[str([Mod49Keys.HIDE])], seen[str([Mod49Keys.LIGHT])]], [25, 25], "两种 25%：关躲藏（五层无常驻）/ 关轻步（一层有常驻）")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-49 A1 · 换货、改方案、改键、换场拒旧确认；普通开战总能另选；无牌；锁定后不再固定")
	if _absent(t):
		return
	var cfg := _cfg()
	var st: Dictionary = Mod49Fight.choose(_st(), cfg, "feint")["st"]
	var tk := Mod49Fight.ticket(st, cfg)
	var moved := st.duplicate(true)
	moved["bag"] = T.toggle(moved["bag"], T.U_B)["state"]
	var a := Mod49Fight.fix(moved, cfg, tk)
	t.eq(a["why"], Mod49Fight.X_STALE, "换货（卸下 B）：旧确认拒")
	t.eq(var_to_str(a["st"]), var_to_str(moved), "不写")
	var plain: Dictionary = Mod49Fight.choose(st, cfg, "plain")["st"]
	t.eq(Mod49Fight.fix(plain, cfg, tk)["why"], Mod49Fight.X_STALE, "改方案（假退 → 普通）：旧确认拒")
	t.check(bool(Mod49Fight.fix(plain, cfg, Mod49Fight.ticket(plain, cfg))["ok"]), "按新方案确认：普通开战")
	var nofeint := _cfg([Mod49Keys.FEINT])
	t.eq(Mod49Fight.fix(st, nofeint, tk)["why"], "mod34:feint_off", "显示后关假退：拒（不改成普通开战）")
	t.eq(Mod49Fight.fix(st, _cfg([Mod49Keys.HIDE]), tk)["why"], Mod49Fight.X_STALE, "显示后关躲藏：拒（开场变了）")
	var other := st.duplicate(true)
	other["scene"] = 2
	t.eq(Mod49Fight.fix(other, cfg, tk)["why"], Mod49Fight.X_STALE, "换场：拒")
	var noc := _st({"feint": false, "lean": 1, "hide": true, "light": 4})
	t.eq(Mod49Fight.options(noc, cfg), ["plain"], "无牌：只有普通开战")
	t.eq(Mod49Fight.choose(noc, cfg, "feint")["why"], Mod49Fight.X_CHOICE, "无牌选假退：拒")
	var nc := _run(cfg, "plain", EVENTS, {"feint": false, "lean": 0, "hide": false, "light": 0})
	t.eq([int(nc["fix"]["res"]["hide"]), int(nc["fix"]["res"]["layers"]), int(nc["fix"]["res"]["pct"])], [0, 1, 5], "什么牌都没有：一层 5%")
	var ok := Mod49Fight.fix(st, cfg, tk)
	t.check(bool(ok["ok"]), "原单原样确认：成")
	t.eq(Mod49Fight.fix(ok["st"], cfg, Mod49Fight.ticket(ok["st"], cfg))["why"], Mod49Fight.X_LOCKED, "锁定后再固定：拒")


static func run_events(t: TestCase) -> void:
	t.begin("MOD-49 A1 · 战中一份状态：重复事件回原回执；两次读回后改键不回写已锁的一场；下一场重读")
	if _absent(t):
		return
	var cfg := _cfg()
	var r := _run(cfg, "feint", [EVENTS[0], EVENTS[1]])
	var st: Dictionary = r["st"]
	var again := Mod49Fight.send(st, EVENTS[1])
	t.check(bool(again["res"].get("replay", false)), "B 重发：回原回执")
	t.eq(var_to_str(again["st"]["fight"]), var_to_str(st["fight"]), "不再耗必闪、不再回耐")
	var back := Mod49Run.round_trip(st, cfg)
	back = Mod49Run.round_trip(back[0], back[1])
	t.eq(var_to_str(back[0]), var_to_str(st), "两次读回：一场原样（格子、整数不变）")
	var changed := _cfg([Mod49Keys.LEAN, Mod49Keys.HIDE])
	var s2: Dictionary = back[0]
	for ev in [EVENTS[2], EVENTS[3]]:
		s2 = Mod49Fight.send(s2, ev)["st"]
	var s1: Dictionary = st
	for ev in [EVENTS[2], EVENTS[3]]:
		s1 = Mod49Fight.send(s1, ev)["st"]
	t.eq(var_to_str(s2["fight"]), var_to_str(s1["fight"]), "读回改键后继续：与不中断一致（借势照回，必闪照用）")
	t.eq(int(s2["locked"]["hide"]), 20, "锁定快照不变")
	var nx := Mod49Fight.next_scene(s2)
	var f2 := Mod49Fight.fix(Mod49Fight.choose(nx, changed, "feint")["st"], changed, Mod49Fight.ticket(Mod49Fight.choose(nx, changed, "feint")["st"], changed))
	t.eq([int(f2["res"]["hide"]), int(f2["res"]["lean"]), int(f2["res"]["pct"])], [0, 0, 25], "下一场按新键：常驻 0、借势 0、25%")
