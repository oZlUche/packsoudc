## MOD-184：保存退出与未成交交易的恢复。对照 [method GameFlow.save] / [method GameFlow.save_and_quit] / [method ShopSession.cancel_table]：
## 原 save 先撤桌（没付钱的货回商人、自己摆上去的回自己）再写局档；save_and_quit 不管写没写成都回主菜单，
## 写失败时这一局只剩上一次写成的局档，内存里的进度随切屏丢掉。这里把三步的结果拆开交出：
##   撤桌：退回了哪些编号（商人的、自己的）——原约束不变，没付钱的东西带不走；
##   写局档：成没成、为什么（只读位、盘上局档版本比现在新、写错）；
##   回菜单：候选做法 = 写成才回，写失败留在原处可以再存一次（正式入口的退出规则不在本卡改）。
## 可选提示关了只是不给提示句，失败照样交回 ok = false 和原因。
class_name Mod184QuitSave
extends RefCounted

const NO_RUN := "mod184:no_run"
const OVER := "mod184:over"
const READ_ONLY := "mod184:read_only"
const NEWER := "mod184:newer_save"
const WRITE_FAILED := "mod184:write_failed"


## 桌上现在的样子（只读）：[code]{open, mine, theirs, coins}[/code]
## [code]mine[/code] = 自己摆上桌的编号；[code]theirs[/code] = 商人的、现在在自己这边没付钱的编号
static func table(f: GameFlow) -> Dictionary:
	var out := {"open": false, "mine": [], "theirs": [], "coins": 0}
	var s := _shop(f)
	if s == null:
		return out
	out["open"] = true
	for v in s.board.items():
		var inst := v as ItemInstance
		if not s.is_merchants(inst.uid):
			(out["mine"] as Array).append(inst.uid)
	for uid in s._owned:
		if not s.board.has_item(uid) and s._home_of(uid) != null:
			(out["theirs"] as Array).append(uid)
	(out["mine"] as Array).sort()
	(out["theirs"] as Array).sort()
	out["coins"] = s.my_coins
	return out


## 存一次（不切屏）。返回 [code]{ok, why, returned, wrote, say}[/code]：
## [code]returned[/code] = 撤桌退回的 [code]{mine, theirs}[/code]；[code]wrote[/code] = 局档写成；[code]say[/code] = 给提示用的结果码 saved / failed（[param notice] 关了为空；只是码，不是玩家文案）
static func save(f: GameFlow, notice: bool = true) -> Dictionary:
	var out := {"ok": false, "why": "", "returned": {"mine": [], "theirs": []}, "wrote": false, "say": ""}
	if f == null or f.run == null:
		out["why"] = NO_RUN
		return _say(out, notice)
	if f.run.is_over():
		out["why"] = OVER
		return _say(out, notice)
	var before := table(f)
	if _shop(f) != null:
		_shop(f).cancel_table()     # 原约束：桌上没成交的东西各回各家再存
	out["returned"] = {"mine": before["mine"], "theirs": before["theirs"]}
	if not f.writable():
		out["why"] = READ_ONLY
		return _say(out, notice)
	if disk_version(f.save_path) > RunState.SAVE_VERSION:
		out["why"] = NEWER
		return _say(out, notice)
	if RunSave.write(f.run, f.save_path) != OK:
		out["why"] = WRITE_FAILED
		return _say(out, notice)
	out["ok"] = true
	out["wrote"] = true
	return _say(out, notice)


## 存档回主菜单（候选做法）：写成了才回；没写成留在原处，返回 [code]left = false[/code]，可以再调一次重试
static func save_and_quit(f: GameFlow, notice: bool = true) -> Dictionary:
	var out := save(f, notice)
	out["left"] = false
	if bool(out["ok"]):
		f.to_main_menu()
		out["left"] = true
	return out


## 盘上局档的版本号（没有 / 读不出 = -1）
static func disk_version(path: String) -> int:
	if not FileAccess.file_exists(path):
		return -1
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return int((parsed as Dictionary).get("version", -1)) if parsed is Dictionary else -1


static func _shop(f: GameFlow) -> ShopSession:
	if f == null or f.run == null or f.run.events == null:
		return null
	return f.run.events.current_shop


static func _say(out: Dictionary, notice: bool) -> Dictionary:
	if notice:
		out["say"] = "saved" if bool(out["ok"]) else "failed"
	return out
