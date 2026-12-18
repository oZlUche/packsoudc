## MOD-174：不可续玩局档的物品打捞与备份。对照 [method GameFlow.continue_run] / [code]_salvage_run[/code] / [code]_note_repair[/code]：
## 原流程把捞出的道具放进仓库、记 salvaged，再 save_meta（不看成没成），然后挪走局档。局外没写成时东西只在内存里；
## 备份没挪成时下次「继续」又捞一遍。这里：
##   先在局外副本上放进仓库并记一张收据（局外旗标，按档位 + 源档摘要），写成了才算入账，再照样放到正在用的局外；
##   备份照原规则（存档位一律挪、单文件只在捞过后挪），挪没挪成单独记；同一摘要有收据就只补备份，不再入账。
##   有可捞的但局外没写成：唯一原件留在原位供重试，不挪（仅备份不算入账）。从备份补入账只认本位的确切备份文件，不猜最近一份。
## 读得回的档（含 MOD-148 那种原位放不下、要挪位的布局）不归这里，交原续玩。新版本档不捞、不挪；主件是新版时不退回上一份。
## 收据是局外旗标，不按 [constant MetaState.SETTLED_MAX] 清掉。
## 修复提示可关：关了不写 last_repair.json，打捞照常。补偿规则（[method MetaState.salvage]、折钱）与存档格式不改。
class_name Mod174Salvage
extends RefCounted

const RECEIPT := "mod174.salvage."     # 局外旗标前缀，后接摘要

## 这份局档是什么情况
const NONE := "none"               # 没有局档
const READ_ONLY := "read_only"     # 当前位是更新版本的存档（只读）
const READABLE := "readable"       # 读得回（含挪位修复、用了上一份）：交原续玩
const NEWER := "newer"             # 局档版本比现在新：不捞
const BROKEN := "broken"           # 读不出来、也没有可捞的
const VOID := "void"               # 作废（升不上来 / 章节查不到），有可捞的道具或折钱
const VOID_EMPTY := "void_empty"   # 作废，但没有可捞的
const FOREIGN := "foreign"         # 给的来源不是本位的确切备份：不认


## 查一份局档（不写任何文件、不动局外）。[param source] 空 = 当前局档。
## 返回 [code]{kind, digest, receipt, items: [def…], funds, source}[/code]；[code]receipt[/code] = 这份已经入过账
static func look(f: GameFlow, source: String = "") -> Dictionary:
	var path := source if source != "" else f.save_path
	var out := {"kind": NONE, "digest": "", "receipt": false, "items": [], "funds": 0, "source": path, "report": null}
	if not f.writable():
		out["kind"] = READ_ONLY
		return out
	var prev := AtomicFile.prev_path(path)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(prev):
		return out
	if source != "" and not backups(f).has(source):
		out["kind"] = FOREIGN
		return out
	var text := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	if _newer(text) or (text == "" and _newer(FileAccess.get_file_as_string(prev) if FileAccess.file_exists(prev) else "")):
		out["kind"] = NEWER
		return out
	out["digest"] = digest(f.slot, text)
	out["receipt"] = f.meta != null and f.meta.flag(StringName(RECEIPT + String(out["digest"]))) > 0
	var report := SaveReport.new()
	var state: RunState = RunSave.from_text(text, f.items, f.enemies, f.sets, report, f.module_switches) if text != "" else null
	if state == null and FileAccess.file_exists(prev):
		var older := RunSave.from_text(FileAccess.get_file_as_string(prev), f.items, f.enemies, f.sets, SaveReport.new(), f.module_switches)
		if older != null:
			state = older
	if state != null:
		state.dispose()
		out["kind"] = READABLE
		return out
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if not (parsed is Dictionary):
		out["kind"] = BROKEN
		return out
	var names: Array = []
	for raw in report.salvage:
		names.append(String((raw as Dictionary).get("def", "")))
	names.sort()
	out["items"] = names
	out["funds"] = report.salvage_funds
	out["report"] = report
	out["kind"] = VOID if not report.salvage.is_empty() or report.salvage_funds > 0 else VOID_EMPTY
	return out


## 局档版本比现在新（主件是新版时不退回上一份，免得旧档回写新版）
static func _newer(text: String) -> bool:
	if text == "":
		return false
	var parsed: Variant = JSON.parse_string(text)
	return parsed is Dictionary and int((parsed as Dictionary).get("version", -1)) > RunState.SAVE_VERSION


## 局档摘要：档位 + 文件内容的 md5（挪成备份后不变）
static func digest(slot: int, text: String) -> String:
	return "%d.%s" % [slot, text.md5_text().substr(0, 16)]


## 打捞并备份。[param notice] = 修复提示开关；[param source] 空 = 当前局档，给备份文件路径 = 从备份补入账（不再挪）。
## 返回 [code]{kind, account, added, funds, backup, backup_state, notice, digest}[/code]：
## [code]account[/code] ok（这次入账）/ before（收据已有）/ failed（局外没写成，什么都没放）/ none（没有可捞的）/ refused；
## [code]backup_state[/code] ok / failed / kept（规则上不挪，或局外没写成、原件留着重试）/ source（本来就是备份）
static func salvage(f: GameFlow, notice: bool = true, source: String = "") -> Dictionary:
	var seen := look(f, source)
	var out := {"kind": seen["kind"], "account": "refused", "added": 0, "funds": 0, "backup": "", "backup_state": "kept",
		"notice": false, "digest": seen["digest"]}
	if not [VOID, VOID_EMPTY, BROKEN].has(String(seen["kind"])):
		return out
	var report: SaveReport = seen["report"] if seen["report"] != null else SaveReport.new()
	if seen["kind"] != VOID:
		out["account"] = "none"
	elif bool(seen["receipt"]):
		out["account"] = "before"
	else:
		var key := StringName(RECEIPT + String(seen["digest"]))
		var copy := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
		var raws: Array = report.salvage.duplicate(true)
		if copy != null:
			_apply(copy, raws, f.items, report.salvage_funds, key, SaveReport.new())
		if copy != null and MetaSave.write(copy, f.meta_path) == OK:
			out["added"] = _apply(f.meta, raws, f.items, report.salvage_funds, key, report)
			out["funds"] = report.salvage_funds
			out["account"] = "ok"
			report.salvaged = true
		else:
			out["account"] = "failed"
	report.salvage.clear()
	var settled := ["ok", "before"].has(String(out["account"]))
	if source != "":
		out["backup_state"] = "source"
	elif settled or (f.slots != null and out["account"] != "failed"):
		var to := f.slots.backup(f.slot, "run") if f.slots != null else SaveSlots.backup_file(f.save_path)
		out["backup"] = to
		out["backup_state"] = "ok" if to != "" else "failed"
		f.run_backup = to
	var tell: bool = out["account"] == "ok" or (seen["kind"] != VOID and not report.is_empty())
	if notice and tell:
		if f.slots != null and report.append_to(f.slots.repair_path(f.slot)) == OK:
			out["notice"] = true
			f._repair_text = ""
	return out


## 放进仓库 + 折钱 + 收据；返回进仓库几件
static func _apply(m: MetaState, raws: Array, items: ItemDatabase, funds: int, key: StringName, report: SaveReport) -> int:
	var n := m.salvage(raws.duplicate(true), items, report)
	m.funds += funds
	m.set_flag(key)
	return n


## 这一位的局档备份（新的在后）：[code]<run.json>.<秒>.bak[/code]
static func backups(f: GameFlow) -> Array:
	var dir := f.save_path.get_base_dir()
	var stem := f.save_path.get_file() + "."
	var out: Array = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for n in DirAccess.get_files_at(dir):
		if n.begins_with(stem) and n.ends_with(".bak") and not n.contains(".v"):
			out.append(dir.path_join(n))
	out.sort()
	return out
