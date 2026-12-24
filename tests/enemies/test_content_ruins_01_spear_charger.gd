## CONTENT-RUINS-01：冲阵枪兵（spear_charger）——开战两杆枪一起刺，耐力上限低，刺完一轮就喘。
##
## 敌人直接从作者 JSON 导入到内存，不依赖生成出来的 `.tres`；敌池也只在内存里加一行，正式敌池由接线方改。
extends RefCounted

const ID := &"spear_charger"
const JSON_PATH := "res://data/authoring/enemies/spear_charger.json"
## 每档抽多少份配装
const ROLLS := 40
## 每套玩家配装打多少场
const FIGHTS := 24

const PLAIN: Array[String] = ["longsword", "knife", "knife"]
const HOLD: Array[String] = ["longsword", "knife", "leather_armor"]
const RACE: Array[String] = ["warhammer", "warhammer", "knife"]


class Kit:
	extends RefCounted
	var c: TestSupport.Content
	var def: EnemyDef
	var report: ImportReport


static func _kit() -> Kit:
	var k := Kit.new()
	k.c = TestSupport.load_content("free_mode", ["carry"])
	var ctx := ContentImporter.Context.new()
	for id in k.c.items.ids():
		ctx.register_item(k.c.items.get_def(id))
	k.report = ImportReport.new()
	k.def = ContentImporter.import_enemy(JSON.parse_string(FileAccess.get_file_as_string(JSON_PATH)), ctx, k.report)
	if k.c.enemies.enemy(ID) == null:
		k.c.enemies.register_enemy(k.def)
	return k


static func _rng(what: Variant) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(what)
	return r


static func _build(k: Kit, tier: int, i: int) -> Dictionary:
	return EnemyPlacer.build_content(k.def, k.c.pool, k.c.items, tier, _rng([String(ID), tier, i]), k.c.carry)


static func _count(content: Dictionary, k: Kit, tag: StringName) -> int:
	var n := 0
	for raw: Dictionary in content["items"]:
		if not bool(raw.get("carried", false)) and k.c.items.get_def(StringName(String(raw["id"]))).tags.has(tag):
			n += 1
	return n


static func _has(content: Dictionary, id: String) -> bool:
	return (content["items"] as Array).any(func(raw: Dictionary) -> bool: return String(raw["id"]) == id)


static func _player(k: Kit, ids: Array[String], hp: float) -> CombatantSpec:
	var board := GridInventory.new(Vector2i(8, 6), 0, false)
	for id in ids:
		board.try_add(ItemInstance.create(k.c.items.get_def(StringName(id))))
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": hp, "max_stamina": 130.0, "regen_stamina": 10.0}
	return BattleCompiler.compile(board, CompileInput.of(base))


static func run_import(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 作者 JSON 导入无错，编号唯一，说明文字没有写进数据")
	var k := _kit()
	t.check(k.report.ok(), "导入没有错误：%s" % k.report.to_text())
	t.eq(k.def.id, ID, "编号")
	t.eq(k.def.strength, 1, "本色档位 1")
	t.check(not k.def.is_wild() and not k.def.bagless, "是人，背包")
	var same := 0
	for f in DirAccess.get_files_at("res://data/authoring/enemies"):
		if f.ends_with(".json"):
			var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/authoring/enemies/" + f))
			if String(raw["id"]) == String(ID) or String(raw["display_name"]) == k.def.display_name:
				same += 1
			if String(raw["id"]) == String(ID):
				t.check(not raw.has("description"), "没有写说明")
	t.eq(same, 1, "编号与名字都只有这一份")


static func run_loadout(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 四个档位的配装：1 档起至少两杆枪、最多三杆，位置都合法，同一种子同一份")
	var k := _kit()
	for tier in 4:
		var bad: Array[String] = []
		var short := 0     # 包满了少带的补给（枪一杆不少）：现有敌人在高档也会差一两件
		for i in ROLLS:
			var built := _build(k, tier, i)
			var content: Dictionary = built["content"]
			var spears := _count(content, k, &"polearm")
			var lo := 1 if tier == 0 else 2
			if spears < lo or spears > 3 or _count(content, k, &"weapon") != spears:
				bad.append("种子 %d：%d 杆枪" % [i, spears])
			if not EnemyKit.unplaced_items(content, k.c.items).is_empty():
				bad.append("种子 %d：写下的位置摆不回去" % i)
			short += int(built["dropped"])
			if i < 5 and _build(k, tier, i) != built:
				bad.append("种子 %d：重造不一样" % i)
		t.eq(bad, [] as Array[String], "档位 %d" % tier)
		t.check(short <= 1, "档位 %d：%d 份里总共少带 %d 件" % [tier, ROLLS, short])
	t.check(_has(_build(k, 1, 0)["content"], "long_spear") and _has(_build(k, 1, 0)["content"], "short_spear"), "1 档：长枪 + 短矛")
	t.check(_has(_build(k, 2, 0)["content"], "iron_spear") and _has(_build(k, 3, 0)["content"], "iron_spear"), "2、3 档：长枪换成铁矛")


static func run_curve(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 行为：开战那一刻就有伤害，之后一段比一段轻")
	var k := _kit()
	var foe := _player(k, [], 5000.0)
	for tier in [1, 2]:
		var opened := 0
		var part: Array[float] = [0.0, 0.0, 0.0]     # 0～3 秒、3～6 秒、6～9 秒（开战那一下算在第一段）
		for i in 20:
			var content: Dictionary = _build(k, tier, i)["content"]
			var r := BattleSim.run(foe, EnemyKit.spec_of(content, k.c.enemies, k.c.pool, k.c.items), _rng([tier, i]), 9.0)
			var hit := false
			for e in r.log:
				if e.name != BattleEvent.DAMAGE or e.side != 0:
					continue
				var sec := StatMath.to_float(e.time)
				hit = hit or sec <= 0.0
				if sec < 9.0:
					part[int(sec / 3.0)] += StatMath.to_float(e.get_int(&"amount")) / 20.0
			if hit:
				opened += 1
		t.eq(opened, 20, "档位 %d：20 场都在开战那一刻刺中" % tier)
		t.check(part[0] > part[1] and part[1] > part[2], "档位 %d：每 3 秒伤害 %d → %d → %d" % [tier, part[0], part[1], part[2]])
		t.check(part[2] < part[0] * 0.6, "档位 %d：第三段不到第一段的六成" % tier)


static func run_answers(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 两种应对都比不针对的配装好：穿甲顶过头几下、重锤抢着打完")
	var k := _kit()
	var wins := {}
	for row: Array in [["plain", PLAIN], ["hold", HOLD], ["race", RACE]]:
		var kit: Array[String] = row[1]
		var me := _player(k, kit, 150.0)     # FOE-EVEN-01：他的伤害少了两成半，身子也跟着薄
		var w := 0
		for i in FIGHTS:
			var content: Dictionary = _build(k, 1, i)["content"]
			if BattleSim.run(me, EnemyKit.spec_of(content, k.c.enemies, k.c.pool, k.c.items), _rng(["fight", i])).winner == 0:
				w += 1
		wins[row[0]] = w
	var text := "%d 场里赢：长剑加两把匕首 %d，换成皮甲 %d，两把战锤 %d" % [FIGHTS, wins["plain"], wins["hold"], wins["race"]]
	t.check(int(wins["hold"]) > int(wins["plain"]), text)
	t.check(int(wins["race"]) > int(wins["plain"]), text)
	t.check(int(wins["plain"]) > 0, "不针对也不是必输：" + text)


static func run_pool(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 建议投放：只进废墟、深处两环的普通战点，不进外缘、精英、核心")
	var k := _kit()
	var entry := EnemyPoolEntry.new()
	entry.enemy = ID
	entry.weight = 1.0
	entry.kinds = [&"ruins", &"depths"]
	entry.node_types = [&"battle"]
	var node := MapNode.new()
	for row: Array in [["ruins", "battle", true], ["depths", "battle", true], ["outskirts", "battle", false],
			["core_ring", "battle", false], ["inner", "battle", false], ["ruins", "elite", false], ["depths", "elite", false], ["core", "core", false]]:
		node.type = StringName(String(row[1]))
		node.layout = {"kind": row[0]}
		t.eq(entry.fits(node), row[2], "%s / %s" % [row[0], row[1]])
	# 加这一行只影响内存里的副本；抽得到它，也抽得到别人
	var pool: EnemyPool = k.c.pool.duplicate()
	var rows: Array[EnemyPoolEntry] = k.c.pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return e.enemy != ID)
	rows.append(entry)
	pool.entries = rows
	node.type = &"battle"
	node.layout = {"kind": "ruins"}
	var got := 0
	for i in 400:
		if EnemyPlacer.pick(pool, k.c.enemies, node, 1, _rng(["pick", i])).enemy == ID:
			got += 1
	t.check(got > 8 and got < 60, "废墟环 1 档 400 次抽到 %d 次" % got)


static func run_loot(t: TestCase) -> void:
	t.begin("CONTENT-RUINS-01 · 打赢后的尸体：掉的都是它身上的或携带品，没有凭空多出来的")
	var k := _kit()
	var rule: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var spear := 0
	var alien: Array[String] = []
	for i in 60:
		var content: Dictionary = _build(k, 1, i)["content"]
		var own: Array = (content["items"] as Array).map(func(raw: Dictionary) -> StringName: return StringName(String(raw["id"])))
		var rolled := DropResolver.roll(content, rule, LootContext.new(), k.c.items, _rng(["loot", i]))
		for id: StringName in rolled["dropped"]:
			if not own.has(id):
				alien.append(String(id))
			if k.c.items.get_def(id).tags.has(&"polearm"):
				spear += 1
	t.eq(alien, [] as Array[String], "掉的都在它身上")
	t.check(spear > 0, "枪掉得出来：60 场 %d 杆" % spear)
