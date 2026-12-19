## MOD-364：异步战斗归档与三份文件的一致性。
##
## 原 BattleTraceWriter.write 在调用帧定文件主干与文件头，三份文本（.jsonl / .txt / .replay.json）与滚动删旧交给工作线程，
## 写完再调 after。这里只在本卡的临时目录里写合成战斗：照原入口写，after 里记回调顺序与当时目录的样子；写完从三份文件各自独立重建
## 同一场（胜方、时长、节点、种子、名字、棋盘、条目数、文字稿行），对照写入时的那一场；目录按主干分组，分出成套、缺件与无关文件；
## 滚动删旧另按「写入先后」独立算该留哪几场，与原「按文件名排」的结果对照。不碰默认目录，不改宿主。
class_name Mod364Family
extends RefCounted

const W := preload("res://core/battle/battle_trace_writer.gd")
const A := preload("res://core/battle/battle_archive.gd")
const ROOT := "user://mod364"

## 原文件名的样子：<yyyymmdd-hhmmss>_…
const STEM_RE := "^\\d{8}-\\d{6}_"


static func fresh_dir(tag: String) -> String:
	var dir := "%s/%s_%d" % [ROOT, tag, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


static func clear(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


## 照原入口连写几场。fights：[{trace, result, info}]。返回每场的主干与 after 回调记录（顺序、回调时三份文件在不在、目录里几场）
static func write_all(fights: Array, dir: String, keep: int) -> Dictionary:
	var lock := Mutex.new()
	var calls: Array = []
	var bases: Array = []
	for i in fights.size():
		var f: Dictionary = fights[i]
		var idx := i
		var after := func(result: BattleResult, header: Dictionary) -> void:
			var got := {"index": idx, "winner": result.winner, "duration": result.duration, "node": header.get("node", null),
				"when": header.get("when", ""), "stems": A.stems(dir).size()}
			lock.lock()
			calls.append(got)
			lock.unlock()
		bases.append(W.write(f["trace"], f["result"], f["info"], dir, keep, after))
	W.flush()
	return {"bases": bases, "calls": calls}


## 从三份文件各自独立重建一场
static func rebuild(base: String) -> Dictionary:
	var out := {"base": base, "stem": base.get_file()}
	var have := {}
	for ext in A.EXTS:
		have[ext] = FileAccess.file_exists(base + String(ext))
	out["have"] = have
	if have[A.TRACE_EXT]:
		var parsed: Dictionary = BattleTrace.parse_jsonl(FileAccess.get_file_as_string(base + A.TRACE_EXT))
		out["head"] = parsed["header"]
		out["entries"] = (parsed["entries"] as Array).size()
		out["bad_lines"] = parsed["bad"]
	if have[A.TEXT_EXT]:
		out["text"] = FileAccess.get_file_as_string(base + A.TEXT_EXT)
	if have[A.REPLAY_EXT]:
		out["replay"] = A.load_replay(base + A.REPLAY_EXT)
	return out


## 一场写进去的东西与三份重建逐项对照。返回差异字段名
static func check(rb: Dictionary, fight: Dictionary) -> Array:
	var diffs: Array = []
	for ext in A.EXTS:
		if not bool(rb["have"][ext]):
			diffs.append("missing" + String(ext))
	if not diffs.is_empty():
		return diffs
	var res: BattleResult = fight["result"]
	var info: Dictionary = fight["info"]
	var head: Dictionary = rb["head"]
	var rep: Dictionary = rb["replay"]
	if rep.is_empty():
		return ["replay_unreadable"]
	var rr: Dictionary = rep["result"]
	if int(head.get("winner", -9)) != res.winner or int(rr.get("winner", -9)) != res.winner:
		diffs.append("winner")
	if int(head.get("duration", -9)) != res.duration or int(rr.get("duration", -9)) != res.duration:
		diffs.append("duration")
	for k in ["run_seed", "node"]:
		if int(head.get(k, -9)) != int(info.get(k, -8)) or int(rep.get(k, -9)) != int(info.get(k, -8)):
			diffs.append(k)
	for k in ["chapter", "enemy"]:
		if String(head.get(k, "?")) != String(info.get(k, "")) or String(rep.get(k, "?")) != String(info.get(k, "")):
			diffs.append(k)
	if String(head.get("when", "a")) != String(rep.get("when", "b")):
		diffs.append("when")
	if JSON.stringify(rep.get("names", null)) != JSON.stringify(info.get("names", [{}, {}])):
		diffs.append("names")
	if JSON.stringify(rep.get("boards", null)) != JSON.stringify(info.get("boards", [{}, {}])):
		diffs.append("boards")
	if head.has("boards"):
		diffs.append("boards_in_log")
	var trace: BattleTrace = fight["trace"]
	if int(rb["entries"]) != trace.entries.size():
		diffs.append("entries")
	if String(rb["text"]) != "\n".join(BattleTrace.format_lines(trace.header, trace.entries)) + "\n":
		diffs.append("text")
	var log_size := (rr.get("log", []) as Array).size()
	if log_size != res.log.size():
		diffs.append("replay_log")
	var stem := String(rb["stem"])
	if not stem.contains("_%s_n%s_" % [str(info.get("run_seed", 0)), str(info.get("node", -1))]):
		diffs.append("stem")
	return diffs


## 目录按主干分组：成套（三份都在）、缺件、无关文件（不是原文件名样子的）
static func family(dir: String) -> Dictionary:
	var re := RegEx.create_from_string(STEM_RE)
	var groups := {}
	var others: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return {"complete": [], "partial": {}, "unrelated": [], "counted": []}
	for f in d.get_files():
		var stem := A._stem_of(f)
		if stem == "":
			others.append(f)
			continue
		if not groups.has(stem):
			groups[stem] = []
		(groups[stem] as Array).append(f.substr(stem.length()))
	var complete: Array = []
	var partial := {}
	var odd: Array = []
	for stem in groups:
		if re.search(String(stem)) == null:
			odd.append(stem)
		if (groups[stem] as Array).size() == A.EXTS.size():
			complete.append(stem)
		else:
			partial[stem] = groups[stem]
	complete.sort()
	odd.sort()
	others.sort()
	return {"complete": complete, "partial": partial, "unrelated": others, "odd_stems": odd, "counted": A.stems(dir)}


## 按写入先后（[param order] 最先写的在前）独立算该留哪几场，与原按文件名排之后留的对照
static func keep_by_order(order: Array, keep: int) -> Array:
	return order.slice(maxi(0, order.size() - keep))


## 全套。开关关 / 写坏：只照原入口写，不重建
static func look(fights: Array, dir: String, keep: int, sw: Variant = {}) -> Dictionary:
	var why := Mod364Config.from(sw).why()
	var w := write_all(fights, dir, keep)
	if why != "":
		return {"why": why, "bases": w["bases"]}
	var rows: Array = []
	for i in fights.size():
		var base := String(w["bases"][i])
		if base == "":
			rows.append({"index": i, "base": "", "diffs": ["not_written"]})
			continue
		var rb := rebuild(base)
		var kept := bool(rb["have"][A.TRACE_EXT]) or bool(rb["have"][A.TEXT_EXT]) or bool(rb["have"][A.REPLAY_EXT])
		rows.append({"index": i, "base": base, "kept": kept, "diffs": check(rb, fights[i]) if kept else []})
	var stems: Array = w["bases"].filter(func(b: String) -> bool: return b != "").map(func(b: String) -> String: return b.get_file())
	return {"why": "", "bases": w["bases"], "calls": w["calls"], "rows": rows, "family": family(dir),
		"expect_kept": keep_by_order(stems, keep), "claim": "只在临时目录写合成战斗", "reference_only": true}
