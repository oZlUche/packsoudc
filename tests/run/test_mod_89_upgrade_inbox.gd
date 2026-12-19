## MOD-89 战中升级机会延后到背包领取（[Mod89Config] [Mod89Inbox] [Mod89Run]），在 L2-14 原账本、原七牌服务与 MOD-31 上跑：
## 选物、整理、强制应战、开战、求饶只记机会，不耗行动、不预发牌；同一机会跨阶段重复到达只记一笔；两笔交错按到达顺序；
## 领取时按当下资格与 MOD-31 开关；已揭晓不重抽；确认或跳过一次才出队；写入失败与重试；关接口不删旧机会、不改普通升级与休息；存读两轮。
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")
const I := preload("res://core/run/mod_89/mod89_inbox.gd")


static func on() -> Mod89Config:
	return Mod89Config.from({})


static func all31() -> Mod31Config:
	return Mod31Config.from({})


static func _ev(opp: String, phase: String, source: String = "lv") -> Dictionary:
	return {"save": "S1", "trip": "R1", "source": source, "opp": opp, "phase": phase}


## 一趟里依次走到 选物 → 整理 → 回页 → 强制应战 → 开战 → 求饶 → 结清，每段的账本
static func _stages() -> Dictionary:
	var p := P.open()
	var out := {}
	p.enter("E1")
	p.confirm(L.A_STEAL)
	out[I.P_PICK] = p.s
	p.take()
	out[I.P_TIDY] = p.s
	p.tidy()
	p.confirm(L.A_SLIP)
	p.enter("E2")
	p.confirm(L.A_STEAL)
	out[I.P_FORCED] = p.s
	p.confirm(L.A_FIGHT)
	out[I.P_BATTLE] = p.s
	p.lost()
	out[I.P_BEG] = p.s
	p.ransom_done()
	out[I.P_BAG] = p.s
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-89 · 配置：未写开；false 关；非布尔只停本项；MOD-31 不在 = absent；未知键留")
	t.check(Mod89Config.present(), "MOD-31 与原账本在")
	t.eq([on().on(), on().why(), on().source], [true, "", "default"], "默认开")
	var c := Mod89Config.from({"upgrade.inbox": false})
	t.eq([c.on(), c.why()], [false, "disabled"], "false 关")
	c = Mod89Config.from({"upgrade.inbox": 1, "zz": 2})
	t.eq([c.on(), c.why(), c.source, c.unknown], [false, "invalid", "invalid", {"zz": 2}], "坏值只停本项，未知键留")
	t.eq(Mod89Config.from({}, false).why(), "absent", "MOD-31 不在")


static func run_locked(t: TestCase) -> void:
	t.begin("MOD-89 · 选物、整理、强制应战、开战、求饶：只记机会，账本一字不动；锁内领取拒绝且不写")
	var st := _stages()
	t.eq([L.stage(st[I.P_PICK]), L.stage(st[I.P_TIDY]), L.stage(st[I.P_FORCED]), L.stage(st[I.P_BATTLE]), L.stage(st[I.P_BEG])],
		[L.ST_PICK, L.ST_TIDY, L.ST_FORCED, L.ST_DONE, L.ST_RANSOM], "真实账本走到五个锁定段")
	for ph in [I.P_PICK, I.P_TIDY, I.P_FORCED, I.P_BATTLE, I.P_BEG]:
		var s: Dictionary = st[ph]
		var keep := JSON.stringify(s)
		var a := I.arrive(I.fresh(), on(), _ev("o1", ph))
		t.eq([a["ok"], I.waiting(a["inbox"]), a["row"]["phase"]], [true, 1, ph], "%s：记进待领" % ph)
		var o := I.open_up(s, all31(), a["inbox"], on(), ph, P.open().ctx())
		t.eq([o["ok"], o["why"], JSON.stringify(o["state"]), JSON.stringify(o["inbox"])], [false, I.X_LOCKED, keep, JSON.stringify(a["inbox"])], "%s：锁内不供选、不写" % ph)
		var o2 := I.open_up(s, all31(), a["inbox"], on(), I.P_BAG, P.open().ctx())
		t.eq(o2["why"], I.X_LOCKED, "%s：账本还在这一段，叫背包也不开" % ph)
		t.eq([int(s["ups_opened"]), (s["ups"] as Dictionary).size()], [0, 0], "%s：没有预发牌" % ph)
	var left := Vector2i(int(st[I.P_BEG]["left"]), int(st[I.P_BEG]["cap"]))
	var bag: Dictionary = st[I.P_BAG]
	var ib := I.fresh()
	for ph in [I.P_PICK, I.P_TIDY, I.P_FORCED, I.P_BATTLE, I.P_BEG]:
		ib = I.arrive(ib, on(), _ev(ph, ph))["inbox"]
	t.eq(Vector2i(int(bag["left"]), int(bag["cap"])), left, "整段记机会：行动次数只随原行动变")
	var o3 := I.open_up(bag, all31(), ib, on(), I.P_BAG, P.open().ctx())
	t.eq([o3["ok"], o3["row"]["opp"], int(o3["state"]["left"])], [true, I.P_PICK, int(bag["left"])], "结清回背包：按到达顺序领第一笔，不耗行动")


static func run_dedupe(t: TestCase) -> void:
	t.begin("MOD-89 · 去重：同一机会跨阶段重复到达只记一笔；存档、趟、来源、机会号任一不同就是另一笔")
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("o1", I.P_PICK))["inbox"]
	var keep := JSON.stringify(ib)
	for ph in [I.P_TIDY, I.P_BATTLE, I.P_BAG]:
		var a := I.arrive(ib, on(), _ev("o1", ph))
		t.eq([a["ok"], a["why"], JSON.stringify(a["inbox"]), a["row"]["phase"]], [false, I.X_DUP, keep, I.P_PICK], "%s 再到：dup，队不变" % ph)
	var n := 1
	for ev in [{"save": "S2", "trip": "R1", "source": "lv", "opp": "o1"}, {"save": "S1", "trip": "R2", "source": "lv", "opp": "o1"},
			{"save": "S1", "trip": "R1", "source": "elite", "opp": "o1"}, {"save": "S1", "trip": "R1", "source": "lv", "opp": "o2"}]:
		var e: Dictionary = ev.duplicate()
		e["phase"] = I.P_BAG
		ib = I.arrive(ib, on(), e)["inbox"]
		n += 1
	t.eq(I.waiting(ib), n, "四个字段各不同：各一笔")
	t.eq(I.arrive(ib, on(), {"save": "S1", "trip": "R1", "source": "lv", "opp": "", "phase": I.P_BAG})["why"], I.X_BAD, "缺机会号：bad")
	t.eq(I.arrive(ib, on(), {"save": "S1", "trip": "R1", "source": "lv", "opp": "o9", "phase": "menu"})["why"], I.X_BAD, "不认识的阶段：bad")


static func run_order(t: TestCase) -> void:
	t.begin("MOD-89 · 两笔交错：按到达顺序逐笔领；不是队首拒；确认或跳过一次才出队")
	var p := P.open()
	var ctx := p.ctx()
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("A", I.P_BATTLE))["inbox"]
	ib = I.arrive(ib, on(), _ev("B", I.P_BEG))["inbox"]
	ib = I.arrive(ib, on(), _ev("A", I.P_BAG))["inbox"]
	var s := p.s
	var a_id := I.id_of(_ev("A", ""))
	var b_id := I.id_of(_ev("B", ""))
	t.eq(I.pick(s, all31(), ib, on(), I.P_BAG, b_id, C.C_SEE, "rB")["why"], I.X_ORDER, "B 不是队首")
	t.eq(I.pick(s, all31(), ib, on(), I.P_BAG, a_id, C.C_SEE, "rA")["why"], I.X_NOT_OFFERED, "A 还没开")
	var o := I.open_up(s, all31(), ib, on(), I.P_BAG, ctx)
	t.eq([o["row"]["id"], o["row"]["state"], I.waiting(o["inbox"])], [a_id, I.R_OFFERED, 2], "先开 A；供选中不出队")
	var want := Mod31Ledger.open_up(s, all31(), I.up_id(o["row"]), ctx)
	t.eq(JSON.stringify(o["res"]), JSON.stringify(want["res"]), "供选与直接调 MOD-31 逐字一致")
	var again := I.open_up(o["state"], all31(), o["inbox"], on(), I.P_BAG, ctx)
	t.eq([again["res"]["offer"], bool(again["res"]["replay"]), int(again["state"]["ups_opened"])], [o["res"]["offer"], true, 1], "再开：原记录，不重抽")
	var pk := I.pick(o["state"], all31(), o["inbox"], on(), I.P_BAG, a_id, C.C_SEE, "rA", ctx)
	t.eq([pk["ok"], pk["row"]["end"], I.waiting(pk["inbox"]), C.copies(pk["state"], C.C_SEE)], [true, "picked", 1, 1], "确认 A：出队，得一份看破")
	t.eq(I.head(pk["inbox"])["id"], b_id, "队首换 B")
	var ob := I.open_up(pk["state"], all31(), pk["inbox"], on(), I.P_BAG, ctx)
	var sk := I.skip(ob["state"], ob["inbox"], on(), I.P_BAG, b_id)
	t.eq([sk["ok"], sk["row"]["end"], I.waiting(sk["inbox"]), I.head(sk["inbox"])], [true, "skipped", 0, {}], "跳过 B：出队，空")
	t.eq(I.open_up(sk["state"], all31(), sk["inbox"], on(), I.P_BAG, ctx)["why"], I.X_EMPTY, "队空")
	t.eq(I.skip(sk["state"], sk["inbox"], on(), I.P_BAG, b_id)["why"], I.X_DONE, "已出队的再跳过：拒")


static func run_eligibility(t: TestCase) -> void:
	t.begin("MOD-89 · 领取时按当下资格：锁内到达、回包前实付或切 MOD-31 键，供选按领取那一刻")
	var p := P.open()
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("A", I.P_BATTLE))["inbox"]
	var at_arrival: Array = Mod31Ledger.open_up(p.s, all31(), "probe", p.ctx())["res"]["offer"]
	t.check(not (at_arrival as Array).has(C.C_KEEP), "到达时还没实付：那时开不会有留一手")
	p.enter("E2")
	p.confirm(L.A_AMBUSH)
	p.won()
	var o := I.open_up(p.s, all31(), ib, on(), I.P_BAG, p.ctx())
	t.check((o["res"]["offer"] as Array).has(C.C_KEEP), "回包时已实付：有留一手")
	var off := Mod31Config.without([Mod31Keys.SCURRY])
	var ib2: Dictionary = I.arrive(I.fresh(), on(), _ev("B", I.P_TIDY))["inbox"]
	var o2 := I.open_up(p.s, off, ib2, on(), I.P_BAG, p.ctx())
	t.eq([(o2["res"]["offer"] as Array).has(C.C_SCURRY), o2["res"]["off"].has(C.C_SCURRY)], [false, true], "回包前关游走：供选按当下开关")
	t.eq(I.pick(o2["state"], off, o2["inbox"], on(), I.P_BAG, I.id_of(_ev("B", "")), C.C_SCURRY, "r1", p.ctx())["why"], "disabled", "关着的牌选不了")
	var r := I.pick(o2["state"], all31(), o2["inbox"], on(), I.P_BAG, I.id_of(_ev("B", "")), C.C_SCURRY, "r1", p.ctx())
	t.eq([r["ok"], r["row"]["end"], C.copies(r["state"], C.C_SCURRY)], [true, "picked", 1], "领取中重开游走：照 MOD-31（原始供选不动，按当下开关过滤）可选")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-89 · 提交失败与重试：写入失败账本与队都不变；同请求重发成功；成功后再发回原结果、队不变")
	var p := P.open()
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("A", I.P_PICK))["inbox"]
	var id := I.id_of(_ev("A", ""))
	var o := I.open_up(p.s, all31(), ib, on(), I.P_BAG, p.ctx())
	var keep := [JSON.stringify(o["state"]), JSON.stringify(o["inbox"])]
	var bad := I.pick(o["state"], all31(), o["inbox"], on(), I.P_BAG, id, C.C_SEIZE, "r1", p.ctx(), false)
	t.eq([bad["ok"], bad["why"], JSON.stringify(bad["state"]), JSON.stringify(bad["inbox"])], [false, I.X_WRITE, keep[0], keep[1]], "失败：都不变")
	var good := I.pick(o["state"], all31(), o["inbox"], on(), I.P_BAG, id, C.C_SEIZE, "r1", p.ctx())
	t.eq([good["ok"], C.copies(good["state"], C.C_SEIZE), I.waiting(good["inbox"])], [true, 1, 0], "重试成功：一份，出队")
	var re := I.pick(good["state"], all31(), good["inbox"], on(), I.P_BAG, id, C.C_SEIZE, "r1", p.ctx())
	t.eq([re["ok"], bool(re["res"]["replay"]), C.copies(re["state"], C.C_SEIZE), JSON.stringify(re["inbox"])], [true, true, 1, JSON.stringify(good["inbox"])], "同请求再发：原结果，不加份、队不变")
	t.eq(I.pick(good["state"], all31(), good["inbox"], on(), I.P_BAG, id, C.C_SEE, "r2", p.ctx())["why"], I.X_DONE, "另一请求：已出队")
	var o2 := I.open_up(p.s, all31(), I.arrive(I.fresh(), on(), _ev("B", I.P_BEG))["inbox"], on(), I.P_BAG, p.ctx())
	var bid := I.id_of(_ev("B", ""))
	var sbad := I.skip(o2["state"], o2["inbox"], on(), I.P_BAG, bid, false)
	t.eq([sbad["why"], I.waiting(sbad["inbox"])], [I.X_WRITE, 1], "跳过写入失败：仍在队")
	t.eq(I.skip(o2["state"], o2["inbox"], on(), I.P_BAG, bid)["row"]["end"], "skipped", "重试跳过成功")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-89 · 关接口：新机会不收、旧机会不删、暂不能领；普通背包升级与休息照原；重开后照旧按顺序领")
	var p := P.open()
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("A", I.P_FORCED))["inbox"]
	for raw in [{"upgrade.inbox": false}, {"upgrade.inbox": "no"}]:
		var c := Mod89Config.from(raw)
		var a := I.arrive(ib, c, _ev("B", I.P_BAG))
		t.eq([a["ok"], a["why"], JSON.stringify(a["inbox"])], [false, c.why(), JSON.stringify(ib)], "%s：新机会不收，旧的在" % c.why())
		t.eq(I.open_up(p.s, all31(), ib, c, I.P_BAG, p.ctx())["why"], c.why(), "%s：旧机会暂不能领" % c.why())
	var lv := Mod31Ledger.open_up(p.s, all31(), "R1:lv2:1", p.ctx())
	t.eq(JSON.stringify(lv), JSON.stringify(Mod31Ledger.open_up(p.s, all31(), "R1:lv2:1", p.ctx())), "普通升级照 MOD-31")
	var s2: Dictionary = Mod31Ledger.pick(lv["state"], all31(), "R1:lv2:1", C.C_SEE, "q", p.ctx())["state"]
	var o := I.open_up(s2, all31(), ib, on(), I.P_BAG, p.ctx())
	t.eq([o["ok"], int(o["state"]["ups_opened"]), (o["state"]["up_order"] as Array)], [true, 2, ["R1:lv2:1", I.up_id(I.head(ib))]], "重开：旧机会照领，排在普通升级之后")
	var rest := Mod31Ledger.rest(o["state"], all31(), Mod31Ledger.fresh_rec(), "rest:1")
	t.eq([rest["ok"], int(rest["state"]["left"])], [true, 3], "休息照原（满额不加）")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-89 · 存读两轮：供选中读回不重抽，队、顺序、开关原样；旧档无 mod89 = 开、队空")
	var p := P.open()
	var ib: Dictionary = I.arrive(I.fresh(), on(), _ev("A", I.P_PICK))["inbox"]
	ib = I.arrive(ib, on(), _ev("B", I.P_BATTLE))["inbox"]
	var cfg := Mod89Config.from({"upgrade.inbox": true, "zz": 3})
	var o := I.open_up(p.s, all31(), ib, cfg, I.P_BAG, p.ctx())
	var cur := [o["state"], all31(), Mod31Ledger.fresh_rec(), o["inbox"], cfg]
	for i in 2:
		cur = Mod89Run.round_trip(cur[0], cur[1], cur[2], cur[3], cur[4])
		var again := I.open_up(cur[0], cur[1], cur[3], cur[4], I.P_BAG, p.ctx())
		t.eq([again["res"]["offer"], int(again["state"]["ups_opened"]), I.waiting(cur[3]), int((cur[4] as Mod89Config).unknown["zz"]), (cur[4] as Mod89Config).source],
			[o["res"]["offer"], 1, 2, 3, "key"], "第 %d 轮：供选原样、未重抽" % (i + 1))
	var a_id := I.id_of(_ev("A", ""))
	var pk := I.pick(cur[0], cur[1], cur[3], cur[4], I.P_BAG, a_id, C.C_MOMENTUM, "r1", p.ctx())
	t.eq([pk["ok"], I.head(pk["inbox"])["opp"]], [true, "B"], "读回后照常确认、下一笔是 B")
	var old := Mod89Run.restore(JSON.parse_string(JSON.stringify(Mod31Run.save(p.s, all31(), Mod31Ledger.fresh_rec()))))
	t.eq([(old[4] as Mod89Config).on(), (old[4] as Mod89Config).source, I.waiting(old[3])], [true, "missing", 0], "旧档：开、missing、队空")
