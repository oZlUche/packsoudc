## MOD-191：历史记录收藏与容量删除分开（候选）。原版 MetaState.absorb / pin_run / _trim_history / pinned_count 只读调用或照抄规则。
##
## - [method ticket]：给第 i 行开一张凭据 {key, stamp, version}：key = 局号（run_id，没有时退回第几局），stamp = 这一行除收藏标记外的内容摘要，
##   version = 整张表每行 key 的摘要。新增一局、删掉一行都会换 version。
## - [method pin]：凭据对不上（version 变了、找不到、内容变了、同 key 多行）就不动并给原因；新收藏受开关管，关着不收但不抹旧标记、取消照常；
##   收藏满了同原版拒；改完调存盘回调，失败撤回这一行并报 save_failed，同一张凭据可以再试。
## - [method evict_preview]：只读，按原版规则算再来一局会删掉哪几行（最旧的未收藏先走，收藏的不走）。
## 不碰结算（absorb、settled_runs、run_id）与回放文件。
class_name Mod191History
extends RefCounted


static func row_key(row: Dictionary) -> String:
	var id := String(row.get("run_id", ""))
	return "id:" + id if id != "" else "no:%d" % int(row.get("run_no", 0))


static func row_stamp(row: Dictionary) -> String:
	var copy := row.duplicate(true)
	copy.erase("pinned")
	return str(JSON.stringify(copy, "", true).hash())


static func version(history: Array) -> String:
	var keys: Array = []
	for row in history:
		keys.append(row_key(row))
	return str(JSON.stringify(keys).hash())


static func ticket(meta: MetaState, index: int) -> Dictionary:
	if meta == null or index < 0 or index >= meta.history.size():
		return {}
	var row: Dictionary = meta.history[index]
	return {"key": row_key(row), "stamp": row_stamp(row), "version": version(meta.history)}


## 凭据现在指哪一行：{index, why}；why 空 = 对得上
static func locate(meta: MetaState, tk: Dictionary) -> Dictionary:
	if meta == null:
		return {"index": -1, "why": "no_meta"}
	if tk.is_empty():
		return {"index": -1, "why": "no_ticket"}
	var hits: Array = []
	for i in meta.history.size():
		if row_key(meta.history[i]) == String(tk.get("key", "")):
			hits.append(i)
	if hits.is_empty():
		return {"index": -1, "why": "gone"}
	if hits.size() > 1:
		return {"index": -1, "why": "ambiguous"}
	var i: int = hits[0]
	if String(tk.get("version", "")) != version(meta.history):
		return {"index": i, "why": "stale"}
	if row_stamp(meta.history[i]) != String(tk.get("stamp", "")):
		return {"index": i, "why": "changed"}
	return {"index": i, "why": ""}


## 只读：这一行现在能不能新收藏。{ok, why}
static func can_pin(meta: MetaState, index: int, cfg: Variant = {}) -> Dictionary:
	var sw := Mod191Keys.resolve(cfg)
	if meta == null or index < 0 or index >= meta.history.size():
		return {"ok": false, "why": "no_row"}
	if bool(meta.history[index].get("pinned", false)):
		return {"ok": false, "why": "already"}
	if not bool(sw["on"]):
		return {"ok": false, "why": "off" if String(sw["why"]) == "set" else "bad_value"}
	if meta.pinned_count() >= MetaState.PIN_MAX:
		return {"ok": false, "why": "full"}
	return {"ok": true, "why": ""}


## 收藏 / 取消。[param saver]：() -> bool，存盘；没给不存。{ok, why, index}
static func pin(meta: MetaState, tk: Dictionary, on: bool, cfg: Variant = {}, saver: Callable = Callable()) -> Dictionary:
	var at := locate(meta, tk)
	var i := int(at["index"])
	if String(at["why"]) != "":
		return {"ok": false, "why": at["why"], "index": i}
	var was := bool(meta.history[i].get("pinned", false))
	if on == was:
		return {"ok": true, "why": "same", "index": i}
	if on:
		var can := can_pin(meta, i, cfg)
		if not bool(can["ok"]):
			return {"ok": false, "why": can["why"], "index": i}
	if not meta.pin_run(i, on):
		return {"ok": false, "why": "host_refused", "index": i}
	if saver.is_valid() and not bool(saver.call()):
		meta.history[i]["pinned"] = was     # 写失败：撤回这一行，同一张凭据还能再试
		return {"ok": false, "why": "save_failed", "index": i}
	return {"ok": true, "why": "", "index": i}


## 只读：按原版规则，表里再加 [param extra] 行之后会删掉哪几行（返回它们的 key，从旧到新）
static func evict_preview(history: Array, extra: int = 1) -> Array:
	var rows: Array = []
	for n in extra:
		rows.append({"run_id": "", "run_no": -1 - n, "pinned": false})
	rows.append_array(history.duplicate(true))
	var out: Array = []
	var i := rows.size() - 1
	while rows.size() > MetaState.HISTORY_MAX and i >= 0:
		if not bool(rows[i].get("pinned", false)):
			out.append(row_key(rows[i]))
			rows.remove_at(i)
		i -= 1
	return out
