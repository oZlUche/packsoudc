## MOD-415 证据表：一批内存输入逐份的 ok / 实得资源 / 诊断数，合并后每条诊断的来源、路径、严重度与三种输出的定位；串批与同 ID 对照。
## godot --headless --path . --script res://tools/mod_415_import_diagnostics.gd
extends SceneTree

const X := preload("res://core/run/mod_415/mod415_diag.gd")
const T := preload("res://tests/run/test_mod_415_diag.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-415 多份内容导入错误的归属与阻断", "", "## 逐份（新上下文，每份一张报告再合并）", ""]
	var inputs := T._samples()
	var br := T._b("mod415_br")
	br["x[b]y"] = 1
	inputs.append(T._in("d/[b]br.json", br))
	var before := X.fingerprint()
	var b := X.run_batch(inputs)
	out.append("| 来源 | 种类 | ok | 实得资源 | 错误 | 警告 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	for r in b["rows"]:
		out.append("| `%s` | %s | %s | %s | %d | %d |" % [r["source"], r["kind"], _yn(r["ok"]), r["cls"] if r["got"] else "（空）", int(r["errors"]), int(r["warnings"])])
	out.append("")
	out.append("整批 ok %s；%s；有资源 %d 份、干净 %d 份；摘要一致 %s" % [_yn(b["ok"]), (b["report"] as ImportReport).summary(), int(b["got"]), int(b["built"]), _yn(X.summary_ok(b))])
	out.append("")
	out.append("## 每条诊断的定位")
	out.append("")
	out.append("| 来源 | 严重度 | 路径 | 回原字段 | 纯文本含来源+路径 | 富文本可见字含路径 | 富文本含来源 | 富文本可见字 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
	for l in X.locate(b, inputs):
		out.append("| `%s` | %s | `%s` | %s | %s | %s | %s | %s |" % [l["source"], l["sev"], l["path"], _yn(l["resolves"]), _yn(l["text_has"]), _yn(l["bb_has_path"]),
			_yn(l["bb_has_source"]), String(l["bb_line"]).left(40).replace("|", "\\|")])
	out.append("")
	out.append("## 串批与同 ID")
	out.append("")
	var deep := T._b("mod415_deep")
	deep["rules"][0]["effects"][0]["zzz"] = 1
	var one := X.run_batch([T._in("a/deep.json", deep), T._in("a/ref.json", T._ref("mod415_ref", "mod415_deep"))])
	var alone := X.run_batch([T._in("a/ref.json", T._ref("mod415_ref", "mod415_deep"))])
	var reuse := X.run_batch([T._in("a/ref.json", T._ref("mod415_ref", "mod415_deep"))], false, one["ctx"])
	var dup := X.run_batch([T._in("a/dup.json", T._b("mod415_dup")), T._in("b/dup.json", T._b("mod415_dup"))])
	out.append("| 情形 | 引用份 ok | 整批 ok | 诊断 |")
	out.append("| --- | --- | --- | --- |")
	out.append("| 同批：失败份在前，引用它的在后 | %s | %s | %s |" % [_yn(T._row(one, "a/ref.json")["ok"]), _yn(one["ok"]), (one["report"] as ImportReport).summary()])
	out.append("| 新上下文单跑引用份 | %s | %s | %s |" % [_yn(T._row(alone, "a/ref.json")["ok"]), _yn(alone["ok"]), (alone["report"] as ImportReport).summary()])
	out.append("| 沿用上一批上下文单跑引用份 | %s | %s | %s |" % [_yn(T._row(reuse, "a/ref.json")["ok"]), _yn(reuse["ok"]), (reuse["report"] as ImportReport).summary()])
	out.append("| 同 ID 两个来源 | — | %s | %s |" % [_yn(dup["ok"]), (dup["report"] as ImportReport).summary()])
	out.append("")
	out.append("不落盘：资源目录 + 用户目录 %s（前 %d 个文件 / %d 字节）" % ["不变" if X.fingerprint() == before else "有变化", int(before["n"]), int(before["bytes"])])
	print("\n".join(out))
	quit(0)


func _yn(v: Variant) -> String:
	return "是" if bool(v) else "否"
