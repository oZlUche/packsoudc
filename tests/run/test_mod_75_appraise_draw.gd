## MOD-75 鉴定偏好与双候选抽取（[Mod75Keys] [Mod75Draw] [Mod75Run]），在 L2-12 原鉴定演练与 MOD-22 闸门上跑：
## 同件同槽同种子四组合（原权重、有效权重、实际抽取分开记，抽取 = 原规则在有效权重上无放回重算）；指定类别原权重乘 2 后归一；
## 双选不足两项拒且不占本趟次数、单抽照可用；关项拒明确请求并给可用选项；关项后拒旧报价、走过别的步旧报价过期；
## 已揭晓结果原序保留或采用一次；两次读回不重抽；同号只结一次。
extends RefCounted

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const D := preload("res://core/run/mod_75/mod75_draw.gd")

const CARDS := ["08S1", "08S2"]


static func _ids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(String((r as Dictionary)["id"]))
	return out


static func run_four(t: TestCase) -> void:
	t.begin("MOD-75 · 同件同槽同种子四组合：原权重、有效权重、实际抽取分开")
	var on := D.cfg()
	var rows := {}
	for name in ["none", "s1", "s2", "both"]:
		var opts: Dictionary = {"none": {}, "s1": {"s1": "space"}, "s2": {"s2": true}, "both": {"s1": "space", "s2": true}}[name]
		var p := P.open(CARDS)
		var st := D.new_state()
		var u := p.uid_of("sw_a")
		var q := D.quote(p, on, u, 0, opts)
		var r := D.reveal(p, on, st, "a1", q)
		var again := A.draw(r["effective"], int(q["n"]), int(r["seed"]))
		t.eq([r["why"], _ids(r["drawn"]), (r["drawn"] as Array).size()], [R.X_OK, Array(again), 2 if bool(opts.get("s2", false)) else 1], "%s：抽取 = 原规则在有效权重上重算" % name)
		rows[name] = {"plain": r["plain"], "eff": r["effective"], "drawn": _ids(r["drawn"]), "seed": r["seed"]}
	print("MOD75_FOUR ", JSON.stringify(rows))
	t.eq([rows["s1"]["plain"], rows["s2"]["plain"], rows["both"]["plain"], rows["s1"]["seed"]], [rows["none"]["plain"], rows["none"]["plain"], rows["none"]["plain"], rows["none"]["seed"]], "原权重与种子四组合相同")
	t.eq([rows["none"]["eff"], rows["s2"]["eff"]], [rows["none"]["plain"], rows["none"]["plain"]], "不加权：有效 = 原")
	var plain: Array = rows["none"]["plain"]
	var eff: Array = rows["s1"]["eff"]
	var ws := 0.0
	var wn := 0.0
	var ps := 0.0
	var pe := 0.0
	for k in plain.size():
		if String(plain[k]["cat"]) == "space":
			ws += float(plain[k]["w"])
			ps += float(plain[k]["p"])
			pe += float(eff[k]["p"])
		else:
			wn += float(plain[k]["w"])
	t.check(is_equal_approx(pe, ws * 2.0 / (ws * 2.0 + wn)), "加权：空间类原权重乘 2 后归一")
	t.check(not is_equal_approx(pe, minf(1.0, ps * 2.0)), "不是把概率直接翻倍（%.3f → %.3f）" % [ps, pe])


static func run_few(t: TestCase) -> void:
	t.begin("MOD-75 · 双选不足两项：拒且不占次数，单抽照可用")
	var on := D.cfg()
	var found := []
	var probe := P.open(CARDS)
	for piece in probe.pieces:
		for s in (piece["rolls"] as Array).size():
			if A.piece_why(piece) == R.X_OK and R.slot_why(piece, s) == R.X_OK and (R.options(String(piece["id"]), piece["rolls"], s)["ok"] as Array).size() < 2:
				found.append([String(piece["key"]), s])
	if found.is_empty():
		t.eq(found, [], "样本里没有只剩一项的合法槽（记入未覆盖）")
		return
	var p := P.open(CARDS)
	var st := D.new_state()
	var u := p.uid_of(String(found[0][0]))
	var q := D.quote(p, on, u, int(found[0][1]), {"s2": true})
	var r := D.reveal(p, on, st, "a1", q)
	t.eq([q["why"], r["why"], A.used(p.record)], [A.X_S2_FEW, A.X_S2_FEW, false], "不足两项：拒，不占本趟")
	var r2 := D.reveal(p, on, st, "a2", D.quote(p, on, u, int(found[0][1])))
	t.eq([r2["why"], A.used(p.record)], [R.X_OK, true], "普通单抽照可用")


static func run_keys_off(t: TestCase) -> void:
	t.begin("MOD-75 · 关加权 / 关双选：拒明确请求并给可用选项，零改动")
	var p := P.open(CARDS)
	var st := D.new_state()
	var u := p.uid_of("sw_a")
	var f0 := JSON.stringify(D.facts(p))
	var off1 := D.cfg({}, {Mod75Keys.PREFER_KEY: false})
	var off2 := D.cfg({}, {Mod75Keys.PAIR_KEY: "x"})
	var q1 := D.quote(p, off1, u, 0, {"s1": "space", "s2": true})
	var q2 := D.quote(p, off2, u, 0, {"s1": "space", "s2": true})
	t.eq([q1["why"], q1["offer"], q2["why"], q2["offer"]], [D.WHY_PREFER_OFF, [{"s1": "", "s2": true}], D.WHY_PAIR_OFF, [{"s1": "space", "s2": false}]], "各给去掉这一项的选项")
	var both := D.cfg({}, {Mod75Keys.PREFER_KEY: false, Mod75Keys.PAIR_KEY: false})
	var r := D.reveal(p, both, st, "a1", D.quote(p, D.cfg(), u, 0, {"s1": "space", "s2": true}))
	t.eq([r["why"], r["offer"], JSON.stringify(D.facts(p)) == f0, (st["done"] as Dictionary).size()], [D.WHY_PREFER_OFF, [{"s1": "", "s2": false}], true, 0], "关项后拒旧报价：不抽、不占")
	var plain := D.reveal(p, both, st, "a2", D.quote(p, both, u, 0))
	t.eq([plain["why"], (plain["drawn"] as Array).size(), plain["effective"] == plain["plain"]], [R.X_OK, 1, true], "两项都关：普通单抽照常")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-75 · 旧报价：走过别的步过期；MOD-22 鉴定总键与待选先后")
	var on := D.cfg()
	var p := P.open(CARDS)
	var st := D.new_state()
	var u := p.uid_of("sw_a")
	var q := D.quote(p, on, u, 0, {"s2": true})
	p.unequip(p.uid_of("kite"))
	var r := D.reveal(p, on, st, "a1", q)
	t.eq([r["why"], A.used(p.record)], [D.WHY_STALE, false], "动作数变了：旧报价拒")
	t.eq(D.quote(p, D.cfg({Mod22AppraiserKeys.APPRAISE_KEY: false}), u, 0, {"s2": true})["why"], Mod22AppraiserGate.WHY_APPRAISE_OFF, "MOD-22 鉴定总键关：先拒")
	var r2 := D.reveal(p, on, st, "a2", D.quote(p, on, u, 0, {"s2": true}))
	t.eq(r2["why"], R.X_OK, "新报价揭晓")
	t.eq(D.quote(p, D.cfg({}, {Mod75Keys.PAIR_KEY: false}), u, 0, {"s2": true})["why"], A.X_PENDING, "待选未结：先回 pending")


static func run_take_load(t: TestCase) -> void:
	t.begin("MOD-75 · 已揭晓：两次读回不重抽，原序采用一次，同号只结一次")
	var on := D.cfg()
	var p := P.open(CARDS)
	var st := D.new_state()
	var u := p.uid_of("sw_a")
	var r := D.reveal(p, on, st, "a1", D.quote(p, on, u, 0, {"s1": "space", "s2": true}))
	var rt := Mod75Run.round_trip(p, {}, {Mod75Keys.PAIR_KEY: false}, st)
	rt = Mod75Run.round_trip(rt[0], rt[1], rt[2], rt[3])
	var q: P07AppraiserCheckPractice = rt[0]
	var c := D.cfg(rt[1], rt[2])
	t.eq([_ids(A.shown(q.record)), Mod75Keys.on(c["m75"], Mod75Keys.PAIR_KEY)], [_ids(r["drawn"]), false], "两次读回：揭晓原序不变，双选键仍关")
	var re := D.reveal(q, c, rt[3], "a1", {})
	t.eq([re["replay"], _ids(re["drawn"])], [true, _ids(r["drawn"])], "同号重发：回首次回执，不重抽")
	var tk := D.take(q, c, rt[3], "t1", 1)
	t.eq([tk["why"], tk["took"]["to"], String(q.piece(u)["rolls"][0]["id"])], [R.X_OK, _ids(r["drawn"])[1], _ids(r["drawn"])[1]], "关双选后仍按原序采用第 2 项")
	var tk2 := D.take(q, c, rt[3], "t1", 0)
	t.eq([tk2["replay"], tk2["took"]["to"], D.take(q, c, rt[3], "t2", 0)["why"]], [true, _ids(r["drawn"])[1], A.X_NOT_SHOWN], "同号改选回首次；换号已无待选")
	var old := Mod75Run.restore(p.to_dict())
	t.eq([old[1], old[2], (old[3]["done"] as Dictionary).size()], [{}, {}, 0], "旧档没有 mod75：原版全开、空请求簿")
