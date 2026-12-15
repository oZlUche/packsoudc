# P06-2A 取得与预告、P07-1G 双盾提示 · 主线定向核验

2026-12-15 · Linux，Godot 4.7.1.stable.official.a13da4feb。分别按下列代码 SHA 导出项目，复用导入缓存后重新执行 `godot --headless --path . --import`，两次退出 0。每个图形组合隔离 HOME、XDG 和临时目录。只验这两项，[按地图开包第二轮](../../collaboration/推进/P06.md) 尚未实现或验收。本报告不放行阶段。

## P06-2A 开发中预验

[#1442](https://github.com/oZlUche/packsoudc/pull/1442) · `5b83712af` → [b6ab4af23974a094efab929a1393bcbab6a3521c](https://github.com/oZlUche/packsoudc/commit/b6ab4af23974a094efab929a1393bcbab6a3521c)。核对新局搜索候选、存读、旧包领取及出发预告增量。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p06_bag_access /test_fusion_reform_c
godot --headless --path . --script res://tools/p06/bag_seeds.gd -- 1 60
```

- 逻辑 114、界面 55、相邻 21，共 190 断言通过，跳过 0，退出 0。运行既有用例核对取消、领取、重开读档防重复、写失败回滚、旧包落地战败归架，牺牲匣预告从空到一件再回空，双匣仅低 UID 生效。装一件有战败对照，其他状态的预告不能代替所有真实失败组合。带回路线省略遭遇并强制撤离。
- 工具给 free_mode 注入版本规则，同种子 1～60 遍历节点并直接打开搜索会话。两组各普通搜索 1,919 次，资源点 707 次均无四包。启用后信使背囊 5（首次 21 号种子、节点 10、第 3 搜），牺牲匣 4（种子 5、节点 41、第 2 搜），孤王 6、铆钉 7。旧局两只新包均 0，旧两包各 8。仅说明可命中，不代表自然步行、正式开放或概率结论。
- **规则冲突**　测试明确要求下限 2 能命中新包，实际调用共用候选。正数保底应排除两只，只有任意主抽可出。自测通过没有消除此冲突。[QA-Bag-Access](../../collaboration/qa/未解决区/QA-Bag-Access.md) 接修复、存档名单边界和实际行走补验。领取与预告可继续，投放未放行。

## P07-1G 核心提示通过，截图工具需修复

[#1435](https://github.com/oZlUche/packsoudc/pull/1435) · `a7ba4500b` → [b6c26f88de467d874c2b79d7206bc9b193b423dd](https://github.com/oZlUche/packsoudc/commit/b6c26f88de467d874c2b79d7206bc9b193b423dd) · [Claude 简报](https://github.com/oZlUche/packsoudc/blob/9a93b547d/docs/collaboration/推进/工作中/claude-2/P07-1G.md)。核对提示判定、演示界面与测试差异。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_earth_hints /test_p07_earth_demo
godot --headless --path . --script res://tools/p07/earth_demo.gd -- --replay
```

提示 552、原演示 512，共 1,064 断言通过，跳过 0，退出 0。原 19 步回放退出 0。核对选源不拖动、不可移动状态、斜角不相邻、合法位置轮廓与折叠。两种摆法均从各 +1 到来源 +0、邻盾 +2。通过演示快照核对提示不改布局、撤销、UID 或后续抽取。仅限隔离演示，未验证正式局存盘、实战接入或新增赐福。

## 自动图形与证据

每个项目以对应版本执行下列一条。lang 取 zh、en，tier 取 small、medium、large，每次指定独立可写 out 目录。

```sh
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p06/bag_access_shot.gd -- "$out" "$lang"
PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --audio-driver Dummy --fixed-fps 30 --rendering-driver opengl3 --script res://tools/p07/earth_demo.gd -- --hints --shot="$out" --lang="$lang"
```

- 2A 六组各 7 图。抽读中文中号领取与空匣、英文大号有物与双匣，双匣说明仅标记 1 生效。补录搜索及六组出图退出码均为 0，搜索两次日志一致。
- 1G 六组均退出 0，各 13 图，回放报 14 步 0 差异。抽读中文中号、英文大号斜角、轮廓和分担。六组均在 STEP 14 close 报 `SCRIPT ERROR: Out of bounds get index '14'`，见 [QA-Earth-Hint-Shot](../../collaboration/qa/未解决区/QA-Earth-Hint-Shot.md)。故截图流程未通过。
- 两组退出日志仍有 ObjectDB、资源残留或 RID 等清理信息，未判定新增归因。模拟拒绝与写失败是预期负例，截图越界不属负例。Claude 自报的其他检查不计入实测。当前环境未挂载共享截图目录，截图与日志仅在临时测试目录，复跑用上方命令。无阶段全量，未逐帧审图，真人与实机待统一验证。
