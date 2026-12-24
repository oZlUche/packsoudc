## TERRAIN-01：十二套构筑在一种战场地形上各赢几成 —— 平地 / 有地形不重摆 / 照着地形重摆一次；敌人从那张图的普通和精英里轮着来。
## 重摆 = 随机摆 10 种，各打 [constant TRY] 场挑最好的；另用一批敌人结算，挑和量不是同一批。
## 结算时把调平的生命再上下各挪一点（[constant NEAR]），每一仗打四遍：只打调平那一档，平地正卡在「刚好打赢」的线上，出手慢 1% 都像低了 10 个百分点。
## 敌人的生命先按「这一套在平地上刚好打得赢」逐个调过，每一仗都势均力敌：胜负本来就定了的仗量不出地形的分量。
## godot --headless --path . --script res://tools/sim/terrain_kits.gd -- <章节> <地形> <每格几场> [强度档 3] [生命 330]
extends SceneTree

const Kits := preload("res://tools/sim/boss_kits.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
## 十二套里有一套在平地上调不平（剩不到 [constant ENOUGH] 个对手），就从这里依次换一套上来
const SPARE := {
	"换·战斧皮甲": ["battle_axe", "leather_armor", "knife"],
	"换·弯刀圆盾": ["scimitar", "round_shield", "leather_armor"],
	"换·阔剑锁甲": ["steel_broadsword", "chain_mail", "salve"],
	"换·短矛匕首": ["short_spear", "steel_stiletto", "studded_leather"],
	"换·两把匕首": ["steel_stiletto", "quenched_dagger", "studded_leather", "salve"],
}
const ENOUGH := 5
const LAYOUTS := 10
const TRY := 8
const NEAR: Array[float] = [0.9, 0.95, 1.05, 1.1]

var _c: TestSupport.Content
var _body := CombatantBaseline.new()


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var id := StringName(a[1])
	var fights := int(a[2])
	var tier := int(a[3]) if a.size() > 3 else 3
	_c = TestSupport.load_content(a[0], ["carry"])
	_body.base_stats = Kits.BODY.duplicate()
	if a.size() > 4:
		_body.base_stats["max_hp"] = float(a[4])
	var pool: Array[StringName] = []
	for e: EnemyPoolEntry in _c.pool.entries:
		if not pool.has(e.enemy) and (e.node_types.is_empty() or e.node_types.has(&"battle") or e.node_types.has(&"elite")):
			pool.append(e.enemy)
	var all: Array[Dictionary] = []
	for i in fights + TRY:
		all.append(Trio._build(_c, pool[i % pool.size()], tier, i)["content"])
	var sum := [0.0, 0.0, 0.0]
	var kits := Kits.KITS.merged(SPARE)
	var counted := 0
	for kit: String in kits:
		if counted == Kits.KITS.size():
			break
		var ids: Array = kits[kit]
		var plain := _lay(ids, null)
		var even := _even(plain, all)
		if even.size() < TRY + ENOUGH:
			print("%s 只调平 %d 个，换一套" % [kit, even.size()])
			continue
		counted += 1
		var tried := even.slice(0, TRY)
		var foes := even.slice(TRY)
		var boards: Array[GridInventory] = [plain]
		var rng := Trio._rng(kit)
		for i in LAYOUTS:
			var b := _lay(ids, rng)
			if b != null:
				boards.append(b)
		var best := _best(boards, tried, id)
		var got := [0.0, 0.0, 0.0]
		for near in NEAR:
			var some: Array[Dictionary] = []
			for one in foes:
				some.append(one.merged({EnemyKit.HP_MULT: float(one[EnemyKit.HP_MULT]) * near}, true))
			got[0] += _rate(plain, some, &"") / NEAR.size()
			got[1] += _rate(plain, some, id) / NEAR.size()
			got[2] += _rate(best, some, id) / NEAR.size()
		for i in 3:
			sum[i] += got[i]
		print("%s %d | %d%% | %d%% | %d%%" % ([kit, foes.size()] + got.map(func(v: float) -> int: return roundi(v * 100))))
	print("AVG %s %s %d 套 | %.1f | %.1f | %.1f" % ([a[0], id, counted] + sum.map(func(v: float) -> float: return v * 100 / maxi(1, counted))))
	quit()


func _lay(ids: Array, rng: RandomNumberGenerator) -> GridInventory:
	for attempt in (1 if rng == null else 30):
		var board := GridInventory.new(Kits.SIZE, 0, false)
		var ok := true
		for one: String in ids:
			var item := ItemInstance.create(_c.items.get_def(StringName(one)))
			var put := board.try_add(item, true) if rng == null else false
			for k in (60 if rng != null else 0):
				if board.place(item, Vector2i(rng.randi_range(0, Kits.SIZE.x - 1), rng.randi_range(0, Kits.SIZE.y - 1)), rng.randi_range(0, 3)):
					put = true
					break
			ok = ok and put
		if ok:
			return board
	return null


## 每个敌人的生命倍率调到这一套差一点就打不赢；三成到三倍之间调不平的那几个不要
func _even(board: GridInventory, foes: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in foes.size():
		var one := foes[i].duplicate()
		one[EnemyKit.HP_MULT] = 0.3
		if _rate(board, [one] as Array[Dictionary], &"") < 0.5:
			continue     # 生命削到三成还打不过
		one[EnemyKit.HP_MULT] = 3.0
		if _rate(board, [one] as Array[Dictionary], &"") > 0.5:
			continue     # 三倍生命还是白给
		var low := log(0.3)
		var high := log(3.0)
		for k in 5:
			var mid := (low + high) * 0.5
			one[EnemyKit.HP_MULT] = exp(mid)
			if _rate(board, [one] as Array[Dictionary], &"") > 0.5:
				low = mid
			else:
				high = mid
		one[EnemyKit.HP_MULT] = exp(low)
		out.append(one)
	return out


func _best(boards: Array[GridInventory], foes: Array[Dictionary], id: StringName) -> GridInventory:
	var best := boards[0]
	var top := -INF
	for b in boards:
		var v := _rate(b, foes, id, true)
		if v > top:
			top = v
			best = b
	return best


## 胜率；[param worth] 真 = 「打掉他几成 − 自己掉几成」
func _rate(board: GridInventory, foes: Array[Dictionary], id: StringName, worth := false) -> float:
	var sum := 0.0
	var input := CompileInput.of(_body)
	var ground := Terrain.make(id, 7) if id != &"" else {}     # 石头落在哪三格固定，重摆才有得躲
	input.terrain = ground
	var me := BattleCompiler.compile(board, input)
	for i in foes.size():
		var content := foes[i].duplicate()
		if not ground.is_empty():
			content[Terrain.KEY] = ground
		var foe := EnemyKit.spec_of(content, _c.enemies, _c.pool, _c.items)
		var r := BattleSim.run(me, foe, Trio._rng(["fight", i]))
		if worth:
			sum += r.final.sides[0].resources.hp[0] / me.max_hp_int() - r.final.sides[1].resources.hp[0] / float(foe.max_hp_int())
		else:
			sum += int(r.winner == 0)
	return sum / foes.size()
