# 任意场景截图

```bash
xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/capture_scene.gd -- /tmp/shot.png [res://场景.tscn]
```

不给场景就截启动选择器 `ui/launcher.tscn`。只能证明「画得出来」，不能证明流程走得通；要证明流程用 `walk_template.gd`。
