## HOUR-EVENT-01 走查：在沙漏图上把四则事件挂到出生点旁的事件点，按事件屏的拼法打印标题、正文、选项与灰掉原因，再各选一次看结果。
## 用法：复制到 res://tools/_walk_hour.gd 后 godot --headless -s res://tools/_walk_hour.gd（本目录有 .gdignore，引擎不导入）
extends SceneTree

const T := preload("res://tests/run/test_hour_events.gd")
const E := preload("res://tests/run/test_events_303.gd")


func _init() -> void:
	var c := E._content("clockwork_hourglass")
	for eid in T.IDS:
		for pick in 3:
			var s := T._at(c, eid)
			var node := s.events.pending_node()
			var def := s.events.pending_event()
			var ctx := TextTemplate.context_for(s, node, {})
			if pick == 0:
				print("\n== %s ==\n%s\n%s" % [eid, TextTemplate.plain(def.title_for(), ctx), TextTemplate.render(def.text_for(), ctx)])
				for i in def.options.size():
					var opt := def.options[i] as EventOption
					var octx := TextTemplate.option_context(ctx, opt, node)
					octx.merge(s.events.option_params(i), true)
					var st := s.events.option_state(i)
					print("  [%d] %s | %s%s" % [i + 1, TextTemplate.plain(opt.label_for(), octx), TextTemplate.plain(opt.label_for("en"), octx), "" if bool(st["ok"]) else "  （灰：%s）" % st["why"]])
			var log: Array = []
			s.events.event_resolved.connect(func(_n, _o, d: Dictionary): log.append(d))
			var v := s.vitality.current
			var g := s.wallet.balance
			var clock := s.travel.clock.total
			var ok := s.events.choose(pick)
			var nxt := s.events.pending_event()
			print("  选 %d：ok=%s 体力 %d→%d 金 %d→%d 行动 +%d 获得 %s 失去 %s 说 %s%s" % [pick + 1, ok, v, s.vitality.current, g, s.wallet.balance, s.travel.clock.total - clock,
				log[0].get("items", []) if not log.is_empty() else [], log[0].get("items_lost", []) if not log.is_empty() else [], log[0].get("log", []) if not log.is_empty() else [],
				"  → 接 %s" % nxt.id if nxt != null else ""])
			s.dispose()
	quit()
