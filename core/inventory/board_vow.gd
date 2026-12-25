## RULE-RUN-01 守规矩的出征：作战棋盘上「做不到的事」。只有立了规矩的那一局，[member GridInventory.vow] 才不是空的。
##
## 五条里和棋盘有关的四条在这里判，摆放、拿走都问它；「身上没钱」在 [RuleRunModule]。
## 拦的只是玩家自己的动作：装不下、被根须或事件挤出来的照旧落地，不算破规矩。
class_name BoardVow
extends RefCounted

const ONE_BAG := &"rule_one_bag"
const NO_DROP := &"rule_no_drop"
const NO_MONEY := &"rule_no_money"
const EACH_ONCE := &"rule_each_once"
const STILL := &"rule_still_hands"
const ALL: Array[StringName] = [ONE_BAG, NO_DROP, NO_MONEY, EACH_ONCE, STILL]

## 一只包：带进来的那只（和随身的包）认这个记号；别的包都当货摆
const SOLE_KEY := "sole_bag"
## 拿了就是拿了：进过包的
const KEPT_KEY := "vow_kept"
## 定了不动：摆在哪 [x, y, 朝向]
const SPOT_KEY := "vow_spot"
const KEYS: Array[String] = [SOLE_KEY, KEPT_KEY, SPOT_KEY]
## 一样一件：这两类不算
const FREE_TAGS: Array[StringName] = [&"material", &"ammo"]

## 守着哪一条；这周的路（DAILY-01）一次守两条，写成「a+b」
var rule: StringName = &""
var _on := {}
## 定了不动：现在能不能重新摆 `func() -> bool`（休息点、商店）
var calm: Callable = Callable()
## 一只包：还没有那一只（空手出门的角色）
var open := false


func _init(p_rule: StringName = &"") -> void:
	rule = p_rule
	for part in parts(p_rule):
		_on[part] = true


func copy() -> BoardVow:
	var out := BoardVow.new(rule)
	out.calm = calm
	out.open = open
	return out


#region 一次守几条
static func parts(p_rule: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for s in String(p_rule).split("+", false):
		out.append(StringName(s))
	return out


static func join(list: Array) -> StringName:
	return StringName("+".join(PackedStringArray(list.map(func(r: StringName) -> String: return String(r)))))


## 每一条都认得（空的不算）
static func valid(p_rule: StringName) -> bool:
	var list := parts(p_rule)
	return not list.is_empty() and list.all(ALL.has)


static func holds(p_rule: StringName, one: StringName) -> bool:
	return p_rule == one or parts(p_rule).has(one)


func on(one: StringName) -> bool:
	return _on.has(one)
#endregion


#region 棋盘问的
## 这个定义在盘上算不算包：一只包的时候只有带着记号的算；空手出门的，头一只算
func is_live_bag(def: ItemDef) -> bool:
	return not on(ONE_BAG) or open or is_sole(def)


static func is_sole(def: ItemDef) -> bool:
	return def != null and def.has_meta(SOLE_KEY)


## 同名的已经有一件了（[param uid] 自己不算）
func has_twin(board: GridInventory, def: ItemDef, uid: int) -> bool:
	if not on(EACH_ONCE) or def == null or counts_free(def):
		return false
	for it: ItemInstance in board.items():
		if it.uid != uid and it.def.id == def.id:
			return true
	return false


static func counts_free(def: ItemDef) -> bool:
	return FREE_TAGS.any(func(t: StringName) -> bool: return def.has_tag(t))


## 这一件能不能摆到这里
func may_place(board: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int) -> bool:
	restore(inst)
	if has_twin(board, inst.def, inst.uid):
		return false
	return not is_set(inst) or spot_of(inst) == [origin.x, origin.y, posmod(rot, 4)]


## 定了不动：这一件的位置已经定下，现在也不能重摆
func is_set(inst: ItemInstance) -> bool:
	return on(STILL) and spot_of(inst).size() == 3 and not is_calm()


func is_calm() -> bool:
	return calm.is_valid() and bool(calm.call())


static func spot_of(inst: ItemInstance) -> Array:
	var raw: Variant = inst.state.get(SPOT_KEY)
	return (raw as Array).map(func(v: Variant) -> int: return int(v)) if raw is Array else []


## 摆好了，记一笔
func note_placed(inst: ItemInstance) -> void:
	if on(NO_DROP) and not inst.is_pinned():
		inst.state[KEPT_KEY] = true
	if on(STILL):
		inst.state[SPOT_KEY] = [inst.origin.x, inst.origin.y, posmod(inst.rotation, 4)]
	if on(ONE_BAG) and open and inst.def.is_bag:
		open = false
		mark_sole(inst)


## 拿了就是拿了：这一件离不开身
static func is_kept(inst: ItemInstance) -> bool:
	return inst != null and inst.state.has(KEPT_KEY)
#endregion


#region 记号
## 棋盘变了之后对一遍：那一只包的定义被换过（长了格、拆了衬）也还认得出
static func sync(c: ItemContainer) -> void:
	var g := c as GridInventory
	if g == null or g.vow == null or not g.vow.on(ONE_BAG):
		return
	var any := false
	for it: ItemInstance in g.items():
		if it.state.has(SOLE_KEY):
			any = true
			restore(it)
	g.vow.open = g.vow.open and not any


## 出发时带的这只包：定义换成只属于这一件的一份，棋盘靠它认出哪只才是包
static func mark_sole(bag: ItemInstance) -> void:
	bag.state[SOLE_KEY] = true
	restore(bag)


## 存读：记号还在就把定义再换上
static func restore(inst: ItemInstance) -> void:
	if not inst.state.has(SOLE_KEY) or inst.def == null or is_sole(inst.def):
		return
	inst.def = inst.def.duplicate() as ItemDef
	inst.def.set_meta(SOLE_KEY, true)


## 规矩解除、回了营地：记号全摘掉
static func wipe(inst: ItemInstance) -> void:
	for key in KEYS:
		inst.state.erase(key)
	if is_sole(inst.def):
		inst.def.remove_meta(SOLE_KEY)     # 这份定义只属于这一件
#endregion


#region 出发前
## 这样带能不能守这一条（空 = 能），原因写成一句。[param items] = 棋盘上的全部
static func start_why(p_rule: StringName, items: Array) -> String:
	if holds(p_rule, ONE_BAG) and items.filter(func(i: ItemInstance) -> bool: return i.def.is_bag and not i.is_pinned() and not i.state.has("role_loan")).size() > 1:
		return UiText.t("rule.start_one_bag")
	if holds(p_rule, EACH_ONCE):
		var seen := {}
		for it: ItemInstance in items:
			if counts_free(it.def) or it.is_pinned():
				continue
			if seen.has(it.def.id):
				return UiText.t("rule.start_each_once") % Names.of(it.def)
			seen[it.def.id] = true
	return ""


## 摆不下、拿不走是因为规矩，说一句；不是规矩的事 = 空串
func refusal(board: GridInventory, inst: ItemInstance) -> String:
	if inst == null or inst.def == null:
		return ""
	if has_twin(board, inst.def, inst.uid):
		return UiText.t("rule.stop_each_once") % Names.of(inst.def)
	if is_set(inst):
		return UiText.t("rule.stop_still_hands") % Names.of(inst.def)
	return UiText.t("rule.stop_no_drop") % Names.of(inst.def) if on(NO_DROP) and is_kept(inst) else ""


static func name_of(p_rule: StringName) -> String:
	return UiText.t("rule.and").join(PackedStringArray(parts(p_rule).map(func(r: StringName) -> String: return UiText.t("rule.name_" + String(r).trim_prefix("rule_")))))


static func text_of(p_rule: StringName) -> String:
	return "\n".join(PackedStringArray(parts(p_rule).map(func(r: StringName) -> String: return UiText.t("rule.text_" + String(r).trim_prefix("rule_")))))
#endregion
