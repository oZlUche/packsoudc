## RAIN-SNOW-01 下雨和下雪（docs/plans/2026-12-25-weather-stagger-handle.md「天候」）：代替关掉的十种旧天候（[member Weather.enabled]）。
##
## - 全营地同一片天，每次出征回来重掷一次；矿井在地下，没有天气。
## - 记在 [member MetaState.weather] 的 [constant CAMP]，进图时写进 [member RunState.weather]，整局不变。
##   两种的 id 和旧的下雨分开，带着旧天候在走的那一局不受影响。
## - 下雪：付过行动点的步子，每第 [constant SNOW_EVERY] 步多花 1 点（[member MapTravel.slow_every]），预览和真走同一处算。
## - 第 1 步：战斗里的元素增减还没做，等轮转架进了 main 再接。
class_name RainSnow
extends RefCounted

const RAIN := &"rainfall"
const SNOW := &"snowfall"
const KINDS: Array[StringName] = [RAIN, SNOW]
const CAMP := "camp"
## 在地下的图
const INDOORS: Array[StringName] = [&"sunken_mine"]

const RAIN_CHANCE := 0.25
const SNOW_CHANCE := 0.25
const SNOW_EVERY := 3


## 这张图现在是什么天；空 = 晴天
static func of(meta: MetaState, chapter: ChapterDef) -> StringName:
	if meta == null or not Weather.applies(chapter) or INDOORS.has(chapter.id) or not Pace.open(meta, "weather"):
		return &""
	if not meta.weather.has(CAMP):     # 旧存档头一次：按跑过几趟定，出征一次以后才记下来
		return roll("%d" % meta.runs)
	var kind := StringName(String(meta.weather[CAMP]))
	return kind if KINDS.has(kind) else &""


## 一趟出征结束（和结算同一次落盘）。没走出起点的不算；种子只看这一局，重新结算出来的也一样
static func after_run(meta: MetaState, run: RunState, visited: int) -> void:
	if meta != null and run != null and visited > 1 and Weather.applies(run.chapter):
		meta.weather[CAMP] = String(roll("%d:%s" % [run.run_seed, run.run_id]))


static func roll(salt: String) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(salt + ":sky")
	var at := rng.randf()
	if at < RAIN_CHANCE:
		return RAIN
	return SNOW if at < RAIN_CHANCE + SNOW_CHANCE else &""


## 每几步多花 1 点；0 = 不多花
static func slow_every(kind: StringName) -> int:
	return SNOW_EVERY if kind == SNOW else 0


## 名字和效果，一行一条
static func tip(kind: StringName) -> String:
	var out := UiText.t("weather.%s" % kind)
	if kind == SNOW:
		out += "\n" + UiText.t("weather.snowfall_steps") % SNOW_EVERY
	return out
