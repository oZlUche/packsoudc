## MOD-391 证据表：每份仓内难度定义 dump → JSON → build 的逐路径对照（相同 / 表示变化 / 丢失），两轮文本是否稳定，共享子项与整数键字典。
## godot --headless --path . --script res://tools/mod_391_resource_roundtrip.gd
extends SceneTree

const X := preload("res://core/run/mod_391/mod391_snap.gd")
const DIR := "res://data/difficulties/"


func _init() -> void:
	var out: Array[String] = ["# MOD-391 难度快照往返明细", "", "| 定义 | 相同 | 表示变化 | 丢失 | 多出 | 两轮文本一致 | 三轮稳定 | 报错字段 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	var names := Array(DirAccess.get_files_at(DIR)).filter(func(f): return String(f).ends_with(".tres"))
	names.sort()
	var samples: Array[String] = []
	for f in names:
		var d := (load(DIR + f) as Resource).duplicate(true)
		var r := X.roundtrip(d)
		var c: Dictionary = r["count"]
		out.append("| %s | %d | %d | %d | %d | %s | %s | %s |" % [f, int(c["same"]), int(c["repr"]), int(c["lost"]), int(c["extra"]), "是" if bool(r["round_same"]) else "否", "是" if bool(r["settles"]) else "否", ",".join(r["hazards"])])
		for row in r["rows"]:
			if String(row["verdict"]) != "same" and (samples.size() < 12 or not String(row["path"]).begins_with("search_floors")) and samples.size() < 60:
				var b: Variant = row["before"]
				var a: Variant = row["after"]
				samples.append("| %s | %s | %s | %s | %s | %s |" % [f, row["path"], row["verdict"], (b["decl"] if b != null else ""), ("%s %s" % [b["got"], str(b["value"])] if b != null else "—"), ("%s %s" % [a["got"], str(a["value"])] if a != null else "—")])
	out.append("")
	out.append("## 非「相同」行（search_floors 只列前 12 行，其余全列）")
	out.append("")
	out.append("| 定义 | 路径 | 判定 | 声明 | 原件 | 读回 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	out.append_array(samples)
	out.append("")
	var a12 := (load(DIR + "ascension_12.tres") as DifficultyDef).duplicate(true) as DifficultyDef
	if a12.mechanics.size() >= 1:
		a12.mechanics.append(a12.mechanics[0])
		var r12 := X.roundtrip(a12)
		var id := X.identity(a12, r12["built"], "mechanics")
		out.append("## 共享子项（ascension_12 机制[0] 再放一份到末尾）")
		out.append("")
		var last := a12.mechanics.size() - 1
		var built: DifficultyDef = r12["built"]
		out.append("原件 [0] 与 [%d] 同一对象：%s；读回同一对象：%s；读回与原件共用对象：%s" % [last, a12.mechanics[0] == a12.mechanics[last], built.mechanics[0] == built.mechanics[last], id["same_object_as_original"]])
		out.append("")
	var e := (load(DIR + "normal.tres") as DifficultyDef).duplicate(true) as DifficultyDef
	e.search_floors = {3: [1, 2], "normal": [3, 3, 3]}
	out.append("## 整数键字典（normal.search_floors = {3: [1, 2], \"normal\": [3, 3, 3]}，实调原拍照）")
	out.append("")
	out.append("报错字段：%s" % str(X.hazards(e)))
	var snap := ResourceSnapshot.dump(e)
	out.append("拍照里该字段：%s" % str(snap.get("search_floors", "<没有>")))
	var b2 := ResourceSnapshot.build(JSON.parse_string(JSON.stringify(snap))) as DifficultyDef
	out.append("读回该字段：%s" % (str(b2.search_floors) if b2 != null else "null"))
	print("\n".join(out))
	quit(0)
