## MOD-141：地图商店换一批货与关店再开。站在一家 [ShopSession] 外面，围绕原 refresh_reason / refresh_price / refresh：
## quote 只读出一张凭据（点、种子、第几次刷新、价、可换的货与原位、留着的货与原位、钱袋），不提前生成新货、不动随机数；
## confirm 重核开关、点、刷新序次、上限、桌面、钱、现货，过了只调一次原 refresh，再核对：成功 = 只扣一次价、次数 +1、
## 留着的（卖入物、包、金银）原位原朝向不动、钱袋不动、原来的可换货都换掉、存档写进点里、换货通知一次；
## 失败（摆不出新货）= 不扣钱、不记次数、原来的货原位放回、没有通知。同一请求号重发只回原结果。
## after_reopen 对照关店前的快照与重开后的新店：刷新数、货位、钱袋一致。
## 开关 shop.refresh 关着只拒绝换货，普通买卖照旧。交易盘成交与营地集市本卡不碰。
class_name Mod141ShopRestock
extends RefCounted

const KEY := "shop.refresh"
const PREFIX := "mod141:"
const X_OFF := PREFIX + "off"          # 刷新开关关着
const X_SHOP := PREFIX + "shop"        # 没有店 / 店已关
const X_NODE := PREFIX + "node"        # 凭据的点或种子不是这家店
const X_SEQ := PREFIX + "seq"          # 凭据的刷新序次不是现在的（旧请求，不跨次）
const X_LOCKED := PREFIX + "locked"    # 这家店不能刷新（没有次数）
const X_USED := PREFIX + "used"        # 次数用完
const X_TABLE := PREFIX + "table"      # 交易盘上有东西或有钱
const X_POOR := PREFIX + "poor"        # 钱不够
const X_STALE := PREFIX + "stale"      # 现货、留着的货、价或钱袋与凭据不同
const X_EMPTY := PREFIX + "empty"      # 新货一件都摆不上（原规则：什么都不改）
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_DIFF := PREFIX + "diff"        # 原服务的结果和应有的对不上（不该出现；出现就照实回报）

var shop: ShopSession = null
var on: bool = true
var receipts: Dictionary = {}      # 请求号 → {"ticket", "res"}
var _notes: int = 0


func _init(p_shop: ShopSession, cfg: Dictionary = {}) -> void:
	shop = p_shop
	on = bool(cfg.get(KEY, true))


## 重开后接到新的一家店（同一个点），回执照旧
func bind(p_shop: ShopSession) -> void:
	shop = p_shop


#region 只读
## 拒绝原因（空串 = 能换）。顺序同原 refresh_reason，开关最先
func why() -> String:
	if not on:
		return X_OFF
	if shop == null or not shop.active:
		return X_SHOP
	if shop.refreshes <= 0:
		return X_LOCKED
	if shop.refreshed >= shop.refreshes:
		return X_USED
	if not shop.table_empty() or shop.my_coins > 0 or shop.his_coins > 0:
		return X_TABLE
	if shop.wallet == null or not shop.wallet.can_afford(shop.refresh_price()):
		return X_POOR
	return ""


## 原规则留在原位的货：卖进来的、包、金银
static func kept(inst: ItemInstance) -> bool:
	return inst.state.has(ShopSession.SOLD_IN_KEY) or inst.def.is_bag or inst.def.is_bullion()


## 货位：[[uid, 道具, x, y, 朝向], …]，按 uid 升序；[param keep] 选留着的还是可换的
static func spots(board: GridInventory, keep: bool) -> Array:
	var out: Array = []
	for v in board.items():
		var inst := v as ItemInstance
		if kept(inst) == keep:
			out.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return out


func quote() -> Dictionary:
	if shop == null:
		return {"ok": false, "why": X_SHOP, "ticket": {}}
	var t := _ticket()
	var w := why()
	return {"ok": w == "", "why": w, "ticket": t, "left": maxi(0, shop.refreshes - shop.refreshed),
		"balance": shop.wallet.balance if shop.wallet != null else 0}


func _ticket() -> Dictionary:
	var n := shop.node
	return {"node": n.id if n != null else -1, "seed": n.content_seed if n != null else 0, "seq": shop.refreshed,
		"price": shop.refresh_price(), "stock": spots(shop.board, false), "keep": spots(shop.board, true),
		"purse": shop.purse}
#endregion


#region 换货
func confirm(ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		return _replay(ticket, req)
	if not on:
		return _no(X_OFF)
	if shop == null or not shop.active:
		return _no(X_SHOP)
	var now := _ticket()
	if int(ticket.get("node", -2)) != int(now["node"]) or int(ticket.get("seed", -1)) != int(now["seed"]):
		return _no(X_NODE)
	if int(ticket.get("seq", -1)) != int(now["seq"]):
		return _no(X_SEQ)
	var w := why()
	if w != "":
		return _no(w)
	if not _same(now, ticket):
		return _no(X_STALE)
	var bal0 := shop.wallet.balance
	var seq0 := shop.refreshed
	_notes = 0
	shop.restocked.connect(_on_restocked)
	var done := shop.refresh()
	shop.restocked.disconnect(_on_restocked)
	var keep_now := spots(shop.board, true)
	var stock_now := spots(shop.board, false)
	var res := {}
	if not done:
		var same: bool = shop.wallet.balance == bal0 and shop.refreshed == seq0 and keep_now == now["keep"] \
			and stock_now == now["stock"] and _notes == 0
		res = {"ok": false, "why": X_EMPTY if same else X_DIFF, "spent": bal0 - shop.wallet.balance,
			"seq": shop.refreshed, "notes": _notes}
	else:
		var old_uids := {}
		for row in now["stock"]:
			old_uids[int(row[0])] = true
		var gone := true
		for row in stock_now:
			if old_uids.has(int(row[0])):
				gone = false
		var saved: Dictionary = shop.node.content.get("shop", {}) if shop.node != null else {}
		var ok: bool = bal0 - shop.wallet.balance == int(now["price"]) and shop.refreshed == seq0 + 1 \
			and keep_now == now["keep"] and shop.purse == int(now["purse"]) and gone and _notes == 1 \
			and (shop.node == null or int(saved.get("refreshed", 0)) == shop.refreshed)
		res = {"ok": ok, "why": "" if ok else X_DIFF, "spent": bal0 - shop.wallet.balance, "seq": shop.refreshed,
			"notes": _notes}
	res["replay"] = false
	receipts[req] = {"ticket": _norm(ticket), "res": res.duplicate(true)}
	return res


func _on_restocked(_price: int) -> void:
	_notes += 1


func _replay(ticket: Dictionary, req: String) -> Dictionary:
	var old: Dictionary = receipts[req]
	if not _same(old["ticket"], ticket):
		return _no(X_REQ)
	var res: Dictionary = (old["res"] as Dictionary).duplicate(true)
	res["replay"] = true
	return res
#endregion


#region 关店再开
## 关店前的快照：点、刷新数、全部货位、钱袋
func snapshot() -> Dictionary:
	if shop == null:
		return {}
	return {"node": shop.node.id if shop.node != null else -1, "seq": shop.refreshed,
		"stock": spots(shop.board, false), "keep": spots(shop.board, true), "purse": shop.purse}


## 重开后：接上新店，对照快照。返回 {ok, diff: [不一致的项]}
func after_reopen(before: Dictionary, p_shop: ShopSession) -> Dictionary:
	bind(p_shop)
	var now := snapshot()
	var diff: Array = []
	for k in ["node", "seq", "stock", "keep", "purse"]:
		if _norm(before.get(k)) != _norm(now.get(k)):
			diff.append(k)
	return {"ok": diff.is_empty(), "diff": diff}
#endregion


static func _no(w: String) -> Dictionary:
	return {"ok": false, "why": w, "spent": 0, "seq": -1, "notes": 0, "replay": false}


static func _same(a: Dictionary, b: Dictionary) -> bool:
	return _norm(a) == _norm(b)


## 存读后数字可能变成浮点：统一整数化
static func _norm(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_norm(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[String(k)] = _norm(v[k])
		return out
	return v


func to_dict() -> Dictionary:
	return {"on": on, "receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	on = bool(d.get("on", on))
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		var row: Dictionary = src[req]
		receipts[String(req)] = {"ticket": _norm(row.get("ticket", {})), "res": _norm(row.get("res", {}))}
