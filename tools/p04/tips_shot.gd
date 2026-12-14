## P04-4 探针：构筑三层说明的悬浮窗截图（孤王行囊里的反击小盾：独占 / 加纱布失效 / 钉住看详情；孤王行囊自己；带词条的大剑贴边、留白休眠；大地守护支柱）。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p04/tips_shot.gd -- <输出目录> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
extends CliTool

const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const Build := preload("res://tests/run/test_p04_build.gd")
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
	# 1 独占
	var board := Build._board()
	var lone := Bags._put(board, _db, &"lone_king_pack", Vector2i.ZERO)
	var buckler := Bags._put(board, _db, &"riposte_buckler", Vector2i.ZERO)
	_shots.append(["1_solo", ItemTooltip.describe_full(buckler, board), false])
	_shots.append(["2_pinned", ItemTooltip.describe_full(buckler, board), true])
	_shots.append(["3_pack", ItemTooltip.describe_full(lone, board), false])
	var gauze := Bags._put(board, _db, &"bandage", Vector2i(2, 0))
	_shots.append(["4_crowded", ItemTooltip.describe_full(buckler, board), true])
	board.remove(gauze.uid)
	# 5 词条：贴边生效、留白休眠（包塞满）
	var b2 := Build._board(Vector2i(6, 4))
	Bags._put(b2, _db, &"bag_leather", Vector2i(0, 0))
	var sword := ItemInstance.create(_db.get_def(&"broadsword"))
	sword.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "rolls": [{"id": "flat", "value": 1}, {"id": "edge", "value": 2}, {"id": "room", "value": 2}]}
	b2.place(sword, Vector2i.ZERO)
	for y in b2.size.y:
		for x in b2.size.x:
			var c := Vector2i(x, y)
			if b2.bag_at(c) == b2.bag_of(sword.uid) and b2.cell_uid(c) == GridInventory.EMPTY_UID:
				b2.place(ItemInstance.create(_db.get_def(&"bandage")), c)
	_shots.append(["5_affix", ItemTooltip.describe_full(sword, b2), true])
	# 6 大地守护：支柱 + 邻盾（奉大地）
	var b3 := Build._earth_board(_db)
	b3.set_meta(FaithState.SELECTED_META, FaithTags.tag_of(&"earth"))
	var guard := Bags._put(b3, _db, &"brass_plating", Vector2i(1, 1))
	guard.state[TempLayers.MARK_KEY] = {"kind": "earth_guard", "faith": "earth"}
	Bags._put(b3, _db, &"riposte_buckler", Vector2i(2, 1))
	_shots.append(["6_guard", ItemTooltip.describe_full(guard, b3), true])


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
		var p := "%s/p04_tip_%s_%s_%s.png" % [_out, _lang, _tier, s[0]]
		root.get_texture().get_image().save_png(p)
		print("SHOT ", p)
		_tip.set_process(true)
		_i += 1
	return false
