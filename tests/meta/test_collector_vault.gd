## VAULT-01 收藏家的营地宝库：二选一、换机会、三选一、保底、十连、待领、存读
extends RefCounted

const V := preload("res://core/meta/collector_vault.gd")
const Invest := preload("res://core/run/roles/collector_invest.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _reds(db: ItemDatabase, row: Array) -> int:
	return row.filter(func(id: String) -> bool: return int(db.get_def(StringName(id)).rarity) == V.RED).size()


static func run_closing(t: Variant) -> void:
	var v := V.new()
	v.value = 400
	t.eq(v.preview(6200), {"chances": 3, "left": 600}, "旧余 400 加 6,200")
	v.value = 1999
	t.eq(v.preview(1), {"chances": 1, "left": 0}, "旧余 1,999 加 1")
	v.value = 0
	t.check(not v.known() and not v.add_closing("a", 0, 0), "空柜不记")
	t.check(v.add_closing("a", 6200, 3100) and v.known(), "记一笔待选")
	t.check(not v.add_closing("a", 6200, 3100), "同一局不记两次")
	v.value = 400
	t.eq(v.settle_closing("x"), -1, "没有的去向不动")
	t.eq([v.settle_closing(V.PATH_VAULT), v.chances, v.value], [0, 3, 600], "入藏")
	t.eq(v.settle_closing(V.PATH_VAULT), -1, "选过就没了")
	v.add_closing("b", 6201, 3100)
	t.eq([v.settle_closing(V.PATH_AUCTION), v.chances, v.value], [3100, 3, 600], "拍卖：拿钱，累计和机会不动")


static func run_pool(t: Variant) -> void:
	var db := _db()
	for r in [V.GOLD, V.RED]:
		var ids := V.pool(db, r)
		t.check(ids.size() >= V.PICKS, "%d 档够抽" % r)
		for id in ids:
			var d := db.get_def(id)
			t.check(int(d.rarity) == r and not d.is_unique() and not d.is_no_random_source() and not d.is_bag and MetaState.keeps(d), "%s 能进宝库" % id)
	t.check(V.pool(db, V.RED).has(&"heart_of_guoguo") and V.pool(db, V.RED).has(&"bengshan_lesser"), "红档：珍宝和劣化红武")
	var w := func(id: StringName) -> float: return Invest.goods_weight(db.get_def(id), "", 1)
	t.check(is_equal_approx(w.call(&"heart_of_guoguo") * 50.0, w.call(&"guanri_lesser")), "2,000 和 100,000 差五十倍")


static func run_open(t: Variant) -> void:
	var db := _db()
	var v := V.new()
	v.seed_value = 7
	t.eq(v.why_not(db), "chances", "没次数")
	t.check(not v.open(db), "没次数开不了")
	v.chances = 2000
	var hits := 0
	var gap := 0
	var worst := 0
	for _i in 40:
		if not v.open(db, 50) or v.rows.size() != 50:
			t.check(false, "一批开五十次")
			return
		for row: Array in v.rows:
			var reds := _reds(db, row)
			if row.size() != 3 or row[0] == row[1] or row[1] == row[2] or row[0] == row[2] or reds > 1:
				t.check(false, "三件各不相同、至多一红：%s" % [row])
				return
			gap = 0 if reds == 1 else gap + 1
			hits += reds
			worst = maxi(worst, gap)
		v.rows.clear()
	t.check(worst <= V.PITY, "从没连着十次没有红色（最多 %d）" % worst)
	t.check(hits > 220 and hits < 280, "含保底约八分之一（%d / 2000）" % hits)
	t.eq(v.chances, 0, "一次扣一次机会")

	# 保底与十连共用一个计数：七次没红，十连里第三次之前必出
	var ten := V.new()
	ten.seed_value = 11
	ten.dry = 7
	ten.chances = 9
	t.check(not ten.open(db, 10), "不够十次开不了十连")
	t.eq([ten.chances, ten.rows.size()], [9, 0], "开不了就不扣")
	ten.chances = 12
	t.check(ten.open(db, 10), "十连")
	t.eq([ten.rows.size(), ten.chances, ten.opened], [10, 2, 10], "十行，扣十次")
	t.check(ten.rows.slice(0, 3).any(func(r: Array) -> bool: return _reds(db, r) == 1), "前三次里有红色")
	t.eq(ten.why_not(db), "rows", "没挑完不能再开")
	var one := V.new()
	one.seed_value = 11
	one.dry = 7
	one.chances = 12
	var rows: Array = []
	for _i in 10:
		one.open(db)
		rows.append(one.rows.pop_back())
	t.eq(rows, ten.rows, "十连和单开十次一样")
	t.eq(one.dry, ten.dry, "计数也一样")

	# 存读还是同一批；红档、金档缺货不扣
	var back: V = V.from_dict(JSON.parse_string(JSON.stringify(ten.to_dict())), db)
	t.eq(back.to_dict(), ten.to_dict(), "读档还是同一批")
	t.eq(V.from_dict(null, db).to_dict(), V.new().to_dict(), "老档从零开始")
	var bare := ItemDatabase.new()
	var poor := V.new()
	poor.chances = 3
	t.eq([poor.why_not(bare), poor.open(bare), poor.chances], ["gold", false, 3], "金色不够：说明、不扣")
	for id in V.pool(db, V.GOLD).slice(0, 3):
		bare.register(db.get_def(id))
	t.eq([poor.why_not(bare), poor.open(bare), poor.chances], ["red", false, 3], "红色缺货：不暗降，也不扣")


static func run_claim(t: Variant) -> void:
	var db := _db()
	var m := MetaState.new()
	var v := m.vault
	v.rows = [["emerald", "gilded_ring", "gold_torque"], ["blood_ruby", "gilded_ring", "emerald"]]
	t.check(v.claim(m, db, 0, 5) == null and v.claim(m, db, 9, 0) == null, "没有的选项领不了")
	var got: ItemInstance = v.claim(m, db, 0, 1)
	t.check(got != null and got.def.id == &"gilded_ring" and m.warehouse.has_item(got.uid), "挑的那件进了仓库")
	t.eq(v.rows.size(), 1, "那一行收走")
	var n := 0
	while n < 2000 and m.warehouse.try_add(ItemInstance.create(db.get_def(&"emerald"), 0), true):
		n += 1
	t.check(v.claim(m, db, 0, 1) == null, "仓库满了领不了")
	t.eq(v.rows.size(), 1, "留着待领")


## VAULT-02 委托寻珍
static func run_seek(t: Variant) -> void:
	var db := _db()
	var v := V.new()
	v.seed_value = 3
	v.dry = 6
	v.chances = 5
	var kinds := v.seek_kinds(db)
	t.check(not kinds.has("armor") and kinds.has("material"), "没有候选的大类不列（%s）" % [kinds.keys()])
	for k: String in kinds:
		t.check(int(kinds[k]["n"]) > 0, "%s 有候选" % k)
		for s: StringName in kinds[k]["subs"]:
			t.check(int(kinds[k]["subs"][s]) >= V.PICKS, "%s 够三种" % s)
			t.eq(v.seek_pool(db, k, s).size(), int(kinds[k]["subs"][s]), "数目对得上")
	t.check(not v.seek_pool(db, "trinket").has(&"gilded_ring"), "贵重品不算配件")
	t.check(v.seek(db, "material", &"beast_part"), "委托兽材")
	t.eq([v.chances, v.dry, v.opened, v.rows.size()], [3, 6, 0, 1], "扣两次，不动保底和平常的序号")
	t.check((v.rows[0] as Array).all(func(id: String) -> bool: return db.get_def(StringName(id)).has_tag(&"beast_part") and int(db.get_def(StringName(id)).rarity) == V.GOLD), "三件都是金色兽材")
	t.check(not v.seek(db, "trinket"), "没挑完不能再委托")
	t.eq((V.from_dict(JSON.parse_string(JSON.stringify(v.to_dict())), db) as V).to_dict(), v.to_dict(), "读档还是同一批")
	v.rows.clear()
	t.check(v.seek(db, "weapon"), "只有一两种也能委托")
	t.eq((v.rows[0] as Array).size(), mini(V.PICKS, int(kinds["weapon"]["n"])), "有几种给几件")
	v.rows.clear()
	t.eq([v.chances, v.seek(db, "material"), v.chances], [1, false, 1], "不够两次不扣")
	v.chances = 9
	t.eq([v.seek(db, "armor"), v.seek(db, "weapon", &"staff"), v.chances], [false, false, 9], "没列的类委托不了，不扣")


## VAULT-02 门槛：旧余数超过新门槛的换成机会，只换一次
static func run_threshold(t: Variant) -> void:
	var db := _db()
	var v: V = V.from_dict({"value": 2600, "chances": 1}, db, 2000)
	t.eq([v.value, v.chances], [600, 2], "旧余 2,600：一次机会，余 600")
	v = V.from_dict(v.to_dict(), db, 2000)
	t.eq([v.value, v.chances], [600, 2], "再读不再换")
	var m := MetaState.new(GameFlow.load_meta_rules())
	t.eq([m.vault.per_chance, m.rules.vault_per_chance], [2000, 2000], "门槛读局外规则")


## 2,000 价值入藏一次，挑最值钱的那件平均值多少；同样 2,000 拍卖得 1,000
static func run_worth(t: Variant) -> void:
	var db := _db()
	var v := V.new()
	v.seed_value = 5
	v.chances = 2000
	t.check(v.open(db, 2000), "开两千组")
	var sum := 0
	var gold := 0
	var golds := 0
	for row: Array in v.rows:
		var best := 0
		for id: String in row:
			best = maxi(best, ItemValue.of(db.get_def(StringName(id))))
		sum += best
		if _reds(db, row) == 0:
			gold += best
			golds += 1
	print("VAULT-02 两千组：最值钱一件平均 %.0f，没有红色的 %d 组平均 %.0f" % [sum / 2000.0, golds, float(gold) / golds])
	t.check(sum / 2000.0 < 2000.0, "平均不到交出去的价值")


static func run_flow(t: Variant) -> void:
	var flow := GameFlow.new()
	flow.items = _db()
	flow.meta = MetaState.new()
	flow.meta_path = "user://test_vault_meta.json"
	flow.save_path = "user://test_vault_run.json"
	flow.meta.vault.add_closing("r", 3800, 1900)
	t.check(flow.vault_listed(), "有往来就列出来")
	t.eq([flow.settle_closing(V.PATH_VAULT), flow.meta.vault.chances, flow.meta.vault.value], ["", 1, 1800], "入藏并存盘")
	var funds := flow.meta.funds
	t.check(flow.settle_closing(V.PATH_AUCTION) != "" and flow.meta.funds == funds, "没有待选，不发钱")
	t.eq(flow.open_vault(), "", "看货")
	var row: Array = (flow.meta.vault.rows[0] as Array).duplicate()
	# 写不了盘：全退回去
	var good := flow.meta_path
	flow.meta_path = "user://no_such_dir_vault/x/meta.json"
	var held := flow.meta.warehouse.items().size()
	t.check(flow.claim_vault(0, 0) != "", "存不上就说失败")
	t.eq([flow.meta.vault.rows, flow.meta.warehouse.items().size()], [[row], held], "没存上：还没领，仓库也没多")
	flow.meta_path = good
	t.eq(flow.claim_vault(0, 0), "", "重试领到")
	t.eq([flow.meta.vault.rows.size(), flow.meta.warehouse.items().size()], [0, held + 1], "只领一次")
	for p in [good, good + ".prev"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
