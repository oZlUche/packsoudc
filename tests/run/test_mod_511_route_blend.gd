extends RefCounted
## MOD-511：路线风格向周边节点传播与权重混合。手搭图读 RingTypeAssigner 的 _nearest_style / _weights_for / _blend_mix，对照独立账。

const K := preload("res://core/run/mod_511/mod511_keys.gd")
const B := preload("res://core/run/mod_511/mod511_bench.gd")
const RING := {"battle": 6.0, "search": 2.0}
const STYLES := {"fight": {"battle": 3.0, "elite": 1.0}, "loot": {"search": 1.0, "shop": 1.0}, "calm": {}, "zero": {"battle": 0.0}}
## 1(fight)-2(fight+loot)-3(loot)；4 只挨 2；5 只挨 1；6 挨 1 与 3；7(fight)，8 挨 1 与 7；10 挨 5；
## 11-12-13-14-15-1 链；16(ghost 未定义)-17；18(calm)-19；20(zero)-21；22 孤点
const EDGES := [[1, 2], [2, 3], [4, 2], [5, 1], [6, 1], [6, 3], [8, 1], [8, 7], [10, 5],
	[11, 12], [12, 13], [13, 14], [14, 15], [15, 1], [16, 17], [18, 19], [20, 21]]
const ROUTES := [["fight", [1, 2]], ["loot", [2, 3]], ["fight", [7]], ["ghost", [16]], ["calm", [18]], ["zero", [20]]]


static func _b(raw: Variant = {}) -> Mod511Bench:
	return B.make(22, EDGES, ROUTES, STYLES, RING, raw)


static func _agree(t: TestCase, label: String, b: Mod511Bench, id: int, want: String, depth: int) -> Dictionary:
	var h := b.host(id)
	var o := b.own_style(id)
	t.eq([h.style, o.style], [want, want], label + "：最近风格 = %s" % (want if want != "" else "无"))
	t.eq(o.depth, depth, label + "：第 %d 层命中" % depth)
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(_b({K.KEY: false}).own_style(5), {}, "明细关：独立账为空")
	t.eq(_b({K.KEY: false}).host(5), _b().host(5), "明细关不改宿主")


static func run_nearest(t: TestCase) -> void:
	var b := _b()
	_agree(t, "5 只挨 1", b, 5, "fight", 1)
	var r := _agree(t, "4 只挨共享点 2", b, 4, "", 1)
	t.eq(r.o.seen_styles, ["fight", "loot"], "共享点两种风格一起算")
	r = _agree(t, "6 同距异风格", b, 6, "", 1)
	t.eq(r.o.seen_styles, ["fight", "loot"], "1、3 同在第一层")
	_agree(t, "8 同距同风格（两条 fight）", b, 8, "fight", 1)
	_agree(t, "10 多一层", b, 10, "fight", 2)
	_agree(t, "12 恰好第 4 层（上界）", b, 12, "fight", 4)
	_agree(t, "11 第 5 层（越界）", b, 11, "", -1)
	r = _agree(t, "17 挨未定义风格", b, 17, "", 1)
	t.eq(r.o.seen_styles, ["ghost"], "碰到的是 ghost，配置里没有")
	_agree(t, "22 孤点", b, 22, "", -1)


static func run_weights(t: TestCase) -> void:
	var b := _b()
	var w5: Dictionary = b.host(5).weights
	t.eq(w5, B.own_blend(RING, STYLES.fight), "fight 旁：权重 = 独立账混合")
	t.eq(w5, {"battle": 6.0, "elite": 1.0, "search": 1.0}, "环一半 + 风格按环总量归一一半；elite 只在风格表里")
	t.eq(B.shares(w5), {"total": 8.0, "share": {"battle": 0.75, "elite": 0.125, "search": 0.125}}, "总量保持 8，份额 3/4、1/8、1/8")
	t.eq(w5.keys(), ["battle", "elite", "search"], "键按字母序（不改键序）")
	t.eq(B.shares(b.host(6).weights), B.shares(RING), "异风格：照环权重")
	t.eq(b.host(11).weights, RING, "越界：照环权重")
	t.eq(b.host(19).weights, RING, "风格表为空：不混合")
	var w21: Dictionary = b.host(21).weights
	t.eq(w21, B.own_blend(RING, STYLES.zero), "风格表总量为零：= 独立账")
	t.eq(B.shares(w21), {"total": 4.0, "share": {"battle": 0.75, "search": 0.25}}, "总量为零：只留环一半，总量从 8 减到 4，份额不变")
	var w3: Dictionary = b.host(4).weights
	t.eq(w3, RING, "共享点旁：照环权重")


static func run_blend_static(t: TestCase) -> void:
	var ring := {"a": 2.0, "b": 2.0}
	var mix := {"b": 1.0, "c": 3.0}
	var r0 := ring.duplicate()
	var m0 := mix.duplicate()
	var out := RingTypeAssigner._blend_mix(ring, mix)
	t.eq(out, B.own_blend(ring, mix), "两表独有键：= 独立账")
	t.eq(out, {"a": 1.0, "b": 1.5, "c": 1.5}, "a 只在环、c 只在风格、b 两边都有")
	t.eq([ring, mix], [r0, m0], "调用后原表不变")
	t.eq(RingTypeAssigner._blend_mix({}, mix), {"b": 0.0, "c": 0.0}, "环表为空：风格键都是 0")
	t.eq(RingTypeAssigner._blend_mix(ring, {"x": -1.0, "y": 1.0}), {"a": 1.0, "b": 1.0}, "风格总量为零（正负相抵）：只留环一半")
	var b := _b()
	var before: Dictionary = b.conf.ring_template.type_weights.duplicate()
	var mix_before: Dictionary = b.conf.style_by_id(&"fight").mix.duplicate()
	b.host(5)
	t.eq([b.conf.ring_template.type_weights, b.conf.style_by_id(&"fight").mix], [before, mix_before], "查权重不改配置里的环表与风格表")


static func run_real(t: TestCase) -> void:
	var r := B.real(3)
	t.check(r.off_route > 0 and r.routes > 0, "真实环图：%d 条路线、%d 个路线外点、%d 个写了 near_style" % [r.routes, r.off_route, r.tagged])
	t.eq(r.mismatch, [], "写了 near_style 的点与独立账逐点一致")
