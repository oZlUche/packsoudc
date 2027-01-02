## UNIQUE-01：四件打破规则的装备（设计稿 docs/plans/2026-12-23-rule-breakers.md）。每件只打破一条，同名多带一件没有第二份效果。
##
## - 断弦：增益槽上的武器自主出手而耐力不足，差的部分改扣生命（[ResourceCost]）
## - 搭桥镜：贴着它的道具彼此都算相邻（[method BattleCompiler._lit_neighbors]）
## - 空心环：正中那一格里的道具，每次发动结算两次（[method RuleEngine._settle]）
## - 逆秤：超重不减耐力回复；开战负重每超出额定 10%，自己的直接伤害 +3%（[DamageAmp]）
##
## UNIQUE-02（docs/plans/2026-12-23-rule-breakers-2.md）再来四件：
## - 空白铭牌：摆法条件数材质时它算任何一种（[method stands_in]、星轨 `star_match.gd`、展柜组合 `collector_catalog.gd`），一条里只顶一件
## - 迟到扣：增益槽上的武器前 4 秒不出手，到点一口气打完（[LateClasp]）
## - 反面镜：每 4 秒一次，对手给你的下一个减益改由对手得到（[method turn]）
## - 借命灯：每场一次，生命归零后再打 5 秒（[method borrow]）
##
## HULK-BOSS-03 泡过水的谱子：武器自己到点、耐力不够，耗耐改成一半照样出手，伤害也减半（[method thins]）；断弦、竭力付得起时先走它们
## FUSE-01（docs/plans/2026-12-24-two-become-one.md）的对镜：反面镜那条照旧，再给紧挨着它的两件东西搭桥（[method twin_pair]）
##
## 摆法在编译那一刻读成 [member CombatantSpec.breakers]，战斗里不回看背包
class_name RuleBreakers
extends RefCounted

const STRING := &"snapped_string"
const MIRROR := &"bridge_mirror"
const RING := &"hollow_ring"
const SCALE := &"false_scale"
const BLANK := &"blank_tag"
const CLASP := &"late_clasp"
const TURNED := &"turned_mirror"
const FLAME := &"borrowed_flame"
const NOTE := &"drowned_note"
const TWIN := &"twin_mirror"
const IDS: Array[StringName] = [STRING, MIRROR, RING, SCALE, BLANK, CLASP, TURNED, FLAME, NOTE, TWIN]

## 靠增益槽管着武器的那两件
const ON_WEAPONS: Array[StringName] = [STRING, CLASP]

## [member CombatantSpec.breakers] 的键
const SNAPPED := "snapped"     # {武器 uid: true}
const HOLLOW := "hollow"       # 环心那件的 uid
const HEAVY := "heavy_pct"     # 直接伤害加百分之几
const CLASPED := "clasped"     # {武器 uid: true}
const TURN := "turn_at"        # 反面镜下一次就绪的时刻
const TURNER := "turned_by"    # 不是反面镜转的时候，是哪件
const BORROW := "borrow"       # 借命灯这一场还没用

const NOTED := "noted"         # 带着泡过水的谱子

## 泡过水的谱子：耗耐和伤害各剩百分之几
const THIN_PCT := 50
const TURN_EVERY := 4 * StatMath.ONE
const BORROW_FOR := 5 * StatMath.ONE

const HEAVY_STEP_PCT := 3
const RING_CENTER := Vector2i(1, 1)
## 授勋位、伙伴格是指定的位置，搭桥镜不替它们搭桥
const FIXED_SEATS: Array[StringName] = [&"legion_phalera"]
const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


#region 摆法
## 棋盘上起作用的那一件（同名取 uid 最小的）；不参战、当展品摆着的不算
static func active(board: GridInventory, id: StringName) -> ItemInstance:
	var best: ItemInstance = null
	if board == null:
		return best
	for it: ItemInstance in board.items():
		if it.def == null or it.def.id != id or it.is_benched() or Showcase.shown(board, it):
			continue
		if best == null or it.uid < best.uid:
			best = it
	return best


## 和 [param inst] 有边相贴的道具 uid，升序（包不算）
static func touching(board: GridInventory, inst: ItemInstance) -> Array[int]:
	return _around(board, _cells_of(inst.def, inst.rotation, inst.origin), inst.uid) if inst != null else ([] as Array[int])


static func _cells_of(def: ItemDef, rot: int, origin: Vector2i) -> Dictionary:
	var out := {}
	for c in def.cells_rotated(rot):
		out[origin + c] = true
	return out


static func _around(board: GridInventory, mine: Dictionary, self_uid: int) -> Array[int]:
	var out: Array[int] = []
	for c: Vector2i in mine:
		for d in DIRS:
			var uid := board.cell_uid(c + d) if not mine.has(c + d) else GridInventory.EMPTY_UID
			if uid > GridInventory.EMPTY_UID and uid != self_uid and not out.has(uid):
				out.append(uid)
	out.sort()
	return out


## 和 [param uid] 算相邻、其实没有挨着的道具：搭桥镜连上的，加上园丁【连根】贴着同一丛作物的
static func peers(board: GridInventory, uid: int) -> Array[int]:
	var out := mirror_peers(board, uid)
	for other: int in (board.garden_view().get("peers", {}) as Dictionary).get(uid, []):
		if not out.has(other):
			out.append(other)
	return out


## 因为搭桥镜、对镜而和 [param uid] 算相邻的道具；它没贴着镜子就是空。镜子自己不传
static func mirror_peers(board: GridInventory, uid: int) -> Array[int]:
	var out: Array[int] = []
	var mirror := active(board, MIRROR)
	for group: Array[int] in [touching(board, mirror), twin_pair(board)]:
		if group.has(uid):
			for other in group:
				if other != uid and not out.has(other):
					out.append(other)
	return out


## 对镜连上的那两件：贴得最长的两件，一样长算靠上、再算靠左的；不到两件 = 空。
## [param held] 给了 = 正拿着这件往 [param origin] 放：拿着对镜看它会连哪两件，拿着别的看轮不轮得到它（记 -1）
static func twin_pair(board: GridInventory, held: ItemDef = null, rot: int = 0, origin: Vector2i = Vector2i.ZERO) -> Array[int]:
	var out: Array[int] = []
	var twin := active(board, TWIN)
	var mine := {}
	var other := {}
	if twin != null:
		mine = _cells_of(twin.def, twin.rotation, twin.origin)
		other = _cells_of(held, rot, origin) if held != null else {}
	elif held != null and held.id == TWIN:
		mine = _cells_of(held, rot, origin)
	var rows: Array = []     # [贴着几格, 角, uid]
	for uid in _around(board, mine, twin.uid if twin != null else -1):
		var it := board.get_item(uid)
		if it != null and not it.is_benched() and not Showcase.shown(board, it):
			rows.append([_edge(mine, _cells_of(it.def, it.rotation, it.origin)), _corner(_cells_of(it.def, it.rotation, it.origin)), uid])
	if _edge(mine, other) > 0:
		rows.append([_edge(mine, other), _corner(other), -1])
	if rows.size() < 2:
		return out
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if a[0] != b[0]:
			return a[0] > b[0]
		return a[1].y < b[1].y or (a[1].y == b[1].y and a[1].x < b[1].x))
	out.assign([rows[0][2], rows[1][2]])
	return out


static func _edge(mine: Dictionary, other: Dictionary) -> int:
	var n := 0
	for c: Vector2i in mine:
		n += DIRS.filter(func(d: Vector2i) -> bool: return other.has(c + d)).size()
	return n


## 最上面一排里最左的那格
static func _corner(cells: Dictionary) -> Vector2i:
	var best := Vector2i(1 << 20, 1 << 20)
	for c: Vector2i in cells:
		if c.y < best.y or (c.y == best.y and c.x < best.x):
			best = c
	return best


## 这组标记格是不是「相邻」：把道具的每个邻格都标上才算；只标几格的是指定方向，照旧要真的占住
static func is_all_round(def: ItemDef, rot: int, marker_cells: Array[Vector2i]) -> bool:
	if def == null or def.shape == null or marker_cells.is_empty() or FIXED_SEATS.has(def.id):
		return false
	var mine := _cells_of(def, rot, Vector2i.ZERO)
	var marked := {}
	for m in marker_cells:
		marked[def.shape.transform_point(m, rot)] = true
	for c: Vector2i in mine:
		for d in DIRS:
			if not mine.has(c + d) and not marked.has(c + d):
				return false
	return true


## 搭桥镜替 [param holder] 的这组标记格多连上的道具
static func bridged(board: GridInventory, holder: ItemInstance, marker_cells: Array[Vector2i]) -> Array[int]:
	if holder == null or holder.def == null or not is_all_round(holder.def, holder.rotation, marker_cells):
		return [] as Array[int]
	return peers(board, holder.uid)


## 界面高亮：搭桥镜、园丁【连根】新连上的 `[[给 / 收的一方 uid, 对方 uid, "grant" / "receive"]]`；本来就挨着的不列。
## [param held] 给了 = 正拿着这件往 [param origin] 放（还没落下）：拿着镜子看它会搭起哪些，拿着别的看镜子和那一丛会替它连上哪些，手上那件记 -1
static func bridge_links(board: GridInventory, held: ItemDef = null, rot: int = 0, origin: Vector2i = Vector2i.ZERO) -> Array:
	var out: Array = []
	if board == null:
		return out
	var cells := _cells_of(held, rot, origin) if held != null else {}
	var mirror := active(board, MIRROR)
	if held != null and held.id == MIRROR and mirror == null:
		_group_links(out, board, _around(board, cells, -1), held, rot, origin, false)
	elif mirror != null:
		var group := touching(board, mirror)
		if held == null or _around(board, cells, -1).has(mirror.uid):
			if held != null:
				group.append(-1)
			_group_links(out, board, group, held, rot, origin, held != null and held.id != MIRROR)
	var two := twin_pair(board, held, rot, origin)
	if not two.is_empty() and (held == null or held.id == TWIN or two.has(-1)):
		_group_links(out, board, two, held, rot, origin, held != null and held.id != TWIN)
	var garden := board.garden_view()
	for i in (garden.get("clusters", []) as Array).size():     # GARDENER-03【连根】
		var group: Array[int] = []
		group.assign(garden["touch"][i])
		if held != null:
			if not _around(board, cells, -1).any(func(u: int) -> bool: return (garden["clusters"][i] as Array).has(u)):
				continue
			group.append(-1)
		_group_links(out, board, group, held, rot, origin, held != null)
	return out


## 这一组两两算相邻，新连上了哪些。[param held_only] = 只要和手上那件有关的
static func _group_links(out: Array, board: GridInventory, group: Array[int], held: ItemDef, rot: int, origin: Vector2i, held_only: bool) -> void:
	for a in group:
		var inst := board.get_item(a) if a != -1 else null
		var def := inst.def if inst != null else held
		var prof := GrowthProfile.adjacency_of(inst) if inst != null else held.adjacency
		if prof == null:
			continue
		var near := touching(board, inst) if inst != null else _around(board, _cells_of(held, rot, origin), -1)
		var facing := inst.rotation if inst != null else rot
		for b in group:
			if a == b or near.has(b) or (held_only and a != -1 and b != -1):
				continue
			var other := board.get_item(b).def if b != -1 else held
			if prof.has_grant() and is_all_round(def, facing, prof.grant_cells) and prof.grant_accepts(other) and not out.has([a, b, "grant"]):
				out.append([a, b, "grant"])
			if prof.has_receive() and is_all_round(def, facing, prof.receive_cells) and (AdjacencyProfile.accepts(prof.receive_filter, other) or (b != -1 and stands_in(board, board.get_item(b), prof.receive_filter))) and not out.has([a, b, "receive"]):
				out.append([a, b, "receive"])


## 环心那件的 uid；空着、没有环 = 0
static func center_uid(board: GridInventory) -> int:
	var ring := active(board, RING)
	if ring == null:
		return 0
	var uid := board.cell_uid(ring.origin + RING_CENTER)
	return uid if uid != GridInventory.EMPTY_UID else 0


## 断弦管着的武器
static func strung(board: GridInventory) -> Array[int]:
	return weapons_at(board, STRING)


## 站在 [param id] 增益槽上的武器（搭桥镜连上的也算）
static func weapons_at(board: GridInventory, id: StringName, active_faith: StringName = &"?") -> Array[int]:
	var cord := active(board, id)
	if cord == null:
		return [] as Array[int]
	var p := cord.def.adjacency
	return BattleCompiler._lit_neighbors(board, cord, p.grant_cells, p.grant_filter, p.grant_filter_all, active_faith, true)


## 棋盘上起作用的那枚空白铭牌（展柜里的也算；多带的按它自己的材质算）
static func blank(board: GridInventory) -> ItemInstance:
	var best: ItemInstance = null
	if board != null:
		for it: ItemInstance in board.items():
			if it.def != null and it.def.id == BLANK and not it.is_benched() and (best == null or it.uid < best.uid):
				best = it
	return best


## [param inst] 是空白铭牌、而且这个条件数的是材质：算对得上
static func stands_in(board: GridInventory, inst: ItemInstance, filter: Array[StringName]) -> bool:
	return inst.def != null and inst.def.id == BLANK and filter.any(func(m: StringName) -> bool: return ItemMaterials.IDS.has(m)) and inst == blank(board)
#endregion


#region 编译
static func compile_into(spec: CombatantSpec, board: GridInventory, active_faith: StringName = &"?") -> void:
	if board == null:
		return
	for pair: Array in [[STRING, SNAPPED], [CLASP, CLASPED]]:
		var on := {}
		for uid in weapons_at(board, pair[0], active_faith):
			if spec.item_of(uid) != null:
				on[uid] = true
		if not on.is_empty():
			spec.breakers[pair[1]] = on
	if active(board, TURNED) != null:
		spec.breakers[TURN] = 0
	elif active(board, TWIN) != null:     # 两件都带着也只有一份
		spec.breakers[TURN] = 0
		spec.breakers[TURNER] = String(TWIN)
	if active(board, NOTE) != null:
		spec.breakers[NOTED] = true
	if active(board, FLAME) != null:
		spec.breakers[BORROW] = true
	var center := center_uid(board)
	if center != 0 and spec.item_of(center) != null:
		spec.breakers[HOLLOW] = center


## 逆秤：开战负重每超出额定 10%，直接伤害加几（%）
static func heavy_pct(weight: int, capacity: int) -> int:
	if capacity <= 0 or weight <= capacity:
		return 0
	return floori(float((weight - capacity) * 10) / float(capacity)) * HEAVY_STEP_PCT


## 逆秤：负重减益里去掉耐力回复那几条
static func keep_regen(mods: Array[StatModifier]) -> Array[StatModifier]:
	var out: Array[StatModifier] = []
	for m in mods:
		if m.stat != BattleStats.REGEN_STAMINA:
			out.append(m)
	return out
#endregion


#region 战斗
## 断弦管这一下吗：贴着它的武器自己到点出手
static func pays_in_blood(ctx: RuleContext) -> bool:
	return ctx.kind == RuleEngine.KIND_AUTO and ctx.runtime.buff == null \
		and (ctx.owner.breakers.get(SNAPPED, {}) as Dictionary).has(ctx.source_uid())


## 断弦：这一下的生命够不够付（连同这条规则自己写明要花的生命），付完至少剩一点
static func blood_enough(ctx: RuleContext, gap: int) -> bool:
	var own := 0
	for c in ctx.runtime.rule.effective_costs():
		if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_HP:
			own += (c as ResourceCost).need(ctx)
	return ctx.owner.resources.current(BattleStats.RES_HP) > gap + own


static func note_blood(ctx: RuleContext, gap: int) -> void:
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": String(STRING), "uid": ctx.source_uid(), "fp": gap})


## 泡过水的谱子：武器自己到点的这一下付不起耐力，减半就付得起吗；付得起就把这一下改成减半的，返回真
static func thins(ctx: RuleContext, costs: Array, short: Cost) -> bool:
	if not ctx.owner.breakers.has(NOTED) or ctx.kind != RuleEngine.KIND_AUTO or ctx.runtime.buff != null \
			or not (short is ResourceCost and (short as ResourceCost).resource_key == BattleStats.RES_STAMINA) or not ctx.owner.tags_of(ctx.source_uid()).has(&"weapon"):
		return false
	ctx.thin = true
	if RuleEngine.unpaid(costs, ctx) != null:
		ctx.thin = false
		return false
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, ctx.owner.side, {"effect": String(NOTE), "uid": ctx.source_uid()})
	return true


## 空心环：环心那件开战、到点、受触发的那一下要再结算一次吗
static func echoes(ctx: RuleContext) -> bool:
	var uid := int(ctx.owner.breakers.get(HOLLOW, 0))
	return uid != 0 and uid == ctx.source_uid() and ctx.runtime.buff == null and ctx.kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CHAIN]


## 反面镜：轴的这个方向对挨的人是坏事吗（只有【易伤】是正的坏，别的都是负的坏）
static func harms(axis: StringName, delta: int) -> bool:
	return delta > 0 if axis == StatAxes.DAMAGE_TAKEN else delta < 0


## 反面镜这一下管吗：别人给的、镜子就绪、不是刚被对面照过来的
static func turns(ctx: RuleContext, who: CombatantRuntime) -> bool:
	return who.breakers.has(TURN) and ctx.owner != null and ctx.owner.side != who.side and ctx.battle.turning == 0 and not who.dead \
		and ctx.battle.now >= int(who.breakers[TURN])


## 反面镜：这一次用掉，[param give] 把整份交给对手（对手免疫也算用掉）
static func turn(ctx: RuleContext, who: CombatantRuntime, give: Callable) -> void:
	var battle := ctx.battle
	who.breakers[TURN] = battle.now + TURN_EVERY
	battle.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": who.breakers.get(TURNER, String(TURNED)), "ready_at": who.breakers[TURN]})
	battle.turning += 1
	give.call(RuleContext.create(battle, who, RuleRuntime.create(null, 0, null, who.side)), battle.opponent_of(who))
	battle.turning -= 1


## 借命灯：生命归零、别的保命都用完了，还能不能再撑一会儿。能就开始计时，生命停在零
static func borrow(who: CombatantRuntime, ctx: BattleContext) -> bool:
	if ctx == null or not bool(who.breakers.get(BORROW, false)):
		return false
	who.breakers[BORROW] = false
	who.borrowed_until = ctx.now + BORROW_FOR
	who.resources.frozen[BattleStats.RES_HP] = true
	ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(FLAME), "phase": "lit", "until": who.borrowed_until})
	return true


## 借命灯：打完了还在借 —— 赢了就留 1 点生命。返回是不是靠它赢的
static func settle_borrowed(ctx: BattleContext, who: CombatantRuntime, winner: int) -> bool:
	if who.borrowed_until < 0 or who.dead or winner != who.side:
		return false
	who.resources.frozen.erase(BattleStats.RES_HP)
	who.resources.change(BattleStats.RES_HP, StatMath.ONE, BattleEvent.REASON_REGEN)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, who.side, {"effect": String(FLAME), "phase": "won"})
	return true


## 逆秤：超重多少，自己的直接伤害就多加多少
static func amps(state: Dictionary) -> Array[DamageAmp]:
	var out: Array[DamageAmp] = []
	if int(state.get(HEAVY, 0)) > 0:
		out.append(DamageAmp.make(SCALE, int(state[HEAVY])))
	return out


## 逆秤：开战写一行
static func opening(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var pct := int(owner.breakers.get(HEAVY, 0))
	if pct > 0:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": String(SCALE), "percent": pct})
#endregion


#region 文字
## 战记一行；[param item] = 出手那件的名字
static func message(e: BattleEvent, item: String) -> String:
	match StringName(String(e.payload.get("effect", ""))):
		STRING:
			return UiText.t("log.snapped_string") % [item, maxi(1, roundi(StatMath.to_float(e.get_int(&"fp"))))]
		RING:
			return UiText.t("log.hollow_ring") % item
		NOTE:
			return UiText.t("log.drowned_note") % item
		SCALE:
			return UiText.t("log.false_scale") % e.get_int(&"percent")
		CLASP:
			match String(e.payload.get("phase", "")):
				"burst":
					return UiText.t("log.late_clasp") % [item, e.get_int(&"count")]
				"lost":
					return UiText.t("log.late_clasp_lost") % [item, e.get_int(&"count")]
		TURNED:
			return UiText.t("log.turned_mirror")
		TWIN:
			return UiText.t("log.twin_mirror")
		FLAME:
			return UiText.t("log.borrowed_%s" % e.payload.get("phase", "lit"))
	return ""


## 回放里头顶飘的字：件的名字；没什么可飘的 = 空
static func popup(e: BattleEvent) -> String:
	match String(e.payload.get("phase", "")):
		"save", "won":
			return ""
		"burst":
			return UiText.t("pop.late_clasp") % e.get_int(&"count")
		"lost":
			return UiText.t("pop.late_clasp_lost")
		"lit":
			return UiText.t("pop.borrowed_flame")
	return UiText.t("pop.%s" % e.get_name(&"effect")) if e.get_name(&"effect") in [TURNED, TWIN] else ""


## 悬浮窗：规则一行；摆在棋盘上时再写现在管着谁，同名的第二件写明不起作用
static func tip_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null or not IDS.has(inst.def.id):
		return out
	if inst.def.id == TWIN:
		out.append(UiText.t("tip.turned_mirror"))
	var rule := UiText.t("tip.%s" % inst.def.id)
	out.append(rule % LateClasp.EACH_PCT if inst.def.id == CLASP else rule)
	if inst.def.id == SCALE:
		out.append(UiText.t("tip.false_scale_heavy") % HEAVY_STEP_PCT)
	var grid := board as GridInventory
	if grid == null or not grid.requires_bag or not grid.has_item(inst.uid):
		return out
	var on := active(grid, inst.def.id) if inst.def.id != BLANK else blank(grid)
	if on != inst:
		if on != null:
			out.append(UiText.t("tip.breaker_spare"))
		return TipTone.tell_all(out, false)
	var who: Array[int] = []
	match inst.def.id:
		STRING, CLASP:
			who = weapons_at(grid, inst.def.id)
		RING:
			who = [center_uid(grid)] as Array[int]
		MIRROR:
			who = touching(grid, inst)
		TWIN:
			who = twin_pair(grid)
	var names: Array[String] = []
	for uid in who:
		if grid.has_item(uid):
			names.append(Names.of_item(grid.get_item(uid)))
	if names.is_empty():     # 要管着谁才算的几件，谁也没管着 = 没生效；天平、白牌不看旁边
		if inst.def.id in [STRING, CLASP, RING, MIRROR, TWIN]:
			out[-1] = TipTone.dark(out[-1])     # 对镜前面那条（反弹减益）不看旁边，照亮
		return out
	out.append(TipTone.state(UiText.t("tip.breaker_now") % UiText.t("tip.list_sep").join(names), true))
	return out
#endregion
