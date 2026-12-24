## AILMENT-01 流血、中毒和元素几条路普查：十二套走完一张图水平的装备，七张图的普通、精英、首领各打一遍。
##   godot --headless --path . --script res://tools/sim/ailments.gd -- fight <每格场数> <第几份>/<共几份> [只量哪条路]
##   godot --headless --path . --script res://tools/sim/ailments.gd -- find <趟数>
## fight 每格一行：FIGHT 套 图 档 胜率。自己的生命先缩放到两套对照平均赢一半，各套再打同一批对手，差的就是装备本身；
## 对手的生命不动 —— 放大对手会把每一场拉长，越叠越高的状态白占便宜。
## find 每条路一行：凑齐一套要几件、平均搜几趟
extends SceneTree

const MAPS: Array[String] = ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "tangled_wood", "frozen_ford", "stranded_hulk"]
const TIERS := {"普通": [&"battle", 2], "精英": [&"elite", 3], "首领": [&"core", 3]}
const SIZE := Vector2i(6, 5)
const BODY := {"max_hp": 330.0, "max_stamina": 140.0, "regen_stamina": 11.0}
const TRIES := 40
## 每条路两套：只靠它、拿它当搭头；最后两套不靠状态
const KITS := {
	"流血·只靠": ["bloodletter", "bonefang_dagger", "bonefang_dagger", "bloodlust_bracer", "thorn_seed", "leather_armor"],
	"流血·搭头": ["steel_broadsword", "hand_axe", "round_shield", "leather_armor"],
	"中毒·只靠": ["steel_stiletto", "poisoned_knife", "quenched_dagger", "envenomed_gauntlet", "blight_censer", "leather_armor"],
	"中毒·搭头": ["steel_broadsword", "shortsword", "envenomed_gauntlet", "round_shield", "leather_armor"],
	"灼伤·只靠": ["mage_staff", "fire_crystal", "fire_crystal", "fire_crystal", "fire_jar", "leather_armor"],
	"灼伤·搭头": ["steel_broadsword", "shortsword", "fire_jar", "round_shield", "leather_armor"],
	"寒冷·只靠": ["mage_staff", "ice_crystal", "ice_crystal", "ice_crystal", "leather_armor"],
	"寒冷·搭头": ["steel_broadsword", "magic_staff", "ice_crystal_low", "round_shield", "leather_armor"],
	"雷电·只靠": ["mage_staff", "lightning_crystal", "lightning_crystal", "lightning_crystal", "leather_armor"],
	"雷电·搭头": ["steel_broadsword", "magic_staff", "lightning_crystal_low", "round_shield", "leather_armor"],
	"对照·剑盾": ["steel_broadsword", "shortsword", "steel_round_shield", "leather_armor"],
	"旁证·快刀": ["steel_stiletto", "quenched_dagger", "quenched_dagger", "leather_armor"],     # 流血、中毒两套都是快刀底子：看强的是状态还是刀
	"对照·巨剑": ["steel_greatsword", "quenched_dagger", "round_shield", "leather_armor"],
}

var c: TestSupport.Content
var only := ""     # 只量名字里带这几个字的（对照总会量）


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	c = TestSupport.load_content("free_mode", ["carry"])
	if args[0] == "find":
		_find(int(args[1]))
	elif args[0] == "look":
		_look()
	else:
		var part := args[2].split("/")
		only = args[3] if args.size() > 3 else ""
		_fights(int(args[1]), int(part[0]), int(part[1]))
	quit()


#region 打
func _fights(n: int, part: int, parts: int) -> void:
	var plain := _plain_foes()
	var specs := {}
	for kit: String in KITS:     # 摆法只挑一次，七张图都用它
		if only == "" or kit.contains(only) or kit.begins_with("对照"):
			specs[kit] = _best(KITS[kit], plain)
	for m in MAPS.size():
		if m % parts != part:
			continue
		var chapter: ChapterDef = load("res://data/chapters/%s.tres" % MAPS[m])
		for tier: String in TIERS:
			var foes := _foes(ContentPaths.load_asset("enemy_pools", String(chapter.enemy_pool)) as EnemyPool, TIERS[tier][0], TIERS[tier][1], n)
			var even := _even([specs["对照·剑盾"], specs["对照·巨剑"]], foes)
			for kit: String in specs:
				print("FIGHT\t%s\t%s\t%s\t%.0f\t%.2f" % [kit, MAPS[m], tier, 100.0 * _rate(specs[kit], foes, even), even])


## 挑摆法用的几名：什么都不免疫。混进一名元素之躯，对应的那套就会挑成不装晶石的摆法
func _plain_foes() -> Array[CombatantSpec]:
	var all := _foes(ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool, &"battle", 2, 20)
	return all.filter(func(f: CombatantSpec) -> bool: return f.element_body == &"" and f.immune_buffs.is_empty()).slice(0, 5)


## 按敌池的份量抽 [param n] 个对手；各名按份量排开取，不靠运气
func _foes(pool: EnemyPool, type: StringName, tier: int, n: int) -> Array[CombatantSpec]:
	var able := pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return e.node_types.is_empty() or e.node_types.has(type))
	if type == &"core":
		able = able.filter(func(e: EnemyPoolEntry) -> bool: return e.node_types == [&"core"])
	var total := 0.0
	for e: EnemyPoolEntry in able:
		total += e.weight
	var out: Array[CombatantSpec] = []
	for i in n:
		var at := (i + 0.5) / n * total
		for e: EnemyPoolEntry in able:
			at -= e.weight
			if at <= 0.0:
				var rng := RandomNumberGenerator.new()
				rng.seed = hash([String(e.enemy), tier, i])
				out.append(EnemyKit.spec_of(EnemyPlacer.build_content(c.enemies.enemy(e.enemy), pool, c.items, tier, rng, c.carry)["content"], c.enemies, pool, c.items))
				break
	return out


## [胜率]；[param worth] 真 = 打掉他几成 − 自己掉几成，挑摆法用
func _rate(me: CombatantSpec, foes: Array[CombatantSpec], scale: float, worth := false) -> float:
	var sum := 0.0
	var keep := me.max_hp
	me.max_hp = keep + StatMath.from_float(float(BODY["max_hp"]) * (scale - 1.0))     # 只缩放本身的生命，道具加的照原样
	for i in foes.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(["fight", i])
		var r := BattleSim.run(me, foes[i], rng)
		if worth:
			sum += r.final.sides[0].resources.hp[0] / me.max_hp_int() - r.final.sides[1].resources.hp[0] / float(foes[i].max_hp_int())
		else:
			sum += int(r.winner == 0)
	me.max_hp = keep
	return sum / foes.size()


func _even(two: Array, foes: Array[CombatantSpec]) -> float:
	foes = foes.filter(func(f: CombatantSpec) -> bool: return foes.find(f) % 2 == 0)     # 缩放几倍用一半对手就看得准
	var lo := 0.05
	var hi := 6.0
	for i in 6:
		var mid := sqrt(lo * hi)
		if _rate(two[0], foes, mid) + _rate(two[1], foes, mid) > 1.0:
			hi = mid
		else:
			lo = mid
	return sqrt(lo * hi)


## 每套打一场，看它上了几层什么、每件出手几次 —— 先确认那件搭头真的在动，再看胜率
func _look() -> void:
	var foes := _plain_foes()
	for kit: String in KITS:
		var me := _best(KITS[kit], foes)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var r := BattleSim.run(me, foes[1], rng)
		var put := {}
		var fired := {}
		for ev: BattleEvent in r.log:
			if ev.name == BattleEvent.STATUS_STACKED and ev.side == 1:
				put[ev.payload["buff"]] = int(put.get(ev.payload["buff"], 0)) + int(ev.payload["delta"])
			elif ev.name == BattleEvent.ITEM_FIRED and ev.side == 0:
				var it := me.item_of(int(ev.payload["uid"]))
				var id := String(it.def_id) if it != null else "?"
				fired[id] = int(fired.get(id, 0)) + 1
		print("LOOK\t%s\t%.0f 秒\t%s\t%s" % [kit, StatMath.to_float(r.duration), put, fired])


## 随机摆几十种，挑打得最好的
func _best(ids: Array, foes: Array[CombatantSpec]) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var best: CombatantSpec = null
	var top := -INF
	for i in TRIES:
		var spec := _lay(ids, rng)
		if spec != null and spec.loads.is_empty() and ids.any(func(id: String) -> bool: return id.contains("crystal")):
			continue     # 晶石没装进法杖，就不是这条路了
		var got := _rate(spec, foes, 0.6, true) if spec != null else -INF
		if got > top:
			top = got
			best = spec
	return best


func _lay(ids: Array, rng: RandomNumberGenerator) -> CombatantSpec:
	for attempt in 30:
		var board := GridInventory.new(SIZE, 0, false)
		if ids.all(func(id: String) -> bool: return _put(board, ItemInstance.create(c.items.get_def(StringName(id))), rng)):
			var body := CombatantBaseline.new()
			body.base_stats = BODY
			return BattleCompiler.compile(board, CompileInput.of(body))
	return null


## 饰物、晶石、箭先找挨着武器的格子：它们大多要挨着才起作用，全凭运气摆很难碰上
func _put(board: GridInventory, item: ItemInstance, rng: RandomNumberGenerator) -> bool:
	var picky := not [&"weapon", &"armor", &"shield"].any(func(t: StringName) -> bool: return item.def.tags.has(t))
	for k in 120:
		var at := Vector2i(rng.randi_range(0, SIZE.x - 1), rng.randi_range(0, SIZE.y - 1))
		var rot := rng.randi_range(0, 3)
		if not board.can_place_item(item, at, rot) or (picky and k < 90 and not _by_weapon(board, item, at, rot)):
			continue
		return board.place(item, at, rot)
	return false


func _by_weapon(board: GridInventory, item: ItemInstance, at: Vector2i, rot: int) -> bool:
	for cell: Vector2i in item.def.cells_rotated(rot):
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var spot := at + cell + step
			var uid := board.cell_uid(spot) if board.in_bounds(spot) else 0
			if uid > 0 and board.get_item(uid).def.tags.has(&"weapon"):
				return true
	return false
#endregion


#region 凑
## 一趟大约打两名精英，两趟赢一次首领
const ELITES := 2
const CORE_SHARE := 0.5
## 一趟大约搜这么多次，从图边走到图里；每五次里一次是资源点
const SEARCHES := 10
## 每条路要的几样：[起头的武器], 还要几件, [能补上的], 专门去哪张图凑
const ROADS := {
	"流血": [["bloodletter", "bonefang_dagger", "scimitar", "steel_axe", "battle_axe", "barbarian_scimitar", "cleaver", "halberd", "horn_bow"], 2, ["bleed", "serrated_arrows", "spiked_board", "thorn_seed"], ""],
	"中毒": [["poisoned_knife", "serpent_fang_bow", "viper_twin_stingers", "steel_stiletto", "longbow"], 2, ["poison", "envenomed_gauntlet", "blight_censer", "poison_arrows", "spore_sachet"], "tangled_wood"],
	"灼伤": [["mage_staff", "magic_staff"], 2, ["fire_crystal_low", "fire_crystal", "fire_crystal_high", "fire_jar", "fire_arrows"], "clockwork_hourglass"],
	"寒冷": [["mage_staff", "magic_staff"], 2, ["ice_crystal_low", "ice_crystal", "ice_crystal_high"], "frozen_ford"],
	"雷电": [["mage_staff", "magic_staff"], 2, ["lightning_crystal_low", "lightning_crystal", "lightning_crystal_high"], "thunder_ridge"],
}


func _find(times: int) -> void:
	var rules: SearchRules = (ContentPaths.load_asset("node_rules", "standard") as NodeRules).search
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var all := SearchSession.candidates(rules, c.items)
	var plain: Array = []     # 每一次搜的份量表只算一遍；资源点那几次只出一类材料
	for k in SEARCHES:
		plain.append([all, SearchSession.item_weights(all, rules, c.items, float(k) / SEARCHES, 0, {})])
	var kinds: Array = []
	for one: StringName in [&"nature", &"craft", &"magic"]:
		var some := all.filter(func(id: StringName) -> bool: return SearchSession.in_kind(c.items.get_def(id), [one]))
		if not some.is_empty():
			kinds.append([some, SearchSession.item_weights(some, rules, c.items, 0.5, 0, {})])
	for road: String in ROADS:
		var need: Array = ROADS[road]
		var drops: Dictionary = (load("res://data/chapters/%s.tres" % need[3]) as ChapterDef).map_drops if need[3] != "" else {}
		print("FIND\t%s\t%d 件\t随便去 %.1f 趟\t%s %.1f 趟" % [road, int(need[1]) + 1, _trips(need, plain, kinds, rules, {}, rng, times), need[3], _trips(need, plain, kinds, rules, drops, rng, times)])


func _trips(need: Array, plain: Array, kinds: Array, rules: SearchRules, drops: Dictionary, rng: RandomNumberGenerator, times: int) -> float:
	var sum := 0
	for t in times:
		var head := false
		var rest := 0
		var trips := 0
		while trips < 80 and not (head and rest >= int(need[1])):
			trips += 1
			var got: Array[StringName] = []
			for k in SEARCHES:
				var from: Array = plain[k] if k % 5 != 4 else kinds[rng.randi_range(0, kinds.size() - 1)]
				for n in rng.randi_range(rules.items_per_search.x, rules.items_per_search.y):
					got.append(SearchSession._pick(from[0], from[1], rng))
			for id: String in drops:
				for n in ELITES:
					if rng.randf() < float(drops[id].get("elite", 0.0)):
						got.append(StringName(id))
				if rng.randf() < CORE_SHARE * float(drops[id].get("core", 0.0)):
					got.append(StringName(id))
			for id in got:
				if not head and (need[0] as Array).has(String(id)):
					head = true
				elif _helps(id, need[2]):
					rest += 1
		sum += trips
	return float(sum) / times


## 名单里的，或者带这条路标签的武器、饰物（材料不算）
func _helps(id: StringName, list: Array) -> bool:
	var d := c.items.get_def(id)
	return list.has(String(id)) or (list.any(func(w: String) -> bool: return d.tags.has(StringName(w))) and not d.tags.has(&"material"))
#endregion
