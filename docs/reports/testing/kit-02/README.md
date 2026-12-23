# KIT-02 测距轮、足印拓板、分光镜、抄经夹

- `walk.gd`：真实游戏场景里从背包按钮逐件用一遍，输出在 `walk-output.txt`。为了走得动，路上的点先清空；脚下的野兽点用「打赢」信号代替真打一场。
- `sources.gd`：搜索抽 4000 次、商店开 1500 家，数各档出现几次；四件的蓝、紫、金在两处都出现。

复制到 `tools/` 下运行，跑完删掉（连同 `.uid`）：

```
xvfb-run -a -s "-screen 0 1600x1000x24" godot -s res://tools/walk.gd
godot --headless -s res://tools/sources.gd
```

| 图 | 看什么 |
|---|---|
| ![地图标记](map-marks.jpg) | 测距标出「确定：事件」，拓印标出「确定有野兽　有兽材」 |
| ![夹住](folder-held.jpg) | 第二张写「夹住了」 |
| ![重选后](folder-after.jpg) | 重选后第二张还在，剩 1 次重选 |
