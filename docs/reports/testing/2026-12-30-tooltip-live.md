# 固定悬浮窗与阔剑留白 · 2026-12-30

在两只并排的皮包中，把右包底部的钢锭移至左包，再移回。左包阔剑带有测试用的伤害、贴边和留白词条。

| 阶段 | 左包空格 | 留白 | 每秒伤害 |
|---|---|---|---|
| 初始 | 2 | 伤害 +2 | 18.9 |
| 移入 | 0 | 未生效 | 16.8 |
| 移回 | 2 | 伤害 +2 | 18.9 |

Godot 测试场景使用现有棋盘和悬浮窗。脚本主动刷新内容并指定窗口位置，只验证计算和说明变化。未验证游戏内自动刷新、手动固定或拖动。未发现本例的数值问题，无预期负向用例。

[浏览器交互稿](../../plans/2026-12-21-navigation/tooltip-play.html)使用上述数值。Chromium 检查了合成来源高亮、固定钢弩后切换到阔剑、移动钢锭再恢复、取消固定、手动重叠和吸附。目标横坐标 815 时吸附至 810，按 Alt 保留 815。首轮测试脚本漏算场景边框 1 像素，修正坐标后通过。

共享目录未挂载，本地证据保存在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/ 下的 armor/qol0.png 至 qol2.png 和 tooltip-layout/。

## 复现脚本

保存为 qolshots.gd，在已导入的项目中运行 godot --script qolshots.gd -- 输出目录，使用已存在的目录和图形渲染环境。

~~~gdscript
extends SceneTree
var db:=ItemDatabase.new()
var grid:=GridInventory.new(Vector2i(6,3),1,true)
func _initialize():
	call_deferred("run")
func put(id,x,y):
	var item=ItemInstance.create(db.get_def(id))
	if id=="broadsword":
		item.state[ItemAffixes.KEY]={"v":ItemAffixes.RULES_VERSION,"rolls":[{"id":"flat","value":1},{"id":"edge","value":2},{"id":"room","value":2}]}
	if not grid.place(item,Vector2i(x,y)):printerr("failed ",id)
	return item
func run():
	UiText.lang="zh"
	UiTheme.install()
	db.load_dir()
	root.content_scale_size=Vector2i(984,824)
	root.size=root.content_scale_size
	var bg=ColorRect.new()
	bg.color=Color("22292b")
	bg.size=root.size
	root.add_child(bg)
	put("bag_leather",0,0)
	put("bag_leather",3,0)
	var sword=put("broadsword",0,0)
	put("steel_ingot",1,0)
	put("steel_ingot",1,1)
	var bar=put("steel_ingot",3,2)
	put("ale",3,0)
	put("emerald",5,0)
	put("gilded_ring",5,1)
	var b=InventoryView.new()
	b.set_inventory(grid)
	bg.add_child(b)
	b.cell_px=76
	b.position=Vector2(24,282)
	b.idle_tint=false
	b.show_adjacency=false
	b.seams={"seam_alpha":0.0,"hi_alpha":0.0,"empty_alpha":0.0}
	var t=HoverTip.new()
	bg.add_child(t)
	t._show_for(b,sword.uid,sword,b.item_rect(sword.uid).get_center())
	t.set_process(false)
	t.pin(t._panel)
	for i in 3:
		if i>0:
			grid.remove(bar.uid)
			print("move ",grid.place(bar,Vector2i(1 if i==1 else 3,2)))
			b.queue_redraw()
			t._refresh_item()
		for j in 22:await process_frame
		t._panel.position=Vector2(514,24)
		await process_frame
		await RenderingServer.frame_post_draw
		var re=RegEx.new()
		re.compile("\\[[^\\]]+\\]|res://[^ ]+?\\.png")
		print("frame ",i,t.main_rect(),re.sub(ItemTooltip.describe(sword,grid),"",true).replace("\n"," / "))
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/qol"+str(i)+".png")
	quit()
~~~
