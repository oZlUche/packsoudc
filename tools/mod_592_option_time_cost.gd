## MOD-592 工具：营地物件与事件选项在确认前写的扣时，对照实际执行的行动账与倒计时差。真实游戏屏。
## godot --headless --path . --script res://tools/mod_592_option_time_cost.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const A9 := &"ascension_9"
const EVENTS := [&"event_ward_recess", &"event_clock_oiler", &"event_cracked_foundry", &"event_supply_bundle", &"event_field_stretcher"]

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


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


## [[标题, 造法]…]：造法收 make_game、返回 Mod592Run
static func scenarios() -> Array:
	var out: Array = [
		["休息营地 · 普通", func(mk: Callable) -> Mod592Run: return Mod592Run.camp(mk, &"")],
		["休息营地 · 进阶九", func(mk: Callable) -> Mod592Run: return Mod592Run.camp(mk, A9)],
		["帐篷 · 进阶九 · 起点不多扣（布置）", func(mk: Callable) -> Mod592Run: return Mod592Run.camp(mk, A9, 0)],
		["帐篷 · 进阶九 · 起点多扣一步（布置）", func(mk: Callable) -> Mod592Run: return Mod592Run.camp(mk, A9, 1)],
		["搜索点 · 进阶九 · 搜索", func(mk: Callable) -> Mod592Run: return Mod592Run.search(mk, A9, false)],
		["搜索点 · 进阶九 · 离开（取消）", func(mk: Callable) -> Mod592Run: return Mod592Run.search(mk, A9, true)],
	]
	for id in EVENTS:
		out.append(["%s · 进阶九 · 耗时项" % id, func(mk: Callable) -> Mod592Run: return Mod592Run.event(mk, A9, id, "wait", 30 if id == &"event_field_stretcher" else 0)])
	out.append(["event_field_stretcher · 体力满（耗时项灰）", func(mk: Callable) -> Mod592Run: return Mod592Run.event(mk, A9, &"event_field_stretcher", "wait")])
	out.append(["event_clock_oiler · 不碰机关（取消）", func(mk: Callable) -> Mod592Run: return Mod592Run.event(mk, A9, &"event_clock_oiler", "free")])
	out.append(["帐篷两个原地耗时（构造）", func(mk: Callable) -> Mod592Run: return Mod592Run.double_wait(mk, A9)])
	out.append(["倒计时暂停（构造）", func(mk: Callable) -> Mod592Run: return Mod592Run.no_countdown(mk)])
	return out


func _go() -> void:
	var mk := make_game(root)
	w("# MOD-592 营地与事件选项的实际扣时对照")
	w()
	w("真实游戏屏：自由模式、种子 7、关猎手、体力 9999。「可见」= 营地物件悬停字 / 下方按钮 / 事件屏按钮；「原始」= 选项里原地耗时的行动点；「期望」= 同一起点 CountdownModule.spent_at 差；「预览」= ActionPreview.waiting（界面没接）。")
	w()
	w("## 原始效果与可见文字（全部事件定义里带原地耗时的选项）")
	w()
	w("| 事件 | 序号 | 文字原样 | 原地耗时 | 第一个 | 个数 | 之后另算 | 条件数 |")
	w("|---|---|---|---|---|---|---|---|")
	var probe := Mod592Run.open(mk, "m592_cat", &"")
	for c: Dictionary in Mod592Cost.catalog(probe.run.events.event_defs):
		w("| %s | %d | %s | %d | %d | %d | %s | %d |" % [c["event"], int(c["i"]), String(c["label"]).replace("|", "/"), int(c["base"]), int(c["first"]), int(c["count"]),
			"、".join(c["follow"]) if not (c["follow"] as Array).is_empty() else "—", int(c["requires"])])
	probe.close()
	w()
	w("## 实际对照")
	for sc: Array in scenarios():
		var r: Mod592Run = (sc[1] as Callable).call(mk)
		_block(String(sc[0]), r)
		r.close()
		await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func w(s: String = "") -> void:
	md.append(s)


func _block(title: String, r: Mod592Run) -> void:
	w()
	w("### " + title)
	w()
	for n in r.notes:
		w("- " + n)
	for op: Dictionary in r.ops:
		var row: Dictionary = op["row"]
		var e: Dictionary = row["expect"]
		var d: Dictionary = op["diff"]
		var j: Dictionary = op["judge"]
		var pv: Dictionary = e["preview"]
		w("- **%s**（%s）：可见「%s」%s；原始耗时 %d（%d 个）%s" % [op["name"], op["tag"], row["visible"], "" if bool(row["ok"]) else "（灰：%s）" % row["why"], int(row["base"]), int(row["count"]),
			"；之后另算：" + "、".join(row["follow"]) if bool(row["conditional"]) else ""])
		w("  - 确认前：文字写的数 %s；同一起点期望 行动 %d、%s（多扣 %d）；预览 %s；下一个多扣起点还差 %s；重复读一致 %s" % [str(row["shown_all"]), int(e["actions"]), _cd(int(e["countdown"])),
			int(e["extra"]), "行动 %d、%s" % [int(pv.get(ActionPreview.ACTIONS, 0)), _cd(int(pv.get(ActionPreview.COUNTDOWN, -1)))] if not pv.is_empty() else "无",
			str(op["boundary"]) if int(op["boundary"]) >= 0 else "—", _yn(bool(op["preview_repeat"]))])
		w("  - 按下：宿主接了 %s；实际 行动 %+d、%s、体力 %+d、钱 %+d、侵蚀档 %+d、事件结算 %+d、营地已用份 %+d；屏 %d → %d" % [_yn(bool(op["took"])), int(d["clock"]), _cd(int(d["countdown"])), int(d["vit"]),
			int(d["money"]), int(d["bands"]), int(d["resolved"]), int(d["rest_used"]), int(op["before"]["screen"]), int(op["after"]["screen"])])
		if bool(j["refused"]):
			w("  - 灰的点了宿主不接：什么都没动 %s" % _yn(bool(j["actions_ok"])))
			continue
		w("  - 行动 = 原始：%s；倒计时 = 期望：%s；预览 = 实际：%s；文字的数 = 实际倒计时：%s" % [_yn(bool(j["actions_ok"])), _yn(bool(j["countdown_ok"])), _yn(bool(j["preview_ok"])), _yn(bool(j["text_ok"]))])


static func _cd(n: int) -> String:
	return "倒计时 −%d" % n if n >= 0 else "无倒计时"


static func _yn(b: bool) -> String:
	return "是" if b else "否"
