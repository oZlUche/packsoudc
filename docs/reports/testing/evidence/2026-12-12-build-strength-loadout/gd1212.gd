extends SceneTree
## 报告 408 §7 第 2 项 A：四组只测不改的对照（2026-12-12）。
## mode=levels：测试一，永日不落 / 蛮神成型构筑在 1 / 6 / 12 / 18 / 30 级的空包胜率（另跑普通装作参照）。
## mode=kits：测试二～四，同一存档（同一局、同一套牌、同一批敌人、同一组战斗种子）上只换背包：
##   二：同档（稀有）随手配装 N 套 vs 精心配装（从随手里挑最好的，再逐格换件、逐件挪位置爬山），打首领；
##       挑选用种子组 A，报告用另一组种子 B，避免「挑的时候碰巧运气好」。
##   三：精心配装固定道具，只挪一件到别的合法位置；另把全部道具随机重摆几次。
##   四：精心配装按 盾 → 护甲 → 第二把武器 → 第一把武器 逐件拆下，空出的格子塞同档宝藏（货物），
##       看打首领胜率、走一段剩余路线（4 普通 + 1 精英，按 standard 节点规则扣体力，安德鲁斯体力 3）能否活着、带回多少价值。
## 参数：mode= builds= levels= kits= foes= maps= casual= alt= moves= shuffles= routes=
const G := preload("res://tests/run/test_god_cards_388.gd")
var MODE := "levels"
var KITS := 4
var FOES := 15
var MAPS := 24
var CASUAL := 16
var ALT := 4
var MOVES := 5
var SHUFFLES := 6
var ROUTES := 6
var LEVELS: Array = []
var ONLY: Array = []
var gear := {}
var treasures := {}
var grant_items := []
var enemies: EnemyDatabase
var pool: EnemyPool
var limit := 30.0
var overtime: OvertimeRules = null
var loss_cost := {"battle": 1, "elite": 2}
const VITALITY := 3

const GENERAL := ["card_weapon_damage", "card_weapon_haste", "card_hp_pct", "card_crit_chance", "card_crit_damage", "card_hp_flat",
	"card_regen", "card_stamina_pct", "card_weapon_cost", "card_stamina_flat"]


func _builds() -> Dictionary:
	return {
		"sun_eternal": [&"sun", ["god_sun_blaze", "god_sun_eternal_day", "god_sun_eternal_day_up"],
			_rep("god_sun_longday", 5) + _rep("god_sun_noon", 8) + ["god_sun_dawnlight"]],
		"brute": [&"brute", ["god_brute_break", "god_brute_burn", "god_brute_blood", "god_brute_break_up", "god_brute_burn_up", "god_brute_blood_up"],
			_rep("god_brute_damage", 5) + _rep("god_brute_haste", 5) + _rep("god_brute_irate", 3) + ["god_brute_persist", "god_brute_linger", "god_brute_laurel"]
			+ _rep("god_brute_regen", 2) + _rep("god_brute_lifesteal", 2)],
		"skill": [&"skill", ["god_skill_press", "god_skill_gap", "god_skill_zanshin", "god_skill_press_up", "god_skill_gap_up", "god_skill_zanshin_up"],
			_rep("god_skill_see", 4) + _rep("god_skill_stream", 4) + _rep("god_skill_ready", 2) + _rep("god_skill_steady", 2)
			+ ["god_skill_breath", "god_skill_vigor", "god_skill_finish"] + _rep("god_skill_cloud", 2) + _rep("god_skill_poise", 2) + _rep("god_skill_parry", 2)],
		"nature": [&"nature", ["god_nature_decay", "god_nature_reap", "god_nature_cycle", "god_nature_decay_up", "god_nature_reap_up", "god_nature_cycle_up"],
			_rep("god_nature_poison", 6) + _rep("god_nature_rejuv", 6) + ["god_nature_survive"] + _rep("god_nature_food", 2) + _rep("god_nature_herb", 2)],
		"earth": [&"earth", ["god_earth_rock", "god_earth_sky", "god_earth_pillar", "god_earth_rock_up", "god_earth_sky_up", "god_earth_pillar_up"],
			_rep("god_earth_vital", 4) + _rep("god_earth_strive", 4) + _rep("god_earth_grounded", 3) + ["god_earth_thick", "god_earth_quake", "god_earth_ram",
			"god_earth_heavy", "god_earth_jade", "god_earth_ranges", "god_earth_pillar_sky"]],
		"sun_blaze": [&"sun", ["god_sun_blaze", "god_sun_sunbath", "god_sun_shift", "god_sun_blaze_up", "god_sun_sunbath_up", "god_sun_shift_up"],
			_rep("god_sun_noon", 6) + _rep("god_sun_faster", 3) + ["god_sun_dawnlight", "god_sun_dusklight"] + _rep("god_sun_fullmoon", 3)],
		"none": [&"", [], []],
	}


func _rep(id: String, n: int) -> Array:
	var a := []
	for i in n: a.append(id)
	return a


func _index(items: ItemDatabase) -> void:
	for id in items.all_ids():
		var d := items.get_def(id)
		if d.is_blessed() or d.is_keepsake(): continue
		for t in [&"weapon", &"armor", &"shield"]:
			if d.tags.has(t):
				gear.get_or_add("%s_%d" % [t, d.rarity], []).append(id)
		if d.rarity in [1, 2] and not d.tags.has(&"weapon") and d.adjacency != null and (not d.adjacency.grant_mods.is_empty() or not d.adjacency.grant_rules.is_empty()):
			grant_items.append(id)
		if d.tags.has(&"treasure") and d.combat == null and not d.is_bag:
			treasures.get_or_add(d.rarity, []).append(id)


## 普通格子：tier -1 = 空包（一把制式短剑）
func _bags(run: RunState) -> void:
	for bag in [&"war_pack", &"bag_leather", &"bag_leather"]:
		TestSupport.put(run.board, run.items.get_def(bag))


func _slot_ids(slot: String, tier: int) -> Array:
	var t := tier if slot == "weapon" else clampi(tier, 1, 3)
	return gear.get("%s_%d" % [slot, t], [])


## 随机合法落点（位置 + 朝向），放不下返回 null
func _put_random(board: GridInventory, def: ItemDef, rng: RandomNumberGenerator, avoid: Vector3i = Vector3i(-99, -99, -1)) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	var rots := def.shape.distinct_rotation_count() if def.shape != null else 1
	var spots := []
	for y in board.size.y:
		for x in board.size.x:
			for rot in rots:
				if Vector3i(x, y, rot) == avoid: continue
				if board.can_place_item(inst, Vector2i(x, y), rot):
					spots.append(Vector3i(x, y, rot))
	if spots.is_empty():
		return null
	var s: Vector3i = spots[rng.randi() % spots.size()]
	if not board.place(inst, Vector2i(s.x, s.y), s.z):
		return null
	return inst


func _clear_items(run: RunState) -> void:
	for raw in run.board.items():
		var it := raw as ItemInstance
		if not run.board.acts_as_bag(it.def):
			run.board.remove(it.uid)


## 背包 = [[id, x, y, rot, slot], ...]（不含包）。按清单摆回去，摆不下返回 false
func _apply(run: RunState, kit: Array) -> bool:
	_clear_items(run)
	for e in kit:
		var inst := ItemInstance.create(run.items.get_def(StringName(e[0])), 0)
		if not run.board.place(inst, Vector2i(int(e[1]), int(e[2])), int(e[3])):
			return false
	return true


func _snapshot(run: RunState, slots: Dictionary) -> Array:
	var out := []
	for raw in run.board.items():
		var it := raw as ItemInstance
		if run.board.acts_as_bag(it.def): continue
		out.append([String(it.def.id), it.origin.x, it.origin.y, it.rotation, String(slots.get(it.uid, "goods"))])
	return out


## 随手配装：两把武器、一件护甲、一面盾，同档随机挑、随机摆
func _casual(run: RunState, tier: int, rng: RandomNumberGenerator) -> Array:
	_clear_items(run)
	var slots := {}
	for p in [["weapon", 2], ["armor", 1], ["shield", 1]]:
		var ids: Array = _slot_ids(p[0], tier).duplicate()
		var got := 0
		var tries := 0
		while got < int(p[1]) and tries < 40 and not ids.is_empty():
			tries += 1
			var id: StringName = ids[rng.randi() % ids.size()]
			var inst := _put_random(run.board, run.items.get_def(id), rng)
			if inst != null:
				slots[inst.uid] = p[0]; got += 1; ids.erase(id)
	return _snapshot(run, slots)


## 打一组敌人：返回 [胜场, 场数, 赢时剩余生命和, 用时和]
func _eval(run: RunState, kit: Array, foes: Array, salt: String) -> Array:
	if not _apply(run, kit):
		return [0, 0, 0.0, 0.0]
	var me := run.compile_player()
	var w := 0
	var hp := 0.0
	var dur := 0.0
	for i in foes.size():
		var frng := RandomNumberGenerator.new(); frng.seed = hash("%s:%d" % [salt, i])
		var res := BattleSim.run(me, foes[i][0], frng, limit, overtime)
		var m := BattleMetrics.of(res, limit, [me, foes[i][0]])
		dur += float(m["duration"])
		if res.winner == 0:
			w += 1
			var h: Variant = (m["hp_end"] as Array)[0]
			hp += float(h) if h != null else 0.0
	return [w, foes.size(), hp, dur]


func _better(a: Array, b: Array) -> bool:
	return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and float(a[2]) > float(b[2]) + 0.001)


func _fmt(r: Array) -> String:
	return "%d|%d|%.3f|%.2f" % [int(r[0]), int(r[1]), float(r[2]) / maxf(1.0, float(r[0])), float(r[3]) / maxf(1.0, float(r[1]))]


func _kit_str(kit: Array) -> String:
	return ",".join(kit.map(func(e): return "%s@%d.%d.%d" % [e[0], e[1], e[2], e[3]]))


func _level_up(run: RunState, quals: Array, bases: Array, cap: int) -> void:
	var lv := LevelModule.of(run)
	var q := quals.duplicate()
	var b := bases.duplicate()
	var guard := 0
	while guard < 400:
		guard += 1
		if lv.pending() <= 0:
			if lv.level() >= cap: break
			lv.gain(5.0, LevelModule.SRC_EVENT, "test")
			continue
		var cards := lv.offer()
		if cards.is_empty(): break
		if lv.seed_offer() or EarthHeavenPerk.select_offer(lv):
			lv.pick(0); continue
		var want := ""
		if lv.offer_qual:
			for c in q:
				if lv.eligible(StringName(c)): want = c; break
			if want != "": q.erase(want)
		else:
			for c in b:
				if lv.eligible(StringName(c)): want = c; break
			if want != "": b.erase(want)
			else:
				for c in GENERAL:
					if lv.eligible(StringName(c)): want = c; break
		if want != "":
			lv.offer_ids[0] = want
		lv.pick(0)


func _deck(run: RunState) -> String:
	var lv := LevelModule.of(run)
	var gq := []
	var gb := {}
	for t in lv.taken:
		var row := lv.rules().card(StringName(String(t)))
		if String(row.get("god", "")) == "": gb["通用"] = int(gb.get("通用", 0)) + int(lv.taken[t])
		elif lv.rules().is_qual(StringName(String(t))): gq.append(String(t).trim_prefix("god_"))
		else: gb[String(t).trim_prefix("god_")] = int(lv.taken[t])
	return "等级 %d|质变 %s|基础 %s" % [lv.level(), ",".join(gq), str(gb)]


func _foes(diff: String, items: ItemDatabase, sets: SetDatabase) -> Dictionary:
	var ch := BalanceExperiment.chapter_for_pool("standard_ruins")
	var pop := BalanceExperiment.real_nodes({"chapter": ch, "maps": MAPS, "seed": 1128, "items": items, "enemies": enemies, "sets": sets,
		"difficulty": ContentPaths.load_asset("difficulties", diff)})
	var out := {"normal": [], "elite": [], "boss": []}
	for p in pop:
		var t := String(p["type"])
		var k := "boss" if t == "core" else ("elite" if t == "elite" else ("normal" if t == "battle" else ""))
		if k == "" or (k != "boss" and int(p["strength"]) < 2): continue
		if (out[k] as Array).size() >= FOES: continue
		var spec := EnemyKit.spec_of(p["content"], enemies, pool, items)
		if spec != null: (out[k] as Array).append([spec, String(p["enemy"])])
	return out


func _init() -> void:
	for s in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() < 2: continue
		match kv[0]:
			"mode": MODE = kv[1]
			"kits": KITS = int(kv[1])
			"foes": FOES = int(kv[1])
			"maps": MAPS = int(kv[1])
			"casual": CASUAL = int(kv[1])
			"alt": ALT = int(kv[1])
			"moves": MOVES = int(kv[1])
			"shuffles": SHUFFLES = int(kv[1])
			"routes": ROUTES = int(kv[1])
			"builds": ONLY = Array(kv[1].split(","))
			"levels": LEVELS = Array(kv[1].split(",")).map(func(x): return int(x))
	enemies = EnemyDatabase.new(); enemies.load_all()
	pool = ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var rules := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	if rules != null:
		limit = rules.battle_time_limit; overtime = rules.overtime
		for k in ["battle", "elite"]:
			if rules.loss_cost.has(k): loss_cost[k] = int(rules.loss_cost[k])
	var items := ItemDatabase.new(); items.load_dir()
	var sets := SetDatabase.new(); sets.load_dir()
	_index(items)
	if MODE == "census":
		_census(items)
		quit(0)
		return
	var t0 := Time.get_ticks_msec()
	var foes := {}
	for d in ["normal", "ascension_8"]:
		foes[d] = _foes(d, items, sets)
		print("P1212 敌人|%s|%s" % [d, ", ".join((foes[d] as Dictionary).keys().map(func(k): return "%s %d 个（%s）" % [k, foes[d][k].size(), ",".join(foes[d][k].map(func(e): return e[1]))]))])
	print("P1212 规则|时限 %.0f|败仗扣体力 %s|体力 %d" % [limit, str(loss_cost), VITALITY])
	if MODE == "levels":
		_mode_levels(foes)
	else:
		_mode_kits(foes)
	print("P1212 完 %.0f 秒" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)


func _census(items: ItemDatabase) -> void:
	for t in [&"weapon", &"armor", &"shield"]:
		for r in 6:
			var ids: Array = gear.get("%s_%d" % [t, r], [])
			var adj := 0
			for id in ids:
				var d := items.get_def(id)
				if d.adjacency != null and (not d.adjacency.grant_mods.is_empty() or not d.adjacency.grant_rules.is_empty()
						or not d.adjacency.receive_mods.is_empty() or not d.adjacency.receive_rules.is_empty() or not d.adjacency.load_cells.is_empty()):
					adj += 1
			if not ids.is_empty():
				print("P1212 CENSUS|%s|%d|%d 件|邻接 %d" % [t, r, ids.size(), adj])
	for r in treasures:
		var vals: Array = (treasures[r] as Array).map(func(id): return ItemValue.of(items.get_def(id)))
		print("P1212 TREASURE|%d|%d 件|价值 %s" % [r, (treasures[r] as Array).size(), str(vals)])


func _mode_levels(foes: Dictionary) -> void:
	var builds := _builds()
	var lvls := LEVELS if not LEVELS.is_empty() else [1, 6, 12, 18, 30]
	for name_ in ["sun_eternal", "brute"]:
		if not ONLY.is_empty() and not ONLY.has(name_): continue
		var bd: Array = builds[name_]
		for cap in lvls:
			for tier in [-1, 0]:
				for k in KITS:
					var seed_ := hash("%s:%d:%d" % [name_, tier, k]) & 0x7fffffff
					var run := G._start(seed_ % 100000 + 1, bd[0])
					if run == null: continue
					var kit := []
					if tier < 0:
						if TestSupport.put(run.board, run.items.get_def(&"shortsword")) != null: kit.append("shortsword")
					else:
						_bags(run)
						var rng := RandomNumberGenerator.new(); rng.seed = seed_
						kit = _casual(run, tier, rng).map(func(e): return e[0])
					_level_up(run, bd[1], bd[2], cap)
					var me := run.compile_player()
					print("P1212 LSET|%s|%d|%d|%d|%s|背包 %s" % [name_, cap, tier, k, _deck(run), ",".join(kit)])
					for d in foes:
						for kind in foes[d]:
							var arr: Array = foes[d][kind]
							for i in arr.size():
								var frng := RandomNumberGenerator.new(); frng.seed = hash("%d:%s:%d" % [k, kind, i])
								var res := BattleSim.run(me, arr[i][0], frng, limit, overtime)
								var m := BattleMetrics.of(res, limit, [me, arr[i][0]])
								var hp: Array = m["hp_end"]
								print("P1212 L|%s|%d|%d|%d|%s|%s|%d|%s|%.2f|%s" % [name_, cap, tier, k, d, kind, i, "W" if res.winner == 0 else "L",
									float(m["duration"]), str(hp[0]) if hp[0] != null else "-"])
					run.dispose()


func _mode_kits(foes: Dictionary) -> void:
	var builds := _builds()
	var lvls := LEVELS if not LEVELS.is_empty() else [1, 12, 30]
	var tier := 2
	var bosses: Array = (foes["normal"]["boss"] as Array) + (foes["ascension_8"]["boss"] as Array)
	for name_ in builds:
		if not ONLY.is_empty() and not ONLY.has(name_): continue
		var bd: Array = builds[name_]
		for cap in lvls:
			var t1 := Time.get_ticks_msec()
			var tag := "%s|%d" % [name_, cap]
			var seed_ := hash("kits:%s" % name_) & 0x7fffffff
			var run := G._start(seed_ % 100000 + 1, bd[0])
			if run == null: continue
			_bags(run)
			var rng := RandomNumberGenerator.new(); rng.seed = seed_
			_casual(run, tier, rng)     # 升级时「要有武器」这类条件按一套普通的稀有装判断
			_level_up(run, bd[1], bd[2], cap)
			print("P1212 KSET|%s|%s" % [tag, _deck(run)])
			# —— 测试二：随手配装 ——
			var best: Array = []
			var best_r: Array = []
			for c in CASUAL:
				var kit := _casual(run, tier, rng)
				var r := _eval(run, kit, bosses, "A")
				var rb := _eval(run, kit, bosses, "B")
				print("P1212 CASUAL|%s|%d|A %s|B %s|%s" % [tag, c, _fmt(r), _fmt(rb), _kit_str(kit)])
				if best.is_empty() or _better(r, best_r):
					best = kit; best_r = r
			# —— 精心：逐格换件，再逐件挪位置（种子组 A 上爬山）——
			for i0 in best.size():
				var cur: Array = best[i0]     # 换成功以后清单会重排，按「这一格现在是谁」追，不按下标
				var slot: String = cur[4]
				var pool_ids: Array = _slot_ids(slot, tier).duplicate()
				_shuffle(pool_ids, rng)
				var tried := 0
				for id in pool_ids:
					if tried >= ALT: break
					if best.any(func(e): return e[0] == String(id)): continue
					_apply(run, best)
					run.board.remove(_uid_of(run, cur))
					var inst := _put_random(run.board, run.items.get_def(StringName(id)), rng)
					if inst == null: continue
					tried += 1
					var slots := {}
					for e in best:
						if e != cur: slots[_uid_of(run, e)] = e[4]
					slots[inst.uid] = slot
					var cand := _snapshot(run, slots)
					var r := _eval(run, cand, bosses, "A")
					if _better(r, best_r):
						best = cand; best_r = r
						for e in best:
							if e[0] == String(id): cur = e
						print("P1212 SWAP|%s|%s → %s|%s|%s" % [tag, slot, id, _fmt(r), ",".join(best.map(func(e): return "%s:%s" % [e[0], e[4]]))])
			for i in best.size():
				for t in ALT:
					var cand := _moved(run, best, i, rng)
					if cand.is_empty(): continue
					var r := _eval(run, cand, bosses, "A")
					if _better(r, best_r):
						best = cand; best_r = r
						print("P1212 SHIFT|%s|%s|%s" % [tag, best[i][0], _fmt(r)])
			var careful_b := _eval(run, best, bosses, "B")
			print("P1212 CAREFUL|%s|A %s|B %s|%s" % [tag, _fmt(best_r), _fmt(careful_b), _kit_str(best)])
			if cap == 1:
				print("P1212 TIME|%s|%.0f 秒" % [tag, (Time.get_ticks_msec() - t1) / 1000.0])
				run.dispose()
				continue
			# —— 测试三：只挪一件 ——
			for i in best.size():
				for t in MOVES:
					var cand := _moved(run, best, i, rng)
					if cand.is_empty(): continue
					var r := _eval(run, cand, bosses, "B")
					print("P1212 MOVE|%s|%s|%d|%s|%s" % [tag, best[i][0], t, _fmt(r), _kit_str(cand)])
			for t in SHUFFLES:
				var cand := _reshuffle(run, best, rng)
				if cand.is_empty(): continue
				var r := _eval(run, cand, bosses, "B")
				print("P1212 SHUFFLE|%s|%d|%s|%s" % [tag, t, _fmt(r), _kit_str(cand)])
			# —— 测试三补充：精心配装再加一件带「增益格」的同档材料（磨刀石、兽爪、腺体……），
			#      摆在增益格盖住任一把武器的地方 vs 谁都不挨着的地方（只在 30 级）——
			if cap == 30:
				for id in grant_items:
					var d := run.items.get_def(StringName(id))
					var res_pair := []
					for near in [true, false]:
						_apply(run, best)
						var weapons := []
						var all_ := []
						for raw in run.board.items():
							var it := raw as ItemInstance
							if run.board.acts_as_bag(it.def): continue
							all_.append(it)
							if it.def.tags.has(&"weapon"): weapons.append(it)
						var inst: ItemInstance = null
						if near:
							for w in weapons:
								inst = TestSupport.put_granting(run.board, d, [w])
								if inst != null: break
						else:
							inst = TestSupport.put_apart(run.board, d, all_)
						if inst == null:
							res_pair.append("放不下")
							continue
						var slots := _slot_map(run, best)
						slots[inst.uid] = "grant"
						var cand := _snapshot(run, slots)
						res_pair.append(_fmt(_eval(run, cand, bosses, "B")))
					print("P1212 ADJ|%s|%s|挨着 %s|不挨 %s" % [tag, id, res_pair[0], res_pair[1]])
			# —— 测试四：逐件拆战具换货 ——
			var order := []
			for slot in ["shield", "armor", "weapon", "weapon"]:
				for e in best:
					if e[4] == slot and not order.has(e):
						order.append(e); break
			order = [order[0], order[1], order[3], order[2]] if order.size() == 4 else order     # 先拆后选的那把武器
			for cap_ratio in [1.2, 99.0]:
				var kept := best.duplicate()
				for stage in order.size() + 1:
					if stage > 0:
						kept.erase(order[stage - 1])
					var cargo := _fill_goods(run, kept, tier, rng, cap_ratio)
					var value := 0
					for raw in run.board.items():
						var it := raw as ItemInstance
						if run.board.acts_as_bag(it.def): continue
						if cargo.has(it.uid): value += ItemValue.of_in(it, run.board)
					var full := _snapshot(run, _slot_map(run, kept))
					var wt := "%d/%d 档 %d" % [run.carry_weight(), run.carry_capacity(), run.encumbrance_level()]
					var rb := _eval(run, full, bosses, "B")
					var routes := _routes(run, full, foes)
					print("P1212 STRIP|%s|%s|%d|%s|货 %d 件|价值 %d|负重 %s|首领 %s|路线 %s|%s" % [tag, "不超重" if cap_ratio < 50.0 else "塞满", stage,
						",".join(kept.map(func(e): return e[0])), cargo.size(), value, wt, _fmt(rb), routes, _kit_str(full)])
			print("P1212 TIME|%s|%.0f 秒" % [tag, (Time.get_ticks_msec() - t1) / 1000.0])
			run.dispose()


func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: Variant = a[i]; a[i] = a[j]; a[j] = t


func _uid_of(run: RunState, e: Array) -> int:
	for raw in run.board.items():
		var it := raw as ItemInstance
		if String(it.def.id) == e[0] and it.origin == Vector2i(int(e[1]), int(e[2])):
			return it.uid
	return -1


func _slot_map(run: RunState, kit: Array) -> Dictionary:
	var slots := {}
	for e in kit:
		var u := _uid_of(run, e)
		if u >= 0: slots[u] = e[4]
	return slots


## 只把第 i 件挪到别的合法位置（换位置或换朝向），其余不动
func _moved(run: RunState, kit: Array, i: int, rng: RandomNumberGenerator) -> Array:
	if not _apply(run, kit): return []
	var e: Array = kit[i]
	run.board.remove(_uid_of(run, e))
	var inst := _put_random(run.board, run.items.get_def(StringName(e[0])), rng, Vector3i(int(e[1]), int(e[2]), int(e[3])))
	if inst == null: return []
	var out := kit.duplicate()
	out[i] = [e[0], inst.origin.x, inst.origin.y, inst.rotation, e[4]]
	return out


## 同一组道具全部随机重摆
func _reshuffle(run: RunState, kit: Array, rng: RandomNumberGenerator) -> Array:
	for attempt in 10:
		_clear_items(run)
		var out := []
		for e in kit:
			var inst := _put_random(run.board, run.items.get_def(StringName(e[0])), rng)
			if inst == null: break
			out.append([e[0], inst.origin.x, inst.origin.y, inst.rotation, e[4]])
		if out.size() == kit.size(): return out
	return []


## 摆好留下的战具，空格塞同档宝藏，返回货物的 uid → true
## [param cap_ratio]：货物只塞到负重不超过上限 × 这个倍数（1.2 = 不进「吃力」）；99 = 塞满为止
func _fill_goods(run: RunState, kept: Array, tier: int, rng: RandomNumberGenerator, cap_ratio: float) -> Dictionary:
	_apply(run, kept)
	var ids: Array = (treasures.get(tier, []) as Array) + (treasures.get(tier + 1, []) as Array)     # 稀有宝藏只有 3 件，连史诗一起抽
	var out := {}
	var misses := 0
	while misses < 60 and not ids.is_empty():
		var def := run.items.get_def(StringName(ids[rng.randi() % ids.size()]))
		var inst := ItemInstance.create(def, 0)
		if run.board.try_add(inst, true):
			if run.carry_capacity() > 0 and float(run.carry_weight()) > float(run.carry_capacity()) * cap_ratio:
				run.board.remove(inst.uid)
				misses += 1
			else:
				out[inst.uid] = true
		else:
			misses += 1
	return out


## 剩余路线：每条 4 个普通 + 1 个精英，A0 / A8 各 ROUTES 条；按败仗扣体力，扣到 0 = 死
func _routes(run: RunState, kit: Array, foes: Dictionary) -> String:
	if not _apply(run, kit): return "-"
	var me := run.compile_player()
	var parts := []
	for d in foes:
		var normals: Array = foes[d]["normal"]
		var elites: Array = foes[d]["elite"]
		var alive := 0
		var wins := 0
		var fights := 0
		for r in ROUTES:
			var vit := VITALITY
			var seq := []
			for j in 4: seq.append(["battle", normals[(r * 4 + j) % normals.size()]])
			seq.append(["elite", elites[r % elites.size()]])
			for j in seq.size():
				var frng := RandomNumberGenerator.new(); frng.seed = hash("route:%s:%d:%d" % [d, r, j])
				var res := BattleSim.run(me, seq[j][1][0], frng, limit, overtime)
				fights += 1
				if res.winner == 0: wins += 1
				else: vit -= int(loss_cost[seq[j][0]])
			if vit > 0: alive += 1
		parts.append("%s 活 %d/%d 胜 %d/%d" % [d, alive, ROUTES, wins, fights])
	return "；".join(parts)
