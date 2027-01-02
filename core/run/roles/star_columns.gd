## ASTRO-MORE-01（docs/plans/2026-12-17-astrologer-mutations.md「列宿」）：占星师的两张牌 —— 借星、合相。
## 都是开战编译时从棋盘上现算，不存东西；所以改信就停、恢复无信接着算，读档和预览也是同一个结果。
##
## 道具算什么元素、线怎么读，照现在的星轨规则（[code]star_items.gd[/code]、[code]star_grid.gd[/code]）；折着的、封着的不算
class_name StarColumns
extends RefCounted

const Grid := preload("res://core/run/star_grid.gd")
const Items := preload("res://core/inventory/star_items.gd")
const Rules := preload("res://core/run/role_rules.gd")

const BORROW := &"card_astrologer_borrow"
const JOIN := &"card_astrologer_join"
const LETTERS := "ABCD"

## 借星：四种开战增益（百分之几）
const EARTH_ARMOR := 5
const WATER_HEAL := 25
const FIRE_HIT := 30
const WIND_WAIT := 25
## 合相：中间件主属性加几成；三件同线时第一次发动多结算几成
const JOIN_MAIN := 20
const JOIN_MORE := 50
## 药的主属性：回多少生命（写在规则里，不是一项属性）
const HEAL := &"heal"


static func has(run: RunState, id: StringName) -> bool:
	return run != null and run.board != null and run.character_id == &"astrologer" \
		and Rules.rank(run, String(id).trim_prefix("card_astrologer_")) > 0


## 天生就会看星轨，不用先摆成一次（STAR-READ-01）
static func reads(run: RunState) -> bool:
	return run.character_id == &"astrologer"


#region 元素
## 这件道具的元素（A 地、B 水、C 火、D 风）；没有 = 空
static func letter_of(run: RunState, it: ItemInstance, reading: int = Items.NOW) -> String:
	if it == null or it.def == null or it.def.is_bag or _shut(run, it):
		return ""
	return Items.letter_of(it.def, it.rotation, Items.LISTED, reading)


## 棋盘上折着的、封着的（uid → true），读线时跳过
static func shut_uids(run: RunState) -> Dictionary:
	var out := {}
	for it: ItemInstance in run.board.items():
		if _shut(run, it):
			out[it.uid] = true
	return out


static func _shut(run: RunState, it: ItemInstance) -> bool:
	var safe := SafeModule.of(run)
	return FoldedGoods.held(it) or (safe != null and safe.is_sealed(it.uid))


static func element_name(letter: String) -> String:
	return UiText.t("kit.star_" + letter)
#endregion


#region 盘和线
## 带着的星轨盘：占星师的星轨仪在前，随身的经尺在后，事件里拿到的排最后
static func plates(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var own := Rules.bag(run, &"star_ruler")
	if own != null:
		out.append(own)
	var loan := run.board.get_item(run.star_core.active_uid) if run.star_core.borrowed_uid > 0 and run.star_core.borrowed_uid == run.star_core.active_uid else null
	if run.star_core.lent(loan):
		out.append(loan)
	var found := run.star_core.found_plate(run)
	if found != null:
		out.append(found)
	return out


## 分光镜改过属性的晶石（两块盘都认）：uid → [第几条线, 字母]；读线时传给 [code]star_grid.gd[/code]
static func prism(run: RunState) -> Dictionary:
	var kits := KitModule.of(run)
	return kits.tools.prism_map() if kits != null and not kits.paused else {}


## 盘上的每条线：按顺序的棋盘格
static func lines(run: RunState, plate: ItemInstance) -> Array:
	var out: Array = []
	for lane: Array in Grid.lanes_of(String(run.star_core.models.get(plate.def.id, "ruler"))):
		out.append(lane.map(func(c: Vector2i) -> Vector2i: return plate.origin + plate.def.shape.transform_point(c, plate.rotation)))
	return out


## 真在这块盘里、压着这条线的道具
static func _on_line(board: GridInventory, plate: ItemInstance, cells: Array) -> Dictionary:
	var out := {}
	for c: Vector2i in cells:
		var uid := board.cell_uid(c)
		if uid > 0 and board.bag_of(uid) == plate.uid:
			out[uid] = true
	return out
#endregion


#region 借星
## 借到哪一件：{uid, letter, plate, line}；plate = 0：盘外没有能借的，读的是棋盘上第一件，只给增益。空 = 休眠
static func borrowed(run: RunState) -> Dictionary:
	var board := run.battle_board()
	for reading: int in [Items.GAPPED, Items.NOW]:     # 以前就借得到的先借，接在别的线上的不会被抢走
		for plate in plates(run):
			var all := lines(run, plate)
			for i in all.size():
				var cells: Array = all[i]
				var uid := board.cell_uid(cells[-1] + (cells[-1] - cells[-2]))
				if uid <= 0 or _on_line(board, plate, cells).has(uid):
					continue
				var letter := letter_of(run, board.get_item(uid), reading)
				if letter != "":
					return {"uid": uid, "letter": letter, "plate": plate.uid, "line": i}
	var first := {}
	var best := Vector2i.ZERO
	for it: ItemInstance in board.items():
		var letter := letter_of(run, it)
		if letter == "":
			continue
		for local: Vector2i in it.cells():
			var at := it.origin + local
			if first.is_empty() or at.y < best.y or (at.y == best.y and at.x < best.x):
				best = at
				first = {"uid": it.uid, "letter": letter, "plate": 0, "line": 0}
	return first


## 借来的那一件接在这块盘哪条线的后面：[第几条, uid, 字母, [照每种旧认法的字母]]；没有 = 空。星轨配方读线时用
static func tail(run: RunState, plate_uid: int) -> Array:
	if not has(run, BORROW):
		return []
	var got := borrowed(run)
	if got.is_empty() or int(got["plate"]) != plate_uid:
		return []
	var it := run.battle_board().get_item(int(got["uid"]))
	return [got["line"], got["uid"], got["letter"], Grid.OLD.map(func(reading: int) -> String: return Items.letter_of(it.def, it.rotation, Items.LISTED, reading))]


static func _give_borrow(run: RunState, spec: CombatantSpec) -> void:
	match String(borrowed(run).get("letter", "")):
		"A":
			spec.baseline.ensure(BattleStats.MAX_ARMOR).base += StatMath.mul(spec.max_hp, StatMath.from_percent(EARTH_ARMOR))
		"B":
			AstrologerBattle.of(spec).first_heal = WATER_HEAL
		"C":
			var amp := DamageAmp.make(BORROW, FIRE_HIT, DamageAmp.When.ALWAYS, DamageAmp.At.CONFIRMED)
			amp.once = true
			amp.shared = true
			amp.auto_only = true
			spec.amps.append(amp)
		"D":
			AstrologerBattle.of(spec).guide_haste += WIND_WAIT     # 和引星、拾光相加
#endregion


#region 合相
## 每件够格的中间件一行：{uid, stat, line（三件都在同一条星轨上）}，uid 升序
static func joined(run: RunState) -> Array[Dictionary]:
	var board := run.battle_board()
	var letters := {}
	for it: ItemInstance in board.items():
		var letter := letter_of(run, it)
		if letter != "":
			letters[it.uid] = letter
	var on_lines: Array[Dictionary] = []
	for plate in plates(run):
		for cells: Array in lines(run, plate):
			on_lines.append(_on_line(board, plate, cells))
	var uids := letters.keys()
	uids.sort()
	var out: Array[Dictionary] = []
	for uid: int in uids:
		var stat := main_of(board.get_item(uid).def)
		if stat == &"":
			continue
		var pairs := _across(board, board.get_item(uid)).filter(func(p: Array) -> bool:
			return letters.has(p[0]) and letters.has(p[1]) and letters[p[0]] != letters[p[1]] \
				and letters[p[0]] != letters[uid] and letters[p[1]] != letters[uid])
		if not pairs.is_empty():
			var in_line := pairs.any(func(p: Array) -> bool:
				return on_lines.any(func(on: Dictionary) -> bool: return on.has(uid) and on.has(p[0]) and on.has(p[1])))
			out.append({"uid": uid, "stat": stat, "line": in_line})
	return out


## 一条直线上夹着这件的两个邻居：每一行、每一列各看一次，两头都要紧贴着
static func _across(board: GridInventory, it: ItemInstance) -> Array:
	var out: Array = []
	for local: Vector2i in it.cells():
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var at := it.origin + local
			var before := board.cell_uid(at - step)
			if before <= 0 or before == it.uid:
				continue
			while board.cell_uid(at) == it.uid:
				at += step
			if board.cell_uid(at) > 0:
				out.append([before, board.cell_uid(at)])
	return out


## 这件能加的主属性：伤害、格挡、护甲，或药回的生命；没有 = 空（磨刀石、纱布这类）
static func main_of(def: ItemDef) -> StringName:
	if def.combat == null:
		return &""
	var stat := ItemAffixes.main_stat(def)
	if ItemAffixes.STATS.has(stat):
		return ItemAffixes.STATS[stat]
	for rule in def.combat.rules:
		if rule.effects.any(_heals):
			return HEAL
	return &""


static func _heals(e: CombatEffect) -> bool:
	var heal := e as ChangeResource
	return heal != null and heal.resource_key == BattleStats.RES_HP and heal.amount > 0.0 and heal.amount_stat == &""


static func _give_join(run: RunState, spec: CombatantSpec) -> void:
	var first_hits := {}
	for row in joined(run):
		var item := spec.item_of(int(row["uid"]))
		if item == null:
			continue
		match row["stat"]:
			HEAL:
				item.rules = _healing_more(item.rules, bool(row["line"]))
				if row["line"]:
					AstrologerBattle.of(spec)
			BattleStats.BLOCK:     # 305：格挡只加整数，不乘
				var points := maxi(1, roundi(StatMath.to_float(item.stats.total_of(BattleStats.BLOCK)) * JOIN_MAIN / 100.0))
				StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, points).apply_to(item.stats)
			_:
				StatModifier.make(row["stat"], StatModifier.Mode.MULT, JOIN_MAIN).apply_to(item.stats)
				if row["line"] and row["stat"] == BattleStats.DAMAGE:
					first_hits[item.source_uid] = JOIN_MORE
	if not first_hits.is_empty():
		var amp := DamageAmp.for_items(JOIN, first_hits, DamageAmp.At.CONFIRMED)
		amp.once = true
		spec.amps.append(amp)


## 回生命的那几条改副本，道具定义不碰
static func _healing_more(rules: Array[AbilityRule], in_line: bool) -> Array[AbilityRule]:
	var out: Array[AbilityRule] = []
	for rule in rules:
		if not rule.effects.any(_heals):
			out.append(rule)
			continue
		var copy := rule.duplicate(false) as AbilityRule
		var effects: Array[CombatEffect] = []
		for e in rule.effects:
			if not _heals(e):
				effects.append(e)
				continue
			var heal := (e as ChangeResource).duplicate(false) as ChangeResource
			heal.amount = roundf(heal.amount * (100 + JOIN_MAIN) / 100.0)
			effects.append(FirstHealMore.wrap(heal, JOIN_MORE) if in_line else heal)
		copy.effects = effects
		out.append(copy)
	return out
#endregion


static func compile(run: RunState, spec: CombatantSpec) -> void:
	if has(run, BORROW):
		_give_borrow(run, spec)
	if has(run, JOIN):
		_give_join(run, spec)


#region 给玩家看的
## 牌面后面、增益栏里都写这一句：现在借到哪件、哪件吃到合相，或者还差什么
static func now_text(run: RunState, id: StringName) -> String:
	if run == null or run.board == null:
		return ""
	match id:
		BORROW:
			var got := borrowed(run)
			if got.is_empty():
				return UiText.t("astro.borrow_none")
			return UiText.t("astro.borrow_out" if int(got["plate"]) > 0 else "astro.borrow_in") % [
				Names.of_item(run.board.get_item(int(got["uid"]))), element_name(got["letter"]), UiText.t("astro.gain_" + String(got["letter"]))]
		JOIN:
			var rows := joined(run)
			if rows.is_empty():
				return _missing(run)
			var kinds := {}     # 加成一样的写在一起，同名的写件数：不一件重复一遍
			for row in rows:
				var key := "astro.join_line" if row["line"] and row["stat"] in [HEAL, BattleStats.DAMAGE] else "astro.join_one"
				var names: Dictionary = kinds.get_or_add(key, {})
				var said := UiText.t("astro.join_name") % Names.of_item(run.board.get_item(int(row["uid"])))
				names[said] = int(names.get(said, 0)) + 1
			var parts: Array[String] = []
			for key: String in kinds:
				var list: Array[String] = []
				for said: String in kinds[key]:
					list.append(said if kinds[key][said] == 1 else "%s×%d" % [said, kinds[key][said]])
				parts.append(UiText.t(key) % UiText.t("astro.join_names").join(list))
			return "\n".join(parts)
	return ""


## 不成时写差在哪：颜色不够三种，或者颜色够了没排成
static func _missing(run: RunState) -> String:
	var seen := {}
	for it: ItemInstance in run.board.items():
		seen[letter_of(run, it)] = true
	var lack: Array[String] = []
	for letter in LETTERS:
		if not seen.has(letter):
			lack.append(element_name(letter))
	if lack.size() > 1:
		return UiText.t("astro.join_lack") % UiText.t("astro.name_sep").join(lack)
	return UiText.t("astro.join_apart")


static func notes(run: RunState) -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	for id: StringName in [BORROW, JOIN]:
		if has(run, id):
			var def: RunBuffDef = run.buff_defs.get(id, null)
			out.append(PassiveNote.make(StringName("run_buff:" + String(id)), Names.of(def) if def != null else String(id), 1, [], now_text(run, id)))
	return out
#endregion
