## MOD-402 单复数与语言回退对照表（本进程只读共享表；切语言在子进程 tools/mod_402_probe.gd 里做；不写文件、不碰用户设置）：
##     godot --headless --path . --script res://tools/mod_402_count_forms.gd -- --table
## 退出 0 = 子进程各轮与独立期望一致、切回原语言无残留、本进程语言不动，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const M := preload("res://core/run/mod_402/mod402_count_forms.gd")

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(20264020)
	var want := randi()
	seed(20264020)
	var uid0 := ItemInstance._next_uid
	var lang0 := UiText.lang
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	var same_lang := UiText.lang == lang0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 本进程语言 %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "不变" if same_lang else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and same_lang and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _c(s: String) -> String:
	return "`" + s.replace("|", "\\|") + "`" if s != "" else "（空串）"


static func table() -> String:
	var lines: Array[String] = ["# MOD-402 单复数与语言回退"]
	var r := M.run_isolated(["zh", "en", "fr", "zh"])
	lines.append("")
	lines.append("子进程：`zh → en → fr → zh`，退出 %d，起始语言 %s，结束 %s。" % [r.code, r.start, r.end])
	if r.code != 0 or (r.rounds as Array).size() != 4:
		all_ok = false
		return "\n".join(lines)
	for rd in r.rounds:
		var bad := M.diff_round(rd)
		all_ok = all_ok and bad.is_empty()
		lines.append("- %s 轮：与独立期望不一致 %d 行" % [rd.lang, bad.size()])
	var residue: bool = r.rounds[0].rows == r.rounds[3].rows and r.rounds[0].synth == r.rounds[3].synth
	all_ok = all_ok and residue
	lines.append("- 切回 zh 后与第一轮：%s" % ("逐行相同，无残留" if residue else "不同"))
	lines.append_array(["", "## 按数取键与填值（子进程原实现）", "", "| 键 | n | 选到 | zh | en | fr | 占位 |", "|---|---:|---|---|---|---|---|"])
	var rows := {}
	for i in 3:
		for row in r.rounds[i].rows:
			rows.get_or_add("%s|%d" % [row.key, row.n], [row, {}, {}])[i] = row
	for k in rows:
		var trio: Array = rows[k]
		var a: Dictionary = trio[0]
		var sp := M.specs(String(a.template))
		var shown: Array[String] = []
		for x in trio:
			shown.append(_c(String(x.count)) if String(x.count) != "" else _c(String(x.template)))
		lines.append("| %s | %d | %s | %s | %s | %s | %s |" % [a.key, a.n, a.picked, shown[0], shown[1], shown[2], " ".join(PackedStringArray(sp)) + ("（实填）" if sp == ["d"] else "（只核个数）")])
	lines.append_array(["", "## 回退（自造小表，子进程原 pick，fallback = `<缺>`）", "", "| 情形 | zh | en | fr |", "|---|---|---|---|"])
	for i in M.SYNTH.size():
		lines.append("| %s | %s | %s | %s |" % [M.SYNTH[i][0], _c(String(r.rounds[0].synth[i])), _c(String(r.rounds[1].synth[i])), _c(String(r.rounds[2].synth[i]))])
	var au := M.audit(UiText.TEXT)
	lines.append_array(["", "## 共享表体检（只读，%d 条）" % UiText.TEXT.size(), ""])
	for k in au:
		lines.append("- %s：%d %s" % [k, (au[k] as Array).size(), "，".join(PackedStringArray(au[k])) if not (au[k] as Array).is_empty() else ""])
	return "\n".join(lines)
