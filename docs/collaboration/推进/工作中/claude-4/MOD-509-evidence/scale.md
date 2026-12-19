# MOD-509 环图规模切换与出发点、高危区约束（工具 tools/mod_509_ring_scale.gd 生成）

底子：free_mode 章节环图配置的深拷贝（6 环，规模表 小型 4~5 / 中型 6~8 / 大型 9~12），按情形改初值与规模表；每一步在上一步结果的深拷贝上 apply_scale，原配置逐项核不变。「写回」= apply_scale 之后配置里的字段；「读数」= effective_* / zone_count_range 按 scale()（当前环数第一个覆盖的规模）再夹的值；「生成器读到」= 隔离记录配置交原 RingMapGenerator.build（种子 5091）时第一次读到的值。各环节点数不重算（MOD-499）。

字段状态：保留 = 等于初值；本轮夹取 = 初值在这一步规模范围外、被夹到边上；历史截断 = 初值在这一步范围内、但已被前面某一步夹走；自动 = -1 不写回。读时夹取 = 读数与写回值不同。

| 情形 | 步 | 换到 (编号, 环数) | 写回 | 改了的字段 | 字段状态 | 读数（规模按环数） | 读时夹取 | 生成器读到 | 对照 |
|---|---|---|---|---|---|---|---|---|---|
| 小型下界 | 1 | small, 4 | 环 4 · 出发 3 · 片数 -1 · 软上限 -1 · 撤离间距 -1 | rings | entry 保留 · zone 自动 · soft 自动 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 | 一致 |
| 小型环数超上界 | 1 | small, 9 | 环 5 · 出发 3 · 片数 -1 · 软上限 -1 · 撤离间距 -1 | rings | entry 保留 · zone 自动 · soft 自动 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 | 一致 |
| 中型环数低于下界 | 1 | medium, 2 | 环 6 · 出发 3 · 片数 -1 · 软上限 -1 · 撤离间距 -1 | — | entry 保留 · zone 自动 · soft 自动 | medium · 出发 3 · 片数 1~3 · 软上限 6 · 间距 4 | — | entries 3 · zone_range [1, 3] · soft_cap 6 · gap 4<br>出图：出发 3、高危区 1 | 一致 |
| 大型环数超上界 | 1 | large, 20 | 环 12 · 出发 3 · 片数 -1 · 软上限 -1 · 撤离间距 -1 | rings | entry 保留 · zone 自动 · soft 自动 | large · 出发 3 · 片数 1~4 · 软上限 9 · 间距 5 | — | entries 3 · zone_range [1, 4] · soft_cap 9 · gap 5<br>出图：出发 3、高危区 2 | 一致 |
| 缺编号 | 1 | huge, 7（编号找不到，不动） | 环 6 · 出发 4 · 片数 2 · 软上限 -1 · 撤离间距 -1 | — | entry 保留 · zone 保留 · soft 自动 | medium · 出发 4 · 片数 1~2 · 软上限 6 · 间距 4 | — | entries 4 · zone_range [1, 2] · soft_cap 6 · gap 4<br>出图：出发 4、高危区 1 | 一致 |
| 无匹配规模 | 1 | 不换 | 环 6 · 出发 7 · 片数 5 · 软上限 9 · 撤离间距 -1 | — | entry 保留 · zone 保留 · soft 保留 | 无规模 · 出发 7 · 片数 0~0 · 软上限 0 · 间距 0 | soft zone | entries 7 · zone_range [0, 0] · soft_cap 未读 · gap 未读<br>未出图（路线走到第 4 环挤不开：合流之前的几环里落点全被别的路线占了） | 一致 |
| 无匹配后换进小型 | 1 | small, 4 | 环 4 · 出发 3 · 片数 1 · 软上限 4 · 撤离间距 -1 | rings entry zone soft | entry 本轮夹取 · zone 本轮夹取 · soft 本轮夹取 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 | 一致 |
| 覆盖重叠 | 1 | wide, 5 | 环 5 · 出发 5 · 片数 3 · 软上限 7 · 撤离间距 -1 | rings | entry 保留 · zone 保留 · soft 保留 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | entry soft zone | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 | 一致 |
| 覆盖重叠换到不重叠处 | 1 | wide, 7 | 环 7 · 出发 5 · 片数 3 · 软上限 7 · 撤离间距 -1 | rings | entry 保留 · zone 保留 · soft 保留 | wide · 出发 5 · 片数 2~3 · 软上限 7 · 间距 6 | — | entries 5 · zone_range [2, 3] · soft_cap 未读 · gap 未读<br>未出图（路线走到第 5 环挤不开：合流之前的几环里落点全被别的路线占了） | 一致 |
| 缺 zone_spec | 1 | medium, 7 | 环 7 · 出发 3 · 片数 2 · 软上限 5 · 撤离间距 -1 · 无 zone_spec | rings | entry 保留 · zone 保留 · soft 保留 | medium · 出发 3 · 片数 0~0 · 软上限 5 · 间距 4 | — | entries 3 · zone_range [0, 0] · soft_cap 未读 · gap 4<br>出图：出发 3、高危区 0 | 一致 |
| 自动值 | 1 | medium, 7 | 环 7 · 出发 3 · 片数 -1 · 软上限 -1 · 撤离间距 -1 | rings | entry 保留 · zone 自动 · soft 自动 | medium · 出发 3 · 片数 1~3 · 软上限 6 · 间距 4 | — | entries 3 · zone_range [1, 3] · soft_cap 6 · gap 4<br>出图：出发 3、高危区 2 | 一致 |
| 显式覆盖越界 | 1 | medium, 7 | 环 7 · 出发 4 · 片数 3 · 软上限 3 · 撤离间距 10 | rings entry zone soft | entry 本轮夹取 · zone 本轮夹取 · soft 本轮夹取 | medium · 出发 4 · 片数 1~3 · 软上限 3 · 间距 10 | — | entries 4 · zone_range [1, 3] · soft_cap 3 · gap 10<br>出图：出发 4、高危区 1 | 一致 |
| 显式片数在范围内 | 1 | medium, 6 | 环 6 · 出发 3 · 片数 2 · 软上限 5 · 撤离间距 2 | — | entry 保留 · zone 保留 · soft 保留 | medium · 出发 3 · 片数 1~2 · 软上限 5 · 间距 2 | — | entries 3 · zone_range [1, 2] · soft_cap 5 · gap 2<br>出图：出发 3、高危区 2 | 一致 |
| 中小来回 | 1 | medium, 6 | 环 6 · 出发 4 · 片数 3 · 软上限 6 · 撤离间距 -1 | — | entry 保留 · zone 保留 · soft 保留 | medium · 出发 4 · 片数 1~3 · 软上限 6 · 间距 4 | — | entries 4 · zone_range [1, 3] · soft_cap 6 · gap 4<br>出图：出发 4、高危区 2 | 一致 |
|  | 2 | small, 4 | 环 4 · 出发 3 · 片数 1 · 软上限 4 · 撤离间距 -1 | rings entry zone soft | entry 本轮夹取 · zone 本轮夹取 · soft 本轮夹取 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 |  |
|  | 3 | medium, 6 | 环 6 · 出发 3 · 片数 1 · 软上限 4 · 撤离间距 -1 | rings | entry 历史截断 · zone 历史截断 · soft 历史截断 | medium · 出发 3 · 片数 1~1 · 软上限 4 · 间距 4 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 4<br>出图：出发 3、高危区 1 |  |
| 小大来回 | 1 | small, 5 | 环 5 · 出发 2 · 片数 1 · 软上限 3 · 撤离间距 -1 | rings | entry 保留 · zone 保留 · soft 保留 | small · 出发 2 · 片数 1~1 · 软上限 3 · 间距 3 | — | entries 2 · zone_range [1, 1] · soft_cap 3 · gap 3<br>出图：出发 2、高危区 1 | 一致 |
|  | 2 | large, 9 | 环 9 · 出发 3 · 片数 1 · 软上限 3 · 撤离间距 -1 | rings entry | entry 本轮夹取 · zone 保留 · soft 保留 | large · 出发 3 · 片数 1~1 · 软上限 3 · 间距 5 | — | entries 3 · zone_range [1, 1] · soft_cap 3 · gap 5<br>出图：出发 3、高危区 1 |  |
|  | 3 | small, 5 | 环 5 · 出发 3 · 片数 1 · 软上限 3 · 撤离间距 -1 | rings | entry 历史截断 · zone 保留 · soft 保留 | small · 出发 3 · 片数 1~1 · 软上限 3 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 3 · gap 3<br>出图：出发 3、高危区 1 |  |
| 大中小大 | 1 | large, 10 | 环 10 · 出发 3 · 片数 4 · 软上限 9 · 撤离间距 -1 | rings | entry 保留 · zone 保留 · soft 保留 | large · 出发 3 · 片数 1~4 · 软上限 9 · 间距 5 | — | entries 3 · zone_range [1, 4] · soft_cap 9 · gap 5<br>出图：出发 3、高危区 2 | 一致 |
|  | 2 | medium, 8 | 环 8 · 出发 3 · 片数 3 · 软上限 6 · 撤离间距 -1 | rings zone soft | entry 保留 · zone 本轮夹取 · soft 本轮夹取 | medium · 出发 3 · 片数 1~3 · 软上限 6 · 间距 4 | — | entries 3 · zone_range [1, 3] · soft_cap 6 · gap 4<br>出图：出发 3、高危区 2 |  |
|  | 3 | small, 4 | 环 4 · 出发 3 · 片数 1 · 软上限 4 · 撤离间距 -1 | rings zone soft | entry 保留 · zone 本轮夹取 · soft 本轮夹取 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 3<br>出图：出发 3、高危区 1 |  |
|  | 4 | large, 10 | 环 10 · 出发 3 · 片数 1 · 软上限 4 · 撤离间距 -1 | rings | entry 保留 · zone 历史截断 · soft 历史截断 | large · 出发 3 · 片数 1~1 · 软上限 4 · 间距 5 | — | entries 3 · zone_range [1, 1] · soft_cap 4 · gap 5<br>出图：出发 3、高危区 1 |  |

## 正式开局路径（MapSource.resolve(种子, 规模)：深拷章节配置，apply_scale(编号, 规模最小环数)）

| 规模 | 种子 | 独立推算 | 图：环数 / 出发点 / 高危区（跳过） | 章节资产 | 对照 |
|---|---|---|---|---|---|
| small | 5092 | small · 出发 3 · 片数 1~1 · 软上限 4 · 间距 3 | 4 / 3 / 1（0） | 不变 | 一致 |
| medium | 5093 | medium · 出发 3 · 片数 1~3 · 软上限 6 · 间距 4 | 6 / 3 / 1（1） | 不变 | 一致 |
| large | 5094 | large · 出发 3 · 片数 1~4 · 软上限 9 · 间距 5 | 9 / 3 / 2（0） | 不变 | 一致 |

两轮逐字一致：是。

观察（不改宿主，交主 Codex）：
- 换规模按编号，读数按环数取第一个覆盖的规模：规模环数重叠时（小型 4~5 与 宽 5~8 都含 5 环），换到「宽」5 环后写回的出发点 5、片数 3、软上限 7 读出来变成小型的 3、1~1、4，撤离间距也取小型的 3，生成器实际按小型出图。
- 编号找不到时 apply_scale 静默不动，不报。
- 出发点数总会被写回夹取，片数和软上限只在显式（≥0）时写回夹取；来回切换后被夹走的显式值回不来（中小来回、小大来回、大中小大的「历史截断」），自动值（-1）不受影响。
- 显式撤离间距 extract_min_distance 换规模不夹、读数也不夹（显式覆盖越界例 10 照用）。
- 没有 zone_spec 时片数范围是 0~0，但软上限读数照给规模值（缺 zone_spec 例 5），只是生成器不读。
- 没有匹配规模时出发点读原值、片数 0、软上限 0、撤离间距 0；显式片数与软上限保留在配置里但读不出来。
- 开局路径只用规模最小环数（中型永远 6 环、大型 9 环）；章节资产因深拷贝不变。

不一致 0 组。
