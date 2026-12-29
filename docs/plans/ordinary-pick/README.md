# 普通升级选牌窗口 · 静态对照与翻册试样

> 设计已交件 · 2026-12-29 · Codex 视听 · 普通升级非全屏 A/B/C 设计，分支 `codex/ordinary-pick-study`。

以 main 的 ce960a882 为基准，Godot 4.6.3 试用台选用中文、1600 × 900，固定背负、调息、安歇及等级状态。先截取当前游戏画面，随后在同一窗口内对照三种布局与一版混合材质。地图压暗程度、卡面、分类和牌名均沿用游戏原有组件。

| 画面 | 结构 | 取舍 |
| --- | --- | --- |
| [当前版本](main.jpg) | 浅色石板，顶部横向等级条 | 等级条与牌组之间的空白较多 |
| [A 羊皮纸手稿](A.jpg) | 两侧卷轴，上下对称留白 | 卷面缩短，三张牌居中 |
| [B 木质展示匣](B.jpg) | 窄木框，三个独立凹槽 | 卡位分明，边框和金属件更显眼 |
| [C 冒险者记录册](C.jpg) | 皮封、装订环与书签 | 收窄左侧页边，牌组靠近装订线 |
| [C+A 羊皮纸记录册](CA.jpg) | 沿用 C 的皮封、装订环、书签与卡位 | 内页使用 A 的暖色羊皮纸，上下及右侧纸缘轻微加深 |

上表只比较静态外观。所有试样均取消窗口内的等级进度条，仅展示普通三选一，未接入正式游戏。未处理额外操作栏、滚动、悬浮说明和多尺寸适配，动画和音效另见下方翻册试样。

从仓库根目录在独立的 Godot 用户目录运行预览，输出目录自行指定。

```bash
HOME="$(mktemp -d)" godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1600x900 -s "$PWD/docs/plans/ordinary-pick/preview.gd" -- /tmp/ordinary-preview level zh
```

## C+A 分类标签试样

[局部对照](tags.png)从上到下依次为[原标签](CA.jpg)、[缝线皮签](leather.jpg)、[黄铜嵌牌](plate.jpg)和[燕尾折带](silk.jpg)。皮签呼应皮封，嵌牌延续卡框的双线和菱形装饰，折带呼应右下角的书签。

三版均把字号从 19 调到 23，固定使用背负、调息和安歇，只展示中文的探索、属性两类。局部对照取自整窗截图的前两张牌。

### C 燕尾折带细化

[整窗预览](woven.jpg) · [局部对照，上旧下新](woven.png)

折带中央微微拱起，两端向后折回，金线随布面弯曲。文字两侧的小菱形沿用书签的图案。整条折带在卡片坐标中上移 6 像素，给背负的卷毯留出空隙。

## 翻册试样

[带声音的完整视频](journal.mp4) · [翻册音效](opening.wav)

只在 C+A 和新版燕尾折带的组合下演示。封皮沿左缘转动，两张扉页错开 0.25 秒卷起。第一页是山林路线图，第二页是植物观察笔记。罗盘从封皮烫金延续到地图角标和笔记页水印。两页均为装饰插图，与当前地图和选牌结果无关。封皮和纸页使用分段投影，三张牌在原位随页面翻开露出。约 1.83 秒后翻页结束。仅供预览，未接入正式选牌流程。

音效将 Sound 生成的翻书拟音分层调速，与项目已有的 bag_place_leather、bag_pick_leather、bag_land_light 混合。视频按 60 帧每秒从 Godot 逐帧导出，配入同一条 WAV，末帧延长 1.5 秒供查看。没有录入其他游戏声音。

在仓库根目录执行以下命令可复现画面和音轨。

```bash
d=docs/plans/ordinary-pick
out="$(mktemp -d)"
HOME="$out" godot --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --resolution 1600x900 -s "$PWD/$d/preview.gd" -- "$out" level zh movie
ffmpeg -framerate 60 -i "$out/f%03d.jpg" -i "$d/opening.wav" -vf 'scale=in_range=full:out_range=tv,format=yuv420p,tpad=stop_mode=clone:stop_duration=1.5' -af 'apad=whole_dur=3.52' -c:v libx264 -crf 15 -preset fast -c:a aac -b:a 192k -movflags +faststart "$out/journal.mp4"
```

## 普通升级正式入口

[实机开场录像](live.mp4) · 1600 × 900，60 帧每秒。以 32cf2babb 为基准，固定背负、调息、安歇后从地图调用 show_level_pick，画面由正式界面渲染。为便于试听，视频只配入按实录时间对齐的游戏内翻册音效。上面的试样脚本和静态截图保留作历史对照，复现旧方案请使用 32cf2babb。

普通升级自动翻册，鼠标左键或确认键跳过。关闭界面动画、同一批牌重开和重选都不重播。个人质变、信仰质变、改信和初种沿用原界面。正式素材在 assets/ui/level/journal，运行时不读取本目录。
