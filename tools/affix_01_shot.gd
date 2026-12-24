## AFFIX-01 探针：八条新词缀在悬浮窗里的样子（成立、斜着放不成立、代价条、并肩但不是最高）。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/affix_01_shot.gd -- <输出目录> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
extends CliTool

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Affix := preload("res://tests/run/test_affix_01.gd")
var _frames := 0
var _tip: HoverTip
var _out := "user://"
var _lang := "zh"
var _tier := "medium"
var _shots: Array = []
var _i := 0
var _db: ItemDatabase


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	var bg := ColorRect.new()
	bg.color = Color("3a3026")
	bg.size = Vector2(1000, 900)
	root.size = Vector2i(1000, 900)
	root.add_child(bg)
	_tip = HoverTip.new()
	bg.add_child(_tip)
	_db = Bags._db()
	# 每行：[词条, 主件, 旁边那件, 挨着放 / 斜着放]
	for row in [["grip", &"bone_broadsword", &"round_shield", true], ["grip", &"bone_broadsword", &"round_shield", false], ["abreast", &"round_shield", &"kite_shield", true],
			["physic", &"chain_mail", &"bandage", true], ["counter", &"bone_broadsword", &"brass_gear", true], ["counter", &"bone_broadsword", &"brass_gear", false],
			["seam", &"chain_mail", &"round_shield", true], ["laden", &"bone_broadsword", &"", true], ["bulky", &"kite_shield", &"", true], ["thin", &"chain_mail", &"", true]]:
		var size: Vector2i = _db.get_def(row[1]).shape.size_rotated(0)
		var rows: Array = [[row[1], Vector2i.ZERO, StringName(row[0])]]
		if row[2] != &"":
			rows.append([row[2], Vector2i(size.x, 0) if row[3] else size])
		var board := Affix.board(_db, rows)
		_shots.append(["%s_%s" % [row[0], "on" if row[3] else "off"], ItemTooltip.describe_full(Affix.item(board, row[1]), board), false])


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames % 6 == 1:
		if _i >= _shots.size():
			finish(0)
			return true
		var s: Array = _shots[_i]
		_tip.hide_tip()
		_tip.show_item(s[1], Vector2(20, 20))
		if bool(s[2]):
			_tip.pin(_tip._panel)
			_tip.set_process(false)
	elif _frames % 6 == 5:
		var s: Array = _shots[_i]
		var p := "%s/affix_01_%s_%s_%s.png" % [_out, _lang, _tier, s[0]]
		root.get_texture().get_image().save_png(p)
		print("SHOT ", p)
		_tip.set_process(true)
		_i += 1
	return false
