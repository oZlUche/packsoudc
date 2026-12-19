## MOD-359：校准数据导出包与原始目录对照。对照 [method DataExport.pack] / DataExport._add_dir：
## 原打包每个目录先放一个「<目录名>/」目录项，再把文件按相对路径写进去；返回装了几个文件，打不开目标返回 -1。
## 写入每一项、读源文件、关包的返回值都不看；只给顶层目录留目录项，里层的空目录不进包；两个目录同名（父目录不同）
## 会写进同一个前缀下。这里先把源目录逐项登记（相对路径、字节摘要、大小、空目录），调原 pack，再重开归档逐项比：
## 缺了、多了、内容不同、同名重复、空目录丢了；区分「空包」（只有顶层目录项）与「失败」（-1 或包打不开）。
## 打包前后比源目录指纹，核原件不变。不打包真实用户数据（调用方给的目录才打），不上传。
class_name Mod359ArchiveCheck
extends RefCounted

const OK_FULL := "ok"            # 有文件，且逐项对得上
const EMPTY := "empty"           # 包打成了，但一个文件也没有
const FAILED := "failed"         # 返回 -1，或包打不开
const MISMATCH := "mismatch"     # 包打成了，但与源目录对不上


## 源目录登记：{entries: {相对路径 → {md5, size}}, empty_dirs: [相对路径/], roots: [顶层名], missing: [目录], clashes: [顶层名]}
## 相对路径与原打包同一写法（顶层目录名 + 里面的路径）；同名顶层在 clashes 里列一次，条目后写的覆盖先写的
static func inventory(dirs: Array[String]) -> Dictionary:
	var out := {"entries": {}, "empty_dirs": [], "roots": [], "missing": [], "clashes": [], "dup_paths": []}
	for dir in dirs:
		var root := dir.trim_suffix("/").get_file()
		if (out["roots"] as Array).has(root):
			if not (out["clashes"] as Array).has(root):
				(out["clashes"] as Array).append(root)
		else:
			(out["roots"] as Array).append(root)
		if not DirAccess.dir_exists_absolute(dir):
			(out["missing"] as Array).append(dir)
			continue
		_walk(dir, root, out)
	return out


static func _walk(dir: String, prefix: String, out: Dictionary) -> void:
	var files := DirAccess.get_files_at(dir)
	var subs := DirAccess.get_directories_at(dir)
	if files.is_empty() and subs.is_empty():
		(out["empty_dirs"] as Array).append(prefix + "/")
	for f in files:
		var rel := prefix.path_join(f)
		var bytes := FileAccess.get_file_as_bytes(dir.path_join(f))
		if (out["entries"] as Dictionary).has(rel):
			(out["dup_paths"] as Array).append(rel)
		out["entries"][rel] = {"md5": _md5(bytes), "size": bytes.size()}
	for s in subs:
		_walk(dir.path_join(s), prefix.path_join(s), out)


static func _md5(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	if not bytes.is_empty():     # 空数组 update 会报错；空文件的摘要就是空串的摘要
		ctx.update(bytes)
	return ctx.finish().hex_encode()


## 源目录指纹（相对路径 + 摘要 + 修改时间），核原件不变
static func fingerprint(dirs: Array[String]) -> String:
	var rows: Array = []
	for dir in dirs:
		_print(dir, dir, rows)
	rows.sort()
	return JSON.stringify(rows)


static func _print(dir: String, top: String, rows: Array) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		var p := dir.path_join(f)
		rows.append("%s|%s|%d" % [p.substr(top.length()), _md5(FileAccess.get_file_as_bytes(p)), FileAccess.get_modified_time(p)])
	for s in DirAccess.get_directories_at(dir):
		rows.append(dir.path_join(s).substr(top.length()) + "/")
		_print(dir.path_join(s), top, rows)


## 重开归档：{opened, files: {路径 → {md5, size}}, dirs: [目录项（去重）], names: [读包列出的全部条目], dups: [重复的文件条目]}
static func reopen(zip_path: String) -> Dictionary:
	var out := {"opened": false, "files": {}, "dirs": [], "names": [], "dups": []}
	if not FileAccess.file_exists(zip_path):
		return out
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		return out
	out["opened"] = true
	var seen := {}
	for n in zip.get_files():
		(out["names"] as Array).append(n)
		if n.ends_with("/"):
			# 读包时会按文件路径补出上层目录，和显式写的目录项重名：目录只记一次，不算重复
			if not (out["dirs"] as Array).has(n):
				(out["dirs"] as Array).append(n)
			continue
		if seen.has(n):
			(out["dups"] as Array).append(n)
			continue
		seen[n] = true
		var bytes := zip.read_file(n)
		out["files"][n] = {"md5": _md5(bytes), "size": bytes.size()}
	zip.close()
	return out


## 打包并核对：{count（原返回）, verdict, missing（源有包没有）, extra（包有源没有）, differ（内容不同）, dups（包里重复的条目）,
## lost_dirs（源里的空目录在包里没有目录项）, root_dirs（顶层目录项都在）, count_same（原返回 = 包里文件数）, source_same（原件不变）,
## inventory, archive}
static func check(out_path: String, dirs: Array[String]) -> Dictionary:
	var before := fingerprint(dirs)
	var inv := inventory(dirs)
	var count := DataExport.pack(out_path, dirs)
	var arc := reopen(out_path) if count >= 0 else {"opened": false, "files": {}, "dirs": [], "names": [], "dups": []}
	var missing: Array = []
	var differ: Array = []
	for rel in inv["entries"]:
		if not (arc["files"] as Dictionary).has(rel):
			missing.append(rel)
		elif arc["files"][rel]["md5"] != inv["entries"][rel]["md5"]:
			differ.append(rel)
	var extra: Array = []
	for rel in arc["files"]:
		if not (inv["entries"] as Dictionary).has(rel):
			extra.append(rel)
	var lost: Array = []
	for d in inv["empty_dirs"]:
		if not (arc["dirs"] as Array).has(d):
			lost.append(d)
	var roots_ok := true
	for r in inv["roots"]:
		roots_ok = roots_ok and (arc["dirs"] as Array).has(String(r) + "/")
	var file_entries := 0
	for n in arc["names"]:
		if not String(n).ends_with("/"):
			file_entries += 1
	var verdict := FAILED
	if count >= 0 and bool(arc["opened"]):
		if not missing.is_empty() or not extra.is_empty() or not differ.is_empty() or not (arc["dups"] as Array).is_empty():
			verdict = MISMATCH
		elif (arc["files"] as Dictionary).is_empty():
			verdict = EMPTY
		else:
			verdict = OK_FULL
	missing.sort()
	extra.sort()
	differ.sort()
	return {"count": count, "verdict": verdict, "missing": missing, "extra": extra, "differ": differ, "dups": arc["dups"], "lost_dirs": lost,
		"root_dirs": roots_ok, "count_same": count == file_entries, "file_entries": file_entries, "source_same": fingerprint(dirs) == before,
		"inventory": inv, "archive": arc}
