extends SceneTree
## v10.02（PR #1078）武器悬浮窗「战斗」小节：双持、法杖装 0 / 1 / 2 颗晶石、弓装箭、真实伤害武器；
## 小节里的每秒伤害和真打 20 秒（不算持续伤害，还没进加时）（耐力给足、木桩不带护甲）的实际每秒伤害对照。中英各打一遍文字
var bad := 0
func ok(c: bool, msg: String) -> void:
	print("WT1078 %s %s" % ["OK " if c else "BAD", msg])
	if not c: bad += 1

const CASES := [
	["双持：狂战双斧", "berserker_twin_axes", []],
	["双持：嗜血双刃", "bloodthirst_twin_blades", []],
	["法杖：空", "magic_staff", []],
	["法杖：1 颗火晶石", "magic_staff", [["fire_crystal", Vector2i(-2, 0)]]],
	["法杖：火 + 冰两颗", "magic_staff", [["fire_crystal", Vector2i(-2, 0)], ["ice_crystal", Vector2i(1, 0)]]],
	["短弓：空", "shortbow", []],
	["短弓：装箭", "shortbow", [["arrows", Vector2i(1, 1)]]],
	["长弓：两格箭", "longbow", [["arrows", Vector2i(1, 1)], ["arrows", Vector2i(1, 2)]]],
	["真实伤害：嗜血骨刺", "bloodbone_spike", []],
	["匕首", "knife", []],
]

func _baseline() -> CombatantBaseline:
	var b := CombatantBaseline.with_hp(50000.0)
	b.base_stats["max_stamina"] = 100000.0
	b.base_stats["regen_stamina"] = 1000.0
	return b

func _dps_of(fight: String) -> float:
	var re := RegEx.create_from_string("(每秒伤害|DPS|Damage per second)[^0-9]*([0-9]+(\\.[0-9]+)?)")
	var m := re.search(fight)
	return float(m.get_string(2)) if m != null else -1.0

func _init() -> void:
	var db := ItemDatabase.new(); db.load_dir()
	for c in CASES:
		var b := GridInventory.new(Vector2i(10, 10), 0, false)
		var inst := ItemInstance.create(db.get_def(StringName(c[1])))
		if not b.place(inst, Vector2i(3, 3), 0): print("WT1078 放不下 ", c[1]); continue
		var placed := []
		for l in c[2]:
			var li := ItemInstance.create(db.get_def(StringName(l[0])))
			li.uid = 1000 + placed.size()
			if b.place(li, Vector2i(3, 3) + (l[1] as Vector2i), 0): placed.append(l[0])
			else: print("WT1078 （%s 没放进装载格 %s）" % [l[0], str(l[1])])
		var texts := {}
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var full := ItemTooltip.describe_full(inst, b)
			texts[lang] = Glossary.strip_bbcode(String(full.get("fight", ""))).replace("\n", " | ")
		UiText.lang = "zh"
		var me := BattleCompiler.compile_board(b, _baseline())
		var foe := BattleCompiler.compile_board(GridInventory.new(Vector2i(2, 2), 0, false), CombatantBaseline.with_hp(1000000.0))
		var rng := RandomNumberGenerator.new(); rng.seed = 1078
		var res := BattleSim.run(me, foe, rng, 20.0)
		var total := 0.0
		var hits := 0
		for raw in res.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.side == 1 and int(e.payload.get("route", 0)) != 1:
				total += StatMath.to_float(e.get_int(&"amount")); hits += 1
		var tip := _dps_of(texts["zh"])
		var sim := total / 20.0
		print("WT1078 【%s】装着 %s" % [c[0], str(placed)])
		print("WT1078 　　zh：%s" % texts["zh"])
		print("WT1078 　　en：%s" % texts["en"])
		print("WT1078 　　真打 20 秒（不算持续伤害，还没进加时）：%d 下，共 %.1f，每秒 %.2f；悬浮窗每秒伤害 %.2f" % [hits, total, sim, tip])
		if tip > 0.0:
			ok(absf(sim - tip) <= maxf(0.12 * tip, 0.3), "%s：悬浮窗每秒伤害 %.2f 和真打 %.2f 对得上（差 %.0f%%）" % [c[0], tip, sim, 100.0 * (sim - tip) / tip])
		ok(not texts["zh"].contains("秒造成"), "%s：不再写「每 X 秒造成」" % c[0])
	print("WT1078 完 BAD %d" % bad)
	quit(0)
