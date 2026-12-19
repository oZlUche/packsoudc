## MOD-462：跨容器读回后的正式物品编号续接。
## 独立模型：下一件 = max(读档前的计数, 成功还原的最高号 + 1)；定义为空（对账清空）或未知的条目不还原、不占号，单列为跳过项；
## 同号出现两次（同档重复读或坏档重号）只报来源，不重编。预览编号（PREVIEW_UID_BASE 以上）不是正式号。
## 实际：用隔离物品库按给定顺序读回网格 / 列表，读宿主计数，再新建几件看是否撞号、是否倒拨。
class_name Mod462Counter
extends RefCounted

const K := preload("res://core/run/mod_462/mod462_keys.gd")


## 宿主当前的下一个正式编号（只读）
static func next_uid() -> int:
	return ItemInstance._next_uid


## 一份存档：[{kind: "grid" | "stash", data: 容器字典}]，按顺序读
static func model(counter: int, save: Array, known: Array) -> Dictionary:
	var top := 0
	var restored: Array = []
	var skipped: Array = []
	var seen := {}
	var dup: Array = []
	for c in save:
		for raw in (c["data"] as Dictionary).get("items", []):
			var d := raw as Dictionary
			var uid := int(d.get("uid", 0))
			var def := String(d.get("def", ""))
			if def == "":
				skipped.append({"uid": uid, "why": "cleared", "from": int(c["data"].get("id", 0))})
				continue
			if not known.has(def):
				skipped.append({"uid": uid, "why": "unknown", "from": int(c["data"].get("id", 0))})
				continue
			restored.append(uid)
			top = maxi(top, uid)
			if seen.has(uid):
				dup.append({"uid": uid, "from": [seen[uid], int(c["data"].get("id", 0))]})
			else:
				seen[uid] = int(c["data"].get("id", 0))
	return {"next": maxi(counter, top + 1), "restored": restored, "skipped": skipped, "dup": dup}


## 按顺序读回，返回 {containers, uids（读回的，按读的先后）, next}
static func read(save: Array, db: ItemDatabase) -> Dictionary:
	var out: Array = []
	var uids: Array = []
	for c in save:
		var data := c["data"] as Dictionary
		var box: ItemContainer
		if c["kind"] == "grid":
			box = GridInventory.from_dict(data, db)
		else:
			box = ItemStash.from_dict(data, db)
		out.append(box)
		for it in box.items():
			uids.append((it as ItemInstance).uid)
	return {"containers": out, "uids": uids, "next": next_uid()}


## 新建 [param n] 件：返回 {uids, clash（与 [param taken] 撞号的）, monotonic}
static func fresh(def: ItemDef, n: int, taken: Array) -> Dictionary:
	var made: Array = []
	var clash: Array = []
	for i in n:
		var u := ItemInstance.create(def).uid
		made.append(u)
		if taken.has(u):
			clash.append(u)
	var mono := true
	for i in range(1, made.size()):
		if int(made[i]) <= int(made[i - 1]):
			mono = false
	return {"uids": made, "clash": clash, "monotonic": mono}


static func detail(m: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := {"next_same": int(m["next"]) == int(got["next"]), "skipped": m["skipped"], "dup": m["dup"]}
	out.merge(k)
	return out
