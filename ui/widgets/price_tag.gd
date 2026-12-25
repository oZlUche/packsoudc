## 商店价签（226 §1.5，作者 17:25 定乙 铜挂牌 `notice/price_bronze`）：挂在货架格下面，挂绳朝上；
## 挂绳和边框按美术边距保留；签身根据文字、金币和留白撑开。
## 卖掉了照旧写价钱，再盖 `notice/stamp_sold`（英文 `_en`）：戳 56 × 56，中心对准价签右上角，往上压到商品格、不挡价钱。点不着。
## 251 补充一 §10.1：[member coin] ≥ 0 是金币式 —— 签身上画「金币 + 数字」（[CoinLabel] 那枚币），不写「币」字（基地集市用）
class_name PriceTag
extends Control

const ART := "notice/price_bronze"
const STAMP_ART := "notice/stamp_sold"
## 签身从图顶下 12 起（挂绳）
const BODY_TOP := 12.0
const LEFT := 26.0
const RIGHT := 12.0
const FONT_SIZE := 20
const SUFFIX_SIZE := 14
const STAMP := 56.0
const INK := Color("2a1d0c")
const TITLE_FONT := 13
const TITLE_MIN := 10
## 货名那一行多高
const TITLE_H := 18.0

var text := "":
	set(v):
		text = v
		_fit()
		queue_redraw()
## 金币式的钱数；-1 = 写 [member text]
var coin := -1:
	set(v):
		coin = v
		_fit()
		queue_redraw()
## 金币式时接在数字后面的一段字（局内商店写尺寸「　1×1」）
var suffix := "":
	set(v):
		suffix = v
		_fit()
		queue_redraw()
## 集市（作者 2026-12-05）：签身上头一行写货名，价钱在下一行；空 = 只写价钱
var title := "":
	set(v):
		title = v
		_fit()
		queue_redraw()
## 价签最宽多少（0 = 不限）：货名太长按这个缩字号（最小 [constant TITLE_MIN]）
var max_w := 0.0:
	set(v):
		max_w = v
		_fit()
		queue_redraw()
## 签至少多宽（0 = 照字撑开）：集市格子里铺满一格宽，货名和价钱居中
var min_w := 0.0:
	set(v):
		min_w = v
		_fit()
		queue_redraw()
## 卖掉了：盖已售戳
var sold := false:
	set(v):
		sold = v
		queue_redraw()
## 作者 2026-10-27 17:13：钱不够买 —— 价钱写红
var poor := false:
	set(v):
		poor = v
		queue_redraw()
const POOR_INK := Color("b0261c")

var _box: StyleBoxTexture = null
var _price_w := 0.0


func _init(p_text: String = "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	text = p_text


## 金币式：一张写着 [param amount] 的价签
static func coins(amount: int) -> PriceTag:
	var p := PriceTag.new()
	p.coin = amount
	return p


func _coin_side() -> float:
	return roundf(UiTheme.sz(FONT_SIZE) * CoinLabel.COIN_SCALE)


func _fit() -> void:
	var fs := UiTheme.sz(FONT_SIZE)     # 258：按字号档
	var f := UiPalette.cjk_font_bold()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if coin >= 0:
		w = _coin_side() + CoinLabel.GAP + f.get_string_size(str(coin), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		w += UiPalette.cjk_font().get_string_size(suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(SUFFIX_SIZE)).x
	var ink_height := maxf(f.get_height(fs), _coin_side() if coin >= 0 else 0.0)
	var padding := UiTheme.sz(6)
	var tw := 0.0
	var title_h := 0.0
	if title != "":
		tw = _title_w(_title_size())
		title_h = TITLE_H
		if max_w > 0.0:
			tw = minf(tw, max_w - LEFT - RIGHT - 2 * padding)     # 缩到最小还长：签不再加宽，字压在签里
	_price_w = w
	custom_minimum_size = Vector2(maxf(min_w, ceilf(maxf(w, tw) + LEFT + RIGHT + 2 * padding)), ceilf(BODY_TOP + title_h + ink_height + 2 * padding))
	size = custom_minimum_size


func _title_w(fs: int) -> float:
	return UiPalette.cjk_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## 货名的字号：放得下用 [constant TITLE_FONT]，放不下往小缩到 [constant TITLE_MIN]
func _title_size() -> int:
	var fs := UiTheme.sz(TITLE_FONT)
	if max_w <= 0.0:
		return fs
	while fs > TITLE_MIN and _title_w(fs) > max_w - LEFT - RIGHT - 2 * UiTheme.sz(6):
		fs -= 1
	return fs


## 戳的矩形（价签坐标）
func stamp_rect() -> Rect2:
	return Rect2(Vector2(size.x, 0.0) - Vector2(STAMP, STAMP) * 0.5, Vector2(STAMP, STAMP))


func _draw() -> void:
	var fs := UiTheme.sz(FONT_SIZE)     # 258：按字号档
	if _box == null:
		_box = UiTheme.art_box(ART)
	var box := _box
	if box != null:
		draw_style_box(box, Rect2(Vector2.ZERO, size))
	var f := UiPalette.cjk_font_bold()
	var left := roundf((size.x - _price_w) * 0.5) if min_w > 0.0 else LEFT + UiTheme.sz(6)
	var top := BODY_TOP
	if title != "":
		var ts := _title_size()
		var tf := UiPalette.cjk_font()
		var ty := BODY_TOP + 4.0 + (TITLE_H + tf.get_ascent(ts) - tf.get_descent(ts)) * 0.5
		var from := RIGHT if min_w > 0.0 else LEFT
		draw_string(tf, Vector2(from, ty), title, HORIZONTAL_ALIGNMENT_CENTER, size.x - from - RIGHT, ts, INK)
		top += TITLE_H
	var mid := top + (size.y - top) * 0.5
	var y := mid + (f.get_ascent(fs) - f.get_descent(fs)) * 0.5
	if coin >= 0:
		var side := _coin_side()
		CoinLabel.draw_coin(self, Rect2(Vector2(left, mid - side * 0.5), Vector2(side, side)))
		var num := "%d" % coin
		draw_string(f, Vector2(left + side + CoinLabel.GAP, y), num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, POOR_INK if poor else INK)
		if suffix != "":
			draw_string(UiPalette.cjk_font(), Vector2(left + side + CoinLabel.GAP + f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, y), suffix, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(SUFFIX_SIZE), INK)
	else:
		draw_string(f, Vector2(left, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
	if sold:
		var tex := UiTheme.art_cached(UiTheme.lang_art(STAMP_ART))
		if tex != null:
			draw_texture_rect(tex, stamp_rect(), false)
