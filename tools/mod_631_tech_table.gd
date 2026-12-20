## MOD-631 逐步表 + 截图：新档 → 开放前（页签、方法调用）→ 办委托开放 → 旧页 → 重开页签 → 按【点亮】→ 旧键再发。
## 用法：xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_631_tech_table.gd -- <dir>
extends SceneTree

const G := preload("res://core/run/mod_631/mod631_tech_gate.gd")
const P := preload("res://tools/mod_631_tech_probe.gd")

var _dir := ""
var _rows: Array[String] = []
var _game = null
var _flow: GameFlow = null
var _counter: Dictionary = {}


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if not args.is_empty() else "user://mod_631"
	DirAccess.make_dir_recursive_absolute(_dir)
	root.size = Vector2i(1600, 900)
	var got := P.open(root)
	_game = got[0]
	_flow = got[1]
	_counter = got[2]
	_flow.meta.insight += 10
	var screen = P.to_tech(_game, _flow)
	await _row(screen, "新档，【直接置位】见识 +10，进科技页签", "01_locked")
	var g := G.guarded(_flow, P.ONE)
	await _row(screen, "副本提交「%s」：拒 %s" % [P.ONE, str(g["why"])], "")
	var ok := _flow.upgrade_tech(P.TWO)
	await _row(screen, "【方法调用】开放前 upgrade_tech(%s) → %s" % [P.TWO, ok], "")
	var rep := _flow.report_commission(P.OPENER)
	await _row(screen, "委托页【办理】《第一份勘察记录》→ ok %s done %s" % [rep["ok"], rep.get("done", false)], "02_after_report")
	screen.show_tab("expedition")
	screen.show_tab("tech")
	await _row(screen, "切走再切回科技页签", "03_reopen")
	var tech = screen.get("_tech")
	tech.select(P.ONE)
	var stale: Button = tech.upgrade_button(P.ONE)
	P.press(screen, P.ONE)
	await _row(screen, "按【点亮】（%s）" % P.ONE, "04_lit")
	P.press_stale(stale)
	await _row(screen, "旧键再发一次 pressed", "")
	var f := FileAccess.open(_dir.path_join("a1_steps.md"), FileAccess.WRITE)
	f.store_string("\n".join(["# MOD-631 逐步表", "", "见识为【直接置位】；方法调用那一行玩家路径触发不到。", "",
		"| 步 | 页签显示 | 键 | 拒因（%s / %s） | 见识 | %s 级 / %s 级 | 派生 buff | meta.changed 累计 | 面板说 | 截图 |" % [P.ONE, P.TWO, P.ONE, P.TWO],
		"|---|---|---|---|---|---|---|---|---|---|"] + _rows) + "\n")
	f.close()
	P.close(_game)
	print("mod_631: wrote ", _dir)
	quit(0)


func _row(screen, what: String, shot: String) -> void:
	for _i in 4:
		await process_frame
	var l := P.look(screen, P.ONE)
	var page := "说明板" if l["locked_shown"] else ("科技面板" if l["panel_shown"] else "—")
	var key := "不在" if l["key"] == "none" else ("%s（%s）" % [l["key"], "灰" if l["key_disabled"] else "可按"])
	if shot != "":
		var img := root.get_texture().get_image()
		img.resize(int(img.get_width() * 0.5), int(img.get_height() * 0.5), Image.INTERPOLATE_BILINEAR)
		img.save_jpg(_dir.path_join(shot + ".jpg"), 0.85)
	_rows.append("| %s | %s | %s | %s / %s | %d | %d / %d | %s | %d | %s | %s |" % [what, page, key, str(G.why(_flow, P.ONE)), str(G.why(_flow, P.TWO)), _flow.meta.insight,
		TechService.level(_flow.meta, P.ONE), TechService.level(_flow.meta, P.TWO), str(G.snap(_flow, P.ONE)["buffs"]), int(_counter["changed"]), String(l["said"]), shot + ".jpg" if shot != "" else ""])
