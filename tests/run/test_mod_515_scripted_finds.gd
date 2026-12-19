extends RefCounted
## MOD-515：逐次指定的搜索收获与随机回退。真实 SearchSession（遭遇曲线全 0、无替换），对照独立账、参照随机数与同状态无指定会话。

const K := preload("res://core/run/mod_515/mod515_keys.gd")
const B := preload("res://core/run/mod_515/mod515_bench.gd")


static func _ids(b: Mod515Bench) -> Array:
	return b.pick.map(func(x: StringName) -> String: return String(x))


## 指定那次：结果 = 独立账、只耗一次遭遇掷骰、入盒件数、节点次数
static func _script(t: TestCase, label: String, b: Mod515Bench) -> Dictionary:
	var k := b.s.searches_done
	var o := b.own(k)
	var want_state := b.ref_after_roll()
	var h := b.step()
	t.eq([o.mode, h.ret], ["script", o.ids], label + "：走指定，收获 = 行内认得的编号（原序）")
	t.eq(h.state, want_state, label + "：随机数只耗遭遇那一下")
	t.eq([h.last_new, h.haul_delta, h.node_searches, h.done], [o.ids.size(), o.ids.size(), k + 1, k + 1], label + "：新入盒、库存增量、节点次数")
	return h


## 回退那次：结果 = 同状态无指定会话
static func _random(t: TestCase, label: String, b: Mod515Bench) -> Dictionary:
	var k := b.s.searches_done
	var o := b.own(k)
	var tw := b.twin_next()
	var h := b.step()
	b.sync_ref()
	t.eq(o.mode, "random", label + "：独立账判回退")
	t.eq([h.ret, h.state], [tw.ret, tw.state], label + "：收获与随机数 = 同状态无指定会话")
	t.check(h.ret.size() > 0, label + "：随机抽到 %d 件" % h.ret.size())
	return h


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var off := B.make([], 7, false, [], {K.KEY: false})
	t.eq(off.own(0), {}, "明细关：独立账为空")


## 全有效：三次都指定；搜满后再点
static func run_all_valid(t: TestCase) -> void:
	var b0 := B.make(null, 11)
	var p := _ids(b0)
	t.eq(p.size(), 3, "找到三件普通 1 格道具 %s" % str(p))
	var b := B.make([[p[0]], [p[1], p[2]], [p[0]]], 11, false, [p[2]])
	var h := _script(t, "第 1 次", b)
	t.eq(h.plain_ret.slice(-1), [p[2]], "对照会话首轮随机后追加了固定件")
	t.check(not h.ret.has(p[2]), "指定的首轮不追加固定件")
	_script(t, "第 2 次（两件）", b)
	h = _script(t, "第 3 次", b)
	t.eq([h.found_total, h.exhausted], [4, true], "累计 4 件，搜满")
	var st: int = b.s.rng.state
	var again := b.step()
	t.eq([again.empty, again.done, again.node_searches, b.s.rng.state], [true, 3, 3, st], "搜满再点：返回空、次数不动、随机数不动")
	t.eq(again.last_new, 1, "搜满再点：last_new 不清，仍是上一次的 1 件")


## 混有未知、全无效、空行、越过末行、非数组行
static func run_fallbacks(t: TestCase) -> void:
	var p := _ids(B.make(null, 5))
	var b := B.make([[p[0], "no_such_item", p[1]], ["no_such_item"], [], [p[0]]], 5, false, [p[2]])
	var h := _script(t, "混有未知编号", b)
	t.eq(h.ret, [p[0], p[1]], "未知编号静默丢掉，不补抽")
	_random(t, "全无效", b)
	_random(t, "空行", b)
	var c := B.make([[p[0]]], 9, false, [p[2]])
	_script(t, "唯一一行", c)
	_random(t, "越过末行", c)
	var d := B.make(["%s" % p[0], [p[1]]], 13, false, [p[2]])
	h = _random(t, "第 1 行不是数组", d)
	t.eq(h.ret.slice(-1), [p[2]], "首轮回退随机：追加了固定件")
	t.eq(h.ret, h.plain_ret, "首轮回退与对照会话逐件相同（同种子同次数）")
	_script(t, "第 2 行照常指定", d)


## 全无效的首轮：与同种无指定表完全一致（含固定追加）
static func run_first_invalid(t: TestCase) -> void:
	var p := _ids(B.make(null, 3))
	var b := B.make([["nope"]], 3, false, [p[1]])
	var h := b.step()
	t.eq([h.ret, h.state], [h.plain_ret, h.plain_state], "全无效首轮 = 对照会话（遭遇掷骰与物品抽签都同步）")
	t.eq(h.ret.slice(-1), [p[1]], "固定件追加在末尾")


## detached：不读指定、不写节点次数
static func run_detached(t: TestCase) -> void:
	var p := _ids(B.make(null, 21))
	var b := B.make([[p[0]], [p[1]]], 21, true, [p[2]])
	t.eq(b.own(0).mode, "random", "独立账：detached 不走指定")
	var h := b.step()
	t.eq([h.ret, h.state], [h.plain_ret, h.plain_state], "detached = 对照会话")
	t.eq([h.node_searches, h.done], [0, 1], "节点次数不写，会话次数 +1")
	h = b.step()
	t.eq(h.ret, h.plain_ret, "第 2 次同样随机")
