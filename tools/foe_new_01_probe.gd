## FOE-NEW-01：六名新敌人和同图现成的普通敌人，三套行装各打 [constant FIGHTS] 场：胜率、打完平均剩几成血（输了算负的，记对面剩的）。
##   godot --headless --path . -s res://tools/foe_new_01_probe.gd -- 1 tangled_wood     # 只量一档、一张图；不写就全量
extends SceneTree

const Base := preload("res://tests/enemies/test_frozen_ford_enemies.gd")
const FIGHTS := 100
const MAPS := {"frozen_ford": [&"snow_sweeper", &"bell_seal"], "tangled_wood": [&"seed_spitter", &"shed_skin"], "stranded_hulk": [&"barnacle_pack", &"net_mender"]}
const HP := [180.0, 250.0, 400.0]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for tier: int in ([int(args[0])] if not args.is_empty() else [0, 1, 2]):
		for map: String in ([args[1]] if args.size() > 1 else MAPS.keys()):
			var c := TestSupport.load_content(map, ["characters", "events", "loadouts", "difficulties", "carry"])
			for e in c.pool.entries:
				if e.node_types.has(&"battle"):
					_measure(c, e.enemy, tier, "新" if MAPS[map].has(e.enemy) else "  ")
	quit()


func _measure(c: TestSupport.Content, id: StringName, tier: int, mark: String) -> void:
	var row := "档%d %s%s" % [tier, mark, Names.of(c.enemies.enemy(id))]
	for kit: String in Base.KITS:
		var board := board_of(c, Base.KITS[kit])
		var me := BattleCompiler.compile(board, CompileInput.of(CombatantBaseline.with_hp(HP[tier])))
		var won := 0
		var gap := 0.0
		var long := 0.0
		for i in FIGHTS:
			var foe := Base._foe(c, id, tier, i)
			if foe.trick == &"seed_spit":
				foe.trick_uids = SeedSpit.weapons_of(board, me)
			if foe.trick == &"net_throw":
				var nets := NetThrow.plan(board, me)
				for n in nets.size():
					for uid: int in nets[n]:
						foe.trick_uids.append(uid)
						foe.trick_rows.append(n)
			var r := Base._run(me, foe, i)
			won += int(r.winner == 0)
			gap += Base._left(r, 0) - Base._left(r, 1)
			long += StatMath.to_float(r.log[-1].time)
		row += " | %s %d%% %+d %.0f秒" % [kit, won, roundi(gap), long / FIGHTS]
	print(row)


static func board_of(c: TestSupport.Content, kit: Array) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	for id: StringName in kit:
		board.try_add(ItemInstance.create(c.items.get_def(id)))
	return board
