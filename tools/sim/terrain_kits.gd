## TERRAIN-01：十二套构筑在一种战场地形上各赢几成 —— 平地 / 有地形不重摆 / 照着地形重摆一次；敌人从那张图的普通和精英里轮着来。
## 重摆 = 随机摆 10 种，各打 [constant TRY] 场挑最好的；另用一批敌人结算，挑和量不是同一批。
## 敌人的生命先按「这一套在平地上刚好打得赢」逐个调过，每一仗都势均力敌：胜负本来就定了的仗量不出地形的分量。
## godot --headless --path . --script res://tools/sim/terrain_kits.gd -- <章节> <地形> <每格几场> [强度档 3] [生命 330]
extends SceneTree

const Kits := preload("res://tools/sim/boss_kits.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const LAYOUTS := 10
const TRY := 8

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
	for kit: String in Kits.KITS:
		var ids: Array = Kits.KITS[kit]
		var plain := _lay(ids, null)
		var even := _even(plain, all)
		var tried := even.slice(0, TRY)
		var foes := even.slice(TRY)
		var boards: Array[GridInventory] = [plain]
		var rng := Trio._rng(kit)
		for i in LAYOUTS:
			var b := _lay(ids, rng)
			if b != null:
				boards.append(b)
		var got := [_rate(plain, foes, &""), _rate(plain, foes, id), _rate(_best(boards, tried, id), foes, id)]
		for i in 3:
			sum[i] += got[i] / Kits.KITS.size()
		print("%s %d | %d%% | %d%% | %d%%" % ([kit, foes.size()] + got.map(func(v: float) -> int: return roundi(v * 100))))
	print("AVG %s %s | %.1f | %.1f | %.1f" % ([a[0], id] + sum.map(func(v: float) -> float: return v * 100)))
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
