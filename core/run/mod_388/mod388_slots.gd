## MOD-388：三档摘要与可续玩文件的对应（只读核查）。
## 按位列出局内 / 局外的主文件与上一份（`.prev`）各自在不在、大小、修改时间、能不能解析、版本、局数，以及同目录的 `.bak`；
## 独立复算 exists / has_run / newer / modified / first_empty，再与原 SaveSlots.summary 对照。
## 文件存在、能解析、版本可读分开记。自己只读文件；原 summary 会不会顺手写盘由 [method disk] 前后对照看出来。
class_name Mod388Slots
extends RefCounted


static func _abs(p: String) -> String:
	return ProjectSettings.globalize_path(p)


## 一份文件的状态
static func file_row(path: String) -> Dictionary:
	var row := {"path": path, "present": FileAccess.file_exists(path), "size": -1, "mtime": 0, "sha": "",
		"parse": "missing", "version": -1, "runs": -1, "extractions": -1, "deaths": -1}
	if not row["present"]:
		return row
	var bytes := FileAccess.get_file_as_bytes(path)
	row["size"] = bytes.size()
	row["mtime"] = int(FileAccess.get_modified_time(path))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	row["sha"] = ctx.finish().hex_encode()
	var parsed: Variant = JSON.parse_string(bytes.get_string_from_utf8())
	if not (parsed is Dictionary):
		row["parse"] = "bad"
		return row
	row["parse"] = "ok"
	var d: Dictionary = parsed
	row["version"] = int(d.get("version", -1))
	for k in ["runs", "extractions", "deaths"]:
		if d.has(k):
			row[k] = int(d[k])
	return row


## 一位的四份文件 + 同目录的 .bak
static func slot_rows(slots: SaveSlots, n: int) -> Dictionary:
	var run := slots.run_path(n)
	var meta := slots.meta_path(n)
	var baks: Array = []
	var dir := "%s/%d" % [slots.root, n]
	if DirAccess.dir_exists_absolute(_abs(dir)):
		for f in DirAccess.get_files_at(_abs(dir)):
			if String(f).ends_with(".bak"):
				baks.append(String(f))
	baks.sort()
	return {"run": file_row(run), "meta": file_row(meta), "run_prev": file_row(AtomicFile.prev_path(run)),
		"meta_prev": file_row(AtomicFile.prev_path(meta)), "baks": baks}


## 读得到的那份（主文件在就看主文件，否则上一份；与原 file_version 同一取法）
static func _chosen(main: Dictionary, prev: Dictionary) -> Dictionary:
	return main if bool(main["present"]) else prev


## 独立复算的摘要
static func mine(slots: SaveSlots, n: int) -> Dictionary:
	var r := slot_rows(slots, n)
	var any := false
	var newest := 0
	for k in ["run", "meta", "run_prev", "meta_prev"]:
		if bool(r[k]["present"]):
			any = true
			newest = maxi(newest, int(r[k]["mtime"]))
	var out := {"exists": any, "has_run": bool(r["run"]["present"]) or bool(r["run_prev"]["present"]),
		"newer": 0, "modified": newest if any else 0, "counts_from": "none", "runs": 0, "extractions": 0, "deaths": 0}
	if not any:
		out["modified"] = 0
		return out
	var mv := int(_chosen(r["meta"], r["meta_prev"])["version"])
	var rv := int(_chosen(r["run"], r["run_prev"])["version"])
	var nv := 0
	if mv > MetaState.SAVE_VERSION:
		nv = maxi(nv, mv)
	if rv > RunState.SAVE_VERSION:
		nv = maxi(nv, rv)
	out["newer"] = nv
	# 局数：当前版本、能解析的主文件优先，其次上一份（原实现经由 MetaSave.read，旧版本会先迁移）
	for k in ["meta", "meta_prev"]:
		var f: Dictionary = r[k]
		if f["parse"] == "ok" and int(f["version"]) == MetaState.SAVE_VERSION:
			out["counts_from"] = k
			out["runs"] = maxi(0, int(f["runs"]))
			out["extractions"] = maxi(0, int(f["extractions"]))
			out["deaths"] = maxi(0, int(f["deaths"]))
			break
	return out


## 目录下每个文件：大小、修改时间、摘要
static func disk(root: String) -> Dictionary:
	var out := {}
	_scan(root, out)
	return out


static func _scan(dir: String, out: Dictionary) -> void:
	var a := _abs(dir)
	if not DirAccess.dir_exists_absolute(a):
		return
	for f in DirAccess.get_files_at(a):
		var p := "%s/%s" % [dir, f]
		var row := file_row(p)
		out[p] = [row["size"], row["mtime"], row["sha"]]
	for d in DirAccess.get_directories_at(a):
		_scan("%s/%s" % [dir, d], out)


## 对照一位：原 summary 与独立复算逐项；原 summary 调用前后的磁盘差异
static func compare(slots: SaveSlots, n: int, items: ItemDatabase) -> Dictionary:
	var before := disk(slots.root)
	var m := mine(slots, n)
	var o := slots.summary(n, items)
	var after := disk(slots.root)
	var diff: Array = []
	for k in ["exists", "has_run", "newer", "modified", "runs", "extractions", "deaths"]:
		if o.get(k) != m.get(k):
			diff.append([k, o.get(k), m.get(k)])
	var added: Array = []
	var changed: Array = []
	for p in after:
		if not before.has(p):
			added.append(String(p).get_file())
		elif before[p] != after[p]:
			changed.append(String(p).get_file())
	added.sort()
	changed.sort()
	var gone: Array = before.keys().filter(func(p) -> bool: return not after.has(p))
	return {"orig": o, "mine": m, "diff": diff, "rows": slot_rows(slots, n), "added": added, "changed": changed, "gone": gone}


## 第一个空位（独立复算）
static func first_empty(slots: SaveSlots) -> int:
	for n in range(1, SaveSlots.COUNT + 1):
		if not bool(mine(slots, n)["exists"]):
			return n
	return -1


## 开关入口：关了（或值不对）只给开关结果；开着给三位的对照
static func detail(slots: SaveSlots, items: ItemDatabase, raw: Variant = {}) -> Dictionary:
	var k := Mod388Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var rows: Array = []
	for n in range(1, SaveSlots.COUNT + 1):
		rows.append(compare(slots, n, items))
	return {"on": true, "slots": rows, "first_empty": first_empty(slots), "orig_first_empty": slots.first_empty()}
