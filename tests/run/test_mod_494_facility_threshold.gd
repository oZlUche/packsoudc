extends RefCounted
## MOD-494：铺子科技派生等级与事件门槛。独立 MetaState + 真实科技定义 + TechService.derive，FacilityAtLeast 走 option_state，对照独立账。

const K := preload("res://core/run/mod_494/mod494_keys.gd")
const B := preload("res://core/run/mod_494/mod494_bench.gd")


static func _agree(t: TestCase, label: String, b: Mod494Bench, want: bool) -> Dictionary:
	var h := b.host()
	var o := b.own()
	t.eq([h.ok, h.asked], [o.ok, o.asked], label + "：门槛与派生级一致")
	t.eq(h.ok, want, label + "：可选 = %s" % str(want))
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var defs := B.tech_defs()
	t.eq(defs.map(func(d: TechDef) -> String: return String(d.effect.get("facility"))), ["market", "smithy"], "真实科技：集市、铁匠铺")
	t.check((defs[0] as TechDef).max_level() >= 2 and (defs[1] as TechDef).max_level() >= 2, "两项科技至少 2 级（%d / %d）" % [(defs[0] as TechDef).max_level(), (defs[1] as TechDef).max_level()])


## 基础级与门槛上下各一；两个铺子互不串级
static func run_base_threshold(t: TestCase) -> void:
	var b := B.make(&"market", 2)
	var r := _agree(t, "未升级，集市要 2 级", b, false)
	t.eq([r.h.market, r.h.smithy, r.h.derived], [1, 1, {}], "两间都是基础 1 级，派生表空")
	b.set_tech("market", 1)
	r = _agree(t, "集市科技 1 级 → 铺子 2 级", b, true)
	t.eq([r.h.market, r.h.smithy], [2, 1], "铁匠铺不跟着升")
	var c := B.make(&"market", 3)
	c.set_tech("market", 1)
	_agree(t, "门槛高一级（3）", c, false)
	var s := B.make(&"smithy", 2)
	s.set_tech("market", 2)
	_agree(t, "集市升了、问铁匠铺 2 级", s, false)
	s.set_tech("smithy", 1)
	_agree(t, "铁匠铺科技 1 级后", s, true)


## 跨档、同档重复应用、撤去科技
static func run_tiers(t: TestCase) -> void:
	var b := B.make(&"smithy", 3)
	b.set_tech("smithy", 2)
	var r := _agree(t, "0 → 2 跨档", b, true)
	t.eq(r.h.smithy, 3, "铁匠铺 3 级")
	TechService.derive(b.meta, b.defs)
	TechService.derive(b.meta, b.defs)
	t.eq(b.host().derived, {"smithy": 3}, "同档重复派生不累加")
	b.set_tech("smithy", 0)
	r = _agree(t, "撤去科技", b, false)
	t.eq([r.h.smithy, r.h.derived], [1, {}], "回到基础 1 级，派生表里那项删掉")


## 空编号、未登记铺子、无局外状态
static func run_odd(t: TestCase) -> void:
	var e := B.make(&"", 1)
	_agree(t, "空编号要 1 级", e, true)
	var e2 := B.make(&"", 2)
	_agree(t, "空编号要 2 级", e2, false)
	var u := B.make(&"bakery", 1)
	u.set_tech("market", 3)
	var r := _agree(t, "未登记铺子 bakery 要 1 级", u, true)
	t.eq(r.h.asked, 1, "未登记铺子按基础 1 级算（不报错）")
	var n := B.make(&"market", 1, {}, false)
	var h := n.host()
	t.eq([h.ok, n.own().ok], [false, false], "无局外状态：连 1 级也不过")


## 存档内容与运行时派生表：派生表不入档，读档后重建；超过满级的级数读档时压回满级
static func run_save(t: TestCase) -> void:
	var b := B.make(&"market", 1)
	var top := (b.defs[0] as TechDef).max_level()
	b.set_tech("market", top)
	var d := b.meta.to_dict()
	t.check(not d.has("facility_levels"), "存档不含派生表")
	t.eq(int((d["tech_levels"] as Dictionary).get("market", 0)), top, "存档只存科技级 %d" % top)
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(d)), ItemDatabase.new(), null, b.defs)
	t.eq([back.facility_level(&"market"), back.facility_level(&"smithy")], [1 + top, 1], "读档后按科技级重建派生值")
	b.meta.tech_levels["market"] = top + 5
	TechService.derive(b.meta, b.defs)
	t.eq(b.meta.facility_level(&"market"), 1 + top + 5, "运行时超满级照派生（不压）")
	var back2 := MetaState.from_dict(JSON.parse_string(JSON.stringify(b.meta.to_dict())), ItemDatabase.new(), null, b.defs)
	t.eq(back2.facility_level(&"market"), 1 + top, "读档压回满级")


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: "y"}]:
		var b := B.make(&"market", 2, raw)
		b.set_tech("market", 1)
		b.set_tech("smithy", 2)
		outs.append(b.host())
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s" % str(raw))
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(&"smithy", 2)
		b.set_tech("smithy", 1)
		b.set_tech("smithy", 0)
		reps.append(JSON.stringify([b.host(), b.own()]))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
