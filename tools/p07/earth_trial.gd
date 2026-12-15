## P07-0 大地免费试摆 · 独立启动（不用开局、不用奉神、不碰存档）：
##     godot --path . --script res://tools/p07/earth_trial.gd                       ← 直接打开试摆窗，手动玩，关窗退出
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_trial.gd -- --shot=<目录> [--lang=zh|en]
##                                                                                   ← 按执行单走一遍并截图
## 截图步骤：借来（0,1 大地）→ 拖着悬停到 (1,1)（大地 → 支柱）→ 放下 → 移到 (2,2) 穹顶 → 撤销 → 关掉天光 → 展开示例格 → 重置。
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
extends CliTool

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _w: EarthTrialWindow = null
var _host: Control = null
var _frames := 0
var _i := 0
var _steps: Array[String] = ["start", "hover", "drop", "dome", "undo", "no_sky", "examples", "reset"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


## 进了场景树再开窗（开窗要量屏幕）
func _open() -> bool:
	var items := ItemDatabase.new()
	items.load_dir()
	_w = EarthTrialWindow.open(_host, items)
	if _w == null:
		push_error("钢圆盾或示例牌缺失，开不了试摆")
		finish(1)
		return false
	if _shot == "":
		_w.tree_exited.connect(func(): finish(0))
	return true


## 第 (x, y) 格中心在窗口里的位置
func _at(c: Vector2i) -> Vector2:
	return _w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * _w.grid.cell_px


func tick(_delta: float) -> bool:
	if _w == null:
		return not _open()
	if _shot == "":
		return false
	_frames += 1
	if _frames % 10 == 1:
		if _i >= _steps.size():
			finish(0)
			return true
		var uid := _w.earth().shield_uid()
		match _steps[_i]:
			"hover":
				_w._begin(uid, Vector2i.ZERO, [] as Array[int])
				_w._hover(_at(Vector2i(1, 1)))
			"drop":
				_w._drop(_at(Vector2i(1, 1)))
			"dome":
				_w.earth().move(uid, Vector2i(2, 2), 0)
				_w._refresh()
			"undo":
				_w._undo()
			"no_sky":
				_w.card_keys[EarthHeavenPerk.SKY].pressed.emit()
			"examples":
				_w._toggle()
			"reset":
				_w.reset()
	elif _frames % 10 == 8:
		var path := "%s/p07_earth_%s_%s_%d_%s.png" % [_shot, _lang, _tier, _i + 1, _steps[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false
