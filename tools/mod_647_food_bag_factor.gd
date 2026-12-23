## MOD-647 工具：吃下时记的包倍率与食物翻倍分开核 —— 各场景真局跑一遍，出对照表。
## godot --headless --path . --script res://tools/mod_647_food_bag_factor.gd -- --out <文件> [--seed N]
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")

var out_path := ""
var sd := 7
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--seed" and i + 1 < args.size():
			sd = int(args[i + 1])
	_go.call_deferred()


## 一局新的 [Mod647Run]
static func open(c: TestSupport.Content, prefix: String, p_seed: int, raw: Variant = null) -> Mod647Run:
	var f := Support.flow(c, prefix)
	Support.pass_tutorials(f)
	return Mod647Run.open(f, p_seed, raw)


static func shut(m: Mod647Run, prefix: String) -> void:
	m.close()
	Support.cleanup(prefix)


static func content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", PackedStringArray(["loadouts", "faiths", "buffs", "characters", "events", "meta_rules"]))


## 阶段行 → 表格行
static func table(m: Mod647Run) -> Array[String]:
	var out: Array[String] = []
	out.append("| 阶段 | 来源 | 吃下的件（编号 / 在哪 / 宿主包效果） | 倍率 宿主·自推 | 步数 宿主·自推 | 生效中（定义 剩步 ×倍率） | 翻倍 | 编译差 | 预期 | 明细 | 对上 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for r in m.rows:
		if r.has("off"):
			out.append("| %s | %s | — | — | — | — | — | — | — | — | 停（%s） |" % [r["label"], r["src"], r["off"]])
			continue
		var ate: Dictionary = r["ate"]
		var a := "—"
		var mu := "—"
		var stp := "—"
		if not ate.is_empty():
			a = "%s #%d / %s / %s" % [ate["id"], int(ate["uid"]), ate["at"], ate["fx_host"]]
			if bool(ate.get("got", false)):
				mu = "%s · %s" % [Mod647Run._num(float(ate["mult_entry"])), Mod647Run._num(float(ate["mult_expect"]))]
				stp = "%d · %d" % [int(ate["steps"]), int(ate["steps_expect"])]
			else:
				mu = "没吃成"
		var live: Array[String] = []
		for h in r["host"]:
			live.append("%s %d ×%s" % [h["id"], int(h["left"]), Mod647Run._num(float(h["mult"]))])
		var d: Dictionary = r["diff"]
		var dd := (d["stats"] as Dictionary).duplicate()
		var dtxt := Mod647Calc.fmt(dd)
		if not (d["axes"] as Dictionary).is_empty():
			dtxt += "；轴 " + Mod647Calc.fmt(d["axes"])
		var e: Dictionary = r["expect"]
		var etxt := Mod647Calc.fmt(e["stats"])
		if not (e["axes"] as Dictionary).is_empty():
			etxt += "；轴 " + Mod647Calc.fmt(e["axes"])
		var nt: Array[String] = []
		for n in d["notes"]:
			nt.append("%s×%d：%s（%s）" % [n["id"], int(n["stacks"]), Mod647Calc.fmt(n["mods"]), String(n["note"]).replace("\n", " / ")])
		var ok := "是" if bool(r["ok"]) else "否：" + "；".join(r["why"])
		out.append("| %s | %s | %s | %s | %s | %s | ×%s | %s | %s | %s | %s |" % [r["label"], r["src"], a, mu, stp,
			"、".join(live) if not live.is_empty() else "无", Mod647Run._num(float(r["factor"])), dtxt, etxt,
			"<br>".join(nt) if not nt.is_empty() else "无", ok])
	return out


func w(s: String) -> void:
	md.append(s)
	print(s)


func _go() -> void:
	var c := content()
	w("# MOD-647 吃下时记的包倍率与食物翻倍分开核（种子 %d）" % sd)
	w("")
	w("每个场景开一局新的自由模式（套装 standard、不奉神、猎手关）。「编译差」= 同一刻编译两次（带饱食 / 饱食模块暂停）的基线差；"
		+ "「预期」= 自己从定义推：基础属性 × 吃下那一刻自己找的包倍率 × 翻倍（急速不翻），轴层数只按定义。乘算因子为 1 时两者应相等。")
	var bad := 0
	for sc in [["A 包对照", "bags"], ["B 同类两份先后吃", "two_same"], ["C 翻倍取得前后", "double"], ["D 轴层数", "axes"], ["E 到期", "expiry"]]:
		var prefix := "mod647tool_%s" % sc[1]
		var m := open(c, prefix, sd)
		match String(sc[1]):
			"bags": Mod647Scenes.bags(m)
			"two_same": Mod647Scenes.two_same(m)
			"double": Mod647Scenes.double(m)
			"axes": Mod647Scenes.axes(m)
			_: Mod647Scenes.expiry(m)
		w("")
		w("## " + String(sc[0]))
		w("")
		for n in m.notes:
			w("- " + n)
		w("")
		for line in table(m):
			w(line)
		for r in m.rows:
			if not bool(r.get("ok", true)):
				bad += 1
		shut(m, prefix)
	var m2 := open(c, "mod647tool_pv", sd)
	var pv := Mod647Scenes.preview(m2)
	w("")
	w("## F 预览不消耗")
	w("")
	w("| 看了什么 | 宿主状态前后一样 |")
	w("|---|---|")
	for p in pv:
		w("| %s | %s |" % [p[0], "是" if p[1] == p[2] else "否"])
		if p[1] != p[2]:
			bad += 1
	for n in m2.notes:
		w("- " + n)
	w("")
	for line in table(m2):
		w(line)
	shut(m2, "mod647tool_pv")
	var m3 := open(c, "mod647tool_rf", sd)
	var rf := Mod647Scenes.refuse(m3)
	w("")
	w("## G 拒绝不吞件")
	w("")
	w("| 吃什么 | 吃前在哪 | 吃后在哪 | 宿主返回空 | 份数 前→后 | 吃过几次 前→后 |")
	w("|---|---|---|---|---|---|")
	for p in rf:
		w("| %s | %s | %s | %s | %d→%d | %d→%d |" % [p[0], p[1], p[2], "是" if p[3] else "否", p[4], p[5], p[6], p[7]])
		if not p[3] or p[1] != p[2] or p[4] != p[5] or p[6] != p[7]:
			bad += 1
	w("")
	for line in table(m3):
		w(line)
	shut(m3, "mod647tool_rf")
	w("")
	w("对不上的行：%d" % bad)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	# 真走图会打仗：战斗存档在工作线程上写（BattleTraceWriter），退出前等它写完，否则引擎收尾时崩（退出码 134）
	BattleTraceWriter.flush()
	quit(0 if bad == 0 else 1)
