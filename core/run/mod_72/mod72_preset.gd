## MOD-72 预设：一份「出战目标」——角色、趟、布局修订、每个槽位（s1..s4）指向的件 UID（连同存时的件名、位置、朝向）。
## 写只在背包里（[Mod72Flow]）；读 / 有效性查询只读，不改背包、不补件、不按同名改绑。
## 失效分两层：整份（old_save 旧档缺字段 / other_char / other_trip）→ 所有槽停；单槽（gone 卸下 / replaced 同名换件 /
## moved 挪位或旋转）→ 只停这个槽，其余槽与被动照常。原规则的资格（贴不贴军功牌等）照旧由原 plan_of 判。
class_name Mod72Preset
extends RefCounted

const VERSION := 1
const FIELDS: Array[String] = ["char", "trip", "rev", "slots"]

const X_OK := ""
const X_OLD := "old_save"
const X_CHAR := "other_char"
const X_TRIP := "other_trip"
const X_NONE := "none"           # 没有预设
const X_GONE := "gone"           # 目标件不在背包
const X_REPLACED := "replaced"   # 同名新件（UID 不同），不改绑
const X_MOVED := "moved"         # 同一件但挪位 / 旋转过
const X_NOT_ON := "not_on"       # 写预设时选的件不在背包
const X_BAD := "bad"             # 写预设时槽位或秒数不对


## 由件名写一份预设：picks {s1: [件, 件], s2: 件, s3: 件, s3_sec: 秒, s4: [件, 件]}。返回 {why, preset}
static func make(bag: Dictionary, picks: Dictionary) -> Dictionary:
	var its := Mod72Bag.items(bag)
	var slots := {}
	for s in Mod72Keys.SLOT_ORDER:
		if not picks.has(s):
			continue
		var ks: Array = picks[s] if picks[s] is Array else [picks[s]]
		if ks.is_empty() or ks.size() > 2 or (s in ["s1", "s4"] and ks.size() != 2) or (s in ["s2", "s3"] and ks.size() != 1):
			return {"why": X_BAD, "preset": {}}
		var row := {"keys": [], "uids": [], "at": [], "rot": []}
		for k in ks:
			if not its.has(String(k)):
				return {"why": X_NOT_ON, "preset": {}}
			var it: Dictionary = its[String(k)]
			(row["keys"] as Array).append(String(k))
			(row["uids"] as Array).append(int(it["uid"]))
			(row["at"] as Array).append((it["at"] as Array).duplicate())
			(row["rot"] as Array).append(int(it["rot"]))
		if s == "s3":
			var sec := float(picks.get("s3_sec", P07MarcusFormation.S3_DELAYS[0]))
			if not P07MarcusFormation.S3_DELAYS.has(sec):
				return {"why": X_BAD, "preset": {}}
			row["sec"] = sec
		slots[s] = row
	return {"why": X_OK, "preset": {"v": VERSION, "char": String(bag.get("char", "")), "trip": int(bag.get("trip", 1)),
		"rev": int(bag.get("rev", 0)), "slots": slots}}


## 整份是否可用（"" = 可用）
static func whole_why(bag: Dictionary, preset: Dictionary) -> String:
	if preset.is_empty():
		return X_NONE
	for f in FIELDS:
		if not preset.has(f):
			return X_OLD
	if not (preset["slots"] is Dictionary):
		return X_OLD
	if String(preset["char"]) != String(bag.get("char", "")):
		return X_CHAR
	if int(preset["trip"]) != int(bag.get("trip", 1)):
		return X_TRIP
	return X_OK


## 一个槽的目标是否还在（"" = 在；只看件本身，不看原规则资格）
static func slot_why(bag: Dictionary, row: Dictionary, its: Dictionary = {}) -> String:
	if its.is_empty():
		its = Mod72Bag.items(bag)
	var keys: Array = row.get("keys", [])
	var uids: Array = row.get("uids", [])
	if keys.size() != uids.size() or keys.is_empty():
		return X_OLD
	for i in keys.size():
		var k := String(keys[i])
		if not its.has(k):
			return X_GONE
		var it: Dictionary = its[k]
		if int(it["uid"]) != int(uids[i]):
			return X_REPLACED
		var at: Array = (row.get("at", []) as Array)[i] if i < (row.get("at", []) as Array).size() else []
		var rot := int((row.get("rot", []) as Array)[i]) if i < (row.get("rot", []) as Array).size() else -1
		if at.size() != 2 or int(at[0]) != int(it["at"][0]) or int(at[1]) != int(it["at"][1]) or rot != int(it["rot"]):
			return X_MOVED
	return X_OK


## 有效性查询（只读）：{whole, rev_same, slots {s: why}, valid [s]}
static func check(bag: Dictionary, preset: Dictionary) -> Dictionary:
	var whole := whole_why(bag, preset)
	var out := {"whole": whole, "rev_same": whole == X_OK and int(preset["rev"]) == int(bag.get("rev", 0)), "slots": {}, "valid": []}
	var slots: Dictionary = preset.get("slots", {}) if preset.get("slots") is Dictionary else {}
	var its := Mod72Bag.items(bag)
	for s in Mod72Keys.SLOT_ORDER:
		if not slots.has(s):
			continue
		var why := whole if whole != X_OK else slot_why(bag, slots[s], its)
		out["slots"][s] = why
		if why == X_OK:
			(out["valid"] as Array).append(s)
	return out


## 给原演练的出战目标（件名）：有效槽给件名，其余槽清空（[] / ""），原演练按「没选」处理
static func picks_of(bag: Dictionary, preset: Dictionary) -> Dictionary:
	var c := check(bag, preset)
	var slots: Dictionary = preset.get("slots", {}) if preset.get("slots") is Dictionary else {}
	var out := {"s1": [], "s2": "", "s3": "", "s4": []}
	for s in c["valid"]:
		var ks: Array = slots[s]["keys"]
		if s in ["s1", "s4"]:
			out[s] = ks.duplicate()
		else:
			out[s] = String(ks[0])
		if s == "s3":
			out["s3_sec"] = float(slots[s].get("sec", P07MarcusFormation.S3_DELAYS[0]))
	return out


## 存读：深拷贝；缺字段原样保留（查询时记 old_save）
static func to_dict(preset: Dictionary) -> Dictionary:
	return preset.duplicate(true)


static func from_dict(d: Variant) -> Dictionary:
	return (d as Dictionary).duplicate(true) if d is Dictionary else {}
