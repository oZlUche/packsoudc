## MOD-365：实验来源和版本记录的一致性。照原 ExperimentManifest.make / stamp 开清单、给自造行盖章，
## 独立重算规范摘要与内容摘要，按 balance_experiment.write 的写法落进本卡临时目录再回读，逐项标出不一致；
## 把清单字段分成每次生成（标识、时间）、本进程环境（构建、引擎）与可复现部分（来源、格式、摘要、配置）
class_name Mod365Manifest
extends RefCounted

const M := preload("res://core/run/calibration/experiment_manifest.gd")

const ROOT := "user://mod365"
## 每次 make 都不同
const PER_RUN: Array[String] = ["experiment_id", "started_at"]
## 同一构建、同一引擎下不变（BuildInfo 进程内缓存）
const ENV: Array[String] = ["build_id", "engine_version"]
## 同样输入必得同样值
const REPRO: Array[String] = ["schema_version", "source", "content_hash", "suite_hash", "seed_manifest", "config"]
const ROW_KEYS: Array[String] = [M.K_SCHEMA, M.K_SOURCE, M.K_BUILD]


# ---------------------------------------------------------------- 临时目录

static func fresh_dir(tag: String) -> String:
	var dir := ROOT.path_join(tag)
	clear(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


static func clear(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	d.include_hidden = true
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	for sub in d.get_directories():
		clear(dir.path_join(sub))
	DirAccess.remove_absolute(dir)


## 按 {相对路径: 文本} 写一棵树（中间目录自动建）
static func tree(dir: String, files: Dictionary) -> void:
	for rel in files:
		var p := dir.path_join(String(rel))
		DirAccess.make_dir_recursive_absolute(p.get_base_dir())
		var f := FileAccess.open(p, FileAccess.WRITE)
		f.store_string(String(files[rel]))
		f.close()


# ---------------------------------------------------------------- 独立重算

## 规范摘要的独立算法：递归把字典按键重排后用不排序的 stringify，再 sha256 取 16 位
static func my_canonical(v: Variant) -> String:
	return JSON.stringify(_sorted(v)).sha256_text().substr(0, 16)


static func _sorted(v: Variant) -> Variant:
	if v is Dictionary:
		var keys: Array = (v as Dictionary).keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		var out := {}
		for k in keys:
			out[String(k)] = _sorted(v[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _sorted(x))
	return v


## 内容摘要的独立算法。[param relative] 为真时路径改用相对各自根目录（看搬目录是否改值）。
## 返回 {hash, files}：files 是参与计算的文件（原算法的顺序）
static func my_content(dirs: Array[String], relative: bool = false) -> Dictionary:
	var rows: Array = []     # [key, path]
	for d in dirs:
		for p in _walk(d):
			rows.append([String(p).trim_prefix(d + "/") if relative else String(p), p])
	if rows.is_empty():
		return {"hash": "", "files": []}
	rows.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for r in rows:
		ctx.update(String(r[0]).to_utf8_buffer())
		var bytes := FileAccess.get_file_as_bytes(String(r[1]))
		if not bytes.is_empty():
			ctx.update(bytes)
	return {"hash": ctx.finish().hex_encode().substr(0, 16), "files": rows.map(func(r: Array) -> String: return String(r[0]))}


static func _walk(dir: String) -> Array:
	var out: Array = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if not (f.ends_with(".uid") or f.ends_with(".import")):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		if not sub.begins_with("."):
			out.append_array(_walk(dir.path_join(sub)))
	return out


## 目录状态：missing（打不开）/ empty（一个算数的文件都没有）/ files
static func dir_state(dir: String) -> String:
	if DirAccess.open(dir) == null:
		return "missing"
	return "empty" if _walk(dir).is_empty() else "files"


# ---------------------------------------------------------------- 字段分组

## 清单字段分到 per_run / env / repro；extra = 不认识的键，missing = 少了的键
static func split(manifest: Dictionary) -> Dictionary:
	var out := {"per_run": {}, "env": {}, "repro": {}, "extra": [], "missing": []}
	for group in [["per_run", PER_RUN], ["env", ENV], ["repro", REPRO]]:
		for k in group[1]:
			if manifest.has(k):
				(out[group[0]] as Dictionary)[k] = manifest[k]
			else:
				(out["missing"] as Array).append(k)
	for k in manifest:
		if not (String(k) in PER_RUN or String(k) in ENV or String(k) in REPRO):
			(out["extra"] as Array).append(String(k))
	return out


## 实验标识拆开：{ok, prefix, ms, rand}
static func id_parts(id: String) -> Dictionary:
	var re := RegEx.create_from_string("^([^-]+)-([0-9a-f]+)-([0-9a-f]{8})$")
	var m := re.search(id)
	if m == null:
		return {"ok": false}
	return {"ok": true, "prefix": m.get_string(1), "ms": m.get_string(2).hex_to_int(), "rand": m.get_string(3)}


static func time_ok(s: String) -> bool:
	return RegEx.create_from_string("^\\d{4}-\\d\\d-\\d\\dT\\d\\d:\\d\\d:\\d\\dZ$").search(s) != null


## 两份清单逐键比，按分组列不同的键
static func compare(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {"per_run": [], "env": [], "repro": [], "extra": []}
	var keys := {}
	for k in a:
		keys[String(k)] = true
	for k in b:
		keys[String(k)] = true
	var names: Array = keys.keys()
	names.sort()
	for k in names:
		if a.has(k) and b.has(k) and my_canonical(a[k]) == my_canonical(b[k]):
			continue
		var g := "per_run" if k in PER_RUN else ("env" if k in ENV else ("repro" if k in REPRO else "extra"))
		(out[g] as Array).append(k)
	return out


# ---------------------------------------------------------------- 盖章

## 盖章前后：{same_ref, added, overwritten: {键: [前, 后]}, after}
static func stamp_case(row: Dictionary, source: String) -> Dictionary:
	var before := row.duplicate(true)
	var back := M.stamp(row, source)
	var added: Array = []
	var over := {}
	for k in ROW_KEYS:
		if not before.has(k):
			added.append(k)
		elif my_canonical(before[k]) != my_canonical(row[k]):
			over[k] = [before[k], row[k]]
	var others_same := true
	for k in before:
		if not (String(k) in ROW_KEYS) and my_canonical(before[k]) != my_canonical(row.get(k)):
			others_same = false
	return {"same_ref": is_same(back, row), "added": added, "overwritten": over, "others_same": others_same, "after": row.duplicate(true)}


## 按来源分列：五类各自计数，五类之外的进 other（列出原值），没有来源键的进 none
static func by_source(rows: Array) -> Dictionary:
	var out := {"none": 0, "other": {}}
	for s in M.SOURCES:
		out[s] = 0
	for r in rows:
		var row := r as Dictionary
		if not row.has(M.K_SOURCE):
			out["none"] = int(out["none"]) + 1
			continue
		var s := String(row[M.K_SOURCE])
		if s in M.SOURCES:
			out[s] = int(out[s]) + 1
		else:
			(out["other"] as Dictionary)[s] = int((out["other"] as Dictionary).get(s, 0)) + 1
	return out


# ---------------------------------------------------------------- 落盘与回读

## 照 balance_experiment.write 的写法：manifest.json（缩进、键排序、末尾换行）+ cases.jsonl（键排序一行一条）；
## [param seeds] 为真时也写 seeds.json。返回写出的文件
static func write_set(dir: String, manifest: Dictionary, rows: Array, seeds: bool = true) -> Array[String]:
	var files: Array[String] = []
	DirAccess.make_dir_recursive_absolute(dir)
	var lines: Array[String] = []
	for r in rows:
		lines.append(JSON.stringify(r, "", true))
	var texts := {"manifest.json": JSON.stringify(manifest, "  ", true) + "\n",
		"cases.jsonl": "\n".join(lines) + ("\n" if not lines.is_empty() else "")}
	if seeds:
		texts["seeds.json"] = "{}\n"
	for name in texts:
		var f := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
		if f == null:
			return files
		f.store_string(texts[name])
		f.close()
		files.append(dir.path_join(name))
	return files


## 回读一套：{manifest, rows, bad_lines, problems}。problems 每条 {at, what, …}：
## 清单缺键 / 多键、来源不在五类、格式版本不对、标识或时间格式、种子清单文件不在；
## 行：旧行（无格式键）、格式版本不对、无来源 / 来源不在五类 / 与清单来源不同、构建与清单不同
static func read_back(dir: String) -> Dictionary:
	var problems: Array = []
	var mtext := FileAccess.get_file_as_string(dir.path_join("manifest.json"))
	var mv: Variant = JSON.parse_string(mtext) if mtext != "" else null
	var manifest: Dictionary = mv if mv is Dictionary else {}
	if manifest.is_empty():
		problems.append({"at": "manifest", "what": "unreadable"})
	else:
		var sp := split(manifest)
		for k in sp["missing"]:
			problems.append({"at": "manifest", "what": "missing", "key": k})
		for k in sp["extra"]:
			problems.append({"at": "manifest", "what": "extra", "key": k})
		if manifest.has("source") and not (String(manifest["source"]) in M.SOURCES):
			problems.append({"at": "manifest", "what": "source_unknown", "value": manifest["source"]})
		if manifest.has("schema_version") and int(manifest["schema_version"]) != M.SCHEMA_VERSION:
			problems.append({"at": "manifest", "what": "schema", "value": manifest["schema_version"]})
		if manifest.has("experiment_id") and not bool(id_parts(String(manifest["experiment_id"]))["ok"]):
			problems.append({"at": "manifest", "what": "id_format", "value": manifest["experiment_id"]})
		if manifest.has("started_at") and not time_ok(String(manifest["started_at"])):
			problems.append({"at": "manifest", "what": "time_format", "value": manifest["started_at"]})
		var seeds := String(manifest.get("seed_manifest", ""))
		if seeds != "" and not FileAccess.file_exists(dir.path_join(seeds)):
			problems.append({"at": "manifest", "what": "seed_file_missing", "value": seeds})
	var rows: Array = []
	var bad: Array = []
	var n := 0
	for line in FileAccess.get_file_as_string(dir.path_join("cases.jsonl")).split("\n", false):
		n += 1
		var rv: Variant = JSON.parse_string(line)
		if not (rv is Dictionary):
			bad.append(n)
			problems.append({"at": "row %d" % n, "what": "unreadable"})
			continue
		var row: Dictionary = rv
		rows.append(row)
		var at := "row %d" % n
		if not row.has(M.K_SCHEMA):
			problems.append({"at": at, "what": "old_row"})
		elif not (row[M.K_SCHEMA] is float or row[M.K_SCHEMA] is int) or int(row[M.K_SCHEMA]) != M.ROW_SCHEMA:
			problems.append({"at": at, "what": "row_schema", "value": row[M.K_SCHEMA]})
		if not row.has(M.K_SOURCE):
			problems.append({"at": at, "what": "no_source"})
		else:
			var s := String(row[M.K_SOURCE])
			if not (s in M.SOURCES):
				problems.append({"at": at, "what": "source_unknown", "value": s})
			if manifest.has("source") and s != String(manifest["source"]):
				problems.append({"at": at, "what": "source_mismatch", "value": s, "manifest": manifest["source"]})
		if not row.has(M.K_BUILD):
			problems.append({"at": at, "what": "no_build"})
		elif manifest.has("build_id") and String(row[M.K_BUILD]) != String(manifest["build_id"]):
			problems.append({"at": at, "what": "build_mismatch", "value": row[M.K_BUILD], "manifest": manifest["build_id"]})
	return {"manifest": manifest, "rows": rows, "bad_lines": bad, "problems": problems}


## 存进去再读回来，可复现部分的规范摘要还一样吗：{key: [写前, 读回]}，只列不同的
static func roundtrip_drift(manifest: Dictionary, back: Dictionary) -> Dictionary:
	var out := {}
	for k in REPRO + ENV:
		if manifest.has(k) and M.canonical_hash(manifest[k]) != M.canonical_hash(back.get(k)):
			out[k] = [M.canonical_hash(manifest[k]), M.canonical_hash(back.get(k))]
	return out


# ---------------------------------------------------------------- 一次看全

## [param cases] 每条 {tag, source, config, dirs, suite, rows}：照原入口 make、给每行盖 source（行自带的 source 用 row_source 指定），
## 落盘回读。关 / 非布尔只照原入口 make，不回读
static func look(cases: Array, cfg: Variant = {}) -> Dictionary:
	var c := Mod365Config.from(cfg)
	var why := c.why()
	var made: Array = []
	for cs in cases:
		var d := cs as Dictionary
		var dirs: Array[String] = []
		dirs.assign(d.get("dirs", []))
		made.append(M.make(String(d.get("source", M.SYNTHETIC)), d.get("config", {}), dirs, d.get("suite")))
	if why != "":
		return {"why": why, "manifests": made}
	var out: Array = []
	for i in cases.size():
		var d := cases[i] as Dictionary
		var rows: Array = []
		for r in d.get("rows", []):
			var row := (r as Dictionary).duplicate(true)
			var src := String(row.get("row_source", d.get("source", M.SYNTHETIC)))
			row.erase("row_source")
			rows.append(M.stamp(row, src) if not bool(row.get("raw", false)) else row)
		var dir := fresh_dir("look_%s" % String(d.get("tag", i)))
		write_set(dir, made[i], rows, bool(d.get("seeds", true)))
		var back := read_back(dir)
		out.append({"tag": d.get("tag", i), "manifest": made[i], "split": split(made[i]), "problems": back["problems"],
			"by_source": by_source(back["rows"]), "drift": roundtrip_drift(made[i], back["manifest"])})
		clear(dir)
	return {"why": "", "manifests": made, "rows": out}
