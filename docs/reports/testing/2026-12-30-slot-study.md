# 增益槽和受益槽的显示对照 · 2026-12-30

Godot 4.7.2，两个皮包组成 6×3 棋盘。只做显示研究，游戏代码未改。用 InventoryView 和现有贴图绘制，复用格位判断和 BattleCompiler._lit_neighbors。悬浮窗为单独绘制的效果摘要，文案、数值和箭头方向按本例设置。拖动用 set_preview 模拟，未测试鼠标输入、通用旋转或完整战斗。

- 第 0 图为同包居中、右上角和四边三种标记。居中挡住鸟脸，四边在阔剑相邻两格之间形成对向箭头。
- 第 1、2 图为四边标记。第 3、4 图为每槽一个箭头，指向受加成方。实心表示满足条件，空心表示未满足。
- 齿轮臂左侧两格被同一把阔剑占据，返回一个目标，按道具配置加速 10%。右侧指环和空格均未点亮。
- 焰狼崽右侧的小学舌鸫跨包点亮受益槽，返回一个来源，加速 6%。移开后返回零个。脚本将鸟试放回目标并核对恢复一个来源，随后取下绘制落点预览。

本例无运行错误，无预期负向用例。共享目录未挂载，本地证据位于 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/armor/ 下的 slot-study0.png 至 slot-study4.png 及 slotstudy.log。

## 复现

复制下方脚本为项目外的 slotstudy.gd。在已导入项目中用图形模式运行 godot --rendering-method gl_compatibility --script 脚本绝对路径 -- 已有输出目录。

~~~gdscript
extends SceneTree

class SampleBoard extends InventoryView:
	var mode := 0
	var source: ItemInstance
	var ghost: ItemDef

	func _draw_adjacency() -> void:
		var p := source.def.adjacency
		var marks := {}
		if ghost:
			ItemPainter.draw_art(self, ghost, 0, cell_origin_px(_preview_origin), cell_px, Color(1,1,1,0.68))
			_draw_marker(_preview_origin, "receive", true, 0, 1)
			return
		var giving := p.has_grant()
		_collect_markers(marks, source, p.grant_cells if giving else p.receive_cells, p.grant_filter if giving else p.receive_filter, p.grant_filter_all, "grant" if giving else "receive")
		for c in marks:
			_draw_marker(c, marks[c][0][0], marks[c][0][1], 0, 1)

	func _draw_marker(cell: Vector2i, kind: String, lit: bool, idx: int, n: int) -> void:
		if mode == 0:
			super._draw_marker(cell, kind, lit, idx, n)
			return
		var at := cell_origin_px(cell)
		if mode == 1:
			draw_texture_rect(UiTheme.slot_icon(kind, lit), Rect2(at + Vector2(cell_px-28,1), Vector2(27,27)), false)
			return
		var ink := Color("78cdff") if kind=="grant" else Color("ffbc57")
		var edge := Color("171821")
		var dirs = [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]
		if mode == 3:
			dirs = [Vector2.RIGHT if cell.x==0 else Vector2.LEFT]
		for dir in dirs:
			var mid: Vector2 = at + Vector2.ONE * (cell_px/2.0) + dir*(cell_px/2.0-8)
			var forward: Vector2 = dir * (1 if kind=="grant" else -1)
			if mode == 3:
				forward *= -1.35
				mid -= dir*2
			var side: Vector2 = dir.orthogonal()*(9 if mode==3 else 7)
			var tri := PackedVector2Array([mid+forward*4.5,mid-forward*4+side,mid-forward*4-side,mid+forward*4.5])
			draw_colored_polygon(tri.slice(0,3), ink if lit else Color(edge,0.54))
			draw_polyline(tri, edge, 3.5, true)
			draw_polyline(tri, ink if lit else Color(ink,0.72), 1.65, true)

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

func box(x,y,w,h,ink):
	var rect := ColorRect.new()
	rect.color = Color(ink)
	rect.position = Vector2(x,y)
	rect.size = Vector2(w,h)
	page.add_child(rect)

func sample(x,y,mode,state,px,detail=false):
	var g := GridInventory.new(Vector2i(6,3),1,true)
	put(g,"bag_leather",0,0)
	put(g,"bag_leather",3,0)
	put(g,"broadsword",0,0)
	var arm = put(g,"gear_arm",1,0)
	var pup = put(g,"pet_ember_pup",1,2)
	var bird = put(g,"pet_echo_chick",3 if state<2 else 5,2)
	put(g,"ale",3,0)
	put(g,"emerald",5,0)
	put(g,"gilded_ring",2,0)
	put(g,"gilded_ring",5,1)
	put(g,"emerald",4,2)
	var b := SampleBoard.new()
	b.source = arm if state==0 else pup
	b.mode = mode
	b.set_inventory(g)
	page.add_child(b)
	b.cell_px = px
	b.position = Vector2(x,y)
	b.idle_tint = false
	b.show_adjacency = true
	b.seams = {"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	var p = b.source.def.adjacency
	var hits = BattleCompiler._lit_neighbors(g,b.source,p.grant_cells if state==0 else p.receive_cells,p.grant_filter if state==0 else p.receive_filter,[],&"?",true)
	print(state," hits ",hits)
	if state==3:
		g.remove(bird.uid)
		if g.place(bird, Vector2i(3,2)):
			print("preview hits ", BattleCompiler._lit_neighbors(g,pup,p.receive_cells,p.receive_filter))
			g.remove(bird.uid)
		b.ghost = bird.def
		b.set_preview([Vector2i.ZERO] as Array[Vector2i],Vector2i(3,2),true)
	if detail:
		var left = x+px*6+36
		var top = y+10
		var give = state==0
		var tint = "83ceff" if give else "ffc071"
		var active = hits.size()>0 or state==3
		box(left,top,427,px*3-20,"382f29")
		box(left,top,427,54,"28231f")
		label("齿轮臂" if give else "焰狼崽",left+18,top+9,24,"abe290")
		label("1 × 2" if give else "2 × 1",left+324,top+13,18,"ded0bc",83)
		var ico := TextureRect.new()
		ico.texture = UiTheme.slot_icon("grant" if give else "receive",active)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.size = Vector2(32,32)
		ico.position = Vector2(left+16,top+70)
		page.add_child(ico)
		label("相邻武器加速" if give else "相邻宠物使自身加速",left+57,top+70,20,tint if active else "b5a99d")
		label("+10%" if give else "+6%",left+305,top+68,23,tint if active else "b5a99d",103)
		box(left+18,top+119,391,1,"68584b")
		label(["阔剑","小学舌鸫","右侧缺少宠物","小学舌鸫"][state],left+18,top+138,19)
		label(["%d 件武器" % hits.size(),"%d 只宠物" % hits.size(),"未生效","放下后生效"][state],left+231,top+138,19,"8de1c1" if active else "b5a99d",176)

func run():
	UiText.lang="zh"
	UiTheme.install()
	db.load_dir()
	for i in 5:
		root.content_scale_size = Vector2i(1232,560) if i==0 else Vector2i(970,552)
		root.size = root.content_scale_size
		page = ColorRect.new()
		page.size = root.size
		page.color = Color("1e262b")
		root.add_child(page)
		if i==0:
			for k in 3:
				var x = 20+k*405
				label(["A    居中","B    右上角","C    四边方向标记"][k],x+4,10,23)
				label("齿轮臂   ·   增益",x+4,58,18,"83ceff")
				sample(x,90,k,0,63)
				label("焰狼崽   ·   受益",x+4,310,18,"ffc071")
				sample(x,343,k,1,63)
		else:
			for j in 2:
				var state = ((i-1)%2)*2+j
				label(["选中齿轮臂","选中焰狼崽","移开小学舌鸫","拖回右侧槽位"][state],26,10+273*j,20)
				sample(22,46+273*j,2 if i<3 else 3,state,72,true)
		for j in 12:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/slot-study"+str(i)+".png")
		page.queue_free()
		await process_frame
	quit()
~~~
