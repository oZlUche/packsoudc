## 464 探针：真的 HoverTip 开两扇道具窗（进度停在六成），小环放在第 <角> 个角，截全屏。
##     xvfb-run -a godot --rendering-driver opengl3 --script res://tools/probe_pin_dial.gd -- <输出.png> <角 0-3> <道具 id...>
extends CliTool
var _f := 0
var _out := ""
var _tips: Array = []

func run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	HoverTip.dial_corner = int(a[1])
	var ids: Array = a.slice(2)
	UiTheme.install()
	GameDirector.fades_allowed = false
	var bg := ColorRect.new()
	bg.color = Color("2e2a24")
	bg.size = Vector2(1600, 1000)
	root.add_child(bg)
	var x := 20.0
	for id in ids:
		var def = load("res://data/items/%s.tres" % id)
		var host := HoverTip.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(host)
		host.show_item(ItemTooltip.describe_full(ItemInstance.create(def)), Vector2(x, 20), Rect2(), def)
		host.set_process(false)
		host.windows()[0].set_fav(0)
		if OS.get_environment("DIAL_BUTTONS") != "":
			var none := func() -> void: pass
			host.set_actions([ItemActions.make(&"lock", "锁定", none, false, &"lock"), ItemActions.make(&"lock_kind", "锁定同类", none, false, &"lock"),
				ItemActions.make(&"sell", "出售", none, true, &"sell"), ItemActions.make(&"sell_kind", "出售同类", none, true, &"sell")])
		_tips.append(host)
		x += 440

func tick(_d: float) -> bool:
	_f += 1
	for h in _tips:
		var w: HoverTip.TipWindow = h.windows()[0]
		if OS.get_environment("DIAL_PINNED") != "":
			w.pinned = true
		else:
			w.dwell = HoverTip.PIN_DELAY_SEC + HoverTip.PIN_SEC * 0.62
		w.queue_redraw()
	if _f == 10:
		root.get_viewport().get_texture().get_image().save_png(_out)
		finish(0)
		return true
	return false
