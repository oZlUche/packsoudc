## P06-2A：开了候选来源的正式废墟新局，普通搜索点自然搜到信使背囊、牺牲匣的种子路线；同种子旧局（不放行）与资源点对照。
## 用法：godot --headless --path . --script res://tools/p06/bag_seeds.gd -- [起始种子] [局数]
extends SceneTree

const IDS: Array[StringName] = [&"messenger_pack", &"sacrifice_box", &"lone_king_pack", &"studded_satchel"]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]) if args.size() > 0 else 1
	var count := int(args[1]) if args.size() > 1 else 60
	var c := TestSupport.load_content("free_mode", PackedStringArray(["events"]))
	P06BagAccess.set_rules_for_test({"search_source": true, "search_tier": 2, "search_ids": ["messenger_pack", "sacrifice_box"]})
	var tiers := P06BagAccess.search_tiers(c.items)
	print("放行：%s" % tiers)
	for on in [true, false]:
		var hits := {}
		var first := {}
		var plain := 0
		var res := 0
		var at_res := 0
		for seed_value in range(from, from + count):
			var s := RunState.start(c.chapter, seed_value, c.items, c.enemies, c.sets)
			if s == null:
				continue
			if on:
				s.p06_bags = tiers.duplicate()
			if s.phase == RunState.Phase.PICK_SPAWN:
				s.pick_spawn(s.map.entry_ids[0])
			for id in s.map.node_ids():
				var node := s.map.get_node(id)
				if node.type != &"search":
					continue
				var is_res := ResourceNodes.is_resource(node)
				s.events._open_search(node)
				var session := s.events.current_search
				var k := 0
				while session != null and session.active and session.can_search():
					session.search()
					k += 1
					if is_res:
						res += 1
					else:
						plain += 1
					for raw in session.last_new:
						var inst := raw as ItemInstance
						if not IDS.has(inst.def.id):
							continue
						if is_res:
							at_res += 1
							continue
						hits[inst.def.id] = int(hits.get(inst.def.id, 0)) + 1
						if not first.has(inst.def.id):
							first[inst.def.id] = "种子 %d · 节点 %d · 第 %d 次搜" % [seed_value, id, k]
				if session != null and session.active:
					session.leave()
			s.dispose()
		print("%s：普通搜索 %d 次 %s；首次 %s；资源点 %d 次搜索出包 %d 次" % ["开来源" if on else "旧局对照", plain, hits, first, res, at_res])
	P06BagAccess.set_rules_for_test({})
	quit(0)
