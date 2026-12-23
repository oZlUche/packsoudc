## 出征角色的局内规则。仅在自己的棋盘上读配发实物，临时战斗数值不写回定义。
extends RefCounted


static func rank(run: RunState, key: String) -> int:
	var lv := LevelModule.of(run)
	if lv == null or lv.paused:
		return 0
	var id := StringName("card_%s_%s" % [run.character_id, key])
	if run.active_faith_id() != &"" and (lv.rules().is_qual(id) or lv.rules().card(id).has("after")):
		return 0
	return lv.count_of(id)


static func bag(run: RunState, id: StringName) -> ItemInstance:
	for it: ItemInstance in run.board.bags():
		if it.is_pinned() and it.def.id == id:
			return it
	return null


static func before_battle(run: RunState, spec: CombatantSpec) -> void:
	if run.character_id == &"marcus":
		var lv := LevelModule.of(run)
		if lv != null and not lv.paused:
			spec.hold_rank = rank(run, "hold")
			var steady := rank(run, "steady")
			if steady > 0 and run.board != null:
				_mark_adjacent(run.board, spec, steady)
			if rank(run, "opening") > 0:
				spec.marcus_opening_directions = _marcus_opening_directions(run.board, spec)
			var fit := rank(run, "fit")
			var combined := rank(run, "combined")
			var rotation := rank(run, "rotation")
			var formation := rank(run, "formation") > 0
			var relay := rank(run, "relay") > 0
			if fit + combined + rotation > 0 or formation or relay:
				spec.marcus_team = {"fit": fit, "combined": combined, "rotation": rotation,
					"formation": formation, "relay": relay,
					"rotation_relay": rank(run, "relay_rotation") if relay else 0}
			var layers := lv.count_of(&"card_marcus_armor")
			if layers > 0:
				spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * 0.03 * layers)
			MarcusAward.compile(run, spec)     # MARCUS-03：旗手、论功行赏留勋、纵横战阵、各尽其才、军械保养
			MarcusShieldArray.apply(run.board, spec, {"discipline": rank(run, "discipline"), "rearguard": rank(run, "rearguard"),
				"cover": rank(run, "cover"), "line": rank(run, "line"), "array": rank(run, "array"), "wall": rank(run, "wall")})     # MARCUS-02 盾阵
	if run.character_id == &"brutus":
		preload("res://core/run/brutus_road.gd").compile(run, spec)
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += preload("res://core/run/brutus_road.gd").load_armor(run)
		var lv := LevelModule.of(run)
		if lv != null and not lv.paused:
			var layers := lv.count_of(&"card_brutus_mend")
			if layers > 0:
				spec.brutus_mend = layers
			var fury_layers := lv.count_of(&"card_brutus_fury")
			if fury_layers > 0:
				spec.brutus_fury = fury_layers
			var swing_layers := lv.count_of(&"card_brutus_swing")
			if rank(run, "toss") > 0:
				spec.toss = preload("res://core/run/brutus_road.gd").toss_spec(run, rank(run, "double_toss"))
			spec.brutus_grit = rank(run, "grit")
			if spec.brutus_grit > 0 and run.map != null:
				spec.brutus_grit_open = preload("res://core/run/brutus_grit_road.gd").pending(run.map.layout_meta)
			spec.brutus_last = rank(run, "last") > 0
			spec.brutus_recover = rank(run, "recover") > 0
			spec.brutus_harden = rank(run, "harden") > 0
			spec.brutus_burn = rank(run, "burn") > 0 and run.vitality != null and run.vitality.current >= 2
			spec.brutus_ember = rank(run, "ember") if spec.brutus_burn else 0
			var heavy := rank(run, "weight") > 0
			if (swing_layers > 0 or heavy) and run.board != null:
				for it: ItemInstance in run.board.items():
					if it.def.has_tag(&"weapon") and it.def.cell_count() >= 4:
						if heavy:
							spec.brutus_weight[it.uid] = ItemWeight.of_in(it, run.board)
						if swing_layers > 0:
							spec.brutus_swing[it.uid] = mini(swing_layers, 5) * 8
	if run.character_id == &"collector":
		preload("res://core/run/roles/collector_catalog.gd").compile(run, spec)     # COLLECTOR-02 展柜组合
		preload("res://core/run/roles/private_shop.gd").compile(run, spec)     # COLLECTOR-03 雇来的护卫
		preload("res://core/run/roles/collector_wealth.gd").compile(run, spec)     # COLLECTOR-05 持金流
	if run.character_id == GardenerCards.CHARACTER:
		GardenerCards.compile(run, spec)     # GARDENER-03
	if run.character_id == &"tamer":
		TamerCards.compile(run, spec)     # TAMER-02：驯兽师八张牌
	if run.character_id == &"gardener" and GardenModule.of(run) != null:
		GardenModule.of(run).finish(spec)     # GARDENER-02：料理的回血和特别搭配
	if run.character_id == &"gambler":
		preload("res://core/run/roles/gambler_cards.gd").compile(run, spec)
	if run.character_id == MerchantRoute.CHARACTER:
		MerchantCards.compile(run, spec)     # MERCHANT-02【分运】
	if run.character_id == &"astrologer":
		preload("res://core/run/star_visits.gd").compile(run, spec)
		if rank(run, "guide") > 0:
			preload("res://core/run/guide_rewards.gd").compile(run, spec)
		spec.orion = sequence_ready(run, "orion")
		spec.libra = sequence_ready(run, "libra")
		if spec.libra:
			spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * 0.15)
		_chart(run, spec)
		_elements(run, spec)
	if run.character_id == &"astrologer" and rank(run, "ward") > 0:
		var ratio := stars(run) * 0.05 + (0.15 if run.map.layout_meta.get("ward_due", false) else 0.0)
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * ratio)
	if run.character_id == &"scavenger" and rank(run, "launcher") > 0:
		preload("res://core/run/scrap_ammo.gd").compile(run, spec)
	if run.character_id == &"scavenger" and rank(run, "ballast") > 0 and run.carry_capacity() > 0:
		var w := preload("res://core/run/scavenger_bundle.gd").weight(run, true)
		var armor := floori(spec.max_hp_int() * 0.5 * w / run.carry_capacity())
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += armor * StatMath.ONE
	if run.character_id != &"mechanist":
		return
	var box := bag(run, &"gear_case")
	if box == null:
		return
	var board := run.board
	var materials := preload("res://core/run/gear_material_map.gd").compile(board, box, rank(run, "retrofit") > 0, rank(run, "train") > 0)
	if not materials.is_empty():
		spec.gear_cards["materials"] = materials
	var driven: Array[int] = []
	var drivers: Array[int] = []
	var largest := 0
	var dims := preload("res://core/inventory/bag_geometry.gd").dims(box)
	var occupied := 0
	var size := {}
	for uid in board.contents_of(box.uid):
		var it := board.get_item(uid)
		var local := GridInventory.to_local(box, it)
		var cells := it.def.cells_rotated(local.rot)
		var right := 0
		for c in cells:
			if c.x + local.origin.x >= dims.x:
				right += 1
		if materials.has(uid):
			driven.append(uid)
			size[uid] = cells.size()
			continue
		var part := spec.item_of(uid)
		if part == null or not part.rules.any(func(r: AbilityRule) -> bool: return r.trigger.is_self_driven()):
			continue
		size[uid] = cells.size()
		if right == 0:
			driven.append(uid)
			part.stopped = rank(run, "bidirectional") == 0
		elif right == cells.size():
			drivers.append(uid)
	for y in dims.w:
		for x in range(dims.x, dims.x + dims.z):
			var p := box.def.shape.transform_point(Vector2i(x, y), box.rotation)
			if board.cell_uid(box.origin + p) != GridInventory.EMPTY_UID:
				occupied += 1
	driven.sort_custom(func(a: int, b: int) -> bool:
		return GridInventory.to_local(box, board.get_item(a)).origin.y < GridInventory.to_local(box, board.get_item(b)).origin.y)
	for uid in driven:
		if largest == 0 or size[uid] > size[largest]:
			largest = uid
	for uid in drivers:
		spec.gear_drives[uid] = driven
		spec.gear_period[uid] = (0.6 + 0.8 * occupied / (dims.z * dims.w)) * (0.8 + 0.1 * size[uid])
	for key in ["timing", "shift", "escape", "relay", "charge", "repeat", "pawl", "pressure", "resonance", "clutch", "recycle"]:
		spec.gear_cards[key] = rank(run, key)
	spec.gear_cards.energy = int(box.state.get("gear_energy", 0))
	spec.gear_cards.loss = int(box.state.get("gear_loss", 0))
	spec.gear_cards.train = rank(run, "train")
	if spec.gear_cards.train > 0:
		for branch in ["parallel", "series"]:
			spec.gear_cards[branch] = rank(run, branch)
	spec.gear_cards.cogs = rank(run, "cogs")
	spec.gear_cards.amplify = rank(run, "amplify") if spec.gear_cards.shift > 0 or spec.gear_cards.charge > 0 else 0
	preload("res://core/battle/gear_train.gd").prepare(board, board.contents_of(box.uid), spec)
	spec.gear_preload = rank(run, "preload") > 0
	spec.gear_discount = rank(run, "tune") * 8
	spec.gear_bonus[largest] = rank(run, "flywheel") * 12


## 经尺按包内局部坐标读取首行，每件只记一次。首个匹配占用蓝色名额。
static func _chart(run: RunState, spec: CombatantSpec) -> void:
	var chart := bag(run, &"star_ruler")
	if chart == null:
		return
	var seen := {}
	var line := ""
	for x in 4:
		var pos := chart.origin + chart.def.shape.transform_point(Vector2i(x, 0), chart.rotation)
		var uid := run.board.cell_uid(pos)
		if seen.has(uid) or run.board.bag_of(uid) != chart.uid:
			continue
		seen[uid] = true
		var it := run.board.get_item(uid)
		if it.def.has_tag(&"remedy"):
			line += "B"
		elif it.def.id == &"whetstone" or it.def.has_tag(&"shield"):
			line += "A"
		else:
			line += "-"
	if line.begins_with("BB"):
		spec.stream_heal = (3 + 2 * (line.count("B") - 2)) * StatMath.ONE
	elif line.begins_with("AA"):
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += (8 + 4 * (line.count("A") - 2)) * StatMath.ONE


static func _elements(run: RunState, spec: CombatantSpec) -> void:
	var glow := rank(run, "glow")
	var colors := rank(run, "colors")
	if glow + colors == 0:
		return
	var sources := {}
	for item in spec.items:
		if run.board.get_item(item.source_uid) == null:
			continue
		for element in ReactionResolver.elements_of_item(item):
			if not sources.has(element):
				sources[element] = {}
			sources[element][item.source_uid] = true
	if colors > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * sources.size() * colors / 100.0)
	if glow == 0:
		return
	for item in spec.items:
		var inst := run.board.get_item(item.source_uid)
		if inst == null or not inst.def.has_tag(&"weapon"):
			continue
		var shared := {}
		for element in ReactionResolver.elements_of_item(item):
			shared.merge(sources[element])
		shared.erase(item.source_uid)
		spec.star_discount[item.source_uid] = 2 * glow * mini(5, shared.size())


static func route_arrive(run: RunState, intent: MoveIntent) -> void:
	if run == null or intent == null or run.character_id != &"astrologer" or run.map == null:
		return
	if intent.kind != MoveIntent.STEP or intent.to_id in run.map.goal_ids:
		return
	var node := run.map.get_node(intent.to_id)
	if node == null:
		return
	var kind := NodeEvents.effective_type(node)
	_sequence_arrive(run, intent, node, kind)
	if kind not in COMMON + [&"chest"]:
		return
	if rank(run, "route") <= 0:
		return
	var meta := run.map.layout_meta
	if bool(meta.get("route_earned", false)):
		return
	var current := String(kind)
	var previous := String(meta.get("route_last_type", ""))
	if previous != "" and previous == current:
		meta["route_ready"] = true
		meta["route_earned"] = true
		meta.erase("route_last_type")
	else:
		meta["route_last_type"] = current


const Echo := preload("res://core/run/star_echo.gd")


static func _sequence_arrive(run: RunState, intent: MoveIntent, node: MapNode, kind: StringName) -> void:
	if intent.from_id == intent.to_id:
		return
	var seq := _sequence_state(run, true)
	var seen: Dictionary = seq["seen"]
	var id := str(node.id)
	if seen.has(id):
		return
	seen[id] = true
	if kind not in COMMON + [&"chest"] or rank(run, "sequence") <= 0:
		return
	var visits: Array = seq["visits"]
	visits.append(String(kind))
	if visits.size() < 3:
		return
	var first := String(visits[0])
	var second := String(visits[1])
	var third := String(visits[2])
	visits.clear()
	var reward := ""
	if first == second and second == third:
		reward = "orion"
	elif first == second or first == third or second == third:
		reward = "libra"
	else:
		reward = "traveler"
	Echo.award(seq, reward, rank(run, "echo"))


static func _sequence_state(run: RunState, create: bool) -> Dictionary:
	if run == null or run.map == null:
		return {}
	var meta := run.map.layout_meta
	var value: Variant = meta.get("sequence", null)
	var state: Dictionary
	if value is Dictionary:
		state = value
	else:
		if not create:
			return {}
		state = {"visits": [], "ready": {}, "seen": {}}
		meta["sequence"] = state
	if not (state.get("visits") is Array):
		state["visits"] = []
	if not (state.get("ready") is Dictionary):
		state["ready"] = {}
	if not (state.get("seen") is Dictionary):
		state["seen"] = {}
	return state


static func sequence_ready(run: RunState, key: String) -> bool:
	if run == null or run.character_id != &"astrologer" or run.map == null:
		return false
	if key not in ["orion", "libra", "traveler"]:
		return false
	if rank(run, "sequence") <= 0:
		return false
	var seq := _sequence_state(run, false)
	if seq.is_empty():
		return false
	return Echo.remaining(seq, key) > 0


static func sequence_spend(run: RunState, key: String) -> bool:
	if not sequence_ready(run, key):
		return false
	var seq := _sequence_state(run, false)
	return Echo.spend(seq, key)


static func sequence_hint(run: RunState) -> String:
	if run == null or run.character_id != &"astrologer" or run.map == null:
		return ""
	var enabled := rank(run, "sequence") > 0
	var seq := _sequence_state(run, false)
	var visits: Array = []
	if not seq.is_empty():
		visits = seq["visits"]
	var reward_labels := {"orion": "猎户座", "libra": "天秤座", "traveler": "旅人座"}
	var pending := ""
	for key in ["orion", "libra", "traveler"]:
		var remaining := Echo.remaining(seq, key)
		if remaining > 0:
			if pending != "":
				pending += "、"
			pending += String(reward_labels[key])
			if remaining > 1:
				pending += "×%d" % remaining
	if not enabled and visits.is_empty() and pending == "":
		return ""
	var progress := "0/3"
	if not visits.is_empty():
		var type_labels := {"battle": "战斗", "search": "搜索", "event": "事件", "shop": "商店", "rest": "休息", "chest": "宝箱"}
		var path := ""
		for raw in visits:
			var type_key := String(raw)
			var label := String(type_labels.get(type_key, type_key))
			if path != "":
				path += "→"
			path += label
		progress = path + "（%d/3）" % visits.size()
	var result := ("连星：" if enabled else "连星（停用）：") + progress
	if pending != "":
		result += "；待用：" + pending
	return result


static func first_step(run: RunState, intent: MoveIntent) -> void:
	if run.character_id != &"astrologer" or intent.kind != MoveIntent.STEP or intent.to_id in run.map.goal_ids:
		return
	var level := rank(run, "fulfill")
	var node := run.map.get_node(intent.to_id)
	if level == 0 or NodeEvents.effective_type(node) not in COMMON + [&"chest"]:
		return
	var meta := run.map.layout_meta
	var visits := int(meta.get("star_visits", 0)) + 1
	if visits >= 9 - level:
		visits -= 9 - level
		var used := int(meta.get("stars_used", 0))
		if used > 0:
			meta["stars_used"] = used - 1
		else:
			meta["star_credit"] = true
	meta["star_visits"] = visits


static func route_free(run: RunState) -> bool:
	return run != null and run.character_id == &"astrologer" and run.map != null and rank(run, "route") > 0 and bool(run.map.layout_meta.get("route_ready", false))


static func stars(run: RunState) -> int:
	return maxi(0, 2 + rank(run, "renew") - int(run.map.layout_meta.get("stars_used", 0)))


const COMMON := [&"battle", &"search", &"event", &"shop", &"rest"]
const SALVAGE := {
	&"scrap_sword": [&"metal_clasp", &"link_pin"],
	&"scrap_shield": [&"nail_keg"],
	&"scrap_armor": [&"tanned_leather", &"metal_clasp"],
	&"brass_plating": [&"metal_clasp", &"metal_clasp"],
	&"shortsword": [&"metal_clasp", &"link_pin"],
	&"bronze_lamp_stand": [&"metal_clasp", &"metal_clasp", &"metal_clasp"],
}


static func targets(run: RunState, preview := false) -> Array[int]:
	var out: Array[int] = []
	if run.character_id != &"astrologer" or run.phase != RunState.Phase.ON_MAP or run.map == null or run.chapter == null or run.chapter.map_source == null or (stars(run) <= 0 and not route_free(run) and not (preview and rank(run, "oracle") > 0)) or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return out
	var queue := [run.travel.current_id]
	var seen := {run.travel.current_id: true}
	var stored := NodeStorageModule.of(run)
	for depth in 2 + rank(run, "reach"):
		var layer := []
		for id in queue:
			for edge in run.map.edges_of(id):
				var to := edge.other(id)
				if seen.has(to) or not edge.passable_from(id) or edge.is_portal():
					continue
				seen[to] = true
				layer.append(to)
				var node := run.map.get_node(to)
				if node.state != MapNode.State.UNVISITED or node.type not in COMMON or node.id in run.map.goal_ids:
					continue
				if node.content.has("recharted") or node.content.has("outcome") or node.content.has("fixed") or node.content.has("resolved_type"):
					continue
				if stored != null and not stored.stored_at(to).is_empty():
					continue
				if node.type in [&"shop", &"rest"] and run.map.nodes.values().filter(func(n: MapNode) -> bool: return NodeEvents.effective_type(n) == node.type).size() <= 1:
					continue
				if not options(run, node).is_empty():
					out.append(to)
		queue = layer
	return out


const Redraw := preload("res://core/run/star_redraw.gd")
const REVEALED := "triad_revealed"


static func options(run: RunState, node: MapNode) -> Array[StringName]:
	return star_pool(run, node).slice(0, 3 if rank(run, "triad") > 0 else 1)


static func star_pool(run: RunState, node: MapNode) -> Array[StringName]:
	var out: Array[StringName] = []
	var excluded := run.events._reveal_exclude(node)
	excluded.append(node.type)
	var rng := run.events._rng_for(node, "rechart")
	var weights := {}
	for key in run.events.rules.random_weights:
		var kind := StringName(key)
		if kind in excluded or kind not in COMMON + [&"chest"]:
			continue
		var weight := float(run.events.rules.random_weights[key])
		if weight > 0:
			weights[kind] = weight
	while not weights.is_empty():
		var next := NodeRules._weighted(weights, rng, &"")
		if not weights.erase(next):
			break
		if next == &"battle" and not EnemyKit.has_enemy(run.events._enemy_for(node, next, run.events._rng_for(node, "retype"))):
			continue
		out.append(next)
	return out


static func rechart(run: RunState, id: int, index: int) -> bool:
	if id not in targets(run):
		return false
	var node := run.map.get_node(id)
	var choices := options(run, node)
	var pending: Dictionary = run.map.layout_meta.get(REVEALED, {})
	if not pending.is_empty():
		if int(pending.id) != id or not Redraw.valid(star_pool(run, node), pending.row, rank(run, "avoid")):
			return false
		choices.clear()
		for kind in pending.row.cards:
			choices.append(StringName(kind))
	if index < 0 or index >= choices.size():
		return false
	var old := node.content.duplicate(true)
	run.events.retype(node, choices[index])
	if choices[index] == &"battle" and not EnemyKit.has_enemy(node.content):
		node.content = old
		return false
	if choices[index] == &"chest":
		ChestPlacer.roll_one(node, run.events.chest_rules(), run.events.chest_skin)
	run.map.layout_meta.erase(REVEALED)
	node.content["recharted"] = true
	if route_free(run):
		run.map.layout_meta["route_ready"] = false
		node.content["route_free"] = true
	elif not run.map.layout_meta.erase("star_credit"):
		run.map.layout_meta["stars_used"] = int(run.map.layout_meta.get("stars_used", 0)) + 1
	return true


static func samples(run: RunState) -> Dictionary:
	var result := {}
	var sack := bag(run, &"rag_bag")
	if sack != null:
		for uid in run.board.contents_of(sack.uid):
			var def := run.board.get_item(uid).def
			if def.has_tag(&"material"):
				result[def.id] = true
			elif def.has_tag(&"component") and rank(run, "sample") > 0:
				result[def.id] = true
				for key in SALVAGE:
					if def.id in SALVAGE[key]:
						result[key] = true
	return result


static func adjust(run: RunState, ids: Array[StringName], weights: Array[float], ordinary: bool) -> void:
	if run != null and run.character_id == GardenerCards.CHARACTER and ordinary:
		GardenerCards.adjust(run, ids, weights)     # GARDENER-03【辨草】
	if run == null or run.character_id != &"scavenger" or ids.is_empty():
		return
	var match_ids := samples(run)
	var multiplier := 2.0 + 0.5 * rank(run, "sample")
	var eye := 0.25 * rank(run, "eye") if ordinary else 0.0
	var before := {}
	var after := {}
	for i in ids.size():
		var tier := run.items.get_def(ids[i]).rarity
		before[tier] = float(before.get(tier, 0.0)) + weights[i]
		if match_ids.has(ids[i]):
			weights[i] *= multiplier
		if SALVAGE.has(ids[i]) or run.items.get_def(ids[i]).has_tag(&"component"):
			weights[i] *= 1.0 + eye
		after[tier] = float(after.get(tier, 0.0)) + weights[i]
	for i in ids.size():
		var tier := run.items.get_def(ids[i]).rarity
		if after[tier] > 0.0:
			weights[i] *= float(before[tier]) / float(after[tier])


static func revisit(run: RunState, intent: MoveIntent) -> void:
	if run == null or intent == null or run.character_id != &"scavenger" or intent.kind != MoveIntent.STEP or intent.from_id == intent.to_id or not run.searched_nodes.has(intent.to_id) or rank(run, "return") == 0:
		return
	var node := run.map.get_node(intent.to_id)
	if node == null or NodeEvents.effective_type(node) != &"search":
		return
	var rules := run.events.rules.search
	var pool := SearchSession.candidates(rules, run.items).filter(func(id: StringName) -> bool: return run.items.get_def(id).has_any_tag([&"material", &"component"]))
	if pool.is_empty():
		return
	var weights := SearchSession.item_weights(pool, rules, run.items, run.events._depth_of(node), node.danger, node.produce)
	adjust(run, pool, weights, false)
	var rng := run.events._rng_for(node, "return_%d" % run.travel.history.size())
	var picked: Array[StringName] = [SearchSession._pick(pool, weights, rng)]
	var again := rank(run, "again")
	if again > 0 and rng.randf() < minf(float(again) * 0.25, 0.75):
		picked.append(SearchSession._pick(pool, weights, rng))
	var added := _revisit_admit(run, picked)
	if added.is_empty():
		return
	var level := LevelModule.of(run)
	for it in added:
		run.record_source(it, "revisit")
		if level != null:
			level.note_gift(it, true)


static func _revisit_admit(run: RunState, ids: Array[StringName]) -> Array[ItemInstance]:
	var added: Array[ItemInstance] = []
	for id in ids:
		var def := run.items.get_def(id)
		if def == null or not run.storage.can_admit(def):
			return added
	for id in ids:
		var it := ItemInstance.create(run.items.get_def(id))
		if not run.storage.admit(it):
			for previous in added:
				run.storage.remove(previous.uid)
			added.clear()
			return added
		added.append(it)
	return added


static func can_salvage(run: RunState, it: ItemInstance) -> bool:
	return run.character_id == &"scavenger" and run.phase == RunState.Phase.ON_MAP and it != null \
		and run.board.get_item(it.uid) == it and SALVAGE.has(it.def.id) and not it.is_pinned() \
		and not it.is_locked_by_player() and not run.board.is_locked(it.uid) and not run._merchant_owns(it.uid)


## 仅供拆分界面查询。与正常拆分互斥，不计入拆得干净的额外产物。
static func transfer_options(run: RunState, source: ItemInstance, target: ItemInstance) -> Array[Dictionary]:
	if rank(run, "transfer") <= 0 or not can_salvage(run, source) or target == null or target == source:
		return []
	if run.board.get_item(target.uid) != target or target.is_pinned() or target.is_locked_by_player():
		return []
	if run.board.is_locked(target.uid) or run._merchant_owns(target.uid):
		return []
	return preload("res://core/run/salvage_transfer.gd").preview(source, target, run.items, SALVAGE[source.def.id], rank(run, "retain"))


static func products(run: RunState, it: ItemInstance) -> Array:
	var result: Array = SALVAGE[it.def.id].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:salvage:%d" % [run.run_seed, it.uid])
	if rng.randi_range(1, 100) <= [0, 20, 35, 50][rank(run, "clean")]:
		result.append(result[rng.randi_range(0, result.size() - 1)])
	return result


static func salvage(run: RunState, uid: int) -> bool:
	var original := run.board.get_item(uid)
	if not can_salvage(run, original):
		return false
	var created: Array[ItemInstance] = []
	for id in products(run, original):
		var def := run.items.get_def(id)
		if def == null or not run.storage.can_admit(def):
			return false
		created.append(ItemInstance.create(def))
	var added: Array[ItemInstance] = []
	for part in created:
		if not run.storage.admit(part):
			for previous in added:
				run.storage.remove(previous.uid)
			return false
		added.append(part)
	if run.board.remove(uid) == null:
		for part in added:
			run.storage.remove(part.uid)
		return false
	for part in added:
		run.record_source(part, "salvage", [uid])
	return true


## Snapshot compass position of each valid weapon bordering the medal.
static func _marcus_opening_directions(board: GridInventory, spec: CombatantSpec) -> Dictionary:
	var directions := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	var border := {}
	for badge: ItemInstance in board.items():
		if badge.def.id == &"legion_phalera":
			for cell in badge.cells():
				for i in directions.size():
					var neighbor: Vector2i = badge.origin + cell + directions[i]
					border[neighbor] = mini(int(border.get(neighbor, 4)), i)
	var result := {}
	for item: ItemInstance in board.items():
		if not item.def.has_tag(&"weapon") or spec.item_of(item.uid) == null:
			continue
		var first := 4
		for cell in item.cells():
			first = mini(first, int(border.get(item.origin + cell, 4)))
		if first < 4:
			result[item.uid] = first
	return result


static func _mark_adjacent(board: GridInventory, spec: CombatantSpec, layers: int) -> void:
	var border := {}
	for badge: ItemInstance in board.items():
		if badge.def.id == &"legion_phalera":
			for cell in badge.cells():
				for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					border[badge.origin + cell + direction] = true
	for it: ItemInstance in board.items():
		if it.def.has_tag(&"weapon") and spec.item_of(it.uid) != null:
			for cell in it.cells():
				if border.has(it.origin + cell):
					spec.steady_uids[it.uid] = layers
					break


## 用同一传动器预览全员成功时的拓扑，不模拟耐力、蓄力与换挡。
static func train_hint(run: RunState) -> String:
	var spec := run.compile_player(true)
	if spec.gear_drives.is_empty():
		return "请在机关匣右侧放入驱动件。"
	var sources: Array[int] = []
	sources.assign(spec.gear_drives.values()[0])
	var cards := spec.gear_cards.duplicate()
	var trace := {}
	cards["preview"] = trace
	var lines: Array[String] = ["假设各件均发动成功，不含换挡与蓄力。"]
	var name_of := func(id: int) -> String:
		var it := run.board.get_item(id)
		return "%s%s" % [it.def.display_name, it.origin + Vector2i.ONE]
	preload("res://core/battle/gear_train.gd").send(cards, sources, 1.0, func(uid: int, power: float) -> bool:
		var row: Dictionary = trace[uid]
		var inputs: Array[String] = []
		if int(cards.get("parallel", 0)) > 0:
			for parent: int in row.inputs:
				inputs.append("%s %.1f%%" % [name_of.call(parent), row.inputs[parent] * 100.0])
		else:
			var prev: int = row.from
			while trace.has(prev):
				inputs.push_front(name_of.call(prev))
				prev = trace[prev].from
		var via := " + " if int(cards.get("parallel", 0)) > 0 else " → "
		var suffix := "转出 %.1f%%" % (row.power * 80.0) if int(row.left) > 0 else "到此为止"
		var relay := float(cards.network[uid].relay)
		if relay > 0:
			suffix = "中继转出 %.1f%%" % (row.power * relay * 100.0)
		lines.append("%s → %s ×%.3f（%s）" % [via.join(inputs), name_of.call(uid), power, suffix])
		return true)
	return "当前没有可传动的匣外道具。" if lines.size() == 1 else "\n".join(lines)


static func swap_pairs(run: RunState) -> Dictionary:
	if run != null and run.map != null and run.map.layout_meta.has(REVEALED):
		return {}
	if run == null or run.character_id != &"astrologer" or run.phase != RunState.Phase.ON_MAP or rank(run, "swap") <= 0:
		return {}
	if run.map == null or run.travel == null or run.chapter == null or run.chapter.map_source == null or run.chapter.map_source.mode == MapSource.Mode.PRESET:
		return {}
	if stars(run) <= 0 and not route_free(run):
		return {}
	var excluded := {}
	var stored := NodeStorageModule.of(run)
	for node: MapNode in run.map.nodes.values():
		if node.id in run.map.entry_ids or node.id in run.map.goal_ids or (stored != null and not stored.stored_at(node.id).is_empty()):
			excluded[node.id] = true
		for key in ["task", "quest", "mission", "fixed", "resolved_type", "outcome", "recharted"]:
			if node.content.has(key):
				excluded[node.id] = true
	return preload("res://core/run/star_pair_graph.gd").pairs(run.map, run.travel.current_id, 2 + rank(run, "reach"), excluded)


static func swap_sites(run: RunState, first: int, second: int, save: Callable) -> bool:
	if second not in swap_pairs(run).get(first, []) or not save.is_valid():
		return false
	var a := run.map.get_node(first)
	var b := run.map.get_node(second)
	var meta := run.map.layout_meta
	var prior := [a.type, b.type, a.content_seed, b.content_seed, a.content.duplicate(true), b.content.duplicate(true)]
	var charges := {}
	for key in ["stars_used", "route_ready", "star_credit"]:
		if meta.has(key):
			charges[key] = meta[key]
	if not preload("res://core/run/star_swap.gd").exchange(a, b, meta, route_free(run), stars(run)):
		return false
	if save.call():
		return true
	a.type = prior[0]
	b.type = prior[1]
	a.content_seed = prior[2]
	b.content_seed = prior[3]
	a.content = prior[4]
	b.content = prior[5]
	for key in ["stars_used", "route_ready", "star_credit"]:
		meta.erase(key)
	meta.merge(charges)
	return false


## 引星的路线报价。只读，选择与奖励未开放前不会自动生成星路。
static func guide_plan(run: RunState, kind: StringName, preferred: int = -1) -> Dictionary:
	if run == null or run.character_id != &"astrologer" or run.travel == null or run.travel.is_holding():
		return {}
	var cd := CountdownModule.of(run)
	var remaining := -1
	var delta := Callable()
	if cd != null and cd.has_countdown() and not cd.paused:
		remaining = cd.left()
		delta = cd.spent_delta
	var funds := run.wallet.balance if run.wallet != null else 0
	return preload("res://core/run/star_guide.gd").plan(run.travel, kind, remaining, funds, delta, preferred)
