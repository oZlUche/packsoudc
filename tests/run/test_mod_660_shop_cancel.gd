extends RefCounted

## mod 660：商店取消桌面后给出物的退回位置回放测试（不涉及界面与存档）

const H := preload("res://tests/run/test_shop_barter_290.gd")
const Trace := preload("res://core/run/mod_660/return_trace.gd")

const CASES: Array[String] = ["spare", "full", "fragmented", "same_name", "leave"]
const SEEDS: Array[int] = [5, 11, 660]


## 入口：每个种子一组检查
static func run_cancel(t: TestCase) -> void:
	for sd: int in SEEDS:
		t.begin("mod660 取消退回 seed=%d" % sd)
		var res: Dictionary = collect(sd)
		var errs: Array = res["errors"]
		var msgs: PackedStringArray = PackedStringArray()
		for e: Variant in errs:
			msgs.append(str(e))
		t.check(bool(res["ok"]), "seed %d: %s" % [sd, "; ".join(msgs)])


## 收集全部用例结果
static func collect(seed_value: int) -> Dictionary:
	var ctx: Dictionary = {"errors": [], "rows": [], "first_diff": {}}
	var db: ItemDatabase = H._items()
	for c: String in CASES:
		_run_case(ctx, db, seed_value, c)
	_run_missing(ctx, db, seed_value)
	if ctx["rows"].size() != 44:
		_fail(ctx, "coverage", "应有 44 帧", {})
	var errors: Array = ctx["errors"]
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"rows": ctx["rows"],
		"first_diff": ctx["first_diff"],
		"seed": seed_value,
	}


# ---------------- 记录工具 ----------------

## 记录失败，只保留第一个失败帧
static func _fail(ctx: Dictionary, c: String, msg: String, frame: Dictionary) -> void:
	var errors: Array = ctx["errors"]
	errors.append(c + ": " + msg)
	var fd: Dictionary = ctx["first_diff"]
	if fd.is_empty():
		ctx["first_diff"] = {"case": c, "msg": msg, "frame": frame.duplicate(true)}


static func _chk(ctx: Dictionary, cond: bool, c: String, msg: String, frame: Dictionary) -> bool:
	if not cond:
		_fail(ctx, c, msg, frame)
	return cond


## 拍快照并检查快照自身错误
static func _snap(ctx: Dictionary, tr: Trace, c: String, stage: String) -> Dictionary:
	var frame: Dictionary = tr.snapshot(c + "/" + stage)
	frame["case"] = c
	var rows: Array = ctx["rows"]
	if stage == "init":
		ctx["start"] = frame
	elif ctx.has("start") and stage != "deal":
		var init: Dictionary = ctx["start"]
		_chk(ctx, frame["balance"] == init["balance"] and frame["purse"] == init["purse"] and frame["events"].is_empty(), c, stage + " 未成交却动账", frame)
		if init["items"].has("old"):
			_chk(ctx, frame["items"]["old"] == init["items"]["old"], c, "旧件变化", frame)
	rows.append(frame)
	var errs: Array = frame.get("errors", [])
	for e: Variant in errs:
		_fail(ctx, c, stage + " 快照错误: " + str(e), frame)
	return frame


static func _role(frame: Dictionary, role: String) -> Dictionary:
	var items: Dictionary = frame.get("items", {})
	var v: Variant = items.get(role, {})
	if v is Dictionary:
		return v
	return {}


## 比较角色条目的位置相关字段
static func _same_entry(a: Dictionary, b: Dictionary) -> bool:
	for k: String in ["uid", "id", "where", "pos", "rot", "owner", "spot"]:
		if str(a.get(k, null)) != str(b.get(k, null)):
			return false
	return true


## 放置物品到棋盘指定位置；以结果校验为准
static func _put(g: GridInventory, inst: ItemInstance, pos: Vector2i, rot: int) -> bool:
	if g == null or inst == null:
		return false
	return g.place(inst, pos, rot) and inst.origin == pos and inst.rotation == rot


static func _setup(ctx: Dictionary, db: ItemDatabase, seed_value: int, c: String) -> Dictionary:
	var n: MapNode = H._node(seed_value)
	n.content[ShopSession.FIXED_KEY] = ["shortsword"]
	var s: ShopSession = H._shop(db, Wallet.new(500), n)
	s.home_board = GridInventory.new(Vector2i(3, 3), 1, false)
	var roles: Dictionary = {}
	var shop_items: Array = s.board.items()
	if shop_items.is_empty():
		_fail(ctx, c, "商人棋盘为空", {})
		return {}
	var m: ItemInstance = shop_items[0] as ItemInstance
	if m == null or m.def == null or m.def.id != &"shortsword":
		_fail(ctx, c, "商人首件不是 shortsword", {})
		return {}
	roles["merchant"] = m
	var p: ItemInstance = ItemInstance.create(db.get_def(&"shortsword"))
	if not _put(s.home_board, p, Vector2i(0, 0), 0):
		_fail(ctx, c, "玩家短剑无法竖放在 0,0", {})
		return {}
	roles["player"] = p
	# 留空格子
	var holes: Array[Vector2i] = []
	if c == "spare":
		for y: int in 3:
			holes.append(Vector2i(1, y))
			holes.append(Vector2i(2, y))
	elif c == "fragmented":
		holes = [Vector2i(1, 0), Vector2i(1, 2), Vector2i(2, 1)]
	for y: int in 3:
		for x: int in [1, 2]:
			var pos: Vector2i = Vector2i(x, y)
			if holes.has(pos):
				continue
			var berry: ItemInstance = ItemInstance.create(db.get_def(&"wild_berry"))
			if not _put(s.home_board, berry, pos, 0):
				_fail(ctx, c, "浆果无法放在 %d,%d" % [x, y], {})
				return {}
			roles["berry_%d_%d" % [x, y]] = berry
	if c == "same_name":
		var old: ItemInstance = ItemInstance.create(db.get_def(&"shortsword"))
		s.home_ground.admit(old)
		if not s.home_ground.has_item(old.uid):
			_fail(ctx, c, "旧短剑未进入地上", {})
			return {}
		roles["old"] = old
	return {"s": s, "roles": roles}


# ---------------- 用例 ----------------

static func _run_case(ctx: Dictionary, db: ItemDatabase, seed_value: int, c: String) -> void:
	var st: Dictionary = _setup(ctx, db, seed_value, c)
	if st.is_empty():
		return
	var s: ShopSession = st["s"]
	var roles: Dictionary = st["roles"]
	var tr: Trace = Trace.new()
	if not tr.attach(s, roles):
		_fail(ctx, c, "attach 失败", {})
		tr.detach()
		return
	_body(ctx, tr, s, roles, c)
	tr.detach()


## 用例主体（调用方负责断开）
static func _body(ctx: Dictionary, tr: Trace, s: ShopSession, roles: Dictionary, c: String) -> void:
	var p: ItemInstance = roles["player"]
	var m: ItemInstance = roles["merchant"]
	var f0: Dictionary = _snap(ctx, tr, c, "init")
	var bal0: int = s.wallet.balance
	var purse0: int = s.purse
	_chk(ctx, _role(f0, "merchant").get("owner", "") == "merchant", c, "商人物品归属错误", f0)
	_chk(ctx, _role(f0, "player").get("where", "") == "board", c, "玩家初始不在棋盘", f0)

	# 第一步：给出玩家短剑
	var ok_give: bool = InventoryService.transfer_auto(s.home_board, p.uid, s.board)
	s.sync()
	var f1: Dictionary = _snap(ctx, tr, c, "give")
	_chk(ctx, ok_give, c, "给出失败", f1)
	_chk(ctx, _role(f1, "player").get("where", "") == "shop", c, "给出后玩家不在商人棋盘", f1)
	_chk(ctx, str(f1["given"]) == str(["player"]), c, "given 应只有 player", f1)

	# 第二步：拿走商人短剑
	var ok_take: bool = InventoryService.transfer_auto(s.board, m.uid, s.home_board)
	s.sync()
	var f2: Dictionary = _snap(ctx, tr, c, "take")
	_chk(ctx, ok_take, c, "拿取失败", f2)
	_chk(ctx, _role(f2, "merchant").get("where", "") == "board", c, "拿取后商人物品不在自家棋盘", f2)
	_chk(ctx, str(f2["taken"]) == str(["merchant"]), c, "taken 应只有 merchant", f2)
	var ev2: Array = f2["events"]
	_chk(ctx, ev2.is_empty(), c, "未成交却有事件", f2)

	# 预测玩家退回位置
	var state_before := tr.snapshot("check")
	var pred: Dictionary = tr.predict(p)
	_chk(ctx, state_before == tr.snapshot("check"), c, "预测改变会话", f2)
	f2["prediction"] = pred
	var expected_free := 6 if c == "spare" else (3 if c == "fragmented" else 0)
	_chk(ctx, f2["free"] == expected_free, c, "交换后可用格异常", f2)
	_chk(ctx, f2["given"] == ["player"] and f2["items"]["merchant"]["owner"] == "merchant", c, "撤单前挂单或归属错误", f2)
	var exp_where: String = "board" if c == "spare" else "ground"
	_chk(ctx, String(pred.get("where", "")) == exp_where, c, "预测位置应为 " + exp_where, f2)

	var fb: Dictionary = {}
	if c == "leave":
		s.leave()
		fb = _snap(ctx, tr, c, "leave")
		_chk(ctx, not bool(fb["active"]), c, "离开后仍处于活动状态", fb)
		_verify_back(ctx, c, fb, f0, pred, bal0, purse0)
		return
	s.cancel_table()
	fb = _snap(ctx, tr, c, "cancel1")
	_verify_back(ctx, c, fb, f0, pred, bal0, purse0)
	s.sync()
	fb = _snap(ctx, tr, c, "resync")
	_verify_back(ctx, c, fb, f0, pred, bal0, purse0)
	s.cancel_table()
	s.sync()
	fb = _snap(ctx, tr, c, "cancel2")
	_verify_back(ctx, c, fb, f0, pred, bal0, purse0)

	_sell_player(ctx, tr, s, p, c, f0, fb)


## 取消后核对：玩家按预测退回、商人原位、其他不动、桌面干净、无钱款变化
static func _verify_back(ctx: Dictionary, c: String, f: Dictionary, f0: Dictionary, pred: Dictionary, bal0: int, purse0: int) -> void:
	var stage: String = String(f.get("stage", ""))
	var pe: Dictionary = _role(f, "player")
	var pw: String = String(pe.get("where", ""))
	_chk(ctx, pw == String(pred.get("where", "")), c, stage + " 玩家位置 " + pw + " 与预测不符", f)
	if pw == "board":
		_chk(ctx, str(pe.get("pos", [])) == str(pred.get("pos", [])), c, stage + " 玩家坐标与预测不符", f)
	_chk(ctx, int(pe.get("rot", -1)) == int(pred.get("rot", -2)), c, stage + " 玩家旋转与预测不符", f)
	_chk(ctx, String(pe.get("owner", "")) == "player", c, stage + " 玩家归属错误", f)
	var me: Dictionary = _role(f, "merchant")
	var m0: Dictionary = _role(f0, "merchant")
	_chk(ctx, _same_entry(me, m0), c, stage + " 商人物品未精确归位", f)
	var items0: Dictionary = f0.get("items", {})
	for k: Variant in items0.keys():
		var role: String = String(k)
		if role == "player" or role == "merchant":
			continue
		_chk(ctx, _same_entry(_role(f, role), _role(f0, role)), c, stage + " " + role + " 被移动", f)
	_chk(ctx, str(f["coins"]) == str([0, 0]), c, stage + " 硬币未清空", f)
	_chk(ctx, bool(f["empty"]), c, stage + " 桌面未清空", f)
	var tk: Array = f["taken"]
	var gv: Array = f["given"]
	_chk(ctx, tk.is_empty() and gv.is_empty(), c, stage + " taken/given 残留", f)
	_chk(ctx, int(f["balance"]) == bal0, c, stage + " 钱包变化", f)
	_chk(ctx, int(f["purse"]) == purse0, c, stage + " 商人钱袋变化", f)
	var evs: Array = f["events"]
	_chk(ctx, evs.is_empty(), c, stage + " 未成交却有事件", f)


## 从地上取回玩家短剑，只卖它
static func _sell_player(ctx: Dictionary, tr: Trace, s: ShopSession, p: ItemInstance, c: String, f0: Dictionary, fb: Dictionary) -> void:
	if String(_role(fb, "player").get("where", "")) == "ground":
		var ok_rec: bool = InventoryService.transfer_auto(s.home_ground, p.uid, s.home_board)
		_chk(ctx, ok_rec, c, "从地上取回失败", fb)
	s.sync()
	var fr: Dictionary = _snap(ctx, tr, c, "recover")
	_chk(ctx, String(_role(fr, "player").get("where", "")) == "board", c, "取回后玩家不在棋盘", fr)
	_chk(ctx, fr["empty"] and fr["coins"] == [0, 0], c, "拾回后挂单残留", fr)
	var bal1: int = s.wallet.balance
	var purse1: int = s.purse

	var ok_offer: bool = InventoryService.transfer_auto(s.home_board, p.uid, s.board)
	s.sync()
	var fo: Dictionary = _snap(ctx, tr, c, "offer")
	_chk(ctx, ok_offer, c, "出售摆放失败", fo)
	_chk(ctx, str(fo["given"]) == str(["player"]), c, "出售时 given 应只有 player", fo)
	var tko: Array = fo["taken"]
	_chk(ctx, tko.is_empty(), c, "出售时 taken 应为空", fo)

	var success := s.deal()
	s.sync()
	var fd: Dictionary = _snap(ctx, tr, c, "deal")
	_chk(ctx, success, c, "成交返回失败", fd)
	var pe: Dictionary = _role(fd, "player")
	_chk(ctx, String(pe.get("owner", "")) == "merchant", c, "成交后玩家短剑未归商人", fd)
	_chk(ctx, String(pe.get("where", "")) == "shop", c, "成交后玩家短剑不在商人棋盘", fd)
	var evs: Array = fd["events"]
	if _chk(ctx, evs.size() == 1, c, "成交事件数应为 1", fd):
		var ev: Dictionary = evs[0]
		_chk(ctx, str(ev["gave"]) == str(["player"]), c, "事件 gave 应为 [player]", fd)
		var got: Array = ev["got"]
		_chk(ctx, got.is_empty(), c, "事件 got 应为空", fd)
		var paid: int = int(ev["paid"])
		var change: int = int(ev["change"])
		_chk(ctx, int(fd["balance"]) - bal1 == change - paid, c, "钱包变化与 paid/change 不符", fd)
		_chk(ctx, purse1 - int(fd["purse"]) == change - paid, c, "钱袋变化与 paid/change 不符", fd)
	# 无残留
	_chk(ctx, bool(fd["empty"]), c, "成交后桌面未清空", fd)
	_chk(ctx, str(fd["coins"]) == str([0, 0]), c, "成交后硬币残留", fd)
	var tk: Array = fd["taken"]
	var gv: Array = fd["given"]
	_chk(ctx, tk.is_empty() and gv.is_empty(), c, "成交后 taken/given 残留", fd)
	_chk(ctx, _same_entry(_role(fd, "merchant"), _role(f0, "merchant")), c, "成交后商人物品被移动", fd)
	var items0: Dictionary = f0.get("items", {})
	for k: Variant in items0.keys():
		var role: String = String(k)
		if role == "player" or role == "merchant":
			continue
		_chk(ctx, _same_entry(_role(fd, role), _role(f0, role)), c, "成交后 " + role + " 被移动", fd)


## 合成用例：地上服务缺失且棋盘满时预测为 missing；不在缺失状态下取消
static func _run_missing(ctx: Dictionary, db: ItemDatabase, seed_value: int) -> void:
	var c: String = "missing"
	var st: Dictionary = _setup(ctx, db, seed_value, "full")
	if st.is_empty():
		return
	var s: ShopSession = st["s"]
	var roles: Dictionary = st["roles"]
	var p: ItemInstance = roles["player"]
	var m: ItemInstance = roles["merchant"]
	var tr: Trace = Trace.new()
	if not tr.attach(s, roles):
		_fail(ctx, c, "attach 失败", {})
		tr.detach()
		return
	_snap(ctx, tr, c, "init")
	var ok_give: bool = InventoryService.transfer_auto(s.home_board, p.uid, s.board)
	s.sync()
	var f1: Dictionary = _snap(ctx, tr, c, "give")
	_chk(ctx, ok_give, c, "给出失败", f1)
	var ok_take: bool = InventoryService.transfer_auto(s.board, m.uid, s.home_board)
	s.sync()
	var f2: Dictionary = _snap(ctx, tr, c, "take")
	_chk(ctx, ok_take, c, "拿取失败", f2)
	var ground: ItemStash = s.home_ground
	s.home_ground = null
	var pred: Dictionary = tr.predict(p)
	var fm: Dictionary = _snap(ctx, tr, c, "no_ground")
	fm["prediction"] = pred
	_chk(ctx, String(pred.get("where", "")) == "missing", c, "缺少地上时预测应为 missing", fm)
	# 恢复服务，不在缺失状态下取消
	s.home_ground = ground
	tr.detach()
