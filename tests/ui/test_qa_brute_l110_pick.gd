## QA-Brute-Delay（L1-10 选牌回调）：选牌框下附的那块（压怒 / 分标 / 借明 / 分担防护）选完牌跟着收，
## 接在长存的 LevelModule.picked 上。那块先没了（跳过、关掉选牌框）时连接要跟着断开，不留抓着已释放节点的回调；
## 还在时选牌就收起，一次性。真实选牌框里同一段在 tests/ui/test_p07_brute_delay_run_flow.gd，截图重放见本单证据。
extends RefCounted

const MapScreen := preload("res://ui/game/map_screen.gd")


static func run_close_on_pick(t: TestCase) -> void:
	t.begin("QA-Brute-Delay L1-10 · 选牌框下附的那块：先释放则连接自动断开、选牌不再回调；还在则选牌后收起，只一次")
	var lv := LevelModule.new()
	var base := lv.picked.get_connections().size()
	# 跳过 / 关掉选牌框：那块先没了
	var gone := Node.new()
	MapScreen.close_on_pick(lv, gone)
	t.eq(lv.picked.get_connections().size(), base + 1, "接上一条")
	gone.free()
	t.eq(lv.picked.get_connections().size(), base, "那块释放：连接跟着断开（不留失效回调）")
	lv.picked.emit(&"any")
	t.eq(lv.picked.get_connections().size(), base, "之后选牌：没有回调可调")
	# 关掉再开三次：不越积越多
	for i in 3:
		var b := Node.new()
		MapScreen.close_on_pick(lv, b)
		b.free()
	t.eq(lv.picked.get_connections().size(), base, "关开三次：一条都不剩")
	# 还在时选牌：收起，一次性
	var live := Node.new()
	MapScreen.close_on_pick(lv, live)
	lv.picked.emit(&"card")
	t.check(live.is_queued_for_deletion(), "选完牌：那块排队收起")
	t.eq(lv.picked.get_connections().size(), base, "一次性：选完就断开")
	live.free()
	# 空参数不接
	var spare := Node.new()
	MapScreen.close_on_pick(null, spare)
	MapScreen.close_on_pick(lv, null)
	spare.free()
	t.eq(lv.picked.get_connections().size(), base, "空参数：不接")
