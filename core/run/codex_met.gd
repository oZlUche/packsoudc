## CODEX-01：百科里那些新去处、新规矩，玩家遇到过没有（[member HelpPageDef.met]）。没遇到过的页只给看名字和「在哪遇到」。
##
## 不在路上记：正在走的这一局照局面现看（[method in_run]），一局结束、换图的时候把看到的记成局外旗标（[method keep]）。
class_name CodexMet
extends RefCounted

const FLAG := "met:"
const WEATHER := &"weather"
const NIGHT := &"night"
const LINKED := &"linked_trip"
const SIDE := &"side_areas"
const WAYS_OUT := &"ways_out"
const PAWN := &"pawn_board"
const ODD_SHOP := &"odd_shops"
const SPOT := &"search_spots"
const CHEST := &"odd_chests"
const ELITE := &"elite_origins"
const INSTRUMENT := &"instruments"
const STAR := &"star_lines"
const STACK := &"stacking"
const STAGGER := &"staggering"
const BREW := &"brewing"
const RULE := &"rule_runs"
const RELIC := &"relics"
const CARGO := &"cargo"
const TROPHY := &"trophies"
const TERRAIN := &"terrain"
const THROW := &"throwing"
const CHANGE := &"changing"
const OLD_CHARM := &"old_charms"
const BEE := &"bee_slope"
const STALL := &"front_stall"
const HOME := &"home_tidy"
const BOOK := &"layout_book"
const LINE := &"moving_line"
const CHARM := &"paper_charms"
const SIGN := &"road_signs"
const ALL: Array[StringName] = [WEATHER, NIGHT, LINKED, SIDE, WAYS_OUT, PAWN, ODD_SHOP, SPOT, CHEST, ELITE, INSTRUMENT, STAR, STACK, STAGGER, BREW, RULE, RELIC, CARGO, TROPHY,
	TERRAIN, THROW, CHANGE, OLD_CHARM, BEE, STALL, HOME, BOOK, LINE, CHARM, SIGN]
## 和分批表（[Pace]）里的编号不同名的
const PACE_IDS := {RULE: "rule_run"}
## 研究了那一项就算
const TECHS := {STACK: &"board_stack", STAGGER: &"stagger"}

const FrontStall := preload("res://core/meta/front_stall.gd")
const LayoutBook := preload("res://core/meta/layout_book.gd")
const StarItems := preload("res://core/inventory/star_items.gd")


## [param chapters] = 全部章节；[param run] 可以是空
static func has(id: StringName, meta: MetaState, run: RunState, chapters: Array) -> bool:
	if meta == null or meta.flag(StringName(FLAG + String(id))) > 0:
		return true
	if in_run(run).has(id):
		return true
	match id:
		WEATHER:
			return not meta.weather.is_empty()
		NIGHT:
			return chapters.any(func(c: ChapterDef) -> bool: return Night.open(meta, c))
		LINKED:
			return not meta.core_clears.is_empty()     # 打赢主图首领就会问一次
		SIDE:
			return chapters.any(func(c: ChapterDef) -> bool: return SideAreas.is_side(c) and SideAreas.found(meta, c))
		BREW:
			return not meta.commissions.gated or meta.commissions.grants.has(String(Canteen.ID))
		RULE:
			return RuleRunModule.open_for(meta)
		RELIC:
			return Relics.any(meta)
		CARGO:
			return Cargo.taken(meta)
		TROPHY:
			return not meta.trophies.is_empty()
		WAYS_OUT:
			return meta.codex_lit(SignalSmoke.ITEM)
		BEE:
			return chapters.any(func(c: ChapterDef) -> bool: return c.bee_rule != null and SideAreas.found(meta, c))
		STALL:
			return FrontStall.open(meta)
		HOME:
			return meta.extractions >= HomeTidy.NEED
		BOOK:
			return LayoutBook.unlocked(meta)
		OLD_CHARM:
			return OldCharm.DUSTY.any(meta.codex_lit)
		CHARM:
			return Charms.IDS.any(meta.codex_lit)
		SIGN:
			return not meta.signs.is_empty() or meta.coach_seen.has("met_" + String(SIGN))     # 看见过立牌子的键
	return TECHS.has(id) and int(meta.tech_levels.get(String(TECHS[id]), 0)) > 0


## CODEX-03：分批露面的存档里还没轮到它：百科里连名字也不列（[method GameFlow.visible_help_pages]）
static func paced_out(id: StringName, meta: MetaState) -> bool:
	return id != &"" and not Pace.open(meta, PACE_IDS.get(id, String(id)))


## 关着的机制：百科里整页收起来，名字全显也不列
static func shut(id: StringName) -> bool:
	return id == WEATHER and not Weather.enabled or id == STAGGER and not Stagger.enabled


static func throws(def: ItemDef) -> bool:
	return def != null and def.combat != null and ThrowOut.of_rules(def.combat.rules) != null


## 这一局里碰见了哪几样
static func in_run(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null:
		return out
	if run.weather != &"":
		out.append(WEATHER)
	if not run.night.is_empty():
		out.append(NIGHT)
	if LinkedTrip.second(run):
		out.append(LINKED)
	if SideAreas.is_side(run.chapter):
		out.append(SIDE)
	if run.chapter != null and run.chapter.bee_rule != null:
		out.append(BEE)
	if bool(run.wagon.get("seen", false)) or not run.smoke.is_empty():
		out.append(WAYS_OUT)
	if TrophyModule.of(run) != null:
		out.append(TROPHY)
	if CargoModule.of(run) != null:
		out.append(CARGO)
	if StarItems.carried(run.board):
		out.append(STAR)
	for box: ItemContainer in [run.board, run.storage]:
		if box != null and not out.has(INSTRUMENT) and box.items().any(func(i: ItemInstance) -> bool: return i.def != null and i.def.has_tag(Instruments.TAG)):
			out.append(INSTRUMENT)
		if box != null and not out.has(RELIC) and box.items().any(func(i: ItemInstance) -> bool: return Relics.is_piece(i.def)):
			out.append(RELIC)
		if box != null and not out.has(THROW) and box.items().any(func(i: ItemInstance) -> bool: return throws(i.def)):
			out.append(THROW)
		if box != null and not out.has(CHANGE) and box.items().any(func(i: ItemInstance) -> bool: return i.def != null and ItemChange.TABLE.has(i.def.id)):
			out.append(CHANGE)
		if box != null and not out.has(OLD_CHARM) and box.items().any(func(i: ItemInstance) -> bool: return OldCharm.is_dusty(i.def)):
			out.append(OLD_CHARM)
		if box != null and not out.has(CHARM) and box.items().any(func(i: ItemInstance) -> bool: return Charms.is_charm(i.def)):
			out.append(CHARM)
	if not RoadSigns.spots(run).is_empty() or RoadSigns.why_put(run) == "":
		out.append(SIGN)
	for node in _known(run):
		var here := {
			PAWN: NodeEvents.effective_type(node) == &"shop", ODD_SHOP: OddShop.of(node) != &"", SPOT: not PuzzleSpot.state(node).is_empty() and PuzzleSpot.kind_of(node) != PuzzleSpot.LINE, LINE: PuzzleSpot.kind_of(node) == PuzzleSpot.LINE,
			CHEST: ChestTemper.of(node) != &"", ELITE: EliteOrigin.of(node.content) != &"",
			TERRAIN: not Terrain.of(node.content).is_empty(),
		}
		for id: StringName in here:
			if here[id] and not out.has(id):
				out.append(id)
	return out


## 去过的点，和它们隔壁看得见的点
static func _known(run: RunState) -> Array[MapNode]:
	var out: Array[MapNode] = []
	if run.map == null or run.travel == null or run.phase == RunState.Phase.PICK_SPAWN:
		return out
	var ids := {run.travel.current_id: true}
	for id in run.map.node_ids():
		if run.map.get_node(id).is_visited():
			ids[id] = true
	for id: int in ids.keys():
		for next in run.map.neighbors(id):
			ids[next] = true
	for id: int in ids:
		if run.map.has_node(id):
			out.append(run.map.get_node(id))
	return out


## 这一局看到的记到局外
static func keep(meta: MetaState, run: RunState) -> void:
	if meta == null:
		return
	for id in in_run(run):
		if meta.flag(StringName(FLAG + String(id))) == 0:
			meta.set_flag(StringName(FLAG + String(id)))
