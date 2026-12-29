## 玩家的设置：怎么看、怎么玩的偏好，不是玩到哪（进度在 [MetaState]）。跨局、跨存档位。
##
## 加设置项就是加字段；存 `user://settings.json`，带版本号，读不到就用默认值（没有设置文件不是错）。
## 109（作者定）：原来的「离开点时地上提醒档位」随提示一起删了 —— 旧文件里的那几个键 `from_dict` 不读，不用升版本
class_name GameSettings
extends RefCounted

const SAVE_VERSION := 1
const DEFAULT_PATH := "user://settings.json"

## 109：战斗回放能选的倍速（[BattleView] 的切速按钮在这几档里转）
const BATTLE_SPEEDS: Array[float] = [1.0, 2.0, 4.0]

## 084（作者定）：拿走战利品 / 容器里最后一件之后要不要自动关那一屏。默认不关，手动关
var loot_auto_close: bool = false
## 084：节点浮窗预览 —— 不管章节开没开（`ChapterDef.node_tooltips`，第二章才开）都显示。给作者与开发期看效果用，默认关
var node_tooltips_preview: bool = false
## P06-1 试验开关（开发区）：开着时新局发一只信使背囊到地上，背包里右键它可以远程托付。默认关；关着时原来的托付、已交出去的、待领照旧
var p06_entrust: bool = false
## 085：界面语言 "zh" / "en"。主菜单点一下切，[UiText] 跟着读；不认识的值回落中文
var language: String = "zh"
## 089：当前用的存档位（1～3）
var save_slot: int = 1
## 各局共用的模块开关，ID 与作用见 GameFlow.module_switches。
## Shared run overrides. See GameFlow.module_switches for IDs and effects.
var module_switches: Dictionary = {}
## MOD-04：读设置时值不是布尔的键 → 原值（只报告，不存盘；这些键按关处理，见 [RunModuleManifest]）
var module_switch_bad: Dictionary = {}
## 091（作者定 10.2 第 4 条）：老手的「全部解锁」—— 章节 / 难度 / 道具不看解锁；代价是成就不计
var unlock_all: bool = false
## 2026-10-22（作者）：**名字全显** —— 百科里本来会把图鉴没点亮的道具名遮成「？」（配方行、相关道具、反应表都遮），
## 勾上之后一律显示真名。默认关 = 照旧隐藏（保护剧透）；开着等于自己放弃那层保护
var reveal_names: bool = false
## HINT-01：第一次遇到新东西时旁边说一句（[FirstMetNote]、[method GameScreen.say_once]）
var first_hints: bool = true
## 091（作者定）：背景底色的 id。
##
## 101 第 5 刀：设置层只管「是个非空字符串」—— **哪些 id 存在是界面的事**（`UiPalette.BG_THEMES`），
## 认不出来的 id 由界面兜底成它的默认底色（`UiPalette.apply` / `UiPalette.bg`）。空串 = 用界面的默认
var bg_theme: String = ""
## 109（作者定）：战斗倍速跨局继承 —— 在战斗里切一次，下一场（下一局、重开游戏）照这个速度开场。只认 [constant BATTLE_SPEEDS] 里的值
var battle_speed: float = 1.0
## 117（作者定）：战斗的内部日志与回放存档（user://battle_logs）。242 补充二起默认开（[method BattleArchive.default_on]）；
## 开关只在开发包的设置里，玩家包一律按开算（[method trace_on]）
var battle_trace: bool = BattleArchive.default_on()
## 150 补 2（作者定）：调试模式 —— 开着时地图屏摆出只给开发看的组件（事件日志等，布局里 `debug_only` 的那几件）。
## 现在默认开；发布版把这里的默认改成关（一处改）
var debug_mode: bool = DEBUG_MODE_DEFAULT
const DEBUG_MODE_DEFAULT := true
## 301（作者 2026-11-11：结算页左下角的信力记录对玩家隐藏）：开发包设置里的开关，默认关；关着结算页不摆那一行，记录文件照写
var faith_pace_shown: bool = false
## 154 补充一：改过的键 —— 动作名 → 键码数组（文件里也可以写键名，如 "Enter"）。空 = 全用 `project.godot` 的默认。
## 设置层只存；哪些动作能改、怎么盖到 InputMap 上是界面的事
var key_bindings: Dictionary = {}
## 157：换屏淡入（叠层 0.15 秒、底屏 0.2 秒）。设置屏一个开关
var ui_fades: bool = true
## 157 补：光标材质 "mithril" / "iron" / "leather"（铠甲手套三套，作者定秘银默认）。设置层只存非空字符串，认不认得由界面管
var cursor_skin: String = "mithril"
## 反馈：地图缩放全局沿用 —— 玩家上次滚轮定下的缩放，下次进图（任何一张）照用；0 = 没定过，进图自动按点距定。F 键看全图时清回 0
var map_zoom: float = 0.0
## 172：窗口模式 "windowed" / "fullscreen"（认不出的回窗口）；首次启动默认窗口（待定 3 A）
var window_mode: String = "windowed"
## 172：窗口分辨率，[constant RESOLUTIONS] 里的一档；ZERO = 没定过，启动时按屏幕挑（界面层套到窗口上）
var resolution: Vector2i = Vector2i.ZERO
## 204：音效 / 音乐音量（0～1，线性；0 = 静音）。界面层套到总线上（`Audio.apply`）；音乐那行等第一首曲子再在设置屏露出来
var sfx_volume: float = 0.8
var music_volume: float = 0.6
## 258（作者 2026-10-27 定）：界面字号三档 small / medium / large（×1.0 / 1.125 / 1.25，主菜单不跟）；默认中，老设置文件没这项也按中。
## 设置层只存认得的档名，倍率怎么套是界面的事（`UiTheme.set_text_size`）
var text_size: StringName = &"medium"
## 260 补充六（作者 2026-10-29 16:11）：家页军功碑碑额的写法 —— true 罗马数字、false 阿拉伯数字带 K / M / B；点碑额切换。
## 作者 2026-12-05：默认改成阿拉伯数字。老设置文件每次存盘都写了 stele_roman，分不清是不是玩家自己点的，
## 所以只在 [member stele_numeral_picked]（点过碑额）为真时才读它，否则一律按默认
var stele_roman: bool = false
## 作者 2026-12-05：玩家点过碑额换过写法没有（点过之后照玩家选的记住）
var stele_numeral_picked: bool = false
## 272（作者 2026-11-04）：战斗屏的战记栏开着没有（默认开；控制条上的「战记」键收合，下一场照这个）
var battle_log_open: bool = true
## 局内界面布局方案 §4.1：日晷上一直刻着剩余数（默认关 = 剩得少时才刻，平时停上去看悬浮窗）
var dial_number_always: bool = false
## 作者 2026-12-29：界面上写罗马数字的地方用罗马（默认）还是阿拉伯。只管原来就写罗马数字的那些（日晷、契约、倍速、法杖轮读……）。
## 军功碑另有自己的点按切换（[member stele_roman]），拨成阿拉伯时它跟着变
var roman_numerals: bool = true:
	set(v):
		roman_numerals = v
		if not v:
			stele_roman = false
## 作者 2026-11-21：地图左下的图例放下着（默认放下；点「图例」像卷轴一样卷起）
var legend_open: bool = true
## 作者 11-27（确认清单 85 A）：地图左上那块石板的「状态」「委托」两节各自展开着没有（默认展开；点节标题右边的圆钮收起，下一局照旧）
var status_open: bool = true
var commissions_open: bool = true
## 作者 2026-11-19：离开一个点时地上还有东西就先问一句（默认开；问的时候勾「不再提醒」或在设置里关）
var leave_ground_warn: bool = true
## SEEN-01：见过的事件、箱子也照头一次那样慢慢来
var seen_slow: bool = false
## 435（作者 12-05）：战斗回放里的伤害统计展开着没有（默认展开；点标题右边的圆钮收成一条）
var damage_meter_open: bool = true
## 作者 2026-12-25：打完后战报放大盖住两边（关了就停在棋盘，按【战报】照样能看）
var battle_report_grow: bool = true
## 作者 2026-12-25：战报上面那句简短评价，单独一个开关
var battle_verdict: bool = true
## 大地之神六项试验各自的开关（原来共用 `earth_trial` 一个）。LIVE-EARTH-01（作者 12-24 选「六项都放行」）：都默认开；
## 只在开发包的设置里能拨，互不影响
## 万神院「免费试摆」，窗里可「再借一面盾」
var earth_free_trial: bool = true
## 战后写大地守护给了谁
var earth_battle_facts: bool = true
## 普通选牌时试用「分担防护」，发现后跨局保留。出发时定，局中改了只管下一趟
var earth_share: bool = true
## 神坛改信前先看取舍
var earth_convert_preview: bool = true
## 地图背包里拖盾看守护变化。出发时定
var earth_drag_preview: bool = true
## 质变选牌时用自己的背包试摆。出发时定
var earth_pack_layout: bool = true
const EARTH_SWITCHES: Array[String] = ["earth_free_trial", "earth_battle_facts", "earth_share", "earth_convert_preview", "earth_drag_preview", "earth_pack_layout"]
## 放行之前的设置文件里六项都写着关，不是谁选的：没有这个键就当六项都开着，存过一次以后照文件里的来
const EARTH_LIVE := "earth_live"
## 六项一起拨：设成真 / 假 = 六项都改；读出来为真 = 六项都开着。不单独写进文件
var earth_trial: bool:
	get:
		return EARTH_SWITCHES.all(func(k: String) -> bool: return bool(get(k)))
	set(value):
		for k in EARTH_SWITCHES:
			set(k, value)
## P07-L1-19 候选开关：三名基础角色每趟借包（开局页摆借包、不叠发首赠）。默认关；只在开发包的设置里能拨。
## 与大地那几项分开：借包改的是开局棋盘，别的候选正式路线按原首赠摆法
var expedition_bags: bool = false
## 一线（P07-L1）候选各自的开关，和大地六项互不牵连。都默认关；只在开发包的设置里能拨；出发时定
## 神的线索与试用：万神院「下次暂避」（L1-01）、狩猎分标（L1-03）、日神借明（L1-05）、蛮神压怒（L1-10）、自然接枝（L1-11）、
## 技巧让手（L1-12），以及万神院里这些玩法的免费演练目录与分组（L1-06 / L1-13）
var p07_faith_runs: bool = false
## 战前行动：固定战点逃跑与留点（L1-16）、偷取接真实掉落（L1-17）、安德烈乌斯十牌（L1-18）
var p07_encounter: bool = false
const P07_SWITCHES: Array[String] = ["p07_faith_runs", "p07_encounter"]

## 读回来只转成布尔的开关（字段名 = 文件里的键；文件里没有 = 字段的默认值）
const BOOLS: Array[String] = ["loot_auto_close", "node_tooltips_preview", "unlock_all", "reveal_names", "first_hints", "battle_trace", "debug_mode", "faith_pace_shown", "ui_fades", "roman_numerals", "stele_roman", "stele_numeral_picked", "battle_log_open", "dial_number_always", "legend_open", "leave_ground_warn", "seen_slow", "status_open", "commissions_open", "damage_meter_open", "battle_report_grow", "battle_verdict", "expedition_bags", "p06_entrust",
	"earth_free_trial", "earth_battle_facts", "earth_share", "earth_convert_preview", "earth_drag_preview", "earth_pack_layout",
	"p07_faith_runs", "p07_encounter"]
const TEXT_SIZES: Array[StringName] = [&"small", &"medium", &"large"]

## 172：认得的窗口模式；全屏 = 无边框铺满桌面（待定 4 A）
const WINDOW_MODES: Array[String] = ["windowed", "fullscreen"]
## 172：分辨率档位 —— 市面主流的 16:9 五档、16:10 三档，组内从小到大；超宽屏不列专档（待定 1 A）。
## 表放设置层（读档要校验），哪档放得进屏幕、怎么套到窗口归界面层
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
	Vector2i(1280, 800), Vector2i(1920, 1200), Vector2i(2560, 1600),
]


## 186：调试模式此刻生效没有 —— 玩家包里永远关着（[DevGate]），存档里记的值不动
func debug_on() -> bool:
	return DevGate.on() and debug_mode


## 242 补充二：这一局记不记战斗日志。玩家包没有开关，旧版本存下的「关」（那时导出包默认关）不算数
func trace_on() -> bool:
	return battle_trace or not DevGate.on()


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"loot_auto_close": loot_auto_close,
		"node_tooltips_preview": node_tooltips_preview,
		"p06_entrust": p06_entrust,
		"language": language,
		"save_slot": save_slot,
		"module_switches": module_switches.duplicate(),
		"unlock_all": unlock_all,
		"reveal_names": reveal_names,
		"first_hints": first_hints,
		"bg_theme": bg_theme,
		"battle_speed": battle_speed,
		"battle_trace": battle_trace,
		"debug_mode": debug_mode,
		"faith_pace_shown": faith_pace_shown,
		"key_bindings": key_bindings.duplicate(true),
		"ui_fades": ui_fades,
		"cursor_skin": cursor_skin,
		"map_zoom": map_zoom,
		"window_mode": window_mode,
		"resolution": [resolution.x, resolution.y],
		"sfx_volume": sfx_volume,
		"music_volume": music_volume,
		"text_size": String(text_size),
		"stele_roman": stele_roman,
		"stele_numeral_picked": stele_numeral_picked,
		"battle_log_open": battle_log_open,
		"dial_number_always": dial_number_always,
		"roman_numerals": roman_numerals,
		"legend_open": legend_open,
		"status_open": status_open,
		"commissions_open": commissions_open,
		"leave_ground_warn": leave_ground_warn,
		"seen_slow": seen_slow,
		"damage_meter_open": damage_meter_open,
		"battle_report_grow": battle_report_grow,
		"battle_verdict": battle_verdict,
		"expedition_bags": expedition_bags,
		EARTH_LIVE: true,
		"earth_free_trial": earth_free_trial,
		"earth_battle_facts": earth_battle_facts,
		"earth_share": earth_share,
		"earth_convert_preview": earth_convert_preview,
		"earth_drag_preview": earth_drag_preview,
		"earth_pack_layout": earth_pack_layout,
		"p07_faith_runs": p07_faith_runs,
		"p07_encounter": p07_encounter,
	}


static func from_dict(d: Dictionary) -> GameSettings:
	var s := GameSettings.new()
	if int(d.get("version", -1)) != SAVE_VERSION:
		return s
	for k in BOOLS:
		s.set(k, bool(d.get(k, s.get(k))))
	if not d.has(EARTH_LIVE):
		s.earth_trial = true
	if bool(d.get("earth_trial", false)) and not (EARTH_SWITCHES + P07_SWITCHES).any(func(k: String) -> bool: return d.has(k)):
		for k in P07_SWITCHES:
			s.set(k, true)     # 拆开之前，一线候选也挂在那一个开关上：老文件照旧开着
	if not s.stele_numeral_picked:
		s.stele_roman = false     # 作者 12-05：没点过碑额的老文件，按新默认（阿拉伯）
	var lang := String(d.get("language", "zh"))
	s.language = lang if UiText.LANGS.has(lang) else "zh"
	if d.get("module_switches") is Dictionary:
		for key in d.module_switches:
			if key is String and not key.is_empty():
				s.module_switches[key] = d.module_switches[key] is bool and d.module_switches[key]
				if not d.module_switches[key] is bool:
					s.module_switch_bad[key] = d.module_switches[key]
	s.save_slot = clampi(int(d.get("save_slot", 1)), 1, SaveSlots.COUNT)
	s.bg_theme = String(d.get("bg_theme", ""))     # 认不认得由界面管（101 第 5 刀）
	s.battle_speed = normalize_speed(float(d.get("battle_speed", 1.0)))
	s.key_bindings = read_bindings(d.get("key_bindings", {}))
	var skin := String(d.get("cursor_skin", "mithril"))
	s.cursor_skin = skin if skin != "" else "mithril"
	s.map_zoom = normalize_zoom(float(d.get("map_zoom", 0.0)))
	var mode := String(d.get("window_mode", "windowed"))
	s.window_mode = mode if WINDOW_MODES.has(mode) else "windowed"
	s.resolution = normalize_resolution(d.get("resolution", []))
	# 224 补充三：187 的「棋盘格线」设置删了（格线常开），旧存档里的 show_grid 键照旧忽略
	s.sfx_volume = clampf(float(d.get("sfx_volume", 0.8)), 0.0, 1.0)
	s.music_volume = clampf(float(d.get("music_volume", 0.6)), 0.0, 1.0)
	var tier := StringName(String(d.get("text_size", "medium")))
	s.text_size = tier if TEXT_SIZES.has(tier) else &"medium"
	return s


## 172：文件里的 `[宽, 高]` → 档位；不是两个数、不在 [constant RESOLUTIONS] 里的回 ZERO（启动时重挑）
static func normalize_resolution(raw: Variant) -> Vector2i:
	if not (raw is Array) or (raw as Array).size() != 2:
		return Vector2i.ZERO
	var r := Vector2i(int(raw[0]), int(raw[1]))
	return r if RESOLUTIONS.has(r) else Vector2i.ZERO


## 地图缩放：非正数 = 没定过（0）；其余夹到 0.3～2.5（和地图视图的上下限一致）
static func normalize_zoom(z: float) -> float:
	return 0.0 if not (z > 0.0) else clampf(z, 0.3, 3.0)


## 154 补充一：读改键表 —— 不是字典、动作名空、键表不是数组的都扔掉；键名换成键码，认不出来的键扔掉，一个都不剩的动作扔掉
static func read_bindings(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for action in raw:
		var keys = (raw as Dictionary)[action]
		if String(action) == "" or not (keys is Array):
			continue
		var codes: Array[int] = []
		for k in keys:
			var code := keycode_of(k)
			if code > 0 and not codes.has(code):
				codes.append(code)
		if not codes.is_empty():
			out[String(action)] = codes
	return out


## 设置文件里的一个键：键码数字，或键名（`"Enter"`、`"Space"`、`"F"`）。认不出来返回 0
static func keycode_of(v: Variant) -> int:
	if v is int or v is float:
		return int(v)
	if v is String:
		return int(OS.find_keycode_from_string(String(v)))
	return 0


## 109：不在 [constant BATTLE_SPEEDS] 里的倍速（旧文件、手改过的怪数）回 1×，别让回放被拖成 0× 或 3×
static func normalize_speed(v: float) -> float:
	for sp in BATTLE_SPEEDS:
		if is_equal_approx(v, sp):
			return sp
	return 1.0


## 测试用（复测 10-21 第 3 条）：非空时，凡是读写默认路径（玩家真实的设置文件）都改去这里。
## 测试入口设它，免得本机游戏切了英文、改了底色，跑全套就红
static var redirect: String = ""


static func _resolve(path: String) -> String:
	return redirect if path == DEFAULT_PATH and redirect != "" else path


## 读设置；没有文件、文件坏了、版本不对都返回默认值
## 173：读不出来先试上一份（`.prev`），再不行用默认
static func load_from(path: String = DEFAULT_PATH) -> GameSettings:
	path = _resolve(path)
	for p in [path, AtomicFile.prev_path(path)]:
		if FileAccess.file_exists(p):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(p))
			if parsed is Dictionary:
				return from_dict(parsed)
	return GameSettings.new()


## 173：原子写（[AtomicFile]）
func save_to(path: String = DEFAULT_PATH) -> Error:
	PerfMark.begin()
	var err := AtomicFile.write(_resolve(path), JSON.stringify(to_dict(), "  ", false) + "\n")
	PerfMark.end(PerfMark.SAVE)
	return err


static func remove(path: String = DEFAULT_PATH) -> void:
	AtomicFile.remove(_resolve(path))


## 作者 2026-10-17（内部文字不给玩家看）：是不是开发环境 —— 正式导出包（release / debug 模板）都不是。
## 开发入口、调参读数只在这里显示；不用 `OS.is_debug_build()`（debug 导出包里它也是真）
static func dev_build() -> bool:
	return DevGate.on()     # 186：同一个开关
