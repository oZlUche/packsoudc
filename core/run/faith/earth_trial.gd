## P07-0 大地免费试摆（Codex docs/collaboration/推进/P07-0-earth.md）：在万神院借一面钢圆盾，摆在 7×7 练习棋盘上，
## 看【天地】的大地 / 支柱 / 穹顶怎么分、三张示例牌（磐石、支柱、天光）各给什么。零花费、零奖励，随时撤销、重置、退出。
##
## 复用 P03 的 [LayoutTrial]（拖放、候选验证、撤销），只把「比较什么」换成大地的分层与示例牌贡献（[method measure]）：
## 分层直接用 [method EarthHeaven.roles]，示例牌的数用 [method EarthHeavenPerk.effect_for] / [method EarthHeavenPerk.pillar_stacks]，
## 都是正式编译那一套，这里不另写判定。
##
## 隔离：练习跑在一份**草稿局**上（[method scratch]）—— 不开新局、不进存档、没有地图 / 钱包 / 时钟；
## 借来的盾从 [constant UID_BASE] 借编号，建完把计数器拨回去，真实编号、随机数、存档、牌池一样不动。窗口里没有「应用」，关掉整份丢掉。
class_name EarthTrial
extends "res://core/run/layout_trial.gd"

## 练习棋盘（坐标从 0 起，左上角）
const SIZE := Vector2i(7, 7)
const SHIELD := &"steel_round_shield"
## 示例牌（未升级）
const CARDS: Array[StringName] = [EarthHeavenPerk.ROCK, EarthHeavenPerk.PILLAR, EarthHeavenPerk.SKY]
## 借来的盾摆在哪（贴边 → 大地）
const START := Vector2i(0, 1)
## 执行单的三种示例格（只在玩家展开提示时显示）
const EXAMPLES := {&"ground": Vector2i(0, 1), &"pillar": Vector2i(1, 1), &"dome": Vector2i(2, 2)}
## 借用品编号从这里借（远在实盘与「试试留空」演示之上，建完拨回）
const UID_BASE := 1_500_000_000


## 盾和三张示例牌都在内容里才给入口
static func available(items: ItemDatabase) -> bool:
	if items == null or items.get_def(SHIELD) == null:
		return false
	for cid in CARDS:
		if not ResourceLoader.exists(ContentPaths.asset_file("run_buffs", String(cid))):
			return false
	return true


## 草稿局：奉大地之神、拿着三张示例牌，7×7 空棋盘（不要包），钢圆盾贴左边摆着。不碰任何真实状态
static func scratch(items: ItemDatabase) -> RunState:
	var s := RunState.new()
	s.items = items
	s.selected_faith = &"earth"
	s.board = GridInventory.new(SIZE, RunState.BOARD_ID, false)
	s.storage = ItemStash.new(RunState.STORAGE_ID, 0)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var shield := ItemInstance.create(items.get_def(SHIELD))
	ItemInstance._next_uid = saved
	s.board.place(shield, START, 0)
	var lv := LevelModule.new()
	s.modules[LevelModule.ID] = lv
	lv.install(s)
	for cid in CARDS:
		lv.taken[String(cid)] = 1
	return s


func _init(items: ItemDatabase) -> void:
	super(scratch(items), true)


func level() -> LevelModule:
	return LevelModule.of(_run)


func shield_uid() -> int:
	return int(_items.keys()[0]) if not _items.is_empty() else ItemInstance.NONE


## 示例牌开 / 关（开 = 这一张算拿了一张）
func set_card(cid: StringName, on: bool) -> void:
	if not CARDS.has(cid):
		return
	if on:
		level().taken[String(cid)] = 1
	else:
		level().taken.erase(String(cid))


func has_card(cid: StringName) -> bool:
	return level().count_of(cid) > 0


## 回到借来时的样子（盾回原位、撤销清空；示例牌不动）
func reset() -> void:
	board = _run.board.layout_copy()
	_history.clear()
	reason = ""


func can_undo() -> bool:
	return not _history.is_empty()


## 这一版布局的分层与示例牌贡献（只算由摆放带来的；盾自己的格挡不在这里）：
## {roles: uid → 层, armor: 磐石开战护甲, sky: 天光开战真实伤害, pillars: 支柱件数, stacks: 每件支柱几层随机增益（没拿支柱 = 0）}
func measure(target: GridInventory = board) -> Dictionary:
	var lv := level()
	var e := EarthHeavenPerk.effect_for(lv, target, _run)
	return {"roles": EarthHeaven.roles(target, true), "armor": e.armor_gain, "sky": e.sky_true,
		"pillars": e.pillar, "stacks": EarthHeavenPerk.pillar_stacks(lv)}


## 一件离边界最近 / 最远各几圈、棋盘最深几圈（提示里写「差几格」用）：{near, far, top}；不在棋盘上 = 空
static func reach(target: GridInventory, uid: int) -> Dictionary:
	var inst := target.get_item(uid) if target != null else null
	if inst == null:
		return {}
	var deep := EarthHeaven.depths(target)
	var top := 0
	for c in deep:
		top = maxi(top, int(deep[c]))
	var near := top
	var far := 0
	for local in inst.cells():
		var d := int(deep.get(inst.origin + local, 0))
		near = mini(near, d)
		far = maxi(far, d)
	return {"near": near, "far": far, "top": top}
