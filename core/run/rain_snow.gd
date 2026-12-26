## RAIN-SNOW-01 下雨、下雪和各图专属的天候（docs/plans/2026-12-25-weather-stagger-handle.md「天候」）：代替关掉的旧天候（[member Weather.enabled]）。
##
## - 每张图自己掷（作者 12-26）：每趟一半无天候，另一半在这张图的 [constant POOLS] 里等概率抽。
## - 回营换一次签（[member MetaState.weather] 的 [constant TRIP]），各图的天候由签和图算出来，不逐张记；
##   进图时写进 [member RunState.weather]，整局不变。两种的 id 和旧的下雨分开，带着旧天候在走的那一局不受影响。
## - 下雪：付过行动点的步子，每第 [constant SNOW_EVERY] 步多花 1 点（[member MapTravel.slow_every]），预览和真走同一处算。
## - 战斗里：下雨火焰伤害减、雷电伤害加，下雪寒冰伤害加，双方一样（[constant TAKEN]）。编战斗单位时写进双方的
##   [member CombatantSpec.taken_by_type]，战前估计和真打同一份；真实伤害不受影响。
class_name RainSnow
extends RefCounted

const RAIN := &"rainfall"
const SNOW := &"snowfall"
const KINDS: Array[StringName] = [RAIN, SNOW]
const TRIP := "trip"
## 哪张图会有哪几种；没列的图照 [constant KINDS]
const POOLS := {
	&"free_mode": [RAIN, Weather.GLOW],
	&"clockwork_hourglass": [RAIN, Weather.SLOW],
	&"thunder_ridge": [RAIN, SNOW, Weather.UPDRAFT],
	&"sunken_mine": [Weather.LOW_WATER],     # 在地下，没有雨雪
	&"frozen_ford": [SNOW, Weather.MILD],
	&"tangled_wood": [RAIN, Weather.SAP],
	&"stranded_hulk": [RAIN],
	&"post_road": [RAIN, SNOW],
}
const CLEAR_CHANCE := 0.5
const SNOW_EVERY := 3
## 战斗里某种伤害增减百分之几
const TAKEN := {RAIN: {"fire": -30.0, "lightning": 30.0}, SNOW: {"ice": 30.0}}


## 这张图这一趟是什么天；空 = 无天候。还没换过签的（新档、旧存档）按跑过几趟定
static func of(meta: MetaState, chapter: ChapterDef) -> StringName:
	if meta == null or not Weather.applies(chapter) or not Pace.open(meta, "weather"):
		return &""
	return roll(chapter.id, String(meta.weather.get(TRIP, str(meta.runs))))


## 一趟出征结束换签（和结算同一次落盘）。没走出起点的不算；签只看这一局，重新结算出来的也一样
static func after_run(meta: MetaState, run: RunState, visited: int) -> void:
	if meta != null and run != null and visited > 1 and Weather.applies(run.chapter):
		meta.weather[TRIP] = "%d:%s" % [run.run_seed, run.run_id]


static func roll(chapter: StringName, trip: String) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%s:sky" % [chapter, trip])
	if rng.randf() < CLEAR_CHANCE:
		return &""
	var pool: Array = POOLS.get(chapter, KINDS)
	return pool[rng.randi_range(0, pool.size() - 1)]


## 现在会出现的全部几种
static func all() -> Array[StringName]:
	var out := KINDS.duplicate()
	for pool: Array in POOLS.values():
		for kind: StringName in pool:
			if not out.has(kind):
				out.append(kind)
	return out


## 每几步多花 1 点；0 = 不多花
static func slow_every(kind: StringName) -> int:
	return SNOW_EVERY if kind == SNOW else 0


## 战斗里双方受到的各种伤害另加百分之几（伤害类型 → 百分数）；晴天和旧天候 = 空
static func taken(kind: StringName) -> Dictionary:
	return TAKEN.get(kind, {})


## 战斗里的效果，一行一条；没有 = 空
static func battle_text(kind: StringName) -> String:
	var rows := PackedStringArray()
	var by_type := taken(kind)
	for type: String in by_type:
		rows.append(UiText.t("weather.taken_%s" % type) % int(by_type[type]))
	return "\n".join(rows)


## 名字和效果，一行一条
static func tip(kind: StringName) -> String:
	var rows := PackedStringArray([UiText.t("weather.%s" % kind)])
	if kind == SNOW:
		rows.append(UiText.t("weather.snowfall_steps") % SNOW_EVERY)
	rows.append(battle_text(kind))
	return "\n".join(rows)
