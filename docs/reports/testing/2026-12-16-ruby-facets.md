# 血色红宝石 · 分组切面反射

2026-12-16，Godot 4.7.2 Compatibility，1600×1000，48 fps。美术分支 codex/item-art-refresh，基线 fa9fba52d。只改 ruby_sweep 对照场景。静态贴图、心形轮廓、背包和七件道具布局未改。B1、B2 是本轮新样板。

## 对照条件

A 沿用宽光单扫。B1 与 B2 均取消连续光带，按原图分出 37 块反光面，排成 8 个斜向组，同一面的所有三角形共用一个亮度变化时序。每组内同时反射，反射强度按面区分。光从左上往右下滑过，每轮 3 秒，只扫一次。

光轴位置为 (秒数 − 0.90) × 940。八组峰值位置依次为 −390、−275、−160、−50、60、165、275、385 母图像素。相邻峰值间隔约 112～122 毫秒。B1 的单侧渐变宽度为 112 像素，B2 为 168 像素，后者使相邻组交叠更久。速度、峰值系数和分组均相同。

## 复现

创建 out60 和 out48 输出目录。直接运行场景可用空格暂停，左右键逐帧，S 切换半速，V 切换格宽。

```sh
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/ruby_sweep.tscn -- --proof out60
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/ruby_sweep.tscn -- --record out60
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/ruby_sweep.tscn -- --small --record out48
```

## 验证结果

- 静帧和两档录像均返回 SWEEP_OK modes=3 items=7。每档 144 帧。0 和 1.65 秒 PNG 的 SHA-256 相同。
- 对上排三列宝石，以中心 (360,356)、(800,356)、(1240,356) 为原点，比对横向 −102 至 101、纵向 −122 至 121 的 PNG 像素。A 在 0、0.62、0.70、0.78、0.90、1.04、1.10、1.65 秒与上轮同刻完全相同。后两列在 0 和 1.65 秒与上轮静态像素相同。
- 每组取两处母图坐标，依次为 (446,242)/(291,391)、(493,265)/(388,409)、(432,598)/(293,641)、(655,428)/(572,660)、(722,630)/(519,836)、(755,544)/(827,723)、(916,581)/(889,751)、(983,580)/(1001,483)。按着色器裁边和显示尺寸映射到录像原始 JPG，放大图测 3×3 区域，背包测单像素。用 0.299R + 0.587G + 0.114B 取第 0～79 帧中的亮度峰值，与理论帧号（保留一位小数）对比。
- 两方案共 96 处峰值。三档均按预定次序亮起。B1 最大偏差 0.4 帧，B2 在放大图、60 和 48 像素下的最大偏差分别为 0.6、0.7、1.3 帧。48 像素 B2 的最外侧首组两点实测峰值相差 2 帧，其余组相差至多 1 帧。记录的是采样亮度，非着色器时钟偏差。
- 未观察到游戏缺陷或录制工具异常。无预期负向用例。未做正式局内接入、全量回归、性能评估或玩家盲测。
- 本地实机证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/facets/` 下的 compare.gif、slow.gif、mini/bags.gif、normal.mp4、mini/normal.mp4、sweep-*.png 和同目录日志。slow.gif 为 B1、B2 三分之一速度回放。mini/bags.gif 仅裁切拼接标签与背包，未缩放。
