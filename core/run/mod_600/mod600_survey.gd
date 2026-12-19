## MOD-600：样本与对照。自由模式原配置副本按规模（small / medium / large）；耗尽例把上限压到「原本成图的前一次」；
## 反例把 rest 从必须型里拿掉（早停前提确认不了，必须照走完整流程）。
class_name Mod600Survey
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["small", "medium", "large"]
## 卡上点名的耗尽例（large）
const EXHAUST := [5324, 5333, 5365]


static func config(scale: String) -> RingMapConfig:
	var base: RingMapConfig = (load(CHAPTER) as ChapterDef).map_source.generator_config
	var c: RingMapConfig = base.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


## 反例：rest 不再是必须型
static func no_rest_mandatory(scale: String) -> RingMapConfig:
	var c := config(scale)
	var m: Array[StringName] = []
	for t in c.mandatory_types:
		if t != &"rest":
			m.append(t)
	c.mandatory_types = m
	return c


## 原 generate 用几次成图（成不了返回 -1；只在知道会成图时调）
static func attempts_to_success(cfg: RingMapConfig, s: int) -> int:
	var o := Mod600Retry.original(cfg, s, MapGenerator.MAX_ATTEMPTS)
	return int(o.attempts_used) if String(o.dict) != "" else -1


## 一根种子三条走法都跑（replay 补齐诊断），各自与 full 比首个差异；with_original 时再拿原 generate 对照 full
static func case_of(cfg: RingMapConfig, s: int, attempts: int, with_original: bool) -> Dictionary:
	var full := Mod600Retry.run(cfg, s, attempts, "full")
	var rep := Mod600Retry.run(cfg, s, attempts, "replay")
	var rep_us_before := int(rep.us)
	var diag_us := Mod600Retry.diagnose(rep)
	var rd := Mod600Retry.run(cfg, s, attempts, "roads")
	var out := {"seed": s, "attempts": attempts, "full": full, "replay": rep, "roads": rd, "diag_us": diag_us, "replay_us": rep_us_before,
		"d_replay": Mod600Retry.first_diff(full, rep), "d_roads": Mod600Retry.first_diff(full, rd), "orig": {}, "d_orig": ""}
	if with_original:
		var o := Mod600Retry.original(cfg, s, attempts)
		out.orig = o
		var why: PackedStringArray = []
		if String(o.dict) != String(full.dict):
			why.append("成图")
		if int(o.attempts_used) != int(full.attempts_used):
			why.append("尝试次数")
		if o.tally != full.tally:
			why.append("累计")
		out.d_orig = ", ".join(why)
	return out


## 一根种子的类别：首轮成功 / 只有覆盖拒绝 / 混合拒因 / 耗尽
static func kind_of(full: Dictionary) -> String:
	if full.graph == null:
		return "耗尽"
	if int(full.attempts_used) == 1:
		return "首轮成功"
	for row in full.rows:
		for f in row.failures:
			if String(f[0]) != "coverage":
				return "混合拒因"
	return "只有覆盖拒绝"


## 反例二：撤离点两两至少隔 99 步（撤离环间每次都放不够），撤离环间那条和覆盖同次失败 —— 只补校验补不到它
static func wide_extract_gap(scale: String) -> RingMapConfig:
	var c := config(scale)
	c.extract_min_distance = 99
	return c
