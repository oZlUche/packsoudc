## MOD-71 改星持牌与已揭晓权益的只读接口（[Mod71Star] [Mod71Run]），在 L2-07 原演练、原规则与原样本地图上跑：
## 六串样本在各开关组合下与 MOD-24 结果、记录逐字一致而真实槽位不动；回调里见完整牌表与真实余次；双选揭晓后停发起仍按原候选
## 顺序结清一次；已得反悔权照常、关后新单直接生效；拒单不动抽取流；两轮读回不重抽；首访经验不补记；同号重放只结一次。
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const S := preload("res://core/run/mod_71/mod71_star.gd")

const SEQS := {
	"two": [[K.S1], [["confirm", 6, {"two": true}], ["choose", 1], ["step", 3], ["step", 6]]],
	"far": [[K.S2, K.P2], [["confirm", 9, {"far": true}], ["confirm", 6], ["step", 3], ["step", 6]]],
	"regret": [[K.S3, K.P1], [["confirm", 1], ["keep"], ["confirm", 5], ["adopt"], ["step", 1], ["step", 5]]],
	"avoid": [[K.S4, K.S1], [["confirm", 1, {"two": true, "avoid": "event"}], ["choose", 0], ["step", 1]]],
	"p1": [[K.P1], [["confirm", 1], ["step", 1], ["step", 0], ["step", 1], ["confirm", 5], ["step", 5], ["next"], ["confirm", 1], ["step", 1]]],
	"p3": [[K.P3, K.P4], [["step", 1], ["confirm", 10], ["step", 0], ["step", 3], ["step", 6], ["confirm", 5], ["step", 1], ["step", 5]]],
}


static func _cfg(raw: Dictionary) -> Mod24Config:
	return Mod24Config.from(raw)


static func _rec(p: P07StarRerollPractice) -> String:
	return JSON.stringify(p.to_dict())


## 经本层跑一串（每个提交一个新请求号）；回 [结果, 槽位是否始终原样]
static func _run71(p: P07StarRerollPractice, cfg: Mod24Config, acts: Array) -> Array:
	var st := S.new_state()
	var slots := p.picks.duplicate(true)
	var same := true
	var out: Array = []
	var n := 0
	for a in acts:
		n += 1
		var req := "r%d" % n
		var r: Dictionary
		match String(a[0]):
			"confirm":
				r = S.confirm(p, cfg, st, req, int(a[1]), a[2] if a.size() > 2 else {})
			"choose":
				r = S.choose(p, cfg, st, req, int(a[1]))
			"keep":
				r = S.keep(p, cfg, st, req)
			"adopt":
				r = S.adopt(p, cfg, st, req)
			"step":
				r = S.step_to(p, cfg, int(a[1]))
			"next":
				r = S.next_chapter(p, cfg)
		r.erase("req")
		r.erase("replay")
		out.append(r)
		same = same and p.picks == slots
	return [out, same]


static func _strip(rows: Array) -> String:
	var out: Array = []
	for r in rows:
		var d: Dictionary = (r as Dictionary).duplicate()
		if d.has("types"):
			var names: Array = []
			for x in d["types"]:
				names.append(String(x))
			d["types"] = names
		out.append(d)
	return JSON.stringify(out)


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-71 · 六串样本 × 七组开关：与 MOD-24 结果、记录逐字一致，真实槽位不动")
	var cfgs := [{}, {"reroll.start": false}, {"reroll.two": false}, {"reroll.regret": false}, {"reroll.far": false, "reroll.avoid": false},
		{"arrive.hit": false, "arrive.marker": false, "arrive.shield": false, "arrive.exp": false}, {"arrive.shield": "x"}]
	for raw in cfgs:
		for key in SEQS:
			var a := P.open(M.FULL, SEQS[key][0])
			var b := P.open(M.FULL, SEQS[key][0])
			var ra: Array = []
			for act in SEQS[key][1]:
				match String(act[0]):
					"confirm":
						ra.append(Mod24Star.confirm(a, _cfg(raw), int(act[1]), act[2] if act.size() > 2 else {}))
					"choose":
						ra.append(Mod24Star.choose(a, _cfg(raw), int(act[1])))
					"keep":
						ra.append(Mod24Star.keep(a, _cfg(raw)))
					"adopt":
						ra.append(Mod24Star.adopt(a, _cfg(raw)))
					"step":
						ra.append(Mod24Star.step_to(a, _cfg(raw), int(act[1])))
					"next":
						ra.append(Mod24Star.next_chapter(a, _cfg(raw)))
			var rb := _run71(b, _cfg(raw), SEQS[key][1])
			t.eq([_strip(rb[0]), _rec(b), rb[1]], [_strip(ra), _rec(a), true], "%s %s" % [key, str(raw)])


static func run_probe(t: TestCase) -> void:
	t.begin("MOD-71 · 回调内外：本层见完整牌表与真实余次，MOD-24 见临时拿掉后的")
	var cfg := _cfg({"reroll.regret": false, "arrive.exp": false})
	var p := P.open(M.FULL, [K.S3, K.P4])
	var st := S.new_state()
	var seen: Array = []
	var r := S.confirm(p, cfg, st, "c1", 1, {"probe": func(q: P07StarRerollPractice) -> void:
		seen.append([Mod24Run.save(q, cfg)["picks"].size(), q.left()])})
	t.eq([r["why"], r["applied"], seen, p.picks.size()], [R.W_OK, true, [[2, 1]], 2], "反悔关：新单直接生效；回调里 2 张、余 1")
	var p2 := P.open(M.FULL, [K.S3, K.P4])
	var seen2: Array = []
	Mod24Star._with(p2, cfg, func() -> Dictionary:
		seen2.append(Mod24Run.save(p2, cfg)["picks"].size())
		return p2.confirm(1))
	t.eq(seen2, [0], "MOD-24：回调里 0 张（走完放回）")
	var v := S.view(p, cfg)
	t.eq([v["cards"], v["effective"], v["off"], v["left"]], [[K.S3, K.P4], [], [K.S3, K.P4], 1], "只读视图：完整 / 有效 / 拿掉 / 余次")


static func run_two_settle(t: TestCase) -> void:
	t.begin("MOD-71 · 双选揭晓后停发起：按原候选顺序结清一次，同号重放不再结")
	var on := _cfg({})
	var off := _cfg({"reroll.start": false, "reroll.two": false})
	var p := P.open(M.FULL, [K.S1])
	var st := S.new_state()
	var c := S.confirm(p, on, st, "c1", 6, {"two": true})
	var right := S.rights(p)
	t.eq([c["applied"], right["kind"], right["types"], right["acts"]], [false, "two", c["types"], ["choose"]], "揭晓：待选两种，原候选顺序")
	t.eq([S.skill_why(p, off), S.query(p, off, 1)["gate"], S.confirm(p, off, st, "c2", 1)["why"]], ["disabled", "disabled", "disabled"], "停发起：技能、查询、确认都拒")
	var ch := S.choose(p, off, st, "k1", 1)
	t.eq([ch["why"], ch["type"], String(R.change_of(p.record, 6)["to"])], [R.W_OK, c["types"][1], c["types"][1]], "关着仍按原凭据结清第 2 种")
	var again := S.choose(p, off, st, "k1", 0)
	t.eq([again["replay"], again["type"], String(R.change_of(p.record, 6)["to"])], [true, c["types"][1], c["types"][1]], "同号改选重放：回首次，不再结")
	t.eq(S.choose(p, off, st, "k2", 0)["why"], P.X_NO_PENDING, "换号再结：已无待选")
	t.eq(S.confirm(p, on, st, "", 1)["why"], S.X_NO_REQ, "无请求号：拒")


static func run_regret(t: TestCase) -> void:
	t.begin("MOD-71 · 已得反悔权照原期限，关后新单不能取得")
	var on := _cfg({})
	var off := _cfg({"reroll.regret": false})
	var p := P.open(M.FULL, [K.S3])
	var st := S.new_state()
	var c := S.confirm(p, on, st, "c1", 1)
	t.eq([c["applied"], S.rights(p)["acts"]], [false, ["adopt", "keep"]], "持反悔：单结果进待选")
	t.eq(S.next_chapter(p, off)["why"], R.W_PENDING, "未结清不能换章（原期限）")
	var k := S.keep(p, off, st, "k1")
	t.eq([k["why"], S.rights(p)["kind"], p.left()], [R.W_OK, "", 1], "关后仍可保留旧型一次，余次照扣")
	var c2 := S.confirm(p, off, st, "c2", 5)
	t.eq([c2["why"], c2["applied"], S.rights(p)["kind"]], [R.W_OK, true, ""], "关后新单直接生效，不进待选")


static func run_stream(t: TestCase) -> void:
	t.begin("MOD-71 · 拒单不动抽取流、不写记录；两轮读回不重抽")
	var off := _cfg({"reroll.start": false})
	var on := _cfg({})
	var a := P.open(M.FULL, [K.S1, K.S2])
	var st := S.new_state()
	var rec0 := _rec(a)
	var r1 := S.confirm(a, off, st, "c1", 6, {"two": true})
	var r2 := S.confirm(a, _cfg({"reroll.far": false}), st, "c2", 9, {"far": true})
	t.eq([r1["why"], r2["why"], _rec(a) == rec0, (st["done"] as Dictionary).size()], ["disabled", "disabled", true, 0], "闸门拒：零改动")
	var got := S.confirm(a, on, st, "c3", 6, {"two": true})
	var fresh := P.open(M.FULL, [K.S1, K.S2])
	var ref := fresh.confirm(6, {"two": true})
	t.eq(_strip([{"types": got["types"]}]), _strip([{"types": ref["types"]}]), "拒过之后抽到的与从未拒过一样")
	var rt := Mod71Run.round_trip(a, on, st)
	rt = Mod71Run.round_trip(rt[0], rt[1], rt[2])
	var b: P07StarRerollPractice = rt[0]
	t.eq([S.rights(b)["types"], b.left()], [S.rights(a)["types"], a.left()], "两轮读回：待选种类与余次原样")
	var re := S.confirm(b, rt[1], rt[2], "c3", 6, {"two": true})
	t.eq([re["replay"], re["types"], b.left()], [true, got["types"], a.left()], "读回后同号重放：回首次，不再扣")
	var cb := S.choose(b, rt[1], rt[2], "k1", 0)
	var ca := S.choose(a, on, st, "k1", 0)
	t.eq([cb["type"], String(R.change_of(b.record, 6)["to"])], [ca["type"], String(R.change_of(a.record, 6)["to"])], "读回后结清与未读回一致")


static func run_exp(t: TestCase) -> void:
	t.begin("MOD-71 · 首访经验关着不给，重开后不补记")
	var off := _cfg({"arrive.exp": false})
	var on := _cfg({})
	var p := P.open(M.FULL, [K.P4])
	var st := S.new_state()
	S.confirm(p, on, st, "c1", 1)
	S.step_to(p, off, 1)
	var e0 := int(S.reads(p, on)["exp"])
	S.step_to(p, on, 0)
	S.step_to(p, on, 1)
	t.eq([e0, S.reads(p, on)["exp"], p.exp_of(1)], [0, 0, 0], "关着抵达不给；重开再访不补")
	var q := P.open(M.FULL, [K.P4])
	S.confirm(q, on, S.new_state(), "c1", 1)
	S.step_to(q, on, 1)
	t.check(q.exp_of(1) > 0, "对照：开着首访给经验")
