## P07-0 大地牌池基线（只读诊断，不改牌池）：按 [method LevelModule.eligible] 的判定顺序，给大地之神每张牌写「能不能出、为什么不能」，
## 并分进哪个候选（普通选牌 / 质变位）。[method why_not] 为空 <=> [method LevelModule.eligible] 为真（测试逐张对照，判定改了这里跟不上会红）。
## 试摆期间出征前 BAN 可写范围为空（[constant BAN_SCOPE]）：不占单局禁用、重选次数
class_name EarthPool
extends RefCounted

const GOD := &"earth"
## 试摆期间出征前 BAN 能写的牌（P07-0 不开 BAN）
const BAN_SCOPE: Array[StringName] = []


## 牌表里分组：qual 质变、upgrade 质变升级版、hidden 不进池、once 专属（只拿一次）、base 基础
static func group_of(r: LevelRules, cid: StringName) -> String:
	var row := r.card(cid)
	if bool(row.get("hidden", false)):
		return "hidden"
	if String(row.get("upgrade_of", "")) != "":
		return "upgrade"
	if bool(row.get("qual", false)):
		return "qual"
	if bool(row.get("once", false)):
		return "once"
	return "base"


## 牌表里所有大地之神的牌（id 升序）
static func ids(r: LevelRules) -> Array[StringName]:
	var out: Array[StringName] = []
	for cid in r.card_ids():
		if r.god_of(cid) == GOD:
			out.append(cid)
	return out


## 不能出的原因（空 = 能出）。顺序与 [method LevelModule.eligible] 一致
static func why_not(lv: LevelModule, cid: StringName) -> String:
	var r := lv.rules()
	var row := r.card(cid)
	if row.is_empty():
		return "no_row"
	if lv.removed.has(String(cid)):
		return "removed"
	if bool(row.get("hidden", false)):
		return "hidden"
	var run := lv.run_state()
	if run != null and not run.buff_defs.is_empty() and not run.buff_defs.has(cid):
		return "no_content"
	if (bool(row.get("once", false)) or r.is_qual(cid)) and lv.count_of(cid) > 0:
		return "taken"
	if int(row.get("max", 0)) > 0 and lv.count_of(cid) >= int(row["max"]):
		return "max"
	var g := r.god_of(cid)
	if g != &"" and g != lv.god():
		return "other_god"
	var after := String(row.get("after", ""))
	if after != "" and lv.count_of(StringName(after)) <= 0:
		return "after:" + after
	var up := String(row.get("upgrade_of", ""))
	if up != "" and lv.count_of(StringName(up)) <= 0:
		return "base:" + up
	for x in row.get("excludes", []):
		if lv.count_of(StringName(String(x))) > 0:
			return "excluded_by:" + String(x)
	if lv._removed_by_taken(cid):
		return "removed_by_taken"
	if lv.solo_card() != &"" and r.is_qual(cid):
		return "solo"
	if not lv._when_met(String(row.get("when", ""))):
		return "when:" + String(row.get("when", ""))
	if String(row.get("echo", "")) == String(LevelRules.ECHO_FASTER) and lv.echo_seconds() <= r.echo_min_seconds:
		return "echo_min"
	if not lv._requires_met(StringName(String(row.get("requires", "")))):
		return "requires:" + String(row.get("requires", ""))
	return ""


## 这张牌能出时进哪个候选：质变位（qual / upgrade）或普通选牌
static func pool_of(r: LevelRules, cid: StringName) -> String:
	return "qual" if r.is_qual(cid) else "normal"


## 一个状态下的全表：[{id, group, pool, eligible, why}]
static func table(lv: LevelModule) -> Array[Dictionary]:
	var r := lv.rules()
	var out: Array[Dictionary] = []
	for cid in ids(r):
		out.append({"id": cid, "group": group_of(r, cid), "pool": pool_of(r, cid), "eligible": lv.eligible(cid), "why": why_not(lv, cid)})
	return out


## 普通选牌里能出的通用牌（不属于任何神，奉神时和神的基础牌一个池子；质变位没有神的质变牌时改出通用牌）
static func generic_ids(lv: LevelModule) -> Array[StringName]:
	var r := lv.rules()
	var out: Array[StringName] = []
	for cid in r.card_ids():
		if r.god_of(cid) == &"" and not r.is_qual(cid) and lv.eligible(cid):
			out.append(cid)
	return out
