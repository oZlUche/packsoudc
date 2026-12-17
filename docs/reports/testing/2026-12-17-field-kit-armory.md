# 全武器图鉴、刀刃与装箭位置复验

2026-12-17 · Godot 4.7.2 · `codex/item-art-refresh` · 对照提交 `27c6d230c`

## 交付与设计取舍

在 `tools/field_kit/atlas/index.html` 点击「武器图鉴」或加 `?weapons`。按轮廓分成 11 组，分类只用于审图。可以按稀有度和实占格数切换布局，在 32、48、60、80 像素档打开名称或格线。右键复看标记与原图鉴共享，导出限制在当前图鉴。海报使用 `?weapons&poster`，可追加 `&group=r` 或 `&group=n`。

| 方式 | 件数 | 变化 |
|---|---:|---|
| 重绘并改形 | 14 | 两把处刑巨刃、斩首巨刃、压阵巨剑、放血刀、溃烂之刃和八把弓 |
| 保留上一轮轮廓 | 12 | 降低冷色钢面的大面积反光，保留亮刃和皮革 |
| 保留较早轮廓 | 112 | 按每件透明母图的明暗调整中间色，按冷暖区分材质并保留元素色 |

所有 138 件武器都从独立母图导出两档生产图。按每件 60 像素档贴图中 alpha 至少 128 的像素统计，各件等权，亮度为 0.2126R + 0.7152G + 0.0722B。112 件的暗部占比（小于 70）由 55.7% 降至 37.6%，亮部（大于 205）从 2.5% 到 2.6%。12 件的亮部由 12.9% 降至 9.0%。这些数据用于核对处理方向，手绘笔触和视觉分量仍看混装截图。

## 形状和游戏影响

- 两把处刑巨刃的圆孔、方头改为偏锋、内凹刀背和凸弧长刃，握柄缩短。2×5 异形改为 2×4 实心，仍为 8 格。斩首巨刃和压阵巨剑各从 6 格增至 8 格。
- 放血刀 5 → 3 格，溃烂之刃 4 → 3 格，均为 1×3。按既有 143、403 的逐格换算与取整规则，基础伤害分别由 18、14 调至 11，保留两者的状态效果。其余武器未改基础伤害。
- 放血刀不再满足大地赐福至少 5 格的要求。旧档的 `bloodletter_earth` 按退役表换回放血刀，保留实例编号并记录替换，失去大地赐福。未更改通用信仰门槛。
- 角弓、短弓 5 → 6 格，长弓、钢弓、蛇牙弓、复合弓与焰纹复合弓 6 → 8 格，赐福长弓 7 → 10 格。连同此前已占满 2×3 的粗制弓，9 把弓都把装箭点从弓身内移到弦右侧一列，保持每把原有的 1 或 2 个装填位。贴边放置要给箭留空间。坠星系列的格形和装箭点未改动。
- 武器 636 → 652 格。全图鉴 426 件共 1378 格。实际重量、默认价值、赐福资格和每格收益可随占格改变。旧档可能触发重新摆放。
- 5 套参考配装重新摆位。`rapid/3/0` 保留所有非背包道具，23 格物品超过原先 22 格容量，小包换成 2×3 粗麻袋，现有 24 格。神射手仅调整四个原包的摆放顺序，先皮背包、长包、小包、长包。原顺序放不进 2×5 的赐福长弓。比较过 12 种顺序，新顺序在 2、3 档各跑 12 个种子均保留招牌长弓。

## 实际游戏问题和修复

1. 粗制弓在上轮补弦后装填点落在自身占格内。按上述方式外移后，新增用例以 9 把弓的 4 个方向实放木箭，并检查战斗编译器的装填归属。
2. 敌人在空装填格上单独放好箭后，提前结束循环，留下旧坐标。按 `test_enemy_placer_165.gd` 中的测试弓手生成强度 2 的敌人，种子 2、15 重建时会有解毒包或解毒药囊与旧坐标重叠。改成所有装填结束后统一回写，两个种子和单独的原位补件回放用例均通过。
3. 战力估算器按原始与新占格对照，实际稀有度与估算相差至少两档的武器由 20 件增至 24 件。新增估低两档的是焰纹复合弓、角弓、蛇牙弓、压阵巨剑。同步了 `test_power_estimate_151.gd` 的已知偏差清单，也移除了前轮已回到一档内的处刑巨刃、刽子手巨斧、霜纹骨钢双手剑、雷纹骨铁大棒。未修改估算公式或稀有度。上述四件待实战确认，估算未计入全部弹药收益。
4. `tools/check_balance_scenarios.gd` 的 108 套配装中 102 套通过。与基线相同的 5 个布局错误为 `blade+drill+phalera/2/0`、`blade+drill/1/2`、`blade+sun/1/2`、`blade/1/2`、`shield/3/1`，另有 `burst/2/1` 缺失骨钢矛。60 套重建结果仍有 50 套与记录不一致。此检查仍返回失败。

## 复现及结果

母图改稿见绘制分支提交 `d5be5438f`、`d55227af0`、`8f787a154` 和 `274d8fa44`。最终版本的 `tools/field_kit/masters/weapon_review` 已与绘制提交逐文件核对。用项目根目录执行以下命令，导出工具去掉 `--write` 可做试运行。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --weapons --write
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --rendering-method gl_compatibility --resolution 1600x1000 --audio-driver Dummy --fixed-fps 48 --quit-after 150 res://tools/field_kit/night/preview.tscn -- --batch 043 --layered --proof "D:/proof/043"
godot --headless --script res://tests/run_tests.gd -- test_content_pipeline.gd test_content_snapshot.gd test_item_shape.gd test_shapes_143.gd test_grid_inventory.gd test_board_bags.gd test_item_value.gd test_enemy_placer_165.gd test_inventory_service.gd test_encumbrance.gd test_save_reliability_173.gd test_calibration.gd test_author_093.gd test_status_synergy.gd test_blessed_fusion_312.gd test_faith_earth.gd test_editor_111.gd test_attach_rules.gd test_components_batch_2.gd test_diag_pack.gd test_tag_taxonomy_250.gd test_builds_211.gd test_pools_279.gd test_fusion_reform_c.gd test_ground_tilt_198.gd test_sealed_items.gd test_pantheon_377.gd test_smith_counts_310.gd test_smithy_251.gd test_author_087.gd test_author_096.gd test_blessings.gd test_faith.gd test_fusion_lore_305.gd test_red_sources_281.gd test_faith_tip_257.gd test_keyword_tips.gd test_rule_text_142.gd test_tag_icons_193c.gd test_power_estimate_151.gd
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_loose_stall_layout.gd test_base_shops_ui_251.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

- 全部 276 张武器贴图均与前版不同。两种分辨率逐格比对 alpha 至少 128 的像素，实占格与数据一致。导出后图鉴核对 426 件、22 张状态贴图。
- 分别替换上述示例中批号和输出目录，027 至 049 共 23 组，均使用 6 个背包，覆盖 138 件武器，其中 108 件在本次布局中跨包。每格 48、60、80 像素共 69 张实机截图。逐组看过 48 档，未见相邻物品相互遮住。红皮包上深色弦线在小尺寸下仍较细。
- 游戏相关 40 套件 8886 项断言，美术界面 5 套件 242 项断言，共 9128 项通过，跳过 0 项。负向用例中未知模块、未知物品、非法背包操作、刻意放不下的断水和损坏存档解析报错均属预期。
- Chromium 验证全道具与全武器图鉴各 3 种排列、5 种缩放，另验视口宽度 1120、980、768、390、360 像素，未见重叠、缺图、错误拉伸或页面横向溢出。验证两页切换、复看标记、搜索及武器详情。单文件离线对照另验按钮及 V 键，固定同件武器两版的格宽和底端。
- 测试工具曾因临时战力对照输入路径参数转义不正确中断，修复脚本并重新运行通过。未运行全项目所有测试、所有历史存档迁移或战斗平衡模拟。测试不代表实战收益已经平衡。
- 本地证据保存在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/pass2/`。主要文件为 `armory.html`、`armory-138.png`、`rarity-138.png`、`size-138.png`、`all-bags.png`、`play/`、`gamerecheck.log`、`art.log`、`power.log` 和 `balance-final.log`。对照单文件、截图和日志留在本地，仓库图鉴直接使用生产贴图。
