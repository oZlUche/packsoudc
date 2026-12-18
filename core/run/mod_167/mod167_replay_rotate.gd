## MOD-167：新局首场回放与旧回放保留。原流程（[method GameFlow._record_replay]）在新局第一场写之前就
## [method RunReplays.keep_only] 删掉这个存档位上别的局，首写失败就两头都没了。这里改成：
##   先写这一场 → 读回确认可读 → 再按原保留范围（这个存档位只留这一局）删别的局。
## 无存档位、开关关着、取消、首写失败或写出来读不回，都不删上一次有效回放。
## 删旧局失败只记下还剩哪些目录，之后 [method recover]（或下一场写成后）只重做清理，不重写这一场。
## 只碰 [code]<slot_dir>/replays[/code] 下面；回放格式与统计账都不改（写和读都走 [RunReplays]）。
class_name Mod167ReplayRotate
extends RefCounted

const NO_SLOT := "mod167:no_slot"
const OFF := "mod167:off"
const CANCELLED := "mod167:cancelled"
const WRITE_FAILED := "mod167:write_failed"
const UNREADABLE := "mod167:unreadable"
const NO_VALID := "mod167:no_valid_replay"     # 这一局还没有一份读得回的回放：不清理


## 记一场并轮换。返回 [code]{ok, why, path, clean, pruned, left}[/code]：[code]ok[/code] = 这一场写成且读得回，
## [code]clean[/code] = 别的局也删干净了；
## [code]pruned[/code] 这次删掉的别局目录名，[code]left[/code] 想删没删掉的（下次 [method recover] 再删）
static func write(slot_dir: String, run_id: String, result: BattleResult, info: Dictionary, player: CombatantSpec,
		enemy: CombatantSpec, items: ItemDatabase, on: bool = true, cancelled: bool = false) -> Dictionary:
	var out := {"ok": false, "why": "", "path": "", "clean": false, "pruned": [], "left": []}
	if slot_dir == "":
		out["why"] = NO_SLOT
		return out
	if not on:
		out["why"] = OFF
		return out
	if cancelled:
		out["why"] = CANCELLED
		return out
	var dir := RunReplays.dir_of(slot_dir, run_id)
	var path := RunReplays.append(dir, result, info, player, enemy, items)
	if path == "":
		out["why"] = WRITE_FAILED
		out["left"] = others(slot_dir, run_id)
		return out
	if RunReplays.read(path).is_empty():
		_drop_file(path)     # 读不回的这份不占序号；别的局照旧留着
		out["why"] = UNREADABLE
		out["left"] = others(slot_dir, run_id)
		return out
	out["path"] = path
	var c := recover(slot_dir, run_id)
	out["ok"] = true
	out["clean"] = c["ok"]
	out["pruned"] = c["pruned"]
	out["left"] = c["left"]
	return out


## 只重做清理：这一局至少有一份读得回的回放，才删这个存档位上别的局。可以反复调，删干净后什么也不做。
## 返回 [code]{ok, why, pruned, left}[/code]
static func recover(slot_dir: String, run_id: String) -> Dictionary:
	var out := {"ok": false, "why": "", "pruned": [], "left": []}
	if slot_dir == "":
		out["why"] = NO_SLOT
		return out
	if valid(RunReplays.dir_of(slot_dir, run_id)) == 0:
		out["why"] = NO_VALID
		out["left"] = others(slot_dir, run_id)
		return out
	var root := slot_dir.path_join(RunReplays.DIR_NAME)
	for d in others(slot_dir, run_id):
		if _drop_dir(root.path_join(d)):
			(out["pruned"] as Array).append(d)
		else:
			(out["left"] as Array).append(d)
	out["ok"] = (out["left"] as Array).is_empty()
	return out


## 这一局目录名（与 [method RunReplays.dir_of] 一致）
static func run_dir_name(run_id: String) -> String:
	return run_id if run_id != "" else "run"


## 这个存档位上别的局的回放目录名（排好序）
static func others(slot_dir: String, run_id: String) -> Array:
	var root := slot_dir.path_join(RunReplays.DIR_NAME)
	var out: Array = []
	if slot_dir == "" or not DirAccess.dir_exists_absolute(root):
		return out
	var keep := run_dir_name(run_id)
	for d in DirAccess.get_directories_at(root):
		if d != keep:
			out.append(d)
	out.sort()
	return out


## 一个局目录里读得回的回放有几份
static func valid(dir: String) -> int:
	var n := 0
	if not DirAccess.dir_exists_absolute(dir):
		return 0
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json") and not RunReplays.read(dir.path_join(f)).is_empty():
			n += 1
	return n


## 存档位一览：[code]{run, runs: {目录名: 可读份数}, others, pending}[/code]；pending = 这一局已有可读回放但别的局还在
static func status(slot_dir: String, run_id: String) -> Dictionary:
	var root := slot_dir.path_join(RunReplays.DIR_NAME)
	var runs := {}
	if slot_dir != "" and DirAccess.dir_exists_absolute(root):
		for d in DirAccess.get_directories_at(root):
			runs[d] = valid(root.path_join(d))
	var rest := others(slot_dir, run_id)
	var mine := int(runs.get(run_dir_name(run_id), 0))
	return {"run": mine, "runs": runs, "others": rest, "pending": mine > 0 and not rest.is_empty()}


static func _drop_file(path: String) -> void:
	DirAccess.remove_absolute(path)
	RunReplays._live.erase(path)


## 删一个别局目录（只删文件再删空目录，和原 keep_only 一样不往下钻）；删不掉返回 false
static func _drop_dir(sub: String) -> bool:
	for f in DirAccess.get_files_at(sub):
		if DirAccess.remove_absolute(sub.path_join(f)) == OK:
			RunReplays._live.erase(sub.path_join(f))
	return DirAccess.remove_absolute(sub) == OK and not DirAccess.dir_exists_absolute(sub)
