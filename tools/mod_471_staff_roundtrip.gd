extends SceneTree
## MOD-471 独立对照：godot --headless --path . -s res://tools/mod_471_staff_roundtrip.gd -- --runs=49 [--off]
## 同种两件法杖只带一件、途中获得一件、途中存读、回营；打印一行 M471 {...}。参数不对退出 2。

const T := preload("res://core/run/mod_471/mod471_trip.gd")


func _init() -> void:
	var start := 0
	var raw := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--runs="):
			var v := a.substr(7)
			if not v.is_valid_int():
				print("M471 bad_arg ", a)
				quit(2)
				return
			start = int(v)
		elif a == "--off":
			raw = {Mod471Keys.KEY: false}
		else:
			print("M471 bad_arg ", a)
			quit(2)
			return
	var db := ItemDatabase.new()
	db.register(load("res://data/items/mage_staff.tres"))
	var bt := T.new(raw)
	var a := ItemInstance.create(db.get_def(&"mage_staff"))
	if start != 0:
		a.state[ItemInstance.RUNS_KEY] = start
	var b := ItemInstance.create(db.get_def(&"mage_staff"))
	bt.add(a)
	bt.add(b)
	bt.depart([a.uid])
	bt.gain(ItemInstance.create(db.get_def(&"mage_staff")))
	bt.save_load(db)
	bt.close()
	var host: Array = []
	for i in bt.items:
		host.append([(i as ItemInstance).runs(), (i as ItemInstance).is_black_staff()])
	print("M471 ", JSON.stringify({"on": bool(bt.cfg.on), "host": host, "rows": bt.rows().size(), "diff": bt.first_diff()}))
	bt = null
	quit(0)
