## FACTION-03（docs/plans/2026-12-15-faction-rewards.md 第一节）：后勤部队 50、75、100 声望的三项。
##
## - 拼单（50，`share_order`）：每次有效回营后，可给一笔普通打造省一成工钱，最多 30 金；玩家自己点开才用。
## - 整车配载（100，`full_load`）：同一次机会用在大件上改成省两成，最多 60 金（大件 = 未旋转占格至少 3 格）。
## - 回程车（75，`return_cart`）：把一张后勤纸条原地改成运输单，带出指定一类材料 2 件，不上交；声望、期限照原条，每轮告示一次。
##
## 状态都在 [member CommissionBook.perks]（没动过就是空的，不写进存档）。机会只按「回营几次」记，用掉的那次回营不再有，也攒不下来
class_name LogisticsDeals
extends RefCounted

const FACTION := &"legion"
const SHARE := &"share_order"
const FULL := &"full_load"
const CART := &"return_cart"
const SHARE_PCT := 10
const SHARE_MAX := 30
const FULL_PCT := 20
const FULL_MAX := 60
const BIG_CELLS := 3
const CART_COUNT := 2
## 运输单一件给几金（东西不上交，比交货单少一点）；不超过原条的酬金
const CART_UNIT := 10
## 原条不是交货单时，运哪一类
const CART_KINDS: Array[String] = ["metal", "wood"]
const CART_NAME := {"zh": "回程车", "en": "Return Cart"}
const CART_TEXT := {
	"metal": {"zh": "带出 {n} 件金属材料", "en": "Bring back metal materials: {n}"},
	"wood": {"zh": "带出 {n} 件木材", "en": "Bring back wood materials: {n}"},
}

const RETURNS := "returns"
const LAST_RUN := "last_run"
const SHARE_AT := "share_at"
const SHARE_ON := "share_on"
const CART_RUN := "cart_run"


static func has(meta: MetaState, effect: StringName) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), effect)


## 一次有实际探索的正式出征结算完：又有一次拼单的机会。同一局只算一次
static func on_return(meta: MetaState, run_id: String) -> void:
	if meta == null or run_id == "" or String(meta.commissions.perks.get(LAST_RUN, "")) == run_id:
		return
	meta.commissions.perks[LAST_RUN] = run_id
	meta.commissions.perks[RETURNS] = int(meta.commissions.perks.get(RETURNS, 0)) + 1


#region 拼单、整车配载
static func share_ready(meta: MetaState) -> bool:
	if not has(meta, SHARE):
		return false
	var p := meta.commissions.perks
	return int(p.get(SHARE_AT, -1)) != int(p.get(RETURNS, 0))


static func share_on(meta: MetaState) -> bool:
	return share_ready(meta) and bool(meta.commissions.perks.get(SHARE_ON, false))


static func set_share(meta: MetaState, on: bool) -> void:
	if not share_ready(meta) or share_on(meta) == on:
		return
	meta.commissions.perks[SHARE_ON] = on
	meta.changed.emit()


## 这张配方用上这次机会能省几金（不看开没开）；独有的、珍宝和材料不算普通打造
static func cut(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase) -> int:
	if recipe == null or items == null or not share_ready(meta):
		return 0
	var out := items.get_def(recipe.output)
	if out == null or out.is_unique() or out.has_tag(&"treasure") or out.has_tag(&"material"):
		return 0
	var big := out.cell_count() >= BIG_CELLS and has(meta, FULL)
	@warning_ignore("integer_division")
	return mini(FULL_MAX if big else SHARE_MAX, recipe.funds * (FULL_PCT if big else SHARE_PCT) / 100)


## 现在打这一张要付的工钱。报价、能不能打、扣钱都用它
static func fee(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase) -> int:
	if recipe == null:
		return 0
	return recipe.funds - (cut(meta, recipe, items) if share_on(meta) else 0)


## 打造真的结算：扣工钱；省到了钱才算用掉这次机会
static func pay(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase) -> void:
	var due := fee(meta, recipe, items)
	meta.spend_funds(due)
	if due < recipe.funds:
		meta.commissions.perks[SHARE_AT] = int(meta.commissions.perks.get(RETURNS, 0))
		meta.commissions.perks[SHARE_ON] = false
#endregion


#region 回程车
## 这张纸条能不能改成运输单：后勤的、还没改过、没交过货，这一轮告示还没用过
static func can_cart(meta: MetaState, id: StringName) -> bool:
	if not has(meta, CART) or int(meta.commissions.perks.get(CART_RUN, -1)) == meta.runs:
		return false
	var book := meta.commissions
	var note: Dictionary = book.notes.get(String(id), {})
	if String(note.get("faction", "")) != String(FACTION) or bool(note.get("cart", false)) or note.has("done_run") \
			or JointNotes.is_joint(note) or SecondNotes.is_second(note):     # JOINT-01：两方合贴的不改；NOTE-02：带货捆的不改
		return false
	var st := book.state_of(id)
	return st == "" or (st == CommissionBook.TAKEN and int(book.entry(id).get("progress", 0)) == 0)


static func cart_kind(note: Dictionary, id: StringName) -> String:
	var kind := String((note.get("params", {}) as Dictionary).get("material", ""))
	return kind if CART_KINDS.has(kind) else CART_KINDS[int(String(id).trim_prefix(NoticeBoard.PREFIX)) % CART_KINDS.size()]


## 原地改：同一张纸条、同一个钉位，期限和声望不变，要做的事换成带出 2 件
static func to_cart(meta: MetaState, id: StringName) -> bool:
	if not can_cart(meta, id):
		return false
	var note: Dictionary = meta.commissions.notes[String(id)]
	var kind := cart_kind(note, id)
	note["goal"] = "carry_kinds"
	note["params"] = {"material": kind, "per": "item"}
	note["count"] = CART_COUNT
	note["funds"] = mini(int(note.get("funds", 0)), CART_COUNT * CART_UNIT)
	note["name"] = CART_NAME["zh"]
	note["names"] = {"en": CART_NAME["en"]}
	note["text"] = CART_TEXT[kind]["zh"]
	note["texts"] = {"en": CART_TEXT[kind]["en"]}
	note["cart"] = true
	meta.commissions.perks[CART_RUN] = meta.runs
	meta.changed.emit()
	return true
#endregion
