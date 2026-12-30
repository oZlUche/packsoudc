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
## 定稿及交互检查

三个规格的棋盘布袋把 B 版的明暗直接保存在贴图里，去掉重复格色层，保留包边。空心晶壳和飓燕羽兜使用固定底纹，轮转架未改。前面的 A/B 图是改动前的设计对照。

| 状态 | 静置 | 悬浮左包 | 悬浮右包 | 拖拽 |
|---|---|---|---|---|
| 满载 | [静置](fixed-full-idle.png) | [左包](fixed-full-hover.png) | [右包](fixed-full-right.png) | [拖拽](fixed-full-drag.png) |
| 跨包 | [静置](fixed-cross-idle.png) | [左包](fixed-cross-hover.png) | [右包](fixed-cross-right.png) | [拖拽](fixed-cross-drag.png) |

复现时将上方命令中的 bagpass.gd 换为 checkbags.gd。实测在隔离工程载入改后脚本和新贴图缓存，复现脚本默认用项目导入资源。两组均为 81/81 格，跨包组有 6 件跨包。向 InventoryView 传入格内鼠标移动，分别从左右包移出。通过 grab_requested 拿起祖母绿，用 DragLayer 指向羽兜、取消，再拿起并放回原位。移出、取消和放回后的截图均与对应静置图哈希相同。联动视图也检查了出图。未跑全量套件，未覆盖整局、旋转、高清缩放和导出包。
