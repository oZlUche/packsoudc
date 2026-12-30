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
	for mode in ["original","soft"]:
		
		for id in ids:
			var file=id+".png"
			var folder=ProjectSettings.globalize_path("res://assets/items/")
			var im=Image.load_from_file(folder+file)
			if mode=="soft" and id in ids:
				var k=ids.find(id)
				for y in im.get_height():
					for x in im.get_width():
						var c=im.get_pixel(x,y)
						if c.a<0.7:continue
						var f=c
						if k<2:
							if x<12 or y<12 or x>=im.get_width()-12 or y>=im.get_height()-12:continue
							if y<24 and absf(x-im.get_width()/2.0)<20:continue
							var tint=Color("72688c") if k==0 else Color("996653")
							f=c.lerp(tint,.88)
						elif k==2 or k==3:
							var dist=minf(minf(x,im.get_width()-1-x),minf(y,im.get_height()-1-y))
							var tint=Color("513689") if k==2 else Color("3c566a")
							var t=smoothstep(.04,.18,c.b)*(.36+.38*smoothstep(3,14,dist))
							if k==2 and c.g>c.b*1.35:t=.58
							if k==3 and c.r>c.b*1.2:t=0
							f=c.lerp(tint,t)
						f.a=c.a
						im.set_pixel(x,y,f)
			ItemPainter._art["res://assets/items/"+file]=ImageTexture.create_from_image(im)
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
			for j in 3:await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(base+mode+"-"+state+".png")==OK)
			tray.free()
	quit()
