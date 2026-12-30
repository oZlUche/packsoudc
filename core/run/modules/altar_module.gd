## 神坛与信仰级效果（093 / 095，作者定）：站在开着神坛的点上可以**献祭**（销毁道具换经验值）或者做一次
## **特殊操作**（蛮神献祭生命上限、日神祈祷……）—— 两者二选一，共用这个点上的一次机会，用掉就关；走开也关。
## 神坛和休息是休息点上两份独立的机会（见 [method NodeEvents.settle_rest]）：神坛用掉了记到节点上，两份都用完点才变灰。
## 激活信仰到了阶的效果（[FaithPerk]）在这里取：编译战斗单位、算战利品、踩点、献祭之后各有一处回调。
## 095 的赐福也在这里：走一步时棋盘上的东西可能受赐福，战利品 / 搜索翻到的普通道具按概率换成赐福版。
##
## 101 第 1 刀：神坛的状态（开在哪个点、哪些点用过）、仪式的账（次数、改过的基线）、存档、接线全在这里，
## [RunState] 不认识神坛。信仰本身（[FaithState] / [FaithPower]：谁激活、几阶）仍然在 [RunState] 上。
## 取它用 [method of]。
class_name AltarModule
extends RunModule

const ID := &"altar"

## 神坛上献祭 / 特殊操作 / 受赐福了，给日志与屏的一句（名字不能叫 changed：[Resource] 已经有一个）
signal noted(text: String)
## 095：一件东西受了赐福（包内转化 / 神坛 / 事件）
signal item_blessed(inst: ItemInstance, faith_id: StringName)

## 这一次在哪个点上开着（-1 = 没有；走开就关）
var node: int = -1
## 哪些点上已经用过那一次机会（献祭和特殊操作二选一）
var used: Dictionary = {}
## 093：特殊操作攒的账（蛮神献祭生命上限的次数、日神祈祷的次数……）：键 → 数，跟存档；效果构件自己读写
var rituals: Dictionary = {}
## 093：特殊操作改的基线（蛮神：生命上限 −、耐力上限 +、急速 +），并进 [method RunState.effective_baseline]
var stat_bonus: Dictionary = {}
## 105：特殊操作攒的**标准轴层数**（轴 → 累计层数；日神祈祷攒的「炽烈」）。
## 开战时由 [method RunState.compile_player] 填进 [member CompileInput.axes]，种在系统层（常驻，净化洗不掉）
var axis_bonus: Dictionary = {}
## JOINT-03：这座神坛上用过哪一种从外面带来的赐福办法（点号 → 名字）。同一座只能用一种：晶石献仪、行愿袋、抄经夹
var aided: Dictionary = {}


## 这一局的神坛模块（没装返回 null）
static func of(run: RunState) -> AltarModule:
	return run.module(ID) as AltarModule if run != null else null


## 仪式的账（效果构件常用；没装神坛返回一份空的，写进去也没人看）
static func rituals_of(run: RunState) -> Dictionary:
	var m := of(run)
	return m.rituals if m != null else {}


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	run.hooks.register(&"bless_substitute", bless_substitute)     # 095：战利品 / 搜索的赐福替代
	if run.events != null:
		if not run.events.altar_opened.is_connected(_on_altar_opened):
			run.events.altar_opened.connect(_on_altar_opened)
	if not run.leaving.is_connected(_on_leaving):
		run.leaving.connect(_on_leaving)
	if not run.stepped.is_connected(_on_stepped):
		run.stepped.connect(_on_stepped)
	if run.travel != null and not run.travel.moved.is_connected(_on_moved):
		run.travel.moved.connect(_on_moved)


#region 信仰级效果（093）
## 现在生效的信仰级效果（激活信仰的全部效果）
func perks() -> Array[FaithPerk]:
	if paused:
		return []
	var def := _run.active_faith() if _run != null else null
	return def.active_perks() if def != null else [] as Array[FaithPerk]


## 某一种效果现在生效没有（按注册表名字，`stat_mod` 之类）；没有 null
func perk(type_name: StringName) -> FaithPerk:
	for p in perks():
		if ContentSchema.registry_name_of(p) == type_name:
			return p
	return null
#endregion


#region 神坛
## 神坛可用：站在开着神坛的点上、这一次还没用过（献祭和特殊操作二选一）、有激活的信仰
func is_open() -> bool:
	if paused:
		return false
	if _run == null or _run.travel == null:
		return false
	return node >= 0 and _run.travel.current_id == node and not used.has(node) and _run.active_faith() != null


## 献祭：这些道具（从棋盘 / 地上 / 祭品台拿来的实例）销毁换经验值（372：每座神坛有上限，祈愿删了）。
## 返回 {"points"（按献祭规矩算的点数）, "xp"（实际进的经验值，乘过难度系数）, "log", "count"}；不能献的跳过
func offer(insts: Array, at_node: MapNode = null) -> Dictionary:
	var def := _run.active_faith() if _run != null else null
	var out := {"points": 0, "xp": 0, "log": [] as Array[String], "count": 0}
	if paused or def == null:
		return out
	var defs: Array = []
	for inst in insts:
		var it := inst as ItemInstance
		if it == null or it.def == null:
			continue
		var v := def.offering_value(it.def)
		if v <= 0:
			continue
		for _i in preload("res://core/run/scavenger_bundle.gd").units(it):     # CHK-1225-150：一捆几件算几件
			out["points"] = int(out["points"]) + v
			out["count"] = int(out["count"]) + 1
			defs.append(it.def)
	if int(out["points"]) <= 0:
		return out
	# 372：献祭换的经验值每座神坛有上限（[member LevelRules.offering_cap]，没乘系数的数），超出的照献、不再涨
	var lv := LevelModule.of(_run)
	var at := at_node if at_node != null else (_run.map.get_node(node) if _run.map != null and node >= 0 and _run.map.has_node(node) else null)
	if lv != null:
		var raw := int(out["points"])
		out["xp"] = roundi(lv.offer_at(at, raw))
		_run.faith_power.note(def.id, raw)
	else:
		_run.faith_power.add_points(def.id, int(out["points"]))
		out["xp"] = int(out["points"])
	(out["log"] as Array[String]).append(UiText.tn("log.offered", int(out["count"])) % [int(out["count"]), Names.of(def), int(out["xp"])])
	for p in perks():
		var line := (p as FaithPerk).on_offered(_run, defs, at_node)
		if line != "":
			(out["log"] as Array[String]).append(line)
	noted.emit(UiText.t("log.list_sep").join(out["log"]))
	var cm := CommissionModule.of(_run)
	if cm != null:
		cm.on_offer(at)     # 377：万神院的「献祭」
	_use()     # 反馈：献祭和特殊操作只能做一个 —— 献了就关
	return out


## 神坛上现在能做的特殊操作（阶到了的、有按钮文字的）
func actions() -> Array[FaithPerk]:
	var out: Array[FaithPerk] = []
	for p in perks():
		if p is AltarBlessPerk and _run != null and not _run.faith_bless:
			continue     # 377：赐福是万神院四档才开的神坛选项
		if (p as FaithPerk).altar_label() != "":
			out.append(p)
	var spec := SpecialtyModule.of(_run)     # FACTION-02：巡礼
	if spec != null and not spec.paused and spec.effect() != null:
		out.append_array(spec.effect().altar_perks(spec))
	return out


## 神坛的机会还在，或者 [param p] 是巡礼多出来的那一次（机会用掉了也能做，人还在这儿就行）
func can_do(p: FaithPerk) -> bool:
	return is_open() or (p is PilgrimPerk and not paused and _run != null and _run.travel != null and node >= 0 and _run.travel.current_id == node and _run.active_faith() != null)


## 巡礼那一次还没用、而且有东西可给：神坛先别关
func pilgrim_left() -> bool:
	return actions().any(func(p: FaithPerk) -> bool: return p is PilgrimPerk and can_do(p) and p.altar_available(_run, null) == "")


## 做一个神坛特殊操作：这一次机会用掉（这个点上不能再献祭 / 再操作）。返回给日志的一句；空 = 没做
func special(p: FaithPerk, at_node: MapNode, option: StringName = &"") -> String:
	if p == null or not can_do(p) or not actions().has(p) or p.altar_available(_run, at_node) != "":
		return ""
	var line := p.altar_apply(_run, at_node, option)
	if line == "":
		return ""
	if p.altar_spends():
		_use()
	noted.emit(line)
	return line


## BAG-FIELD-01 行愿袋：赐福指定的一件，占掉这座神坛的那一次机会。返回给日志的一句；空 = 没做
func bless_pick(uid: int) -> String:
	if not is_open() or not _run.faith_bless:
		return ""
	var where := _run.holder_of(uid)
	if where == null:
		return ""
	var line := AltarBlessPerk.bless(_run, where.get_item(uid), where)
	if line == "":
		return ""
	_use()
	noted.emit(line)
	return line


## 396 第五节【改信】（万神院 50，每局一次）：能改成哪几位 —— 万神院解锁了的、不是现在奉的、装得上定义的（作者 2026-11-30 删了信物）
func convert_targets() -> Array[StringName]:
	var out: Array[StringName] = []
	if _run == null:
		return out
	for g in _run.faith_temples:
		if g != _run.selected_faith and (_run.faith_defs.is_empty() or _run.faith_defs.has(g)):
			out.append(g)
	return out


## 现在能不能改信：能 = 空串，不能 = 原因（没开就不列这一项，界面看 [member RunState.faith_convert]）
func convert_refusal() -> String:
	if paused:
		return UiText.t("altar.convert_none")
	if _run == null or not _run.faith_convert:
		return UiText.t("altar.convert_none")
	if _run.faith_converted:
		return UiText.t("altar.convert_used")
	if _run.active_faith_id() == &"":
		return UiText.t("altar.no_faith")
	if convert_targets().is_empty():
		return UiText.t("altar.convert_none")
	return _run.faith_switch_refusal()


## 改信：改奉新神，记上这一局改过；不占这座神坛的那一次机会（用过的神坛也能改）。作者 2026-11-30 删了信物，不再换信物。
## 牌的部分交给 [LevelModule]（`convert_faith(旧神, 新神)`：拿掉旧神的牌、按张数从新神的牌里重选）。返回给日志的一句；空 = 没改
func convert_faith(god: StringName) -> String:
	if convert_refusal() != "" or not convert_targets().has(god):
		return ""
	var old := _run.selected_faith
	# SCENE-01：先记账再通知 —— 改信的通知一发出来就可能有人存档，那时次数、旧神的牌、待补选都已经是改完的样子
	_run.faith_converted = true
	var lv := LevelModule.of(_run)
	if lv != null:
		lv.convert_faith(old, god, false)     # 拿掉旧神的牌、排队重选
	_run.select_faith(god)     # 能不能改上面已经查过，这里不会再被拒
	if lv != null:
		lv.level_changed.emit()
	var def := _run.faith_defs.get(god, null) as FaithDef
	var line := UiText.t("altar.converted") % (Names.of(def) if def != null else String(god))
	noted.emit(line)
	return line


## JOINT-03：人站在神坛旁（用没用过都算；没打开过的不算）
static func at_altar(run: RunState) -> bool:
	var m := of(run)
	return m != null and not m.paused and run.travel != null and (m.node == run.travel.current_id or m.used.has(run.travel.current_id))


## 记上：这座神坛用了 [param what]（不在神坛旁不记）
func aid(what: StringName) -> void:
	if at_altar(_run):
		aided[_run.travel.current_id] = String(what)


## 这座神坛已经用了别的一种
func aided_by_other(what: StringName) -> bool:
	return at_altar(_run) and aided.get(_run.travel.current_id, String(what)) != String(what)


## 这个神坛这一次机会用掉了（休息那一份不受影响：休息点两份都用完才变灰，见 [method NodeEvents.settle_rest]）
func _use() -> void:
	if node < 0:
		return
	used[node] = true
	if _run != null and _run.events != null and _run.map != null and _run.map.has_node(node):
		_run.events.use_altar(_run.map.get_node(node))
#endregion


#region 赐福（095）
## 095：战利品 / 搜索翻到的普通道具按概率换成赐福版（激活了信仰只换那位神的，没激活随机一位有赐福版的神）
func bless_substitute(ids: Array[StringName], chance_idle: float, chance_active: float, rng: RandomNumberGenerator) -> Array[StringName]:
	if paused:
		return ids
	if _run == null or not _run.faith_enabled:     # 377：信仰没开的局不换赐福版
		return ids
	return Blessings.substitute(ids, _run.items, _run.active_faith_id(), _run.faith_defs.keys(), chance_idle, chance_active, rng)


## 095：走一步之后：激活了信仰，这一步掷一次（convert_chance），中了从棋盘上能被这位神赐福的道具里随机挑 1 件变成赐福版。
## 作者 2026-12-05（报告 446）：原来每件各掷一次，包里能赐福的越多越频繁（自然之神约每 3 个点一件）；改成每步最多 1 件、概率和件数无关
func bless_step() -> void:
	if paused:
		return
	var def := _run.active_faith() if _run != null else null
	var board: GridInventory = _run.board if _run != null else null
	if def == null or board == null or _run.items == null:
		return
	var chance := def.convert_chance
	if chance <= 0.0:
		return
	var cands: Array[ItemInstance] = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst != null and not inst.is_staked() and Blessings.variant_of(_run.items, inst.def.id, def.id) != null:
			cands.append(inst)
	if cands.is_empty():
		return
	cands.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var steps := _run.travel.clock.total if _run.travel != null and _run.travel.clock != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:bless:%d" % [_run.run_seed, steps])
	if rng.randf() >= chance:
		return
	var pick := cands[rng.randi_range(0, cands.size() - 1)]
	var was := Names.of(pick.def)
	var one := Blessings.bless_in(board, _run.storage, pick, _run.items, def.id)
	if one != null:
		board.changed.emit()
		item_blessed.emit(one, def.id)
		noted.emit(UiText.t("log.blessed") % [Names.of(def), was, Names.of(one.def)])
#endregion


## 往一条轴上加层，返回加完的总层数
func shift_axis(axis: StringName, stacks: int) -> int:
	if paused:
		return 0
	axis_bonus[String(axis)] = int(axis_bonus.get(String(axis), 0)) + stacks
	return int(axis_bonus[String(axis)])


## 轴 → 层数（给编译器；键是 StringName）
func axes() -> Dictionary:
	var out: Dictionary = {}
	for key in axis_bonus:
		var n := int(axis_bonus[key])
		if n != 0:
			out[StringName(String(key))] = n
	return out


func to_dict() -> Dictionary:
	var out := {"rituals": rituals.duplicate(), "stat_bonus": stat_bonus.duplicate(),
		"axis_bonus": axis_bonus.duplicate(), "used": used.keys()}
	if not aided.is_empty():
		out["aided"] = aided.duplicate()
	return out


func restore(d: Dictionary) -> void:
	rituals = (d.get("rituals", {}) as Dictionary).duplicate() if d.get("rituals", {}) is Dictionary else {}
	stat_bonus = (d.get("stat_bonus", {}) as Dictionary).duplicate() if d.get("stat_bonus", {}) is Dictionary else {}
	axis_bonus = (d.get("axis_bonus", {}) as Dictionary).duplicate() if d.get("axis_bonus", {}) is Dictionary else {}
	for k in d.get("used", []):
		used[int(k)] = true
	aided.clear()
	for k in d.get("aided", {}):
		aided[int(k)] = String(d["aided"][k])


func _on_altar_opened(n: MapNode) -> void:
	if paused:
		return
	node = n.id if n != null else -1


## 走开就关神坛（没用过的话回到这个休息点还能再开）
func _on_leaving(_node_id: int) -> void:
	if paused:
		return
	node = -1


func _on_stepped(_node_id: int, reason: StringName) -> void:
	if paused:
		return
	if reason == &"step":
		bless_step()     # 095：只有自己走一步会掷（被事件挪走、原地耗时不掷）


## 093（大地之神 3 级）：踩上一个点给对应类型的道具
func _on_moved(intent: MoveIntent, first: bool) -> void:
	if paused:
		return
	if _run == null or _run.map == null:
		return
	var n := _run.map.get_node(intent.to_id) if _run.map.has_node(intent.to_id) else null
	for p in perks():
		# MOD-629：没用掉的休息点再进，既不算头一回（奖励领过了），也不算再踩用过的点
		var fp := p as FaithPerk
		var line := fp.on_node_reopened(_run, n) if first and not _run.travel.last_fresh else fp.on_node_entered(_run, n, first)
		if line != "":
			noted.emit(line)
