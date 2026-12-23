## 一局的模块 —— [RunState] 的扩展点（101 第 0 刀，作者 2026-10-01 的要求：「流程控制器要能扩展、能加东西」）。
##
## **加一种玩法 = 一个子类 + 注册表一行 + 内容清单里一条，[RunState] 一行都不改。**
## 模块自带状态、自带存档、自己接线：`install` 里造自己的状态、订阅 [RunState] / [MapTravel] / [NodeEvents] 已有的信号
## （和侵蚀、猎手、信力一直以来的接法一样 —— 1.2 命令进信号出，逻辑层之间直接引用）。
## 基类只保证三件事：**装、存、读**。生命周期的钩子刻意不写在基类里：写了就得在 [RunState] 里逐个调，
## 那又回到了「每加一个玩法都要改 RunState」。
##
## 哪些模块装，三层叠加（[method RunState.install_modules]）：
## 1. 章节 [member ChapterDef.modules]（本体功能：保险箱、倒计时、神坛……），没列就用 [method RunModules.standard]；
## 2. 难度 [member DifficultyDef.mechanics]（069 的机制清单，[RunMechanic] 是本类的子类）；
## 3. 跑起来之后临时加的（事件、角色）：`run.install_module(m)`。
##
## 存档：[RunState.to_dict] 把每个模块的 [method to_dict] 存进 `modules[id]`；读档时先 [method restore] 分发、再 `install`
## —— 所以 `restore` 只收字典、要内容库才能还原的东西（容器里的道具）留到 `install` 里用 `run.items` 做。
## 新加模块 = 新键、带默认值，不用升存档版本（098 的规矩）。
@abstract
class_name RunModule
extends Resource

## 装进的那一局（[method install] 里记下；236：[method dispose] 时放掉，不然模块与局互相抓着、一局放不掉）
var _run: RunState = null

## 存档里的键、`run.module(id)` 的 id。返回空 = 不进 `modules` 存档（难度机制那种自己另有存档键的）
@abstract func id() -> StringName


## 把自己接进一局。开局与读档各一次，**必须幂等**。
## 这时 `run` 的骨架（地图、旅程、棋盘、节点事件）都已经造好；要给别人调用的能力自己挂上去
func install(_state: RunState) -> void:
	pass


## 开关与存档键分开，使用独立存档的难度机制也可以被过滤。
func switch_id() -> StringName:
	return id()


## 暂停保留实例和订阅顺序。新模块须拦截信号和直接写入口。
func can_pause() -> bool:
	return true


## 仅切换时调用，读档由 install 按 paused 设置初始状态。
func pause_changed() -> void:
	pass


var paused := false
## 已装过的章节资源即使已释放局引用，也不能把上局状态带进新局。
@warning_ignore("unused_private_class_variable")
var _used := false     # 只由 RunState.install_module 读写


## 自己的状态（进 `modules[id]`）。不存状态的模块不用覆盖
func to_dict() -> Dictionary:
	return {}


## 读档：`install` **之前**拿到自己上次存的那份。要内容库的还原留到 `install` 里做
func restore(_d: Dictionary) -> void:
	pass


## 236：这一局不要了（开了新局 / 读档盖掉，[method RunState.dispose]）—— 放掉对局的引用、断开自己接在局外的东西。
## 只解环，不存档、不发信号。覆盖时记得 `super()`
func dispose() -> void:
	_run = null
