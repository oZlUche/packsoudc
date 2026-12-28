## BOSS-TUNE-01：十二套走完一张主图水平的行装，挨个打每名首领，看胜率。
##   godot --headless --path . --script res://tools/sim/boss_sim.gd -- <场数> <输出 jsonl> [首领，用 , 隔开；空 = 全部] [行装序号，用 , 隔开；空 = 全部] [量哪几种，默认 012] [试改]
## 三种量法：0 = 不带首领自己的机关；1 = 带机关；2 = 带机关，而且照战前敌情改一次（换一件，或重摆一次）。
## 每一行是一名首领 × 一套行装 × 一种量法：赢几场、超时判输几场、被打死几场。整理成表：[code]python3 tools/sim/boss_table.py <jsonl…>[/code]
## [试改]：先不动数据，照改过的数量，例如 [code]max_hp=300,block=2,damage=1.2[/code]。生命和格挡写改成多少，伤害写主武器乘几。
##   写 [code]second_map[/code] = 照接着走的第二张图给首领加生命
## 加一名首领：在 [constant BOSSES] 里写一行。首领所在的图、走法、机关都用正式的开局，脚本里不另写规则
extends SceneTree

const FS := preload("res://tests/run/flow_support.gd")

## 首领 → 哪一章
const BOSSES := {
	&"core_guardian": &"free_mode",
	&"grand_magus": &"free_mode",
	&"archivist": &"free_mode",
	&"great_clock": &"clockwork_hourglass",
	&"pendulum_foreman": &"clockwork_hourglass",
	&"missing_hour": &"clockwork_hourglass",
	&"thunder_sovereign": &"thunder_ridge",
	&"storm_matriarch": &"thunder_ridge",
	&"echo_herald": &"thunder_ridge",
	&"mycelium_mother": &"sunken_mine",
	&"counterweight_colossus": &"sunken_mine",
	&"lamp_foreman": &"sunken_mine",
	&"white_elk": &"frozen_ford",
	&"frost_crown": &"frozen_ford",
	&"ice_reflection": &"frozen_ford",
	&"elder_tree": &"tangled_wood",
	&"hive_bear": &"tangled_wood",
	&"ring_counter": &"tangled_wood",
	&"anchor_warden": &"stranded_hulk",
	&"tide_lady": &"stranded_hulk",
	&"drowned_choir": &"stranded_hulk",
}
## [名字, 角色, 东西…]：一两件史诗、两三件稀有，其余优良，升到 [constant LEVEL] 级。前四套重武器，中间四套快攻，后四套靠持续伤害、护甲、反伤
const KITS := [
	["刽子手巨斧·板甲", &"brutus", &"executioner_axe", &"plate_cuirass", &"steel_axe", &"strong_salve", &"strong_salve", &"field_rations", &"salted_meat", &"warding_charm"],
	["陨铁大锤·锁甲", &"brutus", &"meteor_maul", &"chain_mail", &"kite_shield", &"strong_salve", &"strong_salve", &"field_rations", &"salted_meat", &"warding_charm"],
	["碎骨重锤·钢圆盾", &"marcus", &"bonecrusher_maul", &"steel_round_shield", &"chain_mail", &"steel_broadsword", &"strong_salve", &"strong_salve", &"field_rations"],
	["破城矛·鸢盾", &"andreus", &"dragonbone_siege_spear", &"kite_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"healing_draught", &"field_rations"],
	["双刃·钢圆盾", &"andreus", &"veteran_twin_blades", &"steel_stiletto", &"steel_round_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"healing_draught", &"field_rations", &"salted_meat"],
	["饮血弯刀·盾", &"marcus", &"bloodsipper_scimitar", &"steel_round_shield", &"steel_axe", &"chain_mail", &"strong_salve", &"strong_salve", &"field_rations"],
	["连珠弩·穿甲锥", &"andreus", &"repeating_crossbow", &"armor_piercer", &"kite_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"healing_draught", &"field_rations", &"salted_meat"],
	["细剑·短刃", &"brutus", &"duelist_rapier", &"silent_blade", &"steel_round_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"healing_draught", &"field_rations", &"salted_meat"],
	["毒刀毒刺", &"andreus", &"poisoned_knife", &"viper_twin_stingers", &"envenomed_gauntlet", &"steel_round_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"field_rations", &"salted_meat"],
	["流血双斧", &"brutus", &"bloodoath_axe", &"bone_battle_axe", &"bloodlust_bracer", &"bloodhound_sigil", &"steel_round_shield", &"chain_mail", &"strong_salve", &"strong_salve", &"field_rations", &"salted_meat"],
	["骑士板甲·鸢盾", &"marcus", &"knight_plate", &"kite_shield", &"steel_broadsword", &"ironwood_steel_sword", &"strong_salve", &"salve"],
	["反击小盾·守誓剑", &"marcus", &"riposte_buckler", &"steel_round_shield", &"oathkeeper_sword", &"chain_mail", &"strong_salve", &"salve"],
]
const LEVEL := 6
const BAGS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(3, 0), Vector2i(0, 3), Vector2i(3, 3)]
## 第三种量法能换上来的东西，都不高于稀有：走完一张图时手边会有的
const SPARES: Array[StringName] = [&"steel_round_shield", &"kite_shield", &"chain_mail", &"plate_cuirass", &"studded_leather", &"steel_greatsword",
	&"halberd", &"steel_twin_axes", &"steel_spear", &"longbow", &"strong_salve", &"antidote_satchel", &"warding_charm"]
const HALF_TRY := 4     # 每种改法先打这么多场，看着不差再打一半
const TRY_FIGHTS := HALF_TRY * 2
const SEEDS := 60

var c: TestSupport.Content
var _seeds := {}


func _initialize() -> void:
	_go()
	quit()


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var fights := int(args[0])
	var out := FileAccess.open(args[1], FileAccess.WRITE)
	var bosses: Array = Array(args[2].split(",", false)) if args.size() > 2 and args[2] != "" else BOSSES.keys()
	var kits: Array = Array(args[3].split(",", false)) if args.size() > 3 and args[3] != "" else range(KITS.size())
	var ways := args[4] if args.size() > 4 else "012"
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	for boss in bosses:
		if args.size() > 5:
			_try_numbers(StringName(String(boss)), args[5])
		for k in kits:
			var f := _stand(StringName(String(boss)), int(k))
			if f == null:
				out.store_line(JSON.stringify({"boss": String(boss), "kit": int(k), "error": "未能生成首领或完整行装"}))
				continue
			for way in ways:
				var row := {"boss": String(boss), "map": String(BOSSES[StringName(String(boss))]), "kit": int(k), "name": KITS[int(k)][0], "way": int(way)}
				if way == "2":
					row["change"] = _adapt(f.run)
				var me := f.run.hooks.battle_player_spec()
				var st := StaminaEstimate.of(me)
				row["me"] = [StatMath.to_int(me.max_hp), roundi(float(st["cost"])), roundi(float(st["regen"]))]
				row.merge(_fight(f.run, fights, way != "0", 1000))
				out.store_line(JSON.stringify(row))
				out.flush()
				print("BOSS ", JSON.stringify(row))
			f.run.dispose()
	out.close()


func _try_numbers(boss: StringName, text: String) -> void:
	var def := c.enemies.enemy(boss)
	for one in text.split(",", false):
		var key := one.get_slice("=", 0)
		var v := float(one.get_slice("=", 1))
		match key:
			"damage":
				def.main_damage *= v
			"second_map":
				def.base_stats["max_hp"] = float(def.base_stats["max_hp"]) * LinkedTrip.HP_MULT
			_:
				def.base_stats[key] = v


## 正式开局，穿好第 [param k] 套，站在首领是 [param boss] 的那张图上
func _stand(boss: StringName, k: int) -> GameFlow:
	var kit: Array = KITS[k]
	var ch: CharacterDef = c.characters.filter(func(x: CharacterDef) -> bool: return x.id == kit[1])[0]
	for s in ([_seeds[boss]] if _seeds.has(boss) else range(1, SEEDS)):
		var f := FS.flow(c, "bosssim%d" % OS.get_process_id(), 0.0)
		f.chapters = GameFlow.load_chapters()
		f.settings.battle_trace = false
		FS.pass_tutorials(f)
		for x: ChapterDef in f.chapters:
			f.meta.grant_unlock(StringName("main:" + String(x.id)))
		var r := f.begin(f.chapter_of(BOSSES[boss]), c.loadouts[0], s, [] as Array[int], ch, [], c.difficulties[0], &"medium")
		if r == null:
			return null
		HourglassCore.apply(r, r.difficulty, {})     # 沙漏和废墟的首领在准备页那一步才选
		RuinsCore.apply(r, r.difficulty, {})
		var core := _core(r)
		if core == null or String(core.content.get("enemy", "")) != String(boss) or core.content.has(FoeVariant.KEY):
			r.dispose()
			continue
		_seeds[boss] = s
		r.board.clear()
		for at in BAGS:
			r.board.place(ItemInstance.create(f.items.get_def(&"bag_leather")), at)
		# 龙骨破城矛长七格。安德烈乌斯的第七列用无战斗加成的长包补齐。
		if kit.has(&"dragonbone_siege_spear"):
			if not r.board.place(ItemInstance.create(f.items.get_def(&"bag_long")), Vector2i(6, 0), 1):
				push_error("破城矛行装无法铺长包")
				r.dispose()
				return null
		for i in range(2, kit.size()):
			if f.items.get_def(kit[i]) == null or not r.board.try_add(ItemInstance.create(f.items.get_def(kit[i])), true):
				push_error("放不下：", kit[0], " ", kit[i])
				r.dispose()
				return null
		var lv := LevelModule.of(r)
		lv.gain(lv.rules().total_for(LEVEL), &"battle")
		while lv.pending() > 0 and lv.pick(0) != &"":
			pass
		return f
	return null


static func _core(r: RunState) -> MapNode:
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"core":
			return r.map.get_node(id)
	return null


## 照 [method NodeEvents._fight] 的顺序备战，打 [param n] 场
func _fight(r: RunState, n: int, gimmick: bool, from: int) -> Dictionary:
	var node := _core(r)
	var h := r.hooks
	var wins := 0
	var late := 0
	var foe_left := 0.0
	var me_left := 0.0
	var foe := EnemyKit.spec_of(h.enemy_content(node.content), r.enemies, r.pool, r.items)
	if gimmick:
		ColossusWeigh.weigh(foe, h.load_level())
		h.prepare_foe(foe)
	else:
		_plain(foe)
	var me := h.battle_player_spec()
	if foe.snatcher:
		me.snatch_plan = h.snatch_plan()
	if foe.trick == BagCatalog.ID:
		me.catalog_plan = h.catalog_plan()
	if foe.snares:
		me.snare_target = h.snare_target(me)
	for i in n:     # 两边的底子每场都一样，只编译一次
		var fight := RandomNumberGenerator.new()
		fight.seed = from + i
		var limit: float = r.events.rules.battle_time_limit
		var res := BattleSim.run(me, foe, fight, limit, r.events.rules.overtime)
		if res.winner == 0:
			wins += 1
			me_left += float(BattleMetrics.hp_ratio(res, 0))
		else:
			late += int(float(BattleMetrics.hp_ratio(res, 0)) > 0.0)     # 人还站着却没赢：到点判输
			foe_left += float(BattleMetrics.hp_ratio(res, 1))
	return {"n": n, "wins": wins, "late": late, "killed": n - wins - late, "foe_left": foe_left / maxi(1, n - wins), "me_left": me_left / maxi(1, wins)}


## 首领自己的机关全摘掉，只剩生命、武器、格挡
static func _plain(foe: CombatantSpec) -> void:
	foe.mother_revive = false
	foe.colossus = false
	foe.elk_antler = -1
	foe.frost_crown = false
	foe.snares = false
	foe.hive_sting = 0
	foe.thunder_damage = 0
	foe.snatcher = false
	foe.trick = &""
	foe.magus_mirror = false
	foe.pendulum_cut = 0


## 改一次：每件换成 [constant SPARES] 里的一件、或整盘倒个个儿重摆，各试几场，留最好的。返回改了什么；没有更好的就不改
func _adapt(r: RunState) -> String:
	var keep := r.board.items().map(func(x: ItemInstance) -> Array: return [x, x.origin, x.rotation])
	var best := int(_fight(r, TRY_FIGHTS, true, 1)["wins"])
	var pick := {}
	var goods := r.board.items().filter(func(x: ItemInstance) -> bool: return not x.def.is_bag)
	var tries: Array[Dictionary] = [{"turn": true}]
	var kinds := {}
	for it: ItemInstance in goods:
		kinds[it.def.id] = true
	for it_id: StringName in kinds:
		for id in SPARES:
			if not kinds.has(id):
				tries.append({"out": String(it_id), "in": String(id)})
	for one in tries:
		if best >= TRY_FIGHTS or not _change(r, one):
			_restore(r, keep)
			continue
		var got := int(_fight(r, HALF_TRY, true, 1)["wins"])
		if got * 2 > best:
			got += int(_fight(r, HALF_TRY, true, 1 + HALF_TRY)["wins"])
			if got > best:
				best = got
				pick = one
		_restore(r, keep)
	if pick.is_empty():
		return ""
	_change(r, pick)
	return "重摆" if pick.has("turn") else "%s→%s" % [pick["out"], pick["in"]]


func _change(r: RunState, one: Dictionary) -> bool:
	var goods := r.board.items().filter(func(x: ItemInstance) -> bool: return not x.def.is_bag)
	if one.has("turn"):
		for it: ItemInstance in goods:
			r.board.remove(it.uid)
		goods.reverse()
		return goods.all(func(it: ItemInstance) -> bool: return r.board.try_add(it, true))
	for it: ItemInstance in goods:
		if String(it.def.id) == one["out"]:
			r.board.remove(it.uid)
			return r.board.try_add(ItemInstance.create(r.items.get_def(StringName(String(one["in"])))), true)
	return false


func _restore(r: RunState, keep: Array) -> void:
	for it: ItemInstance in r.board.items().filter(func(x: ItemInstance) -> bool: return not x.def.is_bag):
		r.board.remove(it.uid)
	for one: Array in keep:
		if not (one[0] as ItemInstance).def.is_bag:
			r.board.place(one[0], one[1], one[2])
