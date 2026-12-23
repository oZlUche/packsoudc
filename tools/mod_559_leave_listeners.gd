extends SceneTree
## MOD-559：godot --headless --path . -s res://tools/mod_559_leave_listeners.gd -- --case=NAME [--seed=N] [--off]
## NAME = plain / ground / storage_off / trade / battle / ransom / far / inject（阳性对照：注入一个删掉目标路的 leaving 监听）。
## 通用局（自由模式），原入口 RunState.step_to；打印一行 M559 {...}：监听来源、入口是否放行、是否离点、二次拒绝、
## 离点那一刻与走完的差异键、三份快照与物品归属；坏参数退出 2。

const T := preload("res://tests/run/test_mod_559_leave_listeners.gd")
const NAMES: Array[String] = ["plain", "ground", "storage_off", "trade", "battle", "ransom", "far", "inject"]

var _name := ""
var _seed := 7
var _raw := {}


func _initialize() -> void:
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			_raw = {Mod559Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--case" and NAMES.has(kv[1]):
			_name = kv[1]
		elif kv.size() == 2 and kv[0] == "--seed" and kv[1].is_valid_int() and int(kv[1]) > 0:
			_seed = int(kv[1])
		else:
			ok = false
	if not ok or _name == "":
		print("M559 bad_arg")
		quit(2)
		return
	var s := T._run(_seed)
	var out := {"case": _name, "seed": _seed, "listeners": Mod559Leave.listeners(s), "start": s.travel.current_id}
	var uids: Array = []
	var a := T._a(s)
	var to := a
	var inject := Callable()
	match _name:
		"ground":
			uids = [T._drop(s, &"bandage"), T._drop(s, &"earth_crystal")]
		"storage_off":
			s.set_module_enabled(NodeStorageModule.ID, false)
			uids = [T._drop(s, &"bandage")]
		"trade":
			var shop_id := -1
			for id in s.map.node_ids():
				if s.map.get_node(id).type == &"shop":
					shop_id = id
					break
			if shop_id >= 0:
				var prev := {s.travel.current_id: -1}
				var q: Array = [s.travel.current_id]
				while not q.is_empty():
					var at: int = q.pop_front()
					for nb in MapNavigator.available_moves(s.map, at):
						if not prev.has(nb):
							prev[nb] = at
							q.append(nb)
				var path: Array = []
				var x := shop_id
				while x != s.travel.current_id:
					path.push_front(x)
					x = int(prev[x])
				for id in path:
					s.step_to(id)
				s.wallet.earn(1000, &"test")
				s.events.handle(s.map.get_node(shop_id))
			var shop := s.events.current_shop
			out.shop = shop_id
			if shop != null:
				var mine_uid := T._drop(s, &"bandage")
				s.reconcile_owned()
				var mine := s.storage.remove(mine_uid)
				shop.board.try_add(mine, true)
				var ware := shop.board.items()[0] as ItemInstance
				shop.board.remove(ware.uid)
				s.storage.insert(ware)
				shop.sync()
				uids = [mine_uid, ware.uid]
				out.shop_board = shop.board
			to = T._a(s)
		"battle":
			s.events.pending_battle = {"node": s.travel.current_id, "type": "battle", "content": {}, "kind": "node", "loss_cost": -1}
		"ransom":
			s.events.pending_ransom = {"price": 10}
		"far":
			for id in s.map.node_ids():
				if id != s.travel.current_id and not s.travel.available_moves().has(id):
					to = id
					break
		"inject":
			var mp := s.map
			var from := s.travel.current_id
			var target := a
			inject = func(_node_id: int) -> void:
				var e := mp.edge_between(from, target)
				if e != null:
					mp.remove_edge(e)
	out.to = to
	var r := Mod559Leave.step(s, to, _raw, inject)
	var board_ref = out.get("shop_board")
	out.erase("shop_board")
	for k in r:
		out[k] = r[k]
	var own := Mod559Leave.owners(s, uids)
	if board_ref != null:
		for u in uids:
			if (board_ref as GridInventory).has_item(int(u)):
				(own[int(u)] as Array).append("shop")
	out.owners = own
	if _name == "ground" and r.get("ok", false):
		var back := Mod559Leave.step(s, int(out.start), _raw)
		out.revisit = {"ok": back.get("ok"), "ground": back.get("after", {}).get("ground"), "kept": back.get("after", {}).get("kept"), "owners": Mod559Leave.owners(s, uids)}
	print("M559 ", JSON.stringify(out))
	s.dispose()
	quit(0)
