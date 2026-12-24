## FOOD-EVEN-01：每样吃的、每一档属性，给十二套构筑（和开局五套预设）多带来几成胜率、打完多剩几成生命。
## 同一批敌人、同一批种子成对比，所以差值比胜率本身稳得多。
## godot --headless --path . --script res://tools/sim/food_even.gd -- <late|tight|start> <几名敌人> <输出.json> [只量这几样，逗号隔开 | -] [改法.json]
## tight = 后期的装备和生命，耐力一点没长（110、每秒回 8）：耐力紧的时候
## 要量的写法：道具 id（按吃下去算），或者 属性:量（max_hp:30、max_stamina:120、max_armor:20、stamina_pct:10、hp_pct:10、armor_pct:10、regen_pct:10、haste:3、regen_hp:3、regen_hp_pct:2）；中间用加号连起来就是一起吃
## 一锅写成 pot:道具*份数&道具*份数，照食堂的算法合计
## 改法 = {道具 id: {"stats": {…}, "axes": {…}}}，整份替换，不写进数据
extends SceneTree

const Even := preload("res://tools/sim/foe_even.gd")
const Kits := preload("res://tools/sim/boss_kits.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
## 后期：精英第 3 档两名配普通敌人第 3 档一名（普通第 2 档十二套平均赢九成多，看不出差别）；开局：普通敌人第 0、1 档
const LATE: Array = [["elite", 3], ["elite", 3], ["battle", 3]]
const START: Array = [["battle", 0], ["battle", 1]]


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var start := a[0] == "start"
	var c := TestSupport.load_content("free_mode", ["carry"])
	var foes := _foes(c, START if start else LATE, int(a[1]))
	var change: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[4])) if a.size() > 4 else {}
	var boards := _boards(c, start)
	var body: Dictionary = Even.START_BODY if start else Kits.BODY
	if a[0] == "tight":
		body = body.merged({"max_stamina": 110.0, "regen_stamina": 8.0}, true)
	var what: Array = Array(a[3].split(",")) if a.size() > 3 and a[3] != "-" else _all_food(c)
	var base := _run(c, boards, body, foes, "", change)
	print("不吃：胜率 %.1f，剩 %.1f" % [base["win"] * 100, base["left"] * 100])
	var out := {"base": base}
	for id: String in what:
		var r := _run(c, boards, body, foes, id, change)
		out[id] = r
		print("%s\t%+.1f\t%+.1f" % [id, (r["win"] - base["win"]) * 100, (r["left"] - base["left"]) * 100])
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()


func _all_food(c: TestSupport.Content) -> Array:
	var out: Array = []
	for def: ItemDef in c.items.all():
		if FoodModule.is_edible(def) and not def.is_blessed():
			out.append(String(def.id))
	out.sort()
	return out


func _foes(c: TestSupport.Content, mix: Array, n: int) -> Array[CombatantSpec]:
	var out: Array[CombatantSpec] = []
	for i in n:
		var pool := ContentPaths.load_asset("enemy_pools", Even.POOLS[i % Even.POOLS.size()]) as EnemyPool
		var kind: Array = mix[floori(float(i) / Even.POOLS.size()) % mix.size()]
		var ids: Array[StringName] = []
		for e: EnemyPoolEntry in pool.entries:
			if not ids.has(e.enemy) and (e.node_types.is_empty() or e.node_types.has(StringName(kind[0]))):
				ids.append(e.enemy)
		var id := ids[Trio._rng(["food", i]).randi_range(0, ids.size() - 1)]
		out.append(EnemyKit.spec_of(EnemyPlacer.build_content(c.enemies.enemy(id), pool, c.items, kind[1], Trio._rng([String(id), "food", i]), c.carry)["content"], c.enemies, pool, c.items))
	return out


func _boards(c: TestSupport.Content, start: bool) -> Dictionary:
	var kits := {}
	if start:
		for kit: String in Even.START:
			kits[kit] = (ContentPaths.load_asset("loadouts", Even.START[kit]) as LoadoutDef).items
	else:
		kits = Kits.KITS
	var out := {}
	for kit: String in kits:
		var board := GridInventory.new(Kits.SIZE, 0, false)
		for id in kits[kit]:
			board.try_add(ItemInstance.create(c.items.get_def(StringName(id))), true)
		out[kit] = board
	return out


func _run(c: TestSupport.Content, boards: Dictionary, body: Dictionary, foes: Array[CombatantSpec], what: String, change: Dictionary) -> Dictionary:
	var each := {}
	var win := 0.0
	var left := 0.0
	for kit: String in boards:
		var base := CombatantBaseline.new()
		base.base_stats = body.duplicate()
		var input := CompileInput.of(base)
		input.skip_tags.append(FoodModule.TAG)
		for part in what.split("+", false):
			_eat(c, input, base, part, change)
		var me := BattleCompiler.compile(boards[kit], input)
		var w := 0
		var l := 0.0
		for i in foes.size():
			var r := BattleSim.run(me, foes[i], Trio._rng(["fight", i]))
			if r.winner == 0:
				w += 1
				l += r.final.sides[0].resources.hp[0] / float(me.max_hp_int())
		each[kit] = [w / float(foes.size()), l / foes.size()]
		win += each[kit][0]
		left += each[kit][1]
	return {"win": win / boards.size(), "left": left / boards.size(), "each": each}


## 照 [FoodModule]、[MealModule] 的算式加进这一场
func _eat(c: TestSupport.Content, input: CompileInput, base: CombatantBaseline, part: String, change: Dictionary) -> void:
	if part.begins_with("pot:"):
		_pot(c, input, base, part.trim_prefix("pot:"))
		return
	if part.contains(":"):
		var key := part.get_slice(":", 0)
		var v := float(part.get_slice(":", 1))
		match key:
			"stamina_pct": base.base_stats["max_stamina"] = float(base.base_stats["max_stamina"]) * (1.0 + v / 100.0)
			"regen_pct": base.base_stats["regen_stamina"] = float(base.base_stats["regen_stamina"]) * (1.0 + v / 100.0)
			"hp_pct": base.base_stats["max_hp"] = float(base.base_stats["max_hp"]) * (1.0 + v / 100.0)
			"armor_pct": input.mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.MULT, v))
			"max_hp", "max_stamina", "regen_stamina", "max_armor": base.base_stats[key] = float(base.base_stats.get(key, 0.0)) + v
			_: input.shift_axis(StringName(key), int(v))
		return
	var def := c.items.get_def(StringName(part))
	if FoodModule.is_fruit(def):
		var n := FoodModule.fruit_stacks(def)
		if n.x > 0:
			input.shift_axis(StatAxes.REGEN_HP, n.x)
		if n.y > 0:
			input.shift_axis(StatAxes.REGEN_HP_PCT, n.y)
		return
	var mine: Dictionary = change.get(part, {})
	var stats: Dictionary = mine.get("stats", def.combat.base_stats if def.combat != null else {})
	var axes: Dictionary = mine.get("axes", def.eat_axes)
	for s in stats:
		input.baseline_mods.append(StatModifier.make(StringName(String(s)), StatModifier.Mode.ADD, float(stats[s])))
	for x in axes:
		input.shift_axis(StringName(String(x)), int(axes[x]))


## 一锅：合计走 [method Canteen.meal_of]，加法照 [method MealModule.modify] 和 [method RunState.compile_player]
func _pot(c: TestSupport.Content, input: CompileInput, base: CombatantBaseline, text: String) -> void:
	var items: Array = []
	for one in text.split("&"):
		for i in int(one.get_slice("*", 1)):
			items.append(ItemInstance.create(c.items.get_def(StringName(one.get_slice("*", 0)))))
	var meal := Canteen.meal_of(items)
	var flat: Dictionary = meal["flat"]
	var pct: Dictionary = meal["pct"]
	for stat in [BattleStats.MAX_STAMINA, BattleStats.REGEN_STAMINA, BattleStats.MAX_HP, BattleStats.MAX_ARMOR]:
		var k := String(stat)
		base.base_stats[k] = float(base.base_stats.get(k, 0.0)) * (1.0 + float(pct.get(k, 0.0)) / 100.0) + float(flat.get(k, 0.0))
	if pct.has(String(BattleStats.MAX_ARMOR)):
		input.mods.append(StatModifier.make(BattleStats.MAX_ARMOR, StatModifier.Mode.MULT, float(pct[String(BattleStats.MAX_ARMOR)])))
	input.shift_axis(StatAxes.REGEN_HP, roundi(float(flat.get(String(BattleStats.REGEN_HP), 0.0))))
	input.shift_axis(StatAxes.REGEN_HP_PCT, roundi(float(pct.get(String(BattleStats.REGEN_HP), 0.0))))
