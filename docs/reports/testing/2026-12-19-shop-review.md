# 局内商店布局和操作审阅

2026-12-19，Godot 4.7.2，美术分支。结论和建议见[第一轮审阅](../../plans/2026-12-19-shop-layout.md)，未修改商店产品逻辑。

## 复现

1. 在项目目录建好独立输出目录，运行 Godot `--rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_shop_review.gd -- 输出目录`，再在末尾加 `--refresh` 跑一次。通过测试环境构造当前 ShopScreen，固定节点种子 17，随身商品两件。两次分别设置零次与一次换货机会。
2. 记录首次说明、普通空桌、解锁换货、买入、双向交换、我方差 2 金币、商人只有 3 金币七种画面。用同一场景连续重置桌面并设置双方资金，各画面余额不代表连续成交。检查日志无 SCRIPT ERROR 且七张原图均为 1920 × 1080。游戏逻辑视口为 1778 × 1000。
3. Godot 参数 `--headless --script res://tests/run_tests.gd -- test_shop_keys.gd test_shop_tent_233.gd test_shop_barter_290.gd test_panels_nine_255.gd`。4 套 283 项断言通过，跳过 0。
4. 本地证据保存在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/shop-review`。index.html 可切换七个场景，已逐个加载查看。idle.log、tech.log 记录坐标和交易状态，tests.log 记录断言。相应 .err 记录引擎输出。

## 结果与边界

- 游戏界面。商人货架和玩家棋盘起始高度分别为 162 和 170。天秤中心为 889，两块棋盘间中线为 1008。首次教学挡住标题，店主气泡遮挡左上商品。单买支付 5 和混合净收 1 都显示「够了」，方向难辨。属于布局与提示问题，未发现这些样例有结算错误。
- 测试工具。原生窗口在本机得到 1920 × 1071，改用固定 SubViewport。初版结束函数与 CliTool 字段同名，已修复后重新运行。仓库用例仍有锚点警告，退出时有资源和 RID 残留，本轮未定位原因。
- 预期负向场景。双方钱不够时分别为 short 和 cant_pay，成交按钮禁用符合现行规则。
- 范围。审阅截图使用独立商店场景，未执行成交，不含完整地图、地面层与实鼠拖放。未覆盖英文大字号、所有角色及满包溢出。
