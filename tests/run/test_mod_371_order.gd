extends RefCounted
## MOD-371：战斗内部记录与可见事件的顺序。固定种子开关各跑两组；同刻多条、跨五秒快照、空记录、序列化再读；
## 定位首个缺失或乱序，不按时间戳去重。只在内存处理。

const K := preload("res://core/run/mod_371/mod371_keys.gd")
const O := preload("res://core/run/mod_371/mod371_order.gd")


static func _pair() -> Array:
	var db := ItemDatabase.new()
	db.load_dir()
	var weak := CombatantBaseline.with_hp(400.0)
	weak.base_stats["max_stamina"] = 12.0
	weak.base_stats["regen_stamina"] = 1.0
	var me := BattleCompiler.compile_board(LootPacker.board_of([&"poisoned_knife", &"longsword", &"shortsword"] as Array[StringName], Vector2i(5, 5), db), weak)
	var foe := BattleCompiler.compile_board(LootPacker.board_of([&"knife", &"salve"] as Array[StringName], Vector2i(4, 4), db), CombatantBaseline.with_hp(160.0))
	return [me, foe]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-371 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "yes"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var p := _pair()
	t.eq(O.run_pair(p[0], p[1], 1, 30.0, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_pairs(t: TestCase) -> void:
	t.begin("MOD-371 · 固定种子开关各跑两组：结果不变，可见事件逐条按序号对齐，诊断记录分开")
	var p := _pair()
	var rolls: Array = []
	for seed_v in [117, 9]:
		var r := O.run_pair(p[0], p[1], seed_v, 60.0)
		rolls.append((r["trace"] as BattleTrace).of_kind(BattleTrace.RNG).map(func(e: Dictionary) -> int: return int(e["data"].get("value", 0))))
		t.eq(r["same"], {"winner": true, "duration": true, "final": true, "log": true}, "种子 %d：开不开内部记录，胜方、时长、双方资源、回放日志都一样" % seed_v)
		var a: Dictionary = r["align"]
		t.eq([a["first_bad"], a["trace_extra"], a["matched"] + (a["log_only"] as Array).size()], [null, [], a["log"]], "种子 %d：日志 %d 条逐条对上内部记录的可见事件（共 %d 条事件、可见 %d 条）" % [seed_v, a["log"], a["events"], a["visible"]])
		t.check(int(a["events"]) > int(a["visible"]), "种子 %d：内部记录还有不进回放的事件（受伤前等）" % seed_v)
		var dg: Dictionary = r["diag"]
		t.check(dg["seq_ok"] and dg["t_ok"], "种子 %d：内部序号连续、时刻不倒退" % seed_v)
		t.check(int(dg["counts"]["rng"]) > 0 and int(dg["counts"]["schedule"]) > 0 and int(dg["counts"]["snapshot"]) >= 3, "种子 %d：调度、随机、快照分开计数（%s）" % [seed_v, str(dg["counts"])])
		var dur := int((r["result"] as BattleResult).duration)
		var ticks := (dg["snapshots"] as Array).filter(func(s: Array) -> bool: return s[1] == "节拍")
		t.eq(ticks.size(), floori(float(dur) / float(BattleTrace.SNAPSHOT_EVERY)), "种子 %d：节拍快照 %d 张（时长 %s 秒）" % [seed_v, ticks.size(), str(float(dur) / StatMath.ONE)])
		t.check(ticks.all(func(s: Array) -> bool: return int(s[0]) % BattleTrace.SNAPSHOT_EVERY == 0), "节拍快照都落在 5 秒整倍数上")
		t.check(int(r["instant"]["multi"]) > 0, "种子 %d：同刻多条可见事件 %d 个时刻，最多 %d 条一刻" % [seed_v, r["instant"]["multi"], r["instant"]["most"]])
		t.eq([r["align_back"]["first_bad"], r["back_bad"], r["align_back"]["matched"]], [null, 0, a["matched"]], "种子 %d：内部记录与回放日志都序列化再读，仍逐条对上" % seed_v)

	t.check(rolls[0] != rolls[1], "两组种子掷出的随机数不同（两组各 %d 次）" % (rolls[0] as Array).size())


static func run_break(t: TestCase) -> void:
	t.begin("MOD-371 · 空记录、缺失、乱序、重复、编号不符：定位首个问题，不按时间戳去重")
	t.eq([O.align([], [])["matched"], O.align([], [])["first_bad"]], [0, null], "两边都空：没有问题")
	var p := _pair()
	var r := O.run_pair(p[0], p[1], 117, 60.0)
	var trc: BattleTrace = r["trace"]
	var lg: Array = (r["result"] as BattleResult).log
	t.eq(O.align([], lg)["first_bad"]["why"], "missing_in_trace", "内部记录为空：日志第一条就找不到")
	var vis_at: Array = []
	for i in trc.entries.size():
		var e: Dictionary = trc.entries[i]
		if e["kind"] == "event" and BattleEvent.is_view_event(StringName(String(e["data"]["name"]))):
			vis_at.append(i)
	# 缺失：去掉第 5 条可见事件
	var cut := trc.entries.duplicate()
	cut.remove_at(vis_at[4])
	var miss := O.align(cut, lg)
	t.eq([miss["first_bad"]["log_i"], miss["matched"]], [4, 4], "去掉第 5 条可见事件：首个问题在日志第 5 条（%s）" % str(miss["first_bad"]))
	# 乱序：找两条时刻不同的相邻可见事件对调
	var k := -1
	for x in range(vis_at.size() - 1):
		if int(trc.entries[vis_at[x]]["t"]) != int(trc.entries[vis_at[x + 1]]["t"]):
			k = x
			break
	var sw := trc.entries.duplicate()
	var tmp: Dictionary = sw[vis_at[k]]
	sw[vis_at[k]] = sw[vis_at[k + 1]]
	sw[vis_at[k + 1]] = tmp
	var oo := O.align(sw, lg)
	t.eq([oo["first_bad"]["log_i"], oo["first_bad"]["why"]], [k, "out_of_order"], "对调两条：首个问题在日志第 %d 条，是乱序（后面还找得到）" % (k + 1))
	t.check(not O.diag_of(sw)["t_ok"], "对调后内部记录的时刻倒退，诊断里也看得出")
	# 同刻重复：把一条可见事件原样再插一份（同一时刻同一内容）
	var dup := trc.entries.duplicate()
	dup.insert(vis_at[2] + 1, (trc.entries[vis_at[2]] as Dictionary).duplicate(true))
	var dd := O.align(dup, lg)
	t.check(dd["first_bad"] != null and int(dd["first_bad"]["log_i"]) == 3, "同刻同内容多一条：不按时间戳合并，首个问题在日志第 4 条（%s）" % str(dd["first_bad"]))
	# 编号不符：日志里一条事件的编号改掉
	var lg2: Array = []
	for e in lg:
		var c := BattleEvent.make((e as BattleEvent).name, (e as BattleEvent).time, (e as BattleEvent).side, (e as BattleEvent).payload)
		c.seq = (e as BattleEvent).seq
		lg2.append(c)
	(lg2[6] as BattleEvent).seq += 1
	var sq := O.align(trc.entries, lg2)
	t.eq([sq["first_bad"]["log_i"], sq["first_bad"]["field"]], [6, "seq"], "日志第 7 条编号不符：按编号定位")
	# 日志多出内部记录里没有的
	var lg3: Array = lg.duplicate()
	lg3.insert(3, BattleEvent.make(BattleEvent.DAMAGE, 1, 0, {"amount": 999}))
	t.eq(O.align(trc.entries, lg3)["first_bad"]["log_i"], 3, "日志里插一条内部记录里没有的：定位到第 4 条")
	# 派发溢出不经广播：单列
	var lg4: Array = lg.duplicate()
	lg4.append(BattleEvent.make(BattleEvent.DISPATCH_OVERFLOW, 0, -1, {"limit": 1}))
	var ov := O.align(trc.entries, lg4)
	t.eq([ov["first_bad"], ov["log_only"]], [null, [lg.size()]], "派发溢出直接写日志、不占事件编号：单列为日志独有")
	# 内部记录读回有坏行
	var text := trc.to_jsonl() + "{bad\n"
	t.eq(BattleTrace.parse_jsonl(text)["bad"], 1, "读回时坏行只计数")
