# 科技树配置表（镜像）

> **源是 `docs/techs.xlsx`**，这份由 `tools/techs_xlsx_to_json.gd` 生成，别手改：改表、跑工具，再跑 `tools/import_content.gd`。
> 是否点亮不在这里，看存档的 `tech_levels`（119）。列的含义见表里的「说明」页。

## 节点

| id | 名称 | 英文名 | 树 | 列 | 排序 | 上移 | 前置 | 条件 | 说明 | 英文说明 | 效果构件 | 构件参数 | 每级说明模板 | 另一种选法 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| pack | 行囊 | Travel Pack | 机制 | 0 | 0 | 2 |  |  | 战败时保留一部分剩余金币。等级越高，保留的比例越大。 | Keep a share of your remaining coins on defeat. Each level saves a larger share. | tech_run_buff | {"effect": "keep_on_death"} | 战败时保住身上一部分钱 | {"small": {"effect":"tech_run_buff","en":"Small Change","from":2.0,"levels":{"2":{"head":100.0,"percent":10.0},"3":{"head":200.0,"percent":20.0}},"name":"保小钱","params":{"effect":"keep_small"},"template":"战败时身上前 {keep_small_head} 金保住 {keep_small_keep}%，超出的保住 {keep_small_percent}%"}} |
| safe_box | 接应队的背囊 | Rescue Team's Pack | 数值 | 0 | 0 | 0 | warehouse |  | 接应队能多带些东西了。每级为托付区增加一行和一列。 | The rescue team can carry more. Each level adds one row and one column to the Entrust grid. | tech_safe_size | {"rows": 1} |  | {"wide": {"effect":"tech_safe_size","en":"Long, wide","from":2.0,"name":"长件·横","params":{"cols":3.0,"flat":true,"rows":1.0}}, "tall": {"effect":"tech_safe_size","en":"Long, tall","from":2.0,"name":"长件·竖","params":{"cols":1.0,"flat":true,"rows":3.0}}} |
| warehouse | 仓库扩建 | Warehouse Expansion | 数值 | 0 | 0 | 0 |  |  | 增加仓库页数。用左侧的页签切换，每页独立存放道具。 | Add storage pages to your Warehouse. Switch between them using the tabs on the left. | warehouse_pages |  |  |  |
| endurance | 耐久 | Endurance | 数值 | 1 | 0 | 0 |  |  | 提高体力上限，让你在废墟里多撑一阵。 | Raise your maximum Vitality to last longer in the ruins. | tech_run_buff | {"effect": "vitality_max_bonus"} | 体力上限 {vitality_max_bonus_amount\|signed} | {"ration": {"effect":"tech_run_mode","en":"Rations","from":2.0,"name":"余粮","params":{"amounts":[1.0],"buffs":["tech_endurance_1"],"mode":"ration"}}} |
| undaunted | 不屈 | Undaunted | 数值 | 1 | 0 | 0 | sinew |  | 减少战斗失利时损失的体力，最低仍扣一点。 | Reduce Vitality lost in defeat, down to a minimum of one. | tech_run_buff | {"effect": "loss_discount"} | 打输了少失去 {loss_discount_amount} 点体力（最少失去一点） | {"stop": {"effect":"tech_run_buff","en":"Cut Losses","from":1.0,"levels":{"1":{"amount":1.0}},"name":"止损","params":{"effect":"free_losses"},"template":"前 {free_losses_amount} 次输给节点敌人不失去体力"}} |
| sinew | 筋骨 | Sinew | 数值 | 1 | 1 | 0 | endurance |  | 按角色的基础生命上限，额外增加一定比例的生命上限。 | Gain bonus maximum Health based on a percentage of your character's base Health. | tech_run_buff | {"effect": "stat_bonus"} | 开局生命 {stat_bonus_amount\|signed}% |  |
| hauling | 扛重 | Hauling | 数值 | 1 | 2 | 0 | endurance |  | 按比例提高角色的负重上限，能多背些东西才会吃力。 | Increase your character's Load limit by a percentage so you can carry more before slowing down. | tech_run_buff | {"effect": "carry_capacity_bonus"} | 负重上限 {carry_capacity_bonus_percent\|signed}%；背得轻时耐力回复 {carry_capacity_bonus_light\|signed}% | {"frame": {"effect":"tech_run_buff","en":"Pack Rig","from":2.0,"levels":{"2":{"cap":20.0,"light":3.0,"percent":15.0},"3":{"cap":25.0,"light":3.0,"percent":30.0}},"name":"驮架","params":{"effect":"haul_frame"},"template":"负重上限 +{haul_frame_percent}%，一只包里的普通材料减重一半，最多减基础负重的 {haul_frame_cap}%；背得轻时耐力回复 +{haul_frame_light}%"}} |
| board_rows | 加高背架 | Taller Pack Frame | 数值 | 0 | 0 | 0 | safe_box |  | 每级在棋盘底部增加一行。棋盘越宽，新增的格子越多。 | Each level adds a row to the bottom of your Board. Wider boards gain more cells. | tech_board_size | {"rows": 1} |  |  |
| board_cols | 加宽背架 | Wider Pack Frame | 数值 | 1 | 1 | 0 | hauling |  | 每级在棋盘右侧增加一列。棋盘越高，新增的格子越多。 | Each level adds a column to the right of your Board. Taller boards gain more cells. | tech_board_size | {"cols": 1} |  |  |
| scouting | 侦察 | Scouting | 机制 | 0 | 0 | 0 | thorough_search |  | 隐形的猎手进入侦察范围时，你就能看见他们。 | Spot hidden Hunters when they enter scouting range. | tech_run_buff | {"effect": "scout_range"} | 侦察距离 {scout_range_range} | {"listen": {"effect":"tech_run_mode","en":"Listen","from":1.0,"name":"听风","params":{"amounts":[5.0],"mode":"listen"}}} |
| thorough_search | 细搜 | Thorough Search | 机制 | 0 | 0 | 0 |  |  | 增加每个搜索点的可搜索次数。 | Search more times at each search spot. | tech_run_buff | {"effect": "extra_searches"} | 每个搜索点多搜 {extra_searches_amount} 次 | {"look": {"effect":"tech_run_mode","en":"Pick","from":1.0,"name":"定搜","params":{"amounts":[2.0,4.0],"mode":"look"}}} |
| bargain | 讨价 | Haggling | 机制 | 1 | 0 | 0 |  |  | 在商店购物时享受折扣，出售价格不变。 | Pay less at shops. Your selling prices stay the same. | tech_run_buff | {"effect": "shop_price_mult"} | 商店买价 ×{shop_price_mult_factor} | {"bulk": {"effect":"tech_run_buff","en":"Big Order","from":1.0,"levels":{"1":{"factor":0.8}},"name":"大单","params":{"effect":"shop_first_discount"},"template":"每家商店头一件货 ×{shop_first_discount_factor}，之后原价"}} |
| market | 高级货物 | Finer Goods | 机制 | 1 | 0 | 0 | bargain |  | 让固定摊位进绿、蓝品质的货，并增加散货摊的货位。 | Unlock green and blue goods at regular stalls and more slots at the Bazaar. | tech_facility | {"facility": "market"} |  | {"order": {"description":"散货摊少摆两件，空出来的地方摆一件你先选好大类的货","description_en":"The Bazaar shows two fewer goods and makes room for one of a kind you choose","en":"Order Slot","from":2.0,"name":"订货格"}} |
| smithy | 高级配方 | Advanced Recipes | 机制 | 2 | 0 | 0 |  |  | 提升铁匠铺等级，解锁更高阶的打造配方。 | Upgrade the Smithy to unlock higher-tier recipes. | tech_facility | {"facility": "smithy"} |  |  |
| mithril_smelting | 秘银冶炼 | Mithril Smelting | 机制 | 2 | 0 | 0 | smithy |  | 花费金币把银锭炼成秘银锭，用来打造更好的刀剑。 | Spend coins to refine silver ingots into mithril ingots for better blades. | tech_recipes | {"tech": "mithril_smelting"} |  |  |
| staffcraft | 法杖工艺 | Staffcraft | 机制 | 2 | 0 | 1 | smithy |  | 学会打造法杖。等级越高，能打造的法杖越好。 | Learn to craft staves. Higher levels unlock better staves. | tech_recipes | {"tech": "staffcraft"} |  |  |
| shop_refresh | 换货 | Restock | 机制 | 1 | 0 | 1 | bargain |  | 每家商店都可以付费换一次货。 | Pay to restock each shop once per run. | tech_run_buff | {"effect": "shop_refresh"} | 每家商店可付钱换货 {shop_refresh_times} 次 |  |
| level_remove | 禁用 | Ban | 机制 | 3 | 0 | 0 |  |  | 升级选牌时可禁用一张牌，本局不再出现。有其他牌可选时会立即补位。禁用后仍可照常选牌。 | Ban a card for the rest of the run when you level up. Another takes its place if available. You still get to pick a card. | tech_run_buff | {"effect": "level_removals"} | 升级选牌可禁用 {level_removals_times} 次 | {"hold": {"effect":"tech_run_buff","en":"Hold","from":2.0,"levels":{"2":{"times":3.0}},"name":"暂缓","params":{"effect":"level_defers"},"template":"升级选牌可暂缓 {level_defers_times} 次"}} |
| bag_fold | 折角背架 | Folding Pack Frame | 机制 | 3 | 0 | 2 |  | hauling: 2；turn_bag | 整理背包时，能把普通矩形包的角格挪到外边，给奇形的东西让位。格数不变，随时能折回来。 | While arranging your pack, move corner cells of a plain rectangular bag to its outside to fit odd shapes. The bag keeps its size, and you can unfold it any time. | tech_bag_fold |  |  |  |
| bag_ballast | 配重扣 | Counterweight Buckles | 机制 | 3 | 0 | 3 |  | hauling: 2 | 普通矩形包里两件普通材料贴着相对的两边时，合起来减重。 | Two ordinary materials against opposite edges of a plain rectangular bag weigh less together. | tech_bag_tune | {"kind": "ballast"} |  |  |
| bag_lining | 转向衬板 | Turning Liner | 机制 | 2 | 0 | 2 | smithy |  | 给包里一件带方向的东西垫上衬板，只转它的箭头，东西本身不转。 | Fit a liner under one item in a bag to turn its arrows without turning the item. | tech_bag_tune | {"kind": "lining"} |  |  |
| pattern_lab | 拆样制模 | Pattern Workshop | 机制 | 2 | 0 | 3 | smithy | smithy: 2 | 给一张配方把料先留出来；缺一份普通辅料时，还能拿两份差不多的抵上。 | Set aside materials for a recipe, and stand in for a missing common material with two similar ones. | tech_rule | {"rule": "pattern_lab"} |  |  |
| waymark | 路标拓印 | Waymark Rubbings | 机制 | 0 | 0 | 1 | scouting |  | 在岔路上留个标记，回来时就知道离开以后哪里变了。 | Leave a mark at a fork and learn what changed when you return. | tech_rule | {"rule": "waymark"} |  |  |
| bag_strap | 穿带工艺 | Strapwork | 机制 | 3 | 0 | 4 |  | warehouse: 2 | 一件东西跨在两只包上时，能指定算进其中一只，吃它的加成。 | An item lying across two bags can count as inside one of them and gain its bonuses. | tech_bag_tune | {"kind": "strap"} |  |  |
| stagger | 错峰装填 | Staggered Start | 机制 | 1 | 0 | 1 | shop_refresh |  | 让几件兵器的第一下错开，免得挤在同一刻抢耐力。 | Space out opening strikes so your weapons don't drain stamina all at once. | tech_rule | {"rule": "stagger"} |  |  |
| board_stack | 叠放工艺 | Overlap Packing | 机制 | 3 | 0 | 5 |  | board_cols\|board_rows: 1 | 同一只普通包里的两件东西能共用格子。压在上面的照常，垫在下面的按露出来的格数打折。 | Two items in one plain bag can share cells. The one on top works in full; the one below works by the share of its cells left showing. | tech_board_stack |  |  |  |
| false_bottom | 夹层 | False Bottom | 机制 | 0 | 0 | 5 |  | warehouse: 2 | 给一只包藏一行夹层，撤离失败时里面的东西也带得回来，这一趟那只包的加成全都不生效。 | Hide a false bottom in one bag. What's inside comes home even if you don't, but the bag loses its bonuses for the run. | tech_rule | {"rule": "false_bottom"} |  |  |
| rehearsal | 预演 | Rehearsal | 机制 | 0 | 0 | 2 | scouting |  | 遇到看得见敌情的对手，能用现在的摆法先算一遍。 | When you have intel on a foe, work out how a fight with your current layout would go. | tech_rule | {"rule": "rehearsal"} |  |  |
| quick_release | 活结 | Slipknot | 机制 | 3 | 0 | 0 | level_remove |  | 战斗开始前能把一件东西放在地上，打完原样回到原来的格子。 | Set an item on the ground before a fight. It goes back to its exact spot afterward. | tech_rule | {"rule": "quick_release"} |  |  |
| spare_handles | 换柄 | Spare Handles | 机制 | 2 | 0 | 4 | smithy | smithy: 2 | 局内休息点能把一件长条形的武器折短一格，下次休息能装回去。 | Shorten a long weapon by one cell at a rest stop, and refit it at the next. | tech_rule | {"rule": "spare_handles"} |  |  |

## 等级

| 科技 id | 级 | 钱 | 见识 | 材料 | 效果参数 |
|---|---|---|---|---|---|
| pack | 1 | 0 | 1 |  | {"percent": 20} |
| pack | 2 | 0 | 2 |  | {"percent": 30} |
| pack | 3 | 0 | 3 |  | {"percent": 50} |
| safe_box | 1 | 300 |  |  |  |
| safe_box | 2 | 600 |  | nail_keg: 1；steel_ingot: 1；tanned_leather: 2 |  |
| warehouse | 1 | 100 |  |  |  |
| warehouse | 2 | 200 |  |  |  |
| warehouse | 3 | 400 |  |  |  |
| warehouse | 4 | 600 |  | steel_ingot: 1 |  |
| warehouse | 5 | 900 |  | hardwood_plank: 2；steel_ingot: 3；nail_keg: 1 |  |
| warehouse | 6 | 1300 |  | hardwood_plank: 3；rivet_box: 2；steel_ingot: 4；mithril_ingot: 2 |  |
| endurance | 1 | 200 |  |  | {"percent": 0, "amount": 1} |
| endurance | 2 | 500 |  |  | {"percent": 0, "amount": 2} |
| undaunted | 1 | 800 |  | hardwood_plank: 2；steel_ingot: 2；bone_dice: 1 |  |
| sinew | 1 | 300 |  |  | {"mode": "MULT", "amount": 10} |
| sinew | 2 | 700 |  |  | {"mode": "MULT", "amount": 20} |
| sinew | 3 | 1200 |  | copper_ingot: 2；bonesplit_claw: 1 | {"mode": "MULT", "amount": 30} |
| hauling | 1 | 300 |  |  | {"percent": 15, "amount": 0, "light": 3} |
| hauling | 2 | 700 |  | beast_hide: 1；rope_coil: 2 | {"percent": 30, "amount": 0, "light": 4} |
| hauling | 3 | 1200 |  | tanned_leather: 2；hardwood_plank: 1；thunder_plume: 2 | {"percent": 50, "amount": 0, "light": 5} |
| board_rows | 1 | 1500 |  | tanned_leather: 2；rope_coil: 2；molten_scale: 1 |  |
| board_rows | 2 | 3000 |  | tanned_leather: 3；hardwood_plank: 2；rivet_box: 2；tapestry: 1；unclotting_blood: 1 |  |
| board_cols | 1 | 1500 |  | tanned_leather: 2；rope_coil: 2；permafrost_marrow: 1 |  |
| board_cols | 2 | 3000 |  | tanned_leather: 3；hardwood_plank: 2；rivet_box: 2；tapestry: 1；miasma_source: 1 |  |
| scouting | 1 | 0 | 2 |  | {"range": 3} |
| thorough_search | 1 | 0 | 1 |  |  |
| thorough_search | 2 | 0 | 2 |  | {"amount": 2} |
| bargain | 1 | 0 | 1 |  | {"factor": 0.9} |
| market | 1 | 0 | 2 |  |  |
| market | 2 | 0 | 3 |  |  |
| smithy | 1 | 0 | 1 |  |  |
| smithy | 2 | 0 | 3 |  |  |
| mithril_smelting | 1 | 0 | 2 |  |  |
| staffcraft | 1 | 0 | 1 |  |  |
| staffcraft | 2 | 0 | 2 |  |  |
| staffcraft | 3 | 0 | 3 |  |  |
| shop_refresh | 1 | 0 | 2 |  | {"times": 1} |
| level_remove | 1 | 0 | 2 |  | {"times": 1} |
| level_remove | 2 | 0 | 3 |  | {"times": 2} |
| bag_fold | 1 | 0 | 1 |  |  |
| bag_fold | 2 | 0 | 1 |  |  |
| bag_fold | 3 | 0 | 2 |  |  |
| bag_ballast | 1 | 0 | 1 |  |  |
| bag_ballast | 2 | 0 | 2 |  |  |
| bag_ballast | 3 | 0 | 2 |  |  |
| bag_lining | 1 | 0 | 1 |  |  |
| bag_lining | 2 | 0 | 2 |  |  |
| bag_lining | 3 | 0 | 3 |  |  |
| pattern_lab | 1 | 0 | 1 |  |  |
| pattern_lab | 2 | 0 | 2 |  |  |
| pattern_lab | 3 | 0 | 3 |  |  |
| waymark | 1 | 0 | 1 |  |  |
| waymark | 2 | 0 | 2 |  |  |
| waymark | 3 | 0 | 2 |  |  |
| bag_strap | 1 | 0 | 1 |  |  |
| bag_strap | 2 | 0 | 2 |  |  |
| bag_strap | 3 | 0 | 3 |  |  |
| stagger | 1 | 0 | 1 |  |  |
| stagger | 2 | 0 | 2 |  |  |
| stagger | 3 | 0 | 3 |  |  |
| board_stack | 1 | 0 | 1 |  |  |
| board_stack | 2 | 0 | 2 |  |  |
| board_stack | 3 | 0 | 3 |  |  |
| board_stack | 4 | 0 | 3 |  |  |
| false_bottom | 1 | 0 | 1 |  |  |
| false_bottom | 2 | 0 | 2 |  |  |
| rehearsal | 1 | 0 | 1 |  |  |
| rehearsal | 2 | 0 | 2 |  |  |
| quick_release | 1 | 0 | 1 |  |  |
| quick_release | 2 | 0 | 2 |  |  |
| spare_handles | 1 | 0 | 1 |  |  |
| spare_handles | 2 | 0 | 2 |  |  |
