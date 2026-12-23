## ESCAPE-BAG-01 逃生者的背袋：带着走两个新地方才能扔；空包 / 30 / 80 / 150 四档各走一遍；拿不走的东西挡住整只；
## 一趟一次、第二只也不行；首领、已经开打的、结束了的不能用；存读后次数和东西都对；没带这只包时猎手轨迹不变（那一条在 test_ridge_hunter_01）
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "escape_bag_01"
const PACK := &"escape_pack"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["characters", "events", "loadouts", "hunter_defs", "difficulties", "buffs"])


## 废墟正式出征入口开一局，棋盘清空、只放一只逃生袋（【构造】东西直接摆上）
static func _open(t: TestCase, seed_: int = 7, pack: StringName = PACK, content: TestSupport.Content = null) -> GameFlow:
	var c := content if content != null else _content()
	var f := Support.flow(c, PREFIX)
	var dd: DifficultyDef = null
	for d: DifficultyDef in c.difficulties:
		if d.id == &"ascension_10":
			dd = d
			f.meta.grant_unlock(d.requires_unlock)
	var rs := f.begin(c.chapter, null, seed_, [] as Array[int], c.characters[0], [], dd, &"", 0, -1, 0)
	t.not_null(rs, "从出征入口开局")
	if rs == null:
		return null
	if rs.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(rs.map.entry_ids[0])
	Support.settle(f)
	_clear(rs)
	t.check(rs.board.place(ItemInstance.create(rs.items.get_def(pack)), Vector2i.ZERO, 0), "逃生袋摆上棋盘")
	return f


static func _clear(rs: RunState) -> void:
	for it in rs.board.items():
		if (it as ItemInstance).def.is_bag:
			rs.board.detach_bag((it as ItemInstance).uid)
	for it in rs.board.items():
		rs.board.remove((it as ItemInstance).uid)


static func _pack(rs: RunState) -> ItemInstance:
	return EscapeBag.bags(rs)[0]


## 一件 1 格、基础价正好 [param value] 的东西摆在 [param at]（【构造】价钱）
static func _put(rs: RunState, value: int, at: Vector2i) -> ItemInstance:
	var def: ItemDef = rs.items.get_def(&"copper_ingot").duplicate(true)
	def.shape = ItemShape.new()
	def.shape.cells = [Vector2i.ZERO] as Array[Vector2i]
	def.value = value
	var it := ItemInstance.create(def)
	return it if rs.board.place(it, at, 0) else null


## 真走：往没去过的点走 [param n] 个（避开撤离、首领），路上的事看完
static func _walk(f: GameFlow, n: int) -> int:
	var done := 0
	var rs := f.run
	for i in 30:
		if done >= n or rs.is_over():
			break
		var before := rs.travel.exploration
		var best := -1
		var far := {}
		for id in rs.travel.available_moves():
			if not rs.map.get_node(id).type in [&"extract", &"core"]:
				if not rs.travel.arrivals.has(id):
					best = id
					break
				far[id] = true
		if best < 0:
			best = far.keys()[i % far.size()] if not far.is_empty() else -1
		if best < 0 or not f.step_to(best):
			break
		Support.settle(f)
		done += rs.travel.exploration - before
	return done


## 【构造】当作已经带着走够了
static func _ready_all(rs: RunState) -> void:
	var c := {}
	for b in EscapeBag.bags(rs):
		c[str(b.uid)] = EscapeBag.STEPS
	rs.escape["carried"] = c


static func _why(rs: RunState, id: String) -> String:
	for e in EscapeBag.plan(rs, _pack(rs).uid)["effects"]:
		if e["id"] == id:
			return e["why"]
	return "none"


static func _throw(f: GameFlow, id: String) -> String:
	var uid := _pack(f.run).uid
	var p := EscapeBag.plan(f.run, uid)
	for e in p["effects"]:
		if e["id"] == id:
			return f.throw_bag(uid, id, int(e["target"]), String(p["key"]))
	return "none"


static func _reload(f: GameFlow) -> RunState:
	return RunSave.from_text(RunSave.to_text(f.run), f.items, f.enemies, f.sets)


## 【构造】一名可逃的普通猎手站到 [param at]，已经感知到玩家
static func _hunter(rs: RunState, at: int) -> Hunter:
	var hs := rs.hunters
	if not hs.has_spawned:
		hs.spawn()
	var h: Hunter = hs.alive()[0]
	for o in hs.alive():
		if o != h:
			o.alive = false
	h.territory.clear()
	h.node_id = at
	h.cooldown = 0
	h.sensed = true
	h.guarding = false
	return h


static func run_data(t: TestCase) -> void:
	t.begin("三只包：蓝 2×2、紫 3×2、金 3×3，说明留空，和别的特色包同一个包池")
	var c := _content()
	var pool := load("res://data/bag_pools/standard.tres") as BagPool
	var ids := pool.entries.map(func(e: Variant) -> StringName: return e.bag)
	for row in [[&"escape_pack", 2, Vector2i(2, 2)], [&"escape_pack_wide", 3, Vector2i(3, 2)], [&"escape_pack_large", 4, Vector2i(3, 3)]]:
		var d := c.items.get_def(row[0])
		t.check(d != null and d.is_bag and d.bag_escape and d.description == "", "%s 是逃生袋" % row[0])
		t.eq(d.rarity, row[1], "档次")
		t.eq(d.cell_count(), row[2].x * row[2].y, "格数")
		t.check(ids.has(row[0]), "在包池里")


static func run_carry(t: TestCase) -> void:
	t.begin("带着走两个新地方才能扔；走回头路不算；换一只从头算；半路存读接着算")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	var uid := _pack(rs).uid
	t.eq(EscapeBag.plan(rs, uid)["why"], "x_steps", "刚摆上：还不能扔")
	t.check(not EscapeBag.offered(rs), "按钮不露")
	t.eq(_walk(f, 1), 1, "走一个新地方")
	t.eq(EscapeBag.steps_of(rs, uid), 1, "记 1")
	var home := rs.travel.history[rs.travel.history.size() - 2]
	if rs.map.neighbors(rs.travel.current_id).has(home) and rs.map.get_node(home).type != &"extract":
		f.step_to(home)
		Support.settle(f)
		t.eq(EscapeBag.steps_of(rs, uid), 1, "走回头路不加")
	var back := _reload(f)
	t.eq(EscapeBag.steps_of(back, uid), 1, "存读：还是 1")
	t.eq(_walk(f, 1), 1, "再走一个新地方")
	t.check(EscapeBag.steps_of(rs, uid) >= 2, "够了（%d）" % EscapeBag.steps_of(rs, uid))
	t.check(EscapeBag.plan(rs, uid)["why"] != "x_steps", "能扔了")
	var fresh := ItemInstance.create(rs.items.get_def(&"escape_pack_wide"))
	t.check(rs.board.place(fresh, Vector2i(3, 0), 0), "再摆一只新的")
	t.eq(EscapeBag.steps_of(rs, fresh.uid), 0, "新的从头算")
	EscapeBag.depart(rs)
	rs.board.remove(fresh.uid)
	EscapeBag.entered(rs, MoveIntent.step(0, 1, 1), true)
	t.eq(EscapeBag.steps_of(rs, fresh.uid), 0, "半路拿下来的不算")
	Support.cleanup(PREFIX)


static func run_delay(t: TestCase) -> void:
	t.begin("空包：让追着的猎手少走一次；同一局不扔对照走了；只少一次")
	for toss in [false, true]:
		var f := _open(t)
		if f == null:
			return
		var rs := f.run
		_ready_all(rs)
		var far := -1
		var dist := MapNavigator.distance_map(rs.map, rs.travel.current_id)
		for id in dist:
			if int(dist[id]) == 3:
				far = int(id)
		var h := _hunter(rs, far)
		rs.hunters.def_of(h).visibility = HunterDef.Visibility.VISIBLE
		if toss:
			t.eq(EscapeBag.context(rs), EscapeBag.MAP, "在地图上空着")
			t.eq(_why(rs, EscapeBag.DELAY), "", "空包也能拖")
			t.eq(_why(rs, EscapeBag.LEAVE), "need", "离章要 150")
			t.eq(_throw(f, EscapeBag.DELAY), "", "扔成了")
			t.check(EscapeBag.bags(rs).is_empty(), "包没了")
			t.eq(_reload(f).hunters_saved.get("hunters", [{}])[0].get("stalled", 0), 1, "存读：还欠一次不走")
		rs.hunters.on_player_step()
		t.eq(h.moved, 0 if toss else rs.hunters.def_of(h).speed, "扔了不走、没扔走了")
		if toss:
			rs.hunters.on_player_step()
			t.check(h.moved > 0, "下一次照走")
			t.eq(h.stalled, 0, "用掉了")
	Support.cleanup(PREFIX)


static func run_battle(t: TestCase) -> void:
	t.begin("30：战斗点上退回上一个点，不花时间、敌人还在；29 不行；首领不行")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	rs.hunters.hunters.clear()
	rs.hunters.has_spawned = true
	var spec := {}
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"battle" and EnemyKit.has_enemy(rs.map.get_node(id).content):
			spec = rs.map.get_node(id).content.duplicate(true)
	var from := rs.travel.current_id
	var to: MapNode = null
	for id in rs.travel.available_moves():
		if not rs.map.get_node(id).is_visited():
			to = rs.map.get_node(id)
	to.type = &"battle"     # 【构造】隔壁换成一场普通战斗
	to.content = spec
	rs.events.pause_before_battle = true
	f.step_to(to.id)
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "停在战前屏")
	var cheap := _put(rs, 29, Vector2i(0, 0))
	t.eq(_why(rs, EscapeBag.BACK), "need", "29：不够")
	rs.board.remove(cheap.uid)
	_put(rs, 30, Vector2i(0, 0))
	t.eq(_why(rs, EscapeBag.BACK), "", "30：够了")
	var kind: Dictionary = rs.events.pending_battle.duplicate(true)
	rs.events.pending_battle["type"] = "core"
	to.type = &"core"
	t.eq(EscapeBag.context(rs), "", "首领面前不能用")
	to.type = &"battle"
	rs.events.pending_battle = kind
	var clock := rs.travel.clock.total
	var won := int(rs.tally["battles_won"])
	var ground := rs.storage.item_count()
	var uids := rs.board.items().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq(_throw(f, EscapeBag.BACK), "", "扔成了")
	t.eq(rs.travel.current_id, from, "退回来的点")
	t.eq(rs.travel.clock.total, clock, "不花时间")
	t.check(not to.is_visited(), "那一场还在")
	t.eq(int(rs.tally["battles_won"]), won, "不算打赢")
	t.eq(rs.storage.item_count(), ground, "扔掉的不落地")
	t.check(uids.all(func(u: int) -> bool: return rs.holder_of(u) == null), "包和里面的都没了")
	t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
	var again := ItemInstance.create(rs.items.get_def(PACK))
	rs.board.place(again, Vector2i.ZERO, 0)
	_ready_all(rs)
	t.eq(EscapeBag.plan(rs, again.uid)["why"], "x_used", "第二只：这一趟不行了")
	t.check(not EscapeBag.offered(rs), "按钮不露")
	var s2 := _reload(f)
	t.check(EscapeBag.used(s2), "存读：还是用过了")
	t.eq(EscapeBag.plan(s2, again.uid)["why"], "x_used", "存读后第二只照样不行")
	Support.cleanup(PREFIX)


static func run_ambush(t: TestCase) -> void:
	t.begin("30：被缠上的那一场（伏击）直接脱身：不掷、不扣体力、点用过；搜索遭遇走到战前屏也能脱身，搜到的照拿")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	_put(rs, 30, Vector2i(0, 0))
	var node := rs.current_node()
	node.state = MapNode.State.UNVISITED
	rs.events.set_pending(node, load("res://data/events/event_ambush.tres"), &"event")
	rs.events.event_defs[&"event_ambush"] = load("res://data/events/event_ambush.tres")
	t.eq(EscapeBag.context(rs), EscapeBag.EVENT, "认得是被缠上")
	var v := rs.vitality.current
	t.eq(_throw(f, EscapeBag.BACK), "", "扔成了")
	t.check(rs.events.pending.is_empty() and rs.events.pending_battle.is_empty(), "不打")
	t.eq(rs.vitality.current, v, "不扣体力")
	t.check(node.is_visited(), "点用过")
	f = _open(t)
	rs = f.run
	_ready_all(rs)
	_put(rs, 30, Vector2i(0, 0))
	var search: MapNode = null
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"search" and not rs.map.get_node(id).is_visited():
			search = rs.map.get_node(id)
			break
	rs.events._open_search(search, true)
	var why: Array = []
	rs.events.search_closed.connect(func(_n: MapNode, _h: GridInventory, w: StringName) -> void: why.append(w))
	var foe := {}
	for id in rs.map.node_ids():
		if EnemyKit.has_enemy(rs.map.get_node(id).content):
			foe = rs.map.get_node(id).content
	rs.events.pending = {}
	rs.events.pending_battle = {"node": search.id, "type": "search", "content": foe.duplicate(true), "kind": "search", "loss_cost": 0}
	t.eq(EscapeBag.context(rs), EscapeBag.BATTLE, "搜索遭遇的战前屏")
	t.eq(_throw(f, EscapeBag.BACK), "", "扔成了")
	t.eq(why, [&"slipped"], "搜索按脱身收，收获照交")
	t.check(rs.events.pending_battle.is_empty(), "不打")
	Support.cleanup(PREFIX)


static func run_hunter(t: TestCase) -> void:
	t.begin("80：猎手撞上来时甩掉它，歇几步，挂着的进点接着进；79 不行；抢货的那一名不行")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	var to := -1
	for id in rs.travel.available_moves():
		if not rs.map.get_node(id).is_visited() and rs.map.get_node(id).type != &"core":
			to = id
	rs.map.get_node(to).type = &"junction"
	rs.map.get_node(to).content = {}
	var h := _hunter(rs, to)
	h.guarding = true     # 【构造】站着等玩家走上来
	var fights := int(rs.tally["battles_won"]) + int(rs.tally["battles_lost"])
	f.step_to(to)
	t.eq(int(rs.events.pending.get("hunter", -1)), h.uid, "撞上了")
	t.eq(EscapeBag.context(rs), EscapeBag.HUNTER, "猎手接触")
	t.check(rs.has_pending_arrival(), "进点挂着")
	t.eq(EscapeBag.steps_of(rs, _pack(rs).uid), 2, "挂着时还没记步")
	_put(rs, 79, Vector2i(0, 0))
	t.eq(_why(rs, EscapeBag.SLIP), "need", "79：不够")
	_put(rs, 1, Vector2i(1, 0))
	t.eq(_why(rs, EscapeBag.SLIP), "", "80：够了")
	rs.race = {"uid": h.uid}
	t.eq(EscapeBag.context(rs), "", "抢货的那一名甩不掉")
	rs.race = {}
	var p := EscapeBag.plan(rs, _pack(rs).uid)
	_put(rs, 5, Vector2i(0, 1))
	t.eq(EscapeBag.throw(rs, _pack(rs).uid, EscapeBag.SLIP, h.uid, p["key"]), "x_changed", "看过之后东西变了：不认旧的确认")
	t.check(not EscapeBag.used(rs), "没扔成不算次数")
	var v := rs.vitality.current
	t.eq(_throw(f, EscapeBag.SLIP), "", "扔成了")
	t.check(rs.events.pending.is_empty(), "接触没了")
	t.check(not rs.has_pending_arrival(), "接着进了点")
	t.eq(rs.travel.current_id, to, "人在点上")
	t.check(h.alive and h.cooldown > 0, "猎手活着、歇着（%d）" % h.cooldown)
	t.eq(int(rs.tally["battles_won"]) + int(rs.tally["battles_lost"]), fights, "没打")
	t.eq(rs.vitality.current, v, "不扣体力")
	Support.cleanup(PREFIX)


static func _exits(rs: RunState, fee: int) -> Array[int]:
	var out: Array[int] = []
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type == &"extract":
			n.content.erase("closes_at")
			n.content.erase("fee")
			if fee > 0:
				n.content["fee"] = fee
			out.append(id)
	return out


static func run_fee(t: TestCase) -> void:
	t.begin("80：下一次付费撤离少付 15，最低付 1；免费的点还是免费；存读还在")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	var exits := _exits(rs, 50)
	_put(rs, 80, Vector2i(0, 0))
	t.eq(_throw(f, EscapeBag.CUT), "", "扔成了")
	var n := rs.map.get_node(exits[0])
	t.eq(rs.events.extract_fee(n), 35, "50 → 35")
	t.eq(int(TextTemplate.context_for(rs, n)["extract_fee"]), 35, "撤离点上写的也是 35")
	n.content["fee"] = 10
	t.eq(rs.events.extract_fee(n), 1, "10 → 最低 1")
	n.content.erase("fee")
	t.eq(rs.events.extract_fee(n), 0, "免费的不变")
	n.content["fee"] = 50
	var s2 := _reload(f)
	t.eq(s2.events.extract_fee(s2.map.get_node(exits[0])), 35, "存读：还少 15")
	rs.wallet.balance = 35
	rs.travel.current_id = exits[0]
	t.check(rs.try_extract(), "35 金撤得走")
	t.eq(rs.wallet.balance, 0, "只扣 35")
	Support.cleanup(PREFIX)


static func run_leave(t: TestCase) -> void:
	t.begin("150：在普通的点上付原价直接离章；149、付不起、没有开着的撤离点都不行；棋盘上别的东西照带走")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	_exits(rs, 50)
	var keep := ItemInstance.create(rs.items.get_def(&"bag_small"))
	t.check(rs.board.place(keep, Vector2i(3, 0), 0), "旁边再摆一只普通的包")
	_put(rs, 149, Vector2i(0, 0))
	rs.wallet.balance = 49
	t.eq(_why(rs, EscapeBag.LEAVE), "x_poor", "49 金：付不起")
	rs.wallet.balance = 60
	t.eq(_why(rs, EscapeBag.LEAVE), "need", "149：不够")
	_put(rs, 1, Vector2i(1, 0))
	t.eq(_why(rs, EscapeBag.LEAVE), "", "150：够了")
	var types := {}
	for id in _exits(rs, 50):
		types[id] = true
		rs.map.get_node(id).type = &"junction"
	t.eq(_why(rs, EscapeBag.LEAVE), "none", "没有开着的撤离点：没有这一项")
	for id in types:
		rs.map.get_node(id).type = &"extract"
	var gone := _pack(rs).uid
	var kept := keep.uid     # 结算进局外时会换号，先记下
	t.eq(_throw(f, EscapeBag.LEAVE), "", "扔成了")
	t.eq(rs.phase, RunState.Phase.EXTRACTED, "撤离结算")
	t.eq(rs.wallet.balance, 10, "付了原价 50")
	t.eq(f.screen, GameFlow.Screen.RESULT, "进结算")
	t.check(f.result != null and f.result.is_extracted(), "算撤离成功")
	t.eq(String(f.result.destinations.get(kept, {}).get("target", "")), "carried", "别的包带走了")
	t.check(not f.result.destinations.has(gone), "扔掉的包不在账上")
	t.check(not f.result.lost_items.any(func(i: ItemInstance) -> bool: return i.uid == gone), "也不算遗失")
	t.eq(EscapeBag.context(rs), "", "结束了：不能再用")
	Support.cleanup(PREFIX)


static func run_refuse(t: TestCase) -> void:
	t.begin("锁着的、借来的、固定的、托付的、跨包的在里面：整只不能扔，逐件写原因，什么都不丢")
	var f := _open(t)
	if f == null:
		return
	var rs := f.run
	_ready_all(rs)
	_exits(rs, 50)
	var uid := _pack(rs).uid
	var it := _put(rs, 80, Vector2i(0, 0))
	var other := ItemInstance.create(rs.items.get_def(&"bag_small"))
	t.check(rs.board.place(other, Vector2i(2, 0), 0), "隔壁再摆一只包")
	var span := ItemInstance.create(it.def.duplicate(true))
	span.def.shape = ItemShape.new()
	span.def.shape.cells = [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i]
	var cases := {
		"x_locked": [func(): it.set_locked(true), func(): it.set_locked(false)],
		"x_loan": [func(): it.state["role_loan"] = true, func(): it.state.erase("role_loan")],
		"x_kept": [func(): it.set_pinned(true), func(): it.set_pinned(false)],
		"x_span": [func(): t.check(rs.board.place(span, Vector2i(1, 1), 0), "跨包摆上"), func(): rs.board.remove(span.uid)],
	}
	for why: String in cases:
		cases[why][0].call()
		var p := EscapeBag.plan(rs, uid)
		t.eq(p["why"], "x_bag", "%s：整只不能扔" % why)
		t.check((p["items"] as Array).any(func(r: Dictionary) -> bool: return r["why"] == why), "那一件写着原因")
		t.eq(EscapeBag.throw(rs, uid, EscapeBag.CUT, -1, p["key"]), "x_bag", "硬扔也不行")
		t.check(rs.board.has_item(uid) and rs.board.has_item(it.uid) and rs.escape.get("used", {}).is_empty(), "什么都没丢")
		cases[why][1].call()
	t.eq(EscapeBag.plan(rs, uid)["why"], "", "都拿掉：能扔")
	var cargo := ItemInstance.create(rs.items.get_def(&"merchant_cargo"))
	t.eq(EscapeBag.item_refusal(rs, cargo), "x_entrusted", "承运货不能扔")
	_pack(rs).set_locked(true)
	t.eq(EscapeBag.plan(rs, uid)["why"], "x_locked", "包自己锁着也不行")
	Support.cleanup(PREFIX)


static func run_quiet(t: TestCase) -> void:
	t.begin("没带逃生袋：走几步也不多写存档键")
	var f := _open(t)
	if f == null:
		return
	_clear(f.run)
	_walk(f, 2)
	t.check(f.run.escape.is_empty(), "账是空的")
	t.check(not f.run.to_dict().has("escape_bag"), "存档没有新键")
	t.check(not JSON.stringify(f.run.to_dict()).contains("stalled"), "猎手也没有新键")
	Support.cleanup(PREFIX)
