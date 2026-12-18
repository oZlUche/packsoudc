## MOD-68 鉴定后放弃初选与另看一件（[Mod68Config] [Mod68Redraw] [Mod68Run]），全部在 T31 样例（L2-12 演练，持 08S3，
## 同名骨刃 A、B、C 与锁子甲）上跑：A 零槽揭晓 → 放弃 → 另看 C 零槽 → 选定；对照只保留 A、两次放弃、非法槽、同件、旧回调、连按；
## 在首次揭晓、放弃后、C 已揭晓三处关换件并读回；核次数、状态、原词条与实例，不退次、不静默换件、不重抽；
## 未持 08S3 不能强开；关换件不挡普通鉴定与结束拒绝。MOD-22 在（临时配测）时：鉴定总键关 = 不能新鉴定、不能另看。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_redraw.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const RD := Mod68Keys.REDRAW


static func _p(sample := "main") -> P07AppraiserCheckPractice:
	return T.base(sample)


static func _go(p: P07AppraiserCheckPractice, cfg: Mod68Config, rec: Dictionary, what: String, extra := {}) -> Dictionary:
	var q := {"req": "r%d_%d" % [rec["done"].size(), p.acts.size()], "stamp": Mod68Redraw.stamp(p), "do": what}
	q.merge(extra, true)
	return Mod68Redraw.go(p, cfg, rec, q)


static func _uid(p: P07AppraiserCheckPractice, key: String) -> int:
	return p.uid_of(key)


## A 零槽揭晓、放弃
static func _to_refused(p: P07AppraiserCheckPractice, cfg: Mod68Config, rec: Dictionary) -> void:
	_go(p, cfg, rec, "appraise", {"uid": _uid(p, "sw_a"), "slot": 0})
	_go(p, cfg, rec, "take", {"k": -1})


static func _ids(f: Dictionary, p: P07AppraiserCheckPractice, key: String) -> Array:
	return f["pieces"][str(p.uid_of(key))]["ids"]


static func run_config(t: TestCase) -> void:
	t.begin("MOD-68 · 配置：未设置开；false 关；坏值只停本项；原演练不在 = absent；未知键留；MOD-22 键交给它")
	t.check(Mod68Keys.present(), "L2-12 演练在")
	t.eq(Mod68Config.from({}).off_keys(), [] as Array[String], "默认全开")
	var bad := Mod68Config.from({"appraiser.redraw": 0, "zz": 1})
	t.eq([bad.reasons[RD], bad.unknown], ["invalid", {"zz": 1}], "坏值只停本项，未知键原样留")
	t.eq(Mod68Config.from({}, false).reasons[RD], "absent", "原演练不在：absent")
	var back := Mod68Config.from_dict(Mod68Config.from({"appraiser.redraw": false, "appraiser.appraise": false}).to_dict())
	t.eq([back.on(RD), back.raw.has("appraiser.appraise")], [false, true], "读回一致，MOD-22 键原样保留")
	if Mod68Keys.m22_present():
		t.eq([back.have22, back.pending(), back.off_keys()], [true, {}, ["appraiser.redraw", "appraiser.appraise"] as Array[String]], "MOD-22 在：交给它解析，交叉关闭各自列出")
	else:
		t.eq(back.pending(), {"appraiser.appraise": Mod68Keys.WHY_ABSENT}, "MOD-22 不在：它的键记为待接")


static func run_main(t: TestCase) -> void:
	t.begin("MOD-68 · A1 A 零槽揭晓 → 放弃 → 另看 C → 选定；= 原演练")
	var cfg := Mod68Config.from({})
	var p := _p()
	var rec := Mod68Redraw.fresh_rec()
	var f0 := Mod68Redraw.facts(p)
	var r1 := _go(p, cfg, rec, "appraise", {"uid": _uid(p, "sw_a"), "slot": 0})
	var shown_a: Array = Mod68Redraw.page(p, cfg)["shown"]
	t.eq([r1["ok"], Mod68Redraw.page(p, cfg)["state"], shown_a.size()], [true, "shown", 1], "A 零槽揭晓一条")
	var r2 := _go(p, cfg, rec, "take", {"k": -1})
	var pg := Mod68Redraw.page(p, cfg)
	var keys: Array = (pg["others"] as Array).filter(func(e: Dictionary) -> bool: return String(e["why"]) == "").map(func(e: Dictionary) -> String: return String(e["key"]))
	t.eq([r2["ok"], pg["state"], pg["can_end"], keys.has("sw_b"), keys.has("sw_c"), keys.has("sw_a")], [true, "refused", true, true, true, false], "放弃：拒绝开着，可另看 B、C，不含 A")
	var r3 := _go(p, cfg, rec, "other", {"uid": _uid(p, "sw_c"), "slot": 0})
	var pg3 := Mod68Redraw.page(p, cfg)
	t.eq([r3["ok"], pg3["state"], pg3["round"], pg3["current"]["uid"], pg3["current"]["slot"]], [true, "shown", 2, _uid(p, "sw_c"), 0], "另看 C 零槽：揭晓在 C 的零槽")
	var c_new: String = pg3["shown"][0]
	var r4 := _go(p, cfg, rec, "take", {"k": 0})
	var f := Mod68Redraw.facts(p)
	t.eq([r4["ok"], f["state"], _ids(f, p, "sw_a"), _ids(f, p, "sw_c")[0], _ids(f, p, "sw_b"), f["left"]],
		[true, "done", _ids(f0, p, "sw_a"), c_new, _ids(f0, p, "sw_b"), f0["left"]], "选定：C 零槽换成新词条，A、B 原样，预查次数不变")
	t.eq([f["took"]["uid"], f["took"]["slot"], f["gave_up"].size()], [_uid(p, "sw_c"), 0, 1], "记录：采用在 C 零槽，放弃了 A 的一条")
	var o := _p()
	o.appraise(o.uid_of("sw_a"), 0)
	o.appraise_take(-1)
	o.appraise_other(o.uid_of("sw_c"), 0)
	o.appraise_take(0)
	t.eq(Mod68Redraw.facts(o)["pieces"], f["pieces"], "全开 = 原演练直接调用（同抽取流、同实例）")


static func run_contrast(t: TestCase) -> void:
	t.begin("MOD-68 · 对照：只保留 A、两次放弃、非法槽、同件、旧回调、连按")
	var cfg := Mod68Config.from({})
	var k := _p()
	var rk := Mod68Redraw.fresh_rec()
	var f0 := Mod68Redraw.facts(k)
	_to_refused(k, cfg, rk)
	var e := _go(k, cfg, rk, "end")
	var fk := Mod68Redraw.facts(k)
	t.eq([e["ok"], fk["state"], fk["pieces"], fk["used"]], [true, "done", f0["pieces"], true], "只保留 A：拒绝结束，词条全原样，本趟鉴定已用")
	t.eq(_go(k, cfg, rk, "appraise", {"uid": _uid(k, "sw_b"), "slot": 0})["why"], "used", "之后再鉴定：本趟已用（不退次）")
	var two := _p()
	var r2 := Mod68Redraw.fresh_rec()
	_to_refused(two, cfg, r2)
	_go(two, cfg, r2, "other", {"uid": _uid(two, "sw_c"), "slot": 0})
	var t2 := _go(two, cfg, r2, "take", {"k": -1})
	var f2 := Mod68Redraw.facts(two)
	t.eq([t2["ok"], f2["state"], f2["pieces"]], [true, "done", f0["pieces"]], "两次放弃：结束，词条全原样")
	t.eq(_go(two, cfg, r2, "other", {"uid": _uid(two, "sw_b"), "slot": 0})["why"], "not_refused", "两次放弃后不能再另看（不重抽）")
	var bad := _p()
	var rb := Mod68Redraw.fresh_rec()
	_to_refused(bad, cfg, rb)
	var fb := Mod68Redraw.facts(bad)
	t.eq(_go(bad, cfg, rb, "other", {"uid": _uid(bad, "sw_c"), "slot": 9})["why"], "bad_slot", "非法槽：拒绝")
	t.eq(_go(bad, cfg, rb, "other", {"uid": _uid(bad, "sw_a"), "slot": 0})["why"], "same", "同一件 A：拒绝")
	t.eq(Mod68Redraw.facts(bad), fb, "拒绝不写：状态、次数、词条不变")
	var s0 := Mod68Redraw.stamp(bad)
	var ok := Mod68Redraw.go(bad, cfg, rb, {"req": "x1", "stamp": s0, "do": "other", "uid": _uid(bad, "sw_c"), "slot": 0})
	var dup := Mod68Redraw.go(bad, cfg, rb, {"req": "x1", "stamp": s0, "do": "other", "uid": _uid(bad, "sw_c"), "slot": 0})
	var old := Mod68Redraw.go(bad, cfg, rb, {"req": "x2", "stamp": s0, "do": "other", "uid": _uid(bad, "sw_b"), "slot": 0})
	t.eq([ok["ok"], dup["replay"], old["why"], Mod68Redraw.page(bad, cfg)["current"]["uid"]], [true, true, "stale", _uid(bad, "sw_c")], "连按回首次回执；旧页回调 stale，不改到 B")
	t.eq(Mod68Redraw.go(bad, cfg, rb, {"stamp": s0, "do": "end"})["why"], "no_request", "没有请求号：拒绝")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-68 · 关换件：首次揭晓后、放弃后、C 已揭晓后，各自读回两次")
	var on := Mod68Config.from({})
	var off := Mod68Config.without([RD])
	# 1 首次揭晓后
	var p := _p()
	var rec := Mod68Redraw.fresh_rec()
	_go(p, on, rec, "appraise", {"uid": _uid(p, "sw_a"), "slot": 0})
	var shown: Array = Mod68Redraw.page(p, on)["shown"]
	p = p.round_trip().round_trip()
	var back := Mod68Run.round_trip(off, rec)
	back = Mod68Run.round_trip(back[0], back[1])
	t.eq([Mod68Redraw.page(p, back[0])["shown"], Mod68Redraw.page(p, back[0])["redraw"]], [shown, "disabled"], "首次揭晓后关、读回：结果原样（不重抽）")
	var k := _go(p, back[0], back[1], "take", {"k": -1})
	var pg := Mod68Redraw.page(p, back[0])
	var any_ok := (pg["others"] as Array).any(func(o: Dictionary) -> bool: return String(o["why"]) == "")
	t.eq([k["ok"], pg["state"], any_ok, (pg["others"] as Array)[0]["why"]], [true, "refused", false, "disabled"], "放弃照常、拒绝开着；页面另看全不可选（disabled）")
	var fx := Mod68Redraw.facts(p)
	t.eq([_go(p, back[0], back[1], "other", {"uid": _uid(p, "sw_c"), "slot": 0})["why"], Mod68Redraw.facts(p)], ["disabled", fx], "确认另看：同一原因拒绝，不抽、不写")
	t.eq([_go(p, back[0], back[1], "end")["ok"], Mod68Redraw.facts(p)["state"]], [true, "done"], "结束拒绝照常")
	# 2 放弃后
	var q := _p()
	var rq := Mod68Redraw.fresh_rec()
	_to_refused(q, on, rq)
	var fq := Mod68Redraw.facts(q)
	q = q.round_trip().round_trip()
	var bq := Mod68Run.round_trip(off, rq)
	bq = Mod68Run.round_trip(bq[0], bq[1])
	t.eq([_go(q, bq[0], bq[1], "other", {"uid": _uid(q, "sw_c"), "slot": 0})["why"], Mod68Redraw.facts(q)], ["disabled", fq], "放弃后关、读回：另看拒绝，状态与词条不变")
	var bq2 := Mod68Run.round_trip(on, bq[1])
	var again := _go(q, bq2[0], bq2[1], "other", {"uid": _uid(q, "sw_c"), "slot": 0})
	var ref := _p()
	_to_refused(ref, on, Mod68Redraw.fresh_rec())
	ref.appraise_other(ref.uid_of("sw_c"), 0)
	t.eq([again["ok"], Mod68Redraw.page(q, on)["shown"]], [true, Mod68Redraw.page(ref, on)["shown"]], "再开后另看 C：抽到的和一直开着相同（抽取流没被消耗）")
	# 3 C 已揭晓后
	var c := _p()
	var rc := Mod68Redraw.fresh_rec()
	_to_refused(c, on, rc)
	_go(c, on, rc, "other", {"uid": _uid(c, "sw_c"), "slot": 0})
	var cs: Array = Mod68Redraw.page(c, on)["shown"]
	c = c.round_trip().round_trip()
	var bc := Mod68Run.round_trip(off, rc)
	bc = Mod68Run.round_trip(bc[0], bc[1])
	var tk := _go(c, bc[0], bc[1], "take", {"k": 0})
	var fc := Mod68Redraw.facts(c)
	t.eq([tk["ok"], _ids(fc, c, "sw_c")[0], fc["took"]["uid"]], [true, cs[0], _uid(c, "sw_c")], "C 已揭晓后关、读回：仍在 C 零槽采用一次")
	t.eq(_go(c, bc[0], bc[1], "take", {"k": 0})["why"], "not_shown", "再采用：没有待选（只一次）")
	# 关换件不挡普通鉴定
	var n := _p()
	t.eq(_go(n, off, Mod68Redraw.fresh_rec(), "appraise", {"uid": _uid(n, "sw_a"), "slot": 0})["ok"], true, "关换件：普通鉴定照常")
	t.eq((Mod68Run.restore({})[0] as Mod68Config).off_keys(), [] as Array[String], "旧档：全开")
	var got := Mod68Run.round_trip(Mod68Config.from({"appraiser.redraw": "x"}), rc)
	got = Mod68Run.round_trip(got[0], got[1])
	t.eq([(got[0] as Mod68Config).reasons[RD], (got[1]["done"] as Dictionary).size()], ["invalid", 3], "开关（含坏值）与已答确认两次读回")


static func run_held(t: TestCase) -> void:
	t.begin("MOD-68 · 未持 08S3 不能强开；MOD-22 鉴定总键")
	var on := Mod68Config.from({})
	var p := _p(T.SM_NO_S3)
	var rec := Mod68Redraw.fresh_rec()
	_to_refused(p, on, rec)
	var pg := Mod68Redraw.page(p, on)
	t.eq([pg["state"], pg["held_s3"], pg["others"], _go(p, on, rec, "other", {"uid": _uid(p, "sw_c"), "slot": 0})["why"]], ["done", false, [], "not_refused"], "未持 08S3：放弃即结束，换件开着也另看不了")
	if not Mod68Keys.m22_present():
		var cfg := Mod68Config.from({"appraiser.appraise": false})
		var q0 := _p()
		t.eq([_go(q0, cfg, Mod68Redraw.fresh_rec(), "appraise", {"uid": _uid(q0, "sw_a"), "slot": 0})["ok"], cfg.pending()], [true, {"appraiser.appraise": Mod68Keys.WHY_ABSENT}], "MOD-22 不在：鉴定照原演练，它的键记待接")
		return
	var no := Mod68Config.from({"appraiser.appraise": false})
	var q := _p()
	t.eq(_go(q, no, Mod68Redraw.fresh_rec(), "appraise", {"uid": _uid(q, "sw_a"), "slot": 0})["why"], "mod22:appraise_off", "鉴定总键关：不能新鉴定")
	var r := _p()
	var rr := Mod68Redraw.fresh_rec()
	_to_refused(r, on, rr)
	var fr := Mod68Redraw.facts(r)
	t.eq([_go(r, no, rr, "other", {"uid": _uid(r, "sw_c"), "slot": 0})["why"], Mod68Redraw.facts(r)], ["mod22:appraise_off", fr], "鉴定总键关：另看也拒绝，不写")
	var s := _p()
	var rs := Mod68Redraw.fresh_rec()
	_go(s, on, rs, "appraise", {"uid": _uid(s, "sw_a"), "slot": 0})
	t.eq(_go(s, no, rs, "take", {"k": 0})["ok"], true, "已揭晓的待选：鉴定总键关也照原件原槽采用一次")
