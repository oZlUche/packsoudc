## MOD-81 改星隔离提交前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_81_star_commit.gd -- --out table.md
## 注入失败三处、写入失败、原规则拒绝、凭据检查、关新改星结清、两轮读回后的下一抽。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")
const S71 := preload("res://core/run/mod_71/mod71_star.gd")
const S := preload("res://core/run/mod_81/mod81_star.gd")


static func _line(label: String, r: Dictionary, p: P07StarRerollPractice, before: String) -> String:
	var f := S.facts(p)
	return "| %s | %s | %s | %d | %s | %d | %s |" % [label, String(r.get("why", "")) if String(r.get("why", "")) != "" else "ok",
		str(r.get("types", r.get("type", ""))), int(f["left"]), String(f["map"]).get_slice("@", 2).substr(0, 8),
		(p.record["log"] as Array).size(), "原样" if JSON.stringify(p.to_dict()) == before else "已变"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var head := ["| 步骤 | 结果 | 种类 | 余次 | 地图摘要 | 日志行 | 真实对象 |", "|---|---|---|---|---|---|---|"]
	var lines: Array[String] = ["# MOD-81 改星隔离提交前后表", "", "## 注入失败（目标 5，无牌；回调每次读真实对象）", ""]
	lines.append_array(head)
	var cfg := Mod24Config.from({})
	for stage in ["build", "spend", "settle"]:
		var p := P.open(M.FULL, [])
		var st := S.new_state()
		var before := JSON.stringify(p.to_dict())
		var ver := S.map_version(p)
		var seen := {"ok": true}
		var probe := func(real: P07StarRerollPractice, _at: String) -> void:
			seen["ok"] = bool(seen["ok"]) and S.map_version(real) == ver and JSON.stringify(real.to_dict()) == before
		var r := S.confirm(p, cfg, st, "c1", S.look(p), 5, {}, {"fail_at": stage, "probe": probe})
		lines.append(_line("%s 失败（回调见旧图：%s）" % [stage, "是" if bool(seen["ok"]) else "否"], r, p, before))
		before = JSON.stringify(p.to_dict())
		lines.append(_line("同号 c1 重试", S.confirm(p, cfg, st, "c1", S.look(p), 5), p, before))
	lines.append_array(["", "## 凭据、拒绝、关新改星（持 04S1）", ""])
	lines.append_array(head)
	var q := P.open(M.FULL, [K.S1])
	var sq := S.new_state()
	var b0 := JSON.stringify(q.to_dict())
	lines.append(_line("不可达目标 99", S.confirm(q, cfg, sq, "c0", S.look(q), 99), q, b0))
	var other := P.open(M.FULL, [K.S1])
	S71.step_to(other, cfg, 1)
	b0 = JSON.stringify(q.to_dict())
	lines.append(_line("别处的凭据", S.confirm(q, cfg, sq, "c1", S.look(other), 6, {"two": true}), q, b0))
	var tk := S.look(q)
	b0 = JSON.stringify(q.to_dict())
	lines.append(_line("双选 c1", S.confirm(q, cfg, sq, "c1", tk, 6, {"two": true}), q, b0))
	b0 = JSON.stringify(q.to_dict())
	lines.append(_line("同号同参 c1", S.confirm(q, cfg, sq, "c1", tk, 6, {"two": true}), q, b0))
	lines.append(_line("同号异参 c1→5", S.confirm(q, cfg, sq, "c1", tk, 5), q, b0))
	var off := Mod24Config.from({"reroll.start": false, "reroll.two": false})
	lines.append(_line("关新改星：新单", S.confirm(q, off, sq, "c2", S.look(q), 1), q, b0))
	var tk2 := S.look(q)
	lines.append(_line("关新改星：结清第 2 种", S.choose(q, off, sq, "k1", tk2, 1), q, b0))
	b0 = JSON.stringify(q.to_dict())
	lines.append(_line("同号重发 k1", S.choose(q, off, sq, "k1", tk2, 1), q, b0))
	lines.append_array(["", "## 两轮读回后下一抽（目标 5）", ""])
	lines.append_array(head)
	var rt := Mod81Run.round_trip(q, off, sq)
	rt = Mod81Run.round_trip(rt[0], rt[1], rt[2])
	var b: P07StarRerollPractice = rt[0]
	lines.append("| 读回两轮 | 点边与余次%s | — | %d | — | — | — |" % ["一致" if S.facts(b) == S.facts(q) else "不同", b.left()])
	var bq := JSON.stringify(q.to_dict())
	lines.append(_line("未读回：c3", S.confirm(q, cfg, sq, "c3", S.look(q), 5), q, bq))
	var bb := JSON.stringify(b.to_dict())
	lines.append(_line("读回后：c3", S.confirm(b, cfg, rt[2], "c3", S.look(b), 5), b, bb))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
