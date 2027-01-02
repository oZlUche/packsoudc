## KIT-02（docs/plans/2026-12-15-faction-kits.md「八件装备」）：测距轮、足印拓板、分光镜、抄经夹四件器具的局内账。
## 由 [KitModule] 持有、跟着它存读（`modules.kits.tools`）。都按名字算一局，取背包里最高的档；卸下停止效果，换同名不重发次数。
##
## - 测距轮：带着它徒步第一次到达新点够数后，看相邻一个随机点揭开后是哪一类（类别当场锁住，内容不说）。
## - 足印拓板：站在打赢过野兽的点上拓印，在三步以内标一个可能有野兽的点。候选只取图上真有的点：最近的一处野兽点，
##   加上最多两处看不出虚实、其实没有野兽的点。附近没有野兽点就不给，也不扣次数；每个点只能拓一次。
## - 分光镜：挨着一枚晶石时，把它在星轨这条线上的属性改掉。一局只认一枚，挪开立即还原，放回去照旧；只改读线，不碰冷却。
## - 抄经夹：升级牌【重选】时留住一张普通牌，照扣重选次数；只在当前这一批里有效。
class_name KitTools
extends RefCounted

## 地图上的标记变了（看了一个点、拓了一处）
signal marked()

const WHEEL := "survey_wheel"
const PLATE := "track_plate"
const PRISM := "split_prism"
const FOLDER := "scripture_folder"
const NAMES := [WHEEL, PLATE, PRISM, FOLDER]
## 档位 → [走几步, 一局几次]
const WHEEL_TIERS := {2: [4, 1], 3: [3, 1], 4: [3, 2]}
## 档位 → [先排除几处, 一局几次]；第二次要换一种野兽
const PLATE_TIERS := {2: [0, 1], 3: [1, 1], 4: [1, 2]}
## 拓印能标多远、最多混进几处假的、真的那处的权重（假的各 1）
const PLATE_RANGE := 3
const PLATE_DECOYS := 2
const PLATE_TRUE_WEIGHT := 2
## 档位 → 能改成哪几种（星轨字母：A 地、B 水、C 火、D 风）
const PRISM_TIERS := {2: "CB", 3: "CBD", 4: "CBDA"}
## 档位 → 一批牌里最多夹着重选几次
const FOLDER_TIERS := {2: 1, 3: 2, 4: 2}

const Grid := preload("res://core/run/star_grid.gd")

var wheel_steps: int = 0
var wheel_used: int = 0
## 看过的点：点 id（字符串）→ 类型
var sights: Dictionary = {}
## 打赢过野兽的点：点 id（字符串）→ 敌人 id
var tracks: Dictionary = {}
## 拓过的点：点 id（字符串）→ 敌人 id
var rubbed: Dictionary = {}
## 拓印标出的点：点 id（字符串）→ {"sure": 确定没有, "beast": 标的是有（false = 排除掉的）, "hide": 1 有兽材 / 0 没有 / -1 不说}
var footprints: Dictionary = {}
var prism_uid: int = 0
var prism_to: String = ""
var folder_keep: String = ""
var folder_rolls: int = 0
var folder_done := false

var _run: RunState = null


func bind(run: RunState) -> void:
	_run = run


static func kind_of(def: ItemDef) -> String:
	if def != null:
		for k: String in NAMES:
			if String(def.id).begins_with(k):
				return k
	return ""


func to_dict() -> Dictionary:
	return {
		"wheel_steps": wheel_steps, "wheel_used": wheel_used, "sights": sights.duplicate(),
		"tracks": tracks.duplicate(), "rubbed": rubbed.duplicate(), "footprints": footprints.duplicate(true),
		"prism_uid": prism_uid, "prism_to": prism_to,
		"folder_keep": folder_keep, "folder_rolls": folder_rolls, "folder_done": folder_done,
	}


func restore(d: Dictionary) -> void:
	wheel_steps = int(d.get("wheel_steps", 0))
	wheel_used = int(d.get("wheel_used", 0))
	sights = (d.get("sights", {}) as Dictionary).duplicate()
	tracks = (d.get("tracks", {}) as Dictionary).duplicate()
	rubbed = (d.get("rubbed", {}) as Dictionary).duplicate()
	footprints.clear()
	for key: String in d.get("footprints", {}):
		var row: Dictionary = d["footprints"][key]
		footprints[key] = {"sure": bool(row.get("sure", false)), "beast": bool(row.get("beast", false)), "hide": int(row.get("hide", -1))}
	prism_uid = int(d.get("prism_uid", 0))
	prism_to = String(d.get("prism_to", ""))
	folder_keep = String(d.get("folder_keep", ""))
	folder_rolls = int(d.get("folder_rolls", 0))
	folder_done = bool(d.get("folder_done", false))


## 这一局用不上、不该进商店和掉落的：没带星轨仪 → 分光镜；没开【重选】→ 抄经夹
func hidden_ids(items: ItemDatabase) -> Array:
	var off: Array[String] = []
	if _run == null or StarColumns.plates(_run).is_empty():
		off.append(PRISM)
	if _rerolls() <= 0:
		off.append(FOLDER)
	return items.ids_where(func(d: ItemDef) -> bool: return off.has(kind_of(d))) if items != null else []


## 这一局一共开了几次【重选】（开局装模块时选牌模块可能还没装好，直接问这一局）
func _rerolls() -> int:
	return _run.buff_context().level_rerolls + _run.faith_rerolls if _run != null else 0


## 背包里这种器具最高的档（没有 = 0）
func tier_of(kind: String) -> int:
	var best := 0
	if _run == null or _run.board == null:
		return best
	for it: ItemInstance in _run.board.items():
		if kind_of(it.def) == kind:
			best = maxi(best, it.def.rarity)
	return best


#region 测距轮
## 到了一个点（[signal MapTravel.moved]）：带着测距轮、徒步、本局头一回到，才算一步。攒到够用完剩下的次数为止
func on_moved(intent: MoveIntent, fresh: bool) -> void:
	var tier := tier_of(WHEEL)
	if intent == null or intent.kind != MoveIntent.STEP or not fresh or not WHEEL_TIERS.has(tier):
		return
	var row: Array = WHEEL_TIERS[tier]
	wheel_steps = mini(wheel_steps + 1, maxi(0, int(row[1]) - wheel_used) * int(row[0]))


## 测距轮现在为什么用不了（空串 = 可以）
func wheel_why() -> String:
	var tier := tier_of(WHEEL)
	if not WHEEL_TIERS.has(tier) or _run.travel == null or _run.map == null:
		return "kit.wheel_off"
	if wheel_used >= int(WHEEL_TIERS[tier][1]):
		return "kit.used_up"
	if wheel_steps < int(WHEEL_TIERS[tier][0]):
		return "kit.wheel_steps"
	if wheel_targets().is_empty():
		return "kit.wheel_none"
	return ""


## 还差几步（悬停用）
func wheel_left() -> int:
	var tier := tier_of(WHEEL)
	return maxi(0, int(WHEEL_TIERS[tier][0]) - wheel_steps) if WHEEL_TIERS.has(tier) else 0


## 相邻、还不知道是哪一类的点
func wheel_targets() -> Array[int]:
	var out: Array[int] = []
	if _run == null or _run.map == null or _run.travel == null or not _run.map.has_node(_run.travel.current_id):
		return out
	for id in _run.map.neighbors(_run.travel.current_id):
		if NodeEvents.is_unread(_run.map.get_node(id)):
			out.append(id)
	return out


## 看 [param id] 是哪一类。返回类型（空 = 没看成，不扣次数）
func sight(id: int) -> StringName:
	if wheel_why() != "" or not wheel_targets().has(id):
		return &""
	var type := _run.events.peek(_run.map.get_node(id))
	if type == &"":
		return &""
	wheel_steps -= int(WHEEL_TIERS[tier_of(WHEEL)][0])
	wheel_used += 1
	sights[str(id)] = String(type)
	marked.emit()
	return type
#endregion


#region 足印拓板
## 打完一场：赢的是野兽就记下这个点（带不带拓板都记，回头再拓也行）
func on_battle(node: MapNode, won: bool) -> void:
	var beast := beast_at(node)
	if won and beast != &"":
		tracks[str(node.id)] = String(beast)


## 这个点放着的野兽（不是战斗点、不是野兽、首领 = 空）
func beast_at(node: MapNode) -> StringName:
	if node == null or _run == null or _run.enemies == null or not EnemyKit.has_enemy(node.content):
		return &""
	if not [&"battle", &"elite"].has(NodeEvents.effective_type(node)):
		return &""
	var def := _run.enemies.enemy(StringName(String(node.content.get("enemy", ""))))
	return def.id if def != null and def.species == &"beast" else &""


## 脚下能不能拓（空串 = 可以）
func plate_why() -> String:
	var tier := tier_of(PLATE)
	if not PLATE_TIERS.has(tier) or _run.travel == null or _run.map == null:
		return "kit.plate_off"
	if rubbed.size() >= int(PLATE_TIERS[tier][1]):
		return "kit.used_up"
	var here := str(_run.travel.current_id)
	if not tracks.has(here):
		return "kit.plate_no_track"
	if rubbed.has(here):
		return "kit.plate_done"
	if rubbed.values().has(tracks[here]):
		return "kit.plate_same"
	if _plate_spots()[0] < 0:
		return "kit.plate_none"
	return ""


## 三步以内的候选：[最近的野兽点（没有 = -1）, [看不出虚实、其实没有野兽的点…]]，都由近到远、同远按 id
func _plate_spots() -> Array:
	var dist := MapNavigator.distance_map(_run.map, _run.travel.current_id)
	var ids: Array[int] = []
	for raw in dist:
		var far := int(dist[raw])
		if far > 0 and far <= PLATE_RANGE and not _run.map.get_node(int(raw)).is_visited():
			ids.append(int(raw))
	ids.sort_custom(func(a: int, b: int) -> bool:
		return a < b if int(dist[a]) == int(dist[b]) else int(dist[a]) < int(dist[b]))
	var beast := -1
	var decoys: Array[int] = []
	for id in ids:
		var node := _run.map.get_node(id)
		if beast_at(node) != &"":
			if beast < 0:
				beast = id
		elif decoys.size() < PLATE_DECOYS and _looks_open(node):
			decoys.append(id)
	return [beast, decoys]


## 玩家看不出、其实没有野兽的点：敌情没揭开的战斗点，或者揭开后不会是战斗的随机点
func _looks_open(node: MapNode) -> bool:
	if NodeEvents.is_unread(node):
		return _run.events.peek(node, false) != &"battle"
	return [&"battle", &"elite"].has(NodeEvents.effective_type(node)) and NodeTooltip.hides_enemy(_run, node)


## 拓印。返回标出的点（-1 = 没拓成，不扣次数）
func rub() -> int:
	if plate_why() != "":
		return -1
	var here := _run.travel.current_id
	var spots := _plate_spots()
	var beast := int(spots[0])
	var decoys: Array[int] = spots[1]
	var tier := tier_of(PLATE)
	var alone := decoys.is_empty()
	for i in mini(int(PLATE_TIERS[tier][0]), decoys.size()):
		var gone: int = decoys.pop_front()
		_run.events.peek(_run.map.get_node(gone))     # 说了没有就锁住，走上去也不会是战斗
		footprints[str(gone)] = {"sure": true, "beast": false, "hide": -1}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:track_plate:%d" % [_run.run_seed, here])
	var roll := rng.randi_range(0, PLATE_TRUE_WEIGHT + decoys.size() - 1)
	var at := beast if roll < PLATE_TRUE_WEIGHT else decoys[roll - PLATE_TRUE_WEIGHT]
	var node := _run.map.get_node(at)
	var sure := decoys.is_empty() or (at == beast and not NodeTooltip.hides_enemy(_run, node))
	footprints[str(at)] = {"sure": sure, "beast": true, "hide": (1 if _drops_hide(node) else 0) if alone and int(PLATE_TIERS[tier][0]) > 0 else -1}
	rubbed[str(here)] = tracks[str(here)]
	marked.emit()
	return at


## 这个点的野兽会不会掉普通兽材
func _drops_hide(node: MapNode) -> bool:
	var def := _run.enemies.enemy(beast_at(node))
	if def == null:
		return false
	var ids: Array = def.loot_chance.keys() + def.loot_filler + def.loot_bonus
	return ids.any(func(raw: Variant) -> bool:
		var it := _run.items.get_def(StringName(String(raw)))
		return it != null and it.tags.has(&"beast_part"))
#endregion


## 地图上要标的字：点 id → 一句（走过的点不再标）
func marks() -> Dictionary:
	var out := {}
	if _run == null or _run.map == null:
		return out
	for key: String in sights:
		out[int(key)] = UiText.t("kit.mark_type") % NodeText.label_of(StringName(String(sights[key])))
	for key: String in footprints:
		var row: Dictionary = footprints[key]
		var text := UiText.t("kit.mark_no_beast")
		if bool(row.get("beast", false)):
			text = UiText.t("kit.mark_beast" if bool(row.get("sure", false)) else "kit.mark_maybe")
			if int(row.get("hide", -1)) >= 0:
				text += UiText.t("tip.gap") + UiText.t("kit.mark_hide" if int(row["hide"]) == 1 else "kit.mark_no_hide")
		if out.has(int(key)) and bool(row.get("sure", false)) and not bool(row.get("beast", false)):
			continue     # 已经写了是哪一类，不再多说一句没有野兽
		out[int(key)] = text
	for id: int in out.keys():
		if not _run.map.has_node(id) or _run.map.get_node(id).is_visited():
			out.erase(id)
	return out


#region 分光镜
## 挨着 [param crystal] 的分光镜里最高的档
func prism_tier_near(crystal: ItemInstance) -> int:
	var best := 0
	if _run == null:
		return best
	for uid in KitModule.neighbors_of(_run.board, crystal):
		var it := _run.board.get_item(uid)
		if it != null and kind_of(it.def) == PRISM:
			best = maxi(best, it.def.rarity)
	return best


## 这枚晶石原来的星轨字母（不是晶石 = 空）
static func crystal_letter(def: ItemDef) -> String:
	return StarItems.letter_of(def) if def != null and StarItems.CRYSTALS.has(def.id) else ""


const StarItems := preload("res://core/inventory/star_items.gd")


## 悬停晶石时能改成哪几种（空 = 不列）：带着星轨仪、挨着分光镜、这一局还没指定过
func prism_options(crystal: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if crystal == null or _run == null or StarColumns.plates(_run).is_empty() or prism_uid != 0:
		return out
	var own := crystal_letter(crystal.def)
	var tier := prism_tier_near(crystal)
	if own == "" or not PRISM_TIERS.has(tier):
		return out
	for c: String in String(PRISM_TIERS[tier]).split(""):
		if c != own:
			out.append(c)
	return out


## 这枚晶石在星轨上的第几条线（不在 = -1）。星轨仪、经尺都认（作者 12-26）；一枚晶石只会在一块盘里
func prism_lane(crystal: ItemInstance) -> int:
	if crystal == null:
		return -1
	for plate in StarColumns.plates(_run):
		var lines := Grid.read(_run.board, plate.uid, String(_run.star_core.models.get(plate.def.id, "ruler")), StarItems.LISTED, StarColumns.shut_uids(_run))
		for i in lines.size():
			if (lines[i]["uids"] as Array).has(crystal.uid):
				return i
	return -1


func set_prism(crystal: ItemInstance, to: String) -> bool:
	if not prism_options(crystal).has(to) or prism_lane(crystal) < 0:
		return false
	prism_uid = crystal.uid
	prism_to = to
	return true


## 现在生效的改色：晶石 uid → [第几条线, 字母]。离开分光镜、离开那条线、档位不够都当场失效
func prism_map() -> Dictionary:
	if _run == null or _run.board == null or prism_uid <= 0 or not _run.board.has_item(prism_uid):
		return {}
	var crystal := _run.board.get_item(prism_uid)
	var tier := prism_tier_near(crystal)
	var lane := prism_lane(crystal)
	if lane < 0 or not String(PRISM_TIERS.get(tier, "")).contains(prism_to):
		return {}
	return {prism_uid: [lane, prism_to]}
#endregion


#region 抄经夹
## 眼下这批牌能不能夹（普通选牌、还有重选次数、这一局没用过、这一批还没夹满次数）
func folder_open(level: LevelModule) -> bool:
	var tier := tier_of(FOLDER)
	return level != null and FOLDER_TIERS.has(tier) and not folder_done and folder_rolls < int(FOLDER_TIERS[tier]) \
		and level.rerolls_left() > 0 and level.plain_offer() and plain_of(level).size() > 1 and not _altar_taken()


## JOINT-03：站着的这座神坛用过别的赐福办法了
func _altar_taken() -> bool:
	var altar := AltarModule.of(_run)
	return altar != null and altar.aided_by_other(FOLDER)


## 眼下这批牌（角色专属牌也是抽出来的，一样能夹、能存）
static func plain_of(level: LevelModule) -> Array[String]:
	return level.offer_ids


## 能不能夹这一张：第一次重选前随便挑；之后只有金档能换成眼前的另一张
func can_keep(level: LevelModule, cid: String) -> bool:
	return folder_open(level) and plain_of(level).has(cid) and (folder_rolls == 0 or cid == folder_keep or tier_of(FOLDER) >= 4)


## 夹住 / 松开一张
func keep(level: LevelModule, cid: String) -> bool:
	if not can_keep(level, cid):
		return false
	folder_keep = "" if cid == folder_keep and folder_rolls == 0 else cid
	return true


## 眼下夹着的那张（没夹、夹不了 = 空）
func kept(level: LevelModule) -> String:
	return folder_keep if folder_open(level) and plain_of(level).has(folder_keep) else ""


## 【重选】抽好了新的一批：把夹着的那张放回原位，顶掉一张不是保底的普通牌。[param held] = 重选前夹着的
func after_reroll(level: LevelModule, held: String, old_at: int) -> void:
	if held == "":
		return
	folder_rolls += 1
	if AltarModule.of(_run) != null:
		AltarModule.of(_run).aid(FOLDER)
	var ids := level.offer_ids
	var at := ids.find(held)
	if at < 0:
		at = spare_slot(level, held)
		if at < 0:
			at = plain_of(level).size() - 1     # 都是保底：顶掉最后一张
		if at < 0:
			return
		ids[at] = held
	if old_at >= 0 and old_at < plain_of(level).size() and old_at != at:
		ids[at] = ids[old_at]
		ids[old_at] = held


## 可以被顶掉的一格（没有 = -1）：不动唯一的神牌、唯一的专属牌、唯一的保底牌（放进来的那张自己就能补上保底的不算）
static func spare_slot(level: LevelModule, held: String) -> int:
	var r := level.rules()
	var plain := plain_of(level)
	for i in range(plain.size() - 1, -1, -1):
		var cid := plain[i]
		var others := plain.filter(func(c: String) -> bool: return c != cid)
		others.append(held)
		var god_ok := r.god_of(StringName(cid)) == &"" or others.any(func(c: String) -> bool: return r.god_of(StringName(c)) != &"")
		var by := String(r.card(StringName(cid)).get("guaranteed_by", ""))
		var by_ok := by == "" or level.count_of(StringName(by)) <= 0 or others.any(func(c: String) -> bool: return String(r.card(StringName(c)).get("guaranteed_by", "")) == by)
		var mine := func(c: String) -> bool: return r.card(StringName(c)).has("character")
		var mine_ok: bool = not mine.call(cid) or others.any(mine)     # 作者 12-24：角色专属牌也保底一张
		if god_ok and by_ok and mine_ok:
			return i
	return -1


## 这一批选完 / 跳过了：夹过的就算用完，没夹过的松开
func offer_closed() -> void:
	folder_done = folder_done or folder_rolls > 0
	folder_keep = ""
#endregion


## 悬停多写的一句（空 = 不说）
func tip_line(inst: ItemInstance) -> String:
	if _run == null or inst == null or inst.def == null:
		return ""
	var tier := inst.def.rarity
	match kind_of(inst.def):
		WHEEL:
			if not _run.board.has_item(inst.uid) or not WHEEL_TIERS.has(tier):
				return ""
			if wheel_used >= int(WHEEL_TIERS[tier][1]):
				return TipTone.tell(UiText.t("kit.used_up"), false)
			return UiText.t("kit.wheel_left") % wheel_left() if wheel_left() > 0 else UiText.t("kit.wheel_ready")
		PLATE:
			return TipTone.tell(UiText.t("kit.used_up"), false) if PLATE_TIERS.has(tier) and rubbed.size() >= int(PLATE_TIERS[tier][1]) else ""
		PRISM:
			if StarColumns.plates(_run).is_empty():
				return TipTone.tell(UiText.t("kit.prism_no_star"), false)
		FOLDER:
			if _rerolls() <= 0:
				return TipTone.tell(UiText.t("kit.folder_no_reroll"), false)
			if _altar_taken():
				return TipTone.tell(UiText.t("altar.aided"), false)
			if folder_done:
				return TipTone.tell(UiText.t("kit.used_up"), false)
	if prism_uid != 0 and inst.uid == prism_uid:
		var on := not prism_map().is_empty()
		return TipTone.tell(UiText.t("kit.prism_on" if on else "kit.prism_away") % UiText.t("kit.star_" + (prism_to if on else crystal_letter(inst.def))), on)
	return ""
