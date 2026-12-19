extends SceneTree
## MOD-547 独立对照：godot --headless --path . -s res://tools/mod_547_final_route_share.gd -- (--seed=N [--rings=R] | --scan=A-B [--rings=R]) [--off]
## --seed：真实生成器出图（首个派生种子），同拓扑同随机数状态重跑记录版类型分配，逐次改型重建保底分母与保底数；
## --scan：逐个种子扫，分开建图失败、通过与被拒，汇总首次掉到保底以下、恢复、终图未达、原因与宿主答复对照，只列有变化的路线。
## 打印一行 M547 {...}；坏参数退出 2。

const S := preload("res://core/run/mod_547/mod547_share.gd")


func _init() -> void:
	var seed_ := -1
	var scan := []
	var rings := 5
	var raw := {}
	var ok := true
	for x in OS.get_cmdline_user_args():
		var kv := x.split("=")
		if x == "--off":
			raw = {Mod547Keys.KEY: false}
		elif kv.size() == 2 and kv[0] == "--scan" and kv[1].split("-").size() == 2 and kv[1].split("-")[0].is_valid_int() and kv[1].split("-")[1].is_valid_int():
			scan = [int(kv[1].split("-")[0]), int(kv[1].split("-")[1])]
		elif kv.size() == 2 and kv[1].is_valid_int() and int(kv[1]) > 0 and ["--seed", "--rings"].has(kv[0]):
			if kv[0] == "--seed":
				seed_ = int(kv[1])
			else:
				rings = int(kv[1])
		else:
			ok = false
	if not ok or int(seed_ > 0) + int(not scan.is_empty()) != 1 or (not scan.is_empty() and (scan[0] < 1 or scan[1] < scan[0])):
		print("M547 bad_arg")
		quit(2)
		return
	if scan.is_empty():
		var m := S.real(seed_, rings)
		if not m.built:
			print("M547 ", JSON.stringify({"seed": seed_, "rings": rings, "built": false, "note": m.note}))
		else:
			var t := S.trace(m, raw)
			t.seed = seed_
			t.rings = rings
			t.pass = m.pass
			t.fails = m.fails
			t.same = m.same
			print("M547 ", JSON.stringify(t))
		quit(0)
		return
	var tally := {"seeds": 0, "build_fail": 0, "pass": 0, "reject": 0, "not_same": 0}
	var groups := {"pass": {}, "reject": {}}
	var causes := {}
	var leave := {}
	var hits: Array = []
	for s in range(scan[0], scan[1] + 1):
		tally.seeds += 1
		var m := S.real(s, rings)
		if not m.built:
			tally.build_fail += 1
			continue
		var t := S.trace(m, raw)
		if t.own != "on":
			print("M547 ", JSON.stringify(t))
			quit(0)
			return
		var grp := "pass" if m.pass else "reject"
		tally[grp] += 1
		tally.not_same += int(not m.same)
		for k in t.sum:
			groups[grp][k] = int(groups[grp].get(k, 0)) + int(t.sum[k])
		for st in t.leave:
			var lv: Array = leave.get_or_add(st, [0, 0])
			lv[0] += int(t.leave[st][0])
			lv[1] += int(t.leave[st][1])
		for row in t.routes:
			for d in row.drops:
				var ck := ",".join(d.cause)
				causes[ck] = int(causes.get(ck, 0)) + 1
			if not (row.drops as Array).is_empty() or not (row.base_below as Array).is_empty() or not (row.final_below as Array).is_empty() or int(row.final.pool) == 0:
				hits.append({"seed": s, "group": grp, "route": row.route, "base": [row.base.pool, row.mix_pool, row.base_below],
					"drops": (row.drops as Array).map(func(d): return [d.event, d.stage, d.id, d.old, d.new, d.have, d.pool, d.cause]),
					"recovers": (row.recovers as Array).map(func(d): return [d.event, d.stage, d.id, d.have, d.pool]),
					"final": [row.final.pool, row.final.share, row.final_below], "fails": m.fails.keys()})
		if not t.mismatch.is_empty():
			hits.append({"seed": s, "mismatch": t.mismatch})
	print("M547 ", JSON.stringify({"scan": scan, "rings": rings, "tally": tally, "groups": groups, "causes": causes, "leave": leave, "hits": hits}))
	quit(0)
