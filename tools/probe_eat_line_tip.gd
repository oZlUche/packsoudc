## 作者 12-11 探针：食物悬浮窗「可食用」一行 + 「下锅」小节（平时 / 固定后 / 食堂里），并排截一张。
##     xvfb-run -a godot --rendering-driver opengl3 --script res://tools/probe_eat_line_tip.gd -- <输出.png> <道具id:场景>...
## 场景：0 平时、1 固定后、2 食堂锅里。一张图里只放一扇固定的窗（固定的窗会挪到左上）
extends CliTool
var _f := 0
var _out := ""

func run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	UiTheme.install()
	GameDirector.fades_allowed = false
	var bg := ColorRect.new()
	bg.color = Color("2e2a24")
	bg.size = Vector2(1600, 1000)
	root.add_child(bg)
	var pot := GridInventory.new(Vector2i(6, 6), Canteen.POT_ID)
	var cases: Array = []
	for a in args.slice(1):
		cases.append([String(a).get_slice(":", 0), int(String(a).get_slice(":", 1))])
	var i := 0
	for c in cases:
		var def: ItemDef = load("res://data/items/%s.tres" % c[0])
		var inst := ItemInstance.create(def)
		var board: GridInventory = null
		if int(c[1]) == 2:
			pot.try_add(inst, true)
			board = pot
		var host := HoverTip.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(host)
		host.show_item(ItemTooltip.describe_full(inst, board), Vector2(20 + (i % 2) * 520, 20 + floori(i / 2.0) * 420), Rect2(), def)
		host.set_process(false)
		if int(c[1]) == 1:
			host._panel.show_pinned_details()     # 只展开固定后的内容，不挪窗
			host._panel.pinned = true
		i += 1

func tick(_d: float) -> bool:
	_f += 1
	if _f == 10:
		root.get_viewport().get_texture().get_image().save_png(_out)
		finish(0)
		return true
	return false
