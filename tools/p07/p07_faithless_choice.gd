## P07-1T the faithless Andreus picks character cards at his qual slots (practice only, nothing is saved):
##     godot --path . --script res://tools/p07/p07_faithless_choice.gd                 <- open the practice, click by hand
##     godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --replay [--lang=zh|en]
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_faithless_choice.gd -- --replay --shot=<dir> [--lang=zh|en]
##     godot --headless --path . --script res://tools/p07/p07_faithless_choice.gd -- --table[=<out.md>]   (bare: printed)
## The sample: a real new run (free mode chapter, the real Andreus, real card table and buffs, seed [constant SEED_RUN]),
## stood on its first spawn point, no god chosen, carrying [constant FUNDS] coins (constructed). The practice is told the
## faithless choice is explicit (the run's own field cannot tell). Text size: PACKSDC_TEXT_SIZE=small|medium|large.
## Replay ends by checking the sample run, the item uid counter, the global random stream and user:// are untouched.
extends CliTool

const J := preload("res://tools/p07/earth_convert.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const SEED_RUN := 7
const FUNDS := 300
const STEPS: Array[String] = ["open", "slot_6", "preview", "cancel", "take_neg", "ransom_1", "pay_1", "slot_12", "take_haggle",
	"ransom_2", "haggle_on", "pay_2", "ransom_3", "haggle_cross", "pay_3", "reload", "chapter", "slot_18", "take_generic",
	"ransom_4", "refuse", "close"]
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
## A real new run of [param char_id] with no god (null when no run starts); the caller disposes it
static func make_sample(char_id: StringName = F.CHAR, funds: int = FUNDS) -> RunState:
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
	ItemInstance._next_uid = saved
	if made == null:
		return null
	made.faith_defs = FaithDef.load_all()
	if made.phase == RunState.Phase.PICK_SPAWN and not made.map.entry_ids.is_empty():
		made.pick_spawn(made.map.entry_ids[0])
	made.choose_starting_faith(&"")
	return made


static func sample_sig(r: RunState) -> String:
	return JSON.stringify([LevelModule.of(r).to_dict(), r.rng.to_dict(), r.run_seed, r.selected_faith, r.wallet.balance,
		r.events.pending_ransom, r.vitality.current, r.vitality.maximum])


## One whole path on a fresh session: at the qual slots 6, 12, 18 take [param picks] in order ("g" = the first
## generic card, else a card id), one ransom after each slot paid with the haggle when [param haggle] says so.
## Returns {session, rows: [{slot, took, event, quote, layers_after, paid}]}; the caller closes the session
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
		var ev: Dictionary = s.open_event()
		var row := {"slot": int(st["level"]), "open": bool(st["open"]), "generic": generic, "took": took, "event": "", "quote": {}, "layers_before": s.layers()}
		if String(ev["reason"]) == "":
			row["event"] = String(s.event["id"])
			if i < haggle.size() and bool(haggle[i]):
				s.set_haggle(true)
			var paid := s.pay()
			row["quote"] = paid.get("quote", {})
			row["paid"] = String(paid["reason"]) == ""
		row["layers_after"] = s.layers()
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
		print("SAMPLE %s · seed %d · faith '%s' · level %d · coins %d · ambush %d" % [_src.character_id, _src.run_seed, _src.selected_faith,
			LevelModule.of(_src).level(), _src.wallet.balance, _src.skills.uses_of(&"ambush")])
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
	_expect("sample untouched (level, random stream, seed, faith, coins, ransom, Vitality)", sample_sig(_src) == _snap)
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
	match step:
		"slot_6", "slot_12", "slot_18":
			_st["coins"] = s.run.wallet.balance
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
		"ransom_1", "ransom_2", "ransom_3", "ransom_4":
			_st["coins"] = s.run.wallet.balance
			_st["paid"] = s.record.paid.size()
			_w.event_key.pressed.emit()
		"haggle_on", "haggle_cross":
			_w.haggle_key.pressed.emit()
		"pay_1", "pay_2", "pay_3":
			_st["quote"] = s.current_quote()
			_st["event"] = String(s.event["id"])
			_w.pay_key.pressed.emit()
		"refuse":
			_st["coins"] = s.run.wallet.balance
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
			_expect("click Negotiation: what it gives now (0 accepted ransoms) and next; nothing spent",
				_w.selected == F.NEG and _has("v_next_neg") and JSON.stringify(_lv().to_dict()) == String(_st["sig"]) and s.record.chosen.is_empty())
		"cancel":
			_expect("cancel: the preview goes, the slot is still there", _w.selected == "" and _w.take_key == null and bool(s.slot_now()["open"])
				and JSON.stringify(_lv().to_dict()) == String(_st["sig"]))
		"take_neg":
			_expect("take Negotiation: the level 6 slot is spent on it, the generic cards go",
				s.record.chosen == ["01P2"] and s.record.slots.size() == 1 and int(s.record.slots[0]["level"]) == 6 and _lv().pending() == 0
				and _lv().qual_done == 2)
		"ransom_1", "ransom_2", "ransom_3":
			_expect("a ransom (constructed lost fight, the real offer): price shown with the four ways to pay",
				not s.event.is_empty() and int(s.event["base"]) > 0 and _has("e_head") and _has("w_none") and _has("w_both") and _w.pay_key != null)
		"pay_1":
			var q: Dictionary = _st["quote"]
			_expect("pay at the original price (no layer yet: this payment only counts for later ones)",
				int(q["pay"]) == int(q["base"]) and s.run.wallet.balance == int(_st["coins"]) - int(q["pay"]) and s.record.paid.size() == 1 and s.layers() == 1)
		"slot_12":
			_expect("normal picks on the way as usual, next qual slot level 12, Haggle open, Negotiation taken",
				int(s.slot_now()["level"]) == 12 and bool(s.slot_now()["open"]) and _w.card_keys.has(F.HAGGLE) and not _w.card_keys.has(F.NEG) and _has("s_taken"))
		"take_haggle":
			_expect("take Haggle on the level 12 slot (two slots, two cards)", s.record.chosen == ["01P2", "01S2"] and s.record.slots.size() == 2)
		"haggle_on":
			var q := s.current_quote()
			_expect("haggle on: 15% beats Negotiation's 8% (1 layer), the higher one is used, not both",
				s.haggle_on and String(q["used"]) == F.Q_HAGGLE and int(q["neg_pct"]) == 8 and int(q["haggle_pct"]) == 15
				and int(q["pay"]) == int(q["base"]) - floori(float(int(q["base"]) * 15) / 100.0))
		"pay_2":
			var q: Dictionary = _st["quote"]
			_expect("paid with Haggle: spent on this fight only, Negotiation 2 layers from now",
				String(q["used"]) == F.Q_HAGGLE and s.record.haggled.has(String(_st["event"])) and s.layers() == 2)
		"haggle_cross":
			var q := s.current_quote()
			_expect("Negotiation 2 layers (16%) beats Haggle (15%): Negotiation is used", String(q["used"]) == F.Q_NEG and int(q["neg_pct"]) == 16)
		"pay_3":
			_expect("paid by Negotiation: Haggle not spent on this fight, 3 layers (the most)",
				not s.record.haggled.has(String(_st["event"])) and s.layers() == 3)
		"reload":
			_expect("save and load: cards, slots, ransoms and haggles as they were", JSON.stringify(s.record.to_dict()) == String(_st["rec"]) and _has("x_reloaded"))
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
		"ransom_4":
			_expect("another ransom: Negotiation 3 layers (24%)", String(s.current_quote()["used"]) == F.Q_NEG and int(s.current_quote()["neg_pct"]) == 24)
		"refuse":
			_expect("refused: no coins paid, not counted, Haggle not spent", s.run.wallet.balance == int(_st["coins"]) and s.record.paid.size() == 3
				and not s.record.haggled.has(String(_st["event"])) and s.event.is_empty())
		"close":
			_expect("closing drops the copy and the record", _w.is_closed() and s.is_closed() and s.run == null)
#endregion


#region table
static func table_md(src: RunState) -> String:
	var lv := LevelModule.of(src)
	var lines: Array[String] = ["# P07-1T 无信者安德烈乌斯的专属质变牌 · 演练记录", "",
		"由 `tools/p07/p07_faithless_choice.gd -- --table=<out.md>` 生成。", "",
		"**真实部分**：自由模式章节的真实新局（种子 %d，真实的安德烈乌斯、牌表和 buff），站在第一个出生点，不奉神；选牌、普通牌、通用回退都走真实 `LevelModule`；求饶开价走真实 `NodeEvents._offer_ransom` / `ransom_price`，付钱走真实 `pay_ransom`，不求饶走真实 `refuse_ransom`；存读走 `RunSave`。" % src.run_seed,
		"**构造部分**：带 %d 金出发；「明确无信」由演练给定（局里只有「没选神」一个字段）；不欠选牌时直接把经验设到下一级，路上的普通牌和开局质变位都拿第一张；专属牌占位时直接把质变位记为用掉；每次求饶是在第一个普通战点上构造的一场败仗；按折扣付钱前把真实开价改成折后价；换章是存档往返加章号。" % FUNDS,
		"质变位在 %s 级（开局那一位不给专属牌），每次摆 %d 张通用牌，都是运行时读的。" % [str(lv.rules().qual_levels), lv.rules().choices]]
	lines.append("")
	lines.append("## 三条路径")
	var paths := [["被动先：6 级谈判、12 级讨个价、18 级通用", ["01P2", "01S2", "g"], [false, true, true]],
		["特殊先：6 级讨个价、12 级谈判、18 级通用", ["01S2", "01P2", "g"], [true, true, true]],
		["只取通用：6、12、18 级都拿通用", ["g", "g", "g"], [false, false, false]]]
	for p in paths:
		var got := path(src, p[1], p[2])
		var s: F = got["session"]
		lines.append("")
		lines.append("### " + String(p[0]))
		lines.append("")
		lines.append("| 质变位 | 给专属牌 | 通用回退（真实发的） | 选了 | 求饶 | 原价 | 谈判前层数 | 讨个价 | 采用 | 应付 | 付后层数 | 钱包 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
		for row in got["rows"]:
			var q: Dictionary = row["quote"]
			lines.append("| %d | %s | `%s` | `%s` | %s | %d | %d | %s | %s | %d | %d | %d |" % [int(row["slot"]), "是" if bool(row["open"]) else "否",
				", ".join(PackedStringArray(row["generic"])), row["took"], row["event"], int(q.get("base", 0)), int(row["layers_before"]),
				"%d%%" % int(q.get("haggle_pct", 0)) if int(q.get("haggle_pct", 0)) > 0 else "—", String(q.get("used", "")) if String(q.get("used", "")) != "" else "—",
				int(q.get("pay", 0)), int(row["layers_after"]), int(row["wallet"])])
		lines.append("")
		lines.append("记录：%s" % JSON.stringify(s.record.to_dict()))
		s.close()
	lines.append("")
	lines.append("## 同一笔开价的四种付法（原价取第一个普通战点的真实开价）")
	lines.append("")
	var one := F.new(src)
	one.start()
	one.open_event()
	var base := int(one.event["base"])
	lines.append("原价 %d 金。" % base)
	lines.append("")
	lines.append("| 谈判层数 | 不用牌 | 只有谈判 | 只有讨个价 | 两张都有（取高） |")
	lines.append("|---|---|---|---|---|")
	for n in range(0, F.NEG_MAX + 2):
		var w := one.compare(n)
		lines.append("| %d | %d | %d（-%d%%） | %d（-%d%%） | %d（按%s） |" % [n, int(w[0]["pay"]), int(w[1]["pay"]), int(w[1]["neg_pct"]), int(w[2]["pay"]), int(w[2]["haggle_pct"]),
			int(w[3]["pay"]), "谈判" if String(w[3]["used"]) == F.Q_NEG else "讨个价"])
	one.close()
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
			"是" if play else "否", "否" if play else "是（仅看规则，不能选）", "实战效果（只验报价）" if play else "效果本身（未接）"])
	return "\n".join(lines) + "\n"


static func _counters(src: RunState) -> Array[String]:
	var out: Array[String] = []
	# duplicate payment callback
	var s := F.new(src)
	s.start()
	s.advance()
	s.take_card(F.NEG)
	s.advance()
	s.take_card(F.HAGGLE)
	s.open_event()
	var coins := s.run.wallet.balance
	var first := s.pay()
	var again := s.run.events.pay_ransom(int(first["quote"]["pay"]))
	var again2 := s.pay()
	out.append("- 同一事件重复支付：第一次付 %d 金；再调一次真实付款回「%s」，再按付钱回 `%s`；钱包 %d → %d，只记 %d 场。" % [int(first["quote"]["pay"]), again,
		again2["reason"], coins, s.run.wallet.balance, s.record.paid.size()])
	# not accepted
	s.open_event()
	var before := s.run.wallet.balance
	var on := s.set_haggle(true)
	s.refuse()
	out.append("- 未成交（不求饶）：讨个价开着（`%s`）再不求饶，钱包 %d → %d，成交记录仍 %d 场，讨个价用掉 %d 次。" % [on if on != "" else "on", before, s.run.wallet.balance, s.record.paid.size(), s.record.haggled.size()])
	# restore mid event
	s.open_event()
	var e := String(s.event["id"])
	var q0 := s.current_quote()
	var t := F.new(src)
	t.load_save(s.save())
	out.append("- 求饶等待中存读：读回后同一事件 `%s` %s，开价 %d → %d，谈判层数 %d → %d。" % [e, "还在" if String(t.event.get("id", "")) == e else "不见了",
		int(q0["pay"]), int(t.current_quote().get("pay", -1)), s.layers(), t.layers()])
	t.close()
	# max layer
	for _k in 4:
		if s.event.is_empty():
			s.open_event()
		s.pay()
	out.append("- 最高层：成交 %d 场后谈判 %d 层（-%d%%），不再往上。" % [s.record.paid.size(), s.layers(), s.layers() * F.NEG_PCT])
	s.close()
	# discount cross and minimum
	out.append("- 折扣交叉：原价 30，谈判 1 层 + 讨个价 → %s；谈判 2 层 + 讨个价 → %s；从不相加。" % [_q(F.quote(30, 1, true)), _q(F.quote(30, 2, true))])
	out.append("- 最低费用：原价 1 金用讨个价 → 应付 %d；原价 0（免单）→ 讨个价不给（`%s`）。" % [int(F.quote(1, 0, true)["pay"]), F.H_FREE])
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
	var m := make_sample(&"marcus")
	if m != null:
		var o := F.new(m)
		o.start()
		o.advance()
		var hidden := o.card_rows().filter(func(r): return String(r["state"]) == F.C_HIDDEN).size()
		out.append("- 其他角色（马库斯）：`%s`，6 级质变位只给通用牌，八张里隐藏 %d 张。" % [o.faithless(), hidden])
		o.close()
		m.dispose()
	# abnormal qual: the opening slot, a faith-change repick
	var a := F.new(src)
	a.start()
	var opening := a.slot_now()
	LevelModule.of(a.run).god_state[LevelModule.REPICK_BASE] = 1
	var rep := F.pick_kind(a.practice_level())
	out.append("- 非正常质变：开局质变位 `%s`；构造一次改信补选 `%s`；都不给专属牌。" % [opening["kind"], rep["kind"]])
	a.close()
	# undeclared / lapsed / suspended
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
	g.open_event()
	g.pay()
	g.set_suspended(true)
	var paused_layers := g.layers()
	g.open_event()
	var paused_q := g.current_quote()
	g.pay()
	g.set_suspended(false)
	g.advance()
	out.append("- 暂停与恢复（构造的改信对照）：暂停时谈判层数 %d、这一场按原价 %d；暂停期间成交不计（记录 %d 场）；恢复后层数 %d；12 级质变位照常，6 级那一位没有再给（已用 %s）。" % [paused_layers,
		int(paused_q["pay"]), g.record.paid.size(), g.layers(), str(g.record.slots.map(func(x): return int(x["level"])))])
	out.append("- 改信：`%s`（正式无信者现在不能改信）。" % g.convert_to(&"earth")["reason"])
	g.close()
	return out


static func _q(q: Dictionary) -> String:
	return "应付 %d（按%s，-%d%%）" % [int(q["pay"]), "谈判" if String(q["used"]) == F.Q_NEG else "讨个价", int(q["neg_pct"]) if String(q["used"]) == F.Q_NEG else int(q["haggle_pct"])]
#endregion
