## QA-Enchant-Replay（排查 Codex 2026-12-14，docs/collaboration/qa/未解决区/QA-Enchant-Replay.md）：[method InventoryService.enchant]
## 给了来源容器时，铸牌得真在那儿、是同一件、摘得下来才写武器 —— 已消耗后同一引用再提交、错源、同编号的别的实例都拒绝且两边不动；
## 正常来源只生效一次；来源为空（拖拽手持）照旧；商店里没成交的拦截不受影响（见 test_qa_shop_use）。
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _token(db: ItemDatabase) -> ItemInstance:
	return Forge.make_token(db, ItemInstance.create(db.get_def(&"knife")), ItemInstance.create(db.get_def(&"antler")), ItemInstance.create(db.get_def(&"knife")))


static func run_replay(t: TestCase) -> void:
	t.begin("QA-Enchant-Replay：同一枚铸牌附魔一次后（已从棋盘摘掉），用同一引用再提交给第二把匕首 —— 拒绝，第二把不变")
	var db := _db()
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var k1 := ItemInstance.create(db.get_def(&"knife"))
	var k2 := ItemInstance.create(db.get_def(&"knife"))
	var tok := _token(db)
	for it in [k1, k2, tok]:
		t.check(b.try_add(it), "放上棋盘")
	t.check(InventoryService.enchant(tok, b, b, k1.uid), "第一次：附魔")
	t.check(not b.has_item(tok.uid), "铸牌摘掉了")
	t.check(not Forge.enchant_of(k1).is_empty(), "第一把有附魔")
	t.check(not InventoryService.enchant(tok, b, b, k2.uid), "第二次（同一引用、来源里已没有）：拒绝")
	t.check(Forge.enchant_of(k2).is_empty(), "第二把没附魔")
	t.check(not b.has_item(tok.uid), "铸牌没被放回来")


static func run_wrong_source(t: TestCase) -> void:
	t.begin("QA-Enchant-Replay：错源（铸牌在别的容器）、同编号的另一件实例 —— 都拒绝；两边都不动")
	var db := _db()
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var other := GridInventory.new(Vector2i(3, 3), 2, false)
	var knife := ItemInstance.create(db.get_def(&"knife"))
	t.check(b.try_add(knife), "匕首在棋盘")
	var tok := _token(db)
	t.check(other.try_add(tok), "铸牌在另一个容器")
	t.check(not InventoryService.enchant(tok, b, b, knife.uid), "说来源是棋盘（其实不在）：拒绝")
	t.check(other.has_item(tok.uid), "铸牌还在原容器")
	t.check(Forge.enchant_of(knife).is_empty(), "匕首没附魔")
	var twin := ItemInstance.from_dict(tok.to_dict(), db)
	t.eq(twin.uid, tok.uid, "同编号的另一件实例")
	t.check(not InventoryService.enchant(twin, other, b, knife.uid), "来源里那件不是这个实例：拒绝")
	t.check(other.has_item(tok.uid) and Forge.enchant_of(knife).is_empty(), "两边都不动")
	t.check(InventoryService.enchant(tok, other, b, knife.uid), "正确来源：附魔一次")
	t.check(not other.has_item(tok.uid) and not Forge.enchant_of(knife).is_empty(), "铸牌摘掉、匕首附魔")


static func run_ground_source(t: TestCase) -> void:
	t.begin("QA-Enchant-Replay：来源是地上（ItemStash）也一样 —— 一次生效，再提交拒绝")
	var db := _db()
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var ground := ItemStash.new(8, 0)
	var k1 := ItemInstance.create(db.get_def(&"knife"))
	var k2 := ItemInstance.create(db.get_def(&"knife"))
	b.try_add(k1)
	b.try_add(k2)
	var tok := _token(db)
	t.check(ground.admit(tok), "铸牌在地上")
	t.check(InventoryService.enchant(tok, ground, b, k1.uid), "从地上附魔一次")
	t.check(not ground.has_item(tok.uid), "地上的铸牌没了")
	t.check(not InventoryService.enchant(tok, ground, b, k2.uid), "再提交：拒绝")
	t.check(Forge.enchant_of(k2).is_empty(), "第二把不变")


static func run_hand_null_source(t: TestCase) -> void:
	t.begin("QA-Enchant-Replay 反例：来源为空（拖拽手持，铸牌已离开容器）照旧能附魔")
	var db := _db()
	var b := GridInventory.new(Vector2i(6, 4), 1, false)
	var knife := ItemInstance.create(db.get_def(&"knife"))
	b.try_add(knife)
	var tok := _token(db)
	t.check(InventoryService.enchant(tok, null, b, knife.uid), "手持铸牌压上去：附魔")
	t.check(not Forge.enchant_of(knife).is_empty(), "匕首有附魔")
