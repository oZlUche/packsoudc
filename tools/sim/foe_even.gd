## FOE-EVEN-01：每张图每名普通、精英敌人各打十二套构筑，记胜率和打完剩几成生命（输了算 0）。一名敌人一行，另写一份 JSON。
## 普通按第 2 档造、精英按第 3 档（精英点本来就高一档）；首领、猎手不量。
## godot --headless --path . --script res://tools/sim/foe_even.gd -- <敌池 id，逗号隔开或 all> <每套几场> <输出.json> [改法.json | -] [只量这几名 | -] [start]
## 末尾写 start = 换成开局预设装备、开局的身子，打第 0 档的普通敌人：往上加过的敌人，新手还打不打得过
## 改法 = {敌人 id: {"hp": 倍数, "dmg": 倍数, "armor": 加多少}}，不写进数据，先看会变成什么样
extends SceneTree

const Kits := preload("res://tools/sim/boss_kits.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const POOLS := ["standard_ruins", "clockwork", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk"]
const TIERS := {"battle": 2, "elite": 3}
## 开局：免费和花钱的五套预设，生命取十一名角色的中间
const START := {"进攻": "preset_offense", "防守": "preset_defense", "双刃": "preset_twin", "弓": "preset_ranger", "长矛": "preset_spear"}
const START_BODY := {"max_hp": 190.0, "max_stamina": 110.0, "regen_stamina": 8.0}
const EASY := 0.7
const HARD := 0.5


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var pools: Array = POOLS if a[0] == "all" else Array(a[0].split(","))
	var fights := int(a[1])
	var change: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[3])) if a.size() > 3 and a[3] != "-" else {}
	var only: PackedStringArray = a[4].split(",") if a.size() > 4 and a[4] != "-" else PackedStringArray()
	var c := TestSupport.load_content("free_mode", ["carry"])
	var start := a.has("start")
	var me := _fighters(c, start)
	var tiers := {"battle": 0} if start else TIERS
	for id in change:
		var def := c.enemies.enemy(StringName(id))
		var row: Dictionary = change[id]
		def.base_stats = def.base_stats.duplicate()
		def.base_stats["max_hp"] = float(def.base_stats["max_hp"]) * float(row.get("hp", 1.0))
		if row.has("armor"):
			def.base_stats["max_armor"] = float(def.base_stats.get("max_armor", 0.0)) + float(row["armor"])
	var out: Array[Dictionary] = []
	print("| 图 | 档 | 敌人 | 胜率 | 剩几成 | 最好 | 最差 | 轻松 | 吃力 | 秒 |\n|---|---|---|---:|---:|---:|---:|---:|---:|---:|")
	for pool_id: String in pools:
		var pool := ContentPaths.load_asset("enemy_pools", pool_id) as EnemyPool
		for type: String in tiers:
			var seen := {}
			for e: EnemyPoolEntry in pool.entries:
				if seen.has(e.enemy) or not (e.node_types.is_empty() or e.node_types.has(StringName(type))) or (not only.is_empty() and not only.has(String(e.enemy))):
					continue
				seen[e.enemy] = true
				var row := _measure(c, pool, e.enemy, tiers[type], fights, me, float((change.get(String(e.enemy), {}) as Dictionary).get("dmg", 1.0)))
				row.merge({"pool": pool_id, "type": type, "enemy": String(e.enemy)})
				out.append(row)
				print("| %s | %s | %s | %.0f | %.0f | %.0f | %.0f | %d | %d | %.0f |" % [pool_id, type, e.enemy, row["win"] * 100, row["left"] * 100, row["best"] * 100, row["worst"] * 100, row["easy"], row["hard"], row["secs"]])
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t"))
	f.close()
	quit()


## 十二套构筑各编好一次，场场共用
func _fighters(c: TestSupport.Content, start := false) -> Dictionary:
	var body := CombatantBaseline.new()
	body.base_stats = (START_BODY if start else Kits.BODY).duplicate()
	var kits := {}
	if start:
		for kit: String in START:
			kits[kit] = Array((ContentPaths.load_asset("loadouts", START[kit]) as LoadoutDef).items).map(func(id: StringName) -> String: return String(id))
	else:
		kits = Kits.KITS
	var me := {}
	for kit: String in kits:
		var board := GridInventory.new(Kits.SIZE, 0, false)
		for id: String in kits[kit]:
			if not board.try_add(ItemInstance.create(c.items.get_def(StringName(id))), true):
				push_error("%s 摆不下 %s" % [kit, id])
		me[kit] = BattleCompiler.compile(board, CompileInput.of(body))
	return me


func _measure(c: TestSupport.Content, pool: EnemyPool, id: StringName, tier: int, fights: int, me: Dictionary, dmg: float) -> Dictionary:
	var foes: Array[CombatantSpec] = []
	for i in fights:
		var content: Dictionary = EnemyPlacer.build_content(c.enemies.enemy(id), pool, c.items, tier, Trio._rng([String(id), tier, i]), c.carry)["content"]
		if dmg != 1.0:
			content[EnemyKit.DMG_MULT] = dmg
		foes.append(EnemyKit.spec_of(content, c.enemies, pool, c.items))
	var win := 0.0
	var secs := 0.0
	var each := {}
	for kit: String in me:
		var left := 0.0
		for i in fights:
			var r := BattleSim.run(me[kit], foes[i], Trio._rng(["fight", i]))
			secs += r.duration_sec()
			if r.winner == 0:
				win += 1.0
				left += r.final.sides[0].resources.hp[0] / float(me[kit].max_hp_int())
		each[kit] = left / fights
	var lefts: Array = each.values()
	var n := float(fights * me.size())
	return {"win": win / n, "left": lefts.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / lefts.size(), "best": lefts.max(), "worst": lefts.min(),
		"easy": lefts.filter(func(v: float) -> bool: return v >= EASY).size(), "hard": lefts.filter(func(v: float) -> bool: return v <= HARD).size(), "secs": secs / n, "each": each}
