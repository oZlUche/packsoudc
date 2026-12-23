## P07-1T the faithless Andreus picks character cards at his qual slots (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/p07_faithless_choice.gd                 <- open the practice, click by hand
##     godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --replay [--lang=zh|en]
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_faithless_choice.gd -- --replay --shot=<dir> [--lang=zh|en]
##     godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --table[=<out.md>]   (bare: printed)
## The sample: a real new run (free mode chapter, the real Andreus, real card table and buffs, seed [constant SEED_RUN]),
## stood on its first spawn point, no god chosen, carrying [constant FUNDS] coins and the three [constant GOODS] in the
## bag (constructed; one crystal broken). The practice is told the faithless choice is explicit (the run's own field
## cannot tell). Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Replay ends by checking the sample run, the item uid counter, the global random stream and user:// are untouched.
extends CliTool

const J := preload("res://tools/p07/earth_convert.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const SEED_RUN := 7
const FUNDS := 300
## Carried into the sample (constructed): [id, broken]
const GOODS := [[&"fire_crystal_low", true], [&"clay_figure", false], [&"fine_fur", false]]
const STEPS: Array[String] = ["open", "slot_6", "preview", "cancel", "take_neg", "ransom_1", "tray_1", "pay_1", "slot_12",
	"take_haggle", "ransom_2", "tray_2", "haggle_on", "haggle_off", "pay_2", "reload", "chapter", "slot_18", "take_generic",
	"ransom_3", "refuse", "close"]
const SEED := 20261217

var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _table := ""
var _w: P07FaithlessChoiceWindow = null
var _opened := false
var _host: Control = null
var _src: RunState = null
var _snap := ""
var _files0 := {}
var _uid0 := 0
var _frames := 0
var _i := 0
var _bad := 0
var _rand0 := 0
var _st := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_table = String(opts.get("table", ""))
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)


#region samples (shared by the table and the tests)
## A real new run of [param char_id] with no god (null when no run starts), [param goods] = carry [constant GOODS];
## the caller disposes it
static func make_sample(char_id: StringName = F.CHAR, funds: int = FUNDS, goods: bool = true) -> RunState:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var ch: CharacterDef = null
	for c in GameFlow.load_characters():
		if c.id == char_id:
			ch = c
	var saved := ItemInstance._next_uid
	var made := RunState.start(chapter, SEED_RUN, items, enemies, sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName], ch,
		[], null, {}, &"", {}, funds)
	if made != null and goods:
		for g in GOODS:
			var def := items.get_def(g[0])
			if def == null:
				continue
			var inst := ItemInstance.create(def)
			if bool(g[1]):
				inst.state[WearProfile.CHARGES_KEY] = 0
			made.board.try_add(inst)
	ItemInstance._next_uid = saved
	if made == null:
		return null
	made.faith_defs = FaithDef.load_all()
	if made.phase == RunState.Phase.PICK_SPAWN and not made.map.entry_ids.is_empty():
		made.pick_spawn(made.map.entry_ids[0])
	made.choose_starting_faith(&"")
	return made


## The sample's goods by id on [param r]'s board (uid, -1 = not there)
static func good_uid(r: RunState, id: StringName) -> int:
	for inst in r.board.items():
		if inst.def.id == id:
			return inst.uid
	return -1


static func sample_sig(r: RunState) -> String:
	var uids: Array = r.board.items().map(func(inst: ItemInstance) -> int: return inst.uid)
	uids.sort()
	return JSON.stringify([LevelModule.of(r).to_dict(), r.rng.to_dict(), r.run_seed, r.selected_faith, r.wallet.balance,
		r.events.pending_ransom, r.vitality.current, r.vitality.maximum, uids, r.skills.uses_of(F.AMBUSH)])


## One whole path on a fresh session: at the qual slots 6, 12, 18 take [param picks] in order ("g" = the first
## generic card, else a card id); after each slot a ransom with the next of [constant GOODS] on the tray, paid with
## 01S2 when [param haggle] says so. Returns {session, rows}; the caller closes the session
static func path(src: RunState, picks: Array, haggle: Array) -> Dictionary:
	var s := F.new(src)
	s.start()
	var rows: Array[Dictionary] = []
	for i in picks.size():
		s.advance()
		var st := s.slot_now()
		var took := ""
		var generic := s.generic_ids()
		if String(picks[i]) == "g":
			took = String(s.take_generic(0)["id"])
		elif String(s.take_card(String(picks[i]))["reason"]) == "":
			took = String(picks[i])
		var row := {"slot": int(st["level"]), "open": bool(st["open"]), "generic": generic, "took": took, "event": "", "quote": {}, "paid": false}
		if String(s.open_event()["reason"]) == "":
			row["event"] = String(s.event["id"])
			var uid := good_uid(s.run, GOODS[i % GOODS.size()][0])
			if uid >= 0:
				s.put(uid)
			row["tray"] = s.tray_values()
			if i < haggle.size() and bool(haggle[i]):
				s.set_haggle(true)
			var got := s.pay()
			row["quote"] = got.get("quote", {})
			row["paid"] = String(got["reason"]) == ""
		row["ambush"] = s.ambush_left()
		row["wallet"] = s.run.wallet.balance
		rows.append(row)
	return {"session": s, "rows": rows}
#endregion


#region window replay
func _open() -> bool:
	_files0 = J.user_files()
	_src = make_sample()
	if _src == null:
		push_error("sample run could not start")
		finish(1)
		return false
	if _table != "":
		if _table == "true":     # bare --table: print it
			print(table_md(_src))
			_src.dispose()
			finish(0)
			return false
		var ok := store_text(_table, table_md(_src))
		print("WROTE " if ok else "FAILED ", _table)
		_src.dispose()
		finish(0 if ok else 1)
		return false
	_snap = sample_sig(_src)
	_uid0 = ItemInstance._next_uid
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07FaithlessChoiceWindow.open(_host, _src)
	if not _replay:
		_w.tree_exited.connect(func():
			_src.dispose()
			finish(0))
	else:
		print("SAMPLE %s · seed %d · faith '%s' · level %d · coins %d · ambush %d · bag %s" % [_src.character_id, _src.run_seed, _src.selected_faith,
			LevelModule.of(_src).level(), _src.wallet.balance, _src.skills.uses_of(F.AMBUSH),
			", ".join(PackedStringArray(_src.board.items().map(func(inst: ItemInstance) -> String: return "%s %d" % [inst.def.id, _src.events.ransom_value_of(inst)])))])
	return true


func _mute(on: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not on)


func tick(_delta: float) -> bool:
	if not _opened:
		_opened = true
		return not _open()
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= STEPS.size():
			_end()
			return true
		_do(STEPS[_i])
		if _shot == "" or STEPS[_i] == "close":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < STEPS.size():
		var p := "%s/p07_1t_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, STEPS[_i]]
		root.get_texture().get_image().save_png(p)
		print("SHOT ", p)
		_i += 1
	return false


func _end() -> void:
	_expect("sample untouched (level, random stream, seed, faith, coins, ransom, Vitality, bag, ambush)", sample_sig(_src) == _snap)
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before)" % _files0.size(), J.user_files() == _files0)
	_mute(false)
	_src.dispose()
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _has(key: String) -> bool:
	var parts := P07FaithlessChoiceWindow.tx(key).split("%")
	var best := ""
	for i in parts.size():
		var piece := parts[i] if i == 0 else parts[i].substr(1)
		if piece.length() > best.length():
			best = piece
	return (_w.list_text() + "\n" + _w.report_text()).contains(best)


func _lv() -> LevelModule:
	return _w.plan.practice_level()


func _do(step: String) -> void:
	var s := _w.plan
	_st["coins"] = s.run.wallet.balance
	_st["ambush"] = s.ambush_left()
	match step:
		"slot_6", "slot_12", "slot_18":
			_w.advance_key.pressed.emit()
		"preview":
			_st["sig"] = JSON.stringify(_lv().to_dict())
			(_w.card_keys[F.NEG] as Button).pressed.emit()
		"cancel":
			_w.cancel_key.pressed.emit()
		"take_neg":
			(_w.card_keys[F.NEG] as Button).pressed.emit()
			_w.take_key.pressed.emit()
		"take_haggle":
			(_w.card_keys[F.HAGGLE] as Button).pressed.emit()
			_w.take_key.pressed.emit()
		"take_generic":
			_st["generic"] = s.generic_ids()
			_w.generic_keys[0].pressed.emit()
			_w.take_key.pressed.emit()
		"ransom_1", "ransom_2", "ransom_3":
			_st["paid"] = s.record.paid.size()
			_w.event_key.pressed.emit()
		"tray_1":
			_st["uid"] = good_uid(s.run, GOODS[0][0])
			(_w.tray_keys[_st["uid"]] as Button).pressed.emit()
		"tray_2":
			_st["uid"] = good_uid(s.run, GOODS[1][0])
			(_w.tray_keys[_st["uid"]] as Button).pressed.emit()
		"haggle_on", "haggle_off":
			_w.haggle_key.pressed.emit()
		"pay_1", "pay_2":
			if step == "pay_2":
				_w.haggle_key.pressed.emit()
			_st["quote"] = s.current_quote()
			_st["event"] = String(s.event["id"])
			_w.pay_key.pressed.emit()
		"refuse":
			_st["uid"] = good_uid(s.run, GOODS[2][0])
			(_w.tray_keys[_st["uid"]] as Button).pressed.emit()
			_w.haggle_key.pressed.emit()
			_st["event"] = String(s.event["id"])
			_w.refuse_key.pressed.emit()
		"reload":
			_st["rec"] = JSON.stringify(s.record.to_dict())
			_w.reload_key.pressed.emit()
		"chapter":
			_st["rec"] = s.record.to_dict()
			_w.chapter_key.pressed.emit()
		"close":
			_w.back_key.pressed.emit()
	print("STEP %02d %s" % [_i + 1, step])
	_check(step)


func _check(step: String) -> void:
	var s := _w.plan
	match step:
		"open":
			_expect("Andreus, no god, explicit faithless (practice); the opening pick keeps the original path; no ransom yet",
				s.run.character_id == F.CHAR and s.faithless() == "" and String(s.slot_now()["kind"]) == F.K_OPENING and _has("f_ok")
				and _has("p_opening") and _has("e_none") and _w.card_keys.is_empty())
		"slot_6":
			var st := s.slot_now()
			_expect("next qual slot: level 6, character cards open (Negotiation, Haggle), six cards rules only, three real generic cards",
				String(st["kind"]) == F.K_SLOT and int(st["level"]) == 6 and bool(st["open"]) and _w.card_keys.size() == 2
				and _w.card_keys.has(F.NEG) and _w.card_keys.has(F.HAGGLE) and _w.generic_keys.size() == _lv().rules().choices and _has("s_rules")
				and _has("p_slot"))
		"preview":
			_expect("click Negotiation: what it gives now and next; nothing spent",
				_w.selected == F.NEG and _has("v_now_neg") and _has("v_next_neg") and JSON.stringify(_lv().to_dict()) == String(_st["sig"])
				and s.record.chosen.is_empty())
		"cancel":
			_expect("cancel: the preview goes, the slot is still there", _w.selected == "" and _w.take_key == null and bool(s.slot_now()["open"])
				and JSON.stringify(_lv().to_dict()) == String(_st["sig"]))
		"take_neg":
			_expect("take Negotiation: the level 6 slot is spent on it, the generic cards go",
				s.record.chosen == ["01P2"] and s.record.slots.size() == 1 and int(s.record.slots[0]["level"]) == 6 and _lv().pending() == 0
				and _lv().qual_done == 2)
		"ransom_1", "ransom_2", "ransom_3":
			var w := s.compare()
			_expect("a ransom (constructed lost fight, the real offer): the total, purse, ambush, the bag goods as tray keys, the four ways",
				not s.event.is_empty() and int(s.event["base"]) > 0 and _has("e_head") and _has("e_purse") and _has("w_none") and _has("w_both")
				and _w.pay_key != null and _w.tray_keys.size() == s.tray_rows().filter(func(r): return String(r["why"]) == "").size()
				and int(w[0]["due"]) == int(s.event["base"]))
		"tray_1":
			var q := s.current_quote()
			var v := s.run.events.ransom_value_of(s.run.board.get_item(int(_st["uid"])))
			_expect("the broken crystal on the tray (valued broken: %d): Negotiation counts it 1.5 times (+%d), %d coins to add" % [v, int(q["neg_extra"]), int(q["due"])],
				s.tray == [int(_st["uid"])] and int(q["neg_extra"]) == floori(v / 2.0) and int(q["due"]) == int(s.event["base"]) - v - floori(v / 2.0)
				and _has("e_neg_item"))
		"pay_1":
			var q: Dictionary = _st["quote"]
			_expect("deal: the crystal goes, the coins owed are paid, no ambush spent",
				s.run.board.get_item(int(_st["uid"])) == null and s.run.wallet.balance == int(_st["coins"]) - int(q["due"])
				and s.record.paid.size() == 1 and s.ambush_left() == int(_st["ambush"]) and s.event.is_empty())
		"slot_12":
			_expect("normal picks on the way as usual, next qual slot level 12, Haggle open, Negotiation taken",
				int(s.slot_now()["level"]) == 12 and bool(s.slot_now()["open"]) and _w.card_keys.has(F.HAGGLE) and not _w.card_keys.has(F.NEG) and _has("s_taken"))
		"take_haggle":
			_expect("take Haggle on the level 12 slot (two slots, two cards)", s.record.chosen == ["01P2", "01S2"] and s.record.slots.size() == 2)
		"tray_2":
			var q := s.current_quote()
			var base := int(s.event["base"])
			_expect("the clay figure on the tray: Negotiation's extra stops at 25%% of the total (+%d, not +%d)" % [int(q["neg_extra"]), floori(int(q["top"]) / 2.0)],
				int(q["neg_extra"]) == floori(base / 4.0) and int(q["neg_extra"]) < floori(int(q["top"]) / 2.0) and _has("e_neg_cap"))
		"haggle_on":
			var q := s.current_quote()
			var base := int(s.event["base"])
			_expect("haggle on: one ambush use covers 40%% (%d); both cards together, %d over: no change" % [int(q["haggle_off"]), int(q["over"])],
				s.haggle_on and int(q["haggle_off"]) == floori(base * 0.4) and int(q["due"]) == 0 and int(q["over"]) > 0 and _has("e_over")
				and _has("e_haggle_on") and s.ambush_left() == int(_st["ambush"]))
		"haggle_off":
			_expect("haggle withdrawn: nothing spent, the coins owed come back", not s.haggle_on and int(s.current_quote()["haggle_off"]) == 0
				and int(s.current_quote()["due"]) > 0 and s.ambush_left() == int(_st["ambush"]) and s.record.haggled.is_empty())
		"pay_2":
			var q: Dictionary = _st["quote"]
			_expect("haggle on again and deal: one ambush use given (%d -> %d), no coins, the figure goes" % [int(_st["ambush"]), s.ambush_left()],
				int(q["haggle_off"]) > 0 and s.ambush_left() == int(_st["ambush"]) - 1 and s.run.wallet.balance == int(_st["coins"])
				and s.record.haggled.has(String(_st["event"])) and s.run.board.get_item(int(_st["uid"])) == null)
		"reload":
			_expect("save and load: cards, slots, ransoms and haggles as they were", JSON.stringify(s.record.to_dict()) == String(_st["rec"]) and _has("x_reloaded")
				and s.ambush_left() == int(_st["ambush"]))
		"chapter":
			var before: Dictionary = _st["rec"]
			_expect("next chapter (constructed): chapter 2, cards and spent slots kept, nothing offered again",
				s.record.chapter == 2 and s.record.chosen == Array(before["chosen"]) and s.record.slots.size() == (before["slots"] as Array).size() and _has("x_chapter"))
		"slot_18":
			var st := s.slot_now()
			_expect("level 18 slot: every card this practice settles is taken, generic cards only",
				int(st["level"]) == 18 and not bool(st["open"]) and String(st["reason"]) == F.S_ALL_TAKEN and _w.card_keys.is_empty() and _has("p_all_taken"))
		"take_generic":
			var g: Array = _st["generic"]
			_expect("a generic card on the level 18 slot through the real pick", s.record.slots.size() == 3 and not bool(s.record.slots[2]["card"])
				and String(s.record.slots[2]["took"]) == String(g[0]) and s.record.chosen.size() == 2)
		"refuse":
			_expect("fur on the tray, haggle on, then refused: the fur stays in the bag, no coins, no ambush spent, not a deal",
				s.run.board.get_item(int(_st["uid"])) != null and s.run.wallet.balance == int(_st["coins"]) and s.ambush_left() == int(_st["ambush"])
				and s.record.paid.size() == 2 and not s.record.haggled.has(String(_st["event"])) and s.event.is_empty() and _has("l_refused"))
		"close":
			_expect("closing drops the copy and the record", _w.is_closed() and s.is_closed() and s.run == null)
#endregion


#region table
static func table_md(src: RunState) -> String:
	var lv := LevelModule.of(src)
	var goods := ", ".join(PackedStringArray(src.board.items().map(func(inst: ItemInstance) -> String:
		return "`%s`%s %d" % [inst.def.id, "（碎）" if inst.is_broken() else "", src.events.ransom_value_of(inst)])))
	var lines: Array[String] = ["# P07-1T 无信者安德烈乌斯的专属质变牌 · 演练记录", "",
		"由 `tools/p07/p07_faithless_choice.gd -- --table=<out.md>` 生成。求饶按任务卡 12-16 改版（谈判按件抵价、讨个价交偷袭），旧版层数折扣在文末留作历史对照。", "",
		"**真实部分**：自由模式章节的真实新局（种子 %d，真实的安德烈乌斯、牌表、buff 和偷袭次数），站在第一个出生点，不奉神；选牌、普通牌、通用回退、跳过都走真实 `LevelModule`；求饶开价和合并走真实 `NodeEvents._offer_ransom` / `ransom_price`，物品估价走真实 `ransom_value_of`（局内售价，碎了打折），付钱走真实 `pay_ransom(coins, given)`，不求饶走真实 `refuse_ransom`；存读走 `RunSave`。" % src.run_seed,
		"**构造部分**：带 %d 金和三件货出发（包里：%s）；「明确无信」由演练给定（局里只有「没选神」一个字段）；不欠选牌时直接把经验设到下一级，路上的普通牌和开局质变位都拿第一张；专属牌占位时直接把质变位记为用掉；每次求饶是在第一个普通战点上构造的一场败仗，合并报价是同一点再输一场；付钱前把真实开价减去两张牌抵掉的部分；讨个价成交后只把偷袭次数减一（不触发偷袭）；换章是存档往返加章号。" % [FUNDS, goods],
		"质变位在 %s 级（开局那一位不给专属牌），每次摆 %d 张通用牌，都是运行时读的。" % [str(lv.rules().qual_levels), lv.rules().choices]]
	lines.append("")
	lines.append("## 三条路径")
	var paths := [["被动先：6 级谈判、12 级讨个价、18 级通用", ["01P2", "01S2", "g"], [false, true, true]],
		["特殊先：6 级讨个价、12 级谈判、18 级通用", ["01S2", "01P2", "g"], [true, true, true]],
		["只取通用：6、12、18 级都拿通用", ["g", "g", "g"], [true, true, true]]]
	for p in paths:
		var got := path(src, p[1], p[2])
		var s: F = got["session"]
		lines.append("")
		lines.append("### " + String(p[0]))
		lines.append("")
		lines.append("每位之后一场求饶，托盘依次放碎水晶、陶俑、毛皮各一件；讨个价一栏是这一场有没有开。")
		lines.append("")
		lines.append("| 质变位 | 给专属牌 | 通用回退（真实发的） | 选了 | 求饶 | 原总报价 | 托盘 | 谈判多抵 | 讨个价抵 | 补金 | 多出 | 偷袭余 | 钱包 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row in got["rows"]:
			var q: Dictionary = row["quote"]
			lines.append("| %d | %s | `%s` | `%s` | %s | %d | %s | %d | %d | %d | %d | %d | %d |" % [int(row["slot"]), "是" if bool(row["open"]) else "否",
				", ".join(PackedStringArray(row["generic"])), row["took"], row["event"], int(q.get("price", 0)), str(row.get("tray", [])),
				int(q.get("neg_extra", 0)), int(q.get("haggle_off", 0)), int(q.get("due", 0)), int(q.get("over", 0)), int(row["ambush"]), int(row["wallet"])])
		lines.append("")
		lines.append("记录：%s" % JSON.stringify(s.record.to_dict()))
		s.close()
	lines.append("")
	lines.append("## 四种用法")
	lines.append("")
	lines.append("任务卡的手算样例（纯规则，原总报价 100，托盘一件原估价 40）：")
	lines.append("")
	lines.append("| 不用牌 | 只有谈判 | 只有讨个价 | 两张都用 |")
	lines.append("|---|---|---|---|")
	var ways: Array = []
	for pair in [[false, false], [true, false], [false, true], [true, true]]:
		ways.append(_way(F.offer_quote(100, [40], pair[0], pair[1])))
	lines.append("| %s |" % " | ".join(PackedStringArray(ways)))
	lines.append("")
	var one := F.new(src)
	one.start()
	one.open_event()
	var base := int(one.event["base"])
	lines.append("真实开价（第一个普通战点，原总报价 %d 金）上换不同的托盘：" % base)
	lines.append("")
	lines.append("| 托盘 | 不用牌 | 只有谈判 | 只有讨个价 | 两张都用 |")
	lines.append("|---|---|---|---|---|")
	var crystal := good_uid(one.run, GOODS[0][0])
	var figure := good_uid(one.run, GOODS[1][0])
	var fur := good_uid(one.run, GOODS[2][0])
	for pick in [[], [crystal], [figure], [figure, fur], [crystal, figure, fur]]:
		one.tray.clear()
		for uid in pick:
			one.put(int(uid))
		var w := one.compare()
		lines.append("| %s | %s |" % [str(one.tray_values()) if not pick.is_empty() else "空", " | ".join(PackedStringArray(w.map(func(q): return _way(q))))])
	one.close()
	lines.append("")
	lines.append("每格写「补几金」，括号里是谈判多抵 / 讨个价抵；多出的不找零。")
	lines.append("")
	lines.append("## 反例与边界")
	lines.append("")
	lines.append_array(_counters(src))
	lines.append("")
	lines.append("## 八张牌")
	lines.append("")
	lines.append("| 编号 | 类别 | 应测 | 可演练 | 只读 | 隐藏 | 未测 |")
	lines.append("|---|---|---|---|---|---|---|")
	for cid in F.card_ids():
		var play := F.wired(cid)
		lines.append("| %s | %s | 是 | %s | %s | 安德烈乌斯不隐藏；没有所需系统的角色隐藏 | %s |" % [cid, "局内被动" if F.kind_of(cid) == F.PASSIVE else "事件特殊",
			"是" if play else "否", "否" if play else "是（仅看规则，不能选）", "真实求饶屏和实局（只验演练里的天平）" if play else "效果本身（未接）"])
	lines.append("")
	lines.append("## 历史对照：12-15 版层数折扣（不再用）")
	lines.append("")
	lines.append("原价 %d：谈判每层 8%%、最多 3 层；讨个价 15%%、最低 1 金；取高不相加。" % base)
	lines.append("")
	lines.append("| 谈判层数 | 不用牌 | 只有谈判 | 只有讨个价 | 两张都有 |")
	lines.append("|---|---|---|---|---|")
	for n in range(0, F.OLD_NEG_MAX + 1):
		lines.append("| %d | %d | %d | %d | %d |" % [n, int(F.layer_quote(base, 0, false)["pay"]), int(F.layer_quote(base, n, false)["pay"]),
			int(F.layer_quote(base, 0, true)["pay"]), int(F.layer_quote(base, n, true)["pay"])])
	return "\n".join(lines) + "\n"


static func _way(q: Dictionary) -> String:
	var parts: Array[String] = []
	if int(q["neg_extra"]) > 0:
		parts.append("谈判 +%d" % int(q["neg_extra"]))
	if int(q["haggle_off"]) > 0:
		parts.append("讨价 %d" % int(q["haggle_off"]))
	return "%d%s%s" % [int(q["due"]), "（%s）" % "，".join(parts) if not parts.is_empty() else "", "，多 %d" % int(q["over"]) if int(q["over"]) > 0 else ""]


## Both cards on a fresh session up to the level 12 slot, a ransom open
static func _both(src: RunState) -> F:
	var s := F.new(src)
	s.start()
	s.advance()
	s.take_card(F.NEG)
	s.advance()
	s.take_card(F.HAGGLE)
	s.open_event()
	return s


static func _counters(src: RunState) -> Array[String]:
	var out: Array[String] = []
	var crystal_id: StringName = GOODS[0][0]
	# duplicate payment callback
	var s := _both(src)
	var coins := s.run.wallet.balance
	var first := s.pay()
	var again := s.run.events.pay_ransom(int(first["quote"]["due"]))
	var again2 := s.pay()
	out.append("- 同一事件重复支付：第一次补 %d 金；再调一次真实付款回「%s」，再按付钱回 `%s`；钱包 %d → %d，只记 %d 场。" % [int(first["quote"]["due"]), again,
		again2["reason"], coins, s.run.wallet.balance, s.record.paid.size()])
	# not accepted
	s.open_event()
	var fur := good_uid(s.run, GOODS[2][0])
	s.put(fur)
	var on := s.set_haggle(true)
	var before := s.run.wallet.balance
	var amb := s.ambush_left()
	s.refuse()
	out.append("- 未成交（托盘放毛皮、讨个价开着%s，再不求饶）：毛皮%s，钱包 %d → %d，偷袭 %d → %d，成交记录仍 %d 场。" % ["" if on == "" else "（%s）" % on,
		"还在包里" if s.run.board.get_item(fur) != null else "不见了", before, s.run.wallet.balance, amb, s.ambush_left(), s.record.paid.size()])
	# restore mid event
	s.open_event()
	s.put(fur)
	s.set_haggle(true)
	var e := String(s.event["id"])
	var q0 := s.current_quote()
	var t := F.new(src)
	t.load_save(s.save())
	out.append("- 求饶等待中存读（托盘有毛皮、讨个价开着）：读回后同一事件 `%s` %s，托盘 %s → %s，补 %d → %d 金，讨个价%s。" % [e,
		"还在" if String(t.event.get("id", "")) == e else "不见了", str(s.tray_values()), str(t.tray_values()), int(q0["due"]), int(t.current_quote().get("due", -1)),
		"仍开着" if t.haggle_on else "关了"])
	t.close()
	s.close()
	# same value, broken value, cap
	var same := F.offer_quote(100, [18, 18], true, false)
	out.append("- 同价多件（纯规则，原总报价 100，托盘两件都 18）：谈判只给一件多抵 %d，补 %d。" % [int(same["neg_extra"]), int(same["due"])])
	var b := F.new(src)
	b.start()
	var crystal := b.run.board.get_item(good_uid(b.run, crystal_id))
	var broken_v := b.run.events.ransom_value_of(crystal)
	crystal.state.erase(WearProfile.CHARGES_KEY)
	var whole_v := b.run.events.ransom_value_of(crystal)
	crystal.state[WearProfile.CHARGES_KEY] = 0
	out.append("- 碎损估值：碎水晶按真实估价 %d（完好时 %d），谈判按碎后的 %d 多抵 %d。" % [broken_v, whole_v, broken_v, int(F.offer_quote(30, [broken_v], true, false)["neg_extra"])])
	b.close()
	var cap := F.offer_quote(30, [18], true, false)
	out.append("- 抵价上限：原总报价 30、托盘陶俑 18，一半是 9，封顶 30 的 25%% = %d，实际多抵 %d。" % [floori(30 / 4.0), int(cap["neg_extra"])])
	# merged quote
	var m := _both(src)
	var one_price := int(m.event["base"])
	m.add_loss()
	m.set_haggle(true)
	var mq := m.current_quote()
	out.append("- 合并报价（构造：同一点再输一场，真实开价相加）：%d → %d（%d 笔）；讨个价按合并后的总价抵 %d，谈判上限也按总价（%d）。" % [one_price, int(m.event["base"]),
		int(m.event["parts"]), int(mq["haggle_off"]), floori(int(m.event["base"]) / 4.0)])
	m.close()
	# no ambush left / short / over
	var n := _both(src)
	n.run.skills.uses_left[String(F.AMBUSH)] = 0
	var hw := n.haggle_why()
	n.refuse()
	n.advance()
	var row_why := ""
	for r in n.card_rows():
		if String(r["id"]) == "01S1":
			row_why = String(r["why"])
	out.append("- 无剩余偷袭（构造：次数设 0）：讨个价 `%s`，不能开；只看规则的抢先一步写 `%s`。" % [hw, row_why])
	n.close()
	var sh := _both(src)
	var all := sh.run.wallet.balance
	sh.run.wallet.spend(all, &"probe")
	sh.set_haggle(false)
	var short := sh.pay()
	out.append("- 钱不够（构造：钱包清空）：付钱回 `%s`，求饶还在（%s），偷袭 %d 次没动。" % [short["reason"], "在" if not sh.event.is_empty() else "不在", sh.ambush_left()])
	sh.close()
	var sale := F.new(src)
	sale.start()
	var fig := sale.run.board.get_item(good_uid(sale.run, GOODS[1][0]))
	var price0 := ShopSession.sell_price_for(fig.def, fig, sale.run.events.economy)
	out.append("- 售价不变：陶俑的局内售价 %d，谈判只在天平上多算，不改售价（%d）。" % [price0, sale.run.events.ransom_value_of(fig)])
	sale.close()
	# skip: no compensation
	var k := F.new(src)
	k.start()
	k.advance()
	var no_skip := String(k.skip_slot()["reason"])
	k.run.faith_skips = 1
	k.skip_slot()
	k.advance()
	var at12 := [String(k.take_card(F.NEG)["reason"]), String(k.take_card(F.HAGGLE)["reason"])]
	out.append("- 跳过：样例没有跳过次数，真实跳过回 `%s`；构造一次跳过后 6 级那一位用掉、什么也没拿；12 级选谈判 `%s`、再选讨个价 `%s`（不补偿）。" % [no_skip,
		at12[0] if at12[0] != "" else "ok", at12[1]])
	k.close()
	# no open card left / full
	var full := F.new(src)
	full.start()
	full.record.chosen.assign(["01P1", "01P3", "01P4", "01S1", "01S3"])
	full.advance()
	out.append("- 无专属可选（构造：记录里已有 5 张）：6 级质变位 `%s`，只给通用牌 %d 张。" % [full.slot_now()["reason"], full.generic_ids().size()])
	full.close()
	# other character
	var mk := make_sample(&"marcus")
	if mk != null:
		var o := F.new(mk)
		o.start()
		o.advance()
		var hidden := o.card_rows().filter(func(r): return String(r["state"]) == F.C_HIDDEN).size()
		out.append("- 其他角色（马库斯）：`%s`，6 级质变位只给通用牌，八张里隐藏 %d 张。" % [o.faithless(), hidden])
		o.close()
		mk.dispose()
	# abnormal qual: the opening slot, a faith-change repick
	var a := F.new(src)
	a.start()
	var opening := a.slot_now()
	LevelModule.of(a.run).god_state[LevelModule.REPICK_BASE] = 1
	var rep := F.pick_kind(a.practice_level())
	out.append("- 非正常质变：开局质变位 `%s`；构造一次改信补选 `%s`；都不给专属牌。" % [opening["kind"], rep["kind"]])
	a.close()
	# undeclared / faith / suspended
	var u := F.new(src, false)
	u.start()
	u.advance()
	out.append("- 没有明确选择无信（演练不给定）：`%s`，6 级质变位只给通用牌。" % u.slot_now()["reason"])
	u.close()
	var g := F.new(src)
	g.start()
	g.run.selected_faith = &"earth"
	out.append("- 选了神（构造：直接写上大地，不走神坛）：`%s`。" % g.faithless())
	g.run.selected_faith = &""
	g.advance()
	g.take_card(F.NEG)
	g.set_suspended(true)
	g.open_event()
	g.put(good_uid(g.run, GOODS[1][0]))
	var paused_q := g.current_quote()
	g.refuse()
	g.set_suspended(false)
	g.advance()
	out.append("- 暂停与恢复（构造的改信对照）：暂停时托盘放陶俑，谈判多抵 %d、补 %d；恢复后 12 级质变位照常（%s），6 级那一位没有再给（已用 %s）。" % [int(paused_q["neg_extra"]),
		int(paused_q["due"]), "开着" if bool(g.slot_now()["open"]) else "关着", str(g.record.slots.map(func(x): return int(x["level"])))])
	out.append("- 改信：`%s`（正式无信者现在不能改信）。" % g.convert_to(&"earth")["reason"])
	g.close()
	return out
#endregion
