# 物品悬浮窗与按钮

现成探针：`tools/probe_food_tip.gd`（食物）、`tools/probe_poison_tip.gd`、`tools/probe_pin_dial.gd` 等。

```bash
xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/probe_food_tip.gd -- /tmp/tip.png <道具 id...>
```

道具 id 是 `data/items/<id>.tres` 的文件名。探针按背包里的按钮顺序（放到地上 → 锁定 → 吃 / 烤 …）摆好悬浮窗并截一张。

## 坑

- xvfb 下鼠标悬停弹不出节点提示，探针直接调用 `HoverTip.show_item`；报告里要注明这一点。
