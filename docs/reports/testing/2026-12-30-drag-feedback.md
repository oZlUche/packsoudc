# 拖拽时的稀有度底色与落点

显示层，Godot 4.7.2，兼容渲染。隔离项目中使用真实 InventoryView、DragLayer 和 GridInventory，沿用上轮板面及新版贴图。14×7 棋盘，每格 60 像素，81 个可用格中预留 19 格。原有道具的拖拽覆盖层透明度系数由 0.26 降到 0.156，包灰、拖动件、菱形和常态均不变。

| 截图 | 预览与松手实测，坐标从零开始 |
|---|---|
| drag-legal.png | (1,2) 可放，落入左包 |
| drag-invalid.png | (0,4) 锤柄位于空洞，拒绝放置，回到 (0,0) |
| drag-replace.png | (5,2) 橙框覆盖 2×2 麦酒，锤落下后手持 ale |
| drag-cross.png | (3,2) 放置成功，返回两个包的编号 |
| drag-rotate.png | (5,1) 顺时针旋转一档后放置成功，占格与预览一致 |

观察到绿色在浅色格上偏淡，红色未单独指出冲突格。没有发现本组预览与实际落点不一致。清理替换场景时取消手持麦酒，旧位已被锤占用，触发预期自动装填警告。首轮布置用例误把另一把锤放在异形空位，改为底排钢锭后重跑通过。未覆盖完整关卡输入、框选、多件顶替和其他容器。

本机没有挂载共享测试目录，截图保留在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/armor。下方复现脚本整理了五组输入与预期值，直接读取当前项目贴图。保存为 dragreview.gd，在已导入项目中运行，指定已存在的输出目录。

~~~sh
godot --rendering-method gl_compatibility --audio-driver Dummy --script dragreview.gd -- <输出目录绝对路径>
~~~

~~~gdscript
extends SceneTree
var db:=ItemDatabase.new()
var grid:GridInventory
var tray:Control
var board:InventoryView
var ids=["checker_bag_fine","checker_bag_master","husk_crystal","husk_swift","rotary_rack"]
var base:String
var crosses=[]
func put(id:String,x:int,y:int):
	var obj=ItemInstance.create(db.get_def(id))
	if not grid.place(obj,Vector2i(x,y)):
		printerr("FAILED ",id," ",x," ",y)
		quit(1)
	if grid.bags_touching(obj.uid).size()>1:crosses.append(id)
func _initialize():
	call_deferred("run")
func run():
	base=OS.get_cmdline_user_args()[-1]+"/"
	db.load_dir()
	var size=Vector2i(864,444)
	root.content_scale_size=size
	root.size=size
	for state in ["legal","invalid","replace","cross","rotate"]:
		crosses=[]
		grid=GridInventory.new(Vector2i(14,7),1,true)
		put(ids[0],0,0)
		put(ids[1],4,0)
		put(ids[2],0,4)
		put(ids[3],3,4)
		put(ids[4],9,0)
		put("bag_long",8,5)
		put("bag_long",8,6)
		put("bag_small",12,5)
		put("storm_maul",0,0)
		put("gilded_ring",0,1)
		put("emerald",2,1)
		put("ale",7,1)
		put("steel_ingot",8,5)
		put("struck_timber",12,4)
		put("steel_ingot",4,6)

		var fill=["silver_brooch","barbarian_necklace","jimie_core_ice","warped_obsidian","gilded_ring","bone_charm_bits","brass_compass","poison_arrows","mainspring","jimie_core_fire","wild_berry","serrated_arrows","iron_arrows","emerald","jimie_core_poison","roast_meat_0","black_bean","ration","jimie_core_lightning"]
		for y in 7:
			for x in 14:
				var item=fill[(x+y*5)%fill.size()]
				if y==4 and x<3:continue
				if y>=1 and y<=3 and x>=1 and x<=6:continue
				if grid.can_place_def(db.get_def(item),Vector2i(x,y),0):put(item,x,y)
		print(state," free ",grid.free_cell_count()," total ",grid.usable_cell_count()," cross ",crosses)
		tray=ColorRect.new()
		tray.color=Color("25211f")
		tray.size=size
		board=InventoryView.new()
		board.show_adjacency=false
		board.idle_tint=false
		board.seams={"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
		board.set_inventory(grid)
		tray.add_child(board)
		root.add_child(tray)
		board.cell_px=60
		board.position=Vector2(12,12)
		var drag=DragLayer.new()
		tray.add_child(drag)
		drag.register_view(board)
		var here=Vector2i(1,0)
		var local=board.cell_origin_px(here)+Vector2(30,30)
		var source=grid.cell_uid(here)
		board._on_mouse_exited()
		board.grab_requested.emit(board,source,local)
		if state=="rotate":drag.rotate_dragged(1)
		var origin={"legal":Vector2i(1,2),"invalid":Vector2i(0,4),"replace":Vector2i(5,2),"cross":Vector2i(3,2),"rotate":Vector2i(5,1)}[state]
		var pos=board.position+local
		pos+=Vector2(origin-drag.target_origin(board,pos))*60
		drag.point_at(pos)
		print(state," target ",drag.target_origin(board,pos)," ok ",drag.drop_ok_at(pos)," held ",drag.held_id()," marks ",board.footprints)
		assert(drag.drop_ok_at(pos)==(state!="invalid") and board.footprints)
		await shot("drag-"+state)
		var ok=drag.drop_at(pos)
		var obj=grid.get_item(source)
		print("drop ",ok," hand ",drag.held_id()," placed ",obj.origin if obj else null," bags ",grid.bags_touching(source) if obj else []," rotation ",obj.rotation if obj else null," marks ",board.footprints)
		assert(ok==(state!="invalid"))
		assert(obj.origin==(origin if ok else Vector2i.ZERO))
		assert(grid.bags_touching(source).size()==(2 if state=="cross" else 1))
		assert(obj.rotation==(1 if state=="rotate" else 0))
		assert(board.footprints==(state=="replace"))
		if state=="replace":
			assert(drag.held_id()==&"ale")
			drag.cancel()
		tray.free()
	quit()

func shot(name:String):
	for j in 3:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(base+name+".png")==OK)
~~~

## 连续外框复查

再次运行上述五种场景，截图前缀改为 outline。合法的 T 形落点沿边缘显示 2 像素绿线，跨包和旋转均连续。替换麦酒时仅 2×2 外沿显示橙框，内部无橙线。非法落点仍为原红色覆盖。松手结果与上表一致，取消被替换的麦酒仍有预期的自动装填警告。未覆盖多件同时替换。
