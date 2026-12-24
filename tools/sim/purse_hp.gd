## PURSE-01：科技「筋骨」每级多赢几场 —— 同一段木桩打同一串普通敌人，只把自己的生命乘上 1 / 1.1 / 1.2 / 1.3；
## 最后几个数是「扛重」替你省掉的：吃力（耐力回复 −10%）、超重（−25%）时的胜率，
## 再加「背得轻」给的耐力回复 +5% / +10% / +15% / +20%（TRAVEL-LIGHT-01）
##   godot --headless --path . --script res://tools/sim/purse_hp.gd -- <每个木桩几场> <第几行，0～3>
extends SceneTree

## [木桩从第几步起, 普通战斗的档, 环]
const ROWS := [[5, 1, "ruins"], [10, 2, "depths"], [20, 2, "core_ring"], [20, 3, "inner"]]
const MULTS := [1.0, 1.1, 1.2, 1.3]


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var row: Array = ROWS[int(args[1])]
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var node := MapNode.new()
	node.type = &"battle"
	node.layout = {"kind": row[2]}
	var specs: Array[CombatantSpec] = []
	var dummies := DummyBuilder.load_file(ArchetypeBuilder.DEFAULT_PATH)
	for key in dummies:
		if int((dummies[key].get("steps", [0, 0]) as Array)[0]) == int(row[0]):
			specs.append(DummyBuilder.compile(dummies[key], items))
	var own := specs.map(func(s: CombatantSpec) -> int: return s.max_hp)
	var out: Array[String] = []
	for m: float in MULTS:
		for i in specs.size():
			specs[i].max_hp = roundi(float(own[i]) * m)
		var cell := BalanceMatrix.cell(specs, pool, enemies, items, node, row[1], int(args[0]) * specs.size(), 1)
		out.append("%.1f%%" % (float(cell["rate"]) * 100.0))
	for cut: float in [0.1, 0.25, -0.05, -0.1, -0.15, -0.2]:
		var slow: Array[CombatantSpec] = []
		for key in dummies:
			if int((dummies[key].get("steps", [0, 0]) as Array)[0]) == int(row[0]):
				var input := CompileInput.of(CalibrationRecorder.baseline_of(dummies[key]))
				input.scoped.append_array(CalibrationRecorder.scoped_of(dummies[key]))
				var axes: Dictionary = dummies[key].get("axes", {})
				for axis: String in axes:
					input.shift_axis(StringName(axis), int(axes[axis]))
				var mod := StatModifier.new()
				mod.stat = BattleStats.REGEN_STAMINA
				mod.amount = -cut * input.baseline.value_of(mod.stat, BattleStats.default_value(mod.stat))
				input.baseline_mods.append(mod)
				var board := CalibrationRecorder.board_of(dummies[key], items)
				input.faith = FaithState.assembled_tag(board)
				slow.append(BattleCompiler.compile(board, input))
		var cell := BalanceMatrix.cell(slow, pool, enemies, items, node, row[1], int(args[0]) * slow.size(), 1)
		out.append("%.1f%%" % (float(cell["rate"]) * 100.0))
	print("[hp] %s 木桩 %d 种 %s" % [row, specs.size(), " ".join(out)])
	quit(0)
