## MOD-583 工具：一次高耗时操作跨过侵蚀预警 / 推进点前的代价提示与实际结算。
## godot --headless --path . --script res://tools/mod_583_erosion_cost_preview.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"

var out_path := ""


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


func _go() -> void:
	var text := build(root)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	else:
		print(text)
	quit(0)


static func make_game(r: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		return game


static func scenarios(r: Window) -> Array:
	var mk := make_game(r)
	var out: Array = []
	out.append(["A 自然单步", Mod583Run.singles(mk)])
	out.append(["B1 连走三步", Mod583Run.walk(mk, false)])
	out.append(["B2 连走三步（只经普通点）", Mod583Run.walk(mk, false, true)])
	out.append(["B3 分三次各走一步（对照，同 B2 路线）", Mod583Run.walk(mk, true, true)])
	out.append(["C1 休息选原地耗时", Mod583Run.rest(mk, false)])
	out.append(["C2 原地等两次各 1（对照，直接调用）", Mod583Run.rest(mk, true)])
	out.append(["D1 人为高价边与终局", Mod583Run.costly(mk)])
	out.append(["D2 同 25 点分成来回步（对照）", Mod583Run.costly_split(mk)])
	out.append(["E1 截断与概率（人为）", Mod583Run.edge_cases(mk)])
	out.append(["E2 随机命中（人为）", Mod583Run.items_hit(mk)])
	out.append(["E3 只有一件、已 2 / 3 层（人为）", Mod583Run.items_hit(mk, true)])
	return out


static func _plain(s: String) -> String:
	var re := RegEx.new()
	var img := RegEx.new()
	img.compile("\\[img[^\\]]*\\][^\\[]*\\[/img\\]")
	s = img.sub(s, "金币", true)
	var coin := RegEx.new()
	coin.compile("\\[coin=(\\d+)\\]")
	s = coin.sub(s, "金币 $1", true)
	re.compile("\\[[^\\]]*\\]")
	return re.sub(s, "", true).replace("\n", " / ").replace("|", "｜")


static func build(r: Window) -> String:
	var L: Array[String] = []
	L.append("# MOD-583 一次高耗时操作跨过侵蚀预警前的代价提示（工具 tools/mod_583_erosion_cost_preview.gd 生成）\n")
	L.append("环境：%s。自由模式、自然解锁到进阶九（侵蚀：第 18 点开始、每 12 点推进一档、提前 4 点预警；体力每次 1 + 深度；深 2 层起走进去侵蚀一件随身道具），种子 %d，关猎手。" % [Engine.get_version_info()["string"], Mod583Run.SEED])
	L.append("每个操作：确认前预览三次（ActionPreview.of / waiting），比结果是否一样、存档文本与随机流计数是否没动；记玩家此刻看得见的文字（地图浮窗 / 事件选项），再执行同一入口，记信号顺序与前后账。\n")
	var all := scenarios(r)
	L.append("## 总表\n")
	L.append("| 场景 | 操作 | 来历 | 侵蚀时钟 前→后 | 已侵蚀档 前→后 | 离推进 前 | 预警过 前→后 | 预览：行动 / 倒计时 / 体力（可能）/ 金币（可能）/ 道具侵蚀 / 毁坏 | 重复预览一致 / 存档没动 / 随机流没动 | 实际变化：体力 / 金币 / 道具 | 不符 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|---|")
	var detail: Array[String] = []
	for sc in all:
		var mr: Mod583Run = sc[1]
		for o: Dictionary in mr.ops:
			var b: Dictionary = o["before"]
			var a: Dictionary = o["after"]
			var pre: Dictionary = o["pre"]
			var p: Dictionary = pre.get("p", {})
			var ps := "—" if p.is_empty() else "%d / %d / %d（%d）/ %d（%d）/ %s / %s" % [p[ActionPreview.ACTIONS], p[ActionPreview.COUNTDOWN], p[ActionPreview.VITALITY], p[ActionPreview.VITALITY_MAYBE],
				p[ActionPreview.MONEY], p[ActionPreview.MONEY_MAYBE], ["不会", "可能", "一定"][int(p[ActionPreview.ITEM_LAYER])], ["不会", "可能", "一定"][int(p[ActionPreview.ITEM_LOSS])]]
			var same := "—" if pre.is_empty() else "%s / %s / %s" % ["是" if bool(pre["repeat_same"]) else "否", "是" if bool(pre["save_same"]) else "否", "是" if bool(pre["rng_same"]) else "否"]
			var lay_b: Dictionary = b["layers"]
			var lay_a: Dictionary = a["layers"]
			var layer_gain := 0
			for k in lay_a:
				layer_gain += int(lay_a[k]) - int(lay_b.get(k, 0))
			var mm := Mod583Cost.mismatches(o["rows"])
			L.append("| %s | %s | %s | %d→%d | %d→%d | %d | %d→%d | %s | %s | %+d / %+d / 层 +%d、件 %d→%d | %s |" % [sc[0], o["name"], o["tag"], b["eclock"], a["eclock"], b["bands"], a["bands"], b["left"], b["warned_for"], a["warned_for"],
				ps, same, int(a["vit"]) - int(b["vit"]), int(a["money"]) - int(b["money"]), layer_gain, b["items"], a["items"], "；".join(mm) if not mm.is_empty() else "—"])
			detail.append("### %s · %s（%s）\n" % [sc[0], o["name"], o["tag"]])
			detail.append("- 操作前看得见的文字：%s" % (_plain(String(o["visible"])) if String(o["visible"]) != "" else "（无）"))
			if not p.is_empty():
				detail.append("- 预览浮窗文字（lines）：%s" % _plain(String(pre["text"])))
			detail.append("- 信号顺序：%s" % Mod583Cost.order(o["events"]))
			var rows: Array = o["rows"]
			if not rows.is_empty():
				detail.append("")
				detail.append("| 项 | 类 | 预览 | 实际 | 对上 |")
				detail.append("|---|---|---|---|---|")
				for row: Dictionary in rows:
					detail.append("| %s | %s | %s | %s | %s |" % [row["item"], row["kind"], str(row["pred"]), str(row["actual"]), "是" if bool(row["ok"]) else "否"])
			detail.append("")
		for n in mr.notes:
			detail.append("- 布置 / 备注（%s）：%s" % [sc[0], n])
		detail.append("")
		mr.close()
	L.append("")
	L.append("## 逐项\n")
	L.append_array(detail)
	return "\n".join(L) + "\n"
