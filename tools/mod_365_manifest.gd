## MOD-365 证据表：照原 ExperimentManifest.make / stamp 在本卡临时目录开清单、盖章、落盘回读，打印分组、来源分列与不一致。
## godot --headless --path . --script res://tools/mod_365_manifest.gd
extends SceneTree

const M := preload("res://core/run/calibration/experiment_manifest.gd")
const X := preload("res://core/run/mod_365/mod365_manifest.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-365 清单与行回读", ""]
	var c := X.fresh_dir("tool_content")
	X.tree(c, {"items/a.tres": "A", "enemies/e.tres": "E"})
	var dirs: Array[String] = [c.path_join("items"), c.path_join("enemies")]
	var a := M.make(M.SYNTHETIC, {"mode": "fixed", "fights": 4, "nest": {"k": 1}}, dirs, {"d1": {"hp": 10}})
	var b := M.make(M.SYNTHETIC, {"nest": {"k": 1}, "fights": 4, "mode": "fixed"}, dirs, {"d1": {"hp": 10}})
	out.append("## 同输入开两次（第二次配置键序倒过来）")
	out.append("")
	out.append("| 分组 | 键 | 第一次 | 第二次 |")
	out.append("| --- | --- | --- | --- |")
	for g in [["每次生成", X.PER_RUN], ["环境", X.ENV], ["可复现", X.REPRO]]:
		for k in g[1]:
			out.append("| %s | %s | `%s` | `%s` |" % [g[0], k, _short(a[k]), _short(b[k])])
	out.append("")
	out.append("不同的键：%s" % JSON.stringify(X.compare(a, b)))
	out.append("")
	var rows: Array = []
	for s in M.SOURCES:
		rows.append({"n": s, "row_source": s})
	rows.append({"n": "x", "row_source": "playtest"})
	rows.append({"n": "old", "raw": true})
	var l := X.look([{"tag": "tool", "source": M.SYNTHETIC, "config": {"fights": 4}, "dirs": dirs, "rows": rows}])
	var r: Dictionary = l["rows"][0]
	out.append("## 五类来源各一行 + 五类外一行 + 旧行，清单来源 = synthetic")
	out.append("")
	out.append("分列：%s" % JSON.stringify(r["by_source"], "", true))
	out.append("")
	out.append("| 位置 | 不一致 | 值 |")
	out.append("| --- | --- | --- |")
	for p in r["problems"]:
		out.append("| %s | %s | %s |" % [p["at"], p["what"], str(p.get("value", ""))])
	out.append("")
	out.append("存读漂移（规范摘要 写前→读回）：%s" % JSON.stringify(r["drift"], "", true))
	out.append("")
	out.append("## 内容摘要")
	out.append("")
	var p1 := X.fresh_dir("tool_p1")
	var p2 := X.fresh_dir("tool_p2")
	X.tree(p1, {"a.tres": "A"})
	X.tree(p2, {"a.tres": "A"})
	var empty := X.fresh_dir("tool_empty")
	out.append("| 情形 | 原摘要 | 相对路径另算 |")
	out.append("| --- | --- | --- |")
	out.append("| 同内容 目录 1 | `%s` | `%s` |" % [M.content_hash([p1] as Array[String]), X.my_content([p1] as Array[String], true)["hash"]])
	out.append("| 同内容 目录 2 | `%s` | `%s` |" % [M.content_hash([p2] as Array[String]), X.my_content([p2] as Array[String], true)["hash"]])
	out.append("| 空目录（%s） | `%s` | |" % [X.dir_state(empty), M.content_hash([empty] as Array[String])])
	out.append("| 缺目录（%s） | `%s` | |" % [X.dir_state(empty + "_no"), M.content_hash([empty + "_no"] as Array[String])])
	out.append("| 同目录给两次 | `%s` | |" % M.content_hash([p1, p1] as Array[String]))
	X.tree(p2, {"ab": "c"})
	DirAccess.remove_absolute(p2.path_join("a.tres"))
	var h1 := M.content_hash([p2] as Array[String])
	DirAccess.remove_absolute(p2.path_join("ab"))
	X.tree(p2, {"abc": ""})
	out.append("| ab=\"c\" 对 abc=\"\" | `%s` / `%s` | |" % [h1, M.content_hash([p2] as Array[String])])
	for d in [c, p1, p2, empty]:
		X.clear(d)
	print("\n".join(out))
	quit(0)


func _short(v: Variant) -> String:
	return JSON.stringify(v, "", true) if not (v is String) else String(v)
