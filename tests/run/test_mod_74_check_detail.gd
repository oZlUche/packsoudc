## MOD-74 双槽预查与区间显示（[Mod74Keys] [Mod74Check] [Mod74Run]），在 L2-12 原鉴定演练与 MOD-22 闸门上跑：
## 同件两合法槽同查只扣 1 次；关双槽拒两槽请求并给单槽选项、单槽查区间照常；关区间拒带区间请求并给普通查选项、双槽普通查照常；
## 重复槽、固定槽、越界、无合法类别、余次用尽、已查回看；拒单不进原演练（不扣、不写、不关 08S3 窗口、不改搜索风险）；坏值只停本项；
## 请求单过期与两次读回。
extends RefCounted

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const C := preload("res://core/run/mod_74/mod74_check.gd")

const CARDS := ["08P2", "08S4", "08S3"]


static func _f(p: P07AppraiserCheckPractice) -> String:
	return JSON.stringify(C.facts(p))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-74 · 键：未设 = 开；真假照用；坏值只停本项；开发覆盖只能关")
	var r := Mod74Keys.resolve({Mod74Keys.DOUBLE_KEY: "x"}, {Mod74Keys.RANGE_KEY: true})
	t.eq([Mod74Keys.on(r, Mod74Keys.DOUBLE_KEY), Mod74Keys.why(r, Mod74Keys.DOUBLE_KEY), Mod74Keys.on(r, Mod74Keys.RANGE_KEY)], [false, "bad_value", true], "坏值停双槽，区间照开")
	var d := Mod74Keys.resolve({}, {Mod74Keys.RANGE_KEY: false, Mod74Keys.DOUBLE_KEY: 3})
	t.eq([Mod74Keys.why(d, Mod74Keys.RANGE_KEY), Mod74Keys.on(d, Mod74Keys.DOUBLE_KEY), d["keys"][Mod74Keys.DOUBLE_KEY]["notes"]], ["dev_off", true, ["dev_bad"]], "开发覆盖只能关；坏覆盖只记")


static func run_double(t: TestCase) -> void:
	t.begin("MOD-74 · 双槽：同查只扣 1；关后拒两槽并给单槽选项，单槽查区间照常")
	var on := C.cfg()
	var p := P.open(CARDS)
	var u := p.uid_of("sw_b")
	var o := C.options(p, on, u)
	t.eq([o["slots"], o["top"], o["left"]], [[0, 1], 2, 3], "两合法槽，单次上限 2，余 3")
	t.eq([C.check(p, on, u, [0, 1]), p.left(), R.seen_slots(p.record, u)], [R.X_OK, 2, [0, 1]], "同查两槽：只扣 1")
	var off := C.cfg({}, {Mod74Keys.DOUBLE_KEY: false})
	var q := P.open(CARDS)
	var f0 := _f(q)
	var lk := C.look(q, off, u, [0, 1], {"slot": 1, "cat": "numeric"})
	t.eq([lk["why"], lk["offer"], _f(q) == f0], [C.WHY_DOUBLE_OFF, [{"slots": [0], "s4": {}}, {"slots": [1], "s4": {"slot": 1, "cat": "numeric"}}], true], "关双槽：拒并给单槽选项（区间留在它那一槽）")
	t.eq([C.check(q, off, u, [0, 1]), _f(q) == f0, C.options(q, off, u)["top"]], [C.WHY_DOUBLE_OFF, true, 1], "提交也拒、零改动；上限显示 1")
	var one := C.look(q, off, u, [1], {"slot": 1, "cat": "numeric"})
	t.eq([one["why"], one["cost"], (one["s4"] as Dictionary).has("min")], [R.X_OK, 1, true], "关双槽仍可单槽查区间")
	t.eq([C.check(q, off, u, [1], {"slot": 1, "cat": "numeric"}), q.left()], [R.X_OK, 2], "单槽带区间成交扣 1")


static func run_range(t: TestCase) -> void:
	t.begin("MOD-74 · 区间：关后拒带区间请求并给普通查选项，双槽普通查照常")
	var off := C.cfg({}, {Mod74Keys.RANGE_KEY: false})
	var p := P.open(CARDS)
	var mail := p.uid_of("mail")
	var f0 := _f(p)
	var lk := C.look(p, off, mail, [0], {"slot": 0, "cat": "space"})
	t.eq([lk["why"], lk["offer"], _f(p) == f0, C.options(p, off, mail)["cats"]], [C.WHY_RANGE_OFF, [{"slots": [0], "s4": {}}], true, {}], "关区间：拒并给普通查；可选类别不显示")
	var u := p.uid_of("sw_b")
	t.eq([C.check(p, off, u, [0, 1]), p.left()], [R.X_OK, 2], "关区间仍可双槽普通查")
	var on := C.cfg()
	t.eq((C.options(P.open(CARDS), on, mail)["cats"] as Dictionary).keys(), [0], "开着：mail 槽 0 给可选类别")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-74 · 原规则拒单：重复槽、固定槽、越界、无合法类别、余次用尽、已查回看")
	var on := C.cfg()
	var p := P.open(CARDS)
	var u := p.uid_of("sw_b")
	var f0 := _f(p)
	var rows := [C.check(p, on, u, [0, 0]), C.check(p, on, p.uid_of("plate"), [0]), C.check(p, on, u, [5]),
		C.check(p, on, p.uid_of("mail"), [0], {"slot": 0, "cat": "zz"}), C.check(p, on, u, [0, 1, 0]), C.check(p, on, p.uid_of("buckler"), [0])]
	t.eq([rows, _f(p) == f0], [[R.X_BAD_SLOT, R.X_FIXED, R.X_BAD_SLOT, R.X_S4_CAT, R.X_TOO_MANY, R.X_SOURCE], true], "六种拒单：零改动")
	C.check(p, on, u, [0])
	C.check(p, on, p.uid_of("sw_a"), [0])
	C.check(p, on, p.uid_of("mail"), [0])
	t.eq([p.left(), C.check(p, on, p.uid_of("sw_c"), [0])], [0, R.X_NO_CHECKS], "三次用尽：再查新槽拒")
	var again := C.look(p, on, u, [0])
	t.eq([again["why"], again["again"], again["cost"], C.check(p, on, u, [0], {"slot": 0, "cat": "numeric"})], [R.X_OK, true, 0, R.X_S4_AGAIN], "已查回看：不扣；回看不加区间")


static func run_side_effects(t: TestCase) -> void:
	t.begin("MOD-74 · 拒单不进原演练：08S3 窗口、搜索风险、鉴定资格都不变")
	var on := C.cfg()
	var p := P.open(CARDS)
	p.appraise(p.uid_of("sw_a"), 0)
	p.appraise_take(-1)
	var st0 := A.state(p.record)
	var f0 := _f(p)
	var off := C.cfg({}, {Mod74Keys.DOUBLE_KEY: false})
	t.eq([C.check(p, off, p.uid_of("sw_b"), [0, 1]), C.check(p, on, p.uid_of("sw_b"), [0, 0]), A.state(p.record), _f(p) == f0], [C.WHY_DOUBLE_OFF, R.X_BAD_SLOT, st0, true], "本层两种拒单：状态与搜索风险原样")
	var raw := P.from_dict(p.to_dict())
	raw.check(raw.uid_of("sw_b"), [0, 0])
	t.eq(A.state(raw.record) == st0, false, "对照：直接调原演练的拒单会关掉 08S3 窗口")
	var s := P.open(["08S2", "08P2"])
	s.appraise(s.uid_of("sw_a"), 0, {"s2": true})
	t.eq(C.check(s, off, s.uid_of("sw_b"), [0, 1]), A.X_PENDING, "待选未结：先回 pending（不先报双槽关）")


static func run_requests(t: TestCase) -> void:
	t.begin("MOD-74 · 请求单：中间走过别的步拒；两次读回后旧单照核")
	var on := C.cfg()
	var p := P.open(CARDS)
	var u := p.uid_of("sw_b")
	var req := C.request(p, u, [0, 1])
	C.check(p, on, p.uid_of("mail"), [0])
	t.eq([C.submit(p, on, req), p.left()], [Mod22AppraiserGate.WHY_STALE, 2], "动作数变了：拒")
	var req2 := C.request(p, u, [0, 1])
	var rt := Mod74Run.round_trip(p, {}, {Mod74Keys.DOUBLE_KEY: false})
	rt = Mod74Run.round_trip(rt[0], rt[1], rt[2])
	var q: P07AppraiserCheckPractice = rt[0]
	var c := C.cfg(rt[1], rt[2])
	t.eq([C.submit(q, c, req2), q.left()], [C.WHY_DOUBLE_OFF, 2], "两次读回：开关原样，双槽仍关")
	var c_on := C.cfg(rt[1], {})
	t.eq([C.submit(q, c_on, req2), q.left(), C.submit(q, c_on, req2)], [R.X_OK, 1, Mod22AppraiserGate.WHY_STALE], "重开后旧单成交一次，再交过期")
	var old := Mod74Run.restore(p.to_dict())
	t.eq([old[1], old[2]], [{}, {}], "旧档没有 mod74：原版全开")
	t.eq(C.check(q, C.cfg({Mod22AppraiserKeys.CHECK_KEY: false}), u, [0]), Mod22AppraiserGate.WHY_CHECK_OFF, "MOD-22 预查总键关：先拒")
