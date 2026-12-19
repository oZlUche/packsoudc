## MOD-421 证据表：正式目录只读对照（原 check_kind vs 本模块同步骤），临时副本里每个场景的原值、导出值、首差路径与结论。
## godot --headless --path . --script res://tools/mod_421_asset_parity.gd
extends SceneTree

const X := preload("res://core/run/mod_421/mod421_parity.gd")

const NAMES := {
	"key_order": "键序变化（JSON 键倒写）",
	"array_order": "对象数组前两件对调",
	"nested_len": "对象数组删中间一件",
	"string_len": "字符串数组少末件",
	"default_in_json": "JSON 显式写默认值",
	"default_in_asset": "资产改回默认值",
	"multi": "资产三处改动",
	"type": "数写成字符串",
	"approx": "数差 1e-5 以内",
	"int_approx": "大整数差 1（补件）",
	"parse_fail": "JSON 不是对象",
	"load_fail": "资产文件不在",
}


func _cell(v: Variant) -> String:
	return X.brief(v).replace("|", "\\|")


func _init() -> void:
	var out: Array[String] = ["# MOD-421 作者配置与运行资产的差异定位", "", "## 正式目录（只读）", ""]
	out.append("| 种类 | 份数 | 原检查条数 | 本模块问题份数 | 多处差异份数 | 近似放过份数 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	var total := 0
	var approx_paths: Array = []
	for kind: String in ContentPaths.ORDER:
		var r := X.real_kind(kind)
		approx_paths.append_array(r["approx_paths"])
		total += int(r["files"])
		out.append("| %s | %d | %d | %d | %d | %d |" % [kind, int(r["files"]), int(r["host"]), int(r["mine"]), int(r["multi"]), int(r["approx"])])
	out.append("")
	out.append("共 %d 份。" % total)
	out.append("")
	for line: String in approx_paths:
		out.append("- 近似放过：%s" % line)
	out.append("")
	var c := X.cases("tool")
	out.append("## 双向清单（临时副本 damage_types，加一份只有 JSON、一份只有资产）")
	out.append("")
	out.append("| id | JSON | 资产 | 结论 |")
	out.append("| --- | --- | --- | --- |")
	var verdicts := {}
	for r: Dictionary in c["sides"]["rows"]:
		verdicts[r["id"]] = r["verdict"]
	for r: Dictionary in c["sides"]["inventory"]:
		out.append("| %s | %s | %s | %s |" % [r["id"], "有" if r["json"] else "无", "有" if r["asset"] else "无", verdicts.get(r["id"], "")])
	out.append("")
	out.append("## 场景（临时副本）")
	out.append("")
	out.append("| 场景 | 原检查结论 | 原检查首差 | 全部差异（路径：JSON 值 → 导出值，种类） | 首差一致 | 文本一致 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	var broken := X.broken_cases()
	for name: String in NAMES:
		var row: Dictionary = c[name]
		var ds: Array[String] = []
		for d: Dictionary in row["diffs"]:
			ds.append("`%s`：%s → %s（%s%s）" % [d["path"], _cell(d["json"]), _cell(d["asset"]), d["kind"], "，首个差异下标 %d" % int(d["first_index"]) if d.has("first_index") else ""])
		out.append("| %s | %s | %s | %s | %s | %s |" % [NAMES[name], row["verdict"], _cell(row["host_first"]) if row["host_first"] != "" else "—",
			"<br>".join(ds) if not ds.is_empty() else "—", "是" if X.agrees(row) else "否", "是" if bool(row.get("text_same", false)) else "否"])
	for name: String in broken:
		out.append("| 语法坏：%s | %s | — | — | — | — |" % ["JSON" if name == "parse_fail" else "资产", broken[name]["verdict"]])
	out.append("")
	out.append("资产改回默认值前 treasure_chance = %s。" % str(c["default_old"]))
	X.wipe(String(c["base"]))
	X.wipe(String(c["sides_base"]))
	var dir := "res://docs/collaboration/推进/工作中/claude-4/MOD-421-evidence"
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("parity.md"), FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("\n".join(out))
	quit()
