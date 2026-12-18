| 局 | 配置 | 汇入 | 撤离数 | 到来 | 告示栏刷新 | 撤下 / 补位 | 撤离数值 | 首次补位 | 自动接单 | 首次贴几张 |
|---|---|---|---|---|---|---|---|---|---|---|
| 撤离 | 全开 | 跑 | 跑（required） | 跑（required） | 跑 | 0 / 2 | 1 | 跑 | 跑 | 4 |
| 撤离 | 只停汇入 | 停（off） ≠宿主 | 跑（required） | 跑（required） | 跑 | 0 / 2 | 1 | 跑 | 跑 | 4 |
| 撤离 | 只停告示栏 | 跑 | 跑（required） | 跑（required） | 停（off） ≠宿主 | — / — | 1 | 停（off） ≠宿主 | 跑 | 0 |
| 撤离 | 两子都停 | 停（off） ≠宿主 | 跑（required） | 跑（required） | 停（off） ≠宿主 | — / — | 1 | 停（off） ≠宿主 | 跑 | 0 |
| 撤离 | 总关子开 | 停（master_off） | 跑（required） | 跑（required） | 停（master_off） | — / — | 1 | 停（master_off） | 停（off） | 0 |
| 撤离 | 汇入非布尔 | 停（bad_value） ≠宿主 | 跑（required） | 跑（required） | 跑 | 0 / 2 | 1 | 跑 | 跑 | 4 |
| 战败 | 全开 | 跑 | 停（not_extracted） | 跑（required） | 跑 | 0 / 2 | 0 | 跑 | 跑 | 4 |
| 战败 | 只停汇入 | 停（off） ≠宿主 | 停（not_extracted） | 跑（required） | 跑 | 0 / 2 | 0 | 跑 | 跑 | 4 |
| 战败 | 只停告示栏 | 跑 | 停（not_extracted） | 跑（required） | 停（off） ≠宿主 | — / — | 0 | 停（off） ≠宿主 | 跑 | 0 |
| 战败 | 两子都停 | 停（off） ≠宿主 | 停（not_extracted） | 跑（required） | 停（off） ≠宿主 | — / — | 0 | 停（off） ≠宿主 | 跑 | 0 |
| 战败 | 总关子开 | 停（master_off） | 停（not_extracted） | 跑（required） | 停（master_off） | — / — | 0 | 停（master_off） | 停（off） | 0 |
| 战败 | 汇入非布尔 | 停（bad_value） ≠宿主 | 停（not_extracted） | 跑（required） | 跑 | 0 / 2 | 0 | 跑 | 跑 | 4 |
