## 联合服务的名单和字。作者 2027-01-02 取消：新的一局不再提供，出征页、试阵台、百科都撤了。
## 留着这些，是为了让带着它出发的旧存档按原进度走完那一趟（局内的那一半在 [JointModule]）；下一趟就没有了
class_name JointServices
extends RefCounted

const WAYBILL := &"waybill"     # 后勤 × 地图：行路图
const HOTPOT := &"hotpot"     # 灰灯 × 垦户：一锅两吃
const REFUGE := &"refuge"     # 地图 × 灰灯：避难小径

const RITE := &"rite"     # 魔协 × 万神院：晶石献仪
const LAMP := &"lamp"     # 万神院 × 灰灯：灯下施食

const ECOLOGY := &"ecology"     # 地图 × 猎盟：生态分布图（JOINT-04，看野兽的两种规则在 [JointTrail]，店里的两种在 [JointMarket]）
const TRAIL := &"trail"     # 猎盟 × 垦户：兽径护田
const SEEDS := &"seeds"     # 垦户 × 使团：种苗集市
const ORDER := &"order"     # 使团 × 后勤：回程配货
const IMPRINT := &"imprint"     # 后勤 × 万神院：刻印试样
const ASSAY := &"assay"     # 魔协 × 使团：晶货鉴样
const GLAND := &"gland"     # 猎盟 × 魔协：腺体分离

const ALL: Array[StringName] = [WAYBILL, HOTPOT, REFUGE, RITE, LAMP, ECOLOGY, TRAIL, SEEDS, ORDER, IMPRINT, ASSAY, GLAND]
## 一共几档
const TIERS := 3


static func name_of(service: StringName) -> String:
	return UiText.t("joint.%s" % service)


static func text_of(service: StringName, p_tier: int) -> String:
	return UiText.t("joint.%s_text_%d" % [service, clampi(p_tier, 1, TIERS)])


## 在神坛上用的（规则在 [JointAltar]）
static func is_altar(service: StringName) -> bool:
	return service in [RITE, LAMP]


## 没揭开的随机点
static func is_unknown(node: MapNode) -> bool:
	return node != null and node.type == &"random" and String(node.content.get("resolved_type", "")) == ""

