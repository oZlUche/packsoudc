## 457 探针：局内商店自动补差价的截图（临时 user:// 档）。
##     xvfb-run godot --path . --script res://docs/reports/testing/evidence/2026-12-05-shop-auto-settle/shop_settle_probe.gd -- <输出目录>
## 三张：buy.png 拿一件、钱自动放上；poor.png 钱不够、成交变红、店主说话；broke.png 商人钱不够
extends CliTool

const Keys := preload("res://tests/ui/test_shop_keys.gd")

var _out := "user://"
var _frames := 0
var _screen = null
var _session: ShopSession = null
var _step := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1920, 1080)
	UiTheme.install()
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	var o := Keys._open(root)
	_screen = o["screen"]
	_session = o["session"]
	_session.home_board = _screen.flow.run.board     # 正式开店是 RunState 接上的
	_session.home_ground = _screen.flow.run.storage
	_screen.notice_layer().clear()


func _shot(p_name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(p_name))
	print("已保存截图: %s" % _out.path_join(p_name))


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames == 10:
		if _screen.npc != null:
			_screen.npc.close()
		var ware := _cheapest()
		_screen.take(ware.uid)
	if _frames == 30:
		_shot("buy.png")
		_session.cancel_table()
		var w: Wallet = _screen.flow.run.wallet
		var ware := _cheapest()
		w.spend(w.balance - (_session.tag_price(ware) - 2), &"probe")     # 差 2
		_screen.take(ware.uid)
		_screen.notice_layer().clear()
	if _frames == 50:
		_shot("poor.png")
		_session.cancel_table()
		if _screen.npc != null:
			_screen.npc.close()
		_screen.flow.run.wallet.earn(1000, &"probe")
		_session.purse = 3
		var mine: ItemInstance = null
		for v in _screen.flow.run.board.items():
			var it := v as ItemInstance
			if _session.refuse_reason(it) == "" and _session.sell_price_of(it.def, it) > 3:
				mine = it
				break
		if mine != null:
			_screen.offer(mine.uid)
		_session.sync()
		_screen.notice_layer().clear()
	if _frames < 70:
		return false
	_shot("broke.png")
	finish(0)
	return true


func _cheapest() -> ItemInstance:
	var best: ItemInstance = null
	for v in _session.board.items():
		var inst := v as ItemInstance
		if best == null or _session.tag_price(inst) < _session.tag_price(best):
			best = inst
	return best
