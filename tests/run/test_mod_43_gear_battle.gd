## MOD-43 鉴宝换装到开战快照（[Mod43Config] [Mod43Desk] [Mod43Run]），全部在 L2-12 一份预查演练上跑。
## 本支不含 MOD-22：只核不在时只拒不写；配套副本（#1857 71981b93b 的 core/run/mod_22/）在时跑全部：
## 一份状态（预查与看板同源，看板不改动作数）、T32 四态、换丙后关预查不入集合与重开恢复、旧意图（存档、章节、
## 同动作数不同布局、实例、键）、关鉴定收尾一次与待选限制、四键 16 组开战、开战号按趟与场次锁定、两次读回。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")

const C := Mod43Keys.CHECK
const AP := Mod43Keys.APPRAISE
const S := Mod43Keys.SHIELD
const D := Mod43Keys.HIT


static func _cfg(off: Array) -> Mod43Config:
	return Mod43Config.without(off)


static func _fresh(save: String = "S1") -> Dictionary:
	return Mod43Desk.fresh(save, T.CARDS, {"cat": "numeric"})


static func _uid(st: Dictionary, key: String) -> int:
	return (st["p"] as P07AppraiserCheckPractice).uid_of(key)


static func _sp(st: Dictionary, cfg: Mod43Config) -> Array:
	var l := Mod43Desk.look(st, cfg)
	return [int(l["shield"]), int(l["pct"])]


## T32 四态，经本层意图；[param stop] 停在第几态（1～4）
static func _to(stop: int, cfg: Mod43Config, save: String = "S1") -> Dictionary:
	var st := _fresh(save)
	var p: P07AppraiserCheckPractice = st["p"]
	for key in ["sw_a", "sw_b", "mail"]:
		Mod43Desk.act(st, cfg, "check", [_uid(st, key), [0]])
	if stop >= 2:
		p.process(_uid(st, T.OLD))
	if stop >= 3:
		p.next_chapter()
		Mod43Desk.act(st, cfg, "unwear", [_uid(st, T.OLD)])
		Mod43Desk.act(st, cfg, "wear", [_uid(st, T.NEW)])
	if stop >= 4:
		Mod43Desk.act(st, cfg, "check", [_uid(st, T.NEW), [0]])
	return st


static func _absent(t: TestCase) -> bool:
	if Mod43Keys.m22_present():
		return false
	t.eq(Mod43Desk.act(_fresh(), _cfg([]), "check", [1, [0]]), Mod43Keys.WHY_ABSENT, "MOD-22 不在：意图拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-43 · MOD-22 不在：只拒不写")
	if Mod43Keys.m22_present():
		t.check(Mod43Config.from({}).have22, "配套副本在：读到 MOD-22")
		return
	var st := _fresh()
	var before := JSON.stringify((st["p"] as P07AppraiserCheckPractice).to_dict())
	var cfg := _cfg([])
	t.eq([cfg.on(C), cfg.why(AP), cfg.on(S), cfg.on(D)], [false, Mod43Keys.WHY_ABSENT, true, true], "预查 / 鉴定不在，盾与直伤照 MOD-40")
	t.eq(Mod43Desk.act(st, cfg, "wear", [1]), Mod43Keys.WHY_ABSENT, "意图：拒")
	t.eq(JSON.stringify((st["p"] as P07AppraiserCheckPractice).to_dict()), before, "演练一字不动")


static func run_config(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · 四键：默认开；坏值只停本项；开发覆盖只收紧；读回一致")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod43Config.from({C: 1, S: "x", "zz": 1})
	t.eq([bad.why(C), bad.on(AP), bad.why(S), bad.on(D)], ["bad_value", true, "invalid", true], "坏值只停本项")
	t.eq(Mod43Config.from({}, {AP: false}).why(AP), "dev_off", "开发覆盖收紧鉴定")
	t.eq(Mod43Config.from_dict(bad.to_dict()).off_keys(), [C, S] as Array[String], "读回一致")


static func run_one_state(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A1 一份状态：MOD-22 预查与 MOD-40 看板同一个演练；看板与回看不改动作数")
	var cfg := _cfg([])
	var st := _fresh()
	var p: P07AppraiserCheckPractice = st["p"]
	var G: Variant = Mod43Keys.m22_gate()
	t.eq(Mod43Desk.act(st, cfg, "check", [_uid(st, "sw_a"), [0]]), "", "经本层预查")
	t.check(st["p"] == p, "还是同一个演练")
	t.eq([(G.facts(p) as Dictionary)["acts"], Mod43Desk.look(st, cfg)["checks"]], [p.acts.size(), 1], "MOD-22 读数与看板同源")
	var n := p.acts.size()
	Mod43Desk.look(st, cfg)
	Mod43Desk.check_look(st, cfg, _uid(st, "sw_b"), [0])
	Mod43Desk.check_look(st, _cfg([C]), _uid(st, "sw_b"), [0])
	t.eq(p.acts.size(), n, "看板、回看（开 / 关）都不写动作")
	t.eq(Mod43Desk.check_look(st, _cfg([C]), _uid(st, "sw_b"), [0])["why"], "mod22:check_off", "关预查的回看：标关，原件记录照读")


static func run_t32(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A2 T32 四态：9/6、9/4、6/4、9/6")
	var want := [[9, 6], [9, 4], [6, 4], [9, 6]]
	for i in 4:
		var st := _to(i + 1, _cfg([]))
		t.eq(_sp(st, _cfg([])), want[i], "第 %d 态" % (i + 1))
		t.eq(_sp(st, _cfg([])), [int((st["p"] as P07AppraiserCheckPractice).plan()["shield"]), int((st["p"] as P07AppraiserCheckPractice).plan()["pct"])], "第 %d 态 = 原 plan" % (i + 1))


static func run_swap_off(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A2 换丙后关预查：丙不能凭同名或旧面板入集合，重开后合法预查才恢复")
	var on := _cfg([])
	var off := _cfg([C])
	var st := _to(3, on)
	var p: P07AppraiserCheckPractice = st["p"]
	var old := Mod43Desk.intent(st, on, "check", [_uid(st, T.NEW), [0]])
	var n := p.acts.size()
	t.eq([Mod43Desk.act(st, off, "check", [_uid(st, T.NEW), [0]]), p.acts.size(), (p.record["checks"] as Array).size()], ["mod22:check_off", n, 3], "关后新查：拒，不写")
	t.eq(Mod43Desk.submit(st, off, old)["why"], Mod43Desk.X_STALE, "开着时的旧意图：拒")
	var l := Mod43Desk.look(st, off)
	var c_inst := int(l["inst"].get(_uid(st, T.NEW), -1))
	t.eq([l["shield"], l["pct"], (l["p1"]["rows"] as Array).has(_uid(st, T.NEW)), (l["p3"]["rows"] as Array).has(_uid(st, T.NEW))], [6, 4, false, false], "丙不入集合（甲的记录不传给同名丙）")
	t.check(c_inst > 0, "丙有自己的实例号 %d" % c_inst)
	t.eq(Mod43Desk.act(st, on, "check", [_uid(st, T.NEW), [0]]), "", "重开后预查丙")
	t.eq(_sp(st, on), [9, 6], "恢复 9/6")


static func run_stale(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A1 旧意图：存档、章节、同动作数不同布局、在身实例、有效键")
	var cfg := _cfg([])
	var base := _to(2, cfg)
	var bp: P07AppraiserCheckPractice = base["p"]
	var a := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict(bp.to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	var b := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict(bp.to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	(a["p"] as P07AppraiserCheckPractice).unequip(_uid(a, "mail"))
	(b["p"] as P07AppraiserCheckPractice).set_layout("inner")
	var it := Mod43Desk.intent(a, cfg, "unwear", [_uid(a, "sw_b")])
	t.eq([(a["p"] as P07AppraiserCheckPractice).acts.size() == (b["p"] as P07AppraiserCheckPractice).acts.size(),
		Mod40Gear.stamp(a["p"], cfg.gear) == Mod40Gear.stamp(b["p"], cfg.gear)], [true, true], "两份动作数相同，MOD-40 的戳分不开")
	var before := JSON.stringify((b["p"] as P07AppraiserCheckPractice).to_dict())
	var r := Mod43Desk.submit(b, cfg, it)
	t.eq([r["why"], (r["fresh"] as Dictionary).has("stamp"), JSON.stringify((b["p"] as P07AppraiserCheckPractice).to_dict()) == before], [Mod43Desk.X_STALE, true, true], "不同布局（同动作数）：拒，附新看板，不写")
	var other := {"save": "S2", "p": P07AppraiserCheckPractice.from_dict((a["p"] as P07AppraiserCheckPractice).to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	t.eq(Mod43Desk.submit(other, cfg, it)["why"], Mod43Desk.X_STALE, "另一份存档（演练逐字相同）：拒")
	t.eq(Mod43Desk.submit(a, _cfg([S]), it)["why"], Mod43Desk.X_STALE, "有效键变了：拒")
	var ch := {"save": "S1", "p": P07AppraiserCheckPractice.from_dict((a["p"] as P07AppraiserCheckPractice).to_dict()), "rec": Mod40Gear.fresh_rec(), "scene": 1}
	(ch["p"] as P07AppraiserCheckPractice).record["chapter"] = 2
	t.eq(Mod43Desk.submit(ch, cfg, it)["why"], Mod43Desk.X_STALE, "换章：拒")
	t.eq(Mod43Desk.submit(a, cfg, it)["why"], "", "原样：成")


static func run_appraise(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A1 关鉴定：新鉴定拒；已揭晓的原槽仍收尾一次；待选限制照原")
	var on := _cfg([])
	var st := _to(1, on)
	var p: P07AppraiserCheckPractice = st["p"]
	t.eq(Mod43Desk.act(st, _cfg([AP]), "appraise", [_uid(st, "sw_b"), 0]), "mod22:appraise_off", "关鉴定：新鉴定拒")
	t.eq(Mod43Desk.act(st, on, "appraise", [_uid(st, "sw_b"), 0]), "", "开着揭晓")
	t.eq([Mod43Desk.act(st, on, "check", [_uid(st, "sw_c"), [0]]), Mod43Desk.act(st, on, "unwear", [_uid(st, "sw_b")])], ["pending", "pending"], "待选中：预查、换装都等收尾")
	var n := p.acts.size()
	Mod43Desk.look(st, on)
	t.eq(p.acts.size(), n, "待选中读看板不写")
	t.eq(Mod43Desk.act(st, _cfg([AP]), "appraise_take", [-1]), "", "关鉴定后原槽收尾一次（保留原件）")
	t.eq(Mod43Desk.act(st, _cfg([AP]), "appraise_take", [-1]) != "", true, "不能再收尾一次")


static func run_matrix(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A2 四键 16 组：有效实例、盾授予与实吸收、直伤增量、预查次数")
	for mask in 16:
		var off: Array = []
		for i in 4:
			if mask & (1 << i):
				off.append(Mod43Keys.ORDER[i])
		var cfg := _cfg(off)
		var st := _to(4, cfg)
		Mod43Desk.act(st, cfg, "appraise", [_uid(st, "sw_b"), 0])
		Mod43Desk.act(st, cfg, "appraise_take", [-1])
		var f := Mod43Desk.fight(st, cfg)
		var chk := not C in off
		var sh := chk and not S in off
		var hit := chk and not D in off
		t.eq([f["checks"], int(f["granted"]) > 0, int(f["absorbed"]) > 0, int(f["pct"]) > 0, int(f["boosted"]) > 0,
			int(f["dealt_with"]) > int(f["dealt_plain"]), bool(((st["p"] as P07AppraiserCheckPractice).record["appraise"] as Dictionary).get("used", false))],
			[4 if chk else 0, sh, sh, hit, hit, hit, not AP in off], "关 %s" % [off])


static func run_fight_lock(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · A2 开战号：本趟 + 场次；重复确认、读回不重算；下一场读新配置")
	var on := _cfg([])
	var st := _to(4, on)
	var f1 := Mod43Desk.fight(st, on)
	t.eq([f1["id"], f1["scene"], f1["granted"], f1["pct"]], [Mod43Desk.fight_id(st, 1), 1, 9, 6], "第一场：9 / 6%")
	var again := Mod43Desk.fight(st, _cfg([S, D]), 1)
	t.eq([again["replay"], again["granted"], again["pct"], again["dealt_with"]], [true, 9, 6, f1["dealt_with"]], "同号：锁定结果，不按新键重算")
	var f2 := Mod43Desk.fight(st, _cfg([S]))
	t.eq([f2["scene"], f2["granted"], f2["absorbed"], f2["pct"], f2["replay"]], [2, 0, 0, 6, false], "下一场：按新配置（关盾）")
	var back := Mod43Run.round_trip(st, on)
	back = Mod43Run.round_trip(back[0], back[1])
	var r1 := Mod43Desk.fight(back[0], _cfg([D]), 1)
	t.eq([r1["replay"], r1["pct"], (back[0] as Dictionary)["scene"]], [true, 6, 3], "两次读回后同号：锁定结果；下一场次 3")
	var other := _to(4, on, "S2")
	t.check(Mod43Desk.fight_id(other, 1) != Mod43Desk.fight_id(st, 1), "另一存档的第一场号不同")


static func run_save(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-43 · 两次读回：演练、存档号、四键（含坏值）；旧档默认")
	var cfg := Mod43Config.from({S: 2, AP: false})
	var st := _to(4, cfg)
	var got := Mod43Run.round_trip(st, cfg)
	got = Mod43Run.round_trip(got[0], got[1])
	t.eq([JSON.stringify((got[0]["p"] as P07AppraiserCheckPractice).to_dict()) == JSON.stringify((st["p"] as P07AppraiserCheckPractice).to_dict()),
		got[0]["save"], (got[1] as Mod43Config).off_keys(), Mod43Desk.stamp(got[0], got[1]) == Mod43Desk.stamp(st, cfg)],
		[true, "S1", [AP, S] as Array[String], true], "读回一致，读回前的意图仍有效")
	var old := Mod43Run.save(st, cfg)
	old.erase(Mod43Run.KEY)
	t.eq((Mod43Run.restore(old, "S9")[1] as Mod43Config).off_keys(), [] as Array[String], "旧档：四键默认")
