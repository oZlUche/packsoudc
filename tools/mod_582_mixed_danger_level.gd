## MOD-582 工具：混合危险区的显示等级、区形校验档位与节点实际危险逐点对照。
## godot --headless --path . --script res://tools/mod_582_mixed_danger_level.gd -- --out <文件>
## 绘图参数用原分组 / 区块函数、原布局在画布坐标（缩放 1、平移 0）下算，不渲染。
extends SceneTree

const DZ := preload("res://ui/map/danger_zones.gd")
const NODE_R := 21.0     # 地图节点固定屏幕半径（与地图视图同值）

var out_path := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	var text := build()
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


static func screen_of(g: MapGraph) -> Dictionary:
	var lay := MapLayout.for_graph(g)
	return lay.positions(g, Rect2(Vector2.ZERO, lay.canvas_size(g)))


static func _lv(v: int) -> String:
	return "—" if v < 0 else str(v)


static func _ids(a: Array) -> String:
	return ",".join(a.map(func(x: Variant) -> String: return str(int(x))))


static func build() -> String:
	var L: Array[String] = []
	L.append("# MOD-582 混合危险区：显示等级、校验档位与节点实际危险（工具 tools/mod_582_mixed_danger_level.gd 生成）\n")
	L.append("环境：%s。四处「危险」：**实际** = 节点 danger（敌人强度 + danger、宝箱 / 搜索稀有度、进阶搜索提示、喘气处门槛）；**区表** = 节点 zone 与 graph.zones 成员；**绘图** = 地图区块分组的等级（有区表 → 每片按 2 级；没区表 → danger 同级相连，min(danger, 2)；不在任何组 = 0 不画）；**校验** = 区形规矩与区内内容只看区表列表首点的 danger，≥ 2 才查。" % Engine.get_version_info()["string"])
	L.append("一致 = 绘图等级、校验档位都等于 min(实际, 2)；不一致标：draw（绘图与实际不同）、check（按首点查的档与自己不同）、unchecked（实际 ≥ 2 却不在区表、不受区形校验，只在有区表时标）、zone_field（节点区号与区表不符）。\n")
	var cases := Mod582Cases.all()
	var by_name := {}
	for c in cases:
		by_name[String(c["name"])] = c
	L.append("## 总表\n")
	L.append("| 例 | 来历 | 改了什么 | 点 / 区 | 区：混合 / 查 / 区形失败 | 绘图组 / 区块（等级 1 · 2） | 挨着的同级组 | 不一致点数（首处） | 公共阻断 | 形态建议（危险区相关） |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	var detail: Array[String] = []
	for c in cases:
		var g: MapGraph = c["graph"]
		var rs := Mod582Audit.rows(g, DZ)
		c["rows"] = rs
		var zr := Mod582Audit.zone_rows(g)
		var ck := Mod582Audit.check(g)
		var dp := Mod582Audit.draw_params(g, DZ, screen_of(g), NODE_R)
		var mixed := 0
		var checked := 0
		var zf := 0
		for z in zr:
			mixed += int(bool(z["mixed"]))
			checked += int(bool(z["checked"]))
			zf += (z["fails"] as Array).size()
		var groups: Array = DZ.groups(g)
		var lv_count := {1: 0, 2: 0}
		for s in dp:
			lv_count[int(s["level"])] = int(lv_count[int(s["level"])]) + 1
		var bad := 0
		for r in rs:
			bad += int(not (r["bad"] as Array).is_empty())
		var fb := Mod582Audit.first_bad(rs)
		var fb_s := "—" if fb.is_empty() else "%d（%s）" % [int(fb["id"]), "、".join(fb["bad"])]
		var adv := Mod582Audit.zone_fails(ck["advisory"])
		L.append("| %s | %s | %s | %d / %d | %d / %d / %d | %d / %d（%d · %d） | %d | %d（%s） | %d | %s |" % [c["name"], c["kind"], c["did"], g.node_count(), g.zones.size(),
			mixed, checked, zf, groups.size(), dp.size(), lv_count[1], lv_count[2], Mod582Audit.touching_groups(g, DZ).size(), bad, fb_s,
			(ck["blocking"] as Array).size(), ("；".join(adv) if not adv.is_empty() else "—") if String(ck["checker"]) != "" else "无形态校验者（%s）" % g.layout_kind])
		detail.append_array(_detail(c, rs, zr, dp, by_name))
	L.append("")
	L.append_array(detail)
	return "\n".join(L) + "\n"


static func _detail(c: Dictionary, rs: Array[Dictionary], zr: Array[Dictionary], dp: Array[Dictionary], by_name: Dictionary) -> Array[String]:
	var L: Array[String] = []
	L.append("## %s（%s）\n" % [c["name"], c["did"]])
	if not zr.is_empty():
		L.append("| 区 | 成员 | 各档点数 | 首点（danger） | 区形校验 | 出入口 | 区形失败 |")
		L.append("|---|---|---|---|---|---|---|")
		for z in zr:
			L.append("| %d | %s | %s | %d（%s） | %s | %d | %s |" % [z["zone"], _ids(z["ids"]), JSON.stringify(z["levels"]), z["first"], _lv(z["first_danger"]),
				"查" if bool(z["checked"]) else "不查", z["gates"], ", ".join(z["fails"]) if not (z["fails"] as Array).is_empty() else "—"])
		L.append("")
	# 逐点：只列有危险、在区表、在绘图组或不一致的点
	L.append("| 点 | 类型 | 实际 | 区号 | 区表 | 绘图（组） | 校验档（取自） | 进阶搜索提示 | 不一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r in rs:
		if int(r["danger"]) == 0 and (r["table"] as Array).is_empty() and int(r["draw"]) == 0 and (r["bad"] as Array).is_empty():
			continue
		L.append("| %d | %s | %d | %d | %s | %d（%s） | %s（%s） | %s | %s |" % [r["id"], r["type"], r["danger"], r["zone"], _ids(r["table"]) if not (r["table"] as Array).is_empty() else "—",
			r["draw"], _lv(r["group"]), _lv(r["check"]), _lv(r["check_from"]), "是" if bool(r["advanced"]) else "否", "、".join(r["bad"]) if not (r["bad"] as Array).is_empty() else "—"])
	L.append("")
	L.append("绘图参数（画布坐标，浅色底图、不淡入；不渲染）：")
	L.append("")
	L.append("| 块 | 等级 | 圈进的点 | 外缘点数 | 面积 | 外框 | 底色 | 界线 | 剖得开 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for i in dp.size():
		var s: Dictionary = dp[i]
		var b: Rect2 = s["box"]
		L.append("| %d | %d | %s | %d | %.0f | (%.0f, %.0f) %.0f×%.0f | #%s | #%s | %s |" % [i, s["level"], _ids(s["ids"]), s["points"], s["area"], b.position.x, b.position.y, b.size.x, b.size.y,
			(s["fill"] as Color).to_html(), (s["edge"] as Color).to_html(), "是" if bool(s["fillable"]) else "否"])
	L.append("")
	if String(c["base"]) != "" and by_name.has(String(c["base"])):
		var base: Dictionary = by_name[String(c["base"])]
		var d := Mod582Audit.diff(base["rows"], rs, c["remap"])
		L.append("对 %s 的逐点变更（改后点 ← 改前点：字段 前 → 后）：" % c["base"])
		L.append("")
		for ch in d["changed"]:
			var parts: Array[String] = []
			for k in (ch["fields"] as Dictionary):
				parts.append("%s %s → %s" % [k, str(ch["fields"][k][0]), str(ch["fields"][k][1])])
			L.append("- %d ← %d：%s" % [ch["after"], ch["before"], "；".join(parts)])
		var fa: Dictionary = d["first_bad_before"]
		var fz: Dictionary = d["first_bad_after"]
		L.append("- 首处不一致：改前 %s，改后 %s" % ["—" if fa.is_empty() else "%d（%s）" % [fa["id"], "、".join(fa["bad"])], "—" if fz.is_empty() else "%d（%s）" % [fz["id"], "、".join(fz["bad"])]])
		L.append("")
	return L
