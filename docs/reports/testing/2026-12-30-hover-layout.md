# 道具和背包悬浮窗布局核对

Godot 4.7.2，显示层，main 4e78f785e。隔离导入项目沿用本机资源，核对 HoverTip 与 ItemTooltip 源文件一致。两侧各放一块独立棋盘，同时调用真实道具悬浮入口以便比较，暂停鼠标离开自动隐藏。正常游戏仅有一个主窗。以下均为中文。没有修改游戏组件。

## 版本

- [#3427](https://github.com/oZlUche/packsoudc/pull/3427) 词条分栏、[#3446](https://github.com/oZlUche/packsoudc/pull/3446) 武器状态和 [#3449](https://github.com/oZlUche/packsoudc/pull/3449) 背包效果均已合入。
- [#1163](https://github.com/oZlUche/packsoudc/pull/1163) 暖色铭牌为较早的独立方案。对照原始证据 b25c68a22 中 docs/reports/testing/evidence/2026-12-04-item-backgrounds/warm-frames-zh.webp，只有集市道具，未据此推断背包样式或避让。核对 #3400 至 #3780 的可取 PR 头，未见待合并的另一套道具主窗布局。升级便签另用 PickSheet。

## 结果

1920×1080 窗口按项目默认缩放，实际逻辑视口 1777×1000。边缘留 20，格宽 60。给样本道具设置 flat、edge、room 三条测试词条，仅供排版施压，不代表自然掉落组合。普通悬浮后再调用 pin。截图文件后缀 0 为悬浮，1 为钉住。

| 样本 | 主窗宽高（逻辑单位，约） | 观察 |
|---|---|---|
| 左上大地赐福重弩，右上大棋盘布袋 | 445×1023、445×315 | 重弩底框被裁，布袋条件在“一样多”中换行 |
| 左下厚底贪婪之囊，右下日神赐福重弩 | 445×373、445×1024 | 都向内弹，重弩顶部已抵边，底部仍超出 |
| 左上阔剑，右上孤王行囊 | 445×758、445×295 | 钉住后行囊高约 464，构筑加成重复包内条件与数值 |
| 左下细格棋盘布袋，右下日神赐福重弩，大字号 | 490×333、490×1102 | 重弩合成来源、价格重量显示不全，直接钉住仍越界 |

所有来源矩形与对应窗口不相交。TipAnchor.by_half 只约束位置。HoverTip._refit 的正文限高依赖钉住和重新排版。建议普通悬浮也限高，长内容只滚正文，保留名称、价格和重量，钉住后只追加新增信息。未覆盖多级子窗、实际鼠标停留时间、商业操作按钮、英文和手柄。没有预期负向日志或运行时报错。

另做过逻辑视口与物理窗口等大的压力测试，1280×720 大字号单窗阔剑高度约 819，手动请求重新排版并钉住后仍约 771。该组覆盖了项目默认缩放，不用来代表此分辨率下的常规体验。

本机未挂载共享测试目录，原始图和日志在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/armor，文件名以 actual- 和 actual.log 为准。复现时将下列脚本保存为 actual.gd，在已导入项目执行 godot --rendering-method gl_compatibility --audio-driver Dummy --script actual.gd -- <已存在的输出目录>。

~~~gdscript
extends SceneTree
var db:=ItemDatabase.new()
var out:String
func _initialize():
	call_deferred("run")
func run():
	out=OS.get_cmdline_user_args()[0]+"/"
	UiText.lang="zh"
	UiTheme.install()
	db.load_dir()
	await showpair(["thunder_heavy_crossbow_earth","checker_bag_master"],0)
	await showpair(["thunder_heavy_crossbow_sun","greed_pouch_thick"],1)
	await showpair(["broadsword","lone_king_pack"],0)
	UiTheme.pinned_text_size=&"large"
	UiTheme.set_text_size(&"large")
	await showpair(["thunder_heavy_crossbow_sun","checker_bag_fine"],1)
	quit()
func showpair(pair,edge):
	var screen=Vector2(1777.778,1000)
	root.size=Vector2i(1920,1080)
	for j in 4:await process_frame
	screen=root.get_visible_rect().size
	print("viewport ",screen)
	var bg=ColorRect.new()
	bg.color=Color("302c2a")
	bg.size=screen
	root.add_child(bg)
	var tips=[]
	var anchors=[]
	for i in 2:
		var obj=ItemInstance.create(db.get_def(pair[i]))
		if i==0:
			obj.state[ItemAffixes.KEY]={"v":ItemAffixes.RULES_VERSION,"rolls":[{"id":"flat","value":1},{"id":"edge","value":2},{"id":"room","value":2}]}
		var grid=GridInventory.new(Vector2i(7,7),1,i==1)
		var right=bool(i) if edge==0 else not bool(i)
		var p=Vector2i(7-obj.def.shape.size_rotated(0).x if right else 0,0)
		if edge:p.y=7-obj.def.shape.size_rotated(0).y
		print("put ",pair[i]," ",grid.place(obj,p))
		var b=InventoryView.new()
		b.set_inventory(grid)
		bg.add_child(b)
		b.cell_px=60
		b.position=Vector2(screen.x-440 if right else 20,screen.y-440 if edge else 20)
		b.idle_tint=false
		var t=HoverTip.new()
		bg.add_child(t)
		var r=b.item_rect(obj.uid)
		t._show_for(b,obj.uid,obj,r.get_center())
		t.set_process(false)
		tips.append(t)
		anchors.append(b.get_global_transform()*r)
	for k in 2:
		for j in 10:await process_frame
		await RenderingServer.frame_post_draw
		var name="actual-"+pair[0]+"-"+pair[1]+"-"+str(k)
		for i in 2:
			var rect=tips[i].main_rect()
			print(name," ",anchors[i]," ",rect," overlap ",rect.intersects(anchors[i])," in ",Rect2(Vector2.ZERO,screen).encloses(rect))
		root.get_texture().get_image().save_png(out+name+".png")
		if k==0:
			for t in tips:
				t.pin(t._panel)
				t.set_process(false)
	bg.free()
~~~
