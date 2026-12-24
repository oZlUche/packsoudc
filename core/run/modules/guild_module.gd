## GUILD-02（北境猎盟 50、75、100 声望，[GuildPerks]）：声望到了才装，没到的局没有这个模块，存档也没有这一键。
## - 猎饵：丢到相邻一个没去过的普通点，离那儿三步以内最近的一场普通野兽战斗搬过来，两个点的内容对调；
## - 完整剥取：头一回打赢普通野兽，能把一件兽材换成同稀有度的皮、牙或肉，代价是退掉那一战的赏金；
## - 放归记录：走到纸条标着的野兽跟前，能放它走，之后在旁边两处看过照样算（[CommissionTracks]）。
## 三样都一局一次。进度跟存档走（`modules.guild`）
class_name GuildModule
extends RunModule

const ID := &"guild"
const BAIT := &"hunting_bait"
## 引得来多远（从丢饵的那个点数）
const REACH := 3
## 饵能丢在哪几类点上
const SPOTS: Array[StringName] = [&"search", &"event", &"random", &"battle"]
## 写着这些的点有自己的事：搬不动，也不能丢
const PINNED := ["recharted", "outcome", "fixed", "resolved_type", "locked", "quest", "task", "mission", NodeEvents.PEEKED, DifficultyMap.GUARD_KEY]
## 完整剥取能换成的三类
const HIDES: Array[StringName] = [&"beast_hide", &"fine_fur"]
const TEETH: Array[StringName] = [&"beast_fang", &"beast_claw", &"beast_tusk_root", &"blood_tusk", &"bonesplit_claw"]
const GamblerTable := preload("res://core/run/roles/gambler_table.gd")
const Hunters := preload("res://core/run/specialties/hunters.gd")

## 地图上的点换过了
signal lured(from: int, to: int)

## 开了哪几样（出征时的声望）：bait / dress / release
var open: Dictionary = {}
var baited := false
var released := false
## 完整剥取：{"swap": {uid: [能换成的 id]}, "node": 哪个点, "gold": 要退多少, "used": 换成了什么}；还没碰上 = 空
var dress: Dictionary = {}
var _wired: RunState = null


static func of(run: RunState) -> GuildModule:
	return run.module(ID) as GuildModule if run != null else null


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if open.is_empty():
		open = run.module_input(ID).duplicate()
	if _wired != run and run.events != null:
		_wired = run
		run.events.battle_paid.connect(_on_paid)


#region 猎饵
## 现在丢不了的原因（空 = 能丢）
func bait_why() -> String:
	if paused or not bool(open.get("bait", false)):
		return UiText.t("bait.closed")
	if baited:
		return UiText.t("bait.used")
	if _run.phase != RunState.Phase.ON_MAP or _run.has_pending_arrival() or _run.travel.is_holding():
		return UiText.t("bait.busy")
	return UiText.t("bait.none") if bait_options().is_empty() else ""


## 能丢的几处：[{"to": 丢在哪个点, "from": 野兽从哪个点来, "enemy": 是哪种}]
func bait_options() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if _run == null or _run.map == null or _run.travel == null or not _run.map.has_node(_run.travel.current_id):
		return out
	var fixed := _fixed()
	for to in _run.map.neighbors(_run.travel.current_id):
		var spot := _run.map.get_node(to)
		if fixed.has(to) or not SPOTS.has(spot.type) or not _loose(spot) or _beast(spot) != &"":
			continue
		var from := _nearest_beast(to, fixed)
		if from >= 0:
			out.append({"to": to, "from": from, "enemy": String(_beast(_run.map.get_node(from)))})
	return out


## 离 [param to] 三步以内最近的一场普通野兽战斗；一样近的取点号小的
func _nearest_beast(to: int, fixed: Dictionary) -> int:
	var dist := MapNavigator.distance_map(_run.map, to)
	var best := -1
	for at in _run.map.node_ids():
		if at == to or at == _run.travel.current_id or fixed.has(at) or int(dist.get(at, REACH + 1)) > REACH:
			continue
		var node := _run.map.get_node(at)
		if _loose(node) and _beast(node) != &"" and (best < 0 or int(dist[at]) < int(dist[best])):
			best = at
	return best


static func _loose(node: MapNode) -> bool:
	return not node.is_visited() and not PINNED.any(func(k: String) -> bool: return node.content.has(k))


## 这个点是一场普通野兽战斗：是哪一种（不是 = 空）
func _beast(node: MapNode) -> StringName:
	if node.type != &"battle" or not EnemyKit.has_enemy(node.content):
		return &""
	var def := _run.enemies.enemy(StringName(String(node.content.get("enemy", ""))))
	return def.id if def != null and def.species == &"beast" else &""


## 引不动的点：出入口、任务标着的、首领的线索、存着东西的、运输单和赶路约好的
func _fixed() -> Dictionary:
	var out := {}
	for at in _run.map.entry_ids + _run.map.goal_ids + [_run.sign_node]:
		out[at] = true
	var comm := CommissionModule.of(_run)
	for m: Dictionary in (comm.tracks.marks if comm != null else []):
		out[int(m["node"])] = true
	var stored := NodeStorageModule.of(_run)
	for at: int in (stored.nodes if stored != null else {}):
		if not stored.stored_at(at).is_empty():
			out[at] = true
	for order: Dictionary in MerchantRoute.open_orders(_run):
		out[int(order.get("to", -1))] = true
	if GamblerTable.active(_run):
		out[int(GamblerTable.hand(_run).get("target", -1))] = true
		out[int(GamblerTable.road(_run).get("id", -1))] = true
	return out


## 把 [param bait] 丢到 [param to]：两个点的内容对调，饵用掉。返回说给玩家的一句（空 = 没丢成，饵还在）
func lay(bait: ItemInstance, to: int) -> String:
	if bait == null or bait.def.id != BAIT or not _run.board.has_item(bait.uid) or bait_why() != "":
		return ""
	for o in bait_options():
		if int(o["to"]) != to:
			continue
		var from := int(o["from"])
		_exchange(_run.map.get_node(from), _run.map.get_node(to))
		_move_notes(from, to)
		_run.board.remove(bait.uid)
		_run.refresh_encumbrance()
		baited = true
		lured.emit(from, to)
		return UiText.t("bait.done") % name_of(String(o["enemy"]))
	return ""


static func name_of(enemy: String) -> String:
	var def := ContentPaths.load_asset("enemies", enemy) as EnemyDef
	return Names.of(def) if def != null else enemy


## 对调的是点里的东西；层数、危险、那一片的出产跟着地方走
static func _exchange(a: MapNode, b: MapNode) -> void:
	var was := [a.type, a.content_seed, a.content]
	a.type = b.type
	a.content_seed = b.content_seed
	a.content = b.content
	b.type = was[0]
	b.content_seed = was[1]
	b.content = was[2]


## 记在点号上的字跟着东西搬：追迹者的踪迹、测距轮和拓板的记号
func _move_notes(a: int, b: int) -> void:
	var spec := SpecialtyModule.of(_run)
	for h: Dictionary in (spec.hints if spec != null else []):
		if h.has("enemy") and int(h.get("to", -1)) == a:
			h["to"] = b
	var kits := KitModule.of(_run)
	for book: Dictionary in ([kits.tools.sights, kits.tools.footprints] if kits != null else []):
		var at_a: Variant = book.get(str(a))
		var at_b: Variant = book.get(str(b))
		book.erase(str(a))
		book.erase(str(b))
		if at_a != null:
			book[str(b)] = at_a
		if at_b != null:
			book[str(a)] = at_b
#endregion


#region 完整剥取
## 打赢了 [param node]：头一回有得换的普通野兽，记下每件兽材能换成什么。追迹者正在换的那一份不重复给
func on_loot(node: MapNode, corpse: GridInventory) -> void:
	if paused or not bool(open.get("dress", false)) or not dress.is_empty() or node == null or corpse == null:
		return
	var battle := _run.events.last_battle
	var enemy := _run.enemies.enemy(StringName(String((battle.get("content", {}) as Dictionary).get("enemy", ""))))
	if String(battle.get("type", "")) != "battle" or enemy == null or enemy.species != &"beast":
		return
	var spec := SpecialtyModule.of(_run)
	var taken: Dictionary = spec.data.get("swap", {}) if spec != null else {}
	var swap := {}
	for inst: ItemInstance in corpse.items():
		if taken.has(str(inst.uid)):
			return
		var to := choices(inst)
		if not to.is_empty():
			swap[str(inst.uid)] = to
	if not swap.is_empty():
		dress = {"swap": swap, "node": node.id, "gold": 0}


## 这件兽材能换成的：皮、牙、肉各至多一样，同稀有度，没有的那类不列
func choices(inst: ItemInstance) -> Array:
	var out: Array = []
	if not Hunters._is_part(inst.def) or inst.stack_count() > 1:
		return out
	var meat: Array[StringName] = []
	for id_ in _run.items.ids():
		var def := _run.items.get_def(id_)
		if def.tags.has(&"ingredient") and not def.tags.has(&"reagent"):
			meat.append(id_)
	Ids.sort(meat)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("guild_dress:%d:%d" % [_run.run_seed, inst.uid])
	for group: Array[StringName] in [HIDES, TEETH, meat]:
		if group.has(inst.def.id):
			continue     # 换的是别的部位
		var fit := group.filter(func(id_: StringName) -> bool:
			var def := _run.items.get_def(id_)
			return Hunters._is_part(def) and def.rarity == inst.def.rarity and not def.tags.has(&"no_random_source"))
		if not fit.is_empty():
			out.append(String(fit[rng.randi_range(0, fit.size() - 1)]))
	return out


func _on_paid(node: MapNode, paid: Dictionary) -> void:
	if not dress.is_empty() and node != null and int(dress["node"]) == node.id and not dress.has("paid"):
		dress["gold"] = int(paid.get("got", 0))
		dress["paid"] = true


## 换掉这一件，退掉那一战的赏金。放不下、钱不够都不换
func swap_part(inst: ItemInstance, def: ItemDef) -> String:
	var gold := int(dress.get("gold", 0))
	if dress.has("used") or _run.wallet.balance < gold or not _run.board.has_item(inst.uid):
		return ""
	if not Hunters.replace(_run, inst, def):
		return UiText.t("spec.trail_full") % Names.of(def)
	if gold > 0:
		_run.wallet.spend(gold, &"guild_dress")
	dress["used"] = String(def.id)
	return UiText.t("spec.trail_done") % [Names.of(inst.def), Names.of(def)]
#endregion


#region 放归
## 正等着开打的这一场能不能放归：是纸条标着的野兽、这一局还没放过
func can_release() -> bool:
	var node := _run.events.pending_battle_node() if _run != null and _run.events != null else null
	var comm := CommissionModule.of(_run)
	return not paused and not released and bool(open.get("release", false)) and node != null and comm != null and not comm.paused \
		and String(_run.events.pending_battle.get("kind", "node")) == "node" and String(comm.tracks.at(node.id).get("kind", "")) == String(CommissionTracks.BEAST)


## 放它走：这一场不打，没有战利品、赏金，也不算打赢
func release() -> bool:
	if not can_release():
		return false
	var node := _run.events.pending_battle_node()
	released = true
	var comm := CommissionModule.of(_run)
	comm.tracks.freed.append(node.id)
	_run.events.skip_pending_battle()
	comm.refresh_marks()
	return true
#endregion


## 背包里点一件东西能办的（同 [method SpecialtyEffect.actions]；丢饵另在界面里按方向列）
func actions(inst: ItemInstance) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if paused or inst == null or dress.has("used"):
		return out
	var gold := int(dress.get("gold", 0))
	for id_ in (dress.get("swap", {}) as Dictionary).get(str(inst.uid), []):
		var def := _run.items.get_def(StringName(String(id_)))
		if def == null:
			continue
		var why := UiText.t("act.locked") if inst.is_locked_by_player() else ""
		if why == "" and _run.wallet.balance < gold:
			why = UiText.t("guild.dress_poor") % gold
		out.append({"id": StringName("dress_%s" % id_), "label": UiText.t("guild.dress") % [Names.of(def), gold], "why": why, "run": swap_part.bind(inst, def)})
	return out


func to_dict() -> Dictionary:
	return {"open": open.duplicate(), "baited": baited, "released": released, "dress": dress.duplicate(true)}


func restore(d: Dictionary) -> void:
	open = (d.get("open", {}) as Dictionary).duplicate()
	baited = bool(d.get("baited", false))
	released = bool(d.get("released", false))
	dress = MapGraph.normalize(d.get("dress", {}))


func dispose() -> void:
	if _run != null and _run.events != null and _run.events.battle_paid.is_connected(_on_paid):
		_run.events.battle_paid.disconnect(_on_paid)
	super()
