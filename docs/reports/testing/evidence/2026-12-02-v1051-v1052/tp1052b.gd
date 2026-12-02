extends SceneTree
## v10.52 P1 出发即存档，第二个进程：从硬盘读回来，「继续」
const FlowSupport := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
func _init() -> void:
	var c = NodeScreens._content()
	var g := FlowSupport.flow(c, "tp1052", 10000.0, null, true)
	g.meta = MetaSave.read(c.items, g.meta_path)
	print("TP1052B 重启后：局外余额 %d；局内档 %s" % [g.meta.funds, str(RunSave.exists(g.save_path))])
	var ok := g.continue_game()
	print("TP1052B 「继续」：%s；这一局 %s；钱包 %d；所在点 %s" % [str(ok), g.run.run_id if g.run else "-", g.run.wallet.balance if g.run else -1, str(g.run.travel.current_id) if g.run else "-"])
	FlowSupport.cleanup("tp1052")
	quit(0)
