## 节点内容 → 敌人的棋盘与战斗单位（架构文档 5.10）。
##
## [b]和玩家走同一个 [BattleCompiler]。[/b] 预览里的生命、DPS、件数与真打出来的一致，
## 因为预览拿到的就是 [method spec_of] 编译出来的那份 —— 编译是纯函数。
## 打赢了搜的也是这块棋盘（6.1 的尸体容器），[method board_of] 重建出来直接当容器用。
class_name EnemyKit
extends RefCounted


## 212：魔兽 / 机关的棋盘带这个标记（meta）—— 悬浮窗看到它就写道具的 wild 面
const WILD_META := &"wild"
## FOE-EVEN-01：这块棋盘上每件的伤害乘多少（悬浮窗照它写，数和真打一样）
const HIT_META := &"hit"
## 战前那张棋盘上记着的敌人定义：主武器自己的倍率按它算（BOSS-TUNE-01）
const FOE_META := &"foe"


## 这个点里有没有敌人
static func has_enemy(content: Dictionary) -> bool:
	return content.has("enemy") and String(content["enemy"]) != ""


## 按内容里记的位置与朝向重建棋盘。认不得的道具跳过（内容比道具库老的时候）
## [param find_room] 假 = 写的位置摆不下就不放（[method unplaced_items] 查数据用）
## [param preview] 真 = 只读预览（QA-Enemy-Preview-UID）：实例用 [method ItemInstance.create_preview] 的独立编号，不占正式物品编号。
## 这块棋盘只能拿来读数，不能当战斗、尸体或掉落用
static func board_of(content: Dictionary, items: ItemDatabase, find_room: bool = true, preview: bool = false) -> GridInventory:
	var size_raw: Array = content.get("board", [4, 3])
	var size := Vector2i(int(size_raw[0]), int(size_raw[1]))
	# 084：身上有包就和玩家一样 —— 道具只能在包里（requires_bag），包先摆；老内容（没有包）照旧直接摆
	var entries: Array = []
	var has_bag := false
	for raw in entries_of(content):
		var entry := raw as Dictionary
		var def := items.get_def(StringName(String(entry.get("id", ""))))
		if def == null:
			continue
		entries.append([def, entry])
		if def.is_bag:
			has_bag = true
	# 包先、写了位置的先（165：没写位置的 —— 还没摆过的预设内容 —— 最后自己找空位）
	var rank := func(pair: Array) -> int:
		return (0 if (pair[0] as ItemDef).is_bag else 2) + (0 if (pair[1] as Dictionary).has("at") else 1)
	var order: Array = []
	for r in 4:
		for pair in entries:
			if rank.call(pair) == r:
				order.append(pair)
	var board := GridInventory.new(size, 0, has_bag)
	if bool(content.get("wild", false)):
		board.set_meta(WILD_META, true)
	var seq := 0
	for pair in order:
		var entry: Dictionary = pair[1]
		var def := IceTwin.def_of(MimicWeapon.def_of(pair[0], entry, items), entry, items)     # ELITE-01：仿剑客学来的那把；FORD-BOSS-03：照来的翻一面
		seq += 1
		var inst := ItemInstance.create_preview(def, int(entry.get("rot", 0)), seq) if preview else ItemInstance.create(def, int(entry.get("rot", 0)))
		CrystalRoll.restore(inst, entry)     # 246 补充二：魔晶石剩几次跟着内容
		inst.set_quality(int(entry.get(ItemInstance.QUALITY_KEY, 0)))     # 360 第二批：A8 起敌人武器带品质
		IceTwin.dress(inst, entry)     # FORD-BOSS-03
		if not entry.has("at"):
			if not board.try_add(inst):
				push_warning("敌人的道具摆不下：%s（棋盘 %s）" % [def.id, size])
			continue
		var at: Array = entry["at"]
		if not board.place(inst, Vector2i(int(at[0]), int(at[1])), int(entry.get("rot", 0))):
			# 作者 2026-10-12：敌人只该掉自己身上的东西 —— 写的位置摆不下（旧存档记着改形状之前的位置：143 把短剑改成 T 形），
			# 自己找个空位放；还放不下才说一声（[method unplaced_items] 给测试查）
			if not find_room or not board.try_add(inst):
				push_warning("敌人的道具摆不下：%s @ %s（棋盘 %s）" % [def.id, at, size])
	return board


## 内容里的全部件：`items` 加上还没摆过的 `groups`（165：预设图的组，开局时 [method EnemyPlacer.arrange] 会把它们展开进 items）
static func entries_of(content: Dictionary) -> Array:
	var out: Array = []
	for raw in content.get("items", []):
		if raw is Dictionary:
			out.append(raw)
	for g in content.get("groups", []):
		for raw in g:
			if raw is Dictionary:
				var e := (raw as Dictionary).duplicate()
				e.erase("at")     # 组内的 at 是相对锚点的，不是棋盘上的格
				e.erase("rot")
				out.append(e)
	return out


## 作者 2026-10-12：这份节点内容里**照写的位置**摆不下的道具 id（预设图的测试逐个敌人查；游戏里会自己找空位，数据还是该写对）
static func unplaced_items(content: Dictionary, items: ItemDatabase) -> Array[StringName]:
	var board := board_of(content, items, false, true)
	var placed := {}
	for inst in board.items():
		placed[(inst as ItemInstance).def.id] = int(placed.get((inst as ItemInstance).def.id, 0)) + 1
	var out: Array[StringName] = []
	for raw in entries_of(content):
		var id := StringName(String((raw as Dictionary).get("id", "")))
		if items.get_def(id) == null:
			continue
		if int(placed.get(id, 0)) > 0:
			placed[id] = int(placed[id]) - 1
		else:
			out.append(id)
	return out


## 基线：默认值 → 敌人自己的覆盖 → 档位倍率 → 节点内容的覆盖（`content.base_stats`，084：预设图里写死的教程敌人自己定数，不跟全局敌人数值一起涨）
static func baseline_of(def: EnemyDef, tier: StrengthTier, content: Dictionary = {}) -> CombatantBaseline:
	var b := CombatantBaseline.default_baseline()
	if def != null:
		for key in def.base_stats:
			b.base_stats[String(key)] = float(def.base_stats[key])
	if tier != null:
		for key in tier.stat_scale:
			var k := String(key)
			b.base_stats[k] = b.value_of(StringName(k), 0.0) * float(tier.stat_scale[key])
	var over = content.get("base_stats", null)
	if over is Dictionary:
		for key in over:
			var k := String(key)
			# 旧存档里的节点内容：armor 是 153 之前的固定减伤（新世界里 base_stats 不会有 armor，护甲只认 max_armor），
			# max_shield 是补充一之前的护盾
			if k == "armor":
				k = String(BattleStats.BLOCK)
			elif k == "max_shield":
				k = String(BattleStats.MAX_ARMOR)
			b.base_stats[k] = float(over[key])
	return b


## FOE-EVEN-01：这一名自己的伤害倍数。写死了数的教程敌人不跟着变（同 [method baseline_of]）
static func own_hit(def: EnemyDef, content: Dictionary) -> float:
	return def.damage_scale if def != null and not content.has("base_stats") else 1.0


## 编译成战斗单位。敌人定义找不到时返回 null
## [param preview] 真 = 只读读数（浮窗、摘要）：棋盘走 [method board_of] 的预览编号，编译与修正完全照旧
static func spec_of(content: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase, preview: bool = false) -> CombatantSpec:
	var def := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	if def == null:
		return null
	var tier := pool.tier_of(int(content.get("strength", 0))) if pool != null else null
	var inp := CompileInput.of(baseline_of(def, tier, content))
	var twin := def.id == IceTwin.ENEMY     # FORD-BOSS-03：手里是玩家那几件，用平常那一面；它不奉神
	inp.wild = def.is_wild() and not twin     # 212：魔兽 / 机关用道具的 wild 面
	inp.immune_buffs = def.immune_buffs     # 210
	inp.halved_buffs = def.halved_buffs     # AILMENT-01
	inp.element_body = def.element_body     # 426
	inp.element_body_taken = def.element_body_taken
	inp.only_damage_type = StringName(String(content.get(JimiePath.ONLY_KEY, "")))     # 281：寂灭的试炼
	inp.terrain = Terrain.of(content)     # TERRAIN-01
	var board := board_of(content, items, true, preview)
	inp.faith = FaithState.assembled_tag(board) if not twin else &""     # 信仰重构 A：敌人信谁由组装结果定（一个敌人只信一个神），不看置入先后
	var spec := BattleCompiler.compile(board, inp)
	if twin:
		IceTwin.weaken(spec)
	scale_hp(spec, content)
	scale_stamina(spec, content)
	scale_damage(spec, content, own_hit(def, content))
	scale_main_damage(spec, def)
	scale_speed(spec, content)
	apply_traits(spec, def, content)
	apply_reinforce(spec, content)
	EliteOrigin.configure(spec, content)     # ELITE-MOD-01
	GuardianReserve.configure_spec(spec, content)
	if def.id == &"mycelium_mother":     # MAP04-C
		spec.mother_revive = true
	elif def.id == &"counterweight_colossus":
		spec.colossus = true
	elif def.id == &"white_elk":     # MAP05-D
		for it: CompiledItem in spec.items:
			if it.def_id == &"elk_king_antler":
				spec.elk_antler = it.source_uid
				break
	elif def.id == &"frost_crown":
		spec.frost_crown = true
	elif def.id == BranchSnare.BOSS:     # MAP06-D
		spec.snares = true
	elif def.id == HiveSwarm.BOSS:
		spec.hive_sting = StatMath.from_float(HiveSwarm.STING * float(content.get(DMG_MULT, 1.0)))
	if def.id == &"pendulum_foreman" and pool != null and pool.id == &"clockwork":
		spec.pendulum_cut = int(content.get("pendulum_cut", 0))
		spec.pendulum_reverse = _pendulum_reverse_of(content)
	if def.id == &"grand_magus" and pool != null and pool.id == &"standard_ruins" and MagusLamp.active(content):
		spec.magus_mirror = true
		spec.magus_short = content.get("lamp_used") is bool and content.lamp_used
	if content.get("clock_vent_active") is bool and content.clock_vent_active and def.id == &"great_clock" and pool != null and pool.id == &"clockwork":
		spec.clock_vent_valves = ClockVent.valid_valve_uids(spec)
		if not spec.clock_vent_valves.is_empty():
			spec.clock_vent_vented = ClockVent.vented_in_content(content)
	spec.trick = def.trick     # HUNTER-02
	if def.id == MissingHour.BOSS:
		spec.trick_value = MissingHour.start_of(int(content.get(MissingHour.KEY, 0)))     # HOUR-BOSS-03：少掉的是哪一段
	if twin:
		IceTwin.arm(spec, board)
	FoeVariant.configure(spec, content, def.id, items)     # FOE-VARIANT-01
	if def.id == ThunderFall.BOSS:
		spec.thunder_damage = ThunderFall.damage_of(spec)
	elif def.id == FeatherSnatch.BOSS:     # RIDGE-BOSS-02
		spec.snatcher = true
	elif def.id == BeatClash.ENEMY:     # ELITE-01
		spec.beat = true
	elif def.id == OreCarts.ENEMY:
		spec.ore_cart = StatMath.from_float(OreCarts.FIRST * float(content.get(DMG_MULT, 1.0)))
	elif def.id == MimicWeapon.ENEMY:
		spec.mimic = true
		spec.mimic_of = MimicWeapon.learned_in(content, items)
	elif def.id == TollKeeper.ENEMY:     # ELITE-02
		spec.toll = int(content.get(TollKeeper.KEY, 0))
	return spec


## 校时台只允许写布尔真值；缺省与非法值都保持正摆。
static func _pendulum_reverse_of(content: Dictionary) -> bool:
	var reverse: Variant = content.get("pendulum_reverse", false)
	if typeof(reverse) == TYPE_BOOL:
		return reverse == true
	return false


## 360 A12：守卫还活着，首领带着增援 —— 那份一局的 buff 的战斗规则并到首领身上（和套装规则同一条路）。打赢守卫时内容里的这一条就撤了
const REINFORCE_KEY := "reinforce"


## NIGHT-02：这一场临时多带的本事（一局 buff 的 id），和自带的走同一条路
const TRAITS_KEY := "extra_traits"


## HOUR-ENEMY-01：自带的本事（[member EnemyDef.traits]）—— 规则并到单位上，名字与说明进特殊能力和 buff 栏
static func apply_traits(spec: CombatantSpec, def: EnemyDef, content: Dictionary = {}) -> void:
	if spec == null or def == null:
		return
	for id: Variant in Array(def.traits) + (content.get(TRAITS_KEY, []) as Array):
		var buff := reinforce_buff({"buff": String(id)})
		if buff != null:
			spec.set_rules.append_array(buff.rules)
			var told := BrazierFire.note(buff)     # ELITE-02：几条规则合起来才是一件事
			spec.passives.append(PassiveNote.make(buff.id, Names.of(buff), 1, [], told if told != "" else buff.summary()))


static func apply_reinforce(spec: CombatantSpec, content: Dictionary) -> void:
	var r: Variant = content.get(REINFORCE_KEY, null)
	if spec == null or not (r is Dictionary):
		return
	var def := reinforce_buff(r as Dictionary)
	if def != null:
		spec.set_rules.append_array(def.rules)


static func reinforce_buff(r: Dictionary) -> RunBuffDef:
	var id := String(r.get("buff", ""))
	var path := ContentPaths.asset_file("run_buffs", id) if id != "" else ""
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as RunBuffDef


## 320（十档进阶 A1 / A5）：节点内容带的最大生命倍率 —— 编译完（道具加的生命也在内）乘一次。写的是最终值，重复写不会叠
const HP_MULT := "hp_mult"


## 给一份敌人内容写上倍率（只写有敌人的；1 就不写）
static func stamp_hp(content: Dictionary, k: float) -> void:
	if k > 0.0 and k != 1.0 and has_enemy(content):
		content[HP_MULT] = k


## 454：进阶难度的敌人耐力倍率 —— 耐力上限与耐力回复一起乘（报告 390：只加生命不加耐力，敌人先把耐力打空）。写的是最终值，重复写不叠
const STAMINA_MULT := "stamina_mult"


static func stamp_stamina(content: Dictionary, k: float) -> void:
	if k > 0.0 and k != 1.0 and has_enemy(content):
		content[STAMINA_MULT] = k


static func scale_stamina(spec: CombatantSpec, content: Dictionary) -> void:
	var k := float(content.get(STAMINA_MULT, 1.0))
	if spec == null or spec.baseline == null or k <= 0.0 or k == 1.0:
		return
	var f := StatMath.from_float(k)
	for stat in [BattleStats.MAX_STAMINA, BattleStats.REGEN_STAMINA]:
		if spec.baseline.has(stat):
			var v := spec.baseline.ensure(stat)
			v.base = StatMath.mul(v.base, f)
			v.flat = StatMath.mul(v.flat, f)


## 320 A8：直接攻击伤害倍率（只有猎手用）
const DMG_MULT := "dmg_mult"


static func stamp_damage(content: Dictionary, k: float) -> void:
	if k > 0.0 and k != 1.0 and has_enemy(content):
		content[DMG_MULT] = k


## 每件道具属性里的 damage（武器那一下的伤害）整体乘倍率：基础与加算都乘，乘算不动，所以终值正好 × 倍率；
## 法杖 / 弓轮读的晶石、箭加的那份伤害也乘（[member CompiledItem.loaded]）。流血层数、反伤、固定附伤、箭的真实伤害不变
static func scale_damage(spec: CombatantSpec, content: Dictionary, own := 1.0) -> void:
	var k := float(content.get(DMG_MULT, 1.0)) * own
	if spec == null or k <= 0.0 or k == 1.0:
		return
	var f := StatMath.from_float(k)
	for it in spec.items:
		_scale_item_damage(it, f)


static func _scale_item_damage(it: CompiledItem, f: int) -> void:
	if it.stats != null and it.stats.has(&"damage"):
		var v := it.stats.ensure(&"damage")
		v.base = StatMath.mul(v.base, f)
		v.flat = StatMath.mul(v.flat, f)
	for entry in it.loaded:
		entry["damage"] = StatMath.mul(int(entry.get("damage", 0)), f)


## BOSS-TUNE-01：主武器在这名敌人手里的伤害倍率（[member EnemyDef.main_damage]），和难度的倍率相乘
static func scale_main_damage(spec: CombatantSpec, def: EnemyDef) -> void:
	if def.main_damage == 1.0 or def.signature.is_empty():
		return
	var f := StatMath.from_float(def.main_damage)
	for it in spec.items:
		if it.def_id == def.signature[0]:
			_scale_item_damage(it, f)


## 360 A6：首领加速 —— 速度倍率（每件的触发速度 haste 与耐力回复一起乘，等于行动间隔除以它）。写的是最终值，1 不写
const SPEED_MULT := "speed_mult"


static func stamp_speed(content: Dictionary, k: float) -> void:
	if k > 0.0 and k != 1.0 and has_enemy(content):
		content[SPEED_MULT] = k


static func scale_speed(spec: CombatantSpec, content: Dictionary) -> void:
	speed_by(spec, float(content.get(SPEED_MULT, 1.0)), true)


## 每件的触发速度乘 [param k]；[param regen] 真 = 耐力回复也乘
static func speed_by(spec: CombatantSpec, k: float, regen: bool) -> void:
	if spec == null or k <= 0.0 or k == 1.0:
		return
	var f := StatMath.from_float(k)
	for it in spec.items:
		if it.stats != null and it.stats.has(BattleStats.HASTE):
			var v := it.stats.ensure(BattleStats.HASTE)
			v.base = StatMath.mul(v.base, f)
			v.flat = StatMath.mul(v.flat, f)
	if regen and spec.baseline != null and spec.baseline.has(BattleStats.REGEN_STAMINA):
		var r := spec.baseline.ensure(BattleStats.REGEN_STAMINA)
		r.base = StatMath.mul(r.base, f)
		r.flat = StatMath.mul(r.flat, f)


static func scale_hp(spec: CombatantSpec, content: Dictionary) -> void:
	var k := float(content.get(HP_MULT, 1.0))
	if spec != null and k > 0.0 and k != 1.0:
		spec.max_hp = roundi(float(spec.max_hp) * k)


## 360 A10：名牌上的名字 —— 强化版首领的内容里写了 `title`（别的语言 `titles`）就用它，否则用敌人定义的名字。
## ELITE-MOD-01：精英的来头写在最前面，[param rank] = 夹在中间的品阶（[method EnemyRank.prefix]）
static func title_of(content: Dictionary, def: EnemyDef, rank: String = "") -> String:
	var head := EliteOrigin.prefix(content) + rank
	if String(content.get("title", "")) != "":
		var titles: Variant = content.get("titles", {})
		return head + Names.pick(titles as Dictionary if titles is Dictionary else {}, String(content["title"]))
	return head + Names.of(def) if def != null else ""


## 一行给人看的摘要：名字、生命、几件、都是什么（2026-10-17：档位、流派键、DPS 是内部读数，不给玩家看）
static func summary(content: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> String:
	var def := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	if def == null:
		return ""
	var spec := spec_of(content, enemies, pool, items, true)     # QA-Enemy-Preview-UID：只读，不占正式编号
	var names: Array[String] = []
	var carried := 0
	for raw in content.get("items", []):
		if bool((raw as Dictionary).get("carried", false)):
			carried += 1
		var idef := items.get_def(StringName(String((raw as Dictionary).get("id", ""))))
		names.append(Names.of(idef) if idef != null else String((raw as Dictionary).get("id", "?")))
	var line := UiText.tn("enemy.summary", names.size()) % [title_of(content, def), spec.max_hp_int(), names.size(), UiText.t("hud.buff_sep").join(names)]
	# 126：身上带的非战斗道具（必掉）
	if carried > 0:
		line += UiText.t("enemy.carried") % carried
	var reserve_line: String = GuardianReserve.display_text(spec, content)
	if reserve_line != "":
		line += "\n" + reserve_line
	if content.has(FoeVariant.KEY) and FoeTrick.intel(spec) != "":     # FOE-VARIANT-01
		line += "\n" + FoeTrick.intel(spec)
	var origin := EliteOrigin.intel(content)     # ELITE-MOD-01
	if origin != "":
		line += "\n" + origin
	return line
