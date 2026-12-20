## MOD-630 中英画面 + 逐批表：真实开局（收起开局质变、自然走路再弹）与【直接置位】（收起后直接 3 级），宿主 / 副本各一遍。
## 用法：xvfb-run -a -s "-screen 0 2560x1600x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_630_caption_shots.gd -- <dir>
extends SceneTree

const P := preload("res://tools/mod_630_caption_probe.gd")
const T := preload("res://tests/ui/test_mod_630_pick_caption.gd")
const C := preload("res://core/run/mod_630/mod630_caption.gd")

var _dir := ""
var _lines: Array[String] = []


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	_dir = args[0] if not args.is_empty() else "user://mod_630"
	DirAccess.make_dir_recursive_absolute(_dir)
	root.size = Vector2i(1600, 900)
	_lines.append_array(["# MOD-630 选牌窗两层标题逐批表", ""])
	var s := T.real_sample(root)
	_lines.append("## 真实开局（开局质变收起，自然走路到窗再弹）样例：%s" % str(s))
	_lines.append("")
	if not s.is_empty():
		for copy in [false, true]:
			var res := T.replay_real(root, s, copy)
			_table("真实开局 · " + ("副本" if copy else "宿主"), res["rows"])
	for lang in ["zh", "en"]:
		for copy in [false, true]:
			await _shots(lang, copy)
	var f := FileAccess.open(_dir.path_join("a1_rows.md"), FileAccess.WRITE)
	f.store_string("\n".join(_lines) + "\n")
	f.close()
	print("mod_630: wrote ", _dir)
	quit(0)


func _table(title: String, rows: Array) -> void:
	_lines.append("### " + title)
	_lines.append("")
	_lines.append("| 当前等级 | 本批类型 | 本批级别 | 面板文案键 | 外层实际 | 面板实际 | 判定 |")
	_lines.append("|---|---|---|---|---|---|---|")
	for r in rows:
		_lines.append(P.row_text(r))
	_lines.append("")


## 【直接置位】收起开局质变后直接 3 级：逐批截图
func _shots(lang: String, copy: bool) -> void:
	var got := P.open(root, lang)
	var flow: GameFlow = got[1]
	var map = P.depart(got[0], flow, 1)
	var lv := LevelModule.of(flow.run)
	map.close_level_pick()
	P.set_level(lv, 3)
	map.show_level_pick()
	var sync: P.CaptionSync = null
	if copy:
		sync = P.CaptionSync.new()
		sync.map = map
	var rows := []
	var n := 0
	while map._level_pick != null and n < 6:
		n += 1
		if sync != null:
			sync.sync()
		for _i in 4:
			await process_frame
		var r := P.look(map)
		r["judge"] = C.judge(r["cur"], P._outer_of(r["outer"], int(r["level_now"])), bool(r["inner_shown"]))
		rows.append(r)
		var img := root.get_texture().get_image()
		img.resize(int(img.get_width() * 0.5), int(img.get_height() * 0.5), Image.INTERPOLATE_BILINEAR)
		img.save_jpg(_dir.path_join("set3_%s_%s_%d.jpg" % [lang, "copy" if copy else "host", n]), 0.85)
		map._level_pick_panel.choose(0)
	_table("【直接置位】收起开局质变后直接 3 级 · %s · %s（截图 set3_%s_%s_N.jpg）" % [lang, "副本" if copy else "宿主", lang, "copy" if copy else "host"], rows)
	if sync != null:
		sync.free()
	P.close(got[0])
