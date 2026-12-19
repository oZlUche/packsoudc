extends RefCounted
## MOD-488：独一物品事件条件实际能看到的持有范围。真开一局，OwnedNowhere 走 option_state，对照含当前局的发放预查与独立账。

const K := preload("res://core/run/mod_488/mod488_keys.gd")
const B := preload("res://core/run/mod_488/mod488_bench.gd")


## 放一处，三方对照
static func _case(t: TestCase, where: String, want_ok: bool, want_give: bool) -> void:
	var b := B.make(["m488_u1"])
	t.check(b.put("m488_u1", where) >= 0, where + "：放进去了")
	var h := b.host()
	var o := b.own()
	t.eq([h.ok, h.can_give[0]], [want_ok, want_give], where + "：条件可选 = %s，发放预查可给 = %s" % [str(want_ok), str(want_give)])
	t.eq([h.ok, h.meta_only, h.with_run], [o.ok_meta, o.meta, o.all], where + "：条件对应局外账、预查对应全账")
	b.dispose()


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 单一来源：仓库、带回棋盘、待领、集市在条件里可见；当前局棋盘、地上不可见（首个资格分歧）
static func run_sources(t: TestCase) -> void:
	_case(t, "warehouse", false, false)
	_case(t, "meta_board", false, false)
	_case(t, "pending", false, false)
	_case(t, "market", false, false)
	_case(t, "run_board", true, false)
	_case(t, "run_ground", true, false)


## 相同定义跨处出现、多编号只占一项、普通物品不算
static func run_multi(t: TestCase) -> void:
	var b := B.make(["m488_u1", "m488_u2"])
	b.put("m488_u1", "warehouse")
	b.put("m488_u1", "run_ground")
	b.put("m488_n", "warehouse")
	var h := b.host()
	t.eq([h.ok, h.meta_only, h.with_run], [false, ["m488_u1"], ["m488_u1"]], "同一定义两处：只记一项；普通物品不算")
	t.eq(h.can_give, [false, true], "多编号：u1 已占、u2 仍可给")
	t.eq(b.own().all, h.with_run, "独立账一致")
	var c := B.make(["m488_u2", "m488_u1"])
	c.put("m488_u2", "pending")
	t.eq(c.host().ok, false, "多编号只要占一项即不可选")
	b.dispose()
	c.dispose()


## 全部移出、空编号表
static func run_clear_empty(t: TestCase) -> void:
	var b := B.make(["m488_u1"])
	for w in ["warehouse", "meta_board", "pending", "market", "run_board", "run_ground"]:
		b.put("m488_u1", w)
	t.eq(b.host().ok, false, "各处都有：不可选")
	b.clear_all()
	var h := b.host()
	t.eq([h.ok, h.with_run, h.can_give[0]], [true, [], true], "全部移出：可选、预查可给")
	var e := B.make([])
	e.put("m488_u1", "warehouse")
	t.eq(e.host().ok, true, "空编号表：永远可选")
	b.dispose()
	e.dispose()


## 无数据与确认未持有：缺局外状态、缺道具库
static func run_missing(t: TestCase) -> void:
	var none := B.make(["m488_u1"], {}, false)
	t.eq([none.meta == null, none.host().ok], [true, true], "缺局外状态：条件直接可选（与确认没有分不开）")
	var conf := B.make(["m488_u1"])
	t.eq(conf.host().ok, true, "有局外状态且确认没有：同样可选")
	var noitems := B.make(["m488_u1"], {}, true, false)
	noitems.put("m488_u1", "market")
	noitems.put("m488_u2", "warehouse")
	t.eq(noitems.host().ok, true, "缺道具库：集市只写编号的那件看不见，条件可选")
	t.eq(UniqueItems.owned_ids(noitems.meta, null, null).keys(), [&"m488_u2"], "缺库时实物仍认（仓库 u2），编号认不出")
	t.eq(noitems.host().can_give[0], false, "带道具库的发放预查认得集市那件")
	none.dispose()
	conf.dispose()
	noitems.dispose()


## 实表是否可达：真实独一道具在库里；条件只看局外，本局棋盘上的真实独一件同样看不见
static func run_real(t: TestCase) -> void:
	var b := B.make([])
	var reds: Array = b.items.ids_where(func(d: ItemDef) -> bool: return d.is_unique())
	t.check(reds.size() > 2, "实表有独一道具（%d 件，含通用样本）" % reds.size())
	var real := ""
	for id in reds:
		if not String(id).begins_with("m488_"):
			real = String(id)
			break
	var c := B.make([real])
	var placed := c.put(real, "run_ground")
	t.check(placed >= 0, "真实独一件放到本局地上")
	var h := c.host()
	t.eq([h.ok, h.can_give[0]], [true, false], "实表同样：条件可选，发放预查不可给")
	b.dispose()
	c.dispose()


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 1}]:
		var b := B.make(["m488_u1", "m488_u2"], raw)
		b.put("m488_u1", "run_board")
		b.put("m488_u2", "market")
		outs.append(b.host())
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s" % str(raw))
		b.dispose()
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(["m488_u1"])
		b.put("m488_u1", "run_ground")
		b.put("m488_u1", "pending")
		reps.append(JSON.stringify([b.host(), b.own()]))
		b.dispose()
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
