## 冰下的人（FORD-BOSS-03，设计稿 docs/plans/2026-12-24-under-the-ice.md）：它的棋盘就是玩家开战那一刻的背包，左右翻过来。
##
## 和仿剑客同一个入口（[method RunState.fought_content]）：照到什么写在**这一场的内容副本**里，战前敌情、开战、回放都照同一份重建，
## 节点上的原内容不动，所以掉落里没有玩家的东西，玩家自己的背包也没碰过。
## 翻的是形状和位置；左右两侧的标记格不跟着翻（原来加成右边的还是加成右边），头顶脚下的跟着翻，所以靠上下的联动还在。
class_name IceTwin
extends RefCounted

const ENEMY := &"ice_reflection"
## 副本里的条目带这个键（那件的 `state`）= 照来的
const KEY := "twin"
## 隔一会掉一列（[IceFall]）
const TRICK := &"ice_fall"
## 它没有的几类：药、吃的、宠物、角色牌、委托和借来的
const NOT_COPIED: Array[StringName] = [&"remedy", &"food", &"pet", &"keepsake", &"commission", &"consignment", &"ticket", &"token", &"seed", &"run_only"]


## 这件会不会被照过去：包照，会打的照；材料之类不参战的、扔一次的、标了不参战的、展示柜里的不照
static func copies(board: GridInventory, item: ItemInstance) -> bool:
	var def := item.def
	if def == null:
		return false
	if board.acts_as_bag(def):
		return true
	if def.is_bag or def.has_any_tag(NOT_COPIED) or not def.haul.is_empty() or item.is_benched() or item.is_loan() or Showcase.shown(board, item):
		return false
	return fights(def) and not FlaskToss.follows(def)


static func fights(def: ItemDef) -> bool:
	return def.combat != null or def.adjacency != null or not def.weapon_auras.is_empty() or not def.placement_bonuses.is_empty()


## 这一场的内容：冰下的人返回照着 [param board] 翻过来的副本，别的敌人原样返回
static func learn(content: Dictionary, board: GridInventory) -> Dictionary:
	if String(content.get("enemy", "")) != String(ENEMY) or board == null:
		return content
	var out := content.duplicate(true)
	out["board"] = [board.size.x, board.size.y]
	out.erase("groups")
	var kept: Array[ItemInstance] = []
	for raw in board.items():
		if copies(board, raw as ItemInstance):
			kept.append(raw as ItemInstance)
	kept.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var items: Array = []
	for item in kept:
		items.append({
			"id": String(item.def.id), KEY: item.state.duplicate(true), "rot": posmod(-item.rotation, 4),
			"at": [board.size.x - item.origin.x - item.size().x, item.origin.y],
		})
	out["items"] = items
	return out


## 棋盘上该摆的定义：照来的那件左右翻过来（折过、改过格子的包先照 `state` 还原），别的原样
static func def_of(own: ItemDef, entry: Dictionary, items: ItemDatabase) -> ItemDef:
	if not entry.has(KEY):
		return own
	var turned := posmod(-int(entry.get("rot", 0)), 4)
	var source := ItemInstance.from_dict({"def": String(own.id), "rot": turned, "state": entry[KEY]}, items)
	return flipped(source.def, turned) if source != null else own


## 把照来的品质、词条、附魔、耐久装回去
static func dress(inst: ItemInstance, entry: Dictionary) -> void:
	if entry.has(KEY):
		inst.state = (entry[KEY] as Dictionary).duplicate(true)


## [param rot] 是玩家那件现在的朝向；翻过来以后摆成 −[param rot]，画面和占格才对得上
static func flipped(def: ItemDef, rot: int) -> ItemDef:
	var out := def.duplicate() as ItemDef
	out.set_meta(KEY, true)
	out.shape = ItemShape.new()
	var box := def.shape.size_rotated(0)
	var cells: Array[Vector2i] = []
	for c in def.cells_rotated(0):
		cells.append(Vector2i(box.x - 1 - c.x, c.y))
	out.shape.cells = cells
	if def.adjacency != null:
		out.adjacency = def.adjacency.duplicate() as AdjacencyProfile
		out.adjacency.grant_cells = _marks(def.adjacency.grant_cells, def.shape, out.shape, rot)
		out.adjacency.receive_cells = _marks(def.adjacency.receive_cells, def.shape, out.shape, rot)
		out.adjacency.load_cells = _marks(def.adjacency.load_cells, def.shape, out.shape, rot)
	return out


## 标记格在屏幕上：头顶脚下的跟着形状翻，左右两侧的留在原来那一侧
static func _marks(from: Array[Vector2i], shape: ItemShape, mirror: ItemShape, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var w := shape.size_rotated(rot).x
	for c in from:
		var p := shape.transform_point(c, rot)
		if p.x >= 0 and p.x < w:
			p.x = w - 1 - p.x
		out.append(mirror.untransform_point(p, -rot))
	return out


static func is_flipped(def: ItemDef) -> bool:
	return def != null and def.has_meta(KEY)


## 编译完打折，生命只算它自己的（照来的加生命不算）；要在难度倍率之前调
static func weaken(spec: CombatantSpec) -> void:
	spec.max_hp = spec.baseline.total_of(BattleStats.MAX_HP)
	var k := StatMath.from_percent(IceFall.PCT)
	for it: CompiledItem in spec.items:
		for key: StringName in [BattleStats.DAMAGE, BattleStats.BLOCK, BattleStats.MAX_ARMOR]:
			if it.stats != null and it.stats.has(key):
				var v := it.stats.ensure(key)
				v.base = StatMath.mul(v.base, k)
				v.flat = StatMath.mul(v.flat, k)
				if key == BattleStats.BLOCK:     # 305：格挡一律整数
					v.base = roundi(StatMath.to_float(v.base)) * StatMath.ONE
					v.flat = roundi(StatMath.to_float(v.flat)) * StatMath.ONE
		for shot in it.loaded:
			shot["damage"] = StatMath.mul(int(shot.get("damage", 0)), k)


## 冰面掉东西的先后：左边一列、右边一列轮着来，一列里有哪几件就掉哪几件。每一轮一组 uid
static func fall_order(board: GridInventory) -> Array:
	var left: Array[ItemInstance] = []
	for raw in board.items():
		if not board.acts_as_bag((raw as ItemInstance).def):
			left.append(raw as ItemInstance)
	left.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.uid < b.uid if a.origin == b.origin else (a.origin.x < b.origin.x if a.origin.y == b.origin.y else a.origin.y < b.origin.y))
	var out: Array = []
	while not left.is_empty():
		var from_left := out.size() % 2 == 0
		var edge := 1 << 20 if from_left else -1
		for item in left:
			edge = mini(edge, item.origin.x) if from_left else maxi(edge, item.origin.x + item.size().x)
		var gone: Array[int] = []
		var stay: Array[ItemInstance] = []
		for item in left:
			if (item.origin.x if from_left else item.origin.x + item.size().x) == edge:
				gone.append(item.uid)
			else:
				stay.append(item)
		out.append(gone)
		left = stay
	return out


## 掉落的先后写进战斗单位（[member CombatantSpec.trick_uids]，每轮之间隔一个 0）；敌情写头一轮是哪几件
static func arm(spec: CombatantSpec, board: GridInventory) -> void:
	spec.trick_uids.clear()
	spec.trick_names.clear()
	var order := fall_order(board)
	for i in order.size():
		for uid: int in order[i]:
			spec.trick_uids.append(uid)
			if i == 0:
				spec.trick_names.append(Names.of_item(board.get_item(uid)))
		spec.trick_uids.append(0)
