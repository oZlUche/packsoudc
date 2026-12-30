# 五种包底的辨识度对照

显示层审查，未替换游戏贴图或改动玩法。Godot 4.7.2，InventoryView 每格 60 像素，14×7 棋盘。项目运行目录 9d84954ab，五种包和上轮十件道具使用 fd4ff4e7f 资源。下方两条长条包与小背包只作填充对照。

在完成导入的项目根目录执行以下命令，末尾参数指向已建好的输出目录。复现脚本默认直接读取项目贴图。

```
godot --rendering-method gl_compatibility --audio-driver Dummy --script res://docs/reports/testing/images/bag-readability/bagpass.gd -- <输出目录绝对路径>
```

| 状态 | A 原版 | B 临时降低反差 | 可用格剩余 | 跨包件数 |
|---|---|---|---|---|
| 空包 | [A](original-empty.png) | [B](soft-empty.png) | 81/81 | 0 |
| 满载 | [A](original-full.png) | [B](soft-full.png) | 0/81 | 0 |
| 满载且跨包 | [A](original-cross.png) | [B](soft-cross.png) | 0/81 | 6 |

跨包物件为雷殿锤、两块钢锭、麦酒和两根雷击木。雷殿锤柄旁有指环和祖母绿，黄金桂冠下放罗盘。初次试摆时一块钢锭落在羽兜缺口，已改到晶壳与羽兜交界并重新截图。最终两组均无放置失败。

B 仅在本次预览的纹理缓存中降低棋盘布袋底色反差、晶壳切面和羽纹亮度，保留轮转架。棋盘布袋仍有 OddBagMarks 绘制的深浅格与红绿菱形，明暗层覆盖到包边。建议优先降低晶壳和羽兜的纹路反差，保留轮转架。棋盘布袋后续要一起核对叠加层与底图，避免影响格色判断。未覆盖旋转、拖拽、导出包及其他缩放。