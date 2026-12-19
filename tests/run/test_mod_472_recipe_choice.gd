extends RefCounted
## MOD-472：配方双料匹配与首个可用定义。宿主 RecipeDef.find / matches 对照独立索引。

const K := preload("res://core/run/mod_472/mod472_keys.gd")
const IX := preload("res://core/run/mod_472/mod472_index.gd")
const P := preload("res://core/run/mod_472/mod472_probe.gd")


static func _r(id: String, inputs: Array, output: String, adj: bool = true) -> RecipeDef:
	var r := RecipeDef.new()
	r.id = StringName(id)
	var a: Array[StringName] = []
	for x in inputs:
		a.append(StringName(x))
	r.inputs = a
	r.output = StringName(output)
	r.adjacent = adj
	return r


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq([IX.key_of(&"b", &"a"), IX.key_of(&"a", &"b"), IX.key_of(&"a", &"a")], ["a+b", "a+b", "a*2"], "键与先后无关，同料记次数")


## 交换输入、同料与异料
static func run_swap_same(t: TestCase) -> void:
	var list := [_r("r_ab", ["a", "b"], "x"), _r("r_aa", ["a", "a"], "y")]
	var p := P.new(list)
	t.eq([p.ask(&"a", &"b"), p.ask(&"b", &"a")], ["r_ab", "r_ab"], "交换输入命中同一条")
	t.eq(p.ask(&"a", &"a"), "r_aa", "同料双份")
	t.eq([p.ask(&"b", &"b"), p.ask(&"a", &"c")], ["", ""], "同料只有一种对不上 / 异料对不上")
	t.eq(p.first_diff(), {}, "宿主与索引一致")


## 空位与长度异常
static func run_blank_len(t: TestCase) -> void:
	var list := [_r("r_one", ["a"], "x"), _r("r_three", ["a", "b", "c"], "y"), _r("r_blank", ["", "a"], "z"), _r("r_zero", [], "w")]
	var p := P.new(list)
	t.eq(p.ix.bad_len.map(func(h: Dictionary) -> Array: return [h.id, h.size]), [["r_one", 1], ["r_three", 3], ["r_zero", 0]], "长度不是 2 的单列，不进索引")
	t.eq([p.ask(&"a", &"b"), p.ask(&"a", &"a")], ["", ""], "长度异常的永不命中")
	t.eq(p.ask(&"a", &""), "r_blank", "空位：带空标识的配方被空查询命中（宿主不拦）")
	t.eq(p.ix.blank, [2], "空位配方单列")
	t.eq(p.first_diff(), {}, "一致")


## 旧 adjacent 为假：原始匹配命中，但不可选
static func run_adjacent_off(t: TestCase) -> void:
	var list := [_r("r_off", ["a", "b"], "x", false), _r("r_on", ["b", "a"], "y")]
	var p := P.new(list)
	t.eq(p.ask(&"a", &"b"), "r_on", "跳过 adjacent 为假的，选下一条")
	t.eq(p.rows[0].host_raw, ["r_off", "r_on"], "原始双料匹配两条都中")
	var q := P.new([_r("r_off", ["a", "b"], "x", false)])
	t.eq(q.ask(&"a", &"b"), "", "只有假的：选不到")
	t.eq(q.ix.pick(&"a", &"b").reason, "only_off", "原因：只有已停用的")
	t.eq(q.ix.pick(&"a", &"c").reason, "none", "原因：没有命中")
	t.eq([p.first_diff(), q.first_diff()], [{}, {}], "一致")


## 两张同料不同产物：交换次序，首选跟着变
static func run_order(t: TestCase) -> void:
	var r1 := _r("r_1", ["a", "b"], "x")
	var r2 := _r("r_2", ["b", "a"], "y")
	var p := P.new([r1, r2])
	var q := P.new([r2, r1])
	t.eq([p.ask(&"a", &"b"), q.ask(&"a", &"b")], ["r_1", "r_2"], "首选随原列表次序")
	t.eq(p.ix.shadowed(), [{"key": "a+b", "ids": ["r_1", "r_2"]}], "被遮住的一条列出")
	t.eq([p.first_diff(), q.first_diff()], [{}, {}], "一致")


## 真实配方目录：每条按自己的输入（含交换）查，选中项与目录次序；重复查询不改原定义
static func run_catalog(t: TestCase) -> void:
	var list: Array = RecipeDef.load_all()
	t.check(list.size() > 0, "目录非空（%d 条）" % list.size())
	var names: Array = list.map(func(r: RecipeDef) -> String: return r.resource_path.get_file())
	var sorted := names.duplicate()
	sorted.sort()
	t.eq(names, sorted, "目录按文件名排")
	var before := P.snapshot(list)
	var p := P.new(list)
	for _n in 2:
		for x in list:
			var r := x as RecipeDef
			if r.inputs.size() == 2:
				p.ask(r.inputs[0], r.inputs[1])
				p.ask(r.inputs[1], r.inputs[0])
	t.eq(p.first_diff(), {}, "全部 %d 次查询宿主与索引一致" % p.rows.size())
	t.eq(P.snapshot(list), before, "两轮查询后原定义不变")
	t.eq([p.ix.bad_len, p.ix.blank], [[], []], "真实目录无长度异常、无空位")
	var self_pick := 0
	for x in list:
		var r := x as RecipeDef
		if p.ix.pick(r.inputs[0], r.inputs[1]).id == String(r.id):
			self_pick += 1
	t.eq(self_pick, list.size() - p.ix.shadowed().reduce(func(n: int, s: Dictionary) -> int: return n + (s.ids as Array).size() - 1, 0), "每条要么被自己的输入选中，要么被同键前一条遮住")


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 3}]:
		var list := [_r("r_1", ["a", "b"], "x", false), _r("r_2", ["b", "a"], "y"), _r("r_3", ["c", "c"], "z")]
		var p := P.new(list, raw)
		outs.append([p.ask(&"a", &"b"), p.ask(&"c", &"c"), p.ask(&"c", &"a")])
		t.eq(p.rows.size(), 3 if raw.is_empty() else 0, "明细 %s：对照 %d 行" % [str(raw), p.rows.size()])
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var p := P.new(RecipeDef.load_all())
		for x in p.recipes:
			p.ask((x as RecipeDef).inputs[1], (x as RecipeDef).inputs[0])
		reps.append(JSON.stringify(p.rows))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
