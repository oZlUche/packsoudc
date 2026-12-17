# 道具逐件审阅与同包复核

基线为美术分支 3ff239d71。[逐件意见](../../../tools/field_kit/atlas/individual.tsv)记录原画在背包尺寸下的轮廓、分面和纹理。逐件查看 426 张主图，保留 397 件。22 个额外状态仅校验双档资源，未单独重绘。少量局部反光或密纹仍能读出结构的道具保留，重点重绘整面斑驳、细节糊成一团或过于符号化的 29 件。

## 复现

1. 用基线的 assets/items 目录作为独立输入。运行 Godot 4.7.2 `--headless --script res://tools/field_kit/render_ink.gd -- <基线目录> res://assets/items --direct`。仅导出 masters/direct 中的原稿，按原主体范围和异形连接点配准，加接触阴影，跳过统一着色。得到 60 和 160 像素两档共 58 张。未调整道具数据。
2. 运行 `node tools/field_kit/atlas/build.mjs` 校验图鉴。运行 Godot `--headless --import`，再以 `--headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_ground_silhouette.gd test_ground_tilt_198.gd test_content_snapshot.gd` 验证。6 套件共 717 个断言通过，退出码 0。
3. 本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/`。该目录含原图 base、配置 list.json、检查脚本 holes.cjs、实机脚本 capture.gd、gallery.html 和测试日志。项目根目录运行 Godot `--rendering-method gl_compatibility --resolution 744x564 --audio-driver Dummy --fixed-fps 48 --script <证据目录>/capture.gd -- <证据目录>`，比较 before0 与 after0、before1 与 after1。使用真实 GridInventory 和 InventoryView，12×9 棋盘铺 12 个皮革包，格宽 60 像素，固定顺序自动摆放，前后分别为 50、51 个实例（含背包）。空位填充候选未放下的清单前后一致。两组覆盖全部 29 件新图。浏览器检查逐件页 29 和 426 两档图像解码与单幅切换通过。

## 结果与范围

- 初版两把处刑巨刃柄尾越过右下空格。左移后检查两档重绘图，空格中 alpha 大于 50/255 的像素为零。实机可见金马像头部在板甲下方缺口。未发现新的占格问题。
- 截图工具直接读取 PNG 触发非导出用法警告。无头测试退出报告 ObjectDB、RID、资源和分配器未释放，原因未定位，未计为断言失败。
- 本轮未安排预期负向用例。未覆盖完整局内流程、导出包或其他 UI 缩放，也未验证全量旧着色流程重新烘焙。
