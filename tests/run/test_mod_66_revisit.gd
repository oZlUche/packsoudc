## MOD-66 原地再挑战与离点恢复（[Mod66Config] [Mod66Revisit] [Mod66Run]），全部在 T28 的留点存档（L2-13 演练）上跑：
## E 偷到首件并溜走：余 1、倒计时 3、步数 0。再挑战 → 免费逃 → B = 原敌新遭遇、仍携首件、余 1、倒计时 2、步数 1；
## 对照直接到 B、绕 A 返回。关再挑战仍可走；开关不动已付溜走、手序、物品、余量；页面与执行同查；
## 连按、旧页、换敌、两次读回不多走、不多开一场。MOD-30 在（临时配测）时：关逃跑不给免费逃、禁偷仍留首件。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_revisit.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")
const AG := Mod66Keys.AGAIN


static func _base() -> P07ActionChoicePractice:
	return T.base(T.SM_MAIN)


## 依次确认：steps = [[do, arg], …]，请求号 r1、r2…；返回 [p, rec, 回执列表]
static func _route(cfg: Mod66Config, steps: Array, p: P07ActionChoicePractice = null, rec: Dictionary = {}) -> Array:
	var pp := p if p != null else _base()
	var rr := rec if not rec.is_empty() else Mod66Revisit.fresh_rec()
	var outs: Array = []
	for i in steps.size():
		var s: Array = steps[i]
		var q := {"req": "r%d" % (rr["done"].size() + i + 1), "stamp": Mod66Revisit.stamp(pp), "do": s[0]}
		if s[0] == Mod66Revisit.DO_WALK:
			q["to"] = s[1]
		elif s[0] == Mod66Revisit.DO_ACT:
			q["act"] = s[1]
		outs.append(Mod66Revisit.go(pp, cfg, rr, q))
	return [pp, rr, outs]


const AGAIN_ROUTE := [["again"], ["act", "free"], ["walk", "B"]]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-66 · 配置：未设置开；false 关；坏值只停本项；原演练不在 = absent；未知键留；MOD-30 键交给它")
	t.check(Mod66Keys.present(), "L2-13 演练在")
	t.eq(Mod66Config.from({}).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod66Config.from({"action.rechallenge": 3, "zz": 1})
	t.eq([bad.reasons[AG], bad.unknown], ["invalid", {"zz": 1}], "坏值只停本项，未知键原样留")
	t.eq(Mod66Config.from({}, false).reasons[AG], "absent", "原演练不在：absent")
	var back := Mod66Config.from_dict(Mod66Config.from({"action.rechallenge": false, "action.escape": false}).to_dict())
	t.eq([back.on(AG), back.raw.has("action.escape")], [false, true], "读回一致，MOD-30 键原样保留")
	if Mod66Keys.m30_present():
		t.eq([back.has30(), back.pending()], [true, {}], "MOD-30 在：交给它解析")
	else:
		t.eq(back.pending(), {"action.escape": Mod66Keys.WHY_ABSENT}, "MOD-30 不在：它的键记为待接")


static func run_routes(t: TestCase) -> void:
	t.begin("MOD-66 · A1 再挑战 → 免费逃 → B；对照直接到 B、绕 A 返回")
	var p0 := _base()
	var pg := Mod66Revisit.page(p0, Mod66Config.from({}))
	var got := String(T.origin(T.SM_MAIN)["got"])
	t.eq([pg["pos"], pg["stay"], pg["left"], pg["countdown"], pg["steps"], pg["enc"], pg["inst"], pg["carried"], pg["again"]],
		["E", true, 1, 3, 0, 1, 1, [got], ""], "读回恢复页：E、余 1、倒计时 3、步数 0、携首件，可再挑战")
	var a := _route(Mod66Config.from({}), AGAIN_ROUTE)
	var end := Mod66Revisit.brief(a[0])
	t.eq([end["pos"], end["enc"], end["inst"], end["carried"], end["left"], end["countdown"], end["steps"]], ["B", 2, 1, [got], 1, 2, 1], "再挑战：原敌新遭遇、携首件、余 1、倒计时 2、步数 1")
	t.eq((a[2] as Array).map(func(o: Dictionary) -> bool: return bool(o["ok"])), [true, true, true], "三步都确认")
	var d := Mod66Revisit.brief(_route(Mod66Config.from({}), [["walk", "B"]])[0])
	t.eq([d["pos"], d["enc"], d["countdown"], d["steps"]], ["B", 1, 2, 1], "直接到 B：没再接敌")
	var w := Mod66Revisit.brief(_route(Mod66Config.from({}), [["walk", "A"], ["walk", "E"], ["act", "free"], ["walk", "B"]])[0])
	t.eq([w["pos"], w["enc"], w["countdown"], w["steps"], w["carried"]], ["B", 2, 0, 3, [got]], "绕 A 返回：新遭遇但 3 步、倒计时 0")
	var orig := T.side(T.SM_MAIN, T.ROUTES["again"])
	t.eq([end["pos"], end["enc"], end["steps"], end["countdown"]], [orig["pos"], orig["enc"], orig["steps"], orig["countdown"]], "全开 = T28 原样")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-66 · 关再挑战：仍可走；开关不动已付溜走、手序、物品、余量；页面与执行同查")
	var off := Mod66Config.without([AG])
	var p := _base()
	var before := p.to_dict()
	var pg := Mod66Revisit.page(p, off)
	t.eq(pg["again"], "disabled", "恢复页：再挑战不可选（disabled）")
	var r := _route(off, [["again"]], p)
	t.eq([r[2][0]["ok"], r[2][0]["why"]], [false, "disabled"], "确认再挑战：同一原因拒绝")
	t.eq(p.to_dict(), before, "拒绝不写：位置、遭遇、手序、随身、余量、页版本都不变")
	for cfg in [Mod66Config.from({}), off, Mod66Config.from({"action.rechallenge": "x"})]:
		Mod66Revisit.page(p, cfg)
	t.eq(p.to_dict(), before, "换开关看页：演练状态一字不变（已付溜走、敌人手序 1、首件、余 1）")
	var w := _route(off, [["walk", "B"]], p)
	t.eq([w[2][0]["ok"], Mod66Revisit.brief(p)["pos"], Mod66Revisit.brief(p)["steps"]], [true, "B", 1], "关再挑战仍可走到 B")
	var q := _base()
	var on := Mod66Config.from({})
	_route(on, [["again"]], q)
	var pg2 := Mod66Revisit.page(q, on)
	for row in pg2["acts"]:
		var c := q.round_trip()
		var rr := Mod66Revisit.go(c, on, Mod66Revisit.fresh_rec(), {"req": "z", "stamp": Mod66Revisit.stamp(c), "do": "act", "act": row["id"]})
		t.eq(String(rr["why"]) if not bool(rr["ok"]) else "", String(row["why"]), "新遭遇「%s」：页面原因 = 执行原因" % row["id"])
	t.eq([pg2["hands"], pg2["left"], pg2["carried"].size()], [1, 1, 1], "新遭遇：敌人手序 1 不重置、余 1、首件仍在")
	for mv in Mod66Revisit.page(_base(), on)["moves"]:
		t.eq(mv["why"], "", "恢复页可走 %s" % mv["to"])


static func run_guard(t: TestCase) -> void:
	t.begin("MOD-66 · 连按、旧页回调、换敌、两次读回")
	var cfg := Mod66Config.from({})
	var p := _base()
	var rec := Mod66Revisit.fresh_rec()
	var s0 := Mod66Revisit.stamp(p)
	var first := Mod66Revisit.go(p, cfg, rec, {"req": "a1", "stamp": s0, "do": "again"})
	var dup := Mod66Revisit.go(p, cfg, rec, {"req": "a1", "stamp": s0, "do": "again"})
	t.eq([first["ok"], dup["replay"], Mod66Revisit.brief(p)["enc"]], [true, true, 2], "连按同一确认：回首次回执，只开一场")
	var old := Mod66Revisit.go(p, cfg, rec, {"req": "a2", "stamp": s0, "do": "again"})
	t.eq([old["ok"], old["why"], Mod66Revisit.brief(p)["enc"]], [false, "stale", 2], "旧页回调（新请求号、旧戳）：stale，不多开")
	var oldw := Mod66Revisit.go(p, cfg, rec, {"req": "a3", "stamp": s0, "do": "walk", "to": "B"})
	t.eq([oldw["why"], Mod66Revisit.brief(p)["steps"]], ["stale", 0], "旧页上的走：stale，不多走")
	var early := Mod66Revisit.go(p, cfg, rec, {"req": "a4", "stamp": Mod66Revisit.stamp(p), "do": "walk", "to": "B"})
	t.eq(early["why"], "no_stage", "新遭遇还没脱身：不能走")
	var sw := _base()
	var st := Mod66Revisit.stamp(sw)
	sw.swap_enemy()
	var after := Mod66Revisit.go(sw, cfg, Mod66Revisit.fresh_rec(), {"req": "b1", "stamp": st, "do": "again"})
	t.eq([after["why"], Mod66Revisit.page(sw, cfg)["again"], Mod66Revisit.brief(sw)["inst"]], ["stale", "no_stage", 2], "换敌后：旧戳 stale，新敌人不算再挑战")
	# 中途两次读回再走完
	var q := _base()
	var r2 := Mod66Revisit.fresh_rec()
	Mod66Revisit.go(q, cfg, r2, {"req": "c1", "stamp": Mod66Revisit.stamp(q), "do": "again"})
	var q2 := q.round_trip().round_trip()
	var back := Mod66Run.round_trip(cfg, r2)
	back = Mod66Run.round_trip(back[0], back[1])
	var rep := Mod66Revisit.go(q2, back[0], back[1], {"req": "c1", "stamp": "whatever", "do": "again"})
	t.eq([rep["replay"], Mod66Revisit.brief(q2)["enc"]], [true, 2], "两次读回后再按同一确认：回首次回执，不多开")
	Mod66Revisit.go(q2, back[0], back[1], {"req": "c2", "stamp": Mod66Revisit.stamp(q2), "do": "act", "act": "free"})
	var q3 := q2.round_trip().round_trip()
	Mod66Revisit.go(q3, back[0], back[1], {"req": "c3", "stamp": Mod66Revisit.stamp(q3), "do": "walk", "to": "B"})
	var once := Mod66Revisit.brief(_route(cfg, AGAIN_ROUTE)[0])
	t.eq(Mod66Revisit.brief(q3), once, "每步后读回两次 = 一次走完")
	var got := Mod66Run.round_trip(Mod66Config.from({"action.rechallenge": "x"}), back[1])
	got = Mod66Run.round_trip(got[0], got[1])
	t.eq([(got[0] as Mod66Config).reasons[AG], (got[1]["done"] as Dictionary).size()], ["invalid", 3], "开关（含坏值）与已答确认两次读回")
	t.eq((Mod66Run.restore({})[0] as Mod66Config).off_keys(), [] as Array[String], "旧档：全开")
	t.eq(Mod66Revisit.go(_base(), cfg, Mod66Revisit.fresh_rec(), {"stamp": s0, "do": "again"})["why"], "no_request", "没有请求号：拒绝")


static func run_mod30(t: TestCase) -> void:
	t.begin("MOD-66 · 新遭遇经 MOD-30 过滤（MOD-30 不在 = 原选单）")
	if not Mod66Keys.m30_present():
		var cfg := Mod66Config.from({"action.escape": false})
		var p0 := _base()
		_route(cfg, [["again"]], p0)
		var pg0 := Mod66Revisit.page(p0, cfg)
		var ids0: Array = (pg0["acts"] as Array).map(func(a: Dictionary) -> String: return String(a["id"]))
		t.eq([pg0["filter"], pg0["pending"], ids0.has("free")], [Mod66Keys.WHY_ABSENT, {"action.escape": Mod66Keys.WHY_ABSENT}, true], "MOD-30 不在：照原选单，逃跑键记待接")
		return
	var esc := Mod66Config.from({"action.escape": false})
	var p := _base()
	_route(esc, [["again"]], p)
	var pg := Mod66Revisit.page(p, esc)
	var ids: Array = (pg["acts"] as Array).map(func(a: Dictionary) -> String: return String(a["id"]))
	t.eq([pg["filter"], ids.has("free"), ids.has("fight"), pg["off"].get("free", "")], ["mod30", false, true, "disabled"], "关逃跑：新遭遇不列免费逃，迎战保留")
	var r := _route(esc, [["act", "free"], ["walk", "B"]], p)
	t.eq([r[2][0]["why"], r[2][1]["why"], Mod66Revisit.brief(p)["left"], Mod66Revisit.brief(p)["pos"]], ["disabled", "no_stage", 1, "E"], "关逃跑：免费逃拒绝、走不了；已付溜走不退（余 1）")
	var fight := _route(esc, [["act", "fight"]], p)
	t.eq(fight[2][0]["ok"], true, "基础迎战照常")
	var nst := Mod66Config.from({"action.steal": false})
	var q := _base()
	var got := String(T.origin(T.SM_MAIN)["got"])
	var rq := _route(nst, AGAIN_ROUTE, q)
	var qpg := Mod66Revisit.page(_route(nst, [["again"]])[0], nst)
	var qids: Array = (qpg["acts"] as Array).map(func(a: Dictionary) -> String: return String(a["id"]))
	t.eq([qids.has("steal"), Mod66Revisit.brief(q)["carried"], Mod66Revisit.brief(q)["pos"], (rq[2] as Array).size()], [false, [got], "B", 3], "禁偷：新遭遇不列偷取，首件仍在，照样再挑战 → 免费逃 → B")
	var both := Mod66Config.from({"action.rechallenge": false, "action.escape": false})
	t.eq([Mod66Revisit.page(_base(), both)["again"], both.off_keys()], ["disabled", ["action.rechallenge", "action.escape"] as Array[String]], "交叉关闭：两项各自原因")
