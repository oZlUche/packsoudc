## MOD-102 炼金分解：预览与确认分开（真实 MetaState 仓库 / 食材仓库、原 Alchemy 规则与 GameFlow 服务，不改它们）。
## preview 只读：按请求的 UID 逐件定清单 —— 能不能丢由原 Alchemy.why_not 判（锁着的、不在的记 skipped），每件绑定
## {容器、页、位置、朝向、定义、尘值、封顶、单件尘、是否要危险确认、状态}，合计用原 GameFlow.alchemy_preview 算（逐件之和对得上才给 ticket）。
## confirm 先重查开关（本层 + MOD-05 宿主），再照 ticket 的请求重新预览逐件比对（换件、挪位、改状态、锁 / 解锁、折损变都算过期），
## 全过才交原 GameFlow.dissolve_items 一次；旧报价不替代确认。
## 中断：落账前先在回执本记 pending（宿主先存本再调原服务）；同号重试时按「件都没了且尘 = 前 + 预计」认成已落账、补回执，
## 「件都在且尘没动」认成没落账、照常确认，其余 = 待核，不再发。同号同单重发 = 原回执；同号异单 = mismatch。
class_name Mod102Alchemy
extends RefCounted

const PREFIX := "mod102:"
const X_OFF := "off"
const X_EMPTY := "empty"
const X_DUP := "duplicate"          # 同一 UID 在请求里出现两次（原服务静默去重，本层拒）
const X_STALE := "stale"            # 预览后换件 / 挪位 / 改状态 / 锁 / 折损变
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_NO_RID := "no_request"
const X_PENDING := "pending"        # 上一次在落账前后断了，重试认不出 = 待核
const X_RESULT := "result"          # 原服务实得与预计不一致（不该出现；记待核）
const X_GUARDED := "guarded"        # 清单里有要危险确认的（剧情独有一类、手上委托要交的），宿主原确认入口没过
const SKIP_GONE := "gone"

const BLOCKED := [
	{"at": "GameFlow.dissolve_items / Mod05CampHost.dissolve_items", "need": "dissolve at once from a uid list with no preview ticket or request id; the host must call Mod102Alchemy.preview then confirm"},
	{"at": "alchemy page danger prompt", "need": "rows marked guarded must pass the original danger confirmation; the host passes guarded_ok only after it"},
	{"at": "GameFlow.alchemy_preview", "need": "silently drops repeated uids and locked items; Mod102Alchemy.preview lists them (duplicate refused, locked skipped)"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "jobs": {}}


static func _host(flow: GameFlow, cfg: Mod102Config) -> Mod05CampHost:
	return Mod05CampHost.new(flow, cfg.s05)


static func _gate(flow: GameFlow, cfg: Mod102Config, action: String) -> String:
	if not cfg.on():
		return PREFIX + X_OFF + ":" + cfg.why_off()
	var r := _host(flow, cfg).ask(action)
	return "" if bool(r["ok"]) else PREFIX + X_OFF + ":" + String(r["why"])


static func _row(flow: GameFlow, inst: ItemInstance, p_loss: float, hand_in: Dictionary) -> Dictionary:
	var meta := flow.meta
	var v := Alchemy.dust_value_of(inst)
	var cap := Alchemy.forged_cap(inst.def, flow.items)
	var row := {"uid": inst.uid, "src": "warehouse" if meta.warehouse.has_item(inst.uid) else "pantry", "def": String(inst.def.id),
		"value": v, "cap": cap, "capped": cap >= 0 and Alchemy.yield_of(v, 1, p_loss) > cap, "one": Alchemy.dust_of_one(inst, p_loss, flow.items),
		"guarded": Alchemy.guarded(meta, inst, null, hand_in), "funds": MetaState.sell_price_of(inst, flow.sell_ratio()),
		"at": [inst.origin.x, inst.origin.y], "rot": inst.rotation, "state": inst.state.duplicate(true)}
	row["page"] = meta.warehouse.page_of(inst.uid) if row["src"] == "warehouse" else -1
	return row


static func _stamp(row: Dictionary) -> String:
	return JSON.stringify([row["uid"], row["src"], row["page"], row["at"], row["rot"], row["def"], row["value"], row["cap"], row["guarded"], row["state"]])


## 本层逐件算合计（封顶的单算按顶加，其余合起来折）—— 与原 Alchemy.preview 同式，用来对账
static func sum_of(rows: Array, p_loss: float) -> int:
	var free_v := 0
	var free_n := 0
	var capped := 0
	for row in rows:
		if bool(row["capped"]):
			capped += int(row["cap"])
		else:
			free_v += int(row["value"])
			free_n += 1
	return Alchemy.yield_of(free_v, free_n, p_loss) + capped


## 只读预览。返回 {ok, why, rows, skipped: [{uid, why}], count, value, dust, funds, loss, orig, ticket: {uids, stamps, skipped, count, dust, loss}}
static func preview(flow: GameFlow, cfg: Mod102Config, uids: Array) -> Dictionary:
	var meta := flow.meta
	var out := {"ok": false, "why": "", "rows": [], "skipped": [], "count": 0, "value": 0, "dust": 0, "funds": 0, "loss": 0.0, "orig": {}, "ticket": {}}
	var g := _gate(flow, cfg, "alchemy.preview")
	if g != "":
		out["why"] = g
		return out
	var seen := {}
	var want: Array = []
	for raw in uids:
		var uid := int(raw)
		if seen.has(uid):
			out["why"] = PREFIX + X_DUP + ":%d" % uid
			return out
		seen[uid] = true
		want.append(uid)
	var p_loss := Alchemy.loss(meta)
	out["loss"] = p_loss
	var hand_in := Alchemy.hand_in_uids(meta)
	for uid in want:
		var inst := Alchemy.held(meta, uid)
		if inst == null:
			(out["skipped"] as Array).append({"uid": uid, "why": SKIP_GONE})
			continue
		var why := Alchemy.why_not(inst)
		if why != "":
			(out["skipped"] as Array).append({"uid": uid, "why": why})
			continue
		(out["rows"] as Array).append(_row(flow, inst, p_loss, hand_in))
	if (out["rows"] as Array).is_empty():
		out["why"] = PREFIX + X_EMPTY
		return out
	var picked: Array = (out["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var orig: Dictionary = flow.alchemy_preview(picked)     # 原服务
	out["orig"] = orig
	for n in ["count", "value", "dust", "funds"]:
		out[n] = int(orig.get(n, 0))
	var mine := sum_of(out["rows"], p_loss)
	if mine != int(out["dust"]) or picked.size() != int(out["count"]):
		out["why"] = PREFIX + X_RESULT + ":preview %d/%d" % [mine, int(out["dust"])]
		return out
	out["ok"] = true
	out["ticket"] = {"uids": want, "stamps": (out["rows"] as Array).map(func(r: Dictionary) -> String: return _stamp(r)),
		"skipped": (out["skipped"] as Array).duplicate(true), "count": out["count"], "dust": out["dust"], "loss": p_loss}
	return out


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return JSON.stringify(a.get("stamps", [])) == JSON.stringify(b.get("stamps", [])) and int(a.get("dust", -1)) == int(b.get("dust", -2)) \
		and int(a.get("count", -1)) == int(b.get("count", -2)) and JSON.stringify(a.get("skipped", [])) == JSON.stringify(b.get("skipped", []))


static func _present(meta: MetaState, uids: Array) -> int:
	var n := 0
	for uid in uids:
		if Alchemy.held(meta, int(uid)) != null:
			n += 1
	return n


## 确认。[param ticket]：preview 给的；[param rid]：宿主给的请求号。
## opts：{guarded_ok: 宿主原危险确认入口（「这件拿不回来」）已过；stop: "before" | "after"（测试：记了 pending 后、调原服务前 / 调了原服务、写回执前断）}。
## 清单里有 guarded 行而 guarded_ok 不为真 = 拒（零消耗），不静默分解（Codex dispatch109）。
static func confirm(flow: GameFlow, cfg: Mod102Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	var meta := flow.meta
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	var jobs: Dictionary = book["jobs"]
	if jobs.has(rid):
		var was: Dictionary = jobs[rid]
		if not _same(was, ticket):
			return {"why": PREFIX + X_MISMATCH, "receipt": was.duplicate(true)}
		if String(was["state"]) == "done":
			return {"why": PREFIX + X_DONE, "receipt": was.duplicate(true)}
		var left := _present(meta, was["picked"])
		if left == 0 and meta.dust == int(was["dust_before"]) + int(was["dust"]):     # 原服务已落账，只差回执
			was["state"] = "done"
			was["dust_after"] = meta.dust
			was["recovered"] = true
			return {"why": "", "receipt": was.duplicate(true)}
		if not (left == (was["picked"] as Array).size() and meta.dust == int(was["dust_before"])):
			return {"why": PREFIX + X_PENDING, "receipt": was.duplicate(true)}
		jobs.erase(rid)     # 没落账：照常确认
	var g := _gate(flow, cfg, "alchemy.dissolve")
	if g != "":
		return {"why": g}
	var now := preview(flow, cfg, ticket.get("uids", []))
	if not bool(now["ok"]):
		return {"why": now["why"], "preview": now}
	if not _same(now["ticket"], ticket) or not is_equal_approx(float(now["loss"]), float(ticket.get("loss", -1.0))):
		return {"why": PREFIX + X_STALE, "preview": now}
	var risky: Array = (now["rows"] as Array).filter(func(r: Dictionary) -> bool: return bool(r["guarded"])).map(func(r: Dictionary) -> int: return int(r["uid"]))
	if not risky.is_empty() and not bool(opts.get("guarded_ok", false)):
		return {"why": PREFIX + X_GUARDED, "guarded": risky, "preview": now}
	var picked: Array = (now["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"]))
	var job := {"state": "pending", "stamps": now["ticket"]["stamps"], "skipped": now["ticket"]["skipped"], "count": int(now["count"]),
		"dust": int(now["dust"]), "picked": picked, "dust_before": meta.dust,
		"lines": (now["rows"] as Array).map(func(r: Dictionary) -> Dictionary: return {"uid": r["uid"], "def": r["def"], "value": r["value"], "one": r["one"], "capped": r["capped"], "guarded": r["guarded"]})}
	jobs[rid] = job
	if String(opts.get("stop", "")) == "before":
		return {"why": PREFIX + X_PENDING + ":stopped", "receipt": job.duplicate(true)}
	var got: Dictionary = _host(flow, cfg).dissolve_items(picked)     # 原服务（MOD-05 宿主再问一次 camp.alchemy）
	if String(opts.get("stop", "")) == "after":
		return {"why": PREFIX + X_PENDING + ":stopped", "receipt": job.duplicate(true)}
	if int(got.get("count", 0)) != int(job["count"]) or int(got.get("dust", 0)) != int(job["dust"]):
		job["got"] = got.duplicate(true)
		return {"why": PREFIX + X_RESULT, "receipt": job.duplicate(true)}
	job["state"] = "done"
	job["dust_after"] = meta.dust
	return {"why": "", "receipt": job.duplicate(true)}
