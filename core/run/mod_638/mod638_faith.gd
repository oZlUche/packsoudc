## MOD-638 进点信仰计分（只读）。宿主 run_state 把 moved 喂成 travel 事件 {steps, first_visit, node_type}，
## 驱逐取消喂成不带 first_visit 的 travel 事件；EnterNodeDeed.gain：带 first_visit 且为真 → 岔路给 first_amount、别的给 0；
## first_visit 为假 → again_amount；不带 → 0。本卡不替换 first_visit，只把每一次分成五类分开列，并给出两种读法的点数供对照。
## 现有信仰数据里没有一位带 EnterNodeDeed（只登记在 run_registry），本卡用缺省 20 / 1 的一份单独算。
class_name Mod638Faith
extends RefCounted

const FIRST_JUNCTION := "first_junction"     # 头一回踩上岔路
const FIRST_PLAIN := "first_plain"     # 头一回踩上别的点
const USED_AGAIN := "used_again"     # 再踩用过的点（宿主 first_visit 假）
const UNRESOLVED_AGAIN := "unresolved_again"     # 再踩未结事件的点（宿主 first_visit 仍真）
const CANCELLED := "cancelled"     # 驱逐取消（不带 first_visit）


## 照宿主同一算式重建这一次的 travel 事件
static func payload(steps: int, first_visit: Variant, node_type: String) -> Dictionary:
	var d := {"steps": steps, "node_type": node_type}
	if first_visit != null:
		d["first_visit"] = bool(first_visit)
	return d


## 分类：[param host_first] 宿主的 first_visit（取消 = null），[param arrived_before] 本局之前真到过这个点
static func kind(host_first: Variant, arrived_before: bool, node_type: String) -> String:
	if host_first == null:
		return CANCELLED
	if not bool(host_first):
		return USED_AGAIN
	if arrived_before:
		return UNRESOLVED_AGAIN
	return FIRST_JUNCTION if node_type == "junction" else FIRST_PLAIN


## 宿主给几点（EnterNodeDeed.gain 原样调）
static func host_gain(deed: EnterNodeDeed, p: Dictionary) -> int:
	return deed.gain(&"travel", p)


## 两种读法：宿主（按 first_visit）与「按本局首次实际到达」（未结事件再入算再踩 → again_amount）。只列，不替换
static func readings(deed: EnterNodeDeed, k: String, p: Dictionary) -> Dictionary:
	var host := host_gain(deed, p)
	var actual := host
	if k == UNRESOLVED_AGAIN:
		actual = deed.again_amount
	return {"host": host, "actual": actual, "diff": actual - host}
