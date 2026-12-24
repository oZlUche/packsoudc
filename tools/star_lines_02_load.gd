## STAR-LINES-02【压舱】：同一身东西背到吃力、超重时，负重低一档多赢几场。身上的东西、对手和 star_lines_01_check.gd 同一套。
##     godot --headless --path . --script res://tools/star_lines_02_load.gd -- [每格种子数] [每身打几场] [只量哪几个角色，逗号隔开]
## 寸步难行和超重减得一样多，不另打。最后一行 RAW = [身数, 场数, 没超重赢, 吃力赢, 超重赢]，分开跑时相加
extends "res://tools/star_elem_01_check.gd"


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 2
	var fights := int(args[1]) if args.size() > 1 else 5
	var only := args[2].split(",") if args.size() > 2 else PackedStringArray()
	db.load_dir()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var brackets := BalanceMatrix.brackets_of("ascension_3")
	var sum := [0, 0, 0, 0, 0]
	var shift := 0
	for file in DirAccess.get_files_at("res://data/characters"):
		var who := load("res://data/characters/" + file.trim_suffix(".remap")) as CharacterDef
		if who == null:
			continue
		shift += 1000
		if not only.is_empty() and not only.has(String(who.id)):
			continue
		var ch := who.duplicate() as CharacterDef
		for a in ArchetypeBuilder.ARCHETYPES:
			for k in brackets.size():
				for s in seeds:
					var d := ArchetypeBuilder.one(a, k, shift + s, pool, db, ch, k >= 2)
					sum[0] += 1
					for f in fights:
						var foe := ArchetypeBuilder.one(ArchetypeBuilder.ARCHETYPES[f % ArchetypeBuilder.ARCHETYPES.size()], k, 500000 + shift + s * 100 + f, pool, db, ch, k >= 2)
						sum[1] += 1
						for level in 3:
							sum[2 + level] += int(_won(d, foe, level, f, ch.baseline()))
	print("RAW ", JSON.stringify(sum))
	print("%d 身，%d 场：没超重赢 %.1f%%，吃力 %.1f%%，超重 %.1f%%" % [sum[0], sum[1], 100.0 * sum[2] / sum[1], 100.0 * sum[3] / sum[1], 100.0 * sum[4] / sum[1]])
	finish(0)


func _won(mine: Dictionary, other: Dictionary, level: int, i: int, base: CombatantBaseline) -> bool:
	var me := CalibrationRecorder.compile(mine, db)
	for m: StatModifier in EncumbranceRules.standard().combat_mods(level, base)["baseline"]:     # 现在只减耐力回复，没有给道具的
		m.apply_to(me.baseline)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, "star_lines"])
	return BattleSim.run(me, CalibrationRecorder.compile(other, db), rng).winner == 0
