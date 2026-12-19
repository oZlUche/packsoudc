extends RefCounted
## MOD-467：容器标签与临时准入条件的执行顺序。可计数的临时回调 + 独立标签真值表，区分未调用、明确拒绝、没有空间。

const K := preload("res://core/run/mod_467/mod467_keys.gd")
const G := preload("res://core/run/mod_467/mod467_gate.gd")
const F := preload("res://core/run/mod_467/mod467_filter.gd")


static func _def(id: String, tags: Array) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(["1"])
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(x))
	d.tags = t
	return d


static func _grid(only: Array, reject: Array, sz: Vector2i = Vector2i(3, 1)) -> GridInventory:
	var g := GridInventory.new(sz, 1)
	for x in only:
		g.only_tags.append(StringName(x))
	for x in reject:
		g.reject_tags.append(StringName(x))
	return g


static func _sn(a: Array) -> Array:
	return a.map(func(x: Variant) -> StringName: return StringName(x))


## 一行：真值表 vs 宿主 accepts 与回调次数
static func _row(t: TestCase, label: String, only: Array, reject: Array, tags: Array, refuse: bool) -> void:
	var g := _grid(only, reject)
	var f := F.new()
	f.bind_to(g)
	var d := _def("m467_x", tags)
	if refuse:
		f.refuse.append("m467_x")
	var m := G.truth(_sn(only), _sn(reject), _sn(tags), true, true, not refuse)
	var ok := g.accepts(d)
	t.eq([ok, f.calls > 0], [m["stage"] == "ok", m["asks"]], label + "：准入 %s，回调%s被问（真值表：%s）" % [str(m["stage"] == "ok"), "" if m["asks"] else "没", m["stage"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-467 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0.5}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(G.detail({}, {}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(G.detail({"a": 1}, {"b": 2}).has("model"), true, "缺键：照常出明细")


static func run_truth(t: TestCase) -> void:
	t.begin("MOD-467 · 标签真值表与回调先后")
	var g := _grid(["a"], [])
	var f := F.new()
	f.bind_to(g)
	t.eq([g.accepts(null), f.calls], [false, 0], "空定义：直接拒，回调不问（只查准入，不看空间）")
	_row(t, "同时命中允许表与拒绝表", ["a"], ["b"], ["a", "b"], false)
	_row(t, "只命中允许表之一", ["a", "c"], [], ["c"], false)
	_row(t, "一个允许标签都没命中", ["a", "c"], [], ["x"], false)
	_row(t, "只命中拒绝表", [], ["b"], ["b", "x"], false)
	_row(t, "标签都过、回调拒绝", ["a"], ["b"], ["a"], true)
	_row(t, "无标签限制、回调放行", [], [], [], false)


static func run_outcomes(t: TestCase) -> void:
	t.begin("MOD-467 · 放入的四种结果：未调用就拒、回调拒绝、没有空间、放入")
	var g := _grid(["a"], ["b"], Vector2i(2, 1))
	var f := F.new()
	f.bind_to(g)
	f.refuse.append("m467_no")
	var not_asked := G.try_add(g, ItemInstance.create(_def("m467_tag", ["x"])), f)
	t.eq([not_asked["result"], not_asked["calls"], not_asked["changed"], not_asked["owner"]], ["not_asked", 0, 0, 0], "标签不过：回调一次都没问，不发信，不归属")
	var refused := G.try_add(g, ItemInstance.create(_def("m467_no", ["a"])), f)
	t.eq([refused["result"], refused["calls"], refused["changed"], refused["owner"]], ["refused", 1, 0, 0], "标签过、回调拒绝：放入时问 1 次就停，不发信")
	var p1 := G.try_add(g, ItemInstance.create(_def("m467_ok", ["a"])), f)
	var p2 := G.try_add(g, ItemInstance.create(_def("m467_ok", ["a"])), f)
	t.eq([p1["result"], p1["changed"], p1["placed"], p1["owner"], p2["result"]], ["placed", 1, 1, 1, "placed"], "放入：changed、placed 各一次，归属容器 1；第二件也放入")
	t.eq([p1["calls"], p2["calls"]], [3, 4], "放入时回调被问的次数随试过的格子增加：找位 1 次 + 每个试的落点 1 次 + 真放 1 次（3、4）")
	var full := G.try_add(g, ItemInstance.create(_def("m467_ok", ["a"])), f)
	t.eq([full["result"], full["calls"], full["changed"], full["owner"]], ["no_room", 3, 0, 0], "满盘：准入但没有空间，回调被问 3 次（找位 1 + 两格各 1），不发信")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-467 · JSON 往返：标签跟存档，回调不进存档，重新绑定前后对比")
	var db := ItemDatabase.new()
	for d in [_def("m467_ok", ["a"]), _def("m467_no", ["a"])]:
		db.register(d)
	var g := _grid(["a"], ["b"])
	var f := F.new()
	f.bind_to(g)
	f.refuse.append("m467_no")
	var d0 := g.to_dict()
	d0["accept_tags"] = ["zzz"]
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(d0)), db)
	t.eq([back.only_tags, back.reject_tags, back.accept_filter.is_valid(), back.to_dict().has("accept_tags")], [_sn(["a"]), _sn(["b"]), false, false],
		"读回：允许 / 拒绝标签都在；回调没有（不是存档字段）；旧档的 accept_tags 不读也不写回")
	var before := G.try_add(back, ItemInstance.create(db.get_def(&"m467_no")), null)
	t.eq([before["result"], before["owner"]], ["placed", 1], "重新绑定回调之前：原先被回调拒绝的那件这回放进去了")
	var f2 := F.new()
	f2.refuse.append("m467_no")
	f2.bind_to(back)
	var after := G.try_add(back, ItemInstance.create(db.get_def(&"m467_no")), f2)
	t.eq([after["result"], after["changed"], after["owner"]], ["refused", 0, 0], "重新绑定之后：同样的件又被拒，不发信、不归属")
	var tagged := G.try_add(back, ItemInstance.create(_def("m467_tag", ["b", "a"])), f2)
	t.eq([tagged["result"], tagged["calls"]], ["not_asked", 0], "标签规则读回后照旧先于回调：命中拒绝表的不问回调")
