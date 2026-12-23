## P04-5 · A11 取舍和平衡：同一面带「留白」词条的盾，A「留空」（包里留 ≥ 2 格，留白生效）对 B「塞满」（把同一次搜索翻到的东西
## 塞进那只包的空格，留白休眠，多背出东西）。三条自然路线（[member Loop.find_route] 依次找的三个种子，盾都是普通搜索真翻出来的），
## 每条打六种场面：短战、长战、高护甲、高回复、反击、低生命。分列生存、行动机会、携出物、余格、重量与耗耐。
## 这里只量不判输赢：断言只管「量得出来、两边确实不同、可复现」，数字打到日志和 [constant OUT] 里交给 Codex 看
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Call := preload("res://tests/battle/test_p04_call.gd")
## 反击场面：正式敌人池里没有挨打会打回来的敌人（筛查一个都没打出带 counter 的伤害），这里给「短战」那个敌人的第一件
## 加一条试验规则：挨打后连带打回 [constant COUNTER_HIT] 点物理（直接伤害，会被格挡减）。只在这个场面、只在测试里
const COUNTER_HIT := 3.0
const PREFIX := "p04loop"
const SCENES := ["short", "long", "armor", "regen", "counter", "low_hp"]
## 低生命场面：开战时生命上限按这个比例（不是扣血：一局里每场都满血开，低生命只能靠基线模拟）
const LOW_HP := 0.35
## 筛查：打满这么久才算「有来有回」（一两秒就倒的不比）
const CONTEST_SEC := 4.0
## 三条自然路线的种子（[member Loop.find_route] 从 1 起依次找到、盾带「留白」的头三条；改了内容找不到会直接报）
const SEEDS := [5, 112, 114]
## 两档玩家生命：开局的正式数值（0 = 不改基线）和中盘（升级、吃饭、装备后的量级）
const PROFILES := {"start": 0.0, "mid": 100.0}
const OUT := "user://p04_tradeoff.tsv"


## 敌人的一份内容（本色档位），和它编译出来的特征：生命、护甲、回复、挨打后出手的规则条数
static func _enemy_rows(run: RunState, max_strength: int) -> Array[Dictionary]:
	var ev := run.events
	var out: Array[Dictionary] = []
	var seen := {}
	for e in ev.pool.entries:
		if e == null or e.weight <= 0.0 or seen.has(e.enemy):
			continue
		if not e.node_types.is_empty() and not e.node_types.has(&"battle") and not e.node_types.has(&"elite"):
			continue
		var def := ev.enemies.enemy(e.enemy)
		if def == null or def.strength > max_strength:
			continue
		seen[e.enemy] = true
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s:%d" % [String(def.id), run.run_seed])
		var built := EnemyPlacer.build_content(def, ev.pool, ev.items, def.strength, rng)
		var content: Dictionary = built.get("content", {})
		var spec := EnemyKit.spec_of(content, ev.enemies, ev.pool, ev.items) if not content.is_empty() else null
		if spec == null:
			continue
		var armor := 0
		var regen := 0
		var counter := 0
		armor += spec.baseline.total_of(BattleStats.MAX_ARMOR) if spec.baseline != null else 0
		regen += spec.baseline.total_of(BattleStats.REGEN_HP) if spec.baseline != null else 0
		for it in spec.items:
			armor += it.stats.total_of(BattleStats.MAX_ARMOR)
			regen += it.stats.total_of(BattleStats.REGEN_HP)
			for r in it.rules:
				for fx in r.effects:
					if fx is ChangeResource and (fx as ChangeResource).target == CombatEffect.Target.SELF \
							and (fx as ChangeResource).resource_key == BattleStats.RES_HP and (fx as ChangeResource).amount > 0.0:
						regen += StatMath.from_float((fx as ChangeResource).amount)     # 自己回血的效果按一次的量记
				if r.trigger is DamageTrigger and (r.trigger as DamageTrigger).direction == DamageTrigger.Direction.TAKEN:
					counter += 1
		out.append({"id": def.id, "content": content, "hp": spec.max_hp_int(), "armor": armor, "regen": regen, "counter": counter})
	return out


## 六种场面各挑一个敌人。先用「留空」那一边把候选每个打一遍（筛查），只留打得有来有回的（≥ [constant CONTEST_SEC] 秒，或打赢）：
## 短 = 打赢里最快的；长 = 最久的；高护甲 / 高回复 = 那一项最大；反击 = 筛查里真挨了反击（伤害事件带 counter）最多的；
## 低生命 = 短战那个敌人、玩家生命上限乘 [constant LOW_HP]
static func _scenes(run: RunState, rows: Array[Dictionary]) -> Dictionary:
	var out := {}
	var live: Array[Dictionary] = []
	for r in rows:
		var probe := _fight(run, r["content"], "screen")
		if bool(probe["won"]) or float(probe["sec"]) >= CONTEST_SEC:
			var row := r.duplicate()
			row["probe"] = probe
			live.append(row)
	if live.is_empty():
		return out
	var won := live.filter(func(r: Dictionary) -> bool: return bool(r["probe"]["won"]))
	if not won.is_empty():
		won.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["probe"]["sec"]) < float(b["probe"]["sec"]))
		out["short"] = won[0]
		out["low_hp"] = won[0]
	var by_sec := live.duplicate()
	by_sec.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["probe"]["sec"]) < float(b["probe"]["sec"]))
	out["long"] = by_sec[-1]
	for key in ["armor", "regen"]:
		var best: Dictionary = {}
		for r in live:
			if int(r[key]) > 0 and (best.is_empty() or int(r[key]) > int(best[key])):
				best = r
		if not best.is_empty():
			out[key] = best
	var hit: Dictionary = {}
	for r in live:
		if int(r["probe"]["counters"]) > 0 and (hit.is_empty() or int(r["probe"]["counters"]) > int(hit["probe"]["counters"])):
			hit = r
	if not hit.is_empty():
		out["counter"] = hit
	elif out.has("short"):
		var made: Dictionary = (out["short"] as Dictionary).duplicate()
		made["made_counter"] = true
		out["counter"] = made
	return out


## 一场：和正式战斗同一条编译 + 开战钩子，种子按局与场面定；不结算（不改这一局）
static func _fight(run: RunState, content: Dictionary, scene: String, made_counter := false) -> Dictionary:
	var ev := run.events
	var enemy := EnemyKit.spec_of(content, ev.enemies, ev.pool, ev.items)
	if made_counter and not enemy.items.is_empty():
		var when_hit := OnDamage.new()
		when_hit.direction = DamageTrigger.Direction.TAKEN
		enemy.items[0].rules.append(Call._rule(when_hit, 0.0, [Call._hit(COUNTER_HIT)]))
	var keep := run.player_baseline
	if scene == "low_hp":
		var base := keep if keep != null else CombatantBaseline.default_baseline()
		var low: CombatantBaseline = base.duplicate()
		low.base_stats = base.base_stats.duplicate()
		low.base_stats["max_hp"] = float(base.base_stats.get("max_hp", 100.0)) * LOW_HP
		run.player_baseline = low
	var me: CombatantSpec = ev.hooks.player_spec()
	run.player_baseline = keep
	ev.hooks.before_battle(me, enemy, &"battle")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:%s" % [run.run_seed, scene, String(content.get("enemy", ""))])
	var limit := ev.rules.battle_time_limit if ev.rules != null else BattleSim.DEFAULT_TIME_LIMIT
	var res := BattleSim.run(me, enemy, rng, limit, ev.rules.overtime if ev.rules != null else null)
	var acts := 0
	var stamina := 0
	var taken := 0
	var blocked := 0
	var counters := 0
	var healed := 0
	var regen := 0
	var heal_events := 0
	var hp_left := StatMath.to_int(me.max_hp)
	for e in res.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			acts += 1
		elif e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0:
			var key := String(e.payload.get("key", ""))
			var delta := int(e.payload.get("delta", 0))
			if key == String(BattleStats.RES_STAMINA) and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_COST) and delta < 0:
				stamina -= delta
			elif key == String(BattleStats.RES_HP):
				hp_left = StatMath.to_int(int(e.payload.get("current", 0)))
				# Codex c3d54b121：回血从哪来要用实际事件核对 —— 治疗（道具、技能）和自然回复分开记
				if delta > 0 and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_HEAL):
					healed += delta
					heal_events += 1
				elif delta > 0 and String(e.payload.get("reason", "")) == String(BattleEvent.REASON_REGEN):
					regen += delta
		elif e.name == BattleEvent.DAMAGE and e.side == 0:
			taken += int(e.payload.get("amount", 0))
			blocked += int(e.payload.get("block", 0))
			if bool(e.payload.get(DamageResolver.COUNTER, false)):
				counters += 1
	return {"won": res.winner == 0, "sec": snappedf(res.duration_sec(), 0.1), "hp_left": hp_left, "hp_max": StatMath.to_int(me.max_hp),
		"acts": acts, "stamina": StatMath.to_int(stamina), "taken": StatMath.to_int(taken), "blocked": StatMath.to_int(blocked), "counters": counters,
		"healed": StatMath.to_int(healed), "heal_events": heal_events, "regen": StatMath.to_int(regen)}


## 把地上的（同一次搜索翻到的）和地上没有时的小件塞进盾所在的包，直到余格 < 需要的格数。返回塞进去的件数
static func _fill(run: RunState, uid: int, need: int) -> Array[ItemInstance]:
	var bag := run.board.bag_of(uid)
	var put: Array[ItemInstance] = []
	if bag == GridInventory.EMPTY_UID:
		return put
	var pile: Array = run.storage.items()
	pile.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.def.cell_count() < b.def.cell_count())
	for raw in pile:
		if BuildLayers.free_cells(run.board, bag) < need:
			break
		var inst := raw as ItemInstance
		if inst.def.is_bag:
			continue
		run.storage.remove(inst.uid)
		var placed := false
		for y in run.board.size.y:
			for x in run.board.size.x:
				for rot in 2:
					if placed:
						break
					if run.board.can_place_item(inst, Vector2i(x, y), rot) and run.board.place(inst, Vector2i(x, y), rot):
						if run.board.bag_of(inst.uid) == bag:
							placed = true
						else:
							run.board.remove(inst.uid)
		if placed:
			put.append(inst)
		else:
			run.storage.admit(inst)
	return put


static func _carry(run: RunState) -> Dictionary:
	var value := 0
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not inst.def.is_bag:
			value += ItemValue.of_in(inst, run.board)
	return {"items": run.board.item_count(), "value": value, "weight": run.carry_weight(), "cap": run.carry_capacity(),
		"load": run.encumbrance_level()}


static func run_leave_vs_fill(t: TestCase) -> void:
	t.begin("P04-5 · A11 取舍：同一面留白盾，留空对塞满 · 三条自然路线 × 两档生命 × 六种场面（短 / 长 / 高护甲 / 高回复 / 反击 / 低生命）")
	var c := NodeScreens._content()
	Formal.hold_later(c.items)     # 固定种子的路线：后来才进随机池的道具先拿掉
	var kit := NodeScreens._kit(c)
	var lines: Array[String] = ["route\tseed\tshield\taffix\tprofile\tvariant\tscene\tenemy\twon\tsec\thp_left\thp_max\tacts\tstamina\ttaken\tblocked\tcounters\tblock_stat\tfree\titems\tvalue\tweight\tcap\tload\thealed\theal_events\tregen"]
	var tally := {"leave": 0, "fill": 0, "even": 0}
	var covered := {}
	var differ := 0
	var routes := 0
	for seed_value in SEEDS:
		var route := Loop.find_route(c, kit, int(seed_value), int(seed_value) + 1)
		t.check(not route.is_empty(), "种子 %d 的路线还在（出生旁普通搜索点搜得到带词条的盾）" % int(seed_value))
		if route.is_empty():
			continue
		routes += 1
		for profile in PROFILES:
			var scenes := {}
			var per := {}
			for variant in ["leave", "fill"]:
				var got := Loop._start_with_shield(t, c, kit, route, false, float(PROFILES[profile]))
				if got.is_empty():
					continue
				var run: RunState = got["run"]
				var shield: ItemInstance = got["shield"]
				var uid := shield.uid
				var need := 0
				for a in ItemAffixes.of(shield).get("rolls", []):
					if StringName(String(a.get("id", ""))) == ItemAffixes.ROOM:
						need = maxi(need, int(a.get("value", 0)))
				t.check(need > 0, "种子 %d 的盾带留白" % int(seed_value))
				Loop._leave_room(t, run, uid)
				if variant == "fill":
					var put := _fill(run, uid, maxi(need, 1))
					t.check(not put.is_empty(), "种子 %d 塞满：把同一次搜到的 %d 件塞进盾那只包" % [int(seed_value), put.size()])
				var bag := run.board.bag_of(uid)
				var free := BuildLayers.free_cells(run.board, bag) if bag != GridInventory.EMPTY_UID else -1
				var block := StatMath.to_float(run.compile_player().item_of(uid).stats.total_of(BattleStats.BLOCK)) if run.board.has_item(uid) else -1.0
				var carry := _carry(run)
				if scenes.is_empty():
					var max_strength := 0
					for id in run.map.node_ids():
						var n := run.map.get_node(id)
						if (n.type == &"battle" or n.type == &"elite") and EnemyKit.has_enemy(n.content):
							max_strength = maxi(max_strength, int(n.content.get("strength", 0)))
					scenes = _scenes(run, _enemy_rows(run, max_strength))
				for scene in SCENES:
					if not scenes.has(scene):
						continue
					covered[scene] = true
					var row: Dictionary = scenes[scene]
					var r := _fight(run, row["content"], scene, bool(row.get("made_counter", false)))
					per["%s|%s" % [variant, scene]] = r
					if scene == "counter" and int(r["counters"]) > 0:
						covered["counter_hits"] = true
					lines.append("\t".join(PackedStringArray([str(routes), str(route["seed"]), String(shield.def.id), JSON.stringify(ItemAffixes.of(shield).get("rolls", [])),
						profile, variant, scene, String(row["id"]) + ("+反击" if bool(row.get("made_counter", false)) else ""), str(r["won"]), str(r["sec"]), str(r["hp_left"]), str(r["hp_max"]), str(r["acts"]),
						str(r["stamina"]), str(r["taken"]), str(r["blocked"]), str(r["counters"]), str(block), str(free), str(carry["items"]),
						str(carry["value"]), str(carry["weight"]), str(carry["cap"]), str(carry["load"]), str(r["healed"]), str(r["heal_events"]), str(r["regen"])])))
				(got["flow"] as GameFlow).to_main_menu()
				Support.cleanup(PREFIX)
			for scene in SCENES:
				var a: Dictionary = per.get("leave|" + scene, {})
				var b: Dictionary = per.get("fill|" + scene, {})
				if a.is_empty() or b.is_empty():
					continue
				if JSON.stringify(a) != JSON.stringify(b):
					differ += 1
				tally[_better(a, b)] += 1
	t.eq(routes, SEEDS.size(), "三条路线都在（固定种子 + 另外两个）")
	for scene in SCENES:
		t.check(covered.has(scene), "场面「%s」挑得出敌人" % scene)
	t.check(covered.has("counter_hits"), "反击场面真挨了反击（伤害事件带 counter）")
	t.check(differ > 0, "留空和塞满打出来不一样（%d 场不同）" % differ)
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(PackedStringArray(lines)) + "\n")
		file.close()
	for l in lines:
		print("[p04-trade] " + l)
	print("[p04-trade] 战斗里留空占优 %d 场、塞满占优 %d 场、打平 %d 场（塞满的收益在携出物那几列）" % [tally["leave"], tally["fill"], tally["even"]])


## 同一场面两边谁占优：先看输赢，再看剩血，再看用时（短的好）
static func _better(a: Dictionary, b: Dictionary) -> String:
	if bool(a["won"]) != bool(b["won"]):
		return "leave" if bool(a["won"]) else "fill"
	if int(a["hp_left"]) != int(b["hp_left"]):
		return "leave" if int(a["hp_left"]) > int(b["hp_left"]) else "fill"
	if float(a["sec"]) != float(b["sec"]):
		return "leave" if (float(a["sec"]) < float(b["sec"])) == bool(a["won"]) else "fill"
	return "even"


## 可复现：同一条路线、同一场面再打一遍，数字逐项相同
static func run_repeatable(t: TestCase) -> void:
	t.begin("P04-5 · A11 可复现：同一条路线同一场面打两遍，逐项相同")
	var c := NodeScreens._content()
	Formal.hold_later(c.items)     # 固定种子的路线：后来才进随机池的道具先拿掉
	var kit := NodeScreens._kit(c)
	var route := Loop.find_route(c, kit, int(SEEDS[0]), int(SEEDS[0]) + 1)
	if route.is_empty():
		t.check(false, "找不到路线")
		return
	var twice: Array = []
	for _i in 2:
		var got := Loop._start_with_shield(t, c, kit, route, false, 100.0)
		if got.is_empty():
			return
		var run: RunState = got["run"]
		Loop._leave_room(t, run, (got["shield"] as ItemInstance).uid)
		var rows := _enemy_rows(run, 99)
		twice.append(_fight(run, (rows[-1] as Dictionary)["content"], "long") if not rows.is_empty() else {})
		(got["flow"] as GameFlow).to_main_menu()
		Support.cleanup(PREFIX)
	t.check(not (twice[0] as Dictionary).is_empty(), "打成了")
	t.eq(JSON.stringify(twice[0]), JSON.stringify(twice[1]), "两遍逐项相同")
