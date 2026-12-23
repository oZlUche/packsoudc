# 两项商店修复复测与蓝档旧存档对照

2026-12-14 · [检验区](../../collaboration/qa/README.md) · [推进状态](../../collaboration/推进/acceptance.md)。复测针对各自分支，不代表修复已进入 main、#1316 或 #1337。未收到阶段候选，本次不重复阶段全量。

## 商店修复

| 事项 | 修复代码 → 被测头 | 独立结果 |
|---|---|---|
| [QA-Shop-Stack](../../collaboration/qa/已复测/QA-Shop-Stack.md) · [#1340](https://github.com/oZlUche/packsoudc/pull/1340) | 9cf7c2ef3 → 728b9dcfb | 原双向异常均消除，撤单对照正常 |
| [QA-Shop-Bag](../../collaboration/qa/已复测/QA-Shop-Bag.md) · [#1341](https://github.com/oZlUche/packsoudc/pull/1341) | d28401ca9 → 5afcb2fc9 | 原复制消除，跨包物与分别结算归属正确 |

两项修复代码至被测头的 core、ui、tests 和 data 无变化。用原始探针复跑旧输入，先核对拖放是否命中，再存盘退出、继续，实际走 17 → 6 → 17。自由模式种子 1，标准装备，出生点 6。以下余额依次为玩家、商人，均以首笔实际成交为准。

- [旧合堆证据](2026-12-14-qa-shop-stack.md)中双方合计 7 枚会变成 12 或 5。修复头从玩家两摞 5 + 2 开始，卖 5 后正拖、反拖、普通拿回不付款各一局。重访均为玩家 UID 20 两枚、商店 UID 19 五枚，地面无副本，余额 1001 / 132，待收付清单为空。
- [旧背包证据](2026-12-14-qa-bag-commission.md)中药草囊 13 在双方各一份。修复头装纱布 19 后直接存盘或先单撤，及空包撤单，均只有商人持包、玩家持纱布，余额 1000 / 133。单撤返回 true。正常成交后包和纱布各一件均在玩家侧，余额 952 / 181。
- 跨包补测用炖肉 19 放在 (5,0)，确认同时覆盖玩家包 2 和未付款药草囊 13。单撤和保存自动撤单两组重访均为玩家炖肉一件 (4,0)，商店包一件 (0,3)，余额 1000 / 133。
- 交换成交顺序。玩家买包并同时卖纱布，再把未付的纱布装回已购包，直接保存或尝试撤回已购包再离店，包归玩家、纱布归商人，余额 953 / 180。先退空包、只卖纱布，再取回两件均不付，装包后单撤再离店或直接保存，两件各一份均归商人，余额 1001 / 132。

## 蓝档旧权与清理日志

[父版](https://github.com/oZlUche/packsoudc/commit/59b526cad) 与 [#1337](https://github.com/oZlUche/packsoudc/pull/1337) 的 3eb9bd029。沿用[核心验收](2026-12-14-p05-blue-first.md)，新增跨版本磁盘对照。用父版真料打造长弓 5，另存一根铁木枝，MetaSave.write 写出独立旧档。两版分别读同一原档，受控恢复铁匠铺 2 级。图鉴计数 1，认识和首制均保留。父版名单关闭，蓝档提示尚未探索发现。标准尘制均拒绝，序列化前后完整状态相同。原 forge 以尘补一份毛皮、一份绳和一根枝条，均生成长弓 7。二次存读资金 9940 → 9880，尘 10000 → 9875，仓库两件，蓝档发现列表仍为空。未见误解锁或旧权回收。法师杖仍按 [QA-Blue-Gem](../../collaboration/qa/未解决区/QA-Blue-Gem.md) 等实现后复测。

[QA-Blue-Exit](../../collaboration/qa/未解决区/QA-Blue-Exit.md) 同套件对照。两版 test_p05_craft 原始日志均有 ObjectDB 14380、资源 3946、PagedAllocator BucketSmall、纹理 RID 71 和字体 RID 6。该类退出日志父版已有，不能把主会话额外运行蓝档套件后的计数差直接归因于新代码。未定位每个对象生命周期，未确认新增泄漏，未扩大过滤范围。

## 命令和证据

各 SHA 单独导出，隔离 HOME、TMPDIR，定向脚本指定 Godot 4.7.1.stable.official.a13da4feb。原商店探针沿用 4.6.3 以对照旧版，跨包、分别归属与跨版本探针用 4.7.1。临时探针在仓库外使用 `godot --headless -s /tmp/<探针>.gd -- <输入>`，原路线见旧报告，新增输入见上。探针进程均退出 0，判定依据为实际账目。启动时只导出代码和资源的首轮校验缺 docs/gods.xlsx、docs/techs.xlsx，补表后仍缺 docs/techs.md，两轮包装命令均退出 1。属隔离副本不完整，已恢复各自原版 docs 后重跑。

| 提交 | 定向命令 | 通过断言 |
|---|---|---:|
| 728b9dcfb | `bash tools/test.sh --focus test_qa_shop_stack` | 88 |
| 5afcb2fc9 | `bash tools/test.sh --focus test_qa_shop_bag` | 70 |
| 59b526cad | `bash tools/test.sh --focus test_p05_craft` | 352 |
| 3eb9bd029 | `bash tools/test.sh --focus test_p05_craft` | 353 |

补齐完整文档后四批命令退出码均为 0。四批跳过、未覆盖、脚本错误和工具判定的非预期 ERROR 均为 0。蓝档比父版多一项断言，已核对 run_rules 中蓝档名单检查拆分。两商店套件退出时也有 ObjectDB 和资源清理日志，分别 25262 / 4192 与 25276 / 4192。原始探针有相同类别清理日志。尝试撤回已结清包返回 false 和未发现标准制作被拒属于预期负例。未覆盖修复合流后状态、历史污染档恢复、真人与实机验证。

## 观测摘录

合堆数组顺序为背包、地面、货架。包用例的 item 首列 1 为玩家、0 为商店。make 为父版，read 为蓝档。

```text
rt-control-728b9dcf
QA loaded 20 2
QA revisit wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
rt-forward-728b9dcf
QA loaded 20 2
QA revisit wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
rt-reverse-728b9dcf
QA loaded 20 2
QA revisit wallet/purse 1001/132 board/ground/shop [[[20, 2]], [], [[19, 5]]] taken {  } given {  }
rt-control-5afcb2fc
QA loaded 1000 false true
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
rt-paid-5afcb2fc
QA loaded 952 true true
QA item 1 herb_pouch 13 (6, 0)
QA item 1 bandage 19 (6, 0)
QA revisit 952 181 {  }
rt-save-5afcb2fc
QA loaded 1000 false true
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
rt-withdraw-5afcb2fc
QA withdraw true
QA loaded 1000 false true
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
cross-save
QA cross 19 (5, 0) [2, 13] [19]
QA loaded 1000 false true
QA item 1 meat_stew 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
cross-withdraw
QA cross 19 (5, 0) [2, 13] [19]
QA withdraw true
QA loaded 1000 false true
QA item 1 meat_stew 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
mixed-save
QA second sale true true take true pending { 19: 1 }
QA loaded 953 true false
QA item 1 herb_pouch 13 (6, 0)
QA item 0 bandage 19 (0, 3)
QA revisit 953 180 {  }
mixed-withdraw
QA second sale true true take true pending { 19: 1 }
QA withdraw false
QA loaded 953 true false
QA item 1 herb_pouch 13 (6, 0)
QA item 0 bandage 19 (0, 3)
QA revisit 953 180 {  }
both-save
QA second sale true true take true pending { 19: 1 }
QA take bag true pending { 13: 48, 19: 1 }
QA loaded 1001 false false
QA item 0 herb_pouch 13 (0, 3)
QA item 0 bandage 19 (1, 5)
QA revisit 1001 132 {  }
both-withdraw
QA second sale true true take true pending { 19: 1 }
QA take bag true pending { 13: 48, 19: 1 }
QA withdraw true
QA loaded 1001 false false
QA item 0 herb_pouch 13 (0, 3)
QA item 0 bandage 19 (1, 5)
QA revisit 1001 132 {  }
legacy-make
QA first 5 save 0
QA loaded 9940 10000 2 true true 1
QA gate 这张配方不在标准制作清单里 rejected true unchanged true
QA made 7 save 0
QA back 9880 9875 2 [] 这张配方不在标准制作清单里
legacy-read
QA loaded 9940 10000 2 true true 1
QA gate 还没在探索中发现过它：在局里搜到或打下来一件就能做，没带出来也算 rejected true unchanged true
QA made 7 save 0
QA back 9880 9875 2 [] 还没在探索中发现过它：在局里搜到或打下来一件就能做，没带出来也算
```
