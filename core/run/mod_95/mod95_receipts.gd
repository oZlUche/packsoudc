## MOD-95：进度提交回执（套在 MOD-09 [Mod09Progress] 上）。原 [Mod09Ledger] 只留最近 512 个事件号，[member MetaState.settled_runs]
## 也有上限；本层给每笔战斗提交与整趟结算另记一条不裁剪的回执，键 = 存档@趟@类型@事件号，值 = 载荷签名、进度版本、实际写了哪几项。
##
## 提交（[method commit_battle] / [method settle]）依次核：
## 1. 回执本属于另一个存档 = other_save；
## 2. 已有回执：签名相同 = done（原回执，不再写）；签名不同 = mismatch（同号异参）；
## 3. 旧档迁入（[method migrate]）时留下的底：事件号在旧的 512 条里、同一趟战斗号不大于旧的最大号、整趟在旧 settled_runs 里 = legacy
##    （旧档缺明细，不推断可以再领）；
## 4. 请求带的进度版本 ver 不是当前版本 = stale_version（旧版本回写）；
## 5. 整趟：MetaState.settled_runs 已有这一趟 = settled_runs（不进原 absorb，免得它再警告一次）；
## 6. 交原 MOD-09：原账本见过这个号（回执开关关着时入的账）= ledger_seen；否则照原规则写，写完记回执、版本 +1。
## 关着回执开关 = 第 2、3、4 步不拦（原 MOD-09 的行为），回执仍照记，重新打开后裁剪掉的旧事件仍认得。
## 经验：战斗载荷里的经验写入由本层按 progress.xp 调（原 commit_battle 不管经验），只在这笔第一次入账时写；关着经验时入账 = 不写，之后不补。
## 写入失败（宿主存档没写成）：宿主回到存前的存档（账本、回执、进度一起回去）再按同一载荷重交 = 只入一次；
## 没回滚就重交 = done，原回执。
class_name Mod95Receipts
extends RefCounted

const X_OTHER_SAVE := "other_save"
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_LEGACY := "legacy"
const X_STALE := "stale_version"
const X_SETTLED := "settled_runs"
const X_LEDGER := "ledger_seen"
const X_NO_RESULT := "no_result"


static func new_book(save_id: String) -> Dictionary:
	return {"v": 1, "save": save_id, "ver": 0, "rows": {}, "legacy": {}}


static func key(save_id: String, run_id: String, kind: String, n: int) -> String:
	return "%s@%s@%s@%d" % [save_id, run_id, kind, n]


## 载荷签名：键排序后的 JSON 的哈希（数字一律按浮点比，读档前后一致）
static func sig(payload: Variant) -> String:
	return str(JSON.stringify(JSON.parse_string(JSON.stringify(payload)), "", true).hash())


## 旧档迁入：没有回执本时，从原账本与 settled_runs 记下底，之后这些事件一律 legacy
static func migrate(save_id: String, ledger: Mod09Ledger, meta: MetaState) -> Dictionary:
	var b := new_book(save_id)
	var lows := {}
	for ev in ledger.seen:
		var parts := String(ev).split(":")
		if parts.size() == 3 and parts[0] == "battle":
			lows[parts[1]] = maxi(int(lows.get(parts[1], 0)), int(parts[2]))
	b["legacy"] = {"seen": Array(ledger.seen).duplicate(), "floor": lows, "settled": Array(meta.settled_runs).duplicate() if meta != null else []}
	return b


static func look(book: Dictionary) -> Dictionary:
	var n := {"battle": 0, "settle": 0}
	for k in book["rows"]:
		var kind := String(book["rows"][k]["kind"])
		n[kind] = int(n.get(kind, 0)) + 1
	return {"save": book["save"], "ver": int(book["ver"]), "battles": n["battle"], "settles": n["settle"], "legacy": not (book["legacy"] as Dictionary).is_empty()}


static func _legacy(book: Dictionary, event: String, run_id: String, kind: String, n: int) -> bool:
	var lg: Dictionary = book["legacy"]
	if lg.is_empty():
		return false
	if (lg["seen"] as Array).has(event):
		return true
	if kind == "battle":
		return lg["floor"].has(run_id) and n <= int(lg["floor"][run_id])
	return (lg["settled"] as Array).has(run_id)


## 第 1～4 步；"" = 往下走。[param out] 里放原回执
static func _gate(book: Dictionary, cfg: Mod95Config, save_id: String, k: String, s: String, event: String, run_id: String, kind: String, n: int, opts: Dictionary) -> String:
	if String(book["save"]) != save_id:
		return X_OTHER_SAVE
	if not cfg.on(Mod95Keys.RECEIPTS):
		return ""
	var rows: Dictionary = book["rows"]
	if rows.has(k):
		return X_DONE if String(rows[k]["sig"]) == s else X_MISMATCH
	if _legacy(book, event, run_id, kind, n):
		return X_LEGACY
	if opts.has("ver") and int(opts["ver"]) != int(book["ver"]):
		return X_STALE
	return ""


static func _record(book: Dictionary, k: String, kind: String, run_id: String, n: int, s: String, wrote: Variant) -> Dictionary:
	book["ver"] = int(book["ver"]) + 1
	var row := {"kind": kind, "run": run_id, "n": n, "sig": s, "ver": int(book["ver"]), "wrote": wrote}
	(book["rows"] as Dictionary)[k] = row
	return row


## 一场胜利。[param payload] = 宿主这一笔的内容（场次、对手、胜负、经验数……）；[param writers] 同 MOD-09，另可有 "xp": Callable
static func commit_battle(book: Dictionary, ledger: Mod09Ledger, cfg: Mod95Config, save_id: String, run_id: String, index: int,
		payload: Dictionary, writers: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var ev := Mod09Ledger.battle_id(run_id, index)
	var k := key(save_id, run_id, "battle", index)
	var s := sig(payload)
	var why := _gate(book, cfg, save_id, k, s, ev, run_id, "battle", index, opts)
	if why == X_DONE:
		return {"why": why, "event": ev, "key": k, "duplicate": true, "wrote": [], "receipt": (book["rows"][k] as Dictionary).duplicate(true)}
	if why != "":
		return {"why": why, "event": ev, "key": k, "duplicate": true, "wrote": []}
	var r := Mod09Progress.commit_battle(ledger, cfg.c09, run_id, index, writers)
	if bool(r["duplicate"]):
		return {"why": X_LEDGER, "event": ev, "key": k, "duplicate": true, "wrote": []}
	var wrote: Array = Array(r["wrote"])
	var xp: Callable = writers.get("xp", Callable())
	if cfg.c09.on(Mod09Keys.XP) and xp.is_valid():
		xp.call()
		wrote.append("xp")
	var row := _record(book, k, "battle", run_id, index, s, wrote)
	return {"why": "", "event": ev, "key": k, "duplicate": false, "wrote": wrote, "receipt": row.duplicate(true)}


## 整趟结算（原 Mod09Progress.settle：MetaState.absorb + 图鉴 / 成就开关）
static func settle(book: Dictionary, ledger: Mod09Ledger, cfg: Mod95Config, meta: MetaState, result: RunResult, ach: Achievements,
		save_id: String, chapter: ChapterDef = null, death_refund_percent: int = 0, opts: Dictionary = {}) -> Dictionary:
	if meta == null or result == null or result.run_id == "":
		return {"why": X_NO_RESULT, "duplicate": true}
	var run_id := result.run_id
	var ev := Mod09Ledger.settle_id(run_id)
	var k := key(save_id, run_id, "settle", 0)
	var s := sig(result.to_dict())
	var why := _gate(book, cfg, save_id, k, s, ev, run_id, "settle", 0, opts)
	if why == X_DONE:
		return {"why": why, "event": ev, "key": k, "duplicate": true, "receipt": (book["rows"][k] as Dictionary).duplicate(true)}
	if why != "":
		return {"why": why, "event": ev, "key": k, "duplicate": true}
	if meta.settled_runs.has(run_id):
		return {"why": X_SETTLED, "event": ev, "key": k, "duplicate": true}
	if ledger.has(ev):
		return {"why": X_LEDGER, "event": ev, "key": k, "duplicate": true}
	var out := Mod09Progress.settle(ledger, cfg.c09, meta, result, ach, chapter, death_refund_percent)
	if bool(out["duplicate"]):
		return {"why": X_SETTLED, "event": ev, "key": k, "duplicate": true}
	var ab: Dictionary = out["absorbed"]
	var wrote := {"funds": int(ab.get("funds", 0)), "value": int(ab.get("value", 0)), "items": int(ab.get("items", 0)), "insight": int(ab.get("insight", 0)),
		"codex_lit": int(out["codex_lit"]), "achievements": (out["achievements"] as Array).duplicate(), "unlocks": (out["unlocks"] as Array).duplicate()}
	var row := _record(book, k, "settle", run_id, 0, s, wrote)
	out["why"] = ""
	out["key"] = k
	out["receipt"] = row.duplicate(true)
	return out
