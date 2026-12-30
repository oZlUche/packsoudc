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
	for mode in ["fixed"]:
		for state in ["empty","full","cross"]:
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
			if state=="cross":
				put("storm_maul",3,0)
				put("gilded_ring",3,1)
				put("emerald",5,1)
				put("steel_ingot",8,1)
				put("ale",0,3)
				put("struck_timber",7,3)
				put("struck_timber",12,4)
				put("steel_ingot",2,4)
				put("thunder_maul",4,2)
				put("golden_laurel",0,0)
			if state=="full":
				for x in [0,4]:
					put("storm_maul",x,0)
					put("gilded_ring",x,1)
					put("emerald",x+2,1)
					put("thunder_maul",x,2)
				put("steel_ingot",0,4)
				put("steel_ingot",4,6)
				put("steel_ingot",10,1)
				put("steel_ingot",8,5)
				put("inlaid_slab",8,6)
				put("ale",12,5)
			if state!="empty":
				var fill=["silver_brooch","barbarian_necklace","jimie_core_ice","warped_obsidian","gilded_ring","bone_charm_bits","brass_compass","poison_arrows","mainspring","jimie_core_fire","wild_berry","serrated_arrows","iron_arrows","emerald","jimie_core_poison","roast_meat_0","black_bean","ration","jimie_core_lightning"]
				for y in 7:
					for x in 14:
						var item=fill[(x+y*5)%fill.size()]
						if grid.can_place_def(db.get_def(item),Vector2i(x,y),0):put(item,x,y)
			print(mode,state," free ",grid.free_cell_count()," total ",grid.usable_cell_count()," cross ",crosses)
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
			var prefix=mode+"-"+state
			board._on_mouse_exited()
			await shot(prefix+"-idle")
			if state!="empty":
				hover(Vector2i(1,1))
				await shot(prefix+"-hover")
				hover(Vector2i(5,1))
				await shot(prefix+"-right")
				board._on_mouse_exited()
				await shot(prefix+"-exit")
				var here=Vector2i(2,1) if state=="full" else Vector2i(5,1)
				var local=board.cell_origin_px(here)+Vector2(30,30)
				var source=grid.cell_uid(here)
				board.grab_requested.emit(board,source,local)
				assert(drag.is_dragging() and board.footprints)
				drag.point_at(board.position+Vector2(7.5,4.6)*60)
				await shot(prefix+"-drag")
				drag.cancel()
				assert(not board.footprints and grid.cell_uid(here)==source)
				await shot(prefix+"-cancel")
				board.grab_requested.emit(board,source,local)
				drag.point_at(board.position+local)
				drag.drop_at(board.position+local)
				assert(not board.footprints and grid.cell_uid(here)==source)
				await shot(prefix+"-drop")
				board.view_mode=InventoryView.VIEW_LINKS
				await shot(prefix+"-links")
				print("PASS ",state)
			tray.free()
	quit()

func hover(cell:Vector2i):
	var event=InputEventMouseMotion.new()
	event.position=board.cell_origin_px(cell)+Vector2(30,30)
	board._gui_input(event)
	assert(board.hovered_bag_uid()==grid.bag_at(cell))

func shot(name:String):
	for j in 3:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(base+name+".png")==OK)
