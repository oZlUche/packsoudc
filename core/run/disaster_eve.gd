class_name DisasterEve
extends RefCounted

## Q41 首测只从两图普通搜索可出的便携原料中取一件。
const MATERIALS := {
	"antler": {"zh":"鹿角", "en":"Antler"},
	"iron_ore": {"zh":"铁矿石", "en":"Iron Ore"},
	"beast_fang": {"zh":"兽牙", "en":"Beast Fang"},
}


static func allowed(id: StringName) -> bool:
	return MATERIALS.has(String(id))


static func offer(run: RunState) -> void:
	if run.chapter == null or run.chapter.id not in [&"free_mode", &"clockwork_hourglass"]:
		return
	if run.events.rules == null or run.events.rules.search == null or run.items == null:
		return
	var candidates: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"battle" or n.danger < 1 or not run.intel_known(id) or n.is_visited() or NodeEvents.effective_type(n) != &"battle":
			continue
		if n.content.has("caravan_until") or not n.content.has("enemy"):
			continue
		# 只接受自然生成的普通敌群，附带任务或脚本元数据的节点一律跳过。
		var plain := true
		for key in n.content:
			if key not in ["enemy", "strength", "board", "items", "wild", "build", "stamina_mult", "hp_mult", Terrain.KEY]:
				plain = false
				break
		if plain:
			candidates.append(id)
	var materials: Array[StringName] = []
	for id in SearchSession.candidates(run.events.rules.search, run.items, 1):
		if allowed(id):
			materials.append(id)
	register(run, candidates, materials)


static func register(run: RunState, candidates: Array[int], materials: Array[StringName]) -> void:
	for id: int in run.map.node_ids():
		var node: MapNode = run.map.get_node(id)
		if node.content.has("eve"):
			return
	var target: MapNode = null
	var target_count: int = 0
	for id: int in run.map.node_ids():
		var node: MapNode = run.map.get_node(id)
		if node.content.has("caravan_until") and CaravanStop.ordinary(node):
			target = node
			target_count += 1
	if target_count != 1 or target == null:
		return
	var exits: Array[int] = []
	for id: int in run.map.node_ids():
		var node: MapNode = run.map.get_node(id)
		if node.type == &"extract" and NodeEvents.effective_type(node) == &"extract" and PaidExtracts.fee_of(node) == 0:
			exits.append(id)
	if exits.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("eve:offer:%d" % run.run_seed)
	if rng.randi_range(0, 99) >= 12:
		return
	if ShrineFire.take_over(run, target, exits):     # SCENE-01：同一次机会里换成神坛失火
		return
	if candidates.is_empty() or materials.is_empty():
		return
	var choice: Dictionary = CaravanStop.choose(run.travel, candidates, exits, rng.randi())
	if choice.is_empty():
		return
	var chosen_id: int = choice["id"]
	var cost: int = choice["cost"]
	var cd: CountdownModule = CountdownModule.of(run)
	if cd != null and cd.has_countdown() and cd.spent_at(run.travel.clock.total + cost) >= cd.limit():
		return
	var mat_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	mat_rng.seed = hash("eve_material:%d" % run.run_seed)
	var material: StringName = materials[mat_rng.randi_range(0, materials.size() - 1)]
	var material_str: String = String(material)
	target.content.erase("caravan_until")
	run.map.get_node(chosen_id).content["eve"] = {
		"node": chosen_id,
		"item": material_str,
		"until": run.travel.clock.total + cost + 2,
		"paid": false
	}


static func _as_int(value: Variant, fallback: int) -> int:
	var kind: int = typeof(value)
	if kind == TYPE_INT:
		return int(value)
	if kind == TYPE_FLOAT:
		var f: float = float(value)
		if is_nan(f) or is_inf(f):
			return fallback
		if f != floorf(f):
			return fallback
		if f > 9.0e18 or f < -9.0e18:
			return fallback
		return int(f)
	return fallback


static func remaining(node: MapNode, clock: ActionClock) -> int:
	if node == null or clock == null or node.is_visited():
		return 0
	if not node.content.get("eve") is Dictionary:
		return 0
	var eve: Dictionary = node.content.eve
	if eve.is_empty() or typeof(eve.get("paid")) != TYPE_BOOL or eve.paid:
		return 0
	if _as_int(eve.get("node"), -1) != node.id:
		return 0
	return maxi(0, _as_int(eve.get("until"), 0) - clock.total)


static func pay(node: MapNode, travel: MapTravel, items: ItemDatabase, corpse: GridInventory) -> bool:
	if travel == null or items == null or corpse == null or remaining(node, travel.clock) <= 0:
		return false
	if node.type != &"battle" or node.id != travel.current_id or travel.graph == null:
		return false
	if not travel.graph.has_node(node.id) or travel.graph.get_node(node.id) != node:
		return false
	var eve: Dictionary = node.content.eve
	var item_v: Variant = eve.get("item", null)
	var item_kind: int = typeof(item_v)
	if item_kind != TYPE_STRING and item_kind != TYPE_STRING_NAME:
		return false
	var item_text: String = String(item_v).strip_edges()
	if item_text.is_empty():
		return false
	var item_id: StringName = StringName(item_text)
	if not allowed(item_id):
		return false
	var def: ItemDef = items.get_def(item_id)
	if def == null:
		return false
	var instance: ItemInstance = ItemInstance.create(def, 0)
	if instance == null:
		return false
	var added: bool = false
	corpse.begin_batch()
	added = bool(corpse.try_add(instance, true))
	if not added:
		corpse.grow_rows(2)
		added = bool(corpse.try_add(instance, true))
	if added:
		eve["paid"] = true
	corpse.end_batch()
	return added
