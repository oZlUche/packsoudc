## MOD-370：残缺战斗档案的枚举和回放读回。只在本卡隔离目录按原格式摆样本（照 BattleTraceWriter 的文件头与三份文本，
## 不调异步写入、不滚动删旧），再照原 BattleArchive.stems / list / load_replay / result_of 读；独立逐个文件判定
## 「存在 / 列得出 / 还原得了」三者，坏在哪一份、为什么列不出，坏档不当成正常的空战斗；前后比对目录里全部文件字节
class_name Mod370Archive
extends RefCounted

const A := preload("res://core/battle/battle_archive.gd")

const ROOT := "user://mod370"


static func fresh_dir(tag: String) -> String:
	var dir := ROOT.path_join(tag)
	clear(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


## 只给本卡隔离目录用（测试收尾）
static func clear(dir: String) -> void:
	if not dir.begins_with(ROOT):
		return
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	for sub in d.get_directories():
		clear(dir.path_join(sub))
	DirAccess.remove_absolute(dir)


static func put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


# ---------------------------------------------------------------- 样本（照原格式，同步、不删旧）

## 一场合成战斗的三份文本：{trace, text, replay}；文件头照 BattleTraceWriter.write，回放照 _write_files
static func texts(trace: BattleTrace, result: BattleResult, info: Dictionary, when: String) -> Dictionary:
	var head := info.duplicate(true)
	head.erase("boards")
	head["when"] = when
	head["winner"] = result.winner
	head["duration"] = result.duration
	head["initial"] = result.initial
	trace.header = head
	var replay := {
		"version": A.VERSION, "when": when, "run_seed": info.get("run_seed", 0), "chapter": String(info.get("chapter", "")),
		"node": int(info.get("node", -1)), "enemy": String(info.get("enemy", "")), "enemy_content": info.get("enemy_content", {}),
		"names": JSON.from_native(info.get("names", [{}, {}])), "boards": JSON.from_native(info.get("boards", [{}, {}])),
		"result": JSON.from_native(result.to_dict()),
	}
	return {"trace": trace.to_jsonl(), "text": trace.to_text(), "replay": JSON.stringify(replay)}


## 按 [param parts] 摆一场：parts 里有 trace / text / replay 才写那一份；值为字符串时写这串（坏内容、空文件）
static func lay(dir: String, stem: String, t: Dictionary, parts: Dictionary) -> void:
	for p in [["trace", A.TRACE_EXT], ["text", A.TEXT_EXT], ["replay", A.REPLAY_EXT]]:
		if parts.has(p[0]):
			var v: Variant = parts[p[0]]
			put(dir.path_join(stem + String(p[1])), String(v) if v is String else String(t[p[0]]))


# ---------------------------------------------------------------- 独立判定

## 目录里每个文件的字节摘要（前后比对原件用）
static func bytes_of(dir: String) -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.include_hidden = true
	for f in d.get_files():
		out[f] = FileAccess.get_file_as_bytes(dir.path_join(f)).hex_encode().sha256_text()
	return out


## 回放文件独立判定：ok / missing / empty / bad_json / not_object / bad_version / no_result / plain_json（结果没按 JSON.from_native 带类型写，原入口还原不出）/
## result_not_object / result_empty / no_log
static func replay_state(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "missing"
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		return "empty"
	var json := JSON.new()
	if json.parse(text) != OK:
		return "bad_json"
	if not (json.data is Dictionary):
		return "not_object"
	var d: Dictionary = json.data
	var v: Variant = d.get("version", null)
	if not (v is float or v is int) or int(v) != A.VERSION:
		return "bad_version"
	if not d.has("result") or d["result"] == null:
		return "no_result"
	if not (d["result"] is Dictionary):
		return "result_not_object"
	if not (d["result"] as Dictionary).has("type"):
		return "plain_json"
	var r: Variant = JSON.to_native(d["result"])
	if not (r is Dictionary):
		return "result_not_object"
	if (r as Dictionary).is_empty():
		return "result_empty"
	if not ((r as Dictionary).get("log", null) is Array) or not (r as Dictionary).has("winner") or not (r as Dictionary).has("duration"):
		return "no_log"
	return "ok"


## 日志文件独立判定：{state: ok / missing / empty / no_header / bad_lines, lines, bad, header}
static func trace_state(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"state": "missing", "lines": 0, "bad": 0, "header": {}}
	var text := FileAccess.get_file_as_string(path)
	if text.strip_edges() == "":
		return {"state": "empty", "lines": 0, "bad": 0, "header": {}}
	var head := {}
	var n := 0
	var bad := 0
	for line in text.split("\n", false):
		var v: Variant = JSON.parse_string(line) if line.begins_with("{") and line.ends_with("}") else null
		if not (v is Dictionary):
			bad += 1
			continue
		if String((v as Dictionary).get("kind", "")) == "header" and head.is_empty():
			head = v
		else:
			n += 1
	var st := "ok" if bad == 0 and not head.is_empty() else ("no_header" if head.is_empty() else "bad_lines")
	return {"state": st, "lines": n, "bad": bad, "header": head}


## 文件名 → 主干与它是哪一份（independent）：{stem, part}；不认识的后缀 part = ""
static func part_of(file: String) -> Dictionary:
	for p in [[A.REPLAY_EXT, "replay"], [A.TRACE_EXT, "trace"], [A.TEXT_EXT, "text"]]:
		if file.ends_with(String(p[0])):
			return {"stem": file.substr(0, file.length() - String(p[0]).length()), "part": p[1]}
	return {"stem": "", "part": ""}


## 一个目录的全貌：每个主干一行，照原入口取「列出 / 还原」，独立取「有哪几份、各自状态、为什么列不出」。
## {rows: [{stem, has, replay, trace, in_stems, listed, list_pos, restored, events, winner, duration, why, same_as_trace, looks_normal_empty}],
##  unknown: [不认识的文件], stems, listed, order_ok, newest_first}
static func census(dir: String) -> Dictionary:
	var files: Array = []
	var d := DirAccess.open(dir)
	if d != null:
		files = Array(d.get_files())
	files.sort()
	var by := {}
	var unknown: Array = []
	for f in files:
		var p := part_of(String(f))
		if String(p["part"]) == "":
			unknown.append(String(f))
			continue
		(by.get_or_add(String(p["stem"]), {}) as Dictionary)[p["part"]] = true
	var st := A.stems(dir)
	var listed := A.list(dir)
	var pos := {}
	for i in listed.size():
		pos[String(listed[i]["stem"])] = i
	var rows: Array = []
	var names: Array = by.keys()
	names.sort()
	for stem in names:
		var has: Array = []
		for part in ["trace", "text", "replay"]:
			if (by[stem] as Dictionary).has(part):
				has.append(part)
		var rpath := dir.path_join(String(stem) + A.REPLAY_EXT)
		var rs := replay_state(rpath)
		var ts := trace_state(dir.path_join(String(stem) + A.TRACE_EXT))
		var loaded := A.load_replay(rpath)
		var res := A.result_of(loaded) if not loaded.is_empty() else null
		var why := "" if rs == "ok" else ("no_replay" if rs == "missing" else "replay_" + rs)
		var same := false
		if res != null and String(ts["state"]) == "ok":
			var h: Dictionary = ts["header"]
			same = int(h.get("winner", -99)) == res.winner and int(h.get("duration", -99)) == res.duration     # 日志条目比回放事件多（每条事件之外还有排程等），条数不比
		rows.append({"stem": stem, "has": has, "replay": rs, "trace": ts["state"], "trace_lines": ts["lines"], "trace_bad": ts["bad"],
			"in_stems": String(stem) in st, "listed": pos.has(stem), "list_pos": pos.get(stem, -1),
			"restored": res != null, "events": res.log.size() if res != null else -1,
			"winner": (res.winner as Variant) if res != null else null, "duration": (res.duration as Variant) if res != null else null,
			"why": why, "same_as_trace": same,
			"looks_normal_empty": pos.has(stem) and rs != "ok"})
	var asc := st.duplicate()
	asc.sort()
	var newest := true
	for i in range(1, listed.size()):
		if String(listed[i - 1]["stem"]) < String(listed[i]["stem"]):
			newest = false
	return {"rows": rows, "unknown": unknown, "stems": st, "listed": listed.map(func(e: Dictionary) -> String: return String(e["stem"])),
		"order_ok": st == asc, "newest_first": newest}


static func row(c: Dictionary, stem: String) -> Dictionary:
	for r in c["rows"]:
		if String(r["stem"]) == stem:
			return r
	return {}


## 一次看全：照原入口列 / 读，再独立判定；前后比对全部文件字节。关 / 非布尔只照原入口列
static func look(dir: String, cfg: Variant = {}) -> Dictionary:
	var c := Mod370Config.from(cfg)
	var before := bytes_of(dir)
	if c.why() != "":
		var l := A.list(dir)
		return {"why": c.why(), "listed": l.size(), "same_bytes": bytes_of(dir) == before}
	var out := census(dir)
	out["why"] = ""
	out["same_bytes"] = bytes_of(dir) == before
	out["files"] = before.size()
	return out
