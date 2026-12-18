## MOD-262：包架同类选择与旧档实例恢复（只读）。
##
## 原版：[method BagRack.kinds] 按第一只进来的先后列种类，[method BagRack.first_of] 拿同种的第一只；
## [method BagRack.from_save] 认「id → uid 数组」，也认旧版只记只数（这时每只问发号器要新 uid），
## 定义没了或不该进包架（信仰护符归仓库，[method MetaState.keeps]）都跳过记进 lost。
## 这里：按种类给顺序与首件 UID；取件前按 UID 验证所选的那只还在原位（不拿同名后件顶）；
## 读档前预览每个键会怎么读、要新发几个号（不调用发号器），读后与原版结果逐只对账。
class_name Mod262Rack
extends RefCounted

const K := preload("res://core/run/mod_262/mod262_keys.gd")


## 种类视图：[{id, uids（包架顺序）, first, count}]，按 kinds 顺序
static func view(rack: BagRack, raw: Variant = {}) -> Dictionary:
	var key := K.resolve(raw)
	var out := {"on": key["on"], "why": key["why"]}
	if not key["on"]:
		return out
	var rows: Array = []
	for id in rack.kinds():
		var uids: Array = []
		for x in rack.items():
			var inst := x as ItemInstance
			if inst.def.id == id:
				uids.append(inst.uid)
		var first := rack.first_of(id)
		rows.append({"id": String(id), "uids": uids, "first": first.uid if first != null else -1, "count": rack.count_of(id)})
	out["kinds"] = rows
	return out


## 选定：记下要取的那只（UID、种类、在包架里的位置）
static func pick(rack: BagRack, id: StringName) -> Dictionary:
	var inst := rack.first_of(id)
	if inst == null:
		return {"uid": -1, "id": String(id), "index": -1}
	return {"uid": inst.uid, "id": String(id), "index": rack.index_of(inst.uid)}


## 取件前验证：所选的那只还在、种类没变、位置没挪。不以同名后件顶替
static func check(rack: BagRack, picked: Dictionary) -> Dictionary:
	var uid := int(picked.get("uid", -1))
	if uid < 0:
		return {"ok": false, "why": "none"}
	var inst := rack.get_item(uid)
	if inst == null:
		return {"ok": false, "why": "gone"}
	if String(inst.def.id) != String(picked.get("id", "")):
		return {"ok": false, "why": "kind_changed"}
	if rack.index_of(uid) != int(picked.get("index", -1)):
		return {"ok": false, "why": "moved"}
	return {"ok": true, "why": "ok", "uid": uid}


## 读档预览（不调用发号器）：每个键 {key, form: uids / count / bad, status: ok / missing_def / to_warehouse / not_bag, keep, need_new}
static func preview(d: Dictionary, db: ItemDatabase) -> Dictionary:
	var rows: Array = []
	var need := 0
	var lost: Array = []
	for k in d:
		var key := String(k)
		var v: Variant = d[k]
		var form := "bad"
		if v is Array:
			form = "uids"
		elif v is int or v is float:
			form = "count"
		var def := db.get_def(StringName(key)) if db != null else null
		var status := "ok"
		if def == null:
			status = "missing_def"
		elif not def.is_bag:
			status = "not_bag"
		elif MetaState.keeps(def):
			status = "to_warehouse"
		var keep: Array = []
		var new_n := 0
		if status == "ok":
			if form == "uids":
				for u in v:
					keep.append(int(u))
			elif form == "count":
				new_n = maxi(0, int(v))
		else:
			lost.append(key)
		need += new_n
		rows.append({"key": key, "form": form, "status": status, "keep": keep, "need_new": new_n})
	return {"rows": rows, "need_new": need, "lost": lost}


## 读后对账：原版读回的包架与预览是否一致（保留的 uid 逐只在、新号个数对、lost 一样）
static func diff(p: Dictionary, rack: BagRack, lost: Array) -> Dictionary:
	var kept_ok := true
	var known := {}
	for r in p["rows"]:
		for u in r["keep"]:
			known[int(u)] = true
			var inst := rack.get_item(int(u))
			if inst == null or String(inst.def.id) != String(r["key"]):
				kept_ok = false
	var fresh: Array = []
	for x in rack.items():
		var inst := x as ItemInstance
		if not known.has(inst.uid):
			fresh.append(inst.uid)
	return {"kept_ok": kept_ok, "fresh": fresh, "fresh_ok": fresh.size() == int(p["need_new"]), "lost_ok": lost == p["lost"]}
