extends SceneTree
## v10.52 P1 出发即存档，第一个进程：731 金币带 30 出发，不走任何一步就退出
const FlowSupport := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
func _init() -> void:
	var c = NodeScreens._content()
	var f := FlowSupport.flow(c, "tp1052")
	f.meta.funds = 731
	f.save_meta()
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1202, [] as Array[int], null, [], null, &"", 0, -1, 30)
	print("TP1052A 出发：开局 %s；局内档 %s；局外余额 %d；局外记的出发局 %s；这一局 %s；钱包 %d" % [str(run != null), str(RunSave.exists(f.save_path)), f.meta.funds, f.meta.departed_run, run.run_id if run else "-", run.wallet.balance if run else -1])
	print("TP1052A 不移动，直接结束进程")
	quit(0)
