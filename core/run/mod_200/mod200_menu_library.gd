## MOD-200：食堂菜单保存、改名和删除的独立提交。对照 [method GameFlow.canteen_save_menu] / [code]canteen_rename_menu[/code] /
## [code]canteen_delete_menu[/code]：原来按序号改，删掉前面一份后界面手上的序号就指到下一份；改完 save_meta 不看成没成，照报成功。
## 这里：
##   [method list] 只读，给每份菜单一个指纹（档位 + 序号 + 名字 + 摆法摘要）和整张列表的版本；编辑关了也照读。
##   [method save] / [method rename] / [method delete] 先按指纹找到那一份（序号对不上就按名字 + 摆法找唯一的一份，找不到或不唯一就拒），
##   改完写局外，写不成退回原样、报失败；同一请求号只做一次。
## 上限（8 份）、名字规则（去首尾空白、最多 10 字、空名用「菜单 N」、可以重名）都照原 [Canteen]。不碰锅、食材仓库、已吃状态。
## 不重做 MOD-117 的套用与配料预览。
class_name Mod200MenuLibrary
extends RefCounted

const CLOSED := "mod200:closed"
const EDIT_OFF := "mod200:edit_off"
const READ_ONLY := "mod200:read_only"
const FULL := "mod200:full"
const EMPTY_POT := "mod200:empty_pot"
const BAD_NAME := "mod200:bad_name"
const OTHER_SLOT := "mod200:other_slot"
const MISSING := "mod200:missing"         # 指的那一份已经不在了
const AMBIGUOUS := "mod200:ambiguous"     # 序号对不上，按名字和摆法找到不止一份
const WRITE_FAILED := "mod200:write_failed"

var flow: GameFlow = null
## 请求号 → 结果（重复请求原样交回，不再改）
var done: Dictionary = {}


func _init(f: GameFlow) -> void:
	flow = f


## 只读：[code]{open, edit, ver, menus: [{i, name, sig, ref}]}[/code]；[code]ref[/code] 交给 rename / delete
func list() -> Dictionary:
	var f := flow
	var out := {"open": f != null and f.meta != null and f.canteen_open(), "edit": edit_on(), "ver": "", "menus": []}
	if f == null or f.meta == null:
		return out
	var parts: Array[String] = []
	for i in f.meta.canteen.menus.size():
		var m: Dictionary = f.meta.canteen.menus[i]
		var sig := _sig(m)
		var name := String(m.get("name", ""))
		parts.append(name + "#" + sig)
		(out["menus"] as Array).append({"i": i, "name": name, "sig": sig, "ref": {"slot": f.slot, "i": i, "name": name, "sig": sig}})
	out["ver"] = ("%d|" % f.slot + "/".join(parts)).md5_text().substr(0, 12)
	return out


## 编辑开关（[constant Mod05CampKeys.CANTEEN_COOK]）
func edit_on() -> bool:
	return flow != null and flow.camp_on(Mod05CampKeys.CANTEEN_COOK)


## 把锅里这一锅收成一份。返回 [code]{ok, why, i, ref, replayed}[/code]
func save(p_name: String, req: String = "") -> Dictionary:
	if done.has(req) and req != "":
		return _replay(req)
	var why := _gate()
	var c := flow.meta.canteen if flow != null and flow.meta != null else null
	if why == "" and c.menus.size() >= Canteen.MAX_MENUS:
		why = FULL
	if why == "" and c.pot.item_count() == 0:
		why = EMPTY_POT
	if why != "":
		return _done(req, {"ok": false, "why": why, "i": -1, "ref": {}})
	var undo := _keep()
	var i := c.save_menu(p_name)
	if i < 0:
		_back(undo)
		return _done(req, {"ok": false, "why": FULL, "i": -1, "ref": {}})
	if not _write():
		_back(undo)
		return _done(req, {"ok": false, "why": WRITE_FAILED, "i": -1, "ref": {}})
	return _done(req, {"ok": true, "why": "", "i": i, "ref": _ref(i)})


## 改名。[param target] = list 给的 ref
func rename(target: Dictionary, p_name: String, req: String = "") -> Dictionary:
	if done.has(req) and req != "":
		return _replay(req)
	var why := _gate()
	if why == "" and Canteen._clean(p_name) == "":
		why = BAD_NAME
	var at := -1
	if why == "":
		var found := locate(target)
		why = String(found["why"])
		at = int(found["i"])
	if why != "":
		return _done(req, {"ok": false, "why": why, "i": at, "ref": {}})
	var undo := _keep()
	flow.meta.canteen.rename_menu(at, p_name)
	if not _write():
		_back(undo)
		return _done(req, {"ok": false, "why": WRITE_FAILED, "i": at, "ref": {}})
	return _done(req, {"ok": true, "why": "", "i": at, "ref": _ref(at)})


## 删一份
func delete(target: Dictionary, req: String = "") -> Dictionary:
	if done.has(req) and req != "":
		return _replay(req)
	var why := _gate()
	var at := -1
	if why == "":
		var found := locate(target)
		why = String(found["why"])
		at = int(found["i"])
	if why != "":
		return _done(req, {"ok": false, "why": why, "i": at, "ref": {}})
	var undo := _keep()
	flow.meta.canteen.delete_menu(at)
	if not _write():
		_back(undo)
		return _done(req, {"ok": false, "why": WRITE_FAILED, "i": at, "ref": {}})
	return _done(req, {"ok": true, "why": "", "i": at, "ref": {}})


## 按指纹找那一份：同档、序号上名字和摆法都对 → 就是它；否则按名字 + 摆法找唯一的一份。返回 [code]{i, why}[/code]
func locate(target: Dictionary) -> Dictionary:
	var c := flow.meta.canteen
	if int(target.get("slot", -999)) != flow.slot:
		return {"i": -1, "why": OTHER_SLOT}
	var i := int(target.get("i", -1))
	var name := String(target.get("name", ""))
	var sig := String(target.get("sig", ""))
	if i >= 0 and i < c.menus.size() and String(c.menus[i].get("name", "")) == name and _sig(c.menus[i]) == sig:
		return {"i": i, "why": ""}
	var hits: Array[int] = []
	for k in c.menus.size():
		if String(c.menus[k].get("name", "")) == name and _sig(c.menus[k]) == sig:
			hits.append(k)
	if hits.size() == 1:
		return {"i": hits[0], "why": ""}
	return {"i": -1, "why": MISSING if hits.is_empty() else AMBIGUOUS}


func _gate() -> String:
	if flow == null or flow.meta == null:
		return CLOSED
	if not edit_on():
		return EDIT_OFF     # 编辑关时原 canteen_open 也是关的；先报这一条，玩家知道是开关
	if not flow.canteen_open():
		return CLOSED
	if not flow.writable():
		return READ_ONLY
	return ""


func _write() -> bool:
	return MetaSave.write(flow.meta, flow.meta_path) == OK


func _keep() -> Dictionary:
	return {"menus": flow.meta.canteen.menus.duplicate(true), "active": flow.meta.canteen.active}


func _back(undo: Dictionary) -> void:
	flow.meta.canteen.menus.assign(undo["menus"])
	flow.meta.canteen.active = int(undo["active"])


func _ref(i: int) -> Dictionary:
	var m: Dictionary = flow.meta.canteen.menus[i]
	return {"slot": flow.slot, "i": i, "name": String(m.get("name", "")), "sig": _sig(m)}


static func _sig(m: Dictionary) -> String:
	return JSON.stringify(m.get("cells", []), "", true).md5_text().substr(0, 12)


func _done(req: String, r: Dictionary) -> Dictionary:
	r["replayed"] = false
	if req != "" and bool(r["ok"]):
		done[req] = r.duplicate(true)
	return r


func _replay(req: String) -> Dictionary:
	var r: Dictionary = (done[req] as Dictionary).duplicate(true)
	r["replayed"] = true
	return r
