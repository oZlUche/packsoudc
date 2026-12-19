## MOD-386 按键配置：逐项去向 + 临时文件两轮读回

「去向」照 read_bindings：kept 留下 / dup 同动作重复（括号里是首项下标）/ zero / nonpositive / unknown_name / bad_type。「引擎」：ok / modifier（带修饰位）/ out_of_range / nameless。

共 7 组，两轮不稳 / 和重建不一致 0 组。

### 同键混写

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|
| `confirm` | kept | `"Enter"` | String | 4194309 | kept |  | ok |
| `confirm` | kept | `4194309` | int | 4194309 | dup（0） |  | ok |
| `confirm` | kept | `"enter"` | String | 4194309 | dup（0） |  | ok |
| `confirm` | kept | `65.9` | float | 65 | kept | 是 | ok |
| `confirm` | kept | `"A"` | String | 65 | dup（1） |  | ok |
| `confirm` | kept | `0.5` | float | 0 | zero | 是 | — |
| `confirm` | kept | `0` | int | 0 | zero |  | — |
| `confirm` | kept | `-3` | int | -3 | nonpositive |  | — |
| `confirm` | kept | `"Nope"` | String | 0 | unknown_name |  | — |
| `confirm` | kept | `"65"` | String | 0 | unknown_name |  | — |
| `confirm` | kept | `true` | bool | 0 | bad_type |  | — |
| `confirm` | kept | `null` | Nil | 0 | bad_type |  | — |
| `confirm` | kept | `[1]` | Array | 0 | bad_type |  | — |
| `confirm` | kept | `32` | int | 32 | kept |  | ok |

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：无

### 动作层

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|
| `` | empty_name | — | Array | — | — | — | — |
| `left` | not_array | — | String | — | — | — | — |
| `up` | no_keys | — | Array | — | — | — | — |
| `down` | no_keys | `0` | int | 0 | zero |  | — |
| `down` | no_keys | `"Nope"` | String | 0 | unknown_name |  | — |
| `map_zoom` | kept | `"F"` | String | 70 | kept |  | ok |
| `map_zoom` | kept | `"Space"` | String | 32 | kept |  | ok |
| `skip` | kept | `"Space"` | String | 32 | kept |  | ok |
| `n` | not_array | — | Dictionary | — | — | — | — |

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：{"32":["map_zoom","skip"]}

### 引擎边界

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|
| `a` | kept | `"Shift+A"` | String | 33554497 | kept |  | modifier |
| `a` | kept | `"Ctrl+Enter"` | String | 272629765 | kept |  | modifier |
| `a` | kept | `999999999` | int | 999999999 | kept |  | out_of_range |
| `a` | kept | `"Kp 1"` | String | 4194439 | kept |  | ok |
| `a` | kept | `"F12"` | String | 4194343 | kept |  | ok |
| `a` | kept | `65` | int | 65 | kept |  | ok |

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：无

### 浮点

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|
| `skip` | kept | `"Space"` | String | 32 | kept |  | ok |
| `skip` | kept | `32.0` | float | 32 | dup（0） |  | ok |
| `skip` | kept | `32.5` | float | 32 | dup（0） | 是 | ok |
| `skip` | kept | `1000.0` | float | 1000 | kept |  | nameless |

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：无

### 超大整数

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|
| `big` | kept | `1152921504606846977` | int | 1152921504606846977 | kept |  | out_of_range |
| `big` | kept | `9007199254740993` | int | 9007199254740993 | kept |  | out_of_range |

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：否；跨动作同键：无

### 空表

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：无

### 不是字典

| 动作 | 动作去向 | 原值 | 类型 | 键码 | 去向 | 截断 | 引擎 |
|---|---|---|---|---|---|---|---|

两轮读回一样：是；文件逐字一样：是；第 0 轮 = 重建：是；直接读 = 过 JSON 读：是；跨动作同键：无

