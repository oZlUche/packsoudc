## MOD-198：覆盖开新局与删除档位的结果核对（候选）。原版 GameFlow.new_game_in / delete_slot / use_slot / new_run / save_meta、SaveSlots.remove 只读调用。
##
## - [method digest]：这一位每份文件（局外、局内、修复报告和它们的上一份）的摘要；不在记「-」。
## - [method check]：只读，给凭据 {slot, op, digest, state}：state = invalid / empty / newer（更新版本）/ occupied。
## - [method replace]：凭据摘要与现在对不上 changed；有档且覆盖开关关着 off（空位照开）；更新版本的档不覆盖 newer；
##   先删，删后核原件：removed / not_removed / unknown（删了一部分），后两种不开新档；再切过去、写新局外，核盘上有没有：created / not_created；
##   not_created 不开局、不报成功。当前位（不是被覆盖的那一位）先存，存不下 source_write_failed，什么都不删。
## - [method delete]：同样先核摘要；删后核原件；只有确实删掉了，删的又是当前位，才换一份空的局外（原版删不掉也换）。
## - [param remover]：(n) -> void，删这一位；没给用 SaveSlots.remove。[param writer]：() -> bool，写新局外；没给用 flow.save_meta。
class_name Mod198Slots
extends RefCounted


static func _files(s: SaveSlots, n: int) -> Array:
	var out: Array = []
	for p: String in [s.meta_path(n), s.run_path(n), s.repair_path(n)] + RoadTrip.files(s.run_path(n), s.meta_path(n)):
		out.append(p)
		out.append(AtomicFile.prev_path(p))
	return out


static func digest(s: SaveSlots, n: int) -> String:
	var parts: Array = []
	for p in _files(s, n):
		parts.append(FileAccess.get_md5(p) if FileAccess.file_exists(p) else "-")
	return ",".join(parts)


static func _left(s: SaveSlots, n: int) -> int:
	var k := 0
	for p in _files(s, n):
		if FileAccess.file_exists(p):
			k += 1
	return k


static func check(flow: GameFlow, n: int, op: String) -> Dictionary:
	if flow == null or flow.slots == null or n < 1 or n > SaveSlots.COUNT:
		return {"slot": n, "op": op, "digest": "", "state": "invalid"}
	var s := flow.slots
	var state := "empty"
	if s.exists(n):
		state = "newer" if s.newer_version(n) > 0 else "occupied"
	return {"slot": n, "op": op, "digest": digest(s, n), "state": state}


static func _verify(flow: GameFlow, tk: Dictionary, op: String) -> String:
	if flow == null or flow.slots == null:
		return "invalid"
	if String(tk.get("op", "")) != op or String(tk.get("state", "")) == "invalid":
		return "invalid"
	if digest(flow.slots, int(tk["slot"])) != String(tk.get("digest", "")):
		return "changed"
	return ""


static func _remove(flow: GameFlow, n: int, remover: Callable) -> String:
	var before := _left(flow.slots, n)
	if before == 0:
		return "removed"
	if remover.is_valid():
		remover.call(n)
	else:
		flow.slots.remove(n)
	var after := _left(flow.slots, n)
	if after == 0:
		return "removed"
	return "not_removed" if after == before else "unknown"


static func replace(flow: GameFlow, tk: Dictionary, cfg: Variant = {}, remover: Callable = Callable(), writer: Callable = Callable()) -> Dictionary:
	var sw := Mod198Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "source": "", "removed": "", "created": "", "slot": int(tk.get("slot", -1)), "switch": sw}
	var bad := _verify(flow, tk, "replace")
	if bad != "":
		out["why"] = bad
		return out
	var n := int(tk["slot"])
	var state := String(tk["state"])
	if state == "newer":
		out["why"] = "newer"
		return out
	if state == "occupied" and not bool(sw["on"]):
		out["why"] = "off" if String(sw["why"]) == "set" else "bad_value"
		return out
	if n == flow.slot:
		out["source"] = "replaced"     # 覆盖的就是当前位：不用先存
	else:
		out["source"] = "readonly" if not flow.writable() else ("ok" if flow.save_meta() else "write_failed")     # 原版也先存当前位，只是不看结果
		if String(out["source"]) == "write_failed":
			out["why"] = "source_write_failed"     # 当前位没存下：不删别的位、不切
			return out
	out["removed"] = _remove(flow, n, remover)
	if String(out["removed"]) != "removed":
		out["why"] = out["removed"]
		return out
	flow.use_slot(n)
	var wrote: bool = bool(writer.call()) if writer.is_valid() else flow.save_meta()
	out["created"] = "created" if wrote and flow.slots.exists(n) else "not_created"
	if String(out["created"]) != "created":
		out["why"] = "not_created"
		return out
	flow.new_run()
	out["ok"] = true
	return out


static func delete(flow: GameFlow, tk: Dictionary, remover: Callable = Callable()) -> Dictionary:
	var out := {"ok": false, "why": "", "removed": "", "slot": int(tk.get("slot", -1)), "reset": false}
	var bad := _verify(flow, tk, "delete")
	if bad != "":
		out["why"] = bad
		return out
	var n := int(tk["slot"])
	if String(tk["state"]) == "empty":
		out["why"] = "empty"
		return out
	out["removed"] = _remove(flow, n, remover)
	if String(out["removed"]) != "removed":
		out["why"] = out["removed"]     # 删除结果未明：当前位的局外留在内存里，不换空的
		return out
	if n == flow.slot:
		flow.newer_slot = 0
		flow.meta = GameFlow.new_meta(flow.meta_rules)
		flow._reset_run()
		out["reset"] = true
	out["ok"] = true
	return out
