## MOD-641 隔离副本：选牌窗词条说明的有效引用。说明窗开出 / 钉住那一刻记一张凭据（哪一块牌面控件、牌 id、词条、牌面矩形、第几批），
## 之后每一步拿凭据对照**此刻还在牌面上的**几张牌（不算已排队释放的旧控件）：
## 控件不在了 → card_gone；同一块控件换了牌 → card_changed；牌面上没这个词了 → term_gone；说明窗写的不是凭据上的词 → term_mismatch。
## 只读：不改词库、标题、抽牌，不碰说明窗。界面对象只按方法名 / 属性名读。
class_name Mod641Ref
extends RefCounted

const OK := ""
const WHY_CLOSED := "closed"     # 说明窗没开：没什么可对
const WHY_NO_REF := "no_ref"     # 开着却没有凭据（不是从牌面开的）
const WHY_GONE := "card_gone"
const WHY_CHANGED := "card_changed"
const WHY_TERM := "term_gone"
const WHY_MISMATCH := "term_mismatch"


## 此刻的牌面：[{i, cid, obj（控件实例号）, terms（词条 id）, rect}]，只算还在、没排队释放的牌
static func face_of(panel: Object) -> Array:
	var out: Array = []
	if panel == null or not is_instance_valid(panel):
		return out
	var box: Node = panel.get("_cards")
	var ids: Array = panel.call("offered")
	if box == null:
		return out
	var i := 0
	for c in box.get_children():
		if c.is_queued_for_deletion():
			continue
		var body := c.find_child("Body", true, false)
		var terms: Array = []
		if body != null:
			terms = CardTerms.dict(body.get_meta(&"card_terms", [])).keys()
		terms.sort()
		out.append({"i": i, "cid": String(ids[i]) if i < ids.size() else "", "obj": c.get_instance_id(), "terms": terms, "rect": (c as Control).get_global_rect()})
		i += 1
	return out


## 说明窗此刻：{showing, pinned, term, windows, anchor, text}
static func tip_of(tip: Object) -> Dictionary:
	if tip == null or not is_instance_valid(tip):
		return {"showing": false, "pinned": false, "term": "", "windows": 0, "anchor": Rect2(), "text": "", "alive": false}
	return {"showing": bool(tip.call("is_showing")), "pinned": bool(tip.call("is_pinned")), "term": String(tip.call("showing_term")),
		"windows": (tip.call("windows") as Array).size(), "anchor": tip.get("_anchor"), "text": plain(String(tip.call("text"))) if bool(tip.call("is_showing")) else "", "alive": true}


## 去掉 BBCode 标签，只留字
static func plain(bb: String) -> String:
	var re := RegEx.create_from_string("\\[[^\\]]*\\]")
	return re.sub(bb, "", true).strip_edges()


## 开说明窗那一刻的凭据（[param card] 是牌面控件）
static func ref_of(face: Array, card: Object, term: String, batch: int) -> Dictionary:
	if card == null or not is_instance_valid(card):
		return {}
	for f: Dictionary in face:
		if int(f["obj"]) == card.get_instance_id():
			return {"obj": f["obj"], "i": f["i"], "cid": f["cid"], "term": term, "rect": f["rect"], "batch": batch}
	return {}


## 拿凭据对照此刻牌面与说明窗
static func check(ref: Dictionary, face: Array, tip: Dictionary) -> Dictionary:
	if not bool(tip.get("showing", false)):
		return {"why": WHY_CLOSED}
	if ref.is_empty():
		return {"why": WHY_NO_REF}
	var live: Dictionary = {}
	for f: Dictionary in face:
		if int(f["obj"]) == int(ref["obj"]):
			live = f
	if live.is_empty():
		var same_spot := ""
		for f: Dictionary in face:
			if (f["rect"] as Rect2).is_equal_approx(ref["rect"]):
				same_spot = String(f["cid"])
		return {"why": WHY_GONE, "now_at_spot": same_spot}
	if String(live["cid"]) != String(ref["cid"]):
		return {"why": WHY_CHANGED, "now": live["cid"]}
	if not (live["terms"] as Array).has(String(ref["term"])):
		return {"why": WHY_TERM}
	if String(tip["term"]) != String(ref["term"]):
		return {"why": WHY_MISMATCH, "tip": tip["term"]}
	return {"why": OK, "card": live["cid"], "i": live["i"]}


## 牌面签名（同种子对照用）：几张牌 id 按位置连起来
static func signature(face: Array) -> String:
	var parts: Array[String] = []
	for f: Dictionary in face:
		parts.append(String(f["cid"]))
	return ",".join(parts)
