## MOD-108 战后装备破损与碎片落地：在 MOD-96 一致提交（原 WearModule.shatter、真实背包棋盘与地面 ItemStash）之上，
## 按「战斗号@原件 UID」给出每件破损的安置结果，背包、地面与破损记录同批交回；表现层只读已提交的结果。
## 原溢出规则照旧（WearModule.shatter）：碎片占原件原点、朝向 0；放不下进地面；地面也放不下 = 原件留在原位（改名「破碎的…」）。
## 本卡不另设键：耐久、军功按 MOD-08 键，整批提交按 MOD-96 键；「演出」是宿主的表现开关（opts.show），只管发不发通知，不碰实物。
## 账本 book = {v, done: {战斗号: 批}, busy: 正在结算的战斗号}；批 = {battle, rows: [安置行], board: 摘要, ground: 摘要, honor, wear, show}
## dispatch116：安置行只存稳定标识与前后状态（before / after = {def, charges}），名字在显示时由 [method label] 翻译；
## 演出关着结算的那一场，破损通知标成 muted（留在 MOD-96 回执本里可查），以后演出开回来也不追播。
## 补件（acceptance 四线 #1983）：muted 条仍带 sent = true（兼容 MOD-96 原件按 sent 去重，不改原件），另记 muted_why；
## 统计（[method stats]）里 muted 不算已展示。
class_name Mod108Place
extends RefCounted

const PREFIX := "mod108:"
const X_DONE := "done"
const X_BUSY := "busy"
const X_CHECK := "check"           # 写完对不上（安置行与容器不一致）：整批退回
const X_OFF := "commit_off"        # MOD-96 一致提交关着：原 MOD-08 逐件写，没有批结果可交
const MUTED_SHOW_OFF := "show_off" # muted_why：结算那一场演出关着

const BLOCKED := [
	{"at": "Mod96Commit.commit receipt.broken", "need": "rows carry no ground index, no kept-name and no container digest; MOD-108 builds the placement batch from the real board and ground after the commit"},
	{"at": "break notices (presentation)", "need": "must read Mod108Place batch rows; a notice never creates or moves an item"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}, "busy": ""}


## 容器摘要：背包每件 {uid, def, at, rot, charges, honor}，地面按顺序每件 {uid, def}
static func board_digest(board: GridInventory) -> Array:
	var out: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		out.append({"uid": inst.uid, "def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation, "charges": inst.charges(), "honor": GrowthProfile.honor_of(inst)})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["uid"]) < int(y["uid"]))
	return out


static func ground_digest(ground: ItemStash) -> Array:
	var out: Array = []
	if ground != null:
		for raw in ground.items():
			var inst := raw as ItemInstance
			out.append({"uid": inst.uid, "def": String(inst.def.id)})
	return out


## 背包与地面的快照（整批退回用）
static func _snap(board: GridInventory, ground: ItemStash) -> Dictionary:
	var b: Array = []
	for raw in board.items():
		var inst := raw as ItemInstance
		b.append([inst, inst.origin, inst.rotation, inst.state.duplicate(true), inst.placed_seq])
	var g: Array = []
	if ground != null:
		for raw in ground.items():
			g.append(raw)
	return {"board": b, "ground": g}


static func _undo(board: GridInventory, ground: ItemStash, s: Dictionary) -> void:
	var had := {}
	for row in s["board"]:
		had[(row[0] as ItemInstance).uid] = true
	for raw in board.items():     # 结算时新放上的碎片拿走
		if not had.has((raw as ItemInstance).uid):
			board.remove((raw as ItemInstance).uid)
	for row in s["board"]:     # 换掉 / 消失的原件按原位放回；状态与置入序号还原
		var inst: ItemInstance = row[0]
		inst.state = (row[3] as Dictionary).duplicate(true)
		if not board.has_item(inst.uid):
			board.place(inst, row[1], int(row[2]))
		inst.placed_seq = int(row[4])
	if ground != null:
		var kept := {}
		for inst in s["ground"]:
			kept[(inst as ItemInstance).uid] = true
		for raw in ground.items():
			if not kept.has((raw as ItemInstance).uid):
				ground.remove((raw as ItemInstance).uid)


## 结算一场。cfg / book96 / opening / f / applied 同 [method Mod96Commit.commit]；opts：
## {ground: ItemStash, show: 演出开（默认开，关 = 不发通知）, send: (notice) -> bool, break_check: 测试注入，写完后让核对不过}
static func settle(board: GridInventory, db: ItemDatabase, cfg: Mod96Config, book96: Dictionary, book: Dictionary, opening: Dictionary,
		f: Dictionary, applied: Array, opts: Dictionary = {}) -> Dictionary:
	var ev := String(f.get("event", ""))
	var ground: ItemStash = opts.get("ground") as ItemStash
	var send: Callable = opts.get("send", Callable())
	var show := bool(opts.get("show", true))
	if not cfg.on(Mod96Keys.COMMIT):     # 关批处理：走原逐件写；批处理过的场由原事件账拦下，不双写
		return {"why": PREFIX + X_OFF, "original": Mod96Commit.commit(board, db, cfg, book96, opening, f, applied, Callable(), {"ground": ground})}
	if (book["done"] as Dictionary).has(ev):
		var sent := _notify(book96, show, send)
		return {"why": PREFIX + X_DONE, "batch": (book["done"][ev] as Dictionary).duplicate(true), "sent": sent}
	if ev != "" and String(book["busy"]) == ev:
		return {"why": PREFIX + X_BUSY}
	var charges := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		charges[inst.uid] = inst.charges()
	var s := _snap(board, ground)
	var keep96: Dictionary = book96.duplicate(true)
	var keep_applied := applied.duplicate()
	book["busy"] = ev
	var r := Mod96Commit.commit(board, db, cfg, book96, opening, f, applied, Callable(), {"ground": ground})
	if String(r["why"]) != "":
		book["busy"] = ""
		return {"why": String(r["why"]), "commit": r}
	var rec: Dictionary = r["receipt"]
	var rows: Array = []
	var bad := ""
	for b in rec["broken"]:
		var uid := int(b["uid"])
		var row := {"key": "%s@%d" % [ev, uid], "battle": ev, "uid": uid, "def": String(b["def"]),
			"before": {"def": String(b["def"]), "charges": int(charges.get(uid, -1))},
			"result": String(b["result"]), "shard_uid": int(b["into_uid"]), "shard": String(b["into"]), "at": b["at"], "ground_index": -1,
			"after": {"def": "", "charges": -1}}
		match row["result"]:
			"board":
				var sh := board.get_item(int(row["shard_uid"]))
				if sh == null:
					bad = row["key"]
				else:
					row["at"] = [sh.origin.x, sh.origin.y]
					row["after"] = {"def": String(sh.def.id), "charges": sh.charges()}
			"ground":
				var gi := ground.index_of(int(row["shard_uid"])) if ground != null else -1
				if gi < 0 or board.has_item(uid):
					bad = row["key"]
				row["ground_index"] = gi
				row["at"] = []
				if gi >= 0:
					var gs := ground.get_item(int(row["shard_uid"]))
					row["after"] = {"def": String(gs.def.id), "charges": gs.charges()}
			"kept":
				var orig := board.get_item(uid)
				if orig == null:
					bad = row["key"]
				else:
					row["after"] = {"def": String(orig.def.id), "charges": orig.charges()}     # 原件留着：显示时带「破碎的」
			"vanished":
				if board.has_item(uid):
					bad = row["key"]
		rows.append(row)
	if bad == "" and opts.has("break_check"):
		bad = String(opts["break_check"])
	if bad != "":     # 整批退回：背包、地面、MOD-96 回执本与事件账都回到结算前
		_undo(board, ground, s)
		book96.clear()
		book96.merge(keep96)
		applied.clear()
		applied.append_array(keep_applied)
		book["busy"] = ""
		return {"why": PREFIX + X_CHECK + ":" + bad}
	var batch := {"battle": ev, "rows": rows, "board": board_digest(board), "ground": ground_digest(ground), "honor": rec["honor"], "wear": rec["wear"], "show": show}
	book["done"][ev] = batch
	book["busy"] = ""
	if not show:     # 关演出：这一场的通知标 muted，不追播；条目留着可查
		for nk in book96["notices"]:
			var note: Dictionary = book96["notices"][nk]
			if String(note.get("battle", "")) == ev and not bool(note.get("sent", false)):
				note["sent"] = true      # 兼容 MOD-96 原件去重：不再发
				note["muted"] = true
				note["muted_why"] = MUTED_SHOW_OFF
	var n := _notify(book96, show, send)
	return {"why": "", "batch": batch.duplicate(true), "sent": n}


## 通知统计（只读）：shown = 真发出去的（sent 且非 muted）；muted = 关演出不播的（旧档只有 muted 没有原因 = 记 "legacy"）；
## pending = 还没发的。[param battle] 非空 = 只算那一场
static func stats(book96: Dictionary, battle: String = "") -> Dictionary:
	var out := {"shown": 0, "muted": 0, "pending": 0, "why": {}}
	for nk in book96.get("notices", {}):
		var note: Dictionary = book96["notices"][nk]
		if battle != "" and String(note.get("battle", "")) != battle:
			continue
		if bool(note.get("muted", false)):
			out["muted"] = int(out["muted"]) + 1
			var why := String(note.get("muted_why", "legacy"))
			out["why"][why] = int(out["why"].get(why, 0)) + 1
		elif bool(note.get("sent", false)):
			out["shown"] = int(out["shown"]) + 1
		else:
			out["pending"] = int(out["pending"]) + 1
	return out


static func _notify(book96: Dictionary, show: bool, send: Callable) -> int:
	if not show or not send.is_valid():
		return 0
	return int(Mod96Commit.notify(book96, send)["sent"])


## 显示时翻译：[param side] = "before" | "after"。原件还在时按实例（附魔、生长前缀齐）；否则按定义 + 耐久前缀
static func label(row: Dictionary, db: ItemDatabase, side: String, live: ItemInstance = null, lang: String = "") -> String:
	if live != null:
		return Names.of_item(live, lang)
	var st: Dictionary = row.get(side, {})
	var def := db.get_def(StringName(String(st.get("def", "")))) if String(st.get("def", "")) != "" else null
	if def == null:
		return ""
	var wear := def.wear.prefix_for(int(st.get("charges", 0)), lang) if def.wear != null and int(st.get("charges", -1)) >= 0 else ""
	return wear + Names.of(def, lang)


## 表现层读：某场某件的安置（没结算 = {}）
static func row_of(book: Dictionary, battle: String, uid: int) -> Dictionary:
	var b: Dictionary = book["done"].get(battle, {})
	for row in b.get("rows", []):
		if int(row["uid"]) == uid:
			return (row as Dictionary).duplicate(true)
	return {}
