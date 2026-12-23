## MOD-192：切换存档位与当前档写入分开（候选）。原版 GameFlow.load_slot / use_slot / save_meta / continue_game、SaveSlots 只读调用。
##
## - [method target]：只读看目标位：invalid（不在 1～3 / 没有存档位）、empty、newer（更新版本，打开后只读）、bad（局外读不出，打开会先备份）、ok。
##   不建目录、不备份、不写修复报告。
## - [method switch]：先看目标，再写原档，再切。原档写入结果单独报（ok / write_failed / readonly），切换成功不掩盖它；
##   开关开着（默认）原档写失败就不切，当前位、这一局、局外都留在原样，可以再试。mode = load（读取存档：目标必须有档，切过去接着「继续」）
##   或 open（换到这一位，空位也行）。同一位再读 same_slot，不重开、不丢这一局。
## - [param writer]：() -> bool，原档写入；没给用 flow.save_meta。测试用它注入写错。
class_name Mod192Switch
extends RefCounted


static func target(flow: GameFlow, n: int) -> Dictionary:
	if flow == null or flow.slots == null:
		return {"state": "invalid", "why": "no_slots"}
	if n < 1 or n > SaveSlots.COUNT:
		return {"state": "invalid", "why": "out_of_range"}
	var s := flow.slots
	if not s.exists(n):
		return {"state": "empty", "why": ""}
	var newer := s.newer_version(n)
	if newer > 0:
		return {"state": "newer", "why": str(newer)}
	var mp := s.meta_path(n)
	if MetaSave.exists(mp) and MetaSave.read(flow.items, mp, flow.meta_rules, flow.tech_defs) == null:
		return {"state": "bad", "why": ""}
	return {"state": "ok", "why": ""}


static func switch(flow: GameFlow, n: int, mode: String = "load", cfg: Variant = {}, writer: Callable = Callable()) -> Dictionary:
	var sw := Mod192Keys.resolve(cfg)
	var before := flow.slot if flow != null else -1
	var out := {"ok": false, "why": "", "source": "none", "target": "", "before": before, "after": before, "opened": false, "backup": "", "switch": sw}
	var tgt := target(flow, n)
	out["target"] = tgt["state"]
	if String(tgt["state"]) == "invalid":
		out["why"] = tgt["why"]
		return out
	if mode == "load" and String(tgt["state"]) == "empty":
		out["why"] = "empty"
		return out
	if mode == "load" and n == flow.slot:
		out["why"] = "same_slot"
		return out
	if not flow.writable():
		out["source"] = "readonly"     # 更新版本的档：原版也不写
	elif flow.meta == null:
		out["source"] = "no_meta"
	else:
		var wrote: bool = bool(writer.call()) if writer.is_valid() else flow.save_meta()
		out["source"] = "ok" if wrote else "write_failed"
	if String(out["source"]) == "write_failed" and bool(sw["on"]):
		out["why"] = "source_write_failed"
		return out
	var backup_before := flow.meta_backup
	flow.use_slot(n)
	out["after"] = flow.slot
	out["backup"] = flow.meta_backup if flow.meta_backup != backup_before else ""
	out["opened"] = flow.continue_game() if mode == "load" else true
	out["ok"] = true
	if String(out["source"]) == "write_failed":
		out["why"] = "switched_after_write_failed" if String(sw["why"]) == "set" else "bad_value"
	return out
