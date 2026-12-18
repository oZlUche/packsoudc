## MOD-216 单件锁定与同类批量锁定：从原 [method ItemActions.lock] / [method ItemActions.lock_same] / [method ItemActions.same_kind] /
## [method ItemActions.pinned_guard] 提取动作资格、目标锁态与批量确认。范围严格是当前容器里同定义 ID（原 same_kind）。
## [method look_one] / [method look_same] 只读给单子：每行 {uid, def, 实例身份, 原锁态, 钉住}，目标锁态写死在单子里（原入口是「点一下翻一下」，
## 本层按目标设，重报不反向解锁）。[method confirm] 重核每一行（同号、同一实例、同定义、原锁态、钉住），任一行不符整单不改；
## 改完容器发一声 changed、回调叫一次（与原入口一样）。钉住的（随身之物）：单件整颗灰（原 pinned_guard）；批量里跳过不改。
## 基石（大地之神）锁不是玩家锁：解不开，单件灰。不写收藏（ItemFavorites）。出售与材料消耗只读对照，不在这里改。
## 账本 book = {v, done: {请求号: 回执}}
class_name Mod216Lock
extends RefCounted

const PREFIX := "mod216:"
const X_NO_RID := "no_request"
const X_PINNED := "pinned"
const X_STONE := "stone"            # 基石锁：解不开
const X_BATCH_OFF := "batch_off"    # 批量入口关着（单件照常）
const X_NOTHING := "nothing"        # 批量里能改的一件都没有（全是钉住的）
const X_STALE := "stale"            # 重核不符：换了实例 / 锁态变了 / 不在这个容器 / 钉住变了
const X_DONE := "done"
const X_MISMATCH := "mismatch"

const BLOCKED := [
	{"at": "ItemActions.lock / lock_same", "need": "toggle at click time from the live state (a second report flips back); MOD-216 sets the target written in the ticket"},
	{"at": "ItemActions.lock_same", "need": "also flips pinned items of the same id (pinned_guard only greys the hovered one); MOD-216 skips pinned rows"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}}


static func _row(inst: ItemInstance) -> Dictionary:
	return {"uid": inst.uid, "def": String(inst.def.id), "obj": inst.get_instance_id(), "locked": inst.is_locked_by_player(),
		"player_lock": bool(inst.state.get(ItemInstance.LOCKED_KEY, false)), "pinned": inst.is_pinned(), "stone": inst.is_stone()}


## 单件：{ok, why, kind: one, target, rows: [行], container}
static func look_one(inst: ItemInstance, container: ItemContainer) -> Dictionary:
	var row := _row(inst)
	var out := {"kind": "one", "rows": [row], "target": not bool(row["locked"]), "container": container.id if container != null else -1}
	if inst.is_pinned():
		out.merge({"ok": false, "why": PREFIX + X_PINNED})
	elif inst.is_stone():
		out.merge({"ok": false, "why": PREFIX + X_STONE})
	else:
		out.merge({"ok": true, "why": ""})
	return out


## 同类：原 same_kind（当前容器同定义 ID，含它自己）；全锁着 = 目标解锁，否则 = 目标锁定。钉住的、基石的列出但跳过
static func look_same(inst: ItemInstance, container: ItemContainer, cfg: Mod216Config) -> Dictionary:
	var same := ItemActions.same_kind(inst, container)
	var all_on := same.all(func(i: ItemInstance) -> bool: return i.is_locked_by_player())
	var rows: Array = []
	var skipped: Array = []
	for raw in same:
		var r := _row(raw as ItemInstance)
		if bool(r["pinned"]) or (bool(r["stone"]) and all_on):
			skipped.append(r)
		else:
			rows.append(r)
	var out := {"kind": "same", "rows": rows, "skipped": skipped, "target": not all_on, "container": container.id if container != null else -1}
	var bw := cfg.batch_why()
	if inst.is_pinned():
		out.merge({"ok": false, "why": PREFIX + X_PINNED})
	elif bw != "":
		out.merge({"ok": false, "why": PREFIX + X_BATCH_OFF, "batch_off": bw})
	elif rows.is_empty():
		out.merge({"ok": false, "why": PREFIX + X_NOTHING})
	else:
		out.merge({"ok": true, "why": ""})
	return out


static func _key(ticket: Dictionary) -> String:
	return JSON.stringify([ticket.get("kind", ""), ticket.get("container", -1), ticket.get("target", false), (ticket.get("rows", []) as Array).map(func(r: Dictionary) -> Array: return [r["uid"], r["obj"]])])


## 确认：重核每一行，全符才按目标设；任一行不符整单不改。[param after] 改完叫一次（存档、刷新）。返回 {why, receipt}
static func confirm(container: ItemContainer, cfg: Mod216Config, book: Dictionary, ticket: Dictionary, rid: String, after: Callable = Callable()) -> Dictionary:
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var done: Dictionary = book["done"]
	if done.has(rid):
		if String(done[rid]["key"]) != _key(ticket):
			return {"why": PREFIX + X_MISMATCH}
		return {"why": PREFIX + X_DONE, "receipt": (done[rid] as Dictionary).duplicate(true)}
	if not bool(ticket.get("ok", false)):
		return {"why": String(ticket.get("why", PREFIX + X_STALE))}
	if String(ticket["kind"]) == "same" and cfg.batch_why() != "":
		return {"why": PREFIX + X_BATCH_OFF}
	if container == null or container.id != int(ticket["container"]):
		return {"why": PREFIX + X_STALE + ":container"}
	var insts: Array = []
	for r in ticket["rows"]:
		var inst: ItemInstance = container.get_item(int(r["uid"]))
		if inst == null or inst.get_instance_id() != int(r["obj"]) or String(inst.def.id) != String(r["def"]):
			return {"why": PREFIX + X_STALE + ":%d" % int(r["uid"])}
		if inst.is_locked_by_player() != bool(r["locked"]) or inst.is_pinned() != bool(r["pinned"]) or inst.is_stone() != bool(r["stone"]):
			return {"why": PREFIX + X_STALE + ":%d" % int(r["uid"])}
		insts.append(inst)
	var target := bool(ticket["target"])
	var changed: Array = []
	for inst in insts:
		var it := inst as ItemInstance
		if it.is_locked_by_player() != target:
			it.set_locked(target)
			changed.append(it.uid)
	container.changed.emit()     # 与原入口一样：容器一声、回调一次
	if after.is_valid():
		after.call()
	var rec := {"key": _key(ticket), "kind": String(ticket["kind"]), "target": target, "uids": changed, "skipped": (ticket.get("skipped", []) as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))}
	done[rid] = rec
	return {"why": "", "receipt": rec.duplicate(true)}
