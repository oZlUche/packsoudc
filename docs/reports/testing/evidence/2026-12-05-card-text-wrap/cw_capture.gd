extends SceneTree
## 437：效果牌说明排版前后对比。参数 <outdir> <前缀> [zh|en] [字号倍率]
## 每排摆三张牌，截下来；不点、不进局。
const ROWS := [
	[&"god_nature_guard", &"god_nature_decay", &"god_nature_cycle"],
	[&"god_brute_armor", &"god_nature_reap", &"god_skill_fist"],
	[&"god_sun_sunbath", &"god_sun_eternal_day", &"god_earth_rock"],
	[&"card_hp_flat", &"card_crit_chance", &"god_brute_blood"],
]
var out := ""
var pre := "after"
var _f := 0
var _row := 0
var _panel: LevelPickPanel
var _lv: LevelModule
var _bg: ColorRect


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: pre = a[1]
	if a.size() > 2: UiText.lang = a[2]
	if a.size() > 3: UiTheme.text_scale = float(a[3])
	DirAccess.make_dir_recursive_absolute(out)
	UiTheme.install()

	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var chars := GameFlow.load_characters()
	var run: RunState = null
	for s in range(1, 60):
		run = RunState.start(chapter, s, items, enemies, sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName], chars[0] if not chars.is_empty() else null)
		if run != null: break
	_lv = LevelModule.of(run)
	_lv.gain(float(_lv.rules().total_for(2)), LevelModule.SRC_BATTLE)
	_bg = ColorRect.new()
	_bg.color = Color("e6e1d6")
	_bg.size = Vector2(800, 470)
	root.add_child(_bg)
	_panel = LevelPickPanel.new(_lv)
	_panel.position = Vector2(20, 20)
	_panel.size = Vector2(760, 380)
	root.add_child(_panel)
	_show(0)


func _show(r: int) -> void:
	var box: HBoxContainer = _panel._cards
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var i := 0
	for cid in ROWS[r]:
		box.add_child(_panel._card(i, cid))
		i += 1
		var body := box.get_child(i - 1).find_child("Body", true, false) as RichTextLabel
		print("CW %s %s: %s" % [pre, cid, body.text.replace("\n", "⏎")])


func _process(_d: float) -> bool:
	_f += 1
	if _f % 12 == 0:
		var img := root.get_texture().get_image().get_region(Rect2i(0, 0, 800, 470))
		img.save_png("%s/%s_%d.png" % [out, pre, _row])
		_row += 1
		if _row >= ROWS.size():
			return true
		_show(_row)
	return false
