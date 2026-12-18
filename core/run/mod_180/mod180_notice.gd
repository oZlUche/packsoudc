## MOD-180：读档修复报告的「生成」（原版 _note_repair 照旧写 last_repair.json）、「按档一次消费」、「多屏展示」分开（候选）。
##
## - [method preview]：只读，不删文件。{"state": none / ok / bad, "summary", "report"}
## - [method take]：本次开机里按档位消费一次：读得出才删；删不掉（替身注入或真失败）不算确认，文件留着下次再显示；
##   坏报告不删、不显示（也不拿这一档的旧摘要替代）、不伪造确认，状态 bad 单列；摘要开着时 [method notices] 给一次非阻断提示标记。读出的摘要按档位缓存，主菜单、读取存档屏谁先谁后都拿同一句。
## - [method notices]：新版只读 / 备份位置两句照原版 backup_notice，不受开关影响；修复摘要受 [Mod180Keys] 管，关了不消费也不显示。
## 只读写报告文件本身，不碰局外档、不打捞、不补偿。
class_name Mod180Notice
extends RefCounted

var texts := {}                        # 档位键 → 本次开机读到的摘要
var states := {}                       # 档位键 → none / ok / kept / bad
var remover: Callable = Callable()     # 替身：返回 OK 才算删掉；没给用真删除
var takes := 0                         # 真正读文件的次数
var bad_told := {}                     # 档位键 → 本次开机已给过「报告读不出」提示


static func slot_key(flow: GameFlow) -> String:
	if flow == null or flow.slots == null:
		return ""
	return "%s#%d" % [flow.slots.root, flow.slot]


static func path_of(flow: GameFlow) -> String:
	return flow.slots.repair_path(flow.slot) if flow != null and flow.slots != null else ""


static func preview(path: String) -> Dictionary:
	if path == "" or not FileAccess.file_exists(path):
		return {"state": "none", "summary": "", "report": null}
	var r := SaveReport.read(path)
	if r == null:
		return {"state": "bad", "summary": "", "report": null}
	return {"state": "ok", "summary": r.summary(), "report": r}


func _remove(path: String) -> Error:
	if remover.is_valid():
		return remover.call(path)
	AtomicFile.remove(path)
	return OK if not FileAccess.file_exists(path) else ERR_FILE_CANT_WRITE


## 这一档的修复摘要（本次开机内同一档只读一次文件）
func take(flow: GameFlow) -> String:
	var key := slot_key(flow)
	if key == "":
		return ""
	var path := path_of(flow)
	if FileAccess.file_exists(path):
		var p := preview(path)
		if String(p["state"]) == "bad":
			states[key] = "bad"
			texts.erase(key)     # 不拿旧摘要替代
			return ""
		takes += 1
		var text := String(p["summary"])
		texts[key] = text
		states[key] = "ok" if _remove(path) == OK else "kept"
		return text
	if not states.has(key):
		states[key] = "none"
	return String(texts.get(key, ""))


## 一屏要显示的：{"warn": 新版只读 / 备份位置（照原版）, "repair": 修复摘要或空, "state", "switch"}
func notices(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	var sw := Mod180Keys.resolve(cfg)
	var warn := flow.backup_notice() if flow != null else ""
	var repair := ""
	if bool(sw["on"]):
		repair = take(flow)
	var key := slot_key(flow)
	var state := String(states.get(key, "none"))
	var bad_notice := false     # 摘要开着、这一档报告读不出：本次开机给一次非阻断提示（文字与双语由界面接入）
	if bool(sw["on"]) and state == "bad" and not bad_told.has(key):
		bad_told[key] = true
		bad_notice = true
	return {"warn": warn, "repair": repair, "state": state, "bad_notice": bad_notice, "switch": sw}
