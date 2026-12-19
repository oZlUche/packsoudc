
# MOD-391 难度快照往返明细

| 定义 | 相同 | 表示变化 | 丢失 | 多出 | 两轮文本一致 | 三轮稳定 | 报错字段 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| ascension_1.tres | 48 | 5 | 0 | 0 | 否 | 是 |  |
| ascension_10.tres | 122 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_11.tres | 122 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_12.tres | 146 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_2.tres | 70 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_3.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_4.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_5.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_6.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_7.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_8.tres | 95 | 6 | 0 | 0 | 否 | 是 |  |
| ascension_9.tres | 102 | 6 | 0 | 0 | 否 | 是 |  |
| normal.tres | 42 | 0 | 0 | 0 | 是 | 是 |  |

## 非「相同」行（search_floors 只列前 12 行，其余全列）

| 定义 | 路径 | 判定 | 声明 | 原件 | 读回 |
| --- | --- | --- | --- | --- | --- |
| ascension_1.tres | search_floors{advanced}[0] | repr |  | int 1 | float 1.0 |
| ascension_1.tres | search_floors{advanced}[1] | repr |  | int 1 | float 1.0 |
| ascension_1.tres | search_floors{advanced}[2] | repr |  | int 0 | float 0.0 |
| ascension_1.tres | search_floors{normal}[0] | repr |  | int 1 | float 1.0 |
| ascension_1.tres | search_floors{normal}[1] | repr |  | int 0 | float 0.0 |
| ascension_10.tres | search_floors{advanced}[0] | repr |  | int 3 | float 3.0 |
| ascension_10.tres | search_floors{advanced}[1] | repr |  | int 3 | float 3.0 |
| ascension_10.tres | search_floors{advanced}[2] | repr |  | int 2 | float 2.0 |
| ascension_10.tres | search_floors{normal}[0] | repr |  | int 3 | float 3.0 |
| ascension_10.tres | search_floors{normal}[1] | repr |  | int 3 | float 3.0 |
| ascension_10.tres | search_floors{normal}[2] | repr |  | int 1 | float 1.0 |
| ascension_11.tres | search_floors{advanced}[0] | repr |  | int 4 | float 4.0 |

## 共享子项（ascension_12 机制[0] 再放一份到末尾）

原件 [0] 与 [2] 同一对象：true；读回同一对象：false；读回与原件共用对象：false

## 整数键字典（normal.search_floors = {3: [1, 2], "normal": [3, 3, 3]}，实调原拍照）

报错字段：["search_floors"]
拍照里该字段：<null>
读回该字段：{  }
