## MOD-188：本场对白输入与战后对手记忆写入分开（候选）。原版 battle_finished 回调里的 BarkDef.speaker_of / get_def / remembers /
## mid_lines、BarkScript.remember、MetaState.note_bark 只读调用。
##
## - [method input]：只读，开打时（或回放前）取：说话者（没台词文件 = 没人说）、战前记忆副本、中段句数。本场一直用这份副本。
## - [method record]：战后写记忆，按场次凭据一次。只有允许记忆的来源（猎手、BOSS）写；关记忆不写也不清旧档；
##   同一凭据重发 again；比这一档已写过的更早的场（旧场回看）stale，不覆盖新记忆。不碰战斗随机数，不改战果。
## - 凭据由宿主给：{slot, id, order}，order 在同一档内递增（MOD-186 场次号接入后由一线给；测试注入）。
class_name Mod188Bark
extends RefCounted

var done := {}          # slot:id → 写过（本次开机）
var last := {}          # slot|speaker → 已写过的最大 order


static func input(meta: MetaState, battle_type: StringName, hunter_id: StringName, enemy_id: StringName, cfg: Variant = {}) -> Dictionary:
	var barks := Mod188Keys.resolve(cfg, Mod188Keys.BARKS)
	var mem := Mod188Keys.resolve(cfg, Mod188Keys.MEMORY)
	var speaker := BarkDef.speaker_of(battle_type, hunter_id, enemy_id)
	if BarkDef.get_def(speaker) == null:
		speaker = &""
	var before := {}
	if meta != null and speaker != &"" and BarkDef.remembers(battle_type) and bool(mem["on"]):
		before = (meta.bark_memory.get(String(speaker), {}) as Dictionary).duplicate()
	var why := ""
	if speaker == &"":
		why = "no_speaker"
	elif not bool(barks["on"]):
		why = "off" if String(barks["why"]) == "set" else "bad_value"
	var say := speaker if bool(barks["on"]) else &""
	return {"type": battle_type, "speaker": speaker, "say": say, "memory": before if say != &"" else {},
		"mid": BarkDef.mid_lines(battle_type) if say != &"" else 0, "why": why}


func record(meta: MetaState, inp: Dictionary, p_log: Array[BattleEvent], won: bool, debuffs: Dictionary, ticket: Dictionary, cfg: Variant = {}) -> Dictionary:
	var mem := Mod188Keys.resolve(cfg, Mod188Keys.MEMORY)
	var speaker := StringName(String(inp.get("speaker", "")))
	var type := StringName(String(inp.get("type", "")))
	if meta == null:
		return {"ok": false, "why": "no_meta"}
	if speaker == &"":
		return {"ok": false, "why": "no_speaker"}
	if not BarkDef.remembers(type):
		return {"ok": false, "why": "no_memory_source"}
	if not bool(mem["on"]):
		return {"ok": false, "why": "off" if String(mem["why"]) == "set" else "bad_value"}
	var slot := String(ticket.get("slot", ""))
	var id := String(ticket.get("id", ""))
	if slot == "" or id == "" or not ticket.has("order"):
		return {"ok": false, "why": "no_ticket"}
	var key := slot + ":" + id
	if done.has(key):
		return {"ok": false, "why": "again"}
	var lk := slot + "|" + String(speaker)
	var order := int(ticket["order"])
	if last.has(lk) and order <= int(last[lk]):
		return {"ok": false, "why": "stale"}
	var memory := BarkScript.remember(p_log, won, debuffs)
	meta.note_bark(speaker, memory)
	done[key] = true
	last[lk] = order
	return {"ok": true, "why": "", "memory": memory}
