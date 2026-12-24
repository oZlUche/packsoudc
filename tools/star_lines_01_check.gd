## STAR-LINES-01：十一条星轨，谁凑得出来、有了它胜率多几成、哪条占得太多。
## 身上的东西和 STAR-ELEM-01 同一套（角色 × 五种流派 × 四个阶段）；「凑得出来」= 重摆一遍，盘上摆得出这条线。
## 胜率 = 每一身东西对同一批对手（同阶段的另一身东西）各打一遍，只差有没有这条线。不管这身凑不凑得出都给，不然少见的几条没有几场可比
##     godot --headless --path . --script res://tools/star_lines_01_check.gd -- [每格种子数] [每身打几场] [只量哪几个角色，逗号隔开] [只量哪几条线] [多带什么]
## 多带什么（STAR-SMALL-01；这些身上原来没有饰物）：道具 id 用加号连，或 `any:几件` = 按稀有度随机捡几件饰物，`old:几件` = 同样捡、但没有那三件新的。只影响凑不凑得出
## 每个角色量完打一行 RAW（累计的原始数），分开跑时按行相加
extends "res://tools/star_elem_01_check.gd"

const Numbers := preload("res://core/inventory/star_numbers.gd")
const NEW: Array[StringName] = [&"boundary_stone", &"sinker_stone", &"paper_whirl"]
const Armor := preload("res://core/run/star_armor.gd")

var carry := ""


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 4
	var fights := int(args[1]) if args.size() > 1 else 6
	var only := args[2].split(",") if args.size() > 2 else PackedStringArray()
	var lines := Array(args[3].split(",")) if args.size() > 3 else Array(Numbers.IDS)
	carry = args[4] if args.size() > 4 else ""
	db.load_dir()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var brackets := BalanceMatrix.brackets_of("ascension_3")
	var rows := {}
	for id in Numbers.IDS:
		rows[id] = {"who": {}, "kits": 0, "share": 0.0, "won": 0}
	var kits := 0
	var formed := 0
	var fought := 0
	var plain := 0
	var shift := 0
	for file in DirAccess.get_files_at("res://data/characters"):
		var who := load("res://data/characters/" + file.trim_suffix(".remap")) as CharacterDef
		if who == null:
			continue
		var ch := who.duplicate() as CharacterDef
		shift += 1000
		if not only.is_empty() and not only.has(String(who.id)):
			continue
		for a in ArchetypeBuilder.ARCHETYPES:
			for k in brackets.size():
				for s in seeds:
					var d := ArchetypeBuilder.one(a, k, shift + s, pool, db, ch, k >= 2)
					kits += 1
					var got := _which(d, who.id == &"astrologer")
					formed += int(not got.is_empty())
					var longest := 0
					for id: String in got:
						longest = maxi(longest, id.length())
					var top := got.filter(func(id: String) -> bool: return id.length() == longest)
					for id: String in got:
						var r: Dictionary = rows[id]
						r["who"][who.id] = int(r["who"].get(who.id, 0)) + 1
						r["kits"] += 1
						r["share"] += 1.0 / top.size() if id in top else 0.0
					for f in fights:
						var foe := ArchetypeBuilder.one(ArchetypeBuilder.ARCHETYPES[f % ArchetypeBuilder.ARCHETYPES.size()], k, 500000 + shift + s * 100 + f, pool, db, ch, k >= 2)
						fought += 1
						plain += int(_beat(d, foe, "", f))
						for id: String in lines:
							rows[id]["won"] += int(_beat(d, foe, id, f))
		print("RAW ", JSON.stringify([String(who.id), kits, formed, fought, plain, rows]))
	print("共 %d 身东西，%d 身至少凑得出一条；没有线时 %d 场赢 %.1f%%" % [kits, formed, fought, 100.0 * plain / fought])
	print("| 线 | 凑得出的身数 | 凑得出的角色 | 有这条线的胜率 | 比没有高 | 占成线的几成 |\n|---|---:|---:|---:|---:|---:|")
	for id in Numbers.IDS:
		var r: Dictionary = rows[id]
		print("| %s %s | %d | %d | %.1f%% | %+.1f | %.1f%% |" % [id, StarLines.name_of(id), r["kits"], r["who"].size(),
			100.0 * r["won"] / fought, 100.0 * (r["won"] - plain) / fought, 100 * r["share"] / maxi(1, formed)])
	finish(0)


func _which(d: Dictionary, five: bool) -> Array[String]:
	var defs: Array[ItemDef] = []
	for id: String in d["picked"] + SUPPLY + _extra(d):
		defs.append(db.get_def(StringName(id)))
	var out: Array[String] = []
	for id in Numbers.IDS:
		if id.length() <= 4 and _can(defs, id, 1):
			out.append(id)
		elif id.length() == 5 and _bent(defs, id, 0, {}, _ruler()):     # STAR-TUNE-01：上排四枚，拐到最右边那格的正下方再读一枚
			out.append(id)
		elif id.length() == 5 and five:     # 占星师拿了【借星】还有一种：前四枚在盘里，第五枚紧挨着盘外
			for i in defs.size():
				var rest := defs.duplicate()
				rest.remove_at(i)
				if _letter(defs[i], 1) == id[4] and _can(rest, id.left(4), 1):
					out.append(id)
					break
	return out


func _extra(d: Dictionary) -> Array:
	if carry == "" or not carry.contains(":"):
		return Array(carry.split("+", false))
	var pool := db.ids_where(func(x: ItemDef) -> bool: return x.has_tag(&"trinket") and not x.is_no_random_source() and (carry.begins_with("any") or not x.id in NEW))
	pool.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([d["archetype"], d["bracket"], d["seed"], "trinkets"])
	var weights := PackedFloat32Array(pool.map(func(id: StringName) -> float: return [60.0, 40.0, 20.0, 8.0, 2.0, 1.0][clampi(db.get_def(id).rarity, 0, 5)]))
	var out := []
	for i in int(carry.get_slice(":", 1)):
		out.append(String(pool[rng.rand_weighted(weights)]))
	return out


func _ruler() -> GridInventory:
	var g := GridInventory.new(Vector2i(4, 2), RunState.BOARD_ID, true)
	g.place(ItemInstance.create(db.get_def(RULER), 0), Vector2i.ZERO, 0)
	return g


## 上排四格一格一枚，第五枚压着拐弯那一格
func _bent(defs: Array[ItemDef], id: String, at: int, used: Dictionary, g: GridInventory) -> bool:
	if at == 5:
		return true
	var need := Vector2i(at, 0) if at < 4 else Vector2i(3, 1)
	for i in defs.size():
		if used.has(i) or Items.letter_of(defs[i]) != id[at]:
			continue
		for x in 4:
			for y in 2:
				for rot in 4:
					var it := ItemInstance.create(defs[i], 0)
					if not g.can_place_item(it, Vector2i(x, y), rot) or not g.place(it, Vector2i(x, y), rot):
						continue
					var clash := range(at + 1, 4).any(func(c: int) -> bool: return g.cell_uid(Vector2i(c, 0)) == it.uid) or at < 4 and g.cell_uid(Vector2i(3, 1)) == it.uid
					used[i] = true
					var ok: bool = not clash and g.cell_uid(need) == it.uid and _bent(defs, id, at + 1, used, g)
					used.erase(i)
					g.remove(it.uid)
					if ok:
						return true
	return false


func _beat(mine: Dictionary, other: Dictionary, line: String, i: int) -> bool:
	var me := CalibrationRecorder.compile(mine, db)
	if line in ["AA", "ABA"]:
		var kg := 0
		for it: ItemInstance in CalibrationRecorder.board_of(mine, db).items():
			kg += ItemWeight.of(it.def)
		me.baseline.ensure(BattleStats.MAX_ARMOR).base += StatMath.from_float(Armor.bonus([{"id": line, "extra": {}}], kg, 48, 0.0))
	elif line != "":
		me.stars = StarLines.new()
		me.stars.add(line, {}, [])
		me.stars.quicken(me)
		if line == "ADBD":
			me.set_rules.append(P07AndreusTenDodge.rule_for({"start": 0, "star": true, "seed": i}))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([i, "star_lines"])
	return BattleSim.run(me, CalibrationRecorder.compile(other, db), rng).winner == 0
