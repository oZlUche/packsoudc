## MOD-372：诊断包固定留存与观看记录分开清理。照原 BattleDiagnostics.write / write_viewing / pin / prune / list，
## 每个入口都显式给本卡隔离目录（不碰默认路径、不动 enabled / target_dir / viewing_dir）；
## 逐步记各目录文件、计数变化与每份字节，独立判定该留哪几份、固定副本是否与源一致且读得回、重跑是否与抓时一致
class_name Mod372Pin
extends RefCounted

const D := preload("res://core/battle/battle_diagnostics.gd")
const P := preload("res://core/battle/battle_diag_pack.gd")

const ROOT := "user://mod372"


## 一套隔离目录：{root, battles, pinned, viewing}
static func fresh(tag: String) -> Dictionary:
	var root := ROOT.path_join(tag)
	clear(root)
	var out := {"root": root, "battles": root.path_join("battles"), "pinned": root.path_join("pinned"), "viewing": root.path_join("viewing")}
	DirAccess.make_dir_recursive_absolute(root)
	return out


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
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 目录里全部文件（含无关文件）→ 字节摘要
static func files(dir: String) -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	d.include_hidden = true
	for f in d.get_files():
		out[f] = FileAccess.get_file_as_bytes(dir.path_join(f)).hex_encode().sha256_text().substr(0, 16)
	return out


static func _counters() -> Dictionary:
	return {"written": D.written, "failures": D.failures}


static func _delta(before: Dictionary) -> Dictionary:
	return {"written": D.written - int(before["written"]), "failures": D.failures - int(before["failures"])}


## 写一场：诊断包进 battles、观看记录进 viewing，同一个主干。{pack_path, view_path, delta, pack_kept, view_kept, stem}
## pack_kept / view_kept：写完（含原入口的滚动删旧）后返回的路径上还有没有文件
static func write_one(dirs: Dictionary, pack: BattleDiagPack, record: Dictionary, stem: String, keep: int) -> Dictionary:
	var c := _counters()
	var p := D.write(pack, stem, String(dirs["battles"]), keep)
	var v := D.write_viewing(record, stem, String(dirs["viewing"]), keep) if not record.is_empty() else ""
	return {"stem": stem, "pack_path": p, "view_path": v, "delta": _delta(c),
		"pack_kept": p != "" and FileAccess.file_exists(p), "view_kept": v != "" and FileAccess.file_exists(v)}


## 固定一份：{dst, src_exists, existed, overwrote, same_bytes, readable, problems, rerun_same, delta}
static func pin_one(path: String, pinned: String) -> Dictionary:
	var c := _counters()
	var dst_guess := pinned.path_join(path.get_file())
	var existed := FileAccess.file_exists(dst_guess)
	var old := FileAccess.get_file_as_bytes(dst_guess) if existed else PackedByteArray()
	var src := FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()
	var dst := D.pin(path, pinned)
	var out := {"dst": dst, "src_exists": FileAccess.file_exists(path), "existed": existed, "delta": _delta(c)}
	if dst == "":
		return out
	var now := FileAccess.get_file_as_bytes(dst)
	out["same_bytes"] = now == src
	out["overwrote"] = existed and old != now
	var pack := D.load_pack(dst)
	out["readable"] = pack != null
	out["problems"] = pack.problems() if pack != null else []
	out["rerun_same"] = pack != null and not pack.expected.is_empty() and P.compare(pack.expected, P.summary(pack.rerun())).is_empty()
	return out


## 独立算「按文件名升序只留最近 keep 份」后该在的文件
static func expect_keep(names: Array, ext: String, keep: int) -> Array:
	var mine: Array = names.filter(func(n: String) -> bool: return n.ends_with(ext))
	mine.sort()
	return mine.slice(maxi(0, mine.size() - keep))


## 三个目录各自的样子：{battles, pinned, viewing}（文件 → 摘要）以及原 list 两种后缀的结果
static func snapshot(dirs: Dictionary) -> Dictionary:
	return {"battles": files(dirs["battles"]), "pinned": files(dirs["pinned"]), "viewing": files(dirs["viewing"]),
		"list_packs": D.list(dirs["battles"]), "list_views": D.list(dirs["viewing"], D.VIEWING_EXT), "list_pinned": D.list(dirs["pinned"])}


## 两个目录里按主干对齐：{both: [], pack_only: [], view_only: []}
static func pair_stems(snap: Dictionary) -> Dictionary:
	var packs := {}
	var views := {}
	for f in snap["battles"]:
		if String(f).ends_with(P.EXT):
			packs[String(f).trim_suffix(P.EXT)] = true
	for f in snap["viewing"]:
		if String(f).ends_with(D.VIEWING_EXT):
			views[String(f).trim_suffix(D.VIEWING_EXT)] = true
	var out := {"both": [], "pack_only": [], "view_only": []}
	for s in packs:
		(out["both"] if views.has(s) else out["pack_only"]).append(s)
	for s in views:
		if not packs.has(s):
			(out["view_only"] as Array).append(s)
	for k in out:
		(out[k] as Array).sort()
	return out


## 全局设置没被动过（入口都显式给了目录）
static func globals() -> Dictionary:
	return {"enabled": D.enabled, "target_dir": D.target_dir, "viewing_dir": D.viewing_dir}


## 一次看全：[param steps] 每步 {op: write|pin|prune|junk, …}。关 / 非布尔只照原入口做，不记明细
static func look(dirs: Dictionary, steps: Array, cfg: Variant = {}) -> Dictionary:
	var c := Mod372Config.from(cfg)
	var g0 := globals()
	var rows: Array = []
	for s in steps:
		var st := s as Dictionary
		var r := {}
		match String(st["op"]):
			"write":
				r = write_one(dirs, st["pack"], st.get("record", {}), String(st["stem"]), int(st.get("keep", D.KEEP)))
			"pin":
				r = pin_one(String(st["path"]), String(st.get("to", dirs["pinned"])))
			"prune":
				r = {"dropped": D.prune(String(dirs[st.get("dir", "battles")]), int(st.get("keep", D.KEEP)), String(st.get("ext", P.EXT)))}
			"junk":
				put(String(dirs[st.get("dir", "battles")]).path_join(String(st["name"])), "junk")
		r["op"] = st["op"]
		if c.why() == "":
			r["after"] = snapshot(dirs)
		rows.append(r)
	var out := {"why": c.why(), "rows": rows, "globals_same": globals() == g0}
	if c.why() == "":
		out["end"] = snapshot(dirs)
		out["pairs"] = pair_stems(out["end"])
	return out
