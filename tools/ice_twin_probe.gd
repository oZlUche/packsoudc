## FORD-BOSS-03：十二套构筑打渡口三位首领的胜率；冰下的人另量「看着敌情挪一次」（最强的一件换到最左）之后的胜率
## godot --headless --path . -s res://tools/ice_twin_probe.gd -- [场数=24] [玩家生命，不写按构筑自己的]
extends SceneTree
const LOADS := ["burst/3/0", "burst/3/2", "rapid/3/0", "rapid/3/2", "bleed/3/0", "bleed/3/2", "shield/3/0", "shield/3/2", "armor/3/0", "armor/3/2", "blade/3/0", "blade/3/2"]
const FOES: Array[StringName] = [&"white_elk", &"frost_crown", &"ice_reflection"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 24
	var hp := float(args[1]) if args.size() > 1 else 0.0
	var c := TestSupport.load_content("frozen_ford", ["characters", "events", "loadouts", "difficulties", "carry"])
	var pool := ContentPaths.load_asset("enemy_pools", "frozen_ford") as EnemyPool
	var all := DummyBuilder.load_file(ArchetypeBuilder.DEFAULT_PATH)
	var sums := {}
	for key: String in LOADS:
		var line := "%-12s" % key
		var board := CalibrationRecorder.board_of(all[key], c.items)
		for foe in FOES:
			line += _rate(c, pool, all[key], board, foe, n, hp, sums, String(foe))
		var best := moved(c, pool, all[key], hp, n)
		line += "  挪一件 %d%%" % best
		sums["moved"] = int(sums.get("moved", 0)) + best
		if best < 40:
			line += "  换一件 " + swapped(c, pool, all[key], hp, n)
		print(line)
	for k: String in sums:
		print("平均 %s %.0f%%" % [k, float(sums[k]) / LOADS.size()])
	quit()


static func fight(c: Variant, pool: EnemyPool, snap: Dictionary, board: GridInventory, foe: StringName, i: int, hp: float) -> BattleResult:
	var base := CalibrationRecorder.baseline_of(snap)
	if hp > 0.0:
		base.base_stats[&"max_hp"] = hp
	var inp := CompileInput.of(base)
	inp.faith = FaithState.assembled_tag(board)
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + i
	var content: Dictionary = EnemyPlacer.build_for(c.enemies.enemy(foe), &"core", pool, c.items, 3, rng)["content"]
	var it := EnemyKit.spec_of(IceTwin.learn(content, board), c.enemies, pool, c.items)
	return BattleSim.run(BattleCompiler.compile(board, inp), it, rng)


func _rate(c: Variant, pool: EnemyPool, snap: Dictionary, board: GridInventory, foe: StringName, n: int, hp: float, sums: Dictionary, name: String) -> String:
	var won := 0
	var sec := 0.0
	for i in n:
		var r := fight(c, pool, snap, board, foe, i, hp)
		won += 1 if r.winner == 0 else 0
		sec += StatMath.to_float(r.duration)
	sums[name] = int(sums.get(name, 0)) + roundi(won * 100.0 / n)
	return "  %s %3d%% %4.1fs" % [name.left(6), roundi(won * 100.0 / n), sec / n]


## 看着敌情摆一次：取下两件，换个地方、换个朝向再放回去；随机试 [constant TRIES] 种，取最好的（不动也算一种）
const TRIES := 60


static func moved(c: Variant, pool: EnemyPool, snap: Dictionary, hp: float, n: int) -> int:
	var home := CalibrationRecorder.board_of(snap, c.items)
	var uids: Array[int] = []
	for raw in home.items():
		if not home.acts_as_bag((raw as ItemInstance).def):
			uids.append((raw as ItemInstance).uid)
	var pick := RandomNumberGenerator.new()
	pick.seed = 77
	var boards: Array[GridInventory] = [home]
	for t in TRIES * 6:
		if boards.size() > TRIES:
			break
		var b := home.layout_copy()
		var a := b.get_item(uids[pick.randi_range(0, uids.size() - 1)])
		var other := b.get_item(uids[pick.randi_range(0, uids.size() - 1)])
		b.remove(a.uid)
		if other != a:
			b.remove(other.uid)
		if not b.place(a, Vector2i(pick.randi_range(0, b.size.x - 1), pick.randi_range(0, b.size.y - 1)), pick.randi_range(0, 3)):
			continue
		if other != a and not b.try_add(other):
			continue
		boards.append(b)
	var top := 0
	for b in boards:
		var won := 0
		for i in mini(n, 4):
			won += 1 if fight(c, pool, snap, b, &"ice_reflection", i, hp).winner == 0 else 0
		if won * 100.0 / mini(n, 4) > top:
			var all := 0
			for i in n:
				all += 1 if fight(c, pool, snap, b, &"ice_reflection", i, hp).winner == 0 else 0
			top = maxi(top, roundi(all * 100.0 / n))
		if top == 100:
			break
	return top


## 挪了也赢不了的那几套：拿一件换成药或护具，挑最好的写出来
static func swapped(c: Variant, pool: EnemyPool, snap: Dictionary, hp: float, n: int) -> String:
	var top := 0
	var how := "都不行"
	var home := CalibrationRecorder.board_of(snap, c.items)
	for raw in home.items():
		var old := raw as ItemInstance
		if home.acts_as_bag(old.def):
			continue
		for id: StringName in [&"salve", &"round_shield", &"leather_armor", &"chain_mail"]:
			var b := home.layout_copy()
			b.remove(old.uid)
			if not b.try_add(ItemInstance.create(c.items.get_def(id))):
				continue
			var won := 0
			for i in n:
				won += 1 if fight(c, pool, snap, b, &"ice_reflection", i, hp).winner == 0 else 0
			if roundi(won * 100.0 / n) > top:
				top = roundi(won * 100.0 / n)
				how = "%s→%s" % [old.def.display_name, c.items.get_def(id).display_name]
	return "%d%%（%s）" % [top, how]
