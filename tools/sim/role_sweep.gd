## ROLE-EVEN-01 角色升级牌强弱普查（战斗的一半）：每名角色三套装备 × 第 4、8、12 级，每张牌换进同一副底牌量一次；
## 再给每名角色随机抽若干副第 12 级的牌，看整个人。走图、搜索、买卖的一半在 role_haul.gd。
##
## 平时跑 `python3 tools/sim/role_sweep.py`（分几个进程一起跑，再汇总成表）。单独跑：
##     godot --headless --path . --script res://tools/sim/role_sweep.gd -- --shard=0/4 [--roles=marcus,brutus] [--builds=剑盾] [--cards=a,b] [--decks=2] [--random=0] [--bare=0] [--skill] [--first=marcus --times=12]
##
## 量的是「打得过多强的对手」：同一个对手把生命放大到刚好打不赢，记下倍数的对数。拿牌前后一减就是这张牌值多少，
## 不用打几百场数赢了几场。汇总时按「对手强弱在一半到两倍之间一样多」折成胜率的百分点。
## 底牌用正式的选牌（按等级欠几张就选几张，三选一随便点），两边用同一副；要前置的，前置两边都有。
## 走到一半才有的东西（军功、金币、输赢、货物、星轨……）按等级直接写好，见 [method _history]。
extends CliTool

const RoleRules := preload("res://core/run/role_rules.gd")
const BrutusGrit := preload("res://core/run/brutus_grit_road.gd")
const GamblerTable := preload("res://core/run/roles/gambler_table.gd")

const LEVELS := [4, 8, 12]
const FOES := {4: ["raider", "flame_wolf"], 8: ["shieldbearer", "gear_golem"], 12: ["core_guardian", "molten_lizard"]}
## 自己另加几份普通人的生命（那时候身上不止这几件）；每名角色加的一样多，本来谁多谁少照旧
const HP := 195.0
const MINE := {4: 1.0, 8: 1.5, 12: 4.0}
## 看整个人时，同一套装备交给安德烈乌斯都低于这个数（对手只剩两成血也打不赢），就换低一档的敌人，两边一起换
const HOPELESS := -1.5
## 这套装备离了哪张开局质变牌就搭不起来
const OPENING := {"投料": "card_scavenger_launcher"}
const COINS := {4: 60, 8: 120, 12: 180}
const GENERIC := ["card_stamina_flat", "card_stamina_pct", "card_hp_flat", "card_hp_pct", "card_regen", "card_weapon_damage",
	"card_weapon_haste", "card_weapon_cost", "card_crit_chance", "card_crit_damage"]

## 这些不管打仗，战斗的一半不量（见 role_haul.gd 和报告）
const WALK := {
	"astrologer": "avoid echo swap route appointment constellation renew reach oracle triad fulfill",
	"mechanist": "expand_active expand_driven",
	"brutus": "roads haul home light packer",
	"scavenger": "assemble book polish stitch patch transfer retain stall again bundle sample eye return bind clean light",
	"marcus": "march",
	"collector": "light handbook tour annex column row pass regular invest dividend order crowd plain craft wild dazzle",
	"gambler": "raise high learn alternate boost swap step flip change quit lining eye",
	"gardener": "transplant campfire saveseed bounty resow fungus parasite hypha fence light pluck herbs stroll botany",
	"tamer": "cage trail both",
	"merchant": "sample rush keep haggle ramp regular waiver choice split double",
}
## 只有这名角色才有的东西：把同一套装备交给没有专属牌的安德烈乌斯作对照时拿掉
const OWN := ["merchant_cargo", "gardener_fungus", "cabbage", "honey_pomelo", "wild_berry", "mint_bundle", "dried_herbs", "brass_gear", "fire_gland", "scrap_launcher"]
## 宠物占的是装备的位置：对照那边换成同样稀有度的装备（白送的第一只不换）
const SWAP := {"pet_ember_pup": "", "pet_ram_lamb": "battle_axe", "pet_viper_hatchling": "round_shield", "pet_tusk_piglet": "short_spear"}

## 三套装备。`id@列,行` 摆在那一格，`id*几件` 自己找地方
const BUILDS := {
	"andreus": {
		"剑盾": "steel_broadsword shortsword steel_round_shield chain_mail salve",
		"快刀": "steel_twin_blades knife knife leather_armor bandage",
		"弓": "longbow@0,0 iron_arrows@1,1 studded_leather salve"},
	"marcus": {
		"剑盾": "steel_broadsword@2,0 knife@3,0 shortsword@4,1 battle_axe@3,3 steel_round_shield@5,1 chain_mail@0,4",
		"轮换": "steel_twin_blades@1,2 hand_crossbow@3,0 arrows@4,0 short_spear@4,1 knife@3,3 leather_armor@5,4",
		"盾阵": "knife@3,0 round_shield@4,2 steel_round_shield@1,2 legion_tower_shield@6,1 steel_broadsword@3,3 chain_mail@0,4"},
	"brutus": {
		"大斧": "bone_great_axe battle_axe round_shield leather_armor steel_ingot*3",
		"重锤": "siege_hammer warhammer studded_leather steel_ingot*3",
		"扛货": "longsword shortsword leather_armor steel_ingot*7 iron_ore*3"},
	"mechanist": {
		"双刀匣": "ratchet_hammer@0,0 knife@1,0 knife@2,0 shortsword@0,2 leather_armor salve",
		"传动匣": "knife@0,0 ratchet_hammer@1,0 knife@2,0 brass_gear@0,2 shortsword@1,2 shortsword@0,3 brass_gear@2,2 leather_armor",
		"慢锤匣": "knife@0,0 ratchet_hammer@1,0 battle_axe@0,2 round_shield leather_armor"},
	"scavenger": {
		"剑盾": "shortsword steel_broadsword round_shield scrap_armor metal_clasp*3",
		"投料": "scrap_launcher@2,0 shortsword@4,0 round_shield@5,0 copper_ingot@2,0 copper_ore@2,1 crystal_shards@3,1 wound_salt@2,2 flint@3,2 leather_armor",
		"弩": "hand_crossbow@4,0 arrows@4,2 shortsword chain_mail nail_keg metal_clasp*2"},
	"astrologer": {
		"疗刃": "salve@0,0 bandage@1,0 knife@2,0 knife@3,0 shortsword@4,0 leather_armor@5,4",
		"法杖": "steam_vent@0,0 whetstone@1,0 bandage@2,0 swift_darts@3,0 fire_jar@3,1 mage_staff@4,0 magic_staff@5,0 leather_armor@5,4",
		"元素": "poisoned_knife@0,0 poisoned_knife@1,0 bonefang_dagger@2,0 bonefang_dagger@3,0 fire_crystal_low@4,0 mage_staff@6,0 round_shield"},
	"collector": {
		"空手": "copper_ingot@0,0 oak_log@0,1 dried_herbs@1,1 linen_bolt@1,2 crystal_shards@2,1 wound_salt@3,0 beast_hide@1,3 whetstone@4,0 copper_ore@5,0 shortsword@6,0 chain_mail@0,6",
		"单剑": "copper_ore@0,0 copper_ore@1,0 copper_ore@2,0 copper_ore@3,0 pine_resin@4,0 pine_resin@5,0 ale@0,1 ale@1,1 flint@2,1 bandage@3,1 bandage@4,1 steel_broadsword@6,0 leather_armor@0,6",
		"剑盾": "pine_resin@0,0 pine_resin@1,0 crystal_shards@2,1 crystal_shards@3,1 flint@4,1 dried_herbs@5,1 steel_broadsword@6,0 shortsword@7,0 round_shield@6,4 chain_mail@0,6"},
	"gambler": {
		"快刀": "steel_twin_blades knife knife leather_armor bandage",
		"剑盾": "steel_broadsword shortsword steel_round_shield chain_mail",
		"弩": "steel_crossbow@0,1 iron_arrows@0,0 hand_crossbow@3,1 arrows@3,0 round_shield@6,4"},
	"gardener": {
		"菜刀": "cabbage@0,0 steel_broadsword@2,0 honey_pomelo@3,0 dried_herbs@2,3 leather_armor@5,4",
		"果园": "steel_twin_blades@2,2 wild_berry@1,2 wild_berry@1,3 honey_pomelo@2,0 cabbage@4,2 mint_bundle@2,4 round_shield@6,0",
		"菌田": "gardener_fungus@0,0 cabbage@0,0 shortsword@2,0 honey_pomelo@3,0 dried_herbs@3,2 leather_armor@5,4"},
	"tamer": {
		"兽群": "pet_ember_pup pet_ram_lamb pet_viper_hatchling pet_tusk_piglet shortsword@7,0 leather_armor@5,4",
		"独狼": "pet_ember_pup@0,0 steel_broadsword@3,0 round_shield@4,0 leather_armor@5,4",
		"人宠": "pet_ember_pup pet_ram_lamb steel_broadsword hand_crossbow round_shield leather_armor"},
	"merchant": {
		"剑盾": "merchant_cargo@0,0 steel_broadsword@2,0 shortsword@0,1 steel_round_shield chain_mail",
		"快刀": "merchant_cargo@0,2 steel_twin_blades@0,0 knife@2,1 knife@3,1 leather_armor bandage",
		"弩": "merchant_cargo@1,3 steel_crossbow@0,1 iron_arrows@0,0 hand_crossbow@3,1 arrows@3,0 round_shield@6,4"},
}

## 三套常见装备里都碰不上的牌：拿和不拿都用这一套
const KITS := {
	"card_mechanist_retrofit": "brass_gear@0,0 fire_gland@0,1 knife@1,0 knife@2,0 shortsword@0,2 chain_mail",
	"card_mechanist_resonance": "swift_darts@0,0 swift_darts@0,1 ratchet_hammer@1,0 knife@2,0 shortsword@0,2 leather_armor",
	"card_mechanist_cogs": "knife@0,0 ratchet_hammer@1,0 knife@2,0 shortsword@0,2 shortsword@1,2 shortsword@2,2 leather_armor",
	"card_marcus_cross": "steel_broadsword@2,0 knife@3,0 shortsword@5,1 shortsword@6,1 battle_axe@3,3 chain_mail@0,4",
	"card_marcus_each": "steel_round_shield@3,0 steel_broadsword@2,0 shortsword@4,2 battle_axe@3,3 chain_mail@0,4",
	"card_marcus_rearguard": "knife@3,0 round_shield@4,2 steel_round_shield@1,2 steel_broadsword@3,3 shortsword@6,1 knife@5,4 chain_mail@0,4",
	"card_gardener_weave": "steel_broadsword@0,0 honey_pomelo@1,0 cabbage@3,0 dried_herbs@5,0 mint_bundle@5,1 round_shield@6,0 leather_armor@5,4",
}
## 单拿没用、但选牌时不拦的搭档
const PAIRS := {"card_mechanist_amplify": "card_mechanist_shift", "card_gardener_weave": "card_gardener_graft"}

var refit := ""
var always_first := false
var bare_too := true
var flow: GameFlow
var pool: EnemyPool
var foes := {}
var seeds := 2
var bad := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var part := String(opts.get("shard", "0/1")).split("/")
	var decks := int(opts.get("decks", 2))
	var random := int(opts.get("random", 0))
	var only := String(opts.get("cards", "")).split(",", false)
	var builds := String(opts.get("builds", "")).split(",", false)
	var roles: Array = Array(String(opts.get("roles", "")).split(",", false))
	if roles.is_empty():
		roles = BUILDS.keys()
	bare_too = opts.get("bare", "1") == "1"
	seeds = int(opts.get("seeds", 2))
	flow = NodeTrial.new_flow("user://role_sweep_%s" % part[0])
	flow.settings.battle_trace = false
	pool = ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	for lv: int in LEVELS:
		for id: String in FOES[lv]:
			for s in seeds:
				foes[[lv, id, s]] = _foe(id, 300 + s)
	var job := -1
	for role: String in roles:
		for build: String in BUILDS[role].keys().filter(func(b: String) -> bool: return builds.is_empty() or builds.has(b)):
			for lv: int in LEVELS:
				for d in decks:
					job += 1
					if job % int(part[1]) == int(part[0]) and not (random > 0 and only.is_empty() and decks == 0):
						_cell(role, build, lv, d, only)
	for role: String in roles:
		for n in random:
			job += 1
			if job % int(part[1]) == int(part[0]):
				_whole(role, n)
	if opts.has("skill"):     # 一张牌都不拿：强弱里有多少是角色自己的
		for role: String in roles:
			for build: String in BUILDS[role]:
				job += 1
				if job % int(part[1]) == int(part[0]):
					var mine := _power(role, build, 12, [])
					gear_of = role
					print("SKILL\t%s\t%s\t%.4f" % [role, build, mine - _power("andreus", build, 12, [])])
					gear_of = ""
	for role: String in opts.get("first", "").split(",", false):     # 新手：三选一永远点第一张，对照随便点
		for lv: int in LEVELS:
			for n in int(opts.get("times", 12)):
				job += 1
				if job % int(part[1]) == int(part[0]):
					var names: Array = BUILDS[role].keys()
					var build: String = names[n % names.size()]
					var got: Array[float] = []
					for first in [true, false]:
						always_first = first
						got.append(_power(role, build, lv, _draw(role, build, lv, _rng([role, "first", lv, n]))))
					print("FIRST\t%s\t%d\t%d\t%.4f\t%.4f" % ([role, lv, n] + got))
	print("TIME\t%.1f\t%d ms" % [float(fights[1]) / maxi(1, fights[0]), fights[2] / 1000])
	for why: String in bad:
		printerr("NOTE\t%s\t%d" % [why, bad[why]])
	NodeTrial.leave(flow)
	NodeTrial.remove_saves(flow)
	finish(0)


#region 量
## 一套装备、一个等级、一副底牌：先量底牌，再逐张换进去
func _cell(role: String, build: String, lv: int, d: int, only: PackedStringArray) -> void:
	var rng := _rng([role, build, lv, d])
	var deck := _draw(role, build, lv, rng)
	var rules := LevelRules.load_rules()
	var plain := _power(role, build, lv, deck)
	var seen := {"|".join(deck): plain}
	for g: String in GENERIC if only.is_empty() else []:     # 同一副底牌里换进普通牌，汇总时取中间那张当尺子
		print("ROW\t%s\t%s\t%d\t%d\t%s\t%.4f" % [role, build, lv, d, g, _power(role, build, lv, deck + [g]) - plain])
	for cid in _cards_of(role):
		if only.is_empty() and cid.trim_prefix("card_" + role + "_") in String(WALK.get(role, "")).split(" "):
			continue
		if not only.is_empty() and not only.has(cid.trim_prefix("card_")):
			continue
		var need := _needs(rules, cid)
		var base := deck.filter(func(c: String) -> bool: return c != cid and not _clash(rules, c, cid, need))
		for c in need:
			if not base.has(c):
				base.append(c)
		refit = KITS.get(cid, "")
		var key := refit + "|".join(base)
		if not seen.has(key):
			seen[key] = _power(role, build, lv, base)
		print("ROW\t%s\t%s\t%d\t%d\t%s\t%.4f" % [role, build, lv, d, cid, _power(role, build, lv, base + [cid]) - float(seen[key])])
		refit = ""


## 随机一副第 12 级的牌：三套装备轮着来
func _whole(role: String, n: int) -> void:
	var names: Array = BUILDS[role].keys()
	var build: String = names[n % names.size()]
	var deck := _draw(role, build, 12, _rng([role, "whole", n]))
	gear_of = role     # 同一套装备交给安德烈乌斯，差出来的就是角色和牌
	var bare := _draw("andreus", build, 12, _rng(["andreus", build, n])) if bare_too else []
	gear_of = ""
	foe_level = 12
	while bare_too:
		gear_of = role
		var got := _power("andreus", build, 12, bare)
		gear_of = ""
		if got > HOPELESS or foe_level == LEVELS[0]:
			print("GEAR\t%s\t%s\t%d\t%.4f\t%d" % [role, build, n, got, foe_level])
			break
		foe_level = LEVELS[LEVELS.find(foe_level) - 1]
	print("DECK\t%s\t%s\t%d\t%.4f\t%s" % [role, build, n, _power(role, build, 12, deck), " ".join(deck)])
	foe_level = 0


func _cards_of(role: String) -> Array[String]:
	var rules := LevelRules.load_rules()
	var out: Array[String] = []
	for c in rules.card_ids():
		if String(rules.card(c).get("character", "")) == role:
			out.append(String(c))
	return out


## 前置：一路往上找
func _needs(rules: LevelRules, cid: String) -> Array:
	var out: Array = []
	var row := rules.card(StringName(cid))
	for key in ["after", "also"]:
		var up := String(row.get(key, ""))
		if up != "":
			out = _needs(rules, up) + [up] + out
	if PAIRS.has(cid):
		out.append(PAIRS[cid])
	return out


## 底牌里和它（或它的前置）互斥的拿掉
func _clash(rules: LevelRules, had: String, cid: String, need: Array) -> bool:
	for c: String in [cid] + need:
		if (rules.card(StringName(c)).get("excludes", []) as Array).has(had) or (rules.card(StringName(had)).get("excludes", []) as Array).has(c):
			return true
	return false


func _rng(key: Array) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	return rng
#endregion


#region 搭
var gear_of := ""
## 换一档敌人打（0 = 照等级）
var foe_level := 0


## 站到一场战斗前面，身上换成这套装备
func _enter(role: String, build: String) -> RunState:
	var why := NodeTrial.enter(flow, {"kind": "battle", "id": "raider", "character": role, "seed": 11})
	if why != "":
		_note(role + "：" + why)
		return null
	var journey := flow.run
	journey.chapter.opening_qual_pick = true     # 试用台关着开局那次选牌
	for it: ItemInstance in journey.board.items().duplicate():
		if not it.def.is_bag and it.def.id != &"legion_phalera":
			journey.board.remove(it.uid)
	var from := gear_of if gear_of != "" else role
	var spots := Array((refit if refit != "" else String(BUILDS[from][build])).split(" ", false))
	if gear_of != "" and gear_of != role:
		journey.board = GridInventory.new(Vector2i(12, 9), RunState.BOARD_ID, true)
		spots = spots.map(func(row: String) -> String: return SWAP.get(row.get_slice("@", 0), row)).filter(func(row: String) -> bool: return row != "" and not OWN.any(func(o: String) -> bool: return row.begins_with(o)))
	for bags in [true, false]:
		for row: String in spots:
			var id := row.get_slice("@", 0).get_slice("*", 0)
			var def := journey.items.get_def(StringName(id))
			if def == null:
				_note("没有这件 " + id)
			elif def.is_bag == bags:
				for _i in maxi(1, int(row.get_slice("*", 1)) if row.contains("*") else 1):
					_put(journey, def, row)
		if bags:
			_fill_bags(journey)
	return journey


func _put(journey: RunState, def: ItemDef, row: String) -> void:
	var it := ItemInstance.create(def)
	if def.id == GardenerFungus.BAG:
		FungusBag.seed_state(it)
	var ok := false
	if row.contains("@"):
		var at := row.get_slice("@", 1).split(",")
		var spot := Vector2i(int(at[0]), int(at[1]))
		if def.is_bag:
			for old: ItemInstance in journey.board.items().duplicate():
				if old.def.is_bag and not old.is_pinned():
					journey.board.remove(old.uid)
		ok = journey.board.place(it, spot, 0)
	else:
		ok = journey.board.try_add(it)
	if not ok:
		_note("%s 摆不下 %s" % [journey.character_id, row])


## 空着的地方都铺上包
func _fill_bags(journey: RunState) -> void:
	var one := ItemDef.new()     # 边边角角：一格的小包
	one.id = &"bag_one"
	one.is_bag = true
	one.shape = ItemShape.new()
	for def: ItemDef in [journey.items.get_def(&"bag_leather"), journey.items.get_def(&"bag_small"), one]:
		for y in journey.board.size.y:
			for x in journey.board.size.x:
				var it := ItemInstance.create(def)
				if journey.board.can_place_item(it, Vector2i(x, y), 0):
					journey.board.place(it, Vector2i(x, y), 0)


## 按正式的选牌抽一副：欠几张选几张，三选一随便点一张
func _draw(role: String, build: String, level: int, rng: RandomNumberGenerator) -> Array:
	var journey := _enter(role, build)
	var out: Array = []
	var lv := LevelModule.of(journey)
	lv.xp = lv.rules().total_for(level)
	lv.draws = rng.randi() % 100000
	journey.wallet.balance = COINS[level]
	for _i in 40:
		if lv.pending() <= 0:
			break
		var cards := lv.offer()
		if cards.is_empty():
			break
		var at := 0 if always_first else rng.randi_range(0, cards.size() - 1)
		if out.is_empty() and cards.has(StringName(OPENING.get(build, ""))):
			at = cards.find(StringName(OPENING[build]))
		var got := lv.pick(at, 0)
		if got == &"":
			break
		out.append(String(got))
	return out


func _claim(journey: RunState, cid: String) -> void:
	var lv := LevelModule.of(journey)
	var role := RoleRun.of(journey)
	var id := StringName(cid)
	if not role.card_claimed(journey, lv, id, 0) and not role.card_claimed(journey, lv, id, 1):
		_note("拿不了 " + cid)
		return
	role.card_chosen(journey, id, 0)
	lv.taken[cid] = lv.count_of(id) + 1
	lv._apply_now(id)
	lv.picked.emit(id)


## 走到这一级时身上会有的：钱、少掉的体力、打过的仗、各角色自己的账
func _history(journey: RunState, level: int) -> void:
	var tier := LEVELS.find(level)
	var meta := journey.map.layout_meta
	var lv := LevelModule.of(journey)
	journey.wallet.balance = COINS[level]
	journey.vitality.current = maxi(1, journey.vitality.maximum - 1 - tier)
	match String(journey.character_id):
		"marcus":
			for i in [3, 6, 10][tier]:
				journey.events.last_battle = {"type": "elite" if i % 4 == 3 else "battle"}
				(journey.module(HonorModule.ID) as HonorModule)._on_battle_finished(null, null, true)
			var grades := {}
			for i in [3, 5, 8][tier]:
				grades[["raider", "flame_wolf", "shieldbearer", "gear_golem", "wolf", "bandit", "slime", "bear"][i]] = 2 if i in [2, 3] else 1
			MarcusVeteranModule.of(journey).restore({"grades": grades})
		"brutus":
			BrutusGrit.lost(meta, -1, &"trap", RoleRules.rank(journey, "grit"))
			meta["ration_ready"] = RoleRules.rank(journey, "ration") > 0
			meta["return_guard"] = RoleRules.rank(journey, "return_guard") > 0 and tier > 0
			lv.god_state["brutus_breath"] = [1, 2, 2][tier]
		"gambler":
			var st := GamblerTable.state(journey)
			st["book"] = {"streak": [1, 2, 3][tier], "won": 2 + tier, "lost": 1 + tier, "alt": 0, "prev": {}}
			lv.god_state["gambler_last"] = GamblerTable.WON if RoleRules.rank(journey, "lucky") >= RoleRules.rank(journey, "owed") else GamblerTable.LOST
		"tamer":
			for i in [1, 2, 4][tier]:
				journey.item_sources[-100 - i] = {"source": "tame"}
			lv.god_state["tamer_romp_due"] = true
			lv.god_state["tamer_share_due"] = true
		"merchant":
			MerchantRoute.offer(journey)
			var orders: Array = MerchantRoute.state(journey).get("orders", [])
			if orders.is_empty():     # 小地图上挑不出收货点，开不了单；要「手上有单」的牌得有一单
				orders.append({})
			for o: Dictionary in orders:
				o["state"] = MerchantRoute.OPEN
		"gardener":
			GardenerCards.on_eat(journey)
			for id: int in journey.map.node_ids():     # 小地图上没有林地：把别的点都当成没去过的林地（四到六份）
				var spot := journey.map.get_node(id)
				if id != journey.travel.current_id:
					spot.type = &"search"
					spot.content["search_kind"] = "grove"
			if RoleRules.rank(journey, "herbalist") > 0:
				GardenModule.of(journey).remedy = true
		"astrologer":
			if RoleRules.rank(journey, "glimmer") > 0:
				meta["star_glimmer_pending"] = ["battle", "search"]
			if RoleRules.rank(journey, "ward") > 0:
				meta["ward_due"] = true
			if RoleRules.rank(journey, "guide") > 0:
				meta["star_guide"] = {"kind": "core" if tier == 2 else "extract", "stars": 3, "deviation": false}
			if RoleRules.rank(journey, "sequence") > 0:
				AstrologerChart._sequence_state(journey, true)["ready"] = {"orion": 1, "libra": 1}
		"collector":
			journey.exhibit.erase("ledger")
			journey.exhibit.erase("throw_pending")
			preload("res://core/run/roles/collector_wealth.gd").record(journey, -[40, 90, 150][tier], &"shop")
			if RoleRules.rank(journey, "bounty") > 0:
				journey.exhibit["bounty"] = 1 + mini(tier, 1)


func _note(why: String) -> void:
	bad[why] = int(bad.get(why, 0)) + 1
#endregion


#region 打
## 这副牌打得过多强的：每个对手把生命放大到刚好打不赢，倍数的对数取平均
func _power(role: String, build: String, level: int, deck: Array) -> float:
	var journey := _enter(role, build)
	if journey == null:
		return 0.0
	for cid: String in deck:
		_claim(journey, cid)
	_history(journey, level)
	var t0 := Time.get_ticks_usec()
	var spec := journey.compile_player(true)
	RoleRun.of(journey).fight_stake(journey, spec, 1)
	var sum := 0.0
	var n := 0
	var tier: int = foe_level if foe_level > 0 else level
	for id: String in FOES[tier]:
		for s in seeds:
			var foe: CombatantSpec = foes[[tier, id, s]]
			var at: float = clampf(near.get([tier, id, s], -1.5), -4.0, 3.0)     # 从上一次附近找起
			var up := _wins(spec, foe, MINE[level], exp(at), s)
			var step := 0.4
			while absf(at) < 6.0 and _wins(spec, foe, MINE[level], exp(at + (step if up else -step)), s) == up:
				at += step if up else -step
				step *= 2.0
			var lo := at if up else at - step
			var hi := at + step if up else at
			while hi - lo > 0.03:
				var mid := (lo + hi) / 2.0
				if _wins(spec, foe, MINE[level], exp(mid), s):
					lo = mid
				else:
					hi = mid
			near[[tier, id, s]] = (lo + hi) / 2.0
			sum += (lo + hi) / 2.0
			n += 1
	fights[0] += n
	fights[2] += Time.get_ticks_usec() - t0
	fights[1] += last_time / 1000.0 * n
	return sum / n


func _foe(id: String, s: int) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var def := flow.enemies.enemy(StringName(id))
	var content: Dictionary = EnemyPlacer.build_content(def, pool, flow.items, maxi(1, def.strength), rng)["content"]
	return EnemyKit.spec_of(content, flow.enemies, pool, flow.items)


var near := {}
var last_time := 0.0
var fights := [0, 0.0, 0]     # 收场时看一眼平均一场多久


func _wins(mine: CombatantSpec, foe: CombatantSpec, my_scale: float, foe_scale: float, s: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5000 + s
	var keep := [mine.max_hp, foe.max_hp]
	mine.max_hp = keep[0] + StatMath.from_float(HP * (my_scale - 1.0))
	foe.max_hp = int(keep[1] * foe_scale)
	var ctx := BattleContext.create(CombatantRuntime.from_spec(mine, 0), CombatantRuntime.from_spec(foe, 1), rng)
	mine.max_hp = keep[0]
	foe.max_hp = keep[1]
	ctx.overtime = OvertimeRules.or_default(null)
	var res := BattleSim.run_context(ctx, BattleSim.DEFAULT_TIME_LIMIT)
	last_time = float(res.duration) if "duration" in res else 0.0
	return res.winner == 0
#endregion
