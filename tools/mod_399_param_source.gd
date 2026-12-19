## MOD-399 证据表：仓内通用资源（事件、角色、局内增益、难度、阵营、成就）里带 {…} 的文字，逐个记号的来源；
## 每个带文字的对象与原 TextParams.of 逐键对照、同名遮蔽、字典整数键报错。只读不改。
## godot --headless --path . --script res://tools/mod_399_param_source.gd
extends SceneTree

const X := preload("res://core/run/mod_399/mod399_params.gd")
const DIRS := ["res://data/events/", "res://data/characters/", "res://data/run_buffs/", "res://data/difficulties/", "res://data/factions/", "res://data/achievements/"]


func _init() -> void:
	var out: Array[String] = ["# MOD-399 说明占位键来源", ""]
	var kinds := {"format": 0, "own": 0, "outside": 0}
	var owners := 0
	var differ: Array[String] = []
	var outside: Array[String] = []
	var shadow_rows: Array[String] = []
	var hz: Array[String] = []
	var unexported: Array[String] = []
	var files := 0
	for dir in DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".tres"):
				continue
			var res := load(dir + f)
			if res == null:
				continue
			files += 1
			var seen := {}
			for tx in X.texts(res):
				var owner: Object = tx["owner"]
				var e := X.explain(String(tx["text"]), owner)
				for t in e["tokens"]:
					kinds[t["kind"]] = int(kinds[t["kind"]]) + 1
					if t["kind"] == "outside":
						outside.append("%s%s | %s.%s | {%s}" % [dir.trim_prefix("res://data/"), f, tx["owner_path"], tx["field"], t["token"]])
				var oid := owner.get_instance_id()
				if seen.has(oid):
					continue
				seen[oid] = true
				owners += 1
				var c := X.compare(owner)
				if not bool(c["same"]):
					differ.append("%s%s %s：%s" % [dir, f, tx["owner_path"], str(c)])
				for s in X.shadows(X.trace(owner)):
					shadow_rows.append("| %s%s | %s | %s | %s | %s |" % [dir.trim_prefix("res://data/"), f, tx["owner_path"], s["key"], s["path"], s["shadowed_by"]])
				for r in X.trace(owner):
					if r.has("exported") and not bool(r["exported"]) and bool(r["taken"]):
						unexported.append("%s%s %s → {%s}" % [dir.trim_prefix("res://data/"), f, r["path"], r["key"]])
				for h in X.hazards(owner):
					hz.append("%s%s %s" % [dir, f, h])
	out.append("扫了 %d 份资源，%d 个带文字的对象；记号：样式 / 带类型 %d、自己字段 %d、只能靠外部上下文 %d" % [files, owners, kinds["format"], kinds["own"], kinds["outside"]])
	out.append("")
	out.append("与原 TextParams.of 逐键不一致：%d 个对象 %s" % [differ.size(), "\n".join(differ)])
	out.append("")
	out.append("没导出、却进了键表的脚本变量：%s" % (", ".join(unexported) if not unexported.is_empty() else "无"))
	out.append("")
	out.append("字典整数键报错：%s" % (str(hz) if not hz.is_empty() else "无"))
	out.append("")
	out.append("## 同名遮蔽（带文字的对象里，同一个键不止一个候选；没进来的那个）")
	out.append("")
	out.append("| 资源 | 对象 | 键 | 被遮的字段 | 进来的字段 |")
	out.append("| --- | --- | --- | --- | --- |")
	out.append_array(shadow_rows)
	out.append("")
	out.append("## 只能靠外部上下文的记号（自己字段里没有；屏上下文或事件奖励给，给不到就原样显示）")
	out.append("")
	out.append("| 资源 | 字段 | 记号 |")
	out.append("| --- | --- | --- |")
	for o in outside:
		out.append("| " + o + " |")
	print("\n".join(out))
	quit(0)
