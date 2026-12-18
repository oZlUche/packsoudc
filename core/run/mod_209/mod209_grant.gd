## MOD-209 初次领取起始包：通用发放接口（标识 key + 包清单 ids），不接角色、不改清单。四步分开：
## 资格（[method eligible]：已领标记 bag_grants、清单逐行缺定义 / 非包）→ 物品创建与包架写入的副本预演（[method plan]：
## 空 MetaState 装一份同容量的包架副本与同一个 uid 计数，跑原 [method MetaState.grant_bags]）→ 真包架写入（原 grant_bags 一次）
## → 对账全对才写已领标记。原 [method MetaState.grant_starting_bags] 先记已领再发、插不进的就丢了领取资格；本层整批成功才记，
## 部分插入失败整批退回（拿走这次插入的、uid 计数退回）、不记已领。缺定义与非包照原样跳过、逐行报告。
## 借包（MOD-32）与首次套装（MetaState.grant / first_kit）不碰。提示（Mod209Config）关着照样授予。
## 账本 book = {v, done: {请求号: 回执}}
class_name Mod209Grant
extends RefCounted

const PREFIX := "mod209:"
const X_NO_KEY := "no_key"
const X_NO_RID := "no_request"
const X_ALREADY := "already"         # 这个标识已领过（含旧档）
const X_NOTHING := "nothing_valid"   # 清单里没有一只能进包架的包：不记已领
const X_ROOM := "no_room"            # 副本预演插不全：整批不发、不记已领
const X_STALE := "stale"             # 预演之后包架或 uid 计数变了
const X_DONE := "done"               # 同号重发：原回执
const X_MISMATCH := "mismatch"
const X_ROLLBACK := "rolled_back"    # 真包架插到一半失败（或对账不过）：整批退回、不记已领

const BLOCKED := [
	{"at": "MetaState.grant_starting_bags", "need": "marks bag_grants before inserting and ignores insert failures; MOD-209 marks only after the whole batch landed"},
	{"at": "setup screen _rebuild_board", "need": "calls grant_starting_bags(ch, items) directly; MOD-209 asks Mod209Grant.grant(meta, items, ch.id, ch.starting_bags, …)"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


static func _uid_next(meta: MetaState) -> int:
	return int(meta.to_dict().get("next_uid", 0))


## 包架版本：各只 {uid, def} + uid 计数
static func rack_stamp(meta: MetaState) -> String:
	return "%s@%d" % [hash(JSON.stringify(meta.rack.to_save())), _uid_next(meta)]


## 资格与逐行：{ok, why, rows: [{i, id, def_ok, bag, why}]}
static func eligible(meta: MetaState, items: ItemDatabase, key: StringName, ids: Array) -> Dictionary:
	var rows: Array = []
	for i in ids.size():
		var id := StringName(String(ids[i]))
		var def := items.get_def(id) if items != null else null
		var why := ""
		if def == null:
			why = "missing_def"
		elif not BagRack.holds(def):
			why = "not_bag"
		rows.append({"i": i, "id": String(id), "def_ok": def != null, "bag": why == "", "why": why})
	if key == &"":
		return {"ok": false, "why": PREFIX + X_NO_KEY, "rows": rows}
	if meta.bag_grants.has(key):
		return {"ok": false, "why": PREFIX + X_ALREADY, "rows": rows}
	if not rows.any(func(r: Dictionary) -> bool: return bool(r["bag"])):
		return {"ok": false, "why": PREFIX + X_NOTHING, "rows": rows}
	return {"ok": true, "why": "", "rows": rows}


static func _defs(items: ItemDatabase, ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(items.get_def(StringName(String(id))))     # 缺定义 = null，原 grant_bags 自己跳过
	return out


## 副本预演：空 MetaState 装一份同容量的包架（原有各只按原 uid）与同一个 uid 计数，跑原 grant_bags。
## {ok, why, rows, uids: 新编 uid（按清单顺序，只含进包架的）, given, counts_after, stamp}
static func plan(meta: MetaState, items: ItemDatabase, key: StringName, ids: Array) -> Dictionary:
	var e := eligible(meta, items, key, ids)
	if not bool(e["ok"]):
		return e
	var shadow := MetaState.new(meta.rules)
	shadow.rack = BagRack.new(meta.rack.id, meta.rack.capacity)
	for raw in meta.rack.items():
		var it := raw as ItemInstance
		var cp := ItemInstance.create(it.def, it.rotation)
		cp.uid = it.uid
		shadow.rack.insert(cp)
	shadow._next_uid = _uid_next(meta)
	var n := shadow.grant_bags(_defs(items, ids))
	var want := (e["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["bag"])).size()
	var uids: Array = []
	for raw in shadow.rack.items():
		if not meta.rack.has_item((raw as ItemInstance).uid):
			uids.append((raw as ItemInstance).uid)
	var out := {"ok": n == want, "why": "" if n == want else PREFIX + X_ROOM, "rows": e["rows"], "uids": uids, "given": n, "want": want,
		"counts_after": shadow.rack.counts(), "stamp": rack_stamp(meta), "key": String(key), "ids": ids.map(func(x: Variant) -> String: return String(x))}
	return out


## 发放：opts {fail_after: 测试注入，真包架插完第几只后当作插不进}。返回 {why, receipt, notice}
static func grant(meta: MetaState, items: ItemDatabase, cfg: Mod209Config, book: Dictionary, key: StringName, ids: Array, rid: String, opts: Dictionary = {}) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	var ids_s: Array = ids.map(func(x: Variant) -> String: return String(x))
	if done.has(rid):
		var old: Dictionary = done[rid]
		if String(old["key"]) != String(key) or JSON.stringify(old["ids"]) != JSON.stringify(ids_s):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + X_DONE, "receipt": old.duplicate(true)}
	var p := plan(meta, items, key, ids)
	if not bool(p["ok"]):
		return {"why": String(p["why"]), "plan": p}
	if rack_stamp(meta) != String(p["stamp"]):
		return {"why": PREFIX + X_STALE}
	var before_uid := _uid_next(meta)
	var before_rack: Array = meta.rack.items().map(func(x: ItemInstance) -> int: return x.uid)
	var defs := _defs(items, ids)
	if opts.has("fail_after"):     # 测试：真包架只收得下前几只
		meta.rack.capacity = meta.rack.item_count() + int(opts["fail_after"])
	var n := meta.grant_bags(defs)     # 原写入一次
	if opts.has("fail_after"):
		meta.rack.capacity = 0
	var got: Array = []
	for raw in meta.rack.items():
		if not before_rack.has((raw as ItemInstance).uid):
			got.append((raw as ItemInstance).uid)
	var bad := ""
	if n != int(p["want"]):
		bad = "partial"
	elif JSON.stringify(got) != JSON.stringify(p["uids"]) or JSON.stringify(meta.rack.counts()) != JSON.stringify(p["counts_after"]):
		bad = "plan"
	if bad != "":     # 整批退回：拿走这次进来的、uid 计数退回，不记已领
		meta.rack.begin_batch()
		for u in got:
			meta.rack.remove(int(u))
		meta.rack.end_batch()
		meta._next_uid = before_uid
		return {"why": PREFIX + X_ROLLBACK + ":" + bad, "plan": p, "inserted": n}
	meta.bag_grants.append(key)     # 全对才记已领（原入口先记）
	meta.changed.emit()
	var nw := cfg.notice_why()
	var rec := {"key": String(key), "ids": ids_s, "uids": got, "given": n, "rows": p["rows"], "notice_off": nw,
		"notice": {"given": n, "skipped": (p["rows"] as Array).filter(func(r: Dictionary) -> bool: return not bool(r["bag"])).size()} if nw == "" else {}}
	done[rid] = rec
	return {"why": "", "receipt": rec.duplicate(true), "notice": rec["notice"]}
