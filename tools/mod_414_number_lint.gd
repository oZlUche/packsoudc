## MOD-414 证据表：逐类样例的切段、可见数与原判定；结构缺口逐条（漏检 / 误报 / 路径反查）；正式作者内容逐份对照汇总。
## godot --headless --path . --script res://tools/mod_414_number_lint.gd
extends SceneTree

const X := preload("res://core/run/mod_414/mod414_lint.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-414 说明文字数字检查的覆盖与定位", "", "## 逐类样例（只在内存里造）", ""]
	out.append("| 原文 | 切段 | 可见数 | 应查 | 原判 | 结论 |")
	out.append("| --- | --- | --- | --- | --- | --- |")
	for text in ["减少 -0.5 秒", "提高 25%", "三秒一下", "{dmg} 点伤害", "[color=#ff3300]红[/color]", "[font_size=24]大[/font_size]", "颜色 #ff3300 的字",
			"持续 [3 秒", "{dmg 点 2 次", "[第 3 阶段] 开始", "按 [key=slot_1]", "按 [key=rotate_cw]", "持续３秒", "[开战时] 加速"]:
		var segs: Array = X.segments(text).map(func(g: Dictionary) -> String: return "%s:%s" % [g["kind"], g["s"]])
		var ns: Array = X.numbers(text).map(func(n: Dictionary) -> String: return "%s %s" % [n["kind"], n["s"]])
		var should := X.should_flag(text)
		var host := TextLint.has_bare_number(text)
		out.append("| `%s` | %s | %s | %s | %s | %s |" % [text, " · ".join(segs).replace("|", "\\|"), "、".join(ns) if not ns.is_empty() else "—",
			_yn(should), _yn(host), "一致" if should == host else ("漏检" if should else "误报")])
	out.append("")
	out.append("## 结构缺口（路径对照）")
	out.append("")
	out.append("| 数据 | 原命中 | 独立应查 | 漏检 | 误报 | 路径反查失败 | 其他可见 |")
	out.append("| --- | --- | --- | --- | --- | --- | --- |")
	var cases := [
		{"options": [{"label": "走 2 步"}, {"labels": {"zh": "走 3 步", "en": "Walk 3"}, "result": {"text": "得 {gold} 金"}}, {"sub": [{"description": "等 5 秒"}]}]},
		{"text": {"zh": "3 秒", "en": "3 s"}},
		{"descriptions": "持续 4 秒"},
		{"texts": {"zh": ["第 1 句", "第二句"]}},
		{"text": ["第 1 句"]},
		{"a.b": {"note": "2 次"}},
		{"x": {"a": {"b": {"note": "7"}}}, "x.a": {"b": {"note": "8"}}},
		{"name": "第 2 号", "title": "3 层", "lines": ["说 4 句"]},
		{"id": "ev_3", "value": 12, "next": "n2"},
	]
	for d in cases:
		var c := X.compare(d)
		out.append("| `%s` | %s | %s | %s | %s | %s | %s |" % [JSON.stringify(d), _p(c["host"]), _p(c["mine"]), _p(c["miss"]), _p(c["extra"]), _p(c["bad_path"]), _p(c["other"])])
	out.append("")
	var s := X.scan_all()
	out.append("## 正式作者内容")
	out.append("")
	out.append("作者 JSON %d 份，说明串 %d 段；原 `TextLint.scan_all` %d 条；独立与原不一致或有其他可见数字的 %d 份。" % [int(s["files"]), int(s["seen"]), int(s["host_all"]), (s["rows"] as Array).size()])
	print("\n".join(out))
	quit(0)


func _yn(b: bool) -> String:
	return "是" if b else "否"


func _p(list: Array) -> String:
	if list.is_empty():
		return "—"
	return "<br>".join(list.map(func(h: Dictionary) -> String: return "`%s`" % String(h["path"])))
