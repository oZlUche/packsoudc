## TRAVEL-LIGHT-01 背得轻：耐力回复多几成，十二套常见构筑每场多赢几成。对手的生命先调到大约一半赢面（同 [code]gear_sweep.gd[/code]）
##     godot --headless --path . --script res://tools/sim/light_load.gd -- [--shard=0/4] [--seeds=5] [--pct=5,10,15,20]
## 每套一行：构筑、不加时的赢面、每一档的赢面（六种对手 × 种子数场）
extends "res://tools/sim/gear_sweep.gd"

var _more := 0.0


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var part := String(opts.get("shard", "0/1")).split("/")
	var seeds := int(opts.get("seeds", 5))
	items = ItemDatabase.new()
	items.load_dir()
	enemies = EnemyDatabase.new()
	enemies.load_all()
	pool = ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	for tier: String in FOES:
		for id: String in FOES[tier]:
			for s in seeds:
				foes[[tier, id, s]] = _foe(id, 300 + s)
	for b in BUILDS.size():
		if b % int(part[1]) != int(part[0]):
			continue
		var build: String = BUILDS.keys()[b]
		_more = 0.0
		var base := _spec(_board(BUILDS[build]))
		var scales := {}
		for tier: String in FOES:
			for id: String in FOES[tier]:
				scales[id] = _even(base, tier, id, seeds)
		var row: Array[String] = ["%.1f" % _mean(_wins(base, scales, seeds))]
		for pct in String(opts.get("pct", "5,10,15,20")).split(","):
			_more = float(pct) / 100.0
			row.append("%.1f" % _mean(_wins(_spec(_board(BUILDS[build])), scales, seeds)))
		print("LIGHT\t%s\t%s" % [build, "\t".join(row)])
	finish(0)


func _mean(by_tier: Dictionary) -> float:
	var sum := 0.0
	for tier: String in by_tier:
		sum += float(by_tier[tier])
	return sum / by_tier.size()


func _spec(g: GridInventory) -> CombatantSpec:
	var input := CompileInput.of(CombatantBaseline.default_baseline())
	var mod := StatModifier.new()
	mod.stat = BattleStats.REGEN_STAMINA
	mod.amount = _more * input.baseline.value_of(mod.stat, BattleStats.default_value(mod.stat))
	input.baseline_mods.append(mod)
	var spec := BattleCompiler.compile(g, input)
	spec.max_hp += StatMath.from_float(HP - float(CombatantBaseline.default_baseline().base_stats["max_hp"]))
	return spec
