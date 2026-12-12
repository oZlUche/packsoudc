## 408（作者 12-12）三处提示的截图：磐石选牌预览（挪一件前后）、收式在战记里的那一行、能吃的血肉悬浮窗。
## 非 headless；在旧版本上也能跑（新加的函数按名字取，没有就跳过），用来出改前 / 改后对照：
##     xvfb-run godot --path . --script res://tools/shot_408_hints.gd -- <输出目录>
extends SceneTree

const G := preload("res://tests/run/test_god_cards_388.gd")
const Skill := preload("res://tests/battle/test_faith_skill.gd")

var _frames := 0
var _out := "user://"
var _stage: Control = null
var _run: RunState = null
var _panel: Control = null


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	root.size = Vector2i(1280, 720)
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false


func _process(_delta: float) -> bool:
	_frames += 1
	match _frames:
		1:
			_rock()
		6:
			_save("rock_before_move")
			_move_one_ground()
		10:
			_save("rock_after_move")
			_log()
		15:
			_save("finish_log")
			_flesh()
		20:
			_save("flesh_tip")
			quit(0)
			return true
	return false


func _save(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _fresh() -> Control:
	if _stage != null:
		_stage.queue_free()
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.size = Vector2(root.size)
	root.add_child(_stage)
	var bg := ColorRect.new()
	bg.color = Color("1b1712")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.size = Vector2(root.size)
	_stage.add_child(bg)
	return _stage


func _rock() -> void:
	_run = G._start(71, &"earth")
	for id in [&"leather_armor", &"round_shield", &"iron_spear"]:
		_run.board.try_add(ItemInstance.create(_run.items.get_def(id)))
	var lv := LevelModule.of(_run)
	lv.gain(60.0, &"shot")
	lv.offer_qual = true
	lv.offer_ids = ["god_earth_rock", "god_earth_sky", "god_earth_pillar"] as Array[String]
	var stage := _fresh()
	var frame := PanelContainer.new()
	UiTheme.apply_tone(frame, UiTheme.PANEL_HUD_WELL)
	frame.position = Vector2(270, 150)
	stage.add_child(frame)
	_panel = LevelPickPanel.new(lv)
	frame.add_child(_panel)


## 背包里挪走一件【大地】（放到地上）：磐石那一行跟着变
func _move_one_ground() -> void:
	var ground := EarthHeaven.uids_of(EarthHeaven.roles(_run.board, true), EarthHeaven.GROUND)
	if ground.is_empty():
		return
	var inst := _run.board.get_item(ground[0])
	_run.board.remove(inst.uid)
	_run.storage.try_add(inst)


func _log() -> void:
	var stage := _fresh()
	var res := BattleSim.run(Skill._me({"finish_sec": 2.0, "zanshin": 1}), Skill._dummy(), Skill._rng(2), 10.0)
	var mine := {}
	var label := ["长剑", "短刀"]
	var i := 0
	for e in res.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.ITEM_FIRED and ev.side == 0 and not mine.has(ev.get_int(&"uid")):
			mine[ev.get_int(&"uid")] = label[mini(i, 1)]
			i += 1
	var rows: PackedStringArray = []
	for ln in BattleNarrator.lines(res, ["你", "木桩"], [mine, {}]):
		var t := StatMath.to_float(int(ln["time"]))
		if t >= 1.5 and t <= 4.3:
			rows.append(String(ln["text"]))
	var box := RichTextLabel.new()
	box.bbcode_enabled = true
	box.fit_content = true
	box.position = Vector2(60, 60)
	box.size = Vector2(1160, 600)
	box.add_theme_font_size_override("normal_font_size", 22)
	box.add_theme_font_size_override("bold_font_size", 22)
	box.text = UiPalette.toned("\n".join(rows), &"dark")
	stage.add_child(box)


func _flesh() -> void:
	var stage := _fresh()
	var run := G._start(5, &"brute")
	var lv := LevelModule.of(run)
	lv.taken["god_brute_eat"] = 1
	var flesh := ItemInstance.create(run.items.get_def(&"eel_cut"))
	run.board.try_add(flesh)
	var brute: GDScript = load("res://core/run/faith/perks/brute_rage_perk.gd")
	var tip_script: GDScript = load("res://ui/inventory/item_tooltip.gd")
	if brute.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "tip_row"):
		tip_script.set("flesh_probe", func(inst: ItemInstance) -> Dictionary: return brute.call("tip_row", run, inst, 0.5))
	var tip := HoverTip.new()
	stage.add_child(tip)
	tip.show_item(ItemTooltip.describe_full(flesh, run.board), Vector2(420, 160), Rect2(), flesh.def)
