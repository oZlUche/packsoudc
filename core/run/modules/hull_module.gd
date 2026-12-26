## MAP07-A：船身。章节写了 [member ChapterDef.hull_rule] 才装（[method RunState.install_modules]），别的章节没有这个模块。
##
## 船按「左倾、放平、右倾、放平」来回，每 [member HullRule.period] 点行动钟换一次，开局左倾。现在歪哪边只看行动钟，所以不用存档。
## - **走路**：往高的一边走多花几点（[MapTravel.step_extra]，预览和真走同一处）。上下舷梯和传送不算
## - **搜索**：低舷多搜、高舷少搜，第一次打开那个点时记在点上（[constant KEY]），之后船歪了也不变
## - **绳梯**：船往右歪时够不着（钩子 `extract_out_of_reach`）
## - **开战**：背包里的东西滑到低的一边（[method RunState.battle_board]，规则在 [BoardSlide]）
class_name HullModule
extends RunModule

const ID := &"hull"
const CYCLE: Array[int] = [BoardSlide.LEFT, BoardSlide.FLAT, BoardSlide.RIGHT, BoardSlide.FLAT]
## 点的内容里记的：开始搜索时船身让这里多搜（正）或少搜（负）几次
const KEY := "hull_search"

var rule: HullRule = null


static func make(p_rule: HullRule) -> HullModule:
	var m := HullModule.new()
	m.rule = p_rule
	return m


## 这一局的船身（这一章没有、停用了都返回 null）
static func of(run: RunState) -> HullModule:
	var m := run.module(ID) as HullModule if run != null else null
	return m if m != null and not m.paused else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.travel != null:
		run.travel.step_extra = _step_extra
	if run.travel != null and not run.travel.waited.is_connected(_on_waited):
		run.travel.waited.connect(_on_waited)
	if run.hooks != null:
		run.hooks.register(&"extract_out_of_reach", out_of_reach)
	if run.events != null and not run.events.search_opened.is_connected(_on_search):
		run.events.search_opened.connect(_on_search)


#region 歪哪边
static func name_of(low_side: int) -> String:
	return UiText.t({BoardSlide.LEFT: "hull.left", BoardSlide.RIGHT: "hull.right"}.get(low_side, "hull.flat"))


## 行动钟走到 [param total] 时低的是哪一边（[constant BoardSlide.LEFT] / 放平 / 右）
func low_at(total: int) -> int:
	@warning_ignore("integer_division")
	return clampi(CYCLE[(maxi(0, total) / maxi(1, rule.period)) % CYCLE.size()] + TrophyModule.tilt(_run), BoardSlide.LEFT, BoardSlide.RIGHT)     # TROPHY-01：锚把船压过去一档


func low() -> int:
	return low_at(_total())


## 再走几点行动钟就换
func left() -> int:
	var each := maxi(1, rule.period)
	return each - _total() % each


## 接下来几次分别歪哪边（不含现在）
func coming(count: int = 2) -> Array[int]:
	var out: Array[int] = []
	for i in count:
		out.append(low_at(_total() + (i + 1) * maxi(1, rule.period)))
	return out


func _total() -> int:
	return _run.travel.clock.total if _run != null and _run.travel != null and _run.travel.clock != null else 0
#endregion


## 行动钟在 [param total] 时走这一步多花几点
func _step_extra(intent: MoveIntent, total: int, _foot: int = 0) -> int:
	var low_side := low_at(total)
	if paused or low_side == BoardSlide.FLAT or intent == null or intent.kind != MoveIntent.STEP:
		return 0
	var from := _run.map.get_node(intent.from_id)
	var to := _run.map.get_node(intent.to_id)
	if from == null or to == null or int(from.layout.get("row", -1)) != int(to.layout.get("row", -2)):
		return 0
	return rule.climb_cost if signi(int(to.layout["col"]) - int(from.layout["col"])) == -low_side else 0


## HIDDEN-07：待在一个点上时船从歪变平（走路那一步不算，走的时候人已经不在那里了）
func _on_waited(actions: int) -> void:
	if not paused:
		RollingHold.ticked(_run, self, _total() - actions, _total())


## 绳梯在左舷：船往右歪时左舷翘起来，够不着
func out_of_reach(node: MapNode) -> bool:
	return not paused and PaidExtracts.is_ladder(node) and low() == -signi(int(node.layout.get("side", 0)))


## 现在开始搜这个点，会比平时多几次（负 = 少几次）
func search_delta(node: MapNode) -> int:
	if node == null or paused:
		return 0
	if node.content.has(KEY):
		return int(node.content[KEY])
	return rule.search_shift * low() * signi(int(node.layout.get("side", 0)))


func _on_search(node: MapNode, session: SearchSession) -> void:
	if session == null or session.detached or session.kind != SearchSession.KIND_SEARCH or _run.map.get_node(node.id) != node:
		return
	RollingHold.searched(_run, node, low())
	var delta := search_delta(node)
	node.content[KEY] = delta     # 放平时开搜也记：之后船歪了不变
	if delta > 0:
		session.extra_searches += delta
		if finds_at(node):
			session.fixed_finds.append(rule.low_find)
	elif delta < 0:
		session.fewer_searches += -delta


## MAP07-E：低舷这个点头一次搜会不会多翻出油缆（只看点的种子：读档、重开都一样）
func finds_at(node: MapNode) -> bool:
	if rule.low_find == &"":
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:hull_find" % node.content_seed)
	return rng.randf() < rule.low_find_chance


## MAP07-E 系缆棒：从 [param home]（真背包）滑到 [param slid]（开战的摆法）动了几格，这一场就加多少伤害
static func compile_into(input: CompileInput, home: GridInventory, slid: GridInventory) -> void:
	if home == slid:
		return
	for inst: ItemInstance in slid.items():
		if inst.def.slide_damage <= 0.0 or not home.has_item(inst.uid):
			continue
		var gain := minf(inst.def.slide_damage * absi(inst.origin.x - home.get_item(inst.uid).origin.x), inst.def.slide_damage_max)
		if gain <= 0.0:
			continue
		var mods: Array = input.item_mods.get(inst.uid, [])
		mods.append(StatModifier.make(&"damage", StatModifier.Mode.ADD, gain))
		input.item_mods[inst.uid] = mods


## COMM-03：这个点现在在低的那一舷（放平、船中都不是）
func on_low(node: MapNode) -> bool:
	return node != null and low() != BoardSlide.FLAT and signi(int(node.layout.get("side", 0))) == low()


## COMM-03：最近一场开战那一刻船往哪边歪、哪几件滑了几格（uid → 格数）。成就看，不进存档：一场打完就用掉
var fought_low := BoardSlide.FLAT
var fought_moved := {}


func note_fight() -> void:
	fought_low = low()
	fought_moved = BoardSlide.moved(_run.board, fought_low, rule.slide_limit)
