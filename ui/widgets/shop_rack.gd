## 包架（作者 2026-12-25 选「左侧立架」）：商店最左边一列竖着的格子，一格挂一只包（[member ShopSession.rack]），价格牌盖满格子底部，稀有度染满整格。
## 包只缩小不放大。拿走了那一格就空着；拿走还没成交的，价格牌留着。
## 每格是一块 [InventoryView]，拖拽、悬浮窗、双击由持有方照棋盘的办法接（[member views]）
class_name ShopRack
extends Control

const POCKET := Vector2(176, 168)
const PAD := 16.0
const PLANK := 8.0
const TAG := 44.0
const FRAME := "shop"
const WOOD := Color("7a5230")
const PAPER := Color("e6d5b3")
const LINE := Color("3a2614")
const RARITY_ALPHA := 0.42

## 第 i 格 = [member ShopSession.rack] 第 i 格
var views: Array[InventoryView] = []
var _session: ShopSession = null
var _tags: Array[PriceTag] = []


static func make(session: ShopSession, font: Font) -> ShopRack:
	var r := ShopRack.new()
	r._session = session
	var n := session.rack.size()
	r.custom_minimum_size = Vector2(POCKET.x, n * POCKET.y + (n - 1) * PLANK) + Vector2.ONE * PAD * 2.0
	r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for i in n:
		var v := InventoryView.make(session.rack[i], font)
		v.idle_tint = false
		r.add_child(v)
		BoardFrame.mark(v, r, BoardFrame.seams_of(FRAME))
		r.views.append(v)
		var tag := PriceTag.coins(0)
		tag.name = "BagPrice%d" % i
		r.add_child(tag)
		r._tags.append(tag)
	return r


func pocket_rect(i: int) -> Rect2:
	return Rect2(Vector2(PAD, PAD + i * (POCKET.y + PLANK)), POCKET)


## 包的格子最大到 [param cap]（自己背包那么大），放不下的缩
func fit(cap: float) -> void:
	for i in views.size():
		var at := pocket_rect(i)
		var cells := Vector2(views[i].inventory.size)
		var room := Vector2(at.size.x - 14.0, at.size.y - TAG - 12.0)
		views[i].cell_px = floorf(minf(cap, minf(room.x / cells.x, room.y / cells.y)))
		views[i].size = views[i].get_combined_minimum_size()
		views[i].position = (at.position + Vector2(7, 6) + (room - cells * views[i].cell_px) * 0.5).round()


## 桌上或钱袋变了：重写价格牌
func refresh() -> void:
	for i in _tags.size():
		var price := 0
		for uid: int in _session.taken:
			if _session.home_pocket(uid) == _session.rack[i]:
				price += int(_session.taken[uid])
		for inst: ItemInstance in _session.rack[i].items():
			price += _session.price_if_taken(inst)
		var tag := _tags[i]
		tag.visible = price > 0
		tag.coin = price
		tag.poor = not _session.rack[i].items().is_empty() and price > _session.wallet.balance
		var at := pocket_rect(i)
		tag.scale = Vector2.ONE * (TAG / tag.size.y)
		tag.min_w = floorf(at.size.x / tag.scale.x)
		tag.position = Vector2(at.position.x, at.end.y - TAG)
	queue_redraw()


func _draw() -> void:
	draw_style_box(BoardFrame.box(FRAME, false), Rect2(Vector2.ZERO, size))
	draw_rect(Rect2(Vector2.ONE * PAD, size - Vector2.ONE * PAD * 2.0), WOOD)
	for i in views.size():
		var at := pocket_rect(i)
		draw_rect(at, PAPER)
		for inst: ItemInstance in _session.rack[i].items():
			draw_rect(at, Color(ItemPainter.rarity_color(inst.def, inst.rarity()), RARITY_ALPHA))
			break
		draw_rect(at, LINE, false, 1.5)
