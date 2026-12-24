## JOINT-05 刻印试样（docs/plans/2026-12-15-joint-rewards.md 第一节，后勤 × 万神院）：试阵台上借一件基础蓝装，带着一位神的赐福试打。
##
## 借来的只在试阵台的副本里（[code]core/run/array_bench.gd[/code]），局外存档只多一格 [constant KEY]：这一趟的联合服务已经用在这儿了，
## 三档时还有要带进局的缺件。拿试样打过一场就算用掉，出发之前别的联合服务不能再选；出发时清掉（[method GameFlow.begin]）
class_name ImprintSample
extends RefCounted

const Vault := preload("res://core/meta/collector_vault.gd")
## {"want": 缺件的道具 id（空 = 不带）}；没有这个键 = 这一趟还没用
const KEY := "imprint"
const RARE := 2


static func tier(meta: MetaState) -> int:
	return JointServices.tier(meta.commissions, JointServices.IMPRINT) if meta != null else 0


static func used(meta: MetaState) -> bool:
	return meta != null and meta.commissions != null and meta.commissions.perks.has(KEY)


static func want(meta: MetaState) -> StringName:
	return StringName(String((meta.commissions.perks[KEY] as Dictionary).get("want", ""))) if used(meta) else &""


static func spend(meta: MetaState) -> void:
	if not used(meta):
		meta.commissions.perks[KEY] = {"want": ""}


## 三档：把缺的 [param id] 带进下一局（空 = 不带）。没打过、档位不到、自己有的带不了
static func set_want(meta: MetaState, id: StringName) -> bool:
	if not used(meta) or tier(meta) < 3 or (id != &"" and owned(meta, id)):
		return false
	meta.commissions.perks[KEY] = {"want": String(id)}
	return true


static func release(meta: MetaState) -> void:
	meta.commissions.perks.erase(KEY)


## 见过赐福的神：奉过，或者在局里得到过祂赐福的东西
static func gods(meta: MetaState, faiths: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for fid in faiths:
		var def := faiths[fid] as FaithDef
		if def == null or def.blessings.is_empty() or not Pantheon.temple_ready(StringName(fid)):
			continue
		if meta.gods_worshipped.has(StringName(fid)) or meta.found_defs.keys().any(func(id: String) -> bool: return id.ends_with("_%s" % fid)):
			out.append(StringName(fid))
	Ids.sort(out)
	return out


## 能借的：常规来源的蓝色武器和防具，至少有一位见过的神能赐福它
static func pool(meta: MetaState, items: ItemDatabase, faiths: Dictionary) -> Array[StringName]:
	var seen := gods(meta, faiths)
	return Vault.pool(items, RARE).filter(func(id: StringName) -> bool:
		return GridTidy.kind_of(items.get_def(id)) in ExhibitHall.KINDS and not Blessings.faiths_with_variant(items, id, seen).is_empty())


## 自己有没有这一件（赐福过的也算）
static func owned(meta: MetaState, id: StringName) -> bool:
	return (meta.warehouse.items() + meta.rack.items()).any(func(i: ItemInstance) -> bool: return is_it(i.def, id))


static func is_it(def: ItemDef, id: StringName) -> bool:
	return def != null and (def.id == id or def.blessed_of == id)
