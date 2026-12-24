## 一局里玩家这场吃着的「常驻」加成（103 第 6 条）→ [PassiveNote] 列表，开战编译时挂到 [member CombatantSpec.passives]。
##
## 作者定的准则：栏里只放**通用 buff —— 作用对象是角色本身**。所以收：作用于角色本身的信仰级效果（[method FaithPerk.battle_note]）、
## 已激活的套装档位（施加到全部参战道具）、局外 / 一局 buff 的战斗加成、技能 / 难度 / 神坛改的基础属性。
## 105 也收：开战编译带进来的标准轴层数（神坛祈祷的「炽烈」、大地【脚踏实地】/【支柱】的随机增益、自然【枯荣】、开战带 n 层……）——
## 它们种在系统层，战斗里不发 AXIS_SHIFTED，不在这里画就哪儿都看不见（2026-12-04 作者：随机到生命上限、回复也得在栏里）。
## 不收：信物自己的按阶加成（faith_bonuses 只作用于那一件）、包体与邻接（只作用于被圈住的几件，画在棋盘格子上）、
## 只作用于某类道具的信仰效果（附魔几把武器、食物翻倍）。
## 只读 RunState，不改任何东西
class_name BattlePassives
extends RefCounted


## [param input]：这场的编译入参（[method RunState.compile_player] 传）—— 轴层数看 [member CompileInput.axes]（不传只看神坛攒的），
## 再加上神的牌开战给的属性格（[member CompileInput.notes]）
static func of(run: RunState, input: CompileInput = null) -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	if run == null:
		return out
	# --- 信仰：作用于角色本身的信仰级效果（作者 2026-11-30：不分阶，一层）---
	var faith := run.active_faith()
	if faith != null:
		var lines: Array[String] = []
		var altar := AltarModule.of(run)
		for p in (altar.perks() if altar != null else [] as Array[FaithPerk]):
			var d := (p as FaithPerk).battle_note(run)
			if d != "":
				lines.append(d)
		if not lines.is_empty():
			out.append(PassiveNote.make(StringName("faith:" + String(faith.id)), UiText.t("log.faith_line") % Names.of(faith), 1, [], "\n".join(lines)))
	# --- 套装：层数 = 激活的档位数 ---
	var tracker := run.tracker
	if tracker != null and run.item_on(Mod08ItemKeys.SETS):     # MOD-10：与 compile_player 同一许可，关套装不上增益条（计件照旧）
		for set_id in tracker.tracked_ids():
			var tiers := tracker.active_tiers(set_id)
			if tiers.is_empty():
				continue
			var def := tracker.db.get_def(set_id) if tracker.db != null else null
			var mods: Array = []
			var rules: Array[String] = []
			for t in tiers:
				mods.append_array((t as SetTier).mods)
				for r in (t as SetTier).rules:
					rules.append(Glossary.rule_text(r as AbilityRule))
			var name := Names.of(def) if def != null and Names.of(def) != "" else String(set_id)
			out.append(PassiveNote.make(StringName("set:" + String(set_id)), UiText.t("log.set_count") % [name, tracker.count_of(set_id)],
				tiers.size(), mods, "\n".join(rules)))
	# --- 局外 / 一局 buff：有战斗加成的才算 ---
	for d in run.active_buff_defs():
		var buff := d as RunBuffDef
		if buff == null or (buff.mods.is_empty() and buff.rules.is_empty()):
			continue
		var rules2: Array[String] = []
		for r in buff.rules:
			rules2.append(Glossary.rule_text(r as AbilityRule))
		out.append(PassiveNote.make(StringName("run_buff:" + String(buff.id)), Names.of(buff) if Names.of(buff) != "" else String(buff.id),
			1, buff.mods, "\n".join(rules2)))
	# --- 458：吃下的食物（同一种一格，层数 = 几份，悬浮窗写合计与最短还剩几步）---
	var food := FoodModule.of(run)
	if food != null:
		for row in food.rows():
			var fn := PassiveNote.make(StringName("food:" + String(row["id"])), UiText.t("food.note_name") % Names.of(row["def"]),
				int(row["count"]), row["mods"], "\n".join((row["lines"] as Array) + [UiText.t("food.note_left") % int(row["left"])]))
			fn.item = row["def"]
			out.append(fn)
	# --- 技能 / 难度 / 神坛改的基础属性 ---
	var bonus := run.buff_context().stat_bonus.duplicate()
	var mult: Dictionary = run.buff_context().stat_mult     # 149：科技的百分比
	var altar_bonus: Dictionary = AltarModule.of(run).stat_bonus if AltarModule.of(run) != null else {}
	for k in altar_bonus:
		bonus[k] = float(bonus.get(k, 0.0)) + float(altar_bonus[k])
	var god_bonus := run.god_stat_bonus()     # 388：神的牌攒下的
	for k in god_bonus:
		bonus[k] = float(bonus.get(k, 0.0)) + float(god_bonus[k])
	if not bonus.is_empty() or not mult.is_empty():
		var mods2: Array = []
		var mkeys := mult.keys()
		Ids.sort(mkeys)     # 303：属性名是 StringName，sort 按指针
		for k in mkeys:
			if float(mult[k]) != 0.0:
				mods2.append(StatModifier.make(StringName(String(k)), StatModifier.Mode.MULT, float(mult[k])))
		var keys := bonus.keys()
		Ids.sort(keys)
		for k in keys:
			if float(bonus[k]) == 0.0:
				continue
			var m := StatModifier.new()
			m.stat = StringName(String(k))
			m.amount = float(bonus[k])
			mods2.append(m)
		if not mods2.is_empty():
			out.append(PassiveNote.make(&"base_bonus", UiText.t("log.base_bonus"), 1, mods2, UiText.t("log.base_bonus_desc")))
	# --- 105：开战带进来的标准轴层数。层数种在系统层，战斗里不会发 AXIS_SHIFTED，面板也不画，
	# 只有这一格；同一条轴不管几个来源都并成一格（×层数）---
	var axes: Dictionary = {}
	if input != null:
		axes = input.axes
	elif AltarModule.of(run) != null:
		axes = AltarModule.of(run).axes()
	for axis in StatAxes.ORDER:
		var stacks := int(axes.get(axis, 0))
		if stacks == 0:
			continue
		var axis_note := PassiveNote.make(StringName("axis:" + String(axis)), StatAxes.name_of(axis, stacks), absi(stacks), [],
			StatAxes.describe(axis, 0, stacks))
		axis_note.axis_stacks = stacks     # 栏里按符号取轴图标（加速 / 减速）
		out.append(axis_note)
	# --- 神的牌开战给的属性（每张一格）---
	if input != null:
		for n in input.notes:
			if n is PassiveNote:
				out.append(n as PassiveNote)
	out.append_array(RoleRun.of(run).battle_notes(run))     # 478
	# --- 129：负重减益（层数 = 级数）。说清楚为什么出手慢了、耐力少了 ---
	var enc_level := run.battle_load_level()
	if run.encumbrance != null and enc_level < run.encumbrance_level():     # STAR-LINES-02
		out.append(PassiveNote.make(&"star:ABDCA", StarLines.name_of(StarRoad.BALLAST), 1, [], UiText.t("star.ballast_now") % run.encumbrance.name_of(enc_level)))
	if run.encumbrance != null and enc_level > 0:
		out.append(PassiveNote.make(&"encumbrance", UiText.t("log.load_passive") % run.encumbrance.name_of(enc_level), enc_level, [],
			UiText.t("log.load_passive_desc") % [run.carry_weight(), run.carry_capacity(), run.encumbrance.effect_text(enc_level)]))
	return out


## 神的牌开战给的属性记一格：名字是牌名，悬浮窗写 [param mods]（空就不记）
static func card_note(input: CompileInput, lv: LevelModule, card_id: StringName, mods: Array) -> void:
	if input == null or lv == null or mods.is_empty():
		return
	var def := lv.card_def(card_id)
	var name := Names.of(def) if def != null and Names.of(def) != "" else String(card_id)
	input.notes.append(PassiveNote.make(StringName("card:" + String(card_id)), name, 1, mods))
