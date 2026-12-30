# 槽位按选中或拖动显示 · 2026-12-30

Godot 4.7.2 隔离场景。沿用大棋盘中阔剑、齿轮臂、炉灰耳替代稿、小学舌鸫、手弩和木箭的组合。每格 100 像素，中心圆直径 27 调到 34，装载中心方框边长 18 调到 30。选择交给 InventoryView.set_focused，拖动时清空选中，仅使用手上道具的原生落点预览。本稿松手清空，重新选中后再显示。

| 帧 | 动作 | 实际显示 |
|---|---|---|
| 0 | 未选中 | 无 |
| 24 | 选中齿轮臂 | 4 个增益槽，左侧 2 格亮 |
| 78 | 切到炉灰耳 | 仅 1 个受益槽 |
| 130、165、205 | 拖手弩离开木箭再移回 | 仅 1 个装载槽，亮、暗、亮 |
| 222 | 松手 | 无 |
| 243 | 重新选中手弩 | 仅 1 个装载槽 |
| 280 | 取消选择 | 无 |

300 帧逐帧核对绘制数量和种类，通过。未见运行错误，无预期负向用例。脚本驱动选择和拖动，未测真实鼠标事件、其他棋盘及与联动查看模式的切换。仅演示，未修改正式游戏。共享目录未挂载，本地证据在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/armor/ 下的 slot-focus.mp4、slot-focus.gif 与 slotfocus.log。

## 复现

取 #3797 中 assets/items/@2x/pet_ember_pup.png 存为输出目录下的 ash-slot.png，预建 slot-focus 子目录。以下另存为项目外的 slotfocus.gd，在已导入项目里运行 godot --rendering-method gl_compatibility --script 脚本绝对路径 -- 输出目录绝对路径。以 30 fps 顺序播放 PNG。

~~~gdscript
extends SceneTree

class MotionBoard extends InventoryView:
	const INK = [Color("75ceff"), Color("ffbf5b"), Color("ce9aff")]
	const EDGE = Color("18151e")
	var held_item: ItemInstance
	var flight := Vector2.ZERO
	var amount := 0.0
	var seen := {}

	func _draw_adjacency():
		seen.clear()
		if held_item:
			ItemPainter.draw_art(self,held_item.def,0,flight,cell_px,Color(1,1,1,0.84))
		elif focused:
			var r := item_rect(focused.uid)
			draw_rect(r.grow(-3),Color("fff1ba"),false,2.0,true)
			super._draw_adjacency()

	func _draw_marker(cell: Vector2i,kind: String,lit: bool,_idx: int,_count: int):
		seen[cell]=[kind,lit]
		var k = ["grant","receive","load"].find(kind)
		symbol(cell_origin_px(cell)+Vector2.ONE*cell_px*0.5,k,amount if lit or held_item else 0.0)

	func shape(points,fill):
		var path := PackedVector2Array(points)
		draw_colored_polygon(path,fill)
		path.append(path[0])
		draw_polyline(path,EDGE,1.9,true)

	func symbol(c: Vector2,kind: int,t: float):
		var col: Color = INK[kind]
		var dark := Color("242027")
		var gap := lerpf(34,23,t)
		var face := dark.lerp(col,t)
		if kind==2:
			for u in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
				var a: Vector2 = c+u*lerpf(28,19,t)
				var path := PackedVector2Array([a-Vector2(u.x*9,0),a,a-Vector2(0,u.y*9)])
				draw_polyline(path,EDGE,8,true)
				draw_polyline(path,col,4,true)
			draw_rect(Rect2(c-Vector2(15,15),Vector2(30,30)),EDGE)
			draw_rect(Rect2(c-Vector2(13,13),Vector2(26,26)),col,false,2)
			var m := c-Vector2(0,lerpf(10,0,t))
			shape([m+Vector2(-3,6),m+Vector2(-3,0),m+Vector2(-7,0),m+Vector2(0,-8),m+Vector2(7,0),m+Vector2(3,0),m+Vector2(3,6)],col)
			return
		draw_circle(c,17,EDGE,true,-1,true)
		draw_circle(c,15,col,true,-1,true)
		draw_circle(c,11.5,face,true,-1,true)
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var mid: Vector2 = c+d*gap
			var v: Vector2 = d*(1 if kind==0 else -1)
			var s: Vector2 = d.orthogonal()*7.2
			var tri := PackedVector2Array([mid+v*5.7,mid-v*4.6+s,mid-v*4.6-s,mid+v*5.7])
			draw_colored_polygon(tri.slice(0,3),face)
			draw_polyline(tri,EDGE,4,true)
			draw_polyline(tri,col,1.9,true)

var db := ItemDatabase.new()
var page: ColorRect

func _initialize():
	call_deferred("run")

func put(g, id, x, y):
	var item = ItemInstance.create(db.get_def(id))
	if not g.place(item,Vector2i(x,y)):
		push_error("Cannot place "+id)
	return item

func label(s, x, y, px=20, ink="f3e7d4", width=0):
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font",UiPalette.cjk_font())
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",Color(ink))
	l.position = Vector2(x,y)
	if width:
		l.size.x = width
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	page.add_child(l)
	return l

func box(x,y,w,h,ink):
	var rect := ColorRect.new()
	rect.color = Color(ink)
	rect.position = Vector2(x,y)
	rect.size = Vector2(w,h)
	page.add_child(rect)


func run():
	UiText.lang="zh"
	UiTheme.install()
	db.load_dir()
	var out_dir = OS.get_cmdline_user_args()[0]
	var skin := ImageTexture.create_from_image(Image.load_from_file(out_dir+"/ash-slot.png"))
	skin.take_over_path("res://assets/items/@2x/pet_ember_pup.png")
	root.content_scale_size=Vector2i(548,512)
	root.size=root.content_scale_size
	page=ColorRect.new()
	page.color=Color("1c2226")
	page.size=root.size
	root.add_child(page)
	var title=label("",26,20,22)
	var state=label("",240,23,18,"a8dcca",276)
	var g=GridInventory.new(Vector2i(5,4),1,true)
	put(g,"checker_bag_master",0,0)
	var arm=put(g,"gear_arm",1,0)
	var wolf=put(g,"pet_ember_pup",1,3)
	var bow=put(g,"hand_crossbow",3,1)
	put(g,"broadsword",0,0)
	put(g,"pet_echo_chick",3,3)
	put(g,"arrows",3,0)
	put(g,"gilded_ring",2,0)
	put(g,"emerald",1,2)
	put(g,"gilded_ring",0,3)
	var b=MotionBoard.new()
	b.set_inventory(g)
	page.add_child(b)
	b.cell_px=100
	b.position=Vector2(24,82)
	b.show_adjacency=true
	b.idle_tint=false
	b.seams={"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	for j in 10:await process_frame
	for frame in 300:
		var selected: ItemInstance = null
		var text = "未选中"
		var note = ""
		var count = 0
		var kind = ""
		var t = 0.0
		if frame>=24 and frame<78:
			selected=arm
			text="选中齿轮臂"
			note="增益槽   ·   阔剑加速 10%"
			count=4
			kind="grant"
			t=smoothstep(24,34,frame)
		elif frame>=78 and frame<130:
			selected=wolf
			text="选中炉灰耳"
			note="受益槽   ·   自身加速 6%"
			count=1
			kind="receive"
			t=smoothstep(78,88,frame)
		elif frame>=130 and frame<222:
			text="拖动手弩"
			count=1
			kind="load"
			if frame==130:
				g.remove(bow.uid)
				b.held_item=bow
				b.set_held(bow.def,0)
			var dx=smoothstep(147,165,frame)-smoothstep(185,203,frame)
			b.flight=Vector2(300+100*dx,100-9*sin(dx*PI))
			var x=roundi(b.flight.x/100.0)
			b.set_preview([Vector2i.ZERO,Vector2i.DOWN] as Array[Vector2i],Vector2i(x,1),true)
			var lit=b.preview_markers()[0][2]
			note="装载槽   ·   放下后装载木箭" if lit else "装载槽   ·   缺少箭矢"
			t=smoothstep(130,140,frame)-smoothstep(156,166,frame)+smoothstep(195,205,frame)
		elif frame==222:
			b.clear_preview()
			b.set_held(null,0)
			b.held_item=null
			if not g.place(bow,Vector2i(3,1)):push_error("drop failed")
		elif frame>=243 and frame<280:
			selected=bow
			text="选中手弩"
			note="装载槽   ·   已装载木箭"
			count=1
			kind="load"
			t=smoothstep(243,253,frame)
		InventoryView.set_focused(selected,self)
		b.amount=t
		title.text=text
		state.text=note
		b.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		if b.seen.size()!=count:push_error("marker count at %d: "%frame+str(b.seen))
		for entry in b.seen.values():
			if entry[0]!=kind:push_error("wrong marker")
		if frame in [0,24,78,130,165,205,222,243,280]:print(frame," ",b.seen)
		root.get_texture().get_image().save_png(out_dir+"/slot-focus/%03d.png"%frame)
	quit()
~~~
