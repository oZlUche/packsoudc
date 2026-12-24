## SWEEP-01 新装备强弱普查：十二套常见构筑各换进一件，量两样 ——
## 30 秒净赚（对手掉的生命和护甲 − 自己掉的生命），和对普通、精英、首领的胜率差。逐件逐套各打一行 TSV。
##
## 平时不直接跑它，跑 `python3 tools/sim/gear_sweep.py`（分几个进程一起跑，再汇总成表）。
##     godot --headless --path . --script res://tools/sim/gear_sweep.gd -- --shard=0/4 --items=a,b,c [--seeds=4] [--inside=swift_darts]
##
## 换进一件 = 武器顶掉最后一把武器，弹药顶掉一束箭（和空着那个位置时比），别的直接加；再替它找个好位置（每种挨法先试一小场，前三名再复试）。
## 胜率先定好每套对每种对手的生命倍数，让不换件时大约一半赢面 —— 不然一边倒的对局量不出差别。
## --inside：每套都多带这件一格的东西。给相邻格加成的（回字盾）把它放进受益的那格，别的随便找个空位 —— 空着量看不出那格值多少。
extends CliTool

const SIZE := Vector2i(8, 6)
const BOARD_ID := 1
const HP := 195.0
const LIMIT := 30.0
## 量净赚时两边生命都放大，三十秒内谁也不倒
const LONG := 6.0

const FOES := {"普通": ["raider", "flame_wolf"], "精英": ["shieldbearer", "gear_golem"], "首领": ["core_guardian", "molten_lizard"]}

## 打精英、首领时自己的生命放大几倍：这十二套只有三四件，真到那时候身上不止这些
const MINE := {"普通": 1.0, "精英": 2.5, "首领": 6.0}

## 十二套构筑，`道具@列,行`。两件武器之间留着空，要夹在中间、要贴着的都有地方摆
const BUILDS := {
	"快刀": "steel_twin_blades@0,0 knife@3,0 knife@6,0 leather_armor@5,4 bandage@7,0",
	"流血": "bloodletter@0,0 bonefang_dagger@3,0 bonefang_dagger@5,0 bloodlust_bracer@7,0 leather_armor@5,4",
	"下毒": "steel_stiletto@0,0 envenomed_gauntlet@1,0 poisoned_knife@2,0 studded_leather@6,4",
	"剑盾": "steel_broadsword@0,0 shortsword@2,0 steel_round_shield@6,0 chain_mail@5,4",
	"重锤": "siege_hammer@0,0 warhammer@3,0 studded_leather@6,4",
	"大斧": "bone_great_axe@0,0 battle_axe@3,0 leather_armor@5,4",
	"长枪": "halberd@0,0 short_spear@2,0 round_shield@6,4",
	"弓": "longbow@0,0 iron_arrows@1,1 studded_leather@6,4",
	"弩": "steel_crossbow@0,1 iron_arrows@0,0 hand_crossbow@3,1 arrows@3,0 round_shield@6,4",
	"法杖": "mage_staff@0,0 magic_staff@2,0 leather_armor@5,4",
	"铁桶": "shortsword@0,0 legion_tower_shield@6,0 plate_cuirass@0,3",
	"护符": "longsword@0,0 longsword@3,0 moonherb_seed@6,0 warding_charm@7,0 round_shield@6,4",
}

var items: ItemDatabase
var enemies: EnemyDatabase
var pool: EnemyPool
var foes := {}
var inside: ItemDef = null


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var part := String(opts.get("shard", "0/1")).split("/")
	var seeds := int(opts.get("seeds", 4))
	items = ItemDatabase.new()
	items.load_dir()
	enemies = EnemyDatabase.new()
	enemies.load_all()
	pool = ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	for tier in FOES:
		for id: String in FOES[tier]:
			for s in seeds:
				foes[[tier, id, s]] = _foe(id, 300 + s)
	var ids := String(opts.get("items", "")).split(",", false)
	if opts.has("inside"):
		inside = items.get_def(StringName(String(opts["inside"])))
	if int(part[0]) == 0:     # 占格、重量，汇总时折算用
		for id in ids:
			var d := items.get_def(StringName(id))
			if d != null:
				print("ITEM\t%s\t%d\t%d" % [id, d.cell_count(), ItemWeight.of(d)])
	var names: Array = BUILDS.keys()
	for b in names.size():
		if b % int(part[1]) != int(part[0]):
			continue
		_sweep(names[b], ids, seeds)
	finish(0)


func _sweep(build: String, ids: PackedStringArray, seeds: int) -> void:
	var board := _board(BUILDS[build])
	var base := _spec(_filled(board))
	var scales := {}
	for tier in FOES:
		for id: String in FOES[tier]:
			scales[id] = _even(base, tier, id, seeds)
	var net0 := _net(base, 3)
	var win0 := _wins(base, scales, seeds)
	var bare := {}
	for tag: StringName in [&"ammo", &"weapon"]:
		var g := _without(_board(BUILDS[build]), tag)
		if g != null:
			var spec := _spec(_filled(g))
			bare[tag] = {"board": g, "net": _net(spec, 3), "wins": _wins(spec, scales, seeds)}
	print("BASE\t%s\t%.2f\t%s" % [build, net0, JSON.stringify(scales)])
	for id in ids:
		var def := items.get_def(StringName(id))
		if def == null:
			print("MISS\t%s" % id)
			continue
		var from := {"board": board, "net": net0, "wins": win0}
		for tag: StringName in bare:
			if def.tags.has(tag):
				from = bare[tag]
		var best := _best(from["board"], def)
		if best == null:
			print("ROW\t%s\t%s\tnofit" % [id, build])
			continue
		var w := _wins(best, scales, seeds)
		var was: Dictionary = from["wins"]
		print("ROW\t%s\t%s\t%.2f\t%.1f\t%.1f\t%.1f" % [id, build, _net(best, 3) - float(from["net"]),
			w["普通"] - was["普通"], w["精英"] - was["精英"], w["首领"] - was["首领"]])


#region 摆
func _board(kit: String) -> GridInventory:
	var g := GridInventory.new(SIZE, BOARD_ID, false)
	for row in kit.split(" "):
		var id := row.get_slice("@", 0)
		var at := row.get_slice("@", 1).split(",")
		if not g.place(ItemInstance.create(items.get_def(StringName(id))), Vector2i(int(at[0]), int(at[1])), 0):
			push_error("摆不下 %s" % row)
	return g


## 箭和武器是换不是加：拿掉构筑里的一束箭 / 最后一把武器，空出位置和耐力。没有箭、只有一把武器 = null（直接加）
func _without(g: GridInventory, tag: StringName) -> GridInventory:
	var have: Array = g.items().filter(func(it: ItemInstance) -> bool: return it.def.tags.has(tag))
	if have.is_empty() or (tag == &"weapon" and have.size() < 2):
		return null
	g.remove((have.back() as ItemInstance).uid)
	return g


## 带上 --inside 那件：[param by] 有受益格就放进受益格，不然放第一个空位；放不下 = null。没给 --inside 就是原来的包
func _filled(g: GridInventory, by: ItemInstance = null) -> GridInventory:
	if inside == null:
		return g
	var out := GridInventory.from_dict(g.to_dict(), items)
	var spots: Array[Vector2i] = []
	if by != null and by.def.adjacency != null and not by.def.adjacency.grant_cells.is_empty():
		for c in by.def.adjacency.grant_cells:
			spots.append(by.origin + c)
	else:
		for y in SIZE.y:
			for x in SIZE.x:
				spots.append(Vector2i(x, y))
	for at in spots:
		if out.place(ItemInstance.create(inside), at, 0):
			return out
	return null


func _spec(g: GridInventory) -> CombatantSpec:
	var spec := BattleCompiler.compile_board(g)
	spec.max_hp += StatMath.from_float(HP - float(CombatantBaseline.default_baseline().base_stats["max_hp"]))
	return spec


## 每种挨法对六种对手各试 10 秒，留三个，加上谁也不挨的那个，再各用全部对手打满 30 秒，取最好的
func _best(g: GridInventory, def: ItemDef) -> CombatantSpec:
	var seen := {}
	var tried: Array = []
	var inst := ItemInstance.create(def)
	var plain := _plain(def)
	var shapes := {}
	for rot in 4:
		if plain:     # 转过来一个样的不重复试
			var cells := def.cells_rotated(rot)
			if shapes.has(cells):
				continue
			shapes[cells] = true
		for y in SIZE.y:
			for x in SIZE.x:
				var at := Vector2i(x, y)
				if not g.can_place_item(inst, at, rot):
					continue
				var key := _touch(g, def, at, rot, plain)
				if seen.has(key):
					continue
				seen[key] = true
				g.place(inst, at, rot)
				var full := _filled(g, inst)
				var spec := _spec(full) if full != null else null     # 没带 --inside 时 full 就是 g，要赶在拿走之前编
				g.remove(inst.uid)
				if spec == null:
					continue
				tried.append([_net(spec, 1, 10.0), spec, not key.contains(",")])
	if tried.is_empty():
		return null
	tried.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best: CombatantSpec = null
	var top := -INF
	for row: Array in tried.slice(0, 3) + tried.slice(3).filter(func(r: Array) -> bool: return r[2]).slice(0, 1):
		var n := _net(row[1], 1)
		if n > top:
			top = n
			best = row[1]
	return best


## 摆哪都一样的：自己不给邻格什么、不看位置。它挨着的那件要是会给邻格东西，位置还是有讲究
static func _plain(def: ItemDef) -> bool:
	if def.adjacency != null or not def.placement_bonuses.is_empty() or not def.weapon_auras.is_empty():
		return false
	return [&"weapon", &"shield", &"armor"].any(func(t: StringName) -> bool: return def.tags.has(t))


## 这个落点挨着谁、怎么挨着、贴不贴边：一样的只试一次
func _touch(g: GridInventory, def: ItemDef, at: Vector2i, rot: int, plain: bool) -> String:
	var cells := def.cells_rotated(rot)
	var out: Array[String] = [str(rot), "上" if at.y == 0 and not plain else ""]
	for i in cells.size():
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var c := at + cells[i] + Vector2i(dx, dy)
				var uid := g.cell_uid(c) if g.in_bounds(c) else 0
				if uid > 0 and not (plain and _plain(g.get_item(uid).def)):
					out.append("%d,%d,%d,%d" % [i, dx, dy, uid])
	return "|".join(out)
#endregion


#region 打
func _foe(id: String, s: int) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var def := enemies.enemy(StringName(id))
	var content: Dictionary = EnemyPlacer.build_content(def, pool, items, maxi(1, def.strength), rng)["content"]
	return EnemyKit.spec_of(content, enemies, pool, items)


func _fight(mine: CombatantSpec, foe: CombatantSpec, my_scale: float, foe_scale: float, s: int, limit: float) -> BattleContext:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000 + s
	var keep := [mine.max_hp, foe.max_hp]
	mine.max_hp = keep[0] + StatMath.from_float(HP * (my_scale - 1.0))     # 只放大本身的生命，道具加的照原样
	foe.max_hp = int(keep[1] * foe_scale)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(mine, 0), CombatantRuntime.from_spec(foe, 1), rng)
	mine.max_hp = keep[0]
	foe.max_hp = keep[1]
	ctx.overtime = OvertimeRules.or_default(null)
	won = BattleSim.run_context(ctx, limit).winner == 0
	return ctx


var won := false


## 30 秒净赚（点）：对手掉的生命和护甲 − 自己掉的生命，全部对手取平均
func _net(spec: CombatantSpec, seeds: int, limit: float = LIMIT) -> float:
	var sum := 0.0
	var n := 0
	for key: Array in foes:
		if key[2] >= seeds:
			continue
		var ctx := _fight(spec, foes[key], LONG, LONG, key[2], limit)
		sum += _lost(ctx.sides[1], &"hp") + _lost(ctx.sides[1], &"armor") - _lost(ctx.sides[0], &"hp")
		n += 1
	return sum / n + StatMath.to_float(spec.max_hp)     # 加生命上限的也算赚


func _lost(who: CombatantRuntime, key: StringName) -> float:
	return StatMath.to_float(who.resources.maximum(key) - maxi(0, who.resources.current(key)))


func _wins(spec: CombatantSpec, scales: Dictionary, seeds: int) -> Dictionary:
	var out := {}
	for tier in FOES:
		var n := 0
		for id: String in FOES[tier]:
			for s in seeds:
				_fight(spec, foes[[tier, id, s]], MINE[tier], scales[id], s, BattleSim.DEFAULT_TIME_LIMIT)
				n += int(won)
		out[tier] = 100.0 * n / (FOES[tier].size() * seeds)
	return out


## 对手生命放大几倍时，不换件的赢面大约一半
func _even(spec: CombatantSpec, tier: String, id: String, seeds: int) -> float:
	var lo := 0.05
	var hi := 60.0
	for _i in 9:
		var mid := sqrt(lo * hi)
		var n := 0
		for s in seeds:
			_fight(spec, foes[[tier, id, s]], MINE[tier], mid, s, BattleSim.DEFAULT_TIME_LIMIT)
			n += int(won)
		if n * 2 > seeds:
			lo = mid
		else:
			hi = mid
	return snappedf(sqrt(lo * hi), 0.01)
#endregion
