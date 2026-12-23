## P07-L1-06 万神院免费演练目录 · 核心（[P07PantheonPlay]）：候选开关关着不给目录；开着按顺序列大地 / 狩猎 / 日神 / 无信者；
## 缺件的身份不列；标签只读账号（狩猎按本档资格（裁定 B）、日神 / 大地可出征，发现与偏好照账号）；无信者样本不碰账号、
## 物品编号原样还回、两次一样
extends RefCounted


static func _flow() -> GameFlow:
	var db := ItemDatabase.new()
	db.load_dir()
	var en := EnemyDatabase.new()
	en.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var f := GameFlow.new(db, en, sets, MetaState.new(GameFlow.load_meta_rules()))
	f.faith_defs = FaithDef.load_all()
	f.characters = GameFlow.load_characters()
	return f


static func _ids(f: GameFlow) -> Array:
	return P07PantheonPlay.rows(f).map(func(r: Dictionary) -> StringName: return r["id"])


static func _row(f: GameFlow, id: StringName) -> Dictionary:
	for r in P07PantheonPlay.rows(f):
		if r["id"] == id:
			return r
	return {}


static func run_directory(t: TestCase) -> void:
	t.begin("P07-L1-06 · 目录：开关关着不给；开着五行按顺序；缺件不列；只读账号")
	var f := _flow()
	t.check(not f.settings.earth_trial and not P07PantheonPlay.open(f), "候选开关默认关：没有目录")
	f.settings.earth_trial = true
	f.settings.p07_faith_runs = true
	f.settings.p07_battle_coins = true
	f.settings.p07_encounter = true
	t.check(P07PantheonPlay.open(f), "开着：有目录")
	t.eq(_ids(f), [&"earth", &"hunt", &"sun", &"faithless", &"opener"], "五行按顺序（无信者两行：门道、先手与假退）")
	var before := JSON.stringify(f.meta.to_dict())
	var hunt := _row(f, &"hunt")
	t.eq(hunt.get("tags", []), [P07PantheonPlay.TAG_LIVE], "狩猎：本档开关开着、定义在 = 可出征（裁定 B，按本档资格；没发现不写发现）")
	f.meta.hunt_share = {"discovered": true, "prefer": true}
	t.eq(_row(f, &"hunt").get("tags", []), [P07PantheonPlay.TAG_LIVE, P07PantheonPlay.TAG_FOUND, P07PantheonPlay.TAG_USED], "狩猎发现与偏好照账号写")
	f.meta.hunt_share = {}
	t.eq(_row(f, &"sun").get("tags", []), [P07PantheonPlay.TAG_LIVE], "日神：可出征，没发现不写发现")
	t.eq(_row(f, &"earth").get("tags", []), [P07PantheonPlay.TAG_LIVE], "大地：可出征，没发现不写发现")
	t.eq(_row(f, &"faithless").get("tags", []), [P07PantheonPlay.TAG_ROLE], "无信者：角色演练，不是神")
	t.eq(_row(f, &"faithless").get("name", ""), UiText.t("pantheon.humanist"), "无信者那一行用万神院的「无信者」")
	t.eq([_row(f, &"opener").get("tags", []), _row(f, &"opener").get("name", "")], [[P07PantheonPlay.TAG_ROLE], UiText.t("pantheon.humanist")], "先手与假退：也是无信者的角色演练")
	t.check(_row(f, &"opener").get("line", "") != _row(f, &"faithless").get("line", ""), "无信者两行各写各的演练")
	t.eq(_row(f, &"sun").get("name", ""), Names.of(f.faith_defs[&"sun"]), "神那一行用神的名字")
	f.meta.sun_share = {"discovered": true, "prefer": true}
	f.meta.earth_share = {"discovered": true, "prefer": false}
	t.eq([_row(f, &"sun").get("tags", []), _row(f, &"earth").get("tags", [])],
		[[P07PantheonPlay.TAG_LIVE, P07PantheonPlay.TAG_FOUND, P07PantheonPlay.TAG_USED], [P07PantheonPlay.TAG_LIVE, P07PantheonPlay.TAG_FOUND]],
		"账号发现、选用照实写（大地没开选用就不写）")
	f.meta.sun_share = {}
	f.meta.earth_share = {}
	t.eq(JSON.stringify(f.meta.to_dict()), before, "列目录不写账号")
	# 缺件：没有神的定义 → 狩猎、日神不列；没有安德烈乌斯 → 无信者不列；没有盾 → 大地不列
	var keep_defs := f.faith_defs
	f.faith_defs = {}
	t.eq(_ids(f), [&"earth", &"faithless", &"opener"], "没有神的定义：狩猎、日神不列")
	f.faith_defs = keep_defs
	var keep_chars := f.characters
	f.characters = [] as Array[CharacterDef]
	t.eq(_ids(f), [&"earth", &"hunt", &"sun"], "没有安德烈乌斯：无信者两行都不列")
	f.characters = keep_chars
	var keep_items := f.items
	f.items = ItemDatabase.new()
	t.eq(_ids(f), [&"hunt", &"sun", &"opener"], "物品表空：大地与无信者门道不列（先手演练自带样本，照列）")
	f.items = keep_items
	f.faith_defs = {}
	f.characters = [] as Array[CharacterDef]
	f.items = ItemDatabase.new()
	t.check(not P07PantheonPlay.open(f), "一个都演练不了：开关开着也没有目录")


static func run_faithless_sample(t: TestCase) -> void:
	t.begin("P07-L1-06 · 无信者样本：新开一局不奉神、带 300 金与三件货；不碰账号；物品编号还回；两次一样")
	var f := _flow()
	var before := JSON.stringify(f.meta.to_dict())
	var uid0 := ItemInstance._next_uid
	var a := P07PantheonPlay.faithless_sample(f)
	t.not_null(a, "开出样本")
	if a == null:
		return
	t.eq([String(a.selected_faith), a.character.id if a.character != null else &""], ["", &"andreus"], "不奉神、是安德烈乌斯")
	var ids: Array = a.board.items().map(func(inst: ItemInstance) -> StringName: return inst.def.id)
	for g in P07PantheonPlay.SAMPLE_GOODS:
		t.check(ids.has(g[0]), "背包里有 %s" % g[0])
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器原样还回")
	t.eq(JSON.stringify(f.meta.to_dict()), before, "账号不动")
	var b := P07PantheonPlay.faithless_sample(f)
	var sig := func(r: RunState) -> Array:
		return r.board.items().map(func(inst: ItemInstance) -> String: return "%s@%s" % [inst.def.id, inst.origin])
	t.eq(sig.call(b), sig.call(a), "第二次开一样的样本")
	t.check(a != b, "每次是新的一份（演练之间不共用）")
	var keep := f.characters
	f.characters = [] as Array[CharacterDef]
	t.check(P07PantheonPlay.faithless_sample(f) == null, "没有安德烈乌斯：不开样本")
	f.characters = keep
