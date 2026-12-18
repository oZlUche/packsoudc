extends RefCounted
## MOD-223：切局时解除旧会话与信号连接。真开局开着搜索 / 商店时退出、重读、立刻开下一局；迟到回调、重复释放、原版下一帧时点；
## 两局钱包、棋盘、待拾取、时钟订阅与弱引用；共享存档上指向旧局的连接只断自己的；追踪开关分跑。

const K := preload("res://core/run/mod_223/mod223_keys.gd")
const M := preload("res://core/run/mod_223/mod223_session.gd")


class Ear extends RefCounted:
	var n := 0

	func hear(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
		n += 1


static func _run(c: TestSupport.Content, meta: MetaState, p_seed: int = 7) -> RunState:
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	s.meta = meta
	return s


static func _node(s: RunState, type: StringName) -> MapNode:
	for id in s.map.node_ids():
		if s.map.get_node(id).type == type:
			return s.map.get_node(id)
	return null


static func _ids(g: ItemContainer) -> Array:
	var out: Array = g.items().map(func(i: ItemInstance) -> int: return i.uid) if g != null else []
	out.sort()
	return out


static func run_search_then_next(t: TestCase) -> void:
	t.begin("MOD-223 · 开着搜索退出，立刻开下一局：旧局连接清零、可回收；迟到回调不写旧局，新局只收一次")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var meta := MetaState.new()
	var s1 := _run(c, meta)
	s1.events._open_search(_node(s1, &"search"), false)
	t.check(s1.events.current_search != null, "搜索开着")
	var wr: WeakRef = weakref(s1)
	var wr_search: WeakRef = weakref(s1.events.current_search)
	var ses := M.open(s1)
	var old_wallet := s1.wallet
	var old_clock := s1.travel.clock
	var bal0 := old_wallet.balance
	var late := ses.guard(func() -> int: return old_wallet.earn(5, &"late"))
	var r := ses.close("now")
	t.check(int(r["before"]["owned"]) > 0, "关之前局对象挂着 %d 条连接" % r["before"]["owned"])
	t.eq([r["after"]["owned"], r["after"]["shared_to_run"]], [0, 0], "关之后：局对象与共享对象上都没有指向旧局的连接")
	t.eq(old_clock.get_signal_connection_list(&"advanced").size(), 0, "旧时钟没有订阅")
	var s2 := _run(c, meta, 8)
	var ear := Ear.new()
	s2.wallet.changed.connect(ear.hear)
	late.call()
	t.eq([old_wallet.balance, ses.late_dropped], [bal0, 1], "迟到回调：旧钱包零写入，记一笔")
	s2.wallet.earn(3, &"t")
	t.eq(ear.n, 1, "新局钱包变动只收一次")
	s1 = null
	r = {}
	t.eq([wr.get_ref() == null, wr_search.get_ref() == null], [true, true], "旧局与旧搜索会话都放掉了（%s / %s）" % [wr.get_ref() == null, wr_search.get_ref() == null])
	t.check(ses.run == null and ses.disposed and ses.cleared > 0, "会话不再抓着旧局；清了 %d 个旧会话回调" % ses.cleared)
	var s0 := _run(c, meta, 9)
	s0.events._open_search(_node(s0, &"search"), false)
	var wr0: WeakRef = weakref(s0.events.current_search)
	s0.dispose()
	s0 = null
	t.check(wr0.get_ref() != null, "（对照）只走原版 dispose：开着的搜索会话与节点事件成环，放不掉")
	if wr0.get_ref() != null:
		M._drop_callables(wr0.get_ref())     # 对照用完也解开，不留到进程收尾


static func run_shop_deferred_and_repeat(t: TestCase) -> void:
	t.begin("MOD-223 · 开着商店退出（原版下一帧时点）、重复释放")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var meta := MetaState.new()
	var s1 := _run(c, meta)
	var node := _node(s1, &"shop")
	if node == null:
		t.check(false, "这张图没有商店")
		return
	s1.events._open_shop(node)
	t.check(s1.events.current_shop != null, "商店开着")
	var ses := M.open(s1)
	var r := ses.close("deferred")
	t.eq([r["ok"], r["why"], ses.closed, ses.disposed], [true, "deferred", true, false], "标关了，dispose 留到下一帧")
	t.check(s1.modules.size() > 0, "下一帧之前旧局还完整（同原版时点）")
	var late := ses.guard(func() -> bool: return s1.wallet.spend(1))
	t.eq([late.call(), ses.late_dropped], [null, 1], "这段时间的迟到回调也丢")
	t.eq(String(ses.close("now")["why"]), "already_closed", "重复关：不再 dispose")
	t.check(ses.flush(), "下一帧到：dispose 一次")
	t.check(not ses.flush(), "再推一次：不重复")
	t.eq([s1.modules.size(), s1.events.current_shop.get_signal_connection_list(&"changed").size() if s1.events.current_shop != null and s1.events.current_shop.has_signal(&"changed") else 0], [0, 0], "模块清空、商店会话连接断开")
	s1.dispose()
	t.check(s1.modules.is_empty(), "原版 dispose 再调一次也不出错")


static func run_reload_and_shared(t: TestCase) -> void:
	t.begin("MOD-223 · 重读：新局钱包 / 棋盘 / 待拾取同旧局存档；共享存档上只断指向旧局的连接")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var meta := MetaState.new()
	var s1 := _run(c, meta)
	s1.wallet.earn(17, &"t")
	var d: Variant = JSON.parse_string(JSON.stringify(s1.to_dict()))
	var want := [s1.wallet.balance, _ids(s1.board), _ids(s1.pending_loot)]
	var other := Ear.new()
	meta.changed.connect(s1.refresh_encumbrance)
	meta.changed.connect(other.hear)
	var ses := M.open(s1)
	t.eq(ses.census()["shared_to_run"], 1, "共享存档上有一条指向旧局")
	var r := ses.close("now")
	t.eq(r["cut_shared"], 1, "只断那一条")
	t.eq(meta.changed.get_connections().size(), 1, "别人的连接留着")
	var s2 := RunState.from_dict(d, c.chapter, c.items, c.enemies, c.sets)
	s2.meta = meta
	t.check(s2 != null, "读回")
	t.eq([s2.wallet.balance, _ids(s2.board), _ids(s2.pending_loot)], want, "钱包、棋盘、待拾取同旧局存档")
	var ses2 := M.open(s2)
	t.eq(ses2.census()["shared_to_run"], 0, "新局不继承旧局的共享连接")
	var ear := Ear.new()
	s2.travel.clock.advanced.connect(ear.hear)
	s2.travel.clock.spend(1, &"t")
	t.eq(ear.n, 1, "新局时钟订阅收一次")
	meta.changed.emit()
	t.eq(other.n, 1, "共享存档的别人照常收到")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-223 · 追踪开关：关 / 坏值只去追踪，收尾一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: 2}]:
		var c := TestSupport.load_content("free_mode", ["buffs"])
		var s := _run(c, MetaState.new())
		var wr: WeakRef = weakref(s)
		var ses := M.open(s)
		var r := ses.close("now", cfg)
		s = null
		res.append([r["ok"], ses.disposed, wr.get_ref() == null, (r["before"] as Dictionary).size(), ses.trace.size()])
	t.eq([res[0][3] > 0, res[0][4]], [true, 1], "开：有追踪")
	t.eq([res[1][3], res[1][4], res[2][3], res[2][4]], [0, 0, 0, 0], "关 / 坏值：没追踪")
	t.eq([res[1][0], res[1][1], res[1][2], res[2][0], res[2][1], res[2][2]], [res[0][0], res[0][1], res[0][2], res[0][0], res[0][1], res[0][2]], "收尾一样")
