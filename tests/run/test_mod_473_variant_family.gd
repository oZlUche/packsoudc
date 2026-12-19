extends RefCounted
## MOD-473：物品原件与赐福异体的家族查询。宿主 ItemDatabase.variants_of / ids / all_ids 对照独立家族账。

const K := preload("res://core/run/mod_473/mod473_keys.gd")
const P := preload("res://core/run/mod_473/mod473_probe.gd")


static func _d(id: String, of: String = "", tags: Array = [], name: String = "") -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = name if name != "" else id
	d.shape = ItemShape.from_ascii(["1"])
	d.blessed_of = StringName(of)
	var t: Array[StringName] = []
	for x in tags:
		t.append(StringName(x))
	d.tags = t
	return d


## 一组通用样本：原件 m_a，两种异体，一个无关家族 m_b
static func _sample() -> Array:
	return [_d("m_a"), _d("m_a_g1", "m_a"), _d("m_a_g2", "m_a"), _d("m_b"), _d("m_b_g1", "m_b")]


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 多种异体、原件或异体查得同一家族、无关家族不混入
static func run_family(t: TestCase) -> void:
	var p := P.new()
	p.register_all(_sample())
	var want := ["m_a", "m_a_g1", "m_a_g2"]
	t.eq([p.ask("m_a"), p.ask("m_a_g2")], [want, want], "原件、异体查得同一家族")
	t.eq(p.ask("m_b_g1"), ["m_b", "m_b_g1"], "无关家族各自独立")
	t.eq(p.first_diff(), {}, "宿主与独立账一致")
	t.eq(p.rows[0].not_in_ids, ["m_a_g1", "m_a_g2"], "可生成索引里没有赐福版，家族里有")


## 逆序登记：家族文本次序不变
static func run_reverse(t: TestCase) -> void:
	var p := P.new()
	var q := P.new()
	p.register_all(_sample())
	var rev := _sample()
	rev.reverse()
	q.register_all(rev)
	t.eq(q.ask("m_a_g1"), p.ask("m_a_g1"), "逆序登记家族次序相同（按文本升序）")
	t.eq(q.first_diff(), {}, "一致")


## 同名异 ID：显示名相同不并家族
static func run_same_name(t: TestCase) -> void:
	var p := P.new()
	p.register_all([_d("m_x", "", [], "Same"), _d("m_y", "", [], "Same"), _d("m_y_g", "m_y")])
	t.eq([p.ask("m_x"), p.ask("m_y")], [["m_x"], ["m_y", "m_y_g"]], "同名不同 id 各成一族")
	t.eq(p.first_diff(), {}, "一致")


## 缺原件：未登记的根与空家族分开
static func run_missing_root(t: TestCase) -> void:
	var p := P.new()
	p.register_all([_d("m_c_g1", "m_c"), _d("m_c_g2", "m_c")])
	t.eq([p.ask("m_c"), p.ask("m_c_g1")], [["m_c_g1", "m_c_g2"], ["m_c_g1", "m_c_g2"]], "根没登记：家族只有异体")
	t.eq(p.ask("m_none"), [], "无此 id：空家族")
	t.eq(p.rows.map(func(r: Dictionary) -> String: return r.root_state), ["unregistered", "unregistered", "empty"], "分列：未登记的根 / 空家族")
	t.eq(p.rows[0].not_in_all, [], "家族成员都在全部索引里")
	t.eq(p.first_diff(), {}, "一致")


## 封存、锁着：家族照列，可生成索引不给
static func run_sealed_locked(t: TestCase) -> void:
	var p := P.new()
	p.register_all([_d("m_s", "", [ItemDef.SEALED]), _d("m_s_g", "m_s"), _d("m_l"), _d("m_l_g", "m_l")])
	p.db.set_locked(["m_l"])
	t.eq([p.ask("m_s"), p.ask("m_l_g")], [["m_s", "m_s_g"], ["m_l", "m_l_g"]], "封存与锁着的原件仍在家族里")
	t.eq([p.rows[0].not_in_ids, p.rows[1].not_in_ids], [["m_s", "m_s_g"], ["m_l", "m_l_g"]], "可生成索引都不给")
	t.check(p.db.ids(true).has(&"m_l") and not p.db.ids(true).has(&"m_s"), "图鉴口径：锁着的照列、封存的不列")
	t.eq(p.first_diff(), {}, "一致")


## 重复登记：首条保留
static func run_duplicate(t: TestCase) -> void:
	var p := P.new()
	var first := _d("m_d")
	var again := _d("m_d_g", "m_q")
	var res := p.register_all([first, _d("m_d_g", "m_d"), again])
	t.eq(res, [true, true, false], "重复 id 被拒（宿主会打一条重复告警）")
	t.eq(p.own.dup, ["m_d_g"], "独立账也只记首条")
	t.eq(p.ask("m_d"), ["m_d", "m_d_g"], "家族按首条的 blessed_of")
	t.eq(p.ask("m_q"), [], "后来那条指向的根查不到它")
	t.eq(p.first_diff(), {}, "一致")


## 清库重建：家族不残留；锁表会残留
static func run_rebuild(t: TestCase) -> void:
	var p := P.new()
	p.register_all(_sample())
	p.db.set_locked(["m_b"])
	p.clear()
	t.eq([p.ask("m_a"), p.db.size()], [[], 0], "清库后家族为空")
	p.register_all([_d("m_a"), _d("m_b")])
	t.eq(p.ask("m_a"), ["m_a"], "重建后只有新登记的")
	t.eq([p.db.is_locked(&"m_b"), p.db.ids().has(&"m_b")], [true, false], "clear 不清锁表：重建后 m_b 仍被锁（宿主发现）")
	t.eq(p.first_diff(), {}, "一致")


## 真实道具库：全部原件与异体的家族一致；明细关宿主结果不变；两轮重放
static func run_real(t: TestCase) -> void:
	var db := ItemDatabase.new()
	db.load_dir()
	var list: Array = []
	var keys := db.all_ids()
	Ids.sort(keys)
	for id in keys:
		list.append(db.get_def(id))
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: "x"}]:
		var p := P.new(raw)
		p.register_all(list)
		var got: Array = []
		for id in keys:
			got.append(p.ask(String(id)))
		outs.append(got)
		if raw.is_empty():
			t.eq(p.first_diff(), {}, "真实库 %d 条全部一致" % keys.size())
			var multi := p.rows.filter(func(r: Dictionary) -> bool: return (r.own as Array).size() > 1).size()
			t.check(multi > 0, "有异体的查询 %d 次" % multi)
		else:
			t.eq(p.rows, [], "明细关 %s：无对照" % str(raw))
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var p := P.new()
		p.register_all(list)
		for id in keys:
			p.ask(String(id))
		reps.append(JSON.stringify(p.rows))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
