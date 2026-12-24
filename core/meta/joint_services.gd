## JOINT-02（docs/plans/2026-12-15-joint-rewards.md 第一节）：两个阵营一起给的服务。每趟最多选一种，也可以空着，和阵营专精各选各的。
##
## 只看短板：双方都到了营地、声望都到 50 / 75 / 100 才开一、二、三档（[method tier]）。选了哪一种记在 [member CommissionBook.perks]，
## 下一趟默认沿用。局内的那一半在 [JointModule]
class_name JointServices
extends RefCounted

const WAYBILL := &"waybill"     # 后勤 × 地图：行路图
const HOTPOT := &"hotpot"     # 灰灯 × 垦户：一锅两吃
const REFUGE := &"refuge"     # 地图 × 灰灯：避难小径

const RITE := &"rite"     # 魔协 × 万神院：晶石献仪
const LAMP := &"lamp"     # 万神院 × 灰灯：灯下施食

const IMPRINT := &"imprint"     # 后勤 × 万神院：刻印试样
const ASSAY := &"assay"     # 魔协 × 使团：晶货鉴样
const GLAND := &"gland"     # 猎盟 × 魔协：腺体分离

const ALL: Array[StringName] = [WAYBILL, HOTPOT, REFUGE, RITE, LAMP, IMPRINT, ASSAY, GLAND]
const PAIRS := {
	WAYBILL: [&"legion", &"cartographers"],
	HOTPOT: [&"greylamp", &"growers"],
	REFUGE: [&"cartographers", &"greylamp"],
	RITE: [&"society", &"pantheon"],
	LAMP: [&"pantheon", &"greylamp"],
	IMPRINT: [&"legion", &"pantheon"],
	ASSAY: [&"society", &"envoy"],
	GLAND: [&"hunters", &"society"],
}
const REPS: Array[int] = [50, 75, 100]
const LAST := "joint"


static func pair(service: StringName) -> Array[FactionDef]:
	var out: Array[FactionDef] = []
	for id in PAIRS.get(service, []):
		out.append(Commissions.faction(id))
	return out


## 开到第几档（0 = 没开）
static func tier(book: CommissionBook, service: StringName) -> int:
	if book == null or not PAIRS.has(service):
		return 0
	var low := -1
	for f in pair(service):
		if f == null or not f.listed:
			return 0
		low = book.rep_of(f.id) if low < 0 else mini(low, book.rep_of(f.id))
	return REPS.filter(func(r: int) -> bool: return low >= r).size()


static func open(book: CommissionBook) -> Array[StringName]:
	return ALL.filter(func(s: StringName) -> bool: return tier(book, s) > 0)


static func name_of(service: StringName) -> String:
	return UiText.t("joint.%s" % service)


static func text_of(service: StringName, p_tier: int) -> String:
	return UiText.t("joint.%s_text_%d" % [service, clampi(p_tier, 1, REPS.size())])


static func pair_text(service: StringName) -> String:
	return " × ".join(pair(service).map(func(f: FactionDef) -> String: return Names.of(f)))


## 这张图上根本没有用得上的地点：出征页不列
static func hidden(service: StringName, graph: MapGraph) -> bool:
	if graph == null or service == IMPRINT:
		return false
	var kind := SpecialtyRoute.RESOURCE if service == WAYBILL else &"shop" if service == ASSAY else &"rest"
	return not graph.node_ids().any(func(id: int) -> bool: return SpecialtyRoute.is_kind(graph.get_node(id), kind))


## 在神坛上用的（规则在 [JointAltar]）
static func is_altar(service: StringName) -> bool:
	return service in [RITE, LAMP]


## 现在不能选的原因（空 = 能选）。两种情报只在图上还有看不透的地方时有用；神坛上的两种要奉着神，
## 晶石献仪还要神坛能赐福、这位神会赐福。[param god] = 出征要奉的神，[param bless] = 万神院开放赐福没有
static func why(service: StringName, graph: MapGraph, god: FaithDef = null, bless: bool = false) -> String:
	if is_altar(service):
		if god == null:
			return UiText.t("spec.no_faith")
		if service == RITE and not bless:
			return UiText.t("field.prayer_locked")
		return UiText.t("joint.god_no_bless") if service == RITE and god.blessings.is_empty() else ""
	if service in [WAYBILL, REFUGE] and graph != null and not graph.node_ids().any(func(id: int) -> bool: return is_unknown(graph.get_node(id))):
		return UiText.t("joint.no_use")
	return ""


## 没揭开的随机点
static func is_unknown(node: MapNode) -> bool:
	return node != null and node.type == &"random" and String(node.content.get("resolved_type", "")) == ""


static func last(book: CommissionBook) -> StringName:
	return StringName(String(book.perks.get(LAST, ""))) if book != null else &""
