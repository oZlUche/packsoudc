## MOD-30 固定战点四个行动的开关（[Mod30Config] [Mod30Choice] [Mod30Run]），全部在 L2-13 原选单与原演练上跑：
## 默认全开与原选单逐字一致；总开关关着整页旧版；逃跑 / 偷取 / 偷袭 / 假退各关一项只拿掉这一项，其他行、原因、费用不变；
## 七类遭遇 × 两种角色逐类核；关偷取不清已偷事实，关逃跑不动共享余量；显示与提交双复核，过期拒绝不改选；
## 已付选物与整理照收尾，回页再过滤；同请求重发回原结果；重入同敌、隐藏掉落；两次存读。
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const LANDS := 20261216
const CARDS := ["01S4", "01S5"]


static func _cfg(off: Array) -> Mod30Config:
	return Mod30Config.without(off)


static func _on(d: Dictionary) -> Dictionary:
	var s := d.duplicate(true)
	s["on"] = true
	return s


static func _ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r["id"]))


## 一组对照快照：七类 × 安德烈乌斯 / 马库斯 × 阶段 × 已偷 / 零余量 / 不能开战 / 已知空
static func _snaps() -> Array:
	var out: Array = []
	for kind in R.KINDS:
		for role in ["andreus", "marcus"]:
			var base := {"kind": kind, "role": role, "has_skill": role == "andreus", "cards": CARDS}
			out.append(base)
			for extra in [{"stolen": 1, "cells": 2}, {"left": 0}, {"fight_why": "no_weapon"}, {"known_empty": true},
					{"stage": R.ST_PICK}, {"stage": R.ST_TIDY}, {"stage": R.ST_BACK, "stolen": 1}, {"stage": R.ST_FORCED},
					{"stage": R.ST_DONE}, {"stolen": 1, "left": 0}, {"enemy_hands": 2, "tread": 1, "insight": 1}]:
				var s: Dictionary = base.duplicate(true)
				s.merge(extra, true)
				out.append(s)
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-30 · 配置：未设置全开；false 关；非布尔只停本项；原选单不在全关；未知键留")
	t.check(Mod30Keys.present(), "L2-13：原选单在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod30Config.from({"action.steal": false, "action.feint": 1, "zz": true})
	t.eq([c.off_keys(), c.reasons[Mod30Keys.FEINT], c.reasons[Mod30Keys.STEAL], c.unknown],
		[["action.steal", "action.feint"] as Array[String], "invalid", "disabled", {"zz": true}], "关偷取；假退坏值只停本项；未知键留")
	t.eq([c.on(Mod30Keys.ESCAPE), c.on(Mod30Keys.AMBUSH)], [true, true], "其他两项照开")
	t.eq(Mod30Config.from({}, false).off_keys(), ["action.escape", "action.steal", "action.ambush", "action.feint"] as Array[String], "原选单不在：全关 absent")
	var back := Mod30Config.from_dict(c.to_dict())
	t.eq([back.off_keys(), back.reasons[Mod30Keys.FEINT], back.unknown], [c.off_keys(), "invalid", {"zz": true}], "读回一致（坏值仍是坏值）")
	t.eq([Mod30Keys.key_of("flee"), Mod30Keys.key_of("free"), Mod30Keys.key_of("slip"), Mod30Keys.key_of("chaos"), Mod30Keys.key_of("fight")],
		[Mod30Keys.ESCAPE, Mod30Keys.ESCAPE, Mod30Keys.ESCAPE, &"", &""], "逃跑一键管三种走法；趁乱脱身与迎战不归本表")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-30 · 默认全开：每组快照的行与整页与原选单逐字一致；总开关关着任何配置都是旧版")
	var on := _cfg([])
	var all_off := _cfg(Mod30Keys.ORDER)
	var same := 0
	var old_same := 0
	var n := 0
	for d in _snaps():
		n += 1
		var s := _on(d as Dictionary)
		if JSON.stringify(Mod30Choice.rows(s, on)) == JSON.stringify(R.actions(s)) and JSON.stringify(Mod30Choice.view(s, on)["rows"]) == JSON.stringify(R.view(s)["rows"]):
			same += 1
		var o: Dictionary = (d as Dictionary).duplicate(true)
		o["on"] = false
		if JSON.stringify(Mod30Choice.rows(o, all_off)) == JSON.stringify(R.actions(o)) and Mod30Choice.hidden(o, all_off).is_empty():
			old_same += 1
	t.eq([same, old_same], [n, n], "全开 = 原选单；总开关关 = 旧版（%d 组）" % n)


static func run_each_key(t: TestCase) -> void:
	t.begin("MOD-30 · 各关一项：只拿掉这一项的行，其他行、原因、费用、概率、去向逐字不变")
	for key in Mod30Keys.ORDER:
		var cfg := _cfg([key])
		var acts: Array = Mod30Keys.entry(key)["acts"]
		var ok := 0
		var n := 0
		var seen := 0
		for d in _snaps():
			n += 1
			var s := _on(d as Dictionary)
			var want: Array = []
			for r in R.actions(s):
				if String(r["id"]) in acts:
					seen += 1
				else:
					want.append(r)
			var got := Mod30Choice.rows(s, cfg)
			var hid := Mod30Choice.hidden(s, cfg)
			if JSON.stringify(got) == JSON.stringify(want) and hid.keys().all(func(k: Variant) -> bool: return String(k) in acts):
				ok += 1
		t.eq(ok, n, "%s：%d 组只少本项" % [key, n])
		t.check(seen > 0, "%s：样本里确有本项（%d 次）" % [key, seen])


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-30 · 七类遭遇：普通 / 精英 / 核心 / 强制剧情 / 搜索 / 伏击 / 猎手，开关层与原规则一致；200 生命偷袭剩 140")
	var on := _cfg([])
	var a := _on({"kind": R.K_BATTLE, "cards": CARDS})
	t.eq(_ids(Mod30Choice.rows(a, on)), ["free", "chaos", "fight", "feint", "ambush", "steal"], "普通：免费逃、趁乱（灰）、迎战、假退、偷袭、偷取")
	t.eq(int(Mod30Choice.action(a, on, "ambush")["left_hp"]), 140, "普通敌 200 生命基础偷袭剩 140")
	t.eq(Mod30Choice.why(_on({"kind": R.K_ELITE}), on, "steal"), R.X_ELITE, "精英：偷取照原因拒")
	t.eq([Mod30Choice.why(_on({"kind": R.K_CORE}), on, "free"), Mod30Choice.why(_on({"kind": R.K_STORY}), on, "free")], [R.X_CORE, R.X_STORY], "核心、强制剧情：逃跑照原规则拒")
	for kind in R.OWN_FLOW:
		for role in ["andreus", "marcus"]:
			var s := _on({"kind": kind, "role": role, "has_skill": role == "andreus", "cards": CARDS})
			var o: Dictionary = s.duplicate(true)
			o["on"] = false
			t.eq(_ids(Mod30Choice.rows(s, on)), _ids(R.actions(o)), "%s、%s：没有新按钮" % [kind, role])
	var m := _on({"role": "marcus", "has_skill": false})
	t.eq(_ids(Mod30Choice.rows(m, _cfg([Mod30Keys.ESCAPE]))), ["fight"], "马库斯关逃跑：只剩迎战")
	t.eq(Mod30Choice.why(m, _cfg([Mod30Keys.ESCAPE]), "flee"), "disabled", "关着的项回 disabled")
	t.eq(Mod30Choice.why(m, on, "steal"), Mod30Choice.X_NOT_HERE, "别的角色没有偷取：not_here")


static func run_facts(t: TestCase) -> void:
	t.begin("MOD-30 · 关偷取不清已偷事实；关逃跑不动共享余量；趁乱脱身独立；零余量、偷后弃置")
	var stolen := _on({"stolen": 1, "cells": 2, "cards": CARDS})
	var no_steal := _cfg([Mod30Keys.STEAL])
	t.eq([Mod30Choice.why(stolen, no_steal, "ambush"), Mod30Choice.why(stolen, no_steal, "free"), int(Mod30Choice.action(stolen, no_steal, "slip")["cost"])],
		[R.X_STOLEN, Mod30Choice.X_NOT_HERE, 1], "关偷取后：偷袭仍因已偷关，免费逃仍没有，溜走仍耗 1")
	var no_escape := _cfg([Mod30Keys.ESCAPE])
	var v := Mod30Choice.view(stolen, no_escape)
	t.eq([v["left"], v["cap"], _ids(v["rows"]).has("chaos"), (v["off"] as Dictionary).keys()], [3, 3, true, ["slip"]], "关逃跑：余量 3/3 不动，趁乱脱身照列，只拿掉溜走")
	var zero := _on({"left": 0})
	t.eq([Mod30Choice.why(zero, _cfg([]), "free"), int(Mod30Choice.action(zero, _cfg([]), "free")["cost"])], ["", 0], "未偷零余量：免费逃照开、不耗")
	t.eq(_ids(Mod30Choice.rows(zero, no_escape)), ["fight", "ambush", "steal"], "零余量关逃跑：免费逃不列，其他照原（偷袭、偷取因余量灰）")
	var p := P.open({"seed": LANDS})
	var it := Mod30Choice.intent_of(p, _cfg([]), "steal")
	t.eq(String(Mod30Choice.submit(p, _cfg([]), it, "r1")["outcome"]), "pick", "首手偷中")
	Mod30Choice.take(p)
	var got: String = (p.st["carried"] as Array)[0]
	t.eq([Mod30Choice.drop(p, got), Mod30Choice.tidy_done(p)], ["", ""], "弃置、整理完回页")
	t.eq([Mod30Choice.why(Mod30Choice.snapshot_of(p), no_steal, "free"), int(p.st["left"])], [Mod30Choice.X_NOT_HERE, 2], "偷后弃置不恢复免费逃；余量 2")


static func run_intent(t: TestCase) -> void:
	t.begin("MOD-30 · 显示与提交双复核：关后旧按钮拒、不改选；换敌 / 重入 / 阶段 / 手序变了 = stale；同请求重发回原结果")
	var on := _cfg([])
	var p := P.open({"seed": LANDS, "cards": CARDS})
	var it := Mod30Choice.intent_of(p, on, "steal")
	t.eq([it["id"], it["cost"], it["pct"], it["hands"], it["stage"]], ["steal", 1, 100, 0, R.ST_ARRIVE], "凭据：动作、费用、概率、手序、阶段")
	var before := JSON.stringify(p.to_dict())
	var r := Mod30Choice.submit(p, _cfg([Mod30Keys.STEAL]), it, "r1")
	t.eq([r["ok"], r["why"], r["outcome"], JSON.stringify(p.to_dict()) == before], [false, "disabled", "refused", true], "关偷取后旧按钮：拒，不扣不掷不写")
	t.eq(Mod30Choice.intent_of(p, _cfg([Mod30Keys.STEAL]), "steal"), {}, "关着不发新凭据")
	var ok := Mod30Choice.submit(p, on, it, "r1")
	t.eq([ok["ok"], ok["outcome"], int(p.st["left"])], [true, "pick", 2], "重开后同凭据交原演练：偷中，余量 2")
	var again := Mod30Choice.submit(p, _cfg(Mod30Keys.ORDER), it, "r1")
	t.eq([again["replay"], again["outcome"], int(p.st["left"])], [true, "pick", 2], "同请求重发（全关也一样）：回原结果，不再掷不再扣")
	var old := Mod30Choice.submit(p, on, it, "r2")
	t.eq([old["why"], int(p.st["left"])], [Mod30Choice.X_STALE, 2], "旧凭据新请求：阶段与手序都变了 = stale")
	Mod30Choice.take(p)
	Mod30Choice.tidy_done(p)
	var slip := Mod30Choice.intent_of(p, on, "slip")
	t.eq([slip["cost"], slip["pct"]], [1, 100], "回页：溜走 100% 耗 1")
	var swapped := P.from_dict(p.to_dict())
	swapped.swap_enemy()
	t.eq(String(Mod30Choice.submit(swapped, on, slip, "r3")["why"]), Mod30Choice.X_STALE, "换敌后旧按钮：stale")
	var fight := Mod30Choice.intent_of(p, on, "fight")
	t.eq(String(Mod30Choice.submit(p, _cfg([Mod30Keys.ESCAPE]), slip, "r4")["why"]), "disabled", "关逃跑：溜走旧按钮拒，不改成迎战")
	t.eq([p.stage(), int(p.st["left"])], [R.ST_BACK, 2], "拒后原地、余量不动")
	t.eq(bool(Mod30Choice.submit(p, _cfg([Mod30Keys.ESCAPE]), fight, "r5")["ok"]), true, "迎战照常")
	var q := P.open({"seed": LANDS})
	var free := Mod30Choice.intent_of(q, on, "free")
	t.eq(String(Mod30Choice.submit(q, on, free, "f1")["outcome"]), "stay", "免费逃：原地")
	q.rechallenge()
	t.eq([Mod30Choice.why(Mod30Choice.snapshot_of(q), on, "free"), String(Mod30Choice.submit(q, on, free, "f2")["why"])],
		["", Mod30Choice.X_STALE], "重入同敌：免费逃回来；上一遭遇的凭据 stale")


static func run_paid_finish(t: TestCase) -> void:
	t.begin("MOD-30 · 已付选物与整理照收尾，回页再过滤；隐藏掉落不泄露")
	var on := _cfg([])
	var off := _cfg([Mod30Keys.STEAL, Mod30Keys.ESCAPE])
	var p := P.open({"seed": LANDS})
	Mod30Choice.submit(p, on, Mod30Choice.intent_of(p, on, "steal"), "r1")
	t.eq([Mod30Choice.take(p), Mod30Choice.tidy_done(p)], ["", ""], "关两项后选物、整理照收尾")
	t.eq(_ids(Mod30Choice.view_of(p, off)["rows"]), ["fight", "ambush"], "回页：偷取、溜走不列；迎战与偷袭（已偷灰）照原")
	var empty := P.open({"empty": true})
	var full := P.open({})
	t.eq(JSON.stringify(Mod30Choice.view_of(empty, on)["rows"]), JSON.stringify(Mod30Choice.view_of(full, on)["rows"]), "空池与有货页面一样（不暗示）")
	t.eq(JSON.stringify(Mod30Choice.view_of(empty, _cfg([Mod30Keys.STEAL]))), JSON.stringify(Mod30Choice.view_of(full, _cfg([Mod30Keys.STEAL]))), "关偷取后也一样")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-30 · 两次存读：演练与开关读回一致；旧档无 mod30 = 全开")
	var cfg := Mod30Config.from({"action.ambush": false, "action.feint": "x"})
	var p := P.open({"seed": LANDS, "cards": CARDS})
	Mod30Choice.submit(p, cfg, Mod30Choice.intent_of(p, cfg, "steal"), "r1")
	var got := Mod30Run.round_trip(p, cfg)
	got = Mod30Run.round_trip(got[0], got[1])
	var p2: P07ActionChoicePractice = got[0]
	var c2: Mod30Config = got[1]
	t.eq([c2.off_keys(), c2.reasons[Mod30Keys.FEINT]], [cfg.off_keys(), "invalid"], "开关读回")
	t.eq(JSON.stringify(Mod30Choice.view_of(p2, c2)), JSON.stringify(Mod30Choice.view_of(p, cfg)), "页面读回一致")
	t.eq(bool(Mod30Choice.submit(p2, c2, {"id": "steal"}, "r1")["replay"]), true, "读回后同请求回原结果")
	var old := Mod30Run.restore({"practice": p.to_dict()})
	t.eq((old[1] as Mod30Config).off_keys(), [] as Array[String], "旧档：全开")
