## MOD-519：多次修复提示合并与读取后清理。专用临时目录 user://mod519/<名>/last_repair.json，两份来源不同的 SaveReport（A = 局外、B = 一局）
## 经 append_to、read、consume。独立账只记自己追加过、且按宿主规则「有要告诉玩家的」那几份：逐类条目按追加次序拼、退款合计、
## 两个标记取或、备份与内容标记取最后一个非空；仅运行期字段（salvage、salvage_funds）不进文件。不跑读档、不做补偿。
class_name Mod519Bench
extends RefCounted

const DIR := "user://mod519"
const LISTS := ["refunded", "rehomed", "replaced", "dropped", "unenchanted", "retyped"]

var cfg: Dictionary
var path := ""
## 独立账：已写进文件、还没消费的几份（字典）
var pending: Array = []


static func make(name: String, raw: Variant = {}) -> Mod519Bench:
	var b := Mod519Bench.new()
	b.cfg = Mod519Keys.resolve(raw)
	var dir := "%s/%s" % [DIR, name]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	b.path = dir + "/" + SaveReport.FILE
	AtomicFile.remove(b.path)
	return b


## A：局外那一遍 —— 同一件退两次、挪一件、内容标记
static func rep_a() -> SaveReport:
	var r := SaveReport.new()
	r.refund(&"ale", 10, "warehouse")
	r.refund(&"ale", 10, "warehouse")
	r.rehome(&"rope", "warehouse", "ground")
	r.stamp_saved = "sA"
	r.stamp_now = "nA"
	return r


## B：一局那一遍 —— 丢一件、摘附魔、改节点类型、用了上一份、捞了东西（仅运行期）、备份
static func rep_b() -> SaveReport:
	var r := SaveReport.new()
	r.drop(&"old_sword", "board")
	r.unenchant(&"axe", "gone", "board")
	r.retype(4, &"forge", &"rest")
	r.refund(&"gem", 30, "safe")
	r.prev_used = true
	r.salvage = [{"def": "rope"}]
	r.salvage_funds = 50
	r.backup = "run.json.v3.bak"
	r.stamp_saved = "sB"
	return r


## 只有改节点类型（retyped 不算要告诉玩家的）
static func rep_retype_only() -> SaveReport:
	var r := SaveReport.new()
	r.retype(9, &"forge", &"rest")
	return r


func append(r: SaveReport) -> Error:
	var err := r.append_to(path)
	if err == OK and _tells(r):
		pending.append(r.to_dict())
	return err


## 独立判断：有没有要告诉玩家的（条目除 retyped 外任一非空，或两个标记之一）
static func _tells(r: SaveReport) -> bool:
	var d := r.to_dict()
	for k in ["refunded", "rehomed", "replaced", "dropped", "unenchanted"]:
		if not (d[k] as Array).is_empty():
			return true
	return bool(d.salvaged) or bool(d.prev_used)


## 宿主读到的样子
static func shape(r: SaveReport) -> Dictionary:
	if r == null:
		return {"none": true}
	var d := r.to_dict()
	var out := {"none": false, "total": r.refund_total(), "summary": r.summary(), "salvage": r.salvage.size(), "salvage_funds": r.salvage_funds}
	for k in LISTS:
		out[k] = (d[k] as Array).size()
	out.merge({"prev_used": d.prev_used, "salvaged": d.salvaged, "backup": d.backup, "stamp": d.content_stamp})
	return out


## 独立账：pending 拼起来该是什么
func own() -> Dictionary:
	if not bool(cfg.on):
		return {}
	if pending.is_empty():
		return {"none": true}
	var out := {"none": false, "total": 0, "salvage": 0, "salvage_funds": 0, "prev_used": false, "salvaged": false, "backup": "", "stamp": {"saved": "", "now": ""}}
	for k in LISTS:
		out[k] = 0
	for d in pending:
		for k in LISTS:
			out[k] += (d[k] as Array).size()
		for row in d.refunded:
			out.total += int(row.value)
		out.prev_used = out.prev_used or d.prev_used
		out.salvaged = out.salvaged or d.salvaged
		if d.backup != "":
			out.backup = d.backup
		for s in ["saved", "now"]:
			if d.content_stamp[s] != "":
				out.stamp[s] = d.content_stamp[s]
	return out


## 去掉宿主独有的摘要再比
static func core(d: Dictionary) -> Dictionary:
	var c := d.duplicate(true)
	c.erase("summary")
	return c


func consume() -> SaveReport:
	var r := SaveReport.consume(path)
	pending.clear()
	return r


## 主文件、上一份、临时文件在不在，主文件原文
func files() -> Dictionary:
	return {"main": FileAccess.file_exists(path), "prev": FileAccess.file_exists(AtomicFile.prev_path(path)),
		"tmp": FileAccess.file_exists(AtomicFile.tmp_path(path)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(path))),
		"text": FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""}


func write_raw(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 让下一次写失败：在 .tmp 的位置放一个目录
func block_tmp() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(path)))


func unblock_tmp() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(path)))
