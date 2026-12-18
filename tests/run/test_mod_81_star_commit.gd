## MOD-81 改星结果与地图一起提交（[Mod81Star] [Mod81Shadow] [Mod81Run]），在 L2-07 原演练与原样本地图上：
## 隔离件与真实对象一致；四串样本经本层与 MOD-71 逐字一致；建点后、扣次后、结清前注入失败时回调读到完整旧图且整笔丢弃；
## 写入失败丢弃；原规则拒绝至多增一行诊断；跨图、换过待选、同号异参拒；同号同参只读回放；关新改星仍能结清旧选一次；两轮读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const S71 := preload("res://core/run/mod_71/mod71_star.gd")
const S := preload("res://core/run/mod_81/mod81_star.gd")

const SEQS := {
	"two": [[K.S1], [["confirm", 6, {"two": true}], ["choose", 1], ["step", 3], ["step", 6]]],
	"far": [[K.S2, K.P2], [["confirm", 9, {"far": true}], ["confirm", 6], ["step", 3], ["step", 6]]],
	"regret": [[K.S3, K.P1], [["confirm", 1], ["keep"], ["confirm", 5], ["adopt"], ["step", 1], ["step", 5]]],
	"avoid": [[K.S4, K.S1], [["confirm", 1, {"two": true, "avoid": "event"}], ["choose", 0], ["step", 1]]],
}


static func _cfg(raw: Dictionary) -> Mod24Config:
	return Mod24Config.from(raw)


static func _rec(p: P07StarRerollPractice) -> String:
	return JSON.stringify(p.to_dict())


static func _no_log(p: P07StarRerollPractice) -> String:
	var d := p.to_dict()
	(d["record"] as Dictionary).erase("log")
	return JSON.stringify(d)


static func _clean(r: Dictionary) -> Dictionary:
	var d := r.duplicate()
	for k in ["req", "replay", "sig", "map_after"]:
		d.erase(k)
	if d.has("types"):
		d["types"] = Array(d["types"]).map(func(x: Variant) -> String: return String(x))
	return d


static func _act(mod: String, p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, a: Array) -> Dictionary:
	var verb := String(a[0])
	if verb == "step":
		return S71.step_to(p, cfg, int(a[1]))
	if mod == "71":
		match verb:
			"confirm":
				return S71.confirm(p, cfg, st, req, int(a[1]), a[2] if a.size() > 2 else {})
			"choose":
				return S71.choose(p, cfg, st, req, int(a[1]))
			"keep":
				return S71.keep(p, cfg, st, req)
			"adopt":
				return S71.adopt(p, cfg, st, req)
	var tk := S.look(p)
	match verb:
		"confirm":
			return S.confirm(p, cfg, st, req, tk, int(a[1]), a[2] if a.size() > 2 else {})
		"choose":
			return S.choose(p, cfg, st, req, tk, int(a[1]))
		"keep":
			return S.keep(p, cfg, st, req, tk)
		"adopt":
			return S.adopt(p, cfg, st, req, tk)
	return {}


static func run_shadow(t: TestCase) -> void:
	t.begin("MOD-81 · 隔离件：地图、记录、余次与真实对象一致；在隔离件上改不碰真实对象")
	var p := P.open(M.FULL, [K.S1, K.S3])
	var cfg := _cfg({})
	var sh := S.shadow(p, cfg)
	t.eq(S.facts(sh), S.facts(p), "点、边、余次、地图版本一致")
	var before := _rec(p)
	sh.confirm(6, {"two": true})
	t.eq([_rec(p), S.pending_id(p)], [before, ""], "隔离件揭晓：真实对象原样")
	t.check(S.pending_id(sh) != "", "隔离件里有待选")


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-81 · 四串样本：经本层与 MOD-71 结果、整份存档逐字一致")
	for key in SEQS:
		for raw in [{}, {"reroll.regret": false}, {"arrive.marker": false}]:
			var cfg := _cfg(raw)
			var a := P.open(M.FULL, SEQS[key][0])
			var b := P.open(M.FULL, SEQS[key][0])
			var sa := S71.new_state()
			var sb := S.new_state()
			var outs: Array = [[], []]
			var n := 0
			for act in SEQS[key][1]:
				n += 1
				outs[0].append(_clean(_act("71", a, cfg, sa, "r%d" % n, act)))
				outs[1].append(_clean(_act("81", b, cfg, sb, "r%d" % n, act)))
			t.eq(JSON.stringify(outs[1]), JSON.stringify(outs[0]), "%s %s：结果一致" % [key, raw])
			t.eq(_rec(b), _rec(a), "%s %s：存档一致" % [key, raw])


static func run_inject(t: TestCase) -> void:
	t.begin("MOD-81 · 建点后、扣次后、结清前注入失败：回调读到完整旧图，整笔丢弃，同号可重试")
	var cfg := _cfg({})
	var ref := P.open(M.FULL, [])
	var want := S.confirm(ref, cfg, S.new_state(), "c1", S.look(ref), 5)
	for stage in ["build", "spend", "settle"]:
		var p := P.open(M.FULL, [])
		var st := S.new_state()
		var before := _rec(p)
		var ver := S.map_version(p)
		var seen := {"stages": [], "same": true}
		var probe := func(real: P07StarRerollPractice, at: String) -> void:
			(seen["stages"] as Array).append(at)
			seen["same"] = bool(seen["same"]) and S.map_version(real) == ver and _rec(real) == before and real.left() == 2
		var r := S.confirm(p, cfg, st, "c1", S.look(p), 5, {}, {"fail_at": stage, "probe": probe})
		t.eq([r["why"], r["stage"], bool(seen["same"]), (seen["stages"] as Array).has(stage)], [S.X_FAILED, stage, true, true], "%s：回调每次都见完整旧图与原余次" % stage)
		t.eq([_rec(p), (st["done"] as Dictionary).size()], [before, 0], "%s：零改动、不记号" % stage)
		var ok := S.confirm(p, cfg, st, "c1", S.look(p), 5)
		t.eq([ok["why"], _clean(ok), _rec(p)], [R.W_OK, _clean(want), _rec(ref)], "%s：同号重试与从没失败一样" % stage)
	var q := P.open(M.FULL, [K.S3])
	var stq := S.new_state()
	S.confirm(q, cfg, stq, "c1", S.look(q), 1)
	var before_q := _rec(q)
	var r2 := S.adopt(q, cfg, stq, "a1", S.look(q), {"fail_at": "settle"})
	t.eq([r2["why"], _rec(q), S.pending_id(q) != ""], [S.X_FAILED, before_q, true], "待选结清前失败：待选还在")
	var r3 := S.adopt(q, cfg, stq, "a1", S.look(q), {"store_fail": true})
	t.eq([r3["why"], _rec(q)], [S.X_STORE, before_q], "结清时写入失败：整笔丢弃，待选还在")


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-81 · 原规则拒绝至多增一行诊断；闸门拒零改动")
	var p := P.open(M.FULL, [K.S1])
	var st := S.new_state()
	var cfg := _cfg({})
	var n0 := (p.record["log"] as Array).size()
	var body := _no_log(p)
	var r := S.confirm(p, cfg, st, "c1", S.look(p), 99)
	t.eq([r["why"] != R.W_OK, _no_log(p), (p.record["log"] as Array).size() - n0, (st["done"] as Dictionary).size()], [true, body, 1, 0], "不可达：只多一行 refuse")
	var r2 := S.confirm(p, _cfg({"reroll.two": false}), st, "c2", S.look(p), 6, {"two": true})
	t.eq([r2["why"], (p.record["log"] as Array).size() - n0], ["disabled", 1], "闸门拒：一行不加")
	var r3 := S.choose(p, cfg, st, "k1", S.look(p), 0)
	t.eq([r3["why"], _no_log(p), (p.record["log"] as Array).size() - n0], [P.X_NO_PENDING, body, 1], "没有待选：原规则拒，不加别的")


static func run_tickets(t: TestCase) -> void:
	t.begin("MOD-81 · 凭据：跨图、地图变过、换过待选、同号异参都拒；同号同参只读回放")
	var cfg := _cfg({})
	var p := P.open(M.FULL, [K.S1])
	var other := P.open(M.FULL, [K.S1])
	S71.step_to(other, cfg, 1)
	var st := S.new_state()
	var before := _rec(p)
	t.eq([S.confirm(p, cfg, st, "c1", S.look(other), 6, {"two": true})["why"], _rec(p)], [S.X_MAP, before], "别处（走过一步）的凭据：拒")
	var c2 := P.open(M.FULL, [K.S1])
	S71.next_chapter(c2, cfg)
	t.eq(S.confirm(p, cfg, st, "c1", S.look(c2), 6, {"two": true})["why"], S.X_MAP, "第 2 章的凭据：拒")
	var tk := S.look(p)
	var c := S.confirm(p, cfg, st, "c1", tk, 6, {"two": true})
	t.eq(c["why"], R.W_OK, "揭晓双选")
	var after := _rec(p)
	var again := S.confirm(p, cfg, st, "c1", tk, 6, {"two": true})
	t.eq([again["replay"], _clean(again), _rec(p)], [true, _clean(c), after], "同号同参：只读回首次")
	t.eq([S.confirm(p, cfg, st, "c1", tk, 5)["why"], _rec(p)], [S.X_REQ_REUSED, after], "同号异参：拒")
	t.eq(S.choose(p, cfg, st, "k1", tk, 0)["why"], S.X_PENDING, "揭晓前的凭据（那时没有待选）：拒")
	var fake := {"map": S.map_version(p), "pending": "x"}
	t.eq(S.choose(p, cfg, st, "k1", fake, 0)["why"], S.X_PENDING, "待选身份对不上：拒")
	t.eq(S.choose(p, cfg, st, "", S.look(p), 0)["why"], S.X_NO_REQ, "没号：拒")


static func run_off_settle(t: TestCase) -> void:
	t.begin("MOD-81 · 关新改星：合法旧选仍按原候选顺序结清一次；新单拒")
	var on := _cfg({})
	var off := _cfg({"reroll.start": false, "reroll.two": false})
	var p := P.open(M.FULL, [K.S1])
	var st := S.new_state()
	var c := S.confirm(p, on, st, "c1", S.look(p), 6, {"two": true})
	t.eq(S.confirm(p, off, st, "c2", S.look(p), 1)["why"], "disabled", "新单拒")
	var tk := S.look(p)
	var ch := S.choose(p, off, st, "k1", tk, 1)
	t.eq([ch["why"], ch["type"], String(R.change_of(p.record, 6)["to"])], [R.W_OK, String(c["types"][1]), String(c["types"][1])], "关着仍结清第 2 种")
	var after := _rec(p)
	t.eq([S.choose(p, off, st, "k1", tk, 1)["replay"], _rec(p)], [true, after], "同号重发：只读")
	t.eq([S.choose(p, off, st, "k1", tk, 0)["why"], _rec(p)], [S.X_REQ_REUSED, after], "同号改选：拒")
	t.eq(S.choose(p, off, st, "k2", S.look(p), 0)["why"], P.X_NO_PENDING, "换号：已无待选（原规则）")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-81 · 两轮读回：点边、候选顺序、余次、下一抽原样；读回后同号只读")
	var cfg := _cfg({})
	var a := P.open(M.FULL, [K.S1, K.S3])
	var st := S.new_state()
	S.confirm(a, cfg, st, "c1", S.look(a), 6, {"two": true})
	var f0 := S.facts(a)
	var rt := Mod81Run.round_trip(a, cfg, st)
	rt = Mod81Run.round_trip(rt[0], rt[1], rt[2])
	var b: P07StarRerollPractice = rt[0]
	var sb: Dictionary = rt[2]
	t.eq(S.facts(b), f0, "待选时读回两轮：点、边、候选顺序、余次、地图版本")
	var ka := S.choose(a, cfg, st, "k1", S.look(a), 0)
	var tkb := S.look(b)
	var kb := S.choose(b, rt[1], sb, "k1", tkb, 0)
	t.eq([_clean(kb), S.facts(b)], [_clean(ka), S.facts(a)], "读回后结清一致")
	rt = Mod81Run.round_trip(b, rt[1], sb)
	rt = Mod81Run.round_trip(rt[0], rt[1], rt[2])
	b = rt[0]
	sb = rt[2]
	t.eq(S.facts(b), S.facts(a), "结清后读回两轮")
	var na := S.confirm(a, cfg, st, "c2", S.look(a), 5)
	var nb := S.confirm(b, rt[1], sb, "c2", S.look(b), 5)
	t.eq([_clean(nb), S.facts(b)], [_clean(na), S.facts(a)], "下一抽一致")
	var keep_b := _rec(b)
	var re := S.choose(b, rt[1], sb, "k1", tkb, 0)
	t.eq([re["replay"], re["type"], _rec(b)], [true, ka["type"], keep_b], "读回后带原凭据重发：只读回首次")
	t.eq(S.choose(b, rt[1], sb, "k1", S.look(b), 0)["why"], S.X_REQ_REUSED, "同号换凭据（另一张图）：拒")
