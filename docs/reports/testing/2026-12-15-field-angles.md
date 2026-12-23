# 行囊试摆 · 视角与接触阴影

2026-12-15，基于 631d3a2dd，Windows Godot 4.7.2、OpenGL Compatibility，1600×1000。

## 复现

在 Godot 导入项目，打开 tools/field_kit/angles.tscn 按 F6。左右各为同一份 GridInventory 的 InventoryView，共用 6×5 格、五个包、24 件道具。苹果、奶酪和书仅在样板定义，占格分别为 1×1、1×1、2×2。卷轴 4×1 跨军用行囊和腰包。布局固定，避免观察期间两侧发生位移。

按 1、2 分别切换两侧接触阴影，空格在 112 和 60 像素格之间切换。也可点击下方按钮。默认左侧斜视、右侧正交加阴影。先将两侧阴影关闭对比视角，再单独切换右侧验证阴影。两套画稿分别绘制，存在笔触、光照和轮廓差异。

以下验证命令需要图形设备，最后一个参数换成已有的可写目录。PNG 已提交，只有重切图时才需要最后一行，重切后再次导入。

```sh
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/angles.tscn -- --proof <output_directory>
godot --headless -s tools/field_kit/bake_angles.gd
```

## 验证结果

- 16 张独立透明 PNG、每格 160 像素。位置、贴图尺寸、30 格占用及卷轴横跨两个包检查通过，日志输出 ANGLE_PROOF_OK=true。
- compare、no-shadow、reverse、both、original、actual 六张实机截图可按上述命令复现。恢复默认设置后与首次截图 SHA-256 一致。以无阴影为基准，在 112 像素棋盘每隔 4 像素抽样，单开右侧时左右变化点为 0、8196，单开左侧时为 7949、0，双开为 7949、8196。
- 观察到正交奶酪的厚度信息较少。初版切图脚本的类型推断报错已修复，斜向卷轴改为独立宽幅源图。没有预期负向用例，未发现正式游戏缺陷。
- 未覆盖正式局、拖拽、实物键鼠输入、其他分辨率或全量回归。截图为本地证据，不入库。
