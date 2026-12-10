## 双持（作者 2026-11-28「双刀应该默认攻击两次」）：双持武器一次出手本来就打两下；
## 悬浮窗写成「攻击 2 次，每次造成 X 点」，战斗里同一件同一刻的第二下晚一点出字
extends RefCounted


static func _plain(db: ItemDatabase, id: StringName) -> String:
	return Glossary.strip_bbcode(String(ItemTooltip.describe_full(ItemInstance.create(db.get_def(id)))["text"]))


static func run_tooltip(t: TestCase) -> void:
	t.begin("双持 · 悬浮窗：双持写「每下 × 2」（417：战斗小节）；每下都有的附带跟在后面，一轮一次的并进「出手时」（455）；单下武器不变")
	var db := ItemDatabase.new()
	db.load_dir()
	# 417：武器句换成「战斗」小节 —— 双持的伤害写「每下 × 2」
	var re := RegEx.create_from_string("伤害[0-9.]+ × 2")
	for id in [&"twin_blades", &"twin_axes", &"steel_twin_blades", &"bonefang_twin_blades", &"viper_twin_stingers"]:
		var text := _plain(db, id)
		t.check(re.search(text) != null, "%s：%s" % [id, text])
	t.check(_plain(db, &"bonefang_twin_blades").contains("伤害8.4 × 2") and _plain(db, &"bonefang_twin_blades").contains("施加1 层"), "骨牙双刀：每下各施加 1 层流血")
	t.check(_plain(db, &"steel_twin_blades").contains("其中真实伤害2"), "钢双刀：真实伤害也按每下写")
	var hooks := _plain(db, &"flaying_hooks")
	t.check(hooks.contains("[出手时] 施加 1 层【易伤】") and not hooks.contains("每轮"), "剥皮双钩：易伤一轮只一次，按 455 写「施加 N 层【X】」（%s）" % hooks)
	t.check(_plain(db, &"veteran_twin_blades").contains("[出手时] 获得 1 层【加速】"), "百战双刃：给自己的写「获得 N 层【X】」")
	t.check(_plain(db, &"knight_plate").contains("耐力回复 −2") and not _plain(db, &"knight_plate").contains(" -2"), "负数用「−」不用连字符")
	var sword := _plain(db, &"shortsword")
	t.check(not sword.contains("× 2") and sword.contains("每秒伤害"), "单下武器照旧（%s）" % sword)
	t.eq(ItemTooltip.strikes_of(null), 0, "空规则 = 0 下")


static func _hit(side: int, uid: int, time: int) -> BattleEvent:
	var e := BattleEvent.new()
	e.name = BattleEvent.DAMAGE
	e.side = side
	e.time = time
	e.payload = {"uid": uid, "amount": -5}
	return e


static func run_stagger(t: TestCase) -> void:
	t.begin("双持 · 战斗画面：同一件同一刻的第 2 下晚一点出字（随倍速缩短、有下限）；别的道具、别的时刻、流血（无来源）不错开")
	var view := BattleView.new()
	t.eq(view._hit_index(_hit(1, 7, 100)), 0, "第一下不等")
	t.eq(view._hit_index(_hit(1, 7, 100)), 1, "同一件同一刻：第二下")
	t.eq(view._hit_index(_hit(1, 8, 100)), 0, "换一件道具：重新数")
	t.eq(view._hit_index(_hit(1, 8, 200)), 0, "换一刻：重新数")
	t.eq(view._hit_index(_hit(1, 0, 200)), 0, "无来源（流血 / 反应）不错开")
	t.eq(view.hit_delay(0), 0.0, "第一下 0 秒")
	t.check(is_equal_approx(view.hit_delay(1), BattleView.HIT_STAGGER_SEC), "1 倍速：第二下晚 %s 秒" % BattleView.HIT_STAGGER_SEC)
	view._speed_idx = BattleView.SPEEDS.find(4.0)
	t.check(view.hit_delay(1) >= BattleView.HIT_STAGGER_MIN_SEC and view.hit_delay(1) < BattleView.HIT_STAGGER_SEC, "4 倍速：更短但不低于下限")
	view.free()
