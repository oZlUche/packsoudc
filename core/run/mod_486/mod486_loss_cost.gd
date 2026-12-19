## MOD-486：普通节点战败代价的取值与免罚扣减对照。只用通用上下文（合成小图 + 仓库真数据），不走求饶、猎手、逃跑。
##
## 独立复算：代价按「显式参数 → 节点内容 loss_cost → 核心点必死 → 规则表（缺 = 0）→ 没有规则 = 1」自己取；
## 扣减按「必死直接终局 → 非正不扣 → 配额内免罚 → 否则扣 max(1, 代价 − 减免)、扣光终局」自己算。
## 真打一场（立即 / 停在战前准备后开战 / 存档读回后开战），记体力流水、已免次数、终局原因与次数，逐项比。
class_name Mod486LossCost
extends RefCounted

const DEFAULT := -1     # 与 NodeEvents.LOSS_DEFAULT 同值（自己写一份，不读它）
const DEATH := -2       # 与 NodeEvents.LOSS_DEATH 同值


## 代价从哪一层来、取多少
static func own_cost(type: StringName, content: Dictionary, loss_cost: int, rules: NodeRules) -> Dictionary:
	if loss_cost != DEFAULT:
		return {"cost": loss_cost, "from": "param"}
	if content.has("loss_cost"):
		return {"cost": int(content["loss_cost"]), "from": "content"}
	if type == &"core":
		return {"cost": DEATH, "from": "core"}
	if rules == null:
		return {"cost": 1, "from": "no_rules"}
	var table: Dictionary = rules.loss_cost
	if not table.has(String(type)):
		return {"cost": 0, "from": "missing"}
	return {"cost": int(table[String(type)]), "from": "table"}


## 输了之后该发生什么
static func own_settle(type: StringName, cost: int, forgiven: int, quota: int, discount: int, current: int) -> Dictionary:
	if cost == DEATH:
		return {"charge": 0, "forgiven": forgiven, "why": "death", "end": "boss_lost" if type == &"core" else "fatal_loss"}
	if cost <= 0:
		return {"charge": 0, "forgiven": forgiven, "why": "none", "end": ""}
	if forgiven < quota:
		return {"charge": 0, "forgiven": forgiven + 1, "why": "forgiven", "end": "vitality_depleted" if current <= 0 else ""}
	var want := maxi(1, cost - discount)
	var charge := mini(want, current)
	return {"charge": charge, "forgiven": forgiven, "why": "charged", "end": "vitality_depleted" if current - charge <= 0 else ""}


#region 通用上下文
class World:
	extends RefCounted
	var items: ItemDatabase
	var enemies: EnemyDatabase
	var pool: EnemyPool
	var rules: NodeRules
	var graph: MapGraph
	var vitality: Vitality
	var events: NodeEvents
	var ctx := RunContext.new()
	var ids: Dictionary = {}
	var flow: Array = []
	var ends: Array = []


static var _items: ItemDatabase
static var _enemies: EnemyDatabase


static func world(strong: bool, vmax: int, quota: int, discount: int, with_rules: bool = true, start: int = -1) -> World:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
		_enemies = EnemyDatabase.new()
		_enemies.load_all()
	var w := World.new()
	w.items = _items
	w.enemies = _enemies
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	w.pool = w.enemies.pool(chapter.enemy_pool)
	var rules: NodeRules = load(ContentPaths.asset_file("node_rules", String(chapter.node_rules)))
	w.rules = rules.duplicate(true) as NodeRules if with_rules else null
	if w.rules != null:
		w.rules.loss_cost = w.rules.loss_cost.duplicate(true)
	w.graph = MapGraph.new()
	var spawn := MapNode.new()
	spawn.id = 0
	spawn.type = &"spawn"
	w.graph.add_node(spawn)
	var i := 0
	for type in [&"battle", &"elite", &"core"]:
		i += 1
		var n := MapNode.new()
		n.id = i
		n.type = type
		n.tier = 3 if type == &"core" else 1
		n.content_seed = 4860 + i
		w.graph.add_node(n)
		w.graph.connect_nodes(0, i)
		w.ids[type] = i
	EnemyPlacer.fill(w.graph, w.pool, w.enemies, w.items, 0, &"")
	var travel := MapTravel.new(w.graph, ActionClock.new())
	travel.start_at(0)
	w.vitality = Vitality.new(vmax, start)
	w.events = NodeEvents.new(w.graph)
	w.events.vitality = w.vitality
	w.events.rules = w.rules
	w.events.pool = w.pool
	w.events.enemies = w.enemies
	w.events.items = w.items
	w.ctx.free_losses = quota
	w.ctx.loss_discount = discount
	var spec := strong_spec(w.items) if strong else weak_spec()
	w.events.hooks.register(&"player_spec", func() -> CombatantSpec: return spec)
	w.events.hooks.register(&"run_context", func() -> RunContext: return w.ctx)
	w.events.bind(travel)
	listen(w)
	return w


static func listen(w: World) -> void:
	var flow := w.flow
	var ends := w.ends
	w.vitality.changed.connect(func(_c: int, _m: int, delta: int, reason: StringName) -> void: flow.append([delta, String(reason)]))
	w.events.defeated.connect(func(reason: StringName) -> void: ends.append(String(reason)))


## 一万血、两把剑一面盾
static func strong_spec(items: ItemDatabase) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(8, 4), 0, false)
	for id in [&"longsword", &"shortsword", &"round_shield"]:
		var d := items.get_def(id)
		if d != null:
			board.try_add(ItemInstance.create(d, 0), true)
	return BattleCompiler.compile_board(board, CombatantBaseline.with_hp(10000.0))


## 一血空手：必输
static func weak_spec() -> CombatantSpec:
	return BattleCompiler.compile_board(null, CombatantBaseline.with_hp(1.0))
#endregion


## 打一场：mode = "now"（不停）/ "pending"（停在战前准备，再按开战）。返回一行对照
static func fight(w: World, type: StringName, extra: Dictionary, loss_cost: int, mode: String) -> Dictionary:
	var node := w.graph.get_node(int(w.ids[type]))
	var content := node.content.duplicate(true)
	content.merge(extra, true)
	var want_cost := own_cost(type, content, loss_cost, w.rules)
	var before := {"v": w.vitality.current, "forgiven": w.events.losses_forgiven, "flow": w.flow.size(), "ends": w.ends.size()}
	var got_cost := w.events.loss_cost_for(type, content, loss_cost)
	var won := false
	var finished: Array = []
	var on_done := func(_n: MapNode, _r: BattleResult, ok: bool) -> void: finished.append(ok)
	w.events.battle_finished.connect(on_done)
	w.events.pause_before_battle = mode != "now"
	var stored := {}
	w.events._battle_at(node, type, content, "node", loss_cost)
	if mode != "now":
		stored = w.events.pending_battle.duplicate(true)
		w.events.start_pending_battle()
	w.events.battle_finished.disconnect(on_done)
	won = not finished.is_empty() and bool(finished[0])
	return _row(w, type, want_cost, got_cost, won, before, mode, stored)


static func _row(w: World, type: StringName, want_cost: Dictionary, got_cost: int, won: bool, before: Dictionary, mode: String, stored: Dictionary) -> Dictionary:
	var want := {"charge": 0, "forgiven": int(before.forgiven), "why": "won", "end": ""}
	if not won:
		want = own_settle(type, int(want_cost.cost), int(before.forgiven), w.ctx.free_losses, w.ctx.loss_discount, int(before.v))
	var flow: Array = w.flow.slice(int(before.flow))
	var ends: Array = w.ends.slice(int(before.ends))
	var spent := 0
	for f in flow:
		if f[1] == "battle_lost":
			spent -= int(f[0])
	var r := {"type": String(type), "mode": mode, "from": want_cost.from, "cost": got_cost, "own_cost": want_cost.cost, "won": won,
		"v_before": before.v, "v_after": w.vitality.current, "spent": spent, "flow": flow, "forgiven": w.events.losses_forgiven,
		"why": want.why, "own_charge": want.charge, "own_forgiven": want.forgiven, "ends": ends, "own_end": want.end,
		"stored_cost": null, "over": w.events.over}
	if not stored.is_empty():
		r["stored_cost"] = int(stored.get("loss_cost", DEFAULT))
	r["match"] = got_cost == int(want_cost.cost) and spent == int(want.charge) and w.vitality.current == int(before.v) - spent \
		and w.events.losses_forgiven == int(want.forgiven) and ends == ([want.end] if want.end != "" else [])
	return r


## 卡要的情形，每组一个新世界；每组可连打多场
static func cases() -> Array:
	return [
		# [组名, 强/弱, 体力上限, 配额, 减免, 有规则, [[类型, 额外内容, 显式代价], …]]
		["多层同时给值：参数", false, 9, 0, 0, true, [[&"elite", {"loss_cost": 2}, 3]]],
		["多层同时给值：内容", false, 9, 0, 0, true, [[&"elite", {"loss_cost": 1}, DEFAULT]]],
		["规则表：普通 / 精英", false, 9, 0, 0, true, [[&"battle", {}, DEFAULT], [&"elite", {}, DEFAULT]]],
		["核心点：内容压过必死", false, 9, 0, 0, true, [[&"core", {"loss_cost": 1}, DEFAULT]]],
		["缺规则：表里没有这一类", false, 9, 0, 0, true, [[&"battle", {"__drop_rule": true}, DEFAULT]]],
		["没有规则", false, 9, 0, 0, false, [[&"elite", {}, DEFAULT]]],
		["零代价", false, 9, 2, 0, true, [[&"battle", {"loss_cost": 0}, DEFAULT]]],
		["负代价（非必死）", false, 9, 0, 0, true, [[&"battle", {"loss_cost": -3}, DEFAULT]]],
		["必败：显式必死", false, 9, 2, 0, true, [[&"battle", {}, DEATH]]],
		["必败：核心点", false, 9, 2, 0, true, [[&"core", {}, DEFAULT]]],
		["连续两败刚好耗尽配额", false, 9, 2, 0, true, [[&"elite", {}, DEFAULT], [&"elite", {}, DEFAULT], [&"elite", {}, DEFAULT]]],
		["减免大于代价", false, 9, 0, 5, true, [[&"elite", {}, DEFAULT], [&"battle", {}, DEFAULT]]],
		["扣光体力", false, 2, 0, 0, true, [[&"elite", {"loss_cost": 3}, DEFAULT], [&"battle", {}, DEFAULT]]],
		["配额内、体力已是 0", false, 3, 1, 0, true, [[&"battle", {}, DEFAULT], [&"battle", {}, DEFAULT]], 0],
		["胜利组", true, 9, 1, 0, true, [[&"elite", {"loss_cost": 3}, DEFAULT], [&"battle", {}, DEATH], [&"core", {}, DEFAULT]]],
	]


static func run_case(c: Array, mode: String) -> Array:
	var w := world(c[1], c[2], c[3], c[4], c[5], int(c[7]) if c.size() > 7 else -1)
	var out: Array = []
	for f in c[6]:
		var extra: Dictionary = (f[1] as Dictionary).duplicate()
		if extra.has("__drop_rule"):
			extra.erase("__drop_rule")
			w.rules.loss_cost.erase(String(f[0]))
		var r := fight(w, f[0], extra, f[2], mode)
		r["case"] = c[0]
		out.append(r)
	return out


static func all_rows(mode: String) -> Array:
	var out: Array = []
	for c in cases():
		out.append_array(run_case(c, mode))
	return out


## 立即与暂存后两种开战，同组同场的结果（体力、已免、终局、扣费流水）是否一样
static func same_both(now: Array, later: Array) -> bool:
	if now.size() != later.size():
		return false
	for i in now.size():
		for k in ["cost", "won", "v_after", "spent", "forgiven", "ends", "flow"]:
			if now[i][k] != later[i][k]:
				return false
	return true


## 暂存后、开战前把规则表改了：暂存里只记了显式参数（没写 = -1），代价在开战那一刻才取
static func pending_rule_change() -> Dictionary:
	var w := world(false, 9, 0, 0)
	var node := w.graph.get_node(int(w.ids[&"battle"]))
	var at_store := w.events.loss_cost_for(&"battle", node.content, DEFAULT)
	w.events.pause_before_battle = true
	w.events._battle_at(node, &"battle", node.content.duplicate(true), "node", DEFAULT)
	var stored := w.events.pending_battle.duplicate(true)
	w.rules.loss_cost["battle"] = 4
	var v0 := w.vitality.current
	w.events.start_pending_battle()
	return {"at_store": at_store, "stored": int(stored.get("loss_cost", DEFAULT)), "spent": v0 - w.vitality.current, "flow": w.flow}
