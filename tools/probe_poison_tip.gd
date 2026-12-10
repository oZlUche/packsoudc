## 探针：毒药瓶悬浮窗钉住后开「中毒」子窗，截图（作者 12-06：中毒说明 + 每层基础伤害）。
##     godot --path . --script res://tools/probe_poison_tip.gd -- <输出.png>
extends CliTool

var _frames := 0
var _tip: HoverTip
var _out := "user://poison_tip.png"


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	UiTheme.install()
	var bg := ColorRect.new()
	bg.color = Color("3a3026")
	bg.size = Vector2(900, 420)
	root.size = Vector2i(900, 420)
	root.add_child(bg)
	_tip = HoverTip.new()
	bg.add_child(_tip)
	var db := ItemDatabase.new()
	db.load_dir()
	_tip.show_item(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"poison_vial"))), Vector2(20, 20))


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 3:
		_tip.pin(_tip._panel)
		var id := ""
		for k in _tip._panel.terms:
			if String(_tip._panel.terms[k]["name"]) == "中毒":
				id = String(k)
		_tip.set_process(false)     # 鼠标不在窗上：别让每帧核对把钉住的窗收掉
		var child := _tip.open_child(_tip._panel, "term:" + id)
		print("child: ", child != null, " ", child.position if child else Vector2.ZERO, " ", child.visible if child else false)
	if _frames < 10:
		return false
	root.get_texture().get_image().save_png(_out)
	print("saved ", _out)
	finish(0)
	return true
