## 画一张 [MapGraph]，并把点击翻译成「点了哪个点 / 哪条路 / 哪个空位」。
##
## [b]它不改图。[/b] 改图是编辑器的事，走路是导航的事；两者都只听这里的信号。
## 形态相关的一切（点摆在哪、衬底画什么、哪里能加点）都问 [MapLayout]。
##
## 画布由布局按固定间距算出来，**不随视口缩放** —— 六环的图就是比四环大。
## 看不全靠拖（左键或中键拖动；左键要挪过 [constant DRAG_SLOP] 才算拖，没挪够松开算点）与缩放（滚轮，围着鼠标缩）；`fit()` 缩到刚好放下。
## 坐标分两套：布局给的是**画布坐标**，所有命中测试与信号都用它；
## 屏幕坐标只在 _gui_input 里出现一次，换算完就扔。
class_name MapView
extends Control

signal node_pressed(id: int, button: int, shift: bool)
## 鼠标移到某个点上 / 离开（-1）。沙盒用它做单步预览与路线加粗
signal node_hovered(id: int)
signal edge_pressed(edge: MapEdge, button: int)
signal slot_pressed(slot: Dictionary)
signal empty_pressed
## 476：制作器里把一个点拖到画布的某处松手（[member drag_nodes] 开着才有）
signal node_dropped(id: int, at: Vector2)
## 409：右键按下（左键没按着时；连走途中右键停）
signal right_pressed
## MARK-01：按住画路的键时，左键在点上按下、拖到了另一个点、松开
signal pen_pressed(id: int)
signal pen_dragged(id: int)
signal pen_released
## 玩家滚轮缩放了（游戏屏记进设置，下次进图沿用）
signal zoom_changed(zoom: float)
## 作者 11-28：走一步的那一跳播完了（进点的界面等它再开，见 [method GameDirector._on_screen_changed]）
signal hop_done
## 作者 11-30：棋子站定了（跳完、落地那一下也弹完；没有落地动画就跟着 [signal hop_done]）
signal settled

## KEYS-01：按键走到一个点上时框多大（半边，像素）
const KEY_HALF := 26.0

const NODE_RADIUS := 21.0     # 155：13 → 16，图标放大（作者：图案再大一点），外圈与命中都跟着它；作者 2026-11-22：地图整体放大，16 → 21
const SLOT_RADIUS := 5.0
const EDGE_PICK := 6.0
## 作者 2026-11-22：地图整体放大，连线 1.5 → 2.4（路线 ×2、加粗 ×4）
const EDGE_W := 2.4

## 这一章的手绘底图（[MapSkin]；空 = 照旧石板 / 纯色底）。设了就按它的深浅换字色
## 布局的底纹（同心环布局的整圈辅助圆、格子布局的网格）画不画。作者 2026-10-17：局内只画路，不画不是路的圆弧；地图编辑器打开
var show_backdrop: bool = false
## 仅局内启用，编辑器仍用原来的尺寸与辅助线。
var atlas := false
var legend_key: StringName = &"":
	set(value):
		if value != legend_key:
			legend_key = value
			queue_redraw()

const Stamp := preload("res://ui/map/atlas_stamp.gd")
const Sheet := preload("res://ui/map/atlas_sheet.gd")

var chapter_motes := preload("res://ui/map/chapter_motes.gd").new()
var skin: StringName = &"":
	set(v):
		skin = v
		_skin_tex = MapSkin.texture(v)
		_deco_tex = MapSkin.deco(v)
		_skin_light = _skin_tex != null and MapSkin.tone(v) == UiTheme.TONE_LIGHT
		_sync_paper()
		queue_redraw()
var _skin_tex: Texture2D = null
var _deco_tex: Texture2D = null
## 192：底图在画布坐标里占的矩形（[method MapSkin.paper_rect]）；没底图 / 没图是空矩形
var _paper: Rect2 = Rect2()
## 侵蚀雾（作者 11-30）：第一次有侵蚀才建；_fog_ms = 上一帧画雾的时刻（算这帧盖了多少）
var _fog: ErosionFog = null
var _fog_ms: int = 0
## 192：画布外的桌面（`assets/ui/map/desk.png` 平铺）与纸影
const ART_DESK := "map/desk"
const PAPER_SHADOW := Vector2(8, 10)
const PAPER_SHADOW_COLOR := Color(0, 0, 0, 0.35)
## 180 §4 入局转场（[MapScreen] 推这两个；平时 INF / 1）：节点与边按「离出生环几环」一环一环长出来 ——
## 离出生环 k 环的点长到 clamp(node_front − k, 0, 1)（点从圆心放大、边与危险圈按它的透明度）；挑出生点的遮罩在最后一环之后才盖上来
var node_front: float = INF:
	set(v):
		node_front = v
		queue_redraw()
## 装饰层（[method MapSkin.deco]）浮现几成
var deco_alpha: float = 1.0:
	set(v):
		deco_alpha = v
		queue_redraw()
var _skin_light := false
var graph: MapGraph = null:
	set(v):
		graph = v
		_layout = MapLayout.for_graph(v)
		if atlas and _layout is RingMapLayout:
			_layout.atlas_rings = _layout.level_count(v)
		_sync_paper()
		fit()       # 先整张看全；要看细节滚轮放大到原比例（1 键）

var selected_id: int = -1:
	set(v):
		selected_id = v
		queue_redraw()

## 画出还能加点的空位（编辑器开，游戏里关）
var show_free_slots: bool = false:
	set(v):
		show_free_slots = v
		queue_redraw()

## 476：左键按住节点拖 = 挪那个点（制作器开）；拖别处照旧挪视角
var drag_nodes: bool = false
var _drag_node: int = -1
var _drag_at := Vector2.ZERO
## 鼠标停在哪个空位上（INF = 没有）
var _hover_slot := Vector2.INF

## 把生成器留下的路线标注描出来。路线只是「这张图当初是照着什么规则长出来的」，
## 不是图的一部分 —— 关掉它，图一点不变。作者 10-17：路线颜色不给玩家看，默认关，编辑器里打开
var show_routes: bool = false:
	set(v):
		show_routes = v
		queue_redraw()

## 把两两相连的三个 / 四个点画成一个路口。关掉就是每条边一条线（编辑器里核对数据时有用）
var merge_junctions: bool = true:
	set(v):
		merge_junctions = v
		queue_redraw()

## 人在哪：高亮描边 + 呼吸。-1 = 没有人（编辑器）
var current_id: int = -1:
	set(v):
		current_id = v
		_hop = {}     # 184：换了人在的点：没跳完的那一下作废（走一步的跳由 hop_from 另起）
		set_process(v >= 0)
		queue_redraw()
## 加粗描出哪条路线（下标），-1 = 都不加粗。挑出生点时悬停哪个就加粗哪条
var bold_route: int = -1:
	set(v):
		bold_route = v
		queue_redraw()
## 这一步能走到的点：画一圈提示。沙盒每走一步更新
## 侵蚀（075）：{"eroded": 最外几档已被侵蚀（-1 = 没开始）, "warn": 快被侵蚀的那一档（-1 = 没有）}
var erosion: Dictionary = {}:
	set(v):
		erosion = v
		if v.is_empty() and _fog != null:
			_fog.reset()     # 下一局 / 换图：雾从头直接到位，不从上一局的样子盖过来
		queue_redraw()
## 猎手标记（071）：[{"node": id, "label": 名字}]，画在节点上面
var hunters: Array = []:
	set(v):
		hunters = v
		queue_redraw()
## P06-4 r2：地图协会的遗失包裹线索（[method P06ParcelTrip.clue]）：空 = 不画；survey = 一片大致范围（不点名哪个点）；
## case = 那个点上一圈准确标记加纸签（[member parcel_tag]）
var parcel_clue: Dictionary = {}:
	set(v):
		parcel_clue = v
		queue_redraw()
var parcel_tag: String = ""
const PARCEL_INK := Color("b07a1c")
## 092：倒计时过半关闭的撤离点：{"id", "closed": bool, "left": 还剩几步关, "at": 倒计时剩几时关}；空 = 没有
var closing: Dictionary = {}:
	set(v):
		closing = v
		queue_redraw()
## Q115 沙漏校时台：{"id": 点 id, "used": 已校时}
var hourglass_station: Dictionary = {}:
	set(v):
		hourglass_station = v
		queue_redraw()
## Q115 废墟铆钉架：{"id": 点 id, "used": 已卸扣, "label": 实值说明}
var guardian_rack: Dictionary = {}:
	set(v):
		guardian_rack = v
		queue_redraw()
## Q115 大钟排汽点：{"id": 点 id, "used": 已排汽, "label": 说明}
var clock_vent_station: Dictionary = {}:
	set(v):
		clock_vent_station = v
		queue_redraw()
## SIGN-01：立着牌子的点（[method RoadSigns.spots]）
var road_signs: Array[int] = []
## TRACE-01：修好的那处画在哪（[method MendedPlaces.look]）
var mended := {}:
	set(v):
		if mended != v:
			mended = v
			queue_redraw()
## BOSS-STAY-01：打赢首领没走，那一格画成撤离点（-1 = 没有）
var boss_exit := -1:
	set(v):
		if boss_exit != v:
			boss_exit = v
			queue_redraw()
var store_labels := {}:
	set(v):
		if store_labels != v:
			store_labels = v
			queue_redraw()

## GARDENER-02 园丁的田：id → `{"art": 作物的图, "ripe": 熟了没有}`，画在点的右上角
var fields := {}:
	set(v):
		if fields != v:
			fields = v
			queue_redraw()

## COLLECTOR-04 收买情报：能选的点（id → 任意值），外面画一圈亮环；空 = 不画
var pick_ids: Dictionary = {}:
	set(v):
		pick_ids = v
		queue_redraw()

var magus_lamp: Dictionary = {}:
	set(v):
		magus_lamp = v
		queue_redraw()
## 这一局的出生点（-1 = 还没挑）
var home_id := -1
var reachable: Dictionary = {}:
	set(v):
		reachable = v
		if atlas and _layout is RingMapLayout and not v.is_empty() and graph.has_node(current_id):
			var z := zoom_min()
			var at := home_id if graph.has_node(home_id) else current_id     # CHK-1225-189：按出生点留位，读档重开算出来还是一样
			var near := {}
			for id in graph.neighbors(at):
				near[id] = true
			_layout.reserve_space(graph, canvas_rect(), at, near, z, 29.0 * _pawn_scale(z), _stamp_radius(z) + _halo(z))
		queue_redraw()
## 096（作者定）：挑出生点阶段的遮罩 —— 出生点之外全图蒙灰、点不中、悬停不亮；挑完就撤
var spawn_mask: bool = false:
	set(v):
		spawn_mask = v
		queue_redraw()
var _pulse: float = 0.0
## 236 第三项：透出地图的叠层压着时隔帧重绘（地图屏按导演的话设）
var throttled := false
var _skipped := false
## 184（作者 2026-10-17 15:36 / 15:37）：大图上一眼看清「我在哪」「哪步能走」——
## 玩家是一枚立在当前节点正中的小兵棋子（屏幕定长），走一步从旧节点弧线跳过去；可走的边画成行进的粗虚线墨路、
## 终点套一圈定长墨环、多于一步的写「计二步」；走一步人出了屏幕中央三分之一，镜头平移把人带回中央；被拖出屏外时屏边有指向他的小棋子。
## 这些都画在屏幕坐标里（像素定长，不随缩放变）
## 可走目标的花费（id → 步数；0 = 这一步不计）与哪些是传送（id → true）
var reach_cost: Dictionary = {}:
	set(v):
		reach_cost = v
		queue_redraw()
var reach_teleport: Dictionary = {}:
	set(v):
		reach_teleport = v
		queue_redraw()
## 走一步要不要播（跳、镜头平移）；关着一步到位（地图屏按「换屏淡入」开关给）
var animate_moves: bool = true
const PAWN_H := 60.0
const PAWN_SHADOW := Vector2(26.0, 8.0)
const HOP_SEC := 0.4     # 作者 11-28：进点前先看清棋子走过去（原 0.25）；12-05 起只当传送以外「没有路线」时的兜底
## 作者 12-05「小人移动的路没有沿着路线，而且速度过快」：棋子沿地图上画出来的那条线（[method trail_step_points]）匀速走过去，
## 速度按画布像素算（随缩放一起放大，看起来步幅不变）；一步的时长夹在上下限之间，短边不至于一闪而过、长边不至于拖太久
## 作者 12-11「加快小人的地图上移动速度」：整体 2 倍（260 → 520，上下限 0.6–1.6 → 0.3–0.8）
const WALK_SPEED := 520.0     # 画布像素 / 秒
const WALK_MIN_SEC := 0.3
const WALK_MAX_SEC := 0.8
## 走路时脚下的小起伏（代替原来一整步的大弧跳）：每一小步抬多高、一秒几小步
const WALK_BOB := 5.0
const WALK_STRIDE_HZ := 3.0
const LAND_SEC := 0.12
const LAND_SQUASH := 0.92
const TELEPORT_FADE := 0.15
const PATH_W := 4.0
## 作者 11-30：悬停一个要沿走过的路连走过去的点 —— 那条路整条加粗、描一圈亮边（石刻 A：墨芯 + 琥珀描边 + 一圈暗影压出刻痕）
## [code][脚下, …, 终点][/code]；空 = 不画。[MapScreen] 按 [method MapScreen.preview_path] 推；起点不是脚下或终点不是悬停的点就不画（走了 / 移开了自然失效）
var hover_trail: Array[int] = []:
	set(v):
		hover_trail = v
		queue_redraw()
const TRAIL_W := 7.0
const TRAIL_RIM := 3.0
const TRAIL_RIM_COLOR := Color("f0c060")
const TRAIL_SHADOW := Color(0, 0, 0, 0.45)
const PATH_W_HOVER := 6.0
const PATH_DASH := 12.0
const PATH_GAP := 8.0
## 虚线往前走的速度（像素 / 秒）
const MARCH_SPEED := 6.0
const END_RING_R := 28.0
const END_RING_W := 2.0
const TAG_H := 20.0
const TAG_FONT := 12
## 226 批三：节点旁的纸签（猎手名、撤离点关闭）这一帧摆过的，互相错开
var _node_tags: Array[Rect2] = []
## 节点上的纸签（猎手名、撤离点关闭）攒到最后再画：走过的路线虚线不压字。每项 [text, at, ink]
var _tag_queue: Array = []
## 两枚签叠在一起时错开多少
const TAG_NUDGE := 10.0
const FOLLOW_SEC := 0.3
## 人在安全区中央这么大的一块里就不跟
const FOLLOW_BAND := 1.0 / 3.0
const OFFSCREEN_INSET := 24.0
const OFFSCREEN_SIZE := 36.0
var _march: float = 0.0
## 正在跳：{from, to（画布坐标）, t（已过秒数）, teleport}；空 = 没在跳
var _hop: Dictionary = {}
## 落地后过了几秒（-1 = 没在落地）
var _land_t: float = -1.0
var _follow_tween: Tween = null

## 画布 → 屏幕：screen = canvas * zoom + pan
var zoom: float = 1.0
var pan: Vector2 = Vector2.ZERO
const ZOOM_MIN := 0.3
const ZOOM_MAX := 3.0
## 反馈（图标放大后进图太挤）：自动定的进图缩放让相邻两点在屏幕上至少隔这么远（节点按固定屏幕大小画，缩小只会让点挤在一起）
const START_GAP := NODE_RADIUS * 5.0
## 自动定的进图缩放最多放大到这里
const START_ZOOM_MAX := 2.25
## 作者 2026-11-28「局内默认缩放再调大 100%」、随后「初始缩放增加 50%」（按 50% 做）：自动缩放（看全图 / 最短边够宽，取大的）再乘这个
const START_ZOOM_SCALE := 1.5
## 开局装下出生点时四周留的边（画布像素）
const SPAWN_MARGIN := NODE_RADIUS * 3.0
## 166（作者定）：地图铺满整屏、读数浮在上面 —— 这几条边被顶端栏、左下图例、右下腰带占着（position = 左、上，size = 右、下），
## 「刚好放下」「居中」「把人摆到正中」都按扣掉之后的安全区算（[method safe_rect]）；底图照旧铺满整个视图
var content_inset: Rect2 = Rect2():
	set(v):
		if v == content_inset:
			return
		var was_fit := _last_size != Vector2.ZERO and _fits()
		content_inset = v
		if _open_pending:
			return
		if _open_held():
			_apply_open()
		elif was_fit:
			center()
		queue_redraw()
## [method open_at] 时视图还没尺寸：等第一次 resized 再定缩放
var _open_pending := false
var _open_zoom := 0.0
var _open_spawns: Array = []
## MOD-569：进图时对准的是哪个点，此后没人动过镜头（NOBODY = 动过了）。读数层这时可能还没排好，排好后照这个再对一次
const NOBODY := -2
var _open_on := NOBODY
var _last_size := Vector2.ZERO

var _layout: MapLayout = null
var _font: Font
var _hover_id: int = -1
## MOD-654：鼠标最后停在视图里哪里；不在图上、或改用手柄点 = INF
var _mouse_at := Vector2.INF
var _dragging := false
## 作者 11-27：左键也能拖地图。左键按下先记下来，挪过这么多像素才算拖（不再算点）；没挪够就松开 = 点了按下那一点
const DRAG_SLOP := 6.0
## 左键按着、还没定是点还是拖
var _left_down := false
var _pen_down := false     # MARK-01：这次左键在画路
var _left_from := Vector2.ZERO
var _left_shift := false
## 409：左键按下时的平移（右键取消拖动时弹回这里）
var _pan_from := Vector2.ZERO
## 岔路口按 graph.version 缓存：呼吸动画每帧都画，不能每帧都找一遍
var _junction_cache: Dictionary = {}
var _junction_version: int = -1
var _junction_graph: MapGraph = null
## 278：高危区的区块（屏幕像素）按 graph / version / 缩放 / 平移 / 画布缓存，合并多边形不进每帧
var _zone_cache: Array[Dictionary] = []
var _zone_key: Array = []


func _ready() -> void:
	_font = UiPalette.cjk_font()
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS     # 236 第五项：底图（3840 × 2400）导入带 mipmap，缩小到 0.4 倍画不闪不糊
	resized.connect(_on_resized)


func _on_resized() -> void:
	if _open_pending or _open_held():
		_apply_open()
	elif _last_size == Vector2.ZERO or _fits():
		center()
	else:
		pan += (size - _last_size) / 2.0     # 看着的那块留在视图正中（放大看局部时改尺寸不跳回整图中央）
	if _paper.has_area() and zoom < zoom_min():     # 192：窗口变大后纸装不满安全区了 —— 缩放下限跟着抬
		zoom = zoom_min()
		center()
	_clamp_pan()
	_last_size = size
	queue_redraw()


func _fits() -> bool:
	var c := canvas_rect().size * zoom
	var room := safe_rect().size
	return c.x <= room.x and c.y <= room.y


## 166：扣掉 [member content_inset] 之后的那块（视图内坐标）；扣得太多时至少留一半
func safe_rect() -> Rect2:
	var lo := content_inset.position
	var hi := content_inset.size
	if atlas and _paper.has_area():
		var scale_ := minf(size.x / 1777.0, size.y / 1000.0)
		lo = lo.max(Vector2(300, 152) * scale_)
		# 两侧已为图例和底角面板让位，无需再从整张图下缘扣一次。
		hi = Vector2(maxf(hi.x, 300.0 * scale_), 30.0 * scale_)
	var room := size - lo - hi
	if room.x < size.x * 0.5 or room.y < size.y * 0.5:
		return visible_rect()     # 让不出来就只让顶端栏：居中 / 夹边也不会把人塞到栏底下（游戏测试 10-22：点小棋子回来人在栏下）
	return Rect2(lo, room)


## 人看不看得见：整个视图扣掉顶端栏（底下的读数只占两角，不算挡住）
func visible_rect() -> Rect2:
	var top := minf(content_inset.position.y, size.y * 0.5)
	return Rect2(Vector2(0.0, top), size - Vector2(0.0, top))


func _process(delta: float) -> void:
	if lock_on_player:     # 作者 10-27：按住空格 = 镜头锁在自己身上（战略游戏那样）；松开（或按键事件丢了）就放
		if not Input.is_physical_key_pressed(KEY_SPACE) and not Input.is_key_pressed(KEY_SPACE):
			lock_on_player = false
		elif not _hop.is_empty() and not bool(_hop.get("teleport", false)):
			pan = _focus_pan_at(_hop_canvas())     # 作者 11-28：跳的途中镜头跟着棋子走
			_clamp_pan()
		elif not following() and current_id >= 0:
			pan = focus_pan(current_id)
	_pulse = fmod(_pulse + delta * 2.0, TAU)
	_march = fmod(_march + delta * MARCH_SPEED, PATH_DASH + PATH_GAP)
	if not _hop.is_empty():
		_hop["t"] = float(_hop["t"]) + delta
		if float(_hop["t"]) >= _hop_total():
			finish_hop()
	elif _land_t >= 0.0:
		_land_t += delta
		if _land_t >= LAND_SEC:
			_land_t = -1.0
			settled.emit()
	for id: int in bursts.keys():
		bursts[id] = float(bursts[id]) - delta
		if bursts[id] <= 0.0:
			bursts.erase(id)
	_skipped = throttled and not _skipped
	if not _skipped:
		queue_redraw()


## 画布多大（布局说了算）。
func canvas_rect() -> Rect2:
	if graph == null or _layout == null:
		return Rect2(Vector2.ZERO, size)
	return Rect2(Vector2.ZERO, _layout.canvas_size(graph))


## 原比例、画布居中。画布比视口大的部分靠拖。
func center() -> void:
	stop_follow()
	var safe := safe_rect()
	pan = safe.position + (safe.size - canvas_rect().size * zoom) / 2.0
	_rehover()
	queue_redraw()


## 缩到整张图刚好放得下（只缩不放：小图不放大，免得点挤在一起变成点挤在一起的大图）。
func fit() -> void:
	var c := canvas_rect().size
	if c.x <= 0.0 or c.y <= 0.0:
		return
	var room := safe_rect().size
	zoom = zoom_min() if _paper.has_area() else clampf(minf(room.x / c.x, room.y / c.y), ZOOM_MIN, 1.0)     # 192：有底图 = 整张纸刚好装进安全区
	center()


## 进图（游戏屏）：[param preferred] > 0 = 玩家上次滚轮定的缩放（设置里全局沿用）；0 = 自动 [method start_zoom]。
## 然后把人所在的点摆到视图中央。视图还没尺寸就等第一次 resized
## [param spawns]（作者 2026-10-16，每局开始挑出生点时给）：先缩到所有出生点都装得下，再按 [method frame_spawns] 摆视角
func open_at(preferred: float, spawns: Array = []) -> void:
	_open_zoom = preferred
	_open_spawns = spawns.duplicate()
	_open_pending = true
	if size.x > 0.0 and size.y > 0.0:
		_apply_open()


func _apply_open() -> void:
	_open_pending = false
	zoom = clampf(_open_zoom if _open_zoom > 0.0 else start_zoom(), zoom_min(), ZOOM_MAX)
	if not _open_spawns.is_empty():
		frame_spawns(_open_spawns)
	else:
		focus(current_id)
	_open_on = current_id     # 放在最后：上面两种摆法都会经过 [method stop_follow]


## 进图时摆的镜头还原样留着：人没换点，也没拖、没缩放、没回正过
func _open_held() -> bool:
	return _open_on != NOBODY and _open_on == current_id and node_front == INF


## 作者 2026-10-16：开局视角 —— 缩放不超过现在的，且所有出生点（外加一圈边）都装得下；
## 再把出生点那一团摆在屏上「它在图上的相对位置」处：出生点在图的右下，屏上也偏右下，于是另一侧露出尽量多的地图
func frame_spawns(ids: Array) -> void:
	var pos := positions()
	var box := Rect2()
	var any := false
	for id in ids:
		if not pos.has(id):
			continue
		var p_: Vector2 = pos[id]
		box = Rect2(p_, Vector2.ZERO) if not any else box.expand(p_)
		any = true
	if not any or size.x <= 0.0 or size.y <= 0.0:
		focus(current_id)
		return
	box = box.grow(SPAWN_MARGIN)
	var fit_ := minf(size.x / maxf(box.size.x, 1.0), size.y / maxf(box.size.y, 1.0))
	zoom = clampf(minf(zoom, fit_), zoom_min(), ZOOM_MAX)
	var c := canvas_rect().size
	var cover := _paper if _paper.has_area() else Rect2(Vector2.ZERO, c)     # 192：有底图夹的是纸，不是画布
	var mid := box.get_center()
	var p := Vector2.ZERO
	for i in 2:
		var t := clampf(mid[i] / c[i], 0.0, 1.0) if c[i] > 0.0 else 0.5
		# 出生点团在屏上的位置 = 它在图上的相对位置；再夹住，别让团的边出屏
		var want := lerpf(box.size[i] * zoom * 0.5, size[i] - box.size[i] * zoom * 0.5, t)
		p[i] = want - mid[i] * zoom
		var cz := cover.size[i] * zoom
		if cz <= size[i]:
			p[i] = (size[i] - cz) / 2.0 - cover.position[i] * zoom
		else:
			p[i] = clampf(p[i], size[i] - cover.end[i] * zoom, -cover.position[i] * zoom)
	pan = p
	_clamp_pan()
	queue_redraw()


## 192：最小缩放 —— 有底图 = 整张纸刚好装进安全区（再缩就露出纸外的桌面一大片），没底图 = [constant ZOOM_MIN]
func zoom_min() -> float:
	if not _paper.has_area() or size.x <= 0.0 or size.y <= 0.0:
		return ZOOM_MIN
	var room := safe_rect().size
	return clampf(minf(room.x / _paper.size.x, room.y / _paper.size.y), 0.1 if atlas else ZOOM_MIN, ZOOM_MAX)


## 192：底图在画布里的矩形（测试读）
func paper() -> Rect2:
	return _paper


## 192：纸在屏幕上的矩形
func paper_on_screen() -> Rect2:
	return Rect2(_paper.position * zoom + pan, _paper.size * zoom)


func _sync_paper() -> void:
	if atlas and skin == MapSkin.DEFAULT and _layout is RingMapLayout:
		var rect := canvas_rect()
		var sheet := Vector2(1.42, 1.0) * rect.size.y * 1.135
		_paper = Rect2(rect.get_center() - sheet / 2.0, sheet)
		return
	_paper = MapSkin.paper_rect(skin, canvas_rect()) if graph != null and _layout != null and _skin_tex != null else Rect2()


## 192（待定 4 甲，软限制）：纸的任何一边不越过安全区的中心线 —— 拖、滚轮、跟镜头、开局摆视角之后各夹一次
func _clamp_pan() -> void:
	if not _paper.has_area():
		return
	var c := safe_rect().get_center()
	pan.x = clampf(pan.x, c.x - _paper.end.x * zoom, c.x - _paper.position.x * zoom)
	pan.y = clampf(pan.y, c.y - _paper.end.y * zoom, c.y - _paper.position.y * zoom)


## 自动的进图缩放：能看全就看全，但相邻两点在屏幕上至少隔 [constant START_GAP]（最短的那条边算），再乘 [constant START_ZOOM_SCALE]，最多放大到 [constant START_ZOOM_MAX]
func start_zoom() -> float:
	var c := canvas_rect().size
	if c.x <= 0.0 or c.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	var room := safe_rect().size
	var whole := clampf(minf(room.x / c.x, room.y / c.y), ZOOM_MIN, 1.0)
	var gap := shortest_edge()
	if gap <= 0.0:
		return clampf(whole * START_ZOOM_SCALE, ZOOM_MIN, START_ZOOM_MAX)
	return clampf(maxf(whole, START_GAP / gap) * START_ZOOM_SCALE, ZOOM_MIN, START_ZOOM_MAX)


## 画布上最短的一条边（两点间直线距离）；没边 0
func shortest_edge() -> float:
	if graph == null:
		return 0.0
	var pos := positions()
	var best := INF
	for e in graph.edges:
		if pos.has(e.from_id) and pos.has(e.to_id):
			var d := (pos[e.from_id] as Vector2).distance_to(pos[e.to_id])
			if d > 0.0:
				best = minf(best, d)
	return 0.0 if best == INF else best


## 按当前缩放把某个点摆到视图中央（-1 / 没这个点 = 整图居中）；画布比视图小的那一维照旧居中，大的那一维不拖出空边
func focus(id: int) -> void:
	stop_follow()
	var pos := positions()
	if id < 0 or not pos.has(id):
		center()
		return
	pan = focus_pan(id)
	_rehover()
	queue_redraw()


## 按当前缩放把 [param id] 摆到安全区**正中**时的 pan（[method focus]、空格回正与跟镜头共用）。
## 作者 10-27：棋子要在正中央；有底图纸时纸始终盖满安全区（复测 #361：靠纸边的出生点不露出纸外桌面），这时棋子偏离正中
func focus_pan(id: int) -> Vector2:
	var pos := positions()
	if not pos.has(id):
		return pan
	return _focus_pan_at(pos[id])


## 把画布上 [param at] 摆到安全区正中的 pan（靠纸边时照 [method focus_pan] 的规矩夹）
func _focus_pan_at(at: Vector2) -> Vector2:
	var sr := safe_rect()
	var p := sr.get_center() - at * zoom
	if _paper.has_area():
		# 复测 #361：棋子靠纸边时不硬居中 —— 纸要盖满安全区（顶栏下不露出纸外的桌面），纸比安全区小的那一向居中
		for i in 2:
			var pz := _paper.size[i] * zoom
			if pz <= sr.size[i]:
				p[i] = sr.position[i] + (sr.size[i] - pz) / 2.0 - _paper.position[i] * zoom
			else:
				p[i] = clampf(p[i], sr.end[i] - _paper.end[i] * zoom, sr.position[i] - _paper.position[i] * zoom)
	return p


func to_canvas(screen: Vector2) -> Vector2:
	return (screen - pan) / zoom


func to_screen(canvas: Vector2) -> Vector2:
	return canvas * zoom + pan


func positions() -> Dictionary:
	if graph == null or _layout == null:
		return {}
	return _layout.positions(graph, canvas_rect())


## HINT-01：一个点在屏幕上占的地方（全局坐标）；不在图上、滚出去了 = 空
func node_rect(id: int) -> Rect2:
	var pos := positions()
	return _node_box(pos[id]) if is_visible_in_tree() and pos.has(id) and visible_rect().has_point(to_screen(pos[id])) else Rect2()


func node_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for at: Vector2 in positions().values():
		out.append(_node_box(at))
	return out


func _node_box(canvas: Vector2) -> Rect2:
	return Rect2(get_global_transform() * to_screen(canvas), Vector2.ZERO).grow(NODE_RADIUS)


## 归一化坐标：画布坐标除以一环的间距（= 格阵的层距）——猎手的绝对距离、大地之神【穿行】的「几个点的距离」都用这把尺
func unit_positions() -> Dictionary:
	var out := {}
	var px := positions()
	for id in px:
		out[id] = Vector2(px[id]) / RingLayoutBase.RING_STEP
	return out


func free_slots() -> Array[Dictionary]:
	if graph == null or _layout == null:
		return [] as Array[Dictionary]
	return _layout.free_slots(graph, canvas_rect())


#region 命中
## 节点画成固定的屏幕大小（缩小整张图时字还看得清），所以命中半径要换算回画布尺度。
func node_at(p: Vector2) -> int:
	var pos := positions()
	var reach := (NODE_RADIUS + 2.0) / zoom
	var hit := -1
	for id in pos:
		if spawn_mask and graph != null and not graph.entry_ids.has(int(id)):
			continue     # 096：遮罩下只有出生点能点中
		var distance := (pos[id] as Vector2).distance_to(p)
		if distance <= reach:
			if not atlas:
				return int(id)
			hit = int(id)
			reach = distance
	return hit


func edge_at(p: Vector2) -> MapEdge:
	if graph == null:
		return null
	var pos := positions()
	for e in graph.edges:
		if not pos.has(e.from_id) or not pos.has(e.to_id):
			continue
		var a: Vector2 = pos[e.from_id]
		var b: Vector2 = pos[e.to_id]
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) <= EDGE_PICK / zoom:
			return e
	return null


func slot_at(p: Vector2) -> Dictionary:
	if not show_free_slots:
		return {}
	return nearest_slot(p, _layout.slot_reach() if _layout != null else 0.0)


## 476：离 [param p] 最近、且不超过 [param reach] 的空位；没有返回空
func nearest_slot(p: Vector2, reach: float) -> Dictionary:
	var best := {}
	for slot in free_slots():
		var d := (slot["pos"] as Vector2).distance_to(p)
		if d <= reach:
			reach = d
			best = slot
	return best


## 476：拖着的点松手时落进哪个空位（比点选宽松）
func drop_slot(p: Vector2) -> Dictionary:
	return nearest_slot(p, maxf(_layout.slot_reach(), 60.0) if _layout != null else 0.0)


## 不再悬停任何点（鼠标离开地图、点了一个点走过去 / 打开界面之后）：发一次 -1，浮窗跟着收起；
## 鼠标回到同一个点上会重新发悬停
func clear_hover() -> void:
	if _hover_id == -1:
		return
	_hover_id = -1
	node_hovered.emit(-1)
	queue_redraw()


## MOD-654：镜头自己动完，鼠标没动，底下却换了点 —— 按鼠标停着的地方重看一次。本来就没停在点上时不看，免得走完一步冒出浮窗
func _rehover() -> void:
	if _hover_id < 0 or _mouse_at == Vector2.INF or node_front != INF:
		return
	var h := node_at(to_canvas(_mouse_at))
	if h == _hover_id:
		return
	_hover_id = h
	node_hovered.emit(h)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_mouse_at = Vector2.INF
		clear_hover()


func _gui_input(event: InputEvent) -> void:
	if graph == null:
		return
	if _pen_event(event):
		accept_event()
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		_mouse_at = mm.position
		if _left_down and not _dragging and drag_nodes and _drag_node < 0 and mm.position.distance_to(_left_from) > DRAG_SLOP:
			_drag_node = node_at(to_canvas(_left_from))
		if _drag_node >= 0:
			_drag_at = to_canvas(mm.position)
			queue_redraw()
			accept_event()
			return
		if _left_down and not _dragging and mm.position.distance_to(_left_from) > DRAG_SLOP:
			_dragging = true     # 挪够了：这次左键是拖，按下时没挪的那一小段也补上，地图贴着鼠标走
			mm = mm.duplicate() as InputEventMouseMotion
			mm.relative = mm.position - _left_from
		if _dragging:
			stop_follow()
			pan += mm.relative
			_clamp_pan()
			queue_redraw()
			accept_event()
			return
		var h := node_at(to_canvas(mm.position))
		if drag_nodes:
			var over: Vector2 = (slot_at(to_canvas(mm.position)) if h < 0 else {}).get("pos", Vector2.INF)
			if over != _hover_slot:
				_hover_slot = over
				queue_redraw()
		if h != _hover_id:
			_hover_id = h
			node_hovered.emit(h)
			queue_redraw()
		return
	var mb := event as InputEventMouseButton
	if mb == null:
		return
	# 中键、左键拖动；滚轮围着鼠标缩放；其余按键才是「点了图上什么」（左键松开时没拖过才算点）
	if mb.button_index == MOUSE_BUTTON_MIDDLE:
		_dragging = mb.pressed
		_left_down = false
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
		if _drag_node >= 0:
			var moved := _drag_node
			cancel_left()
			node_dropped.emit(moved, to_canvas(mb.position))
			accept_event()
			return
		var was_click := _left_down and not _dragging
		var at := _left_from
		_left_down = false
		_dragging = false
		if was_click:
			press(to_canvas(at), MOUSE_BUTTON_LEFT, _left_shift)
		accept_event()
		return
	if not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT and _left_down:
		cancel_left()     # 409 第 4 / 5 条：左键按着时右键 = 这一下不算（拖着的弹回按下时的视角）
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_RIGHT:
		right_pressed.emit()     # 409 第 6 条：连走途中右键停
	if mb.button_index == MOUSE_BUTTON_LEFT and offscreen_rect().has_point(mb.position):
		recenter_on_player()     # 184：点屏边那枚指向自己的小棋子 = 平移回去
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		_left_down = true
		_left_from = mb.position
		_pan_from = pan
		_left_shift = mb.shift_pressed
		accept_event()
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoom_at(mb.position, 1.15 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
		accept_event()
		return
	press(to_canvas(mb.position), mb.button_index, mb.shift_pressed)
	accept_event()


## MARK-01：按住画路的键，左键就是笔。空处按下照旧拖地图。用掉了返回 true
func _pen_event(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if not mb.pressed and _pen_down:
			_pen_down = false
			pen_released.emit()
			return true
		if mb.pressed and pen != null and InputKeys.held(InputKeys.MAP_PEN) and node_at(to_canvas(mb.position)) >= 0:
			_pen_down = true
			pen_pressed.emit(node_at(to_canvas(mb.position)))
			return true
	if _pen_down and event is InputEventMouseMotion:
		var over := node_at(to_canvas((event as InputEventMouseMotion).position))
		if over >= 0:
			pen_dragged.emit(over)
		return true
	return false


## 现在停在哪个点上；没有 -1
func hovered() -> int:
	return _hover_id


## 手柄停到 [param id] 上，和鼠标停上去一样
func point_at(id: int) -> void:
	if id < 0 or id == _hover_id:
		return
	_hover_id = id
	_mouse_at = Vector2.INF
	if not visible_rect().has_point(to_screen(positions()[id])):
		focus(id)
	node_hovered.emit(id)
	queue_redraw()


## KEYS-01：键盘、手柄走得到的 = 每个点
func key_spots() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var pos := positions()
	for id: int in pos:
		out.append(Rect2(to_screen(pos[id]), Vector2.ZERO).grow(KEY_HALF))
	return out


func key_show(i: int) -> void:
	focus(positions().keys()[i])


## 一打开停在自己脚下
func key_home() -> int:
	return maxi(0, positions().keys().find(current_id))


## [param from] 往 [param dir] 那边最近的点；那边没有就是它自己
func next_node(from: int, dir: Vector2) -> int:
	var pos := positions()
	if not pos.has(from):
		return from
	var best := from
	var least := INF
	for id: int in pos:
		var gap: Vector2 = pos[id] - pos[from]
		var ahead := gap.dot(dir)
		if id == from or ahead <= 0.0:
			continue
		var side := absf(gap.dot(dir.orthogonal()))
		if side <= ahead and ahead + side * 2.0 < least:
			least = ahead + side * 2.0
			best = id
	return best


## 围着屏幕上的某一点缩放：那一点底下的东西缩放前后不动。
func zoom_at(screen: Vector2, factor: float) -> void:
	stop_follow()
	var anchor := to_canvas(screen)
	zoom = clampf(zoom * factor, zoom_min(), ZOOM_MAX)
	pan = screen - anchor * zoom
	_clamp_pan()
	_rehover()
	queue_redraw()
	zoom_changed.emit(zoom)


## 409 第 4 / 5 条：左键按着时右键 —— 拖着的视角弹回按下时，没拖的这一下点不算；之后左键松开什么也不做
func cancel_left() -> void:
	if not _left_down:
		return
	if _dragging:
		pan = _pan_from
		_clamp_pan()
		queue_redraw()
	_left_down = false
	_dragging = false
	if _drag_node >= 0:
		_drag_node = -1
		queue_redraw()


## 在画布坐标 [param p] 处按下。拆出来是为了测试能直接调，不必伪造输入事件。
func press(p: Vector2, button: int = MOUSE_BUTTON_LEFT, shift: bool = false) -> void:
	var id := node_at(p)
	if id >= 0:
		node_pressed.emit(id, button, shift)
		return
	var e := edge_at(p)
	if e != null:
		edge_pressed.emit(e, button)
		return
	var slot := slot_at(p)
	if not slot.is_empty() and button == MOUSE_BUTTON_LEFT:
		slot_pressed.emit(slot)
		return
	empty_pressed.emit()
#endregion


#region 绘制
func _draw() -> void:
	_node_tags.clear()
	_tag_queue.clear()
	if atlas and skin == MapSkin.DEFAULT and _paper.has_area():
		Sheet.draw(self, size, paper_on_screen(), zoom)
	elif _paper.has_area():     # 192：底图钉在画布上 —— 桌面（屏幕坐标）→ 纸影 → 底图 → 装饰层，后三样和路网同一个变换
		var desk := UiTheme.art_cached(ART_DESK)
		if desk != null:
			var step := desk.get_size()
			for y in range(0, int(ceil(size.y / step.y))):
				for x in range(0, int(ceil(size.x / step.x))):
					draw_texture(desk, Vector2(x, y) * step)
		draw_set_transform(pan, 0.0, Vector2(zoom, zoom))
		draw_rect(Rect2(_paper.position + PAPER_SHADOW, _paper.size).grow(2.0), PAPER_SHADOW_COLOR)
		draw_texture_rect(_skin_tex, _paper, false)
		if _deco_tex != null and deco_alpha > 0.0:     # 180：装饰层叠在底图上、圈下面
			draw_texture_rect(_deco_tex, _paper, false, Color(1, 1, 1, deco_alpha))
		draw_set_transform(Vector2.ZERO)
	elif _skin_tex != null:     # 还没有图（画布未定）：照旧铺满、裁边
		draw_texture_rect_region(_skin_tex, Rect2(Vector2.ZERO, size), MapSkin.cover_region(_skin_tex.get_size(), size))
		if _deco_tex != null and deco_alpha > 0.0:     # 180：装饰层叠在底图上、圈下面
			draw_texture_rect_region(_deco_tex, Rect2(Vector2.ZERO, size), MapSkin.cover_region(_deco_tex.get_size(), size), Color(1, 1, 1, deco_alpha))
	else:     # 157 补充三：地图屏不走石板，没底图就是设置里的底色
		draw_rect(Rect2(Vector2.ZERO, size), UiPalette.bg())
	if graph == null:
		return
	if _layout == null:
		draw_string(_font, Vector2(16, 28), UiText.t("map.no_layout") % graph.layout_kind,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, _ink(UiPalette.DIM))
		return
	# 下面全用画布坐标画，变换交给画布→屏幕这一层
	draw_set_transform(pan, 0.0, Vector2(zoom, zoom))
	var rect := canvas_rect()
	if show_backdrop:
		_layout.draw_backdrop(self, graph, rect)
	_layout.draw_ground(self, graph, rect)
	var pos := _layout.positions(graph, rect)
	var grow := _grow_map()

	# 278：危险区域连成一片地画，在路线和节点之下，轮廓固定在纸上
	draw_set_transform(Vector2.ZERO)
	if not atlas or skin != MapSkin.DEFAULT:
		chapter_motes.draw(self)
	var shapes := _zones(pos, rect)
	draw_set_transform(to_screen(rect.get_center()), 0.0, Vector2.ONE * zoom / ZONE_SCALE)
	for shape in shapes:
		DangerZones.draw_shape(self, shape, _skin_light, _zone_fade(shape, grow), atlas)
	draw_set_transform(pan, 0.0, Vector2(zoom, zoom))
	# 路线经过的边：哪条边属于哪条路线
	var route_of_edge := {}
	for i in graph.routes.size() if show_routes else 0:
		var ids: Array = graph.routes[i].get("node_ids", [])
		for k in range(1, ids.size()):
			var key := MapJunctions.edge_key(int(ids[k - 1]), int(ids[k]))
			if not route_of_edge.has(key):
				route_of_edge[key] = i

	# 四个点两两相连画成四岔路口，三个点两两相连画成三岔路口（先四后三，由内向外）。
	# 被路口占用的边不再单独画线 —— 六条线在中间打叉，看不出那是一个路口
	var junctions := _junctions() if merge_junctions else {"quads": [], "tris": [], "edge_keys": {}}
	var in_junction: Dictionary = junctions["edge_keys"]

	for e in graph.edges:
		if not pos.has(e.from_id) or not pos.has(e.to_id):
			continue
		var key := MapJunctions.edge_key(e.from_id, e.to_id)
		if in_junction.has(key):
			continue
		var f := minf(float(grow.get(e.from_id, 1.0)), float(grow.get(e.to_id, 1.0)))
		if f <= 0.0:
			continue
		var color := _ink(UiPalette.DIM).darkened(0.25)
		var width := EDGE_W
		if route_of_edge.has(key):
			var ri: int = route_of_edge[key]
			color = Color(MapNodeStyle.route_color(ri), 0.9 if ri == bold_route else 0.7)
			width = EDGE_W * 4.0 if ri == bold_route else EDGE_W * 2.0
		color.a *= f
		if e.is_portal():
			if f < 1.0:
				continue     # 传送点的虚线自己定色，长全了再画
			MapLayout.draw_portal(self, pos[e.from_id], pos[e.to_id], width)     # 传送点（8-1）：虚线紫，哪种布局都一样
		else:
			# 石道两侧留深色细边。传送线、路线强调色不参与铺底。
			if not route_of_edge.has(key) and atlas and _skin_light:
				_layout.draw_edge(self, graph, e, pos[e.from_id], pos[e.to_id], Color("f5dfac", f), 3.9 / zoom, rect)
				color = Color("745538", f)
				width = 1.75 / zoom
			elif not route_of_edge.has(key):
				_layout.draw_edge(self, graph, e, pos[e.from_id], pos[e.to_id], Color(color, 0.82 * f), width + 1.6, rect)
				color = Color("f5d399" if _skin_light else "967655", 0.94 * f)
				width = 1.5
			_layout.draw_edge(self, graph, e, pos[e.from_id], pos[e.to_id], color, width, rect)

	for pair: Array in graph.layout_meta.get(Weather.MELTED, []):     # WEATHER-02 暖冬：断掉的冰面，两头各留一小截
		if pos.has(int(pair[0])) and pos.has(int(pair[1])):
			var a: Vector2 = pos[int(pair[0])]
			var b: Vector2 = pos[int(pair[1])]
			for ends: Array in [[a, b], [b, a]]:
				draw_dashed_line((ends[0] as Vector2).lerp(ends[1], 0.18), (ends[0] as Vector2).lerp(ends[1], 0.36), Color(_ink(UiPalette.DIM), 0.6), EDGE_W, 6.0)

	var bridge: Array = mended.get("edge", [])     # TRACE-01 废墟：桥板铺在新添的那条路上
	if bridge.size() == 2 and pos.has(int(bridge[0])) and pos.has(int(bridge[1])) and grow.is_empty():
		MendMark.draw_bridge(self, _layout.edge_points(graph, graph.edge_between(int(bridge[0]), int(bridge[1])), pos[int(bridge[0])], pos[int(bridge[1])], rect))

	for clique in (junctions["quads"] as Array) + (junctions["tris"] as Array):
		var f := 1.0
		for id in clique:
			f = minf(f, float(grow.get(int(id), 1.0)))
		if f > 0.0:
			_draw_junction(clique, pos, route_of_edge, f)

	if race_run != null:
		preload("res://ui/game/supply_race_view.gd").arrows(self,race_run.get_ref(),pos)
	var guards := guard_pairs()
	for pair in guards:     # 360 A12（报告 385 第三节）：守卫到首领一条直的红虚线，不沿路走
		var gid := int(pair[0])
		var cid := int(pair[1])
		if pos.has(gid) and pos.has(cid) and float(grow.get(gid, 1.0)) >= 1.0 and float(grow.get(cid, 1.0)) >= 1.0:
			_dashes(pos[gid], pos[cid], GUARD_LINE_COLOR, EDGE_W * 1.5, GUARD_DASH, GUARD_GAP)

	if show_free_slots:
		for slot in _layout.free_slots(graph, rect) if _layout.slot_reach() <= SLOT_RADIUS * 2.0 else []:     # 棋盘有格线，不另画圈
			draw_arc(slot["pos"], SLOT_RADIUS, 0.0, TAU, 16, UiPalette.LINE.lightened(0.15), 1.0, true)
	if _hover_slot.is_finite() and _drag_node < 0:
		draw_arc(_hover_slot, NODE_RADIUS / zoom, 0.0, TAU, 32, Color(_ink(UiPalette.FG), 0.45), 2.0 / zoom, true)
	if _drag_node >= 0:     # 476：松手会落进哪里
		var into := node_at(_drag_at)
		var target: Dictionary = {"pos": pos[into]} if into >= 0 and into != _drag_node else drop_slot(_drag_at)
		if not target.is_empty():
			draw_arc(target["pos"], (NODE_RADIUS + 8.0) / zoom, 0.0, TAU, 32, UiPalette.GOOD, 3.0 / zoom, true)

	# 节点画在屏幕坐标里：大小不随缩放变，缩小整张图看全貌时字还看得清
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for id in graph.node_ids():
		if pos.has(id):
			_draw_grown(graph.get_node(id), to_screen(pos[id]), float(grow.get(id, 1.0)))
	if _drag_node >= 0 and graph.has_node(_drag_node):
		_draw_grown(graph.get_node(_drag_node), to_screen(_drag_at), 0.7)
	for id: int in mended.get("nodes", []):     # TRACE-01：修好的东西立在点的左上角
		if pos.has(id) and float(grow.get(id, 1.0)) >= 1.0:
			MendMark.draw_kind(self, String(mended["key"]), Rect2(to_screen(pos[id]) + Vector2(-NODE_RADIUS - 22.0, -NODE_RADIUS - 18.0), Vector2(28, 28)), Color("f7e7c4"))
	for id in road_signs:     # SIGN-01：牌子立在点的左下角
		if pos.has(id) and float(grow.get(id, 1.0)) >= 1.0:
			MendMark.draw_kind(self, "sign", Rect2(to_screen(pos[id]) + Vector2(-NODE_RADIUS - 20.0, NODE_RADIUS - 14.0), Vector2(28, 28)), Color("e0a860"))
	for mark in hunters:
		var hid := int((mark as Dictionary).get("node", -1))
		if pos.has(hid) and float(grow.get(hid, 1.0)) >= 1.0:
			_draw_hunter(to_screen(pos[hid]), String((mark as Dictionary).get("label", "")))
	if not parcel_clue.is_empty():
		_draw_parcel_clue(pos, grow)
	var flag_k := guard_flag_scale() if not guards.is_empty() else 1.0
	for pair in guards:     # 守卫点、首领点插同一面旗（旗杆脚在节点圆的右上沿）
		for k in 2:
			var nid := int(pair[k])
			if pos.has(nid) and float(grow.get(nid, 1.0)) >= 1.0:
				_draw_guard_flag(to_screen(pos[nid]), guard_flag_art(String(pair[2])), flag_k)
	# 侵蚀（075）：作者 11-30 起被侵蚀的几档盖一层雾（[ErosionFog]），推进一档雾慢慢盖进去；
	# 雾盖在节点上面（作者 11-30：遮住节点），玩家棋子、标签在雾上面；快被侵蚀的那一档一圈闪的红环（必须预警）也在雾上面
	if not erosion.is_empty() and grow.is_empty():
		_draw_erosion(pos, rect)
	if grow.is_empty():
		PenMarks.draw(self, pos, rect)     # MARK-01
	_draw_player_layer(pos, grow, rect)
	if grow.is_empty():
		_draw_guide(pos, rect)
	for q in _tag_queue:
		_draw_tag(String(q[0]), q[1], _node_tags, q[2])
	if spawn_mask:
		_draw_spawn_mask(pos, grow)
	if grow.is_empty():
		if picker != null:
			picker.paint(pos)
		_draw_forecast(pos)
		for id: int in bursts:
			if pos.has(id):
				MapPick.burst(self, to_screen(pos[id]), bursts[id])


## 点旁边画它会变成的几种：一种在右上角，几种在底下排开
func _draw_forecast(pos: Dictionary) -> void:
	const R := 14.0
	for id: int in star_forecast:
		if not pos.has(id):
			continue
		var kinds: Array = star_forecast[id]
		var at := to_screen(pos[id]) + (Vector2(NODE_RADIUS + 14.0, -NODE_RADIUS - 8.0) if kinds.size() == 1 else Vector2(-(R + 1.0) * (kinds.size() - 1), NODE_RADIUS + 28.0))
		for i in kinds.size():
			var c := at + Vector2(i * (R + 1.0) * 2.0, 0.0)
			draw_circle(c, R + 2.0, MapPick.GOLD, true, -1, true)
			MapNodeStyle.draw_seal(self, c, R, MapNodeStyle.of(kinds[i])["color"], MapNodeStyle.icon(kinds[i]))


func _draw_erosion(pos: Dictionary, rect: Rect2) -> void:
	var eroded := int(erosion.get("eroded", -1))
	var warn := int(erosion.get("warn", -1))
	var targets := {}
	for id in graph.node_ids():
		if not pos.has(id):
			continue
		var band := graph.get_node(id).erosion_band
		var sp := to_screen(pos[id])
		targets[id] = [sp, 1.0 if eroded >= 0 and band <= eroded else 0.0, 1.0 if warn >= 0 and band == warn else 0.0]
	if _fog == null:
		_fog = ErosionFog.new()
		add_child(_fog)
	var now := Time.get_ticks_msec()
	var dt := clampf(float(now - _fog_ms) / 1000.0, 0.0, 0.1) if _fog_ms > 0 else 0.0
	_fog_ms = now
	var clip := Rect2(to_screen(_paper.position), _paper.size * zoom) if _paper.has_area() else Rect2(Vector2.ZERO, size)
	_fog.update(size, clip, targets, to_screen(rect.get_center()), dt, false)
	draw_texture(_fog.get_texture(), Vector2.ZERO)
	for id in targets:
		if float(targets[id][2]) > 0.0:
			draw_arc(targets[id][0], NODE_RADIUS + 6.0, 0.0, TAU, 32, Color(UiPalette.HP, 0.35 + 0.35 * (0.5 + 0.5 * sin(_pulse * 4.0))), 2.0, true)


## 180 §4：转场中每个点长到几成（id → 0..1）；不在转场 = 空（都画全）
func _grow_map() -> Dictionary:
	if node_front == INF or graph == null or _layout == null:
		return {}
	var rings: Dictionary = _layout.level_of(graph)     # 213：同心环按环、格阵按层
	if rings.is_empty():
		return {}
	var origin := reveal_origin_ring()
	var out := {}
	for id in rings:
		out[id] = clampf(node_front - float(absi(int(rings[id]) - origin)), 0.0, 1.0)
	return out


## 长出来从哪一环（格阵：哪一层）起：人在的那个点，挑出生点时是第一个出生点（没有 = 第 0 环）
func reveal_origin_ring() -> int:
	if graph == null or _layout == null:
		return 0
	var rings: Dictionary = _layout.level_of(graph)
	var from := current_id if current_id >= 0 else (int(graph.entry_ids[0]) if not graph.entry_ids.is_empty() else -1)
	return int(rings.get(from, 0))


## 长到 [param f] 成的点：绕自己的圆心从零放大
func _draw_grown(n: MapNode, p: Vector2, f: float) -> void:
	if f <= 0.0:
		return
	if f < 1.0:
		draw_set_transform(p * (1.0 - f), 0.0, Vector2(f, f))
	_draw_node(n, p)
	if f < 1.0:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 096（作者定）：挑出生点的遮罩 —— 整张图盖一层底色，只把出生点重新画在上面（带呼吸的绿环），顶上一行字
func _draw_spawn_mask(pos: Dictionary, grow: Dictionary = {}) -> void:
	# 180：转场里最后一环长全之后才盖上来
	var k := 1.0 if grow.is_empty() else clampf(node_front - float(level_count()), 0.0, 1.0)
	if k <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.bg(), 0.8 * k))
	for id in graph.entry_ids:
		if not pos.has(id):
			continue
		var sp := to_screen(pos[id])
		draw_circle(sp, NODE_RADIUS + 18.0, Color(UiPalette.GOOD, (0.10 + 0.08 * sin(_pulse * 2.0)) * k))
		_draw_node(graph.get_node(id), sp)
		draw_arc(sp, NODE_RADIUS + 10.0 + 2.0 * sin(_pulse * 2.0), 0.0, TAU, 40, Color(UiPalette.GOOD, k), 2.0, true)
	# 226 批二：蒙层上那句「挑一个出生点」删了（告示层会说）


## 最远一层的层号（同心环 = 环数，213 格阵 = 行数 − 1；别的布局 0）
func level_count() -> int:
	return _layout.layer_count(graph) if graph != null and _layout != null else 0


## 固定参考比例、以纸面中心为原点。缩放和平移只变换绘制，避免布尔并集、
## 圆角和剖分在相邻帧产生不同轮廓。节点位置变化也会使缓存失效。
const ZONE_SCALE := 0.5


func _zones(pos: Dictionary, rect: Rect2) -> Array[Dictionary]:
	var key := [graph, graph.version, rect, pos]
	if key != _zone_key:
		var points := {}
		for id in pos:
			points[id] = (pos[id] - rect.get_center()) * ZONE_SCALE
		_zone_cache = DangerZones.shapes(graph, points, NODE_RADIUS)
		_zone_key = key.duplicate(true)
	return _zone_cache


## 地图展开动画：区块跟着区里的点一起淡入（取平均）
func _zone_fade(shape: Dictionary, grow: Dictionary) -> float:
	var ids: Array = shape["ids"]
	if grow.is_empty() or ids.is_empty():
		return 1.0
	var sum := 0.0
	for id in ids:
		sum += float(grow.get(id, 1.0))
	return sum / ids.size()


func _junctions() -> Dictionary:
	if _junction_graph != graph or _junction_version != graph.version:
		_junction_cache = MapJunctions.find(graph)
		_junction_graph = graph
		_junction_version = graph.version
	return _junction_cache


## 一个路口：中心一个小点，向每个成员伸一条腿。
## 腿的颜色：这个成员在路口内部有路线经过的边，就用那条路线的颜色。
func _draw_junction(clique: Array, pos: Dictionary, route_of_edge: Dictionary, fade: float = 1.0) -> void:
	var center_ := Vector2.ZERO
	for id in clique:
		if not pos.has(int(id)):
			return
		center_ += pos[int(id)]
	center_ /= float(clique.size())
	for id in clique:
		var route := -1
		for other in clique:
			var key := MapJunctions.edge_key(int(id), int(other))
			if other != id and route_of_edge.has(key):
				route = int(route_of_edge[key])
		if route >= 0:
			draw_line(center_, pos[int(id)], Color(MapNodeStyle.route_color(route), 0.85 * fade), EDGE_W * 2.0, true)
		elif atlas and _skin_light:
			draw_line(center_, pos[int(id)], Color("f5dfac", fade), 3.9 / zoom, true)
			draw_line(center_, pos[int(id)], Color("745538", fade), 1.75 / zoom, true)
		else:
			var c := _ink(UiPalette.DIM).darkened(0.25)
			draw_line(center_, pos[int(id)], Color(c, 0.82 * fade), EDGE_W + 1.6, true)
			draw_line(center_, pos[int(id)], Color("f5d399" if _skin_light else "967655", 0.94 * fade), 1.5, true)
	if atlas and _skin_light:
		draw_circle(center_, 4.1 / zoom, Color("493420", fade), true, -1, true)
		return
	var dot := _ink(UiPalette.DIM)
	draw_circle(center_, EDGE_W * 2.0, Color(dot, dot.a * fade))


## 猎手：节点外一圈红环 + 名字（占位画法）
## 360 A12：守卫和它增援的首领 [[守卫点, 首领点, 联动道具 id], ...]；守卫倒下（首领的 `reinforce` 撤了）就没有
func guard_pairs() -> Array:
	var out: Array = []
	if graph == null:
		return out
	for id in graph.node_ids():
		var c := graph.get_node(id).content
		if DifficultyMap.reinforced(graph, c):
			var r: Dictionary = c[DifficultyMap.REINFORCE_KEY]
			out.append([int(r.get("guard", -1)), id, String(r.get("link", ""))])
	return out


## 联动道具 → 旗子图（报告 385：发条钥匙、号角、兽爪）
const GUARD_FLAGS := {"spare_mainspring": "map/guard_flag_clockwork", "rally_horn": "map/guard_flag_horn", "beast_king_pact": "map/guard_flag_beast"}
const GUARD_LINE_COLOR := Color("#C8302A")
const GUARD_DASH := 6.0
const GUARD_GAP := 5.0


## 一条直虚线：每段 [param dash]、间隔 [param gap]（画布坐标）
func _dashes(a: Vector2, b: Vector2, color: Color, width: float, dash: float, gap: float) -> void:
	var length := a.distance_to(b)
	if length <= 0.0:
		return
	var dir := (b - a) / length
	var t := 0.0
	while t < length:
		draw_line(a + dir * t, a + dir * minf(t + dash, length), color, width, true)
		t += dash + gap


static func guard_flag_art(link: String) -> String:
	return String(GUARD_FLAGS.get(link, GUARD_FLAGS["rally_horn"]))


## 旗子按 json 的逻辑尺寸画（屏幕定长），`anchor`（旗杆脚）对准节点圆右上沿
func _draw_guard_flag(p: Vector2, art: String, k: float = 1.0) -> void:
	var tex := UiTheme.art_cached(art)
	if tex == null:
		return
	var foot := p + Vector2(1.0, -1.0).normalized() * NODE_RADIUS
	var meta := UiTheme.art_meta(art)
	var sz: Array = meta.get("size", [tex.get_width(), tex.get_height()])
	draw_texture_rect(tex, pawn_rect(foot, float(sz[1]) * k, 1.0, art), false)


## 复测 v8.05：缩小看全图时点挤在一起，旗子按屏幕上最短那条边相对 [constant START_GAP] 缩小（开局视图正常大小），最小缩到 [constant FLAG_SCALE_MIN]
const FLAG_SCALE_MIN := 0.35


func guard_flag_scale() -> float:
	var gap := shortest_edge() * zoom
	return 1.0 if gap <= 0.0 else clampf(gap / START_GAP, FLAG_SCALE_MIN, 1.0)


func _draw_hunter(p: Vector2, label: String) -> void:
	draw_arc(p, NODE_RADIUS + 7.0, 0.0, TAU, 32, UiPalette.HP, 3.0, true)
	if label != "":     # 226 批三：名字写在纸签上（原来是红字直接写在地图纸上）
		_tag_queue.append([label, p + Vector2(0.0, -NODE_RADIUS - 8.0 - TAG_H * 0.5), UiPalette.HP.darkened(0.2)])


var library: Dictionary = {}
## MARK-01：图上的记号（[MapPen]）和照现在算出来的钟（[method MapPen.bill]）
var pen: MapPen = null
var pen_bill: Dictionary = {}
var guide_path: Array[int] = []
## 赌徒赶路的目的地：{"id", "label"}；空 = 没有
var bet_goal: Dictionary = {}:
	set(value):
		if value != bet_goal:
			bet_goal = value
			queue_redraw()
var star_forecast: Dictionary = {}
## 正在图上选点（[MapPick]）：别的点压暗、能选的亮着；null = 没在选
var picker: MapPick = null
## 刚被改过的点（id → 还剩几秒）：散开一圈星光
var bursts: Dictionary = {}
## WEATHER-01 起雾：现在看不清是什么的点 {点 id: true}（[method Weather.hidden]），画成看不透的样子
var fogged: Dictionary = {}:
	set(value):
		if value != fogged:
			fogged = value
			queue_redraw()
## NIGHT-01：天黑着，看不见的点只画一个灰点
var night := false:
	set(value):
		if value != night:
			night = value
			queue_redraw()
## KIT-02 测距轮、足印拓板标出的点：点 id → 一句
var kit_marks: Dictionary = {}:
	set(value):
		if value != kit_marks:
			kit_marks = value
			queue_redraw()
var race_run: WeakRef
var caravan_clock: ActionClock


func caravan_label(n: MapNode) -> String:
	if caravan_clock == null or not n.content.has("caravan_until") or not CaravanStop.ordinary(n):
		return ""
	var left := CaravanStop.time_left(n, caravan_clock)
	return UiText.pick({"zh":"商队 · 剩 %d 步", "en":"Caravan · %d steps left"}) % left if left > 0 else ""


func eve_label(n: MapNode) -> String:
	var left := DisasterEve.remaining(n, caravan_clock)
	if left <= 0 or spawn_mask or n.erosion_band <= int(erosion.get("eroded", -1)):
		return ""
	var names: Dictionary = DisasterEve.MATERIALS.get(n.content.eve.get("item"), {})
	if names.is_empty():
		return ""
	return UiText.pick({"zh":"灾变前夜 · 胜取%s · 剩 %d 步", "en":"Disaster Eve · Win %s · %d steps left"}) % [UiText.pick(names), left]
## P06-4 r2：调查 = 以偏开的一点为圆心画一片淡圈（落点在圈里、不在圆心）；结案 = 落点一圈加纸签
func _draw_parcel_clue(pos: Dictionary, grow: Dictionary) -> void:
	var nid := int(parcel_clue.get("node", -1))
	if not pos.has(nid) or float(grow.get(nid, 1.0)) < 1.0:
		return
	var p := to_screen(pos[nid])
	if String(parcel_clue.get("level", "")) == P06ParcelTrip.CLUE_CASE:
		draw_arc(p, NODE_RADIUS + 10.0, 0.0, TAU, 32, PARCEL_INK, 3.0, true)
		if parcel_tag != "":
			_tag_queue.append([parcel_tag, p + Vector2(0.0, NODE_RADIUS + 12.0 + TAG_H * 0.5), PARCEL_INK])
		return
	var gap := 0.0
	var count := 0
	for o in graph.neighbors(nid):
		if pos.has(o):
			gap += (pos[o] as Vector2).distance_to(pos[nid])
			count += 1
	gap = (gap / count if count > 0 else 80.0) * zoom
	var r := maxf(gap * 1.5, NODE_RADIUS * 4.0)
	var turn := float(absi(hash("%d|%d" % [nid, graph.node_ids().size()])) % 3600) / 3600.0 * TAU     # 只看图，不碰局内随机数
	var c := p + Vector2.from_angle(turn) * r * 0.55
	draw_circle(c, r, Color(PARCEL_INK, 0.16))
	for i in 24:     # 虚线圈：一片范围，不是一个点
		draw_arc(c, r, TAU * i / 24.0, TAU * (i + 0.6) / 24.0, 6, PARCEL_INK, 2.5, true)


## 田里的小芽：一枚小圆牌上画作物；熟了圈换亮色
func _draw_field(at: Vector2, f: Dictionary) -> void:
	var r := NODE_RADIUS * 0.62
	draw_circle(at, r, UiPalette.GOOD.darkened(0.6))
	var tex: Texture2D = f["art"]
	if tex != null:
		var area := tex.get_size()
		area *= r * 1.5 / maxf(area.x, area.y)
		draw_texture_rect(tex, Rect2(at - area * 0.5, area), false, Color.WHITE if f["ripe"] else Color(1, 1, 1, 0.6))
	draw_arc(at, r, 0.0, TAU, 32, UiPalette.STAMINA if f["ripe"] else UiPalette.GOOD, 3.0 if f["ripe"] else 1.5, true)


func _draw_node(n: MapNode, p: Vector2) -> void:
	var mark := preload("res://ui/game/inverted_library_view.gd").label(library, n.id)
	if race_run != null and mark == "":
		mark = preload("res://ui/game/supply_race_view.gd").label(race_run.get_ref(),n.id)
	if mark != "":
		_tag_queue.append([mark, p - Vector2(0, NODE_RADIUS + 8.0 + TAG_H * 0.5), Color("493681")])
	var eve := eve_label(n)
	if eve != "":
		_tag_queue.append([eve, p - Vector2(0, NODE_RADIUS + 8.0 + TAG_H * 0.5), UiPalette.GOOD.darkened(0.55)])
	var caravan := caravan_label(n)
	if caravan != "":
		_tag_queue.append([caravan, p - Vector2(0, NODE_RADIUS + 8.0 + TAG_H * 0.5), UiPalette.STAMINA.darkened(0.55)])
	if ChestTemper.seen(graph, n, current_id) and ChestPlacer.waiting(n):     # CHEST-01：走到隔壁就看得出是哪种箱子
		_tag_queue.append([UiText.t("chest." + String(ChestTemper.of(n))), p - Vector2(0, NODE_RADIUS + 8.0 + TAG_H * 0.5), UiPalette.STAMINA.darkened(0.55)])
	if not hourglass_station.is_empty() and int(hourglass_station.get("id", -1)) == n.id:
		var station_used := bool(hourglass_station.get("used", false))
		var station_text := String(hourglass_station.get("label", ""))
		if station_text == "":
			station_text = UiText.pick({"zh":"已校时 · 开场反摆", "en":"Set · opens reversed"}) if station_used else UiText.pick({"zh":"校时台", "en":"Hourglass Station"})
		var station_color := UiPalette.GOOD.darkened(0.28) if station_used else UiPalette.GOOD
		_tag_queue.append([station_text, p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), station_color])
		draw_arc(p, NODE_RADIUS + 10.0 + (0.0 if station_used else 2.0 * sin(_pulse * 2.0)), 0.0, TAU, 48, Color(station_color, 0.55 if station_used else 0.9), 2.0, true)
	if not guardian_rack.is_empty() and int(guardian_rack.get("id", -1)) == n.id:
		var rack_used: bool = bool(guardian_rack.get("used", false))
		var rack_text: String = String(guardian_rack.get("label", ""))
		if rack_text == "":
			rack_text = UiText.pick({"zh": "已卸扣 · 补甲改在第 10 秒", "en": "Unlatched · armor at second 10"}) if rack_used else UiText.pick({"zh": "卸扣点", "en": "Guardian Rack"})
		var rack_color: Color = UiPalette.STAMINA.darkened(0.28) if rack_used else UiPalette.STAMINA
		_tag_queue.append([rack_text, p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), rack_color])
		draw_arc(p, NODE_RADIUS + 10.0 + (0.0 if rack_used else 2.0 * sin(_pulse * 2.0)), 0.0, TAU, 48, Color(rack_color, 0.55 if rack_used else 0.9), 2.0, true)
	if not clock_vent_station.is_empty() and int(clock_vent_station.get("id", -1)) == n.id:
		var vent_used: bool = bool(clock_vent_station.get("used", false))
		var vent_text: String = String(clock_vent_station.get("label", ""))
		if vent_text == "":
			vent_text = UiText.pick({"zh": "已排汽", "en": "Vented"}) if vent_used else UiText.pick({"zh": "排汽点", "en": "Vent point"})
		var vent_color: Color = UiPalette.FG.darkened(0.28) if vent_used else UiPalette.FG
		_tag_queue.append([vent_text, p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), vent_color])
		draw_arc(p, NODE_RADIUS + 10.0 + (0.0 if vent_used else 2.0 * sin(_pulse * 2.0)), 0.0, TAU, 48, Color(vent_color, 0.55 if vent_used else 0.9), 2.0, true)
	if int(bet_goal.get("id", -1)) == n.id:
		_tag_queue.append([String(bet_goal["label"]), p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), UiPalette.STAMINA.darkened(0.55)])
		draw_arc(p, NODE_RADIUS + 10.0, 0.0, TAU, 48, UiPalette.STAMINA, 3.0, true)
	if kit_marks.has(n.id):
		_tag_queue.append([String(kit_marks[n.id]), p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), UiPalette.STAMINA.darkened(0.55)])
	if store_labels.has(n.id):
		_tag_queue.append([store_labels[n.id], p + Vector2(0, NODE_RADIUS + 8 + TAG_H * 0.5), UiPalette.STAMINA.darkened(0.55)])
	if not magus_lamp.is_empty() and int(magus_lamp.get("id", -1)) == n.id:
		var vent_used: bool = bool(magus_lamp.get("used", false))
		var vent_text: String = String(magus_lamp.get("label", ""))
		if vent_text == "":
			vent_text = UiText.pick({"zh": "已改接", "en": "Patched"}) if vent_used else UiText.pick({"zh": "失明灯架", "en": "Lamp"})
		var vent_color: Color = UiPalette.FG.darkened(0.28) if vent_used else UiPalette.FG
		_tag_queue.append([vent_text, p + Vector2(0.0, NODE_RADIUS + 8.0 + TAG_H * 0.5), vent_color])
		draw_arc(p, NODE_RADIUS + 10.0 + (0.0 if vent_used else 2.0 * sin(_pulse * 2.0)), 0.0, TAU, 48, Color(vent_color, 0.55 if vent_used else 0.9), 2.0, true)
	var type := NodeEvents.effective_type(n) if n.content.has("recharted") else n.type     # 改过星的按改后的画
	var key := MapNodeStyle.key_of(n) if atlas else (MapNodeStyle.kind_key(n) if type == n.type else type)     # 267：材料节点换图标与色
	if key == &"":
		key = n.type
	if n.id == boss_exit:
		key = &"extract"
	var blind := fogged.has(n.id)     # WEATHER-01
	if blind and night:     # NIGHT-01
		var dot := _ink(UiPalette.DIM).get_luminance()
		draw_circle(p, NODE_RADIUS * 0.45, Color(dot, dot, dot).lightened(0.25))
		if n.id == selected_id or n.id == _hover_id:
			draw_arc(p, NODE_RADIUS + 7.5, 0.0, TAU, 32, Color(_ink(UiPalette.FG), 1.0 if n.id == selected_id else 0.35), 2.0, true)
		if pick_ids.has(n.id):
			draw_arc(p, NODE_RADIUS + 9.0, 0.0, TAU, 48, UiPalette.STAMINA, 4.0, true)
		return
	if blind:
		key = &"random"
	var style := MapNodeStyle.of(key)
	var color: Color = style["color"]
	# 用过的点去饱和变灰 —— 但连线照旧、照样能点：走回头路是这一章的核心规则，
	# 「用过」和「走不了」必须一眼分得开（5.9）。核心永远不灰，它是方向锚点。
	# 反馈：站在用过的点上（走回头路）也保持灰 —— 玩家在哪由棋子说明（184），不靠把点涂回彩色
	if n.is_visited() and n.type != &"core":
		var grey := color.get_luminance()
		color = Color(grey, grey, grey).lerp(_ink(UiPalette.DIM), 0.5)
	var tex := MapNodeStyle.icon(key)
	var radius := _stamp_radius(zoom, key) if atlas else NODE_RADIUS
	if atlas:
		var here := n.id == current_id and not spawn_mask and _hop.is_empty()
		var near := reachable.has(n.id) and not spawn_mask and _hop.is_empty() and not (blind and night)
		var highlight := not blind and (legend_key == key or (legend_key == &"spawn" and graph.entry_ids.has(n.id)))
		if here:
			Sheet.pedestal(self, p, _pawn_scale(zoom), legend_key == &"me" or highlight)
		else:
			Stamp.draw(self, p, key, radius, _detail(zoom), n.is_visited() and n.type != &"core", near, highlight)
	else:
		MapNodeStyle.draw_seal(self, p, NODE_RADIUS, color, tex)
	if fields.has(n.id):
		_draw_field(p + Vector2(radius, -radius) * 0.8, fields[n.id])
	if graph.entry_ids.has(n.id) and not (atlas and n.id == current_id):
		draw_arc(p, radius + 4.0, 0.0, TAU, 32, UiPalette.GOOD, 2.0, true)
	if graph.goal_ids.has(n.id):
		draw_arc(p, radius + 4.0, 0.0, TAU, 32, UiPalette.STAMINA, 2.0, true)
	# 184：可走的点由墨路与墨环说明、玩家由棋子说明（原来的细环、脉动环、三角标都撤了）；选中 / 悬停环是操作反馈，留着
	if pick_ids.has(n.id):
		draw_arc(p, radius + 9.0, 0.0, TAU, 48, UiPalette.STAMINA, 4.0, true)
	if n.id == selected_id:
		draw_arc(p, radius + 7.5, 0.0, TAU, 32, _ink(UiPalette.FG), 2.0, true)
	elif n.id == _hover_id:
		draw_arc(p, radius + 7.5, 0.0, TAU, 32, Color(_ink(UiPalette.FG), 0.35), 1.0, true)
	if tex == null and not atlas:
		var glyph: String = style["glyph"]
		var w := _font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(_font, p + Vector2(-w / 2.0, 5.5), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, color)
	# 184：出生点在右上插一面小旗（182 的那面）
	if graph.entry_ids.has(n.id) and not (atlas and n.id == current_id):
		var flag := UiTheme.art_cached(UiTheme.ART_LEGEND_FLAG)
		if flag != null:
			draw_texture_rect(flag, Rect2(p + Vector2(radius * 0.35, -radius * 1.75), Vector2(24.0, 24.0)), false)
	# 「这里有可看的内容」的标记位（5.10，内容归 M4）：random 没有 —— 那是地图上唯一看不透的点
	if not blind and n.type != &"random" and not n.is_visited() and not MapNodeTypes.STRUCTURAL.has(n.type):
		draw_circle(p + Vector2(-radius + 3.0, -radius + 3.0), 2.0, Color(_ink(UiPalette.FG), 0.6))
	if not blind and type in [&"battle", &"elite"] and not n.is_visited():     # TERRAIN-01
		TerrainMark.badge(self, Terrain.id_of(Terrain.of(n.content)), p + Vector2(radius, radius) * 0.72, radius * 0.5)
	# 127：进阶搜索点 —— 左下角一个琥珀色角标
	if not blind and type == &"search" and not n.is_visited() and SearchSession.is_advanced(n):
		var c := p + Vector2(-radius + 2.0, radius - 2.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 4), c + Vector2(4, 4), c + Vector2(0, -4)]), UiPalette.STAMINA)
	# 092：倒计时过半关闭的撤离点 —— 关了画红叉 + 「已关闭」，没关写着「倒计时剩 n 时关闭」（193 补充一：n 是关闭时倒计时的读数）
	if not closing.is_empty() and int(closing.get("id", -1)) == n.id:
		var closed := bool(closing.get("closed", false))
		var away := bool(closing.get("away", false)) and not closed     # MAP07-A：船歪着，绳梯够不着
		var text := UiText.t("map.extract_closed") if closed else UiText.t("hull.ladder_mark") if away else UiText.t("map.extract_closes_at") % int(closing.get("at", 0))
		var col := UiPalette.HP if closed or away else UiPalette.STAMINA
		if closed:
			var d := NODE_RADIUS * 0.8
			draw_line(p + Vector2(-d, -d), p + Vector2(d, d), col, 3.0, true)
			draw_line(p + Vector2(-d, d), p + Vector2(d, -d), col, 3.0, true)
		# 226 批三：纸签（原来是纯色块）；浅纸上琥珀太淡，字压深
		_tag_queue.append([text, p + Vector2(0.0, NODE_RADIUS + 6.0 + TAG_H * 0.5), col.darkened(0.2 if closed or away else 0.5)])


## 底图是浅纸时，按深底配的前景 / 暗色字换成字色模板的浅版（169）
func _ink(c: Color) -> Color:
	return UiPalette.for_tone(c, UiTheme.TONE_LIGHT if _skin_light else UiTheme.TONE_DARK)


## 现在的底是不是浅的（测试看）
func skin_is_light() -> bool:
	return _skin_light
#endregion


#region 184：棋子、可走的墨路、跟镜头、离屏指示
## 走了一步（[member current_id] 已经是新点）：棋子从 [param from_id] 跳过去（传送是旧处淡出、新处淡入）。
## 不播动画 / 不知道旧点在哪 = 直接站上去
func hop_from(from_id: int, teleport: bool = false) -> void:
	_hop = {}
	_land_t = -1.0
	var pos := positions()
	if not animate_moves or from_id < 0 or from_id == current_id or not pos.has(from_id) or not pos.has(current_id) or not is_inside_tree():
		return
	_hop = {"from": pos[from_id], "to": pos[current_id], "t": 0.0, "teleport": teleport}
	if teleport:
		return
	# 作者 12-05：沿画出来的路线走（路口里的边绕过中心小点、弯边照布局的折线），按路长定时长
	var pts := trail_step_points(from_id, current_id, pos, canvas_rect())
	if pts.size() < 2:
		pts = PackedVector2Array([pos[from_id], pos[current_id]])
	var cum := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		cum.append(cum[i - 1] + pts[i - 1].distance_to(pts[i]))
	_hop["path"] = pts
	_hop["cum"] = cum
	_hop["sec"] = walk_sec(cum[cum.size() - 1])


## 作者 12-05：一步走多久（路长 [param length] 画布像素）
static func walk_sec(length: float) -> float:
	return clampf(length / WALK_SPEED, WALK_MIN_SEC, WALK_MAX_SEC)


## 这一步走到几成（0..1，按时间匀速）
func _hop_k() -> float:
	return clampf(float(_hop["t"]) / _hop_total(), 0.0, 1.0)


## 跳的途中棋子在画布上的位置（不算脚下的小起伏）：沿路线折线按路长取点
func _hop_canvas() -> Vector2:
	var k := _hop_k()
	if not _hop.has("path"):
		return (_hop["from"] as Vector2).lerp(_hop["to"] as Vector2, k)
	var pts: PackedVector2Array = _hop["path"]
	var cum: PackedFloat32Array = _hop["cum"]
	var d := k * cum[cum.size() - 1]
	for i in range(1, pts.size()):
		if d <= cum[i] or i == pts.size() - 1:
			var seg := cum[i] - cum[i - 1]
			return pts[i - 1] if seg <= 0.0 else pts[i - 1].lerp(pts[i], clampf((d - cum[i - 1]) / seg, 0.0, 1.0))
	return pts[pts.size() - 1]


## 正在走的这一步还剩几秒才站定（含落地那一下；连走按它排下一步）
func settle_left() -> float:
	var left := 0.0
	if not _hop.is_empty():
		left = maxf(0.0, _hop_total() - float(_hop["t"])) + (0.0 if bool(_hop.get("teleport", false)) else LAND_SEC)
	elif _land_t >= 0.0:
		left = maxf(0.0, LAND_SEC - _land_t)
	return left


func hopping() -> bool:
	return not _hop.is_empty()


## 作者 11-30：棋子还没站定 —— 在跳，或刚落地还在弹那一下（进点的界面等它站定再开）
func settling() -> bool:
	return not _hop.is_empty() or _land_t >= 0.0


## 落地那一下直接弹完（测试、跳过动画用）
func finish_land() -> void:
	var was := _land_t >= 0.0
	_land_t = -1.0
	queue_redraw()
	if was:
		settled.emit()


## 跳直接到头（落地那一下也省了）
func finish_hop() -> void:
	var was := not _hop.is_empty() and not bool(_hop.get("teleport", false))
	var had := not _hop.is_empty()
	_land_t = 0.0 if was and animate_moves else -1.0
	_hop = {}
	queue_redraw()
	if had:
		hop_done.emit()
		if _land_t < 0.0:
			settled.emit()


func _hop_total() -> float:
	if bool(_hop.get("teleport", false)):
		return TELEPORT_FADE * 2.0
	return float(_hop.get("sec", HOP_SEC))


## 棋子现在立在哪（屏幕坐标，脚底中心）与透明度；没人 = 空
func pawn_at() -> Dictionary:
	var pos := positions()
	if current_id < 0 or not pos.has(current_id):
		return {}
	if _hop.is_empty():
		return {"at": to_screen(pos[current_id]), "alpha": 1.0}
	var t := float(_hop["t"])
	var a := to_screen(_hop["from"])
	var b := to_screen(_hop["to"])
	if bool(_hop["teleport"]):
		if t < TELEPORT_FADE:
			return {"at": a, "alpha": 1.0 - t / TELEPORT_FADE}
		return {"at": b, "alpha": clampf((t - TELEPORT_FADE) / TELEPORT_FADE, 0.0, 1.0)}
	var bob := absf(sin(t * PI * WALK_STRIDE_HZ)) * WALK_BOB * (1.0 if _hop_k() < 1.0 else 0.0)
	return {"at": to_screen(_hop_canvas()) + Vector2(0.0, -bob), "alpha": 1.0}


## 作者 10-27：按住空格时镜头锁在自己身上（[method _process] 每帧摆正；松开就放）
var lock_on_player := false


## 走一步之后：人出了安全区中央那三分之一，镜头平移（缩放不动）把他带回中央；在里面不动。返回动没动。
## 作者 11-28（改 10-27 的「走完镜头不动」）：放大之后走几步人就出屏了 —— 走一步又调它了；正在跳就和那一跳一起走完；按住空格时不调（[method _process] 每帧跟着棋子）
func follow_current(animate: bool = true) -> bool:
	if lock_on_player:
		return false
	if graph == null or current_id < 0 or size.x <= 0.0 or size.y <= 0.0 or _open_pending or node_front != INF:
		return false
	var pos := positions()
	if not pos.has(current_id):
		return false
	var safe := safe_rect()
	var band := Rect2(safe.position + safe.size * (1.0 - FOLLOW_BAND) * 0.5, safe.size * FOLLOW_BAND)
	if band.has_point(to_screen(pos[current_id])):
		return false
	var target := focus_pan(current_id)
	if target.distance_to(pan) < 1.0:
		return false     # 人在图边上：画布不往外拖出空边，已经是能摆到最中间的地方了
	_pan_to(target, animate, _hop_total() if not _hop.is_empty() else FOLLOW_SEC)
	return true


## 平移回自己（离屏指示点了）：缩放不动
func recenter_on_player() -> void:
	if current_id >= 0:
		_pan_to(focus_pan(current_id), animate_moves)


func _pan_to(target: Vector2, animate: bool, seconds: float = FOLLOW_SEC) -> void:
	stop_follow()
	if not animate or not animate_moves or not is_inside_tree():
		pan = target
		_clamp_pan()
		_rehover()
		queue_redraw()
		return
	_follow_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_follow_tween.tween_property(self, ^"pan", target, seconds)
	_follow_tween.finished.connect(func():
		_clamp_pan()
		_rehover())


## 镜头正在跟人
func following() -> bool:
	return _follow_tween != null and _follow_tween.is_valid() and _follow_tween.is_running()


## 玩家自己动了镜头（拖、滚轮、看全图……）：正在跟的那一下作罢
func stop_follow() -> void:
	_open_on = NOBODY
	if _follow_tween != null:
		_follow_tween.kill()
		_follow_tween = null


## 离屏指示在哪（屏幕坐标的矩形）；人在屏上 / 正在跟 = 空矩形
func offscreen_rect() -> Rect2:
	var at := _offscreen_point()
	if at == Vector2.INF:
		return Rect2()
	return Rect2(at - Vector2(OFFSCREEN_SIZE, OFFSCREEN_SIZE) * 0.5, Vector2(OFFSCREEN_SIZE, OFFSCREEN_SIZE))


func _offscreen_point() -> Vector2:
	var pos := positions()
	if current_id < 0 or not pos.has(current_id) or following() or not _hop.is_empty() or node_front != INF:
		return Vector2.INF
	var safe := safe_rect()
	var p := to_screen(pos[current_id])
	if visible_rect().has_point(p):     # 人看得见就不指（底下两角的读数只占角落，夹在中间的人照样看得见）
		return Vector2.INF
	var inner := safe.grow(-OFFSCREEN_INSET)
	var c := inner.get_center()
	var d := p - c
	var k := INF
	for i in 2:
		if absf(d[i]) > 0.001:
			k = minf(k, (inner.size[i] * 0.5) / absf(d[i]))
	return c + d * minf(k, 1.0)


## 屏幕坐标的那一层：可走的路 → 终点墨环 → 步数签 → 棋子 → 离屏指示（棋子永远压在最上）
func _draw_player_layer(pos: Dictionary, grow: Dictionary, rect: Rect2) -> void:
	if current_id < 0 or not pos.has(current_id):
		return
	var ink := _ink(UiPalette.FG)
	if grow.is_empty() and _hop.is_empty():     # 跳的时候路先不画，落地那一帧和人一起出现
		_draw_trail(pos, rect, ink)
		var tags: Array[Rect2] = []
		for id in reachable:
			if not pos.has(id):
				continue
			var hot := int(id) == _hover_id
			var to_sp := to_screen(pos[id])
			var cost := int(reach_cost.get(id, 1))
			var mid := to_sp
			if bool(reach_teleport.get(id, false)):
				mid = to_sp + Vector2(END_RING_R + 30.0, 0.0)
				_draw_tag(UiText.t("map.tag_teleport"), mid, tags)
			else:
				var pts := trail_step_points(current_id, int(id), pos, rect)     # 作者 12-04：可走的虚线也贴着画出来的线（路口里的边走中心小点）
				var sp := PackedVector2Array()
				for q in pts:
					sp.append(to_screen(q))
				if atlas:
					var target_key := MapNodeStyle.key_of(graph.get_node(id))
					sp = _trim(sp, 30.0 * _pawn_scale(zoom), _stamp_radius(zoom, target_key) + _halo(zoom) + 1.0)
				else:
					sp = _trim(sp, NODE_RADIUS + 4.0, NODE_RADIUS + 4.0)
				if sp.size() >= 2:
					if atlas:
						draw_polyline(sp, Color("ffc456"), 8.0 if hot else 6.0, true)
						_march_line(sp, 4.0, Color("573316"), _march)
					else:
						_march_line(sp, PATH_W_HOVER if hot else PATH_W, Color(ink, 1.0 if hot else 0.85), _march)
					mid = _point_at(sp, _length(sp) * 0.5)
				if cost > 1:
					_draw_tag(step_tag(cost), mid, tags)
			var r := END_RING_R + 2.0 * sin(_pulse)
			if not atlas or (night and fogged.has(id)):
				draw_arc(to_sp, r, 0.0, TAU, 48, Color(ink, 1.0 if hot else 0.6), END_RING_W, true)
	var pawn := pawn_at()
	if not pawn.is_empty():
		var alpha := float(pawn["alpha"]) * (float(grow.get(current_id, 1.0)) if not grow.is_empty() else 1.0)
		var squash := 1.0
		if _land_t >= 0.0:
			squash = lerpf(LAND_SQUASH, 1.0, clampf(_land_t / LAND_SEC, 0.0, 1.0))
		_draw_pawn(pawn["at"], PAWN_H * 1.28 * _pawn_scale(zoom) if atlas else PAWN_H, alpha, squash, UiTheme.ART_MAP_PAWN)
	var off := _offscreen_point()
	if off != Vector2.INF:
		var target := to_screen(pos[current_id])
		var dir := (target - off).normalized()
		var tip := off + dir * (OFFSCREEN_SIZE * 0.5 + 10.0)
		var side := dir.orthogonal() * 6.0
		draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.0 + side, tip - dir * 10.0 - side]), Color(ink, 0.85))
		draw_circle(off, OFFSCREEN_SIZE * 0.5, Color(UiTheme.PAPER, 0.85))
		draw_arc(off, OFFSCREEN_SIZE * 0.5, 0.0, TAU, 32, Color(ink, 0.85), 1.5, true)
		_draw_pawn(off + Vector2(0.0, OFFSCREEN_SIZE * 0.3), OFFSCREEN_SIZE * 0.8, 0.85, 1.0, UiTheme.ART_MAP_PAWN_SMALL)


## 悬停的连走路线这一帧画不画（测试看）
func trail_shown() -> bool:
	return hover_trail.size() >= 2 and hover_trail[0] == current_id and hover_trail[-1] == _hover_id


## 连走路线一步、可走的虚线 a → b 的折线（画布坐标），和地图上真正画出来的那条线一样：
## 路口里的边走「a → 路口中心小点 → b」（[method _draw_junction]），其余照布局的 edge_points
func trail_step_points(a: int, b: int, pos: Dictionary, rect: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array([pos[a], pos[b]])
	var e := MapNavigator.edge_for_step(graph, a, b)
	if e == null or e.is_portal():
		return pts
	if merge_junctions:
		var junctions := _junctions()
		if (junctions["edge_keys"] as Dictionary).has(MapJunctions.edge_key(a, b)):
			for clique in (junctions["quads"] as Array) + (junctions["tris"] as Array):
				if (clique as Array).has(a) and (clique as Array).has(b):
					var c := Vector2.ZERO
					for id in clique:
						if not pos.has(int(id)):
							return pts
						c += pos[int(id)]
					c /= float((clique as Array).size())
					return PackedVector2Array([pos[a], c, pos[b]])
	return _layout.edge_points(graph, e, pos[a], pos[b], rect)


## 作者 11-30：连走路线加粗 + 亮边。画在屏幕坐标、节点（与侵蚀雾）之上；每段在节点边缘剪断，路过的点描一圈亮边，终点一圈实环
func _draw_trail(pos: Dictionary, rect: Rect2, ink: Color) -> void:
	if not trail_shown():
		return
	var segs: Array[PackedVector2Array] = []
	for i in range(1, hover_trail.size()):
		var a := hover_trail[i - 1]
		var b := hover_trail[i]
		if not pos.has(a) or not pos.has(b):
			return
		var pts := trail_step_points(a, b, pos, rect)
		var sp := PackedVector2Array()
		for q in pts:
			sp.append(to_screen(q))
		sp = _trim(sp, NODE_RADIUS + 4.0, NODE_RADIUS + 4.0)
		if sp.size() >= 2:
			segs.append(sp)
	var rim_w := TRAIL_W + TRAIL_RIM * 2.0
	for sp in segs:     # 三遍：暗影 → 亮边 → 墨芯（先把所有段的外层画完，接头不被下一段的外层盖住）
		draw_polyline(sp, TRAIL_SHADOW, rim_w + 2.0, true)
	for sp in segs:
		draw_polyline(sp, TRAIL_RIM_COLOR, rim_w, true)
	for sp in segs:
		draw_polyline(sp, Color(ink, 1.0), TRAIL_W, true)
	for i in range(1, hover_trail.size()):
		var sp := to_screen(pos[hover_trail[i]])
		var last := i == hover_trail.size() - 1
		var r := END_RING_R if last else NODE_RADIUS + 4.0
		draw_arc(sp, r, 0.0, TAU, 48, TRAIL_SHADOW, TRAIL_RIM * 2.0 + 2.0, true)
		draw_arc(sp, r, 0.0, TAU, 48, TRAIL_RIM_COLOR, TRAIL_RIM * 2.0, true)
		if last:
			draw_arc(sp, r, 0.0, TAU, 48, Color(ink, 1.0), END_RING_W, true)


## 一枚棋子：脚底中心（图的 json `anchor`）对准 [param foot]，高 [param h]；脚下一枚淡影
func _draw_pawn(foot: Vector2, h: float, alpha: float, squash: float, art_name: String) -> void:
	if alpha <= 0.0:
		return
	var shadow := PackedVector2Array()
	for k in 20:
		var a := TAU * float(k) / 20.0
		shadow.append(foot + Vector2(cos(a) * PAWN_SHADOW.x * 0.5 * h / PAWN_H, sin(a) * PAWN_SHADOW.y * 0.5 * h / PAWN_H))
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.2 * alpha))
	var tex := UiTheme.art_cached(art_name)
	if tex != null:
		draw_texture_rect(tex, pawn_rect(foot, h, squash, art_name), false, Color(1, 1, 1, alpha))


## 棋子图画在哪（屏幕坐标）：高 [param h]，图的 `anchor`（脚底中心，json 里按 `size` 的逻辑尺寸给）对准 [param foot]。只看像素，和缩放无关
func pawn_rect(foot: Vector2, h: float = PAWN_H, squash: float = 1.0, art_name: String = UiTheme.ART_MAP_PAWN) -> Rect2:
	var tex := UiTheme.art_cached(art_name)
	var meta := UiTheme.art_meta(art_name)
	var sz: Array = meta.get("size", [tex.get_width(), tex.get_height()] if tex != null else [h, h])
	var anchor: Array = meta.get("anchor", [float(sz[0]) * 0.5, float(sz[1])])
	var k := h / float(sz[1])
	return Rect2(foot - Vector2(float(anchor[0]) * k, float(anchor[1]) * k * squash), Vector2(float(sz[0]) * k, float(sz[1]) * k * squash))


## 步数 / 传送的小纸签，中心在 [param at]；和已经摆了的签叠上就往下错开
func _draw_tag(text: String, at: Vector2, placed: Array[Rect2], ink: Color = UiTheme.INK) -> void:
	if _font == null:
		return
	var tw := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT).x
	var box := Rect2(at - Vector2(tw * 0.5 + 8.0, TAG_H * 0.5), Vector2(tw + 16.0, TAG_H))
	var guard := 0
	while placed.any(func(r: Rect2) -> bool: return r.intersects(box)) and guard < 6:
		box.position.y += TAG_NUDGE
		guard += 1
	placed.append(box)
	var sb := UiTheme.art_box(UiTheme.ART_MAP_TAG)
	if sb != null:
		draw_style_box(sb, box)
	draw_string(_font, Vector2(box.position.x + 8.0, box.position.y + TAG_H * 0.5 + TAG_FONT * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT, ink)


## 摆过的签（测试看）：这一帧画了哪些字
func tags_text() -> Array[String]:
	var out: Array[String] = []
	if current_id < 0 or not _hop.is_empty():
		return out
	for id in reachable:
		if bool(reach_teleport.get(id, false)):
			out.append(UiText.t("map.tag_teleport"))
		elif int(reach_cost.get(id, 1)) > 1:
			out.append(step_tag(int(reach_cost.get(id, 1))))
	return out


## 墨路上的「计二步」签（221 F1：按当前语言；数写成字，十以上写数字）
static func step_tag(cost: int) -> String:
	return UiText.t("map.tag_steps") % _count_word(cost)


## 汉字的数（测试照它对「计N步」的中文）
static func _han(n: int) -> String:
	const DIGITS := ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
	return DIGITS[n] if n >= 0 and n <= 10 else str(n)


## 当前语言的数（中文同 [method _han]）
static func _count_word(n: int) -> String:
	var words := UiText.t("map.count_words").split(",")
	return words[n] if n >= 0 and n < words.size() else str(n)


## 行进的虚线：段 [constant PATH_DASH]、隙 [constant PATH_GAP]，整串往离开玩家的方向挪 [param phase] 像素
func _march_line(pts: PackedVector2Array, width: float, color: Color, phase: float) -> void:
	var total := _length(pts)
	var period := PATH_DASH + PATH_GAP
	var d := fposmod(phase, period) - period
	while d < total:
		var a := maxf(d, 0.0)
		var b := minf(d + PATH_DASH, total)
		if b > a:
			draw_polyline(_sub_line(pts, a, b), color, width, true)
		d += period


static func _length(pts: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


## 折线上离起点 [param d] 处的点
static func _point_at(pts: PackedVector2Array, d: float) -> Vector2:
	var left := d
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		if left <= seg and seg > 0.0:
			return pts[i - 1].lerp(pts[i], left / seg)
		left -= seg
	return pts[pts.size() - 1]


## 折线上 [param a]～[param b] 那一截
static func _sub_line(pts: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var out := PackedVector2Array([_point_at(pts, a)])
	var walked := 0.0
	for i in range(1, pts.size()):
		walked += pts[i - 1].distance_to(pts[i])
		if walked > a and walked < b:
			out.append(pts[i])
	out.append(_point_at(pts, b))
	return out


## 两头各剪掉一截（从节点边缘起、到节点边缘止）；剪没了返回空
static func _trim(pts: PackedVector2Array, head: float, tail: float) -> PackedVector2Array:
	var total := _length(pts)
	if total <= head + tail:
		return PackedVector2Array()
	return _sub_line(pts, head, total - tail)
#endregion


## 跟随原路绘制，不改节点命中区或移动命令。
func _draw_guide(pos: Dictionary, rect: Rect2) -> void:
	if guide_path.size() < 2:
		return
	var next := guide_path[1]
	var goal := guide_path[-1]
	var hot := _hover_id == next or _hover_id == goal
	var gold := Color("ffc858")
	for i in range(1, guide_path.size()):
		var a := guide_path[i - 1]
		var b := guide_path[i]
		if not pos.has(a) or not pos.has(b):
			continue
		var points := PackedVector2Array()
		for q in trail_step_points(a, b, pos, rect):
			points.append(to_screen(q))
		var length := _length(points)
		var d := NODE_RADIUS + 10.0
		while d < length - NODE_RADIUS - 6.0:
			draw_circle(_point_at(points, d), 3.0 if hot else 2.0, Color(gold, 1.0 if hot else 0.55))
			d += 13.0
		if i == 1 and length > 2 * NODE_RADIUS + 18.0:
			var tip := _point_at(points, length - NODE_RADIUS - 6.0)
			var dir := tip.direction_to(_point_at(points, length - NODE_RADIUS - 17.0))
			draw_polyline(PackedVector2Array([tip + dir.rotated(0.55) * 11.0, tip, tip + dir.rotated(-0.55) * 11.0]), gold, 3.0, true)
	if pos.has(next):
		draw_arc(to_screen(pos[next]), NODE_RADIUS + 5.0, 0, TAU, 48, gold, 3.0, true)
	if pos.has(goal):
		var pole := to_screen(pos[goal]) + Vector2(-16, -39)
		draw_line(pole, pole + Vector2.DOWN * 21, gold, 2.5, true)
		draw_colored_polygon(PackedVector2Array([pole, pole + Vector2(16, 5), pole + Vector2(0, 10)]), gold)


static func _detail(z: float) -> float:
	return smoothstep(0.26, 0.82, z)


static func _stamp_radius(z: float, key: StringName = &"") -> float:
	var extra := 4.25 if key == &"core" else (1.65 if key in [&"elite", &"extract"] else 0.0)
	return lerpf(12.5, 19.0, _detail(z)) + extra


static func _halo(z: float) -> float:
	return lerpf(7.5, 9.0, _detail(z))


static func _pawn_scale(z: float) -> float:
	return lerpf(0.8, 1.0, _detail(z))
