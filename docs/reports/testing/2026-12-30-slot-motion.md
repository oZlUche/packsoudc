# 四向伸缩与装载卡口 · Godot 显示研究

2026-12-30，单独场景，未修改游戏逻辑。使用 5×4 大棋盘、InventoryView 的槽位判据和 BattleCompiler.load_assignments。为同时观察三类图标，样例同时展示三个来源，右侧提供说明。正式界面的点击范围保持原样。移动由脚本驱动，未测试鼠标拖拽、旋转、同格多类标记叠放、法杖或其余分辨率。

## 复现及结果

每秒 30 帧，按 100 像素格绘制。中心圆直径 27，箭头中心距从 30 缩至 19，持续 10 帧。蓝色向外，橙色向内。紫色卡口四角从 22 向内移至 13，中央箭头嵌入。左上为 (0,0)。

| 落下帧 | 道具和目标格 | 增益、受益、装载 |
|---|---|---|
| 36 | 阔剑 (0,0) | 亮、暗、暗 |
| 83 | 小学舌鸫 (3,3) | 亮、亮、暗 |
| 130 | 木箭 (3,0) | 亮、亮、亮 |
| 203 | 木箭 (2,2) | 亮、亮、暗 |
| 242 | 小学舌鸫 (4,3) | 亮、暗、暗 |
| 281 | 阔剑 (4,0) | 暗、暗、暗 |

木箭实例 7 由手弩实例 4 装载，移走后映射清空。增益与受益数值按这两个道具的配置标示，没有另跑战斗。第 150 帧可见小鸟身体被圆心遮住一部分，头部和音符仍可见。无运行错误，无预期负向用例。输出时长 10.2 秒，MP4 306 帧，GIF 204 帧。

共享目录未挂载，本地证据保存在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/armor/ 下的 slot-motion.mp4、slot-motion.gif、slots-film/ 和 slotfilm.log。

## 复现场景

从 #3797 的高清宠物替代稿取 assets/items/@2x/pet_ember_pup.png 存为输出目录下的 ash-slot.png，预建 slots-film 子目录。以下另存为项目外的 slotfilm.gd，在已导入项目里运行 godot --rendering-method gl_compatibility --script 脚本绝对路径 -- 输出目录绝对路径。以 30 fps 顺序播放 PNG。

~~~gdscript
extends SceneTree

class MotionBoard extends InventoryView:
	const INK = [Color("75ceff"), Color("ffbf5b"), Color("ce9aff")]
	const EDGE = Color("18151e")
	var sources := []
	var marks := {}
	var active := [false,false,false]
	var tween_values := [0.0,0.0,0.0]
	var held_item: ItemInstance
	var flight := Vector2.ZERO

	func refresh():
		marks.clear()
		active.fill(false)
		var loads := BattleCompiler.load_assignments(inventory)
		for i in 3:
			var it: ItemInstance = sources[i]
			var p := it.def.adjacency
			var found := {}
			if i==0:
				_collect_markers(found,it,p.grant_cells,p.grant_filter,p.grant_filter_all,"grant")
			elif i==1:
				_collect_markers(found,it,p.receive_cells,p.receive_filter,[] as Array[StringName],"receive")
			else:
				_collect_markers(found,it,p.load_cells,p.load_tags(),[] as Array[StringName],"load",loads)
			for cell in found:
				var lit = found[cell][0][1]
				active[i] = active[i] or lit
				marks[cell] = [i,lit]

	func shape(points,fill):
		var path := PackedVector2Array(points)
		draw_colored_polygon(path,fill)
		path.append(path[0])
		draw_polyline(path,EDGE,1.9,true)

	func symbol(c: Vector2,kind: int,t: float):
		var col: Color = INK[kind]
		var dark := Color("242027")
		var gap := lerpf(30,19,t)
		var face := dark.lerp(col,t)
		if kind==2:
			for u in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
				var a: Vector2 = c+u*lerpf(22,13,t)
				var path := PackedVector2Array([a-Vector2(u.x*9,0),a,a-Vector2(0,u.y*9)])
				draw_polyline(path,EDGE,8,true)
				draw_polyline(path,col,4,true)
			draw_rect(Rect2(c-Vector2(9,9),Vector2(18,18)),EDGE)
			draw_rect(Rect2(c-Vector2(8,8),Vector2(16,16)),col,false,2)
			var m := c-Vector2(0,lerpf(6,0,t))
			shape([m+Vector2(-3,6),m+Vector2(-3,0),m+Vector2(-7,0),m+Vector2(0,-8),m+Vector2(7,0),m+Vector2(3,0),m+Vector2(3,6)],col)
			return
		draw_circle(c,13.5,EDGE,true,-1,true)
		draw_circle(c,11.6,col,true,-1,true)
		draw_circle(c,8.5,face,true,-1,true)
		for d in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var mid: Vector2 = c+d*gap
			var v: Vector2 = d*(1 if kind==0 else -1)
			var s: Vector2 = d.orthogonal()*7.2
			var tri := PackedVector2Array([mid+v*5.7,mid-v*4.6+s,mid-v*4.6-s,mid+v*5.7])
			draw_colored_polygon(tri.slice(0,3),face)
			draw_polyline(tri,EDGE,4,true)
			draw_polyline(tri,col,1.9,true)

	func _draw_adjacency():
		for cell in marks:
			var i = marks[cell][0]
			var t = tween_values[i] if marks[cell][1] or not active[i] else 0.0
			symbol(cell_origin_px(cell)+Vector2.ONE*cell_px*0.5,i,t)
		if held_item:
			ItemPainter.draw_art(self,held_item.def,0,flight,cell_px,Color(1,1,1,0.85))
		for i in 3:
			symbol(Vector2(580,67+133*i),i,tween_values[i])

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
	root.content_scale_size=Vector2i(956,448)
	root.size=root.content_scale_size
	page=ColorRect.new()
	page.color=Color("1c2226")
	page.size=root.size
	root.add_child(page)
	var statuses=[]
	for i in 3:
		var y=24+133*i
		if i: box(562,y-1,356,1,"444b4c")
		label(["增益槽","受益槽","装载槽"][i],663,y+16,23,MotionBoard.INK[i].to_html(false))
		label(["齿轮臂  →  阔剑","小学舌鸫  →  炉灰耳","木箭  →  手弩"][i],663,y+56,19)
		statuses.append(label("",663,y+87,17,"abb4bc"))
	var g=GridInventory.new(Vector2i(5,4),1,true)
	put(g,"checker_bag_master",0,0)
	var arm=put(g,"gear_arm",1,0)
	var wolf=put(g,"pet_ember_pup",1,3)
	var bow=put(g,"hand_crossbow",3,1)
	var items=[put(g,"broadsword",4,0),put(g,"pet_echo_chick",4,3),put(g,"arrows",2,2)]
	put(g,"gilded_ring",2,0)
	put(g,"emerald",1,2)
	put(g,"gilded_ring",0,3)
	var b=MotionBoard.new()
	b.sources=[arm,wolf,bow]
	b.set_inventory(g)
	page.add_child(b)
	b.cell_px=100
	b.position=Vector2(24,24)
	b.show_adjacency=true
	b.idle_tint=false
	b.seams={"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	var home=[Vector2i(4,0),Vector2i(4,3),Vector2i(2,2)]
	var target=[Vector2i(0,0),Vector2i(3,3),Vector2i(3,0)]
	b.refresh()
	for j in 10:await process_frame
	var begin=[22,69,116,189,228,267]
	for frame in 306:
		for step in 6:
			var n=frame-begin[step]
			if n<0 or n>26:continue
			var on=step<3
			var i=step if on else 5-step
			var origin=home[i] if on else target[i]
			var dest=target[i] if on else home[i]
			var item=items[i]
			if n==0:
				g.remove(item.uid)
				b.held_item=item
				b.refresh()
			if n<14:
				var u=smoothstep(0,14,n)
				b.flight=b.cell_origin_px(origin).lerp(b.cell_origin_px(dest),u)-Vector2(0,20*sin(u*PI))
			if n==14:
				if not g.place(item,dest):push_error("placement failed")
				b.held_item=null
				b.refresh()
				print(frame," ",b.active," loads ",BattleCompiler.load_assignments(g))
				if b.active[i]!=on:push_error("unexpected state")
			var f=smoothstep(0,10,n-14 if on else n)
			b.tween_values[i]=f if on else 1-f
		for i in 3:
			statuses[i].text=["武器加速  +10%","自身加速  +6%","已装载"][i] if b.active[i] else ["未生效","未生效","未装载"][i]
			statuses[i].add_theme_color_override("font_color",MotionBoard.INK[i] if b.active[i] else Color("adb1b2"))
		b.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out_dir+"/slots-film/%03d.png"%frame)
	quit()
~~~
