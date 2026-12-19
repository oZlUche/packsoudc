## MOD-577 证据：休息与商店覆盖失败最早可判断的阶段（离线评估，原生成全程跑完）。
## free_mode 原配置 large / medium，根 [--first, --first + --count)；每根原版一次 + 副本两轮，对齐后逐次判。
## 用法：godot --headless --path . --script res://tools/mod_577_coverage_rejection_bound.gd -- --out <文件> [--first 5301] [--count 80]
extends SceneTree

const P := preload("res://core/run/mod_577/mod577_profile.gd")

var out_path := ""
var first := P.FIRST
var count := P.COUNT


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--first" and i + 1 < args.size():
			first = int(args[i + 1])
		if args[i] == "--count" and i + 1 < args.size():
			count = int(args[i + 1])
	_go.call_deferred()


func _go() -> void:
	var e := P.env()
	var md: Array[String] = []
	md.append("# MOD-577 覆盖必败最早可判断的阶段（工具 tools/mod_577_coverage_rejection_bound.gd 生成）")
	md.append("")
	md.append("环境：%s，%s，%s × %d，调试构建 %s，负载 %s。free_mode 原配置，根 %d～%d。耗时只看相对关系，调试构建不代表发布表现。" % [e["engine"], e["os"], e["cpu"], e["cores"], e["debug"], e["loadavg"], first, first + count - 1])
	md.append("")
	md.append("步骤（每步之后各判一次）：" + "，".join(Mod577Typer.STEPS.map(func(s: String) -> String: return s + ("（" + Mod577Typer.NAMED[s] + "）" if Mod577Typer.NAMED.has(s) else ""))))
	md.append("口径：naive = 只看现在的类型；relaxed = 只锁固定点；rules = relaxed 再去掉高危区与挨着固定禁止对的点（判的是「必被拒」）；writers = 按原代码写入点的上界（任何一步都不往固定点、高危区、被吸收的路线点写喘气处；配额之后上界 = 现有加上此刻 _can_become 答应的；覆盖补位之后只看现在）。")
	md.append("格子 = 判必败次数 / 其中原校验覆盖拒 / 覆盖没拒但别的规则拒 / 整张通过（后两列非零 = 误判）。")
	var data := P.measure(first, count)
	var detail: Array[String] = []
	for sc: String in P.SCALES:
		var s := P.summary(data[sc])
		md.append("")
		md.append("## %s" % sc)
		md.append("")
		md.append("到了类型分配的尝试 %d 次，原校验覆盖拒 %d 次；对齐问题：%s；固定点之后改过类型：%d；最终图高危区里的喘气处：%d。" % [s["attempts"], s["coverage_fails"],
			"无" if (s["bad"] as Array).is_empty() else "；".join(s["bad"]), (s["fixed_bad"] as Array).size(), s["danger_havens"]])
		md.append("")
		md.append("| 口径 | " + " | ".join(Mod577Typer.STEPS) + " | 未判出 |")
		md.append("|---|" + "---|".repeat(Mod577Typer.STEPS.size() + 1))
		for mode: String in Mod577Bound.MODES:
			var cells: Array = (s["per"][mode] as Array).map(func(c: Dictionary) -> String: return "%d/%d/%d/%d" % [c["hit"], c["right"], c["other_rule"], c["passed"]])
			md.append("| %s | %s | %d |" % [mode, " | ".join(cells), s["undetected"][mode]])
		md.append("")
		md.append("首个判出的步（覆盖拒的那些）：")
		md.append("")
		for mode: String in Mod577Bound.MODES:
			var f: Dictionary = s["first"][mode]
			var ks: Array = f.keys()
			ks.sort()
			md.append("- %s：%s；未判出 %d" % [mode, "，".join(ks.map(func(k: int) -> String: return "%s %d" % [Mod577Typer.STEPS[k], f[k]])) if not ks.is_empty() else "—", s["undetected"][mode]])
		md.append("")
		md.append("各步新增 / 移除的喘气处（次数合计）：新增 %s；移除 %s" % [_kv(s["made"]), _kv(s["gone"])])
		md.append("")
		md.append("耗时中位（微秒，每次尝试）：")
		md.append("")
		md.append("| 步骤 | 本步（副本） | naive 判 | relaxed 判 | rules 判 | writers 判 |")
		md.append("|---|---|---|---|---|---|")
		for k in Mod577Typer.STEPS.size():
			md.append("| %s | %.0f | %s |" % [Mod577Typer.STEPS[k], P.median(s["step_us"][k]),
				" | ".join(Mod577Bound.MODES.map(func(m: String) -> String: return "%.0f" % P.median(s["judge_us"]["%s|%d" % [m, k]])))])
		md.append("")
		md.append("一次尝试（中位，微秒）：拓扑 + 类型 + 传送点（扣掉副本）%.0f；其中原类型分配 + 传送点 %.0f；校验 %.0f。" % [P.median(s["build_us"]), P.median(s["rest_us"]), P.median(s["validate_us"])])
		md.append("")
		md.append(_saving(s))
		detail.append("")
		detail.append("### %s 覆盖拒的每次尝试" % sc)
		detail.append("")
		detail.append("| 根 | 第几次 | 拒因 | 最终够不着（类型：个数） | naive | relaxed | rules | writers |")
		detail.append("|---|---|---|---|---|---|---|---|")
		for row: Dictionary in s["rows"]:
			if not bool(row["coverage"]):
				continue
			var fb: Dictionary = row["final_by"]
			detail.append("| %d | %d | %s | %s | %s |" % [row["seed"], row["i"], ",".join(row["rules"]),
				"，".join(fb.keys().map(func(t: String) -> String: return "%s：%d" % [t, (fb[t] as Array).size()])),
				" | ".join(Mod577Bound.MODES.map(func(m: String) -> String:
					var f := int(row["modes"][m]["first"])
					return "未判出" if f < 0 else Mod577Typer.STEPS[f]))])
		var rescued: Array = (s["rows"] as Array).filter(func(row: Dictionary) -> bool: return (row["rules"] as Array).is_empty() and bool(row["modes"]["naive"]["steps"][0]))
		detail.append("")
		detail.append("naive 反例（道路确定后「判必败」、最后整张通过，被后续补位救回）：%d 次；其中到覆盖补位之前每一步都还「判必败」的 %d 次。" % [rescued.size(),
			rescued.filter(func(row: Dictionary) -> bool: return bool(row["modes"]["naive"]["steps"][Mod577Typer.STEPS.find("quota")])).size()])
	md.append_array(detail)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	print("\n".join(md))
	quit(0)


static func _kv(d: Dictionary) -> String:
	var ks: Array = d.keys()
	ks.sort()
	return "—" if ks.is_empty() else "，".join(ks.map(func(k: String) -> String: return "%s %d" % [k, d[k]]))


## 理论可省：writers 在第 k 步判出 → 省下之后各步（副本耗时近似）、传送点与校验；判定开销 = 只在配额后与覆盖补位后两处判（之前各步 writers 从没判出过）
static func _saving(s: Dictionary) -> String:
	var saved: Array = []
	var cost: Array = []
	var share: Array = []
	for row: Dictionary in s["rows"]:
		var f := int(row["modes"]["writers"]["first"])
		if not bool(row["coverage"]) or f < 0:
			continue
		var done := 0
		for k in f + 1:
			done += int(row["step_us"][k])
		var sv := maxi(0, int(row["rest_us"]) - done) + int(row["validate_us"])
		saved.append(sv)
		var c := int(row["modes"]["writers"]["us"][Mod577Typer.STEPS.find("quota")])
		if f > Mod577Typer.STEPS.find("quota"):
			c += int(row["modes"]["writers"]["us"][f])
		cost.append(c)
		share.append(float(sv) / maxf(1.0, float(row["build_us"]) + float(row["validate_us"])))
	if saved.is_empty():
		return "理论可省：没有判出的覆盖拒。"
	var cost_pass: Array = []
	for row: Dictionary in s["rows"]:
		if bool(row["coverage"]):
			continue
		cost_pass.append(int(row["modes"]["writers"]["us"][Mod577Typer.STEPS.find("quota")]) + int(row["modes"]["writers"]["us"][Mod577Typer.STEPS.find("coverage")]))
	return "理论可省（writers 判出的 %d 次，中位）：省下 %.0f 微秒（之后各步 + 传送点 + 校验），占该次尝试 %.1f%%；判定开销 %.0f 微秒（只在配额后、覆盖补位后两处判）；没被覆盖拒的尝试两处白判 %.0f 微秒。拓扑在类型之前，早判省不到。" % [
		saved.size(), P.median(saved), P.median(share) * 100.0, P.median(cost), P.median(cost_pass)]
