## 战斗日志与回放存档的目录（117，作者定）：`user://battle_logs/`，一场三份同名文件 ——
## [codeblock]
## <时间>_<种子>_n<点>_<章节>_<对手>.jsonl         内部日志，一行一条（程序读，tools/replay_log.gd 排版）
## <时间>_<种子>_n<点>_<章节>_<对手>.txt           同一份，人读
## <时间>_<种子>_n<点>_<章节>_<对手>.replay.json   回放存档（BattleResult + 名字表 + 棋盘），开发工具的「战斗回放」翻它
## [endcodeblock]
## 只留最近 [constant KEEP] 场（按文件名 = 时间排，多的三份一起删）。写是 [BattleTraceWriter]，列 / 读 / 删在这里。
## 游戏里**没有入口**（作者定：不给玩家看），只有开发工具与命令行
class_name BattleArchive
extends RefCounted

const DIR := "user://battle_logs"
const KEEP := 200     # 242：50 → 200（三份一场约几十 KB，两百场不到十 MB）
const REPLAY_EXT := ".replay.json"
const TRACE_EXT := ".jsonl"
const TEXT_EXT := ".txt"
## 一份存档的三个文件后缀（回放、内部日志、文字稿）
const EXTS := [REPLAY_EXT, TRACE_EXT, TEXT_EXT]
const VERSION := 1

## 总开关。测试入口（tests/run_tests.gd）开跑前关掉，免得几百场测试战斗写满测试的 user://；测 117 的套件自己开
static var enabled: bool = true


## 设置里「战斗日志」的默认值。242 补充二（架构线定）：玩家版也记 —— 恒为开（原先跟 [DevGate] 走、导出包默认关）。
## 开关仍只在开发区（117：游戏里没有入口），玩家经设置「老手」区的「导出平衡数据」把它带走
static func default_on() -> bool:
	return true


## 目录里全部场次的文件名主干（不带扩展名），按名字 = 时间升序
static func stems(dir: String = DIR) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	var seen := {}
	for f in d.get_files():
		var stem := _stem_of(f)
		if stem != "" and not seen.has(stem):
			seen[stem] = true
			out.append(stem)
	out.sort()
	return out


static func _stem_of(file: String) -> String:
	for ext in EXTS:
		if file.ends_with(ext):
			return file.substr(0, file.length() - String(ext).length())
	return ""


## 回放存档列表，**新的在前**：`[{path, stem, when, chapter, node, enemy, winner, duration}]`。读不了的文件跳过。
## 236：先等手上那一场写完（刚打完的那场也列得出来）
static func list(dir: String = DIR) -> Array[Dictionary]:
	BattleTraceWriter.flush()
	var out: Array[Dictionary] = []
	var all := stems(dir)
	all.reverse()
	for stem in all:
		var path := dir.path_join(stem + REPLAY_EXT)
		if not FileAccess.file_exists(path):
			continue
		var r := load_replay(path)
		if r.is_empty():
			continue
		var res: Dictionary = r.get("result", {})
		out.append({"path": path, "stem": stem, "when": String(r.get("when", "")), "chapter": String(r.get("chapter", "")),
			"node": int(r.get("node", -1)), "enemy": String(r.get("enemy", "")),
			"winner": int(res.get("winner", -1)), "duration": int(res.get("duration", 0))})
	return out


## 读一场回放存档：元数据照原样，`names` / `boards` / `result` 还原成写入时的类型（int 键、定点整数）。坏文件返回空
static func load_replay(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()     # 实例的 parse 不往控制台喷错 —— 坏文件是常态（写到一半被杀），跳过就好
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var parsed = json.data
	if not (parsed is Dictionary) or int(parsed.get("version", -1)) != VERSION:
		return {}
	var out: Dictionary = parsed
	var raw = out.get("result", null)
	if not (raw is Dictionary and raw.has("type")):     # MOD-364 r3：不是 JSON.from_native 写出的那场就不往下转（转了会往控制台报错）
		return {}
	for key in ["names", "boards", "result"]:
		out[key] = JSON.to_native(out.get(key, null))
	if not (out["result"] is Dictionary):
		return {}
	return out


## 回放存档里的那场 → [BattleResult]（[param buff_defs]：buff id → [BuffDef]，查不到的 buff 不画图标）
static func result_of(replay: Dictionary, buff_defs: Dictionary = {}) -> BattleResult:
	var d = replay.get("result", null)
	return BattleResult.from_dict(d, buff_defs) if d is Dictionary else null


## 只留最近 [param keep] 场：多出来的（最旧的）三份文件一起删。返回删了几场。
## MOD-364：只数、只删认得出的归档（[method archives]：名字合格且三份齐全），按写入次序；目录里别的文件不碰
static func prune(dir: String = DIR, keep: int = KEEP) -> int:
	var all := archives(dir)
	var drop := all.size() - keep
	for i in maxi(0, drop):
		for ext in EXTS:
			var p := dir.path_join(all[i] + String(ext))
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
	return maxi(0, drop)


## MOD-364：认得出是这里写的归档的主干，**按写入次序**升序：先比时间，再比同一秒里的后缀数字（没后缀算 1；`-10` 在 `-9` 之后）。
## 认得出 = 名字是完整的 `<yyyymmdd-hhmmss>_<种子>_n<点>_<章节>_<对手>[-N]`、三份文件都在、回放存档读得出来（[method _is_replay]，与 [method load_replay] 同一标准）。
## 来源不明、缺件、内容不对的不算场次
static func archives(dir: String = DIR) -> Array[String]:
	return _ordered(dir, true)


## [method archives] 的实现。[param read] 为假时只看名字和三份齐全，不读内容 —— 给 [method new_stem] 在主线程上挑序号用
## （读两百份回放要半秒多；名字合格的外来文件只会让序号往后跳，不影响次序，也不会被删）
static func _ordered(dir: String, read: bool) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	var files := {}
	for f in d.get_files():
		files[f] = true
	for stem in stems(dir):
		if not _stamped.search(stem):
			continue
		var whole := true
		for ext in EXTS:
			if not files.has(stem + String(ext)):
				whole = false
				break
		if whole and (not read or _is_replay(dir.path_join(stem + REPLAY_EXT))):
			out.append(stem)
	out.sort_custom(func(a: String, b: String) -> bool:
		var ka := _order(a)
		var kb := _order(b)
		if ka[0] != kb[0]:
			return ka[0] < kb[0]
		if ka[1] != kb[1]:
			return ka[1] < kb[1]
		return a < b)
	return out


## 完整的归档主干：`yyyymmdd-hhmmss_<种子>_n<点>_<章节>_<对手>`（各段只有字母、数字、下划线、减号，见 [method _safe]）
static var _stamped := RegEx.create_from_string("^\\d{8}-\\d{6}_[A-Za-z0-9-]+_n[A-Za-z0-9-]+_[A-Za-z0-9_-]+_[A-Za-z0-9_-]+$")


## 回放存档是不是本版、读得出来的一场：先读末尾几十个字节做快速排除（[BattleTraceWriter] 用 JSON.stringify 写，
## 键按字母排，最后两个键固定是 `"version":<本版>,"when":"<时间>"}`），过了再用 [method load_replay] 整份读一遍。
## MOD-364 r3：算不算场次、删不删，和开发工具列不列（[method list]）用同一个标准 —— 读不出来的同名文件不是这里写的
static func _is_replay(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var size := f.get_length()
	f.seek(maxi(0, size - 64))
	var tail := f.get_buffer(64).get_string_from_ascii()     # 末尾这段是纯 ASCII；截断处若落在多字节字里也不报错
	f.close()
	if _replay_tail.search(tail) == null:
		return false
	return not load_replay(path).is_empty()


static var _replay_tail := RegEx.create_from_string("\"version\":%d,\"when\":\"[^\"]*\"\\}$" % VERSION)


static var _suffix := RegEx.create_from_string("-(\\d+)$")


## 排序键：[时间, 同一秒里的序号（没后缀 = 1）]
static func _order(stem: String) -> Array:
	var m := _suffix.search(stem)
	return [stem.substr(0, 15), int(m.get_string(1)) if m != null else 1]


## 这场的文件主干：`<yyyymmdd-hhmmss>_<种子>_n<点>_<章节>_<对手>`；同一秒里第 N 场加 `-N`。
## MOD-364：序号接着这一秒已有（名字合格、三份齐的）主干里最大的往上数（腾空的名字不再复用，写入次序 = 排序次序）；三种后缀的同名文件、同名目录一律避开
static func new_stem(dir: String, info: Dictionary) -> String:
	var t := Time.get_datetime_dict_from_system()
	var stem := "%04d%02d%02d-%02d%02d%02d_%s_n%s_%s_%s" % [int(t["year"]), int(t["month"]), int(t["day"]),
		int(t["hour"]), int(t["minute"]), int(t["second"]), _safe(str(info.get("run_seed", 0))), _safe(str(info.get("node", -1))),
		_safe(String(info.get("chapter", ""))), _safe(String(info.get("enemy", "")))]
	var n := 1
	for done in _ordered(dir, false):     # 只看名字：在主线程上跑，不整份读回放
		var k := _order(done)
		if k[0] == stem.substr(0, 15):
			n = maxi(n, int(k[1]) + 1)
	var out := stem if n == 1 else "%s-%d" % [stem, n]
	while _taken(dir, out):
		n += 1
		out = "%s-%d" % [stem, n]
	return out


static func _taken(dir: String, stem: String) -> bool:
	for ext in EXTS:
		var p := dir.path_join(stem + String(ext))
		if FileAccess.file_exists(p) or DirAccess.dir_exists_absolute(p):
			return true
	return false


## 文件名里只留字母、数字、下划线、减号
static func _safe(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or ch == "_" or ch == "-":
			out += ch
	return out if out != "" else "x"
