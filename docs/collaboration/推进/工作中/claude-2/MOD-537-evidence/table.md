
# MOD-537 环图配额调整与禁邻改型的相互影响

正式规模各跑种子 1~40（每种子至多 32 次尝试，同生成器）；构造变体只在本卡里改 5 环样例的配置，各跑种子 1~4、每种子至多 2 次尝试。每格「次数（第一个种子）」。每次走到填类型的尝试都拿同一张占位图、同一随机流位置重放一遍，另把边倒序再放一遍。

| 情形 | 小型样例 5 环 | 自由模式真实配置 6 环 | 大型样例 9 环 | 构造：两类抢余位 | 构造：固定端点 | 构造：无替换 | 构造：路线保底 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 成图 | 40（1） | 40（1） | 40（1） | 3（1） | 4（1） | 0 | 1（2） |
| 尝试（走到填类型） | 42（1） | 53（1） | 44（1） | 6（1） | 5（1） | 8（1） | 8（1） |
| 被拒的尝试 | 2（3） | 13（1） | 4（6） | 3（3） | 1（3） | 8（1） | 7（1） |
| 重放与成图逐点相同 | 40（1） | 40（1） | 40（1） | 3（1） | 4（1） | 0 | 1（2） |
| 重放与实际类型判定不一致 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 权重初抽后配额出界（次） | 4（3） | 2（9） | 11（5） | 6（1） | 1（3） | 1（3） | 1（3） |
| 配额步改型（个） | 4（3） | 2（9） | 16（5） | 37（1） | 1（3） | 0 | 1（3） |
| 配额步后仍出界（次） | 0 | 0 | 0 | 1（3） | 0 | 1（3） | 0 |
| 配额步后恰在上下限（次） | 42（1） | 53（1） | 44（1） | 6（1） | 5（1） | 8（1） | 8（1） |
| 覆盖补位改型（个） | 0 | 57（1） | 136（1） | 0 | 0 | 0 | 0 |
| 禁邻步前违规边 | 11（3） | 16（3） | 22（1） | 2（3） | 14（1） | 203（1） | 32（1） |
| 改了一端解掉 | 9（3） | 14（3） | 19（1） | 0 | 11（1） | 0 | 5（1） |
| 改了一端解掉（与前一条违规边共点） | 2（32） | 2（15） | 3（1） | 0 | 3（2） | 0 | 10（1） |
| 两端都固定（留下） | 0 | 0 | 0 | 0 | 0 | 5（1） | 5（1） |
| 找不到替换（留下） | 0 | 0 | 0 | 2（3） | 0 | 198（1） | 12（1） |
| 禁邻步后仍有违规（次） | 0 | 0 | 0 | 2（3） | 0 | 8（1） | 7（1） |
| 配额起改型造出新禁邻（个） | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 禁邻步之后改型造出新禁邻（个） | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 配额起改型顶出配额（个） | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 找替换落空（次） | 0 | 0 | 0 | 3（3） | 0 | 384（1） | 30（1） |
| 落空含路线保底 | 0 | 0 | 0 | 0 | 0 | 31（1） | 30（1） |
| 落空含配额 | 0 | 0 | 0 | 3（3） | 0 | 27（1） | 3（1） |
| 边倒序后结果不同（次） | 0 | 1（31） | 1（1） | 0 | 0 | 0 | 0 |
| 拒图：配额 | 0 | 0 | 0 | 1（3） | 0 | 1（3） | 0 |
| 拒图：禁邻 | 0 | 0 | 0 | 2（3） | 0 | 8（1） | 7（1） |
| 拒图：覆盖 | 0 | 6（8） | 1（25） | 0 | 0 | 0 | 0 |
| 拒图：其他 | 2（3） | 8（1） | 5（6） | 2（3） | 1（3） | 1（3） | 1（3） |

「拒图：其他」明细：小型样例 5 环 zone_missing ×1；小型样例 5 环 extract_band ×1；自由模式真实配置 6 环 extract_band ×8；大型样例 9 环 zone_missing ×3；大型样例 9 环 isolated ×1；大型样例 9 环 reachable ×1；构造：两类抢余位 zone_missing ×1；构造：两类抢余位 extract_band ×1；构造：固定端点 zone_missing ×1；构造：无替换 zone_missing ×1；构造：路线保底 zone_missing ×1（zone_missing 是生成器自己的计数，不在图上，重放看不到）。

## 下限凑不齐（子进程，各限时 15 秒）

每环 elite 配额 [3, 3]。配额那一步的补缺循环从「能改成 elite」的点里随机挑，而本来就是 elite 的点也算能改成；
环里能改的都改完、只剩本来就是 elite 的点时，每次都「改」成原样，个数不涨，循环不停。

| 种子 | 退出 | 卡在 | 第几环 | 个数 / 配额 | 环里点数 | 候选（点：类型） |
|---:|---|---|---:|---|---:|---|
| 1 | 限时收掉 | quota | 5 | 2 / 3～3 | 9 | 3：elite，6：elite |
| 2 | 限时收掉 | quota | 4 | 2 / 3～3 | 9 | 14：elite，15：elite |

## 复跑明细（最后一次尝试）

### 自由模式真实配置 6 环

```
种子 8（最后一次尝试，第 2 次）：校验 通过
  pre：改 0 个，配额出界 无，禁邻边 无，恰在上下限 6
  weights：改 14 个，配额出界 无，禁邻边 无，恰在上下限 7
  quota：改 0 个，配额出界 无，禁邻边 无，恰在上下限 7
  coverage：改 1 个，配额出界 无，禁邻边 无，恰在上下限 8
  adjacency：改 0 个，配额出界 无，禁邻边 无，恰在上下限 8
  extracts：改 1 个，配额出界 无，禁邻边 无，恰在上下限 8
  materials：改 2 个，配额出界 无，禁邻边 无，恰在上下限 8
  calibrate：改 0 个，配额出界 无，禁邻边 无，恰在上下限 8
```

### 大型样例 9 环

```
种子 1（最后一次尝试，第 1 次）：校验 通过
  pre：改 0 个，配额出界 无，禁邻边 [[65, 73, "elite", "elite"], [64, 65, "elite", "elite"]]，恰在上下限 4
  weights：改 32 个，配额出界 无，禁邻边 [[65, 73, "elite", "elite"], [64, 65, "elite", "elite"], [20, 34, "elite", "elite"]]，恰在上下限 4
  quota：改 0 个，配额出界 无，禁邻边 [[65, 73, "elite", "elite"], [64, 65, "elite", "elite"], [20, 34, "elite", "elite"]]，恰在上下限 4
  coverage：改 4 个，配额出界 无，禁邻边 [[65, 73, "elite", "elite"], [64, 65, "elite", "elite"], [20, 34, "elite", "elite"]]，恰在上下限 6
  adjacency：改 3 个，配额出界 无，禁邻边 无，恰在上下限 6
  extracts：改 0 个，配额出界 无，禁邻边 无，恰在上下限 6
  materials：改 0 个，配额出界 无，禁邻边 无，恰在上下限 6
  calibrate：改 3 个，配额出界 无，禁邻边 无，恰在上下限 6
  禁邻步 第 80 条边 65（elite）-73（elite）：changed 改了 [65, 73]
  禁邻步 第 98 条边 64（elite）-65（elite）：changed_shared 改了 [65]，与前一条违规边共点
  禁邻步 第 127 条边 20（elite）-34（elite）：changed 改了 [34]
  改型 adjacency 点 73（第 3 环）elite → battle
  改型 adjacency 点 65（第 4 环）elite → battle
  改型 adjacency 点 34（第 7 环）elite → battle
```

### 大型样例 9 环

```
种子 1（最后一次尝试，第 1 次，边倒序）：校验 通过
  pre：改 0 个，配额出界 无，禁邻边 [[64, 65, "elite", "elite"], [65, 73, "elite", "elite"]]，恰在上下限 4
  weights：改 32 个，配额出界 无，禁邻边 [[20, 34, "elite", "elite"], [64, 65, "elite", "elite"], [65, 73, "elite", "elite"]]，恰在上下限 4
  quota：改 0 个，配额出界 无，禁邻边 [[20, 34, "elite", "elite"], [64, 65, "elite", "elite"], [65, 73, "elite", "elite"]]，恰在上下限 4
  coverage：改 4 个，配额出界 无，禁邻边 [[20, 34, "elite", "elite"], [64, 65, "elite", "elite"], [65, 73, "elite", "elite"]]，恰在上下限 6
  adjacency：改 2 个，配额出界 无，禁邻边 无，恰在上下限 6
  extracts：改 0 个，配额出界 无，禁邻边 无，恰在上下限 6
  materials：改 0 个，配额出界 无，禁邻边 无，恰在上下限 6
  calibrate：改 2 个，配额出界 无，禁邻边 无，恰在上下限 6
  禁邻步 第 32 条边 20（elite）-34（elite）：changed 改了 [34]
  禁邻步 第 61 条边 64（elite）-65（elite）：changed 改了 [65]
  禁邻步 第 79 条边 65（elite）-73（elite）：changed_shared 改了 [65]，与前一条违规边共点
  改型 adjacency 点 34（第 7 环）elite → battle
  改型 adjacency 点 65（第 4 环）elite → battle
```

### 构造：两类抢余位

```
种子 3（最后一次尝试，第 2 次）：校验 { &"quota": 1, &"adjacent": 1 }
  pre：改 0 个，配额出界 ["第 1 环 elite 0（1～1）", "第 1 环 rest 0（1～1）", "第 2 环 shop 0（1～1）", "第 4 环 elite 0（1～1）", "第 5 环 elite 0（1～1）", "第 5 环 rest 0（1～1）", "第 5 环 shop 0（1～1）"]，禁邻边 无，恰在上下限 8
  weights：改 11 个，配额出界 ["第 1 环 rest 0（1～1）", "第 2 环 shop 0（1～1）", "第 5 环 elite 3（1～1）", "第 5 环 rest 0（1～1）", "第 5 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 10
  quota：改 5 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  coverage：改 0 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  adjacency：改 0 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  extracts：改 1 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  materials：改 0 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  calibrate：改 0 个，配额出界 ["第 2 环 shop 0（1～1）"]，禁邻边 [[30, 35, "elite", "elite"]]，恰在上下限 14
  禁邻步 第 26 条边 30（elite）-35（elite）：no_replacement 改了 []
  改型 quota 点 11（第 5 环）elite → battle
  改型 quota 点 5（第 5 环）elite → battle
  改型 quota 点 1（第 5 环）search → rest
  改型 quota 点 2（第 5 环）battle → shop
  改型 quota 点 39（第 1 环）event → rest
  找替换 adjacency 点 35 排除 ["elite"]：没有，{ "battle": "quota_old", "elite": "excluded,mandatory,quota_new,quota_old,adjacent", "event": "quota_old", "random": "quota_old", "search": "quota_old" }
```

### 构造：固定端点

```
种子 1（最后一次尝试，第 1 次）：校验 通过
  pre：改 0 个，配额出界 无，禁邻边 [[7, 6, "spawn", "battle"], [1, 10, "spawn", "battle"]]，恰在上下限 3
  weights：改 7 个，配额出界 无，禁邻边 [[7, 6, "spawn", "battle"], [1, 10, "spawn", "battle"]]，恰在上下限 3
  quota：改 0 个，配额出界 无，禁邻边 [[7, 6, "spawn", "battle"], [1, 10, "spawn", "battle"]]，恰在上下限 3
  coverage：改 0 个，配额出界 无，禁邻边 [[7, 6, "spawn", "battle"], [1, 10, "spawn", "battle"]]，恰在上下限 3
  adjacency：改 2 个，配额出界 无，禁邻边 无，恰在上下限 3
  extracts：改 1 个，配额出界 无，禁邻边 无，恰在上下限 3
  materials：改 0 个，配额出界 无，禁邻边 无，恰在上下限 3
  calibrate：改 2 个，配额出界 无，禁邻边 无，恰在上下限 3
  禁邻步 第 1 条边 7（spawn）-6（battle）：changed 改了 [6]
  禁邻步 第 3 条边 1（spawn）-10（battle）：changed 改了 [10]
  改型 adjacency 点 6（第 5 环）battle → event
  改型 adjacency 点 10（第 4 环）battle → event
```

### 构造：无替换

```
种子 1（最后一次尝试，第 2 次）：校验 { &"adjacent": 23 }
  pre：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [27, 20, "battle", "battle"], [20, 21, "battle", "battle"], [30, 35, "battle", "search"], [23, 30, "battle", "battle"], [11, 12, "event", "battle"], [12, 13, "battle", "battle"], [13, 14, "battle", "battle"], [14, 15, "battle", "search"], [17, 18, "search", "battle"], [18, 19, "battle", "battle"], [11, 20, "event", "battle"], [12, 21, "battle", "battle"], [12, 20, "battle", "battle"], [13, 21, "battle", "battle"], [14, 23, "battle", "battle"], [17, 26, "search", "event"], [18, 26, "battle", "event"], [19, 27, "battle", "battle"], [7, 8, "search", "battle"], [8, 9, "battle", "battle"], [2, 13, "battle", "battle"], [4, 15, "battle", "search"], [5, 15, "battle", "search"], [7, 18, "search", "battle"], [8, 18, "battle", "battle"], [9, 19, "battle", "battle"]]，恰在上下限 3
  weights：改 10 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [27, 20, "battle", "battle"], [20, 21, "battle", "event"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [11, 20, "event", "battle"], [12, 21, "event", "event"], [12, 20, "event", "battle"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  quota：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [27, 20, "battle", "battle"], [20, 21, "battle", "event"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [11, 20, "event", "battle"], [12, 21, "event", "event"], [12, 20, "event", "battle"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  coverage：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [27, 20, "battle", "battle"], [20, 21, "battle", "event"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [11, 20, "event", "battle"], [12, 21, "event", "event"], [12, 20, "event", "battle"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  adjacency：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [27, 20, "battle", "battle"], [20, 21, "battle", "event"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [11, 20, "event", "battle"], [12, 21, "event", "event"], [12, 20, "event", "battle"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  extracts：改 1 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [12, 21, "event", "event"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  materials：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [12, 21, "event", "event"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  calibrate：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [11, 27, "event", "battle"], [27, 26, "battle", "event"], [35, 34, "search", "battle"], [30, 35, "battle", "search"], [23, 30, "event", "battle"], [11, 12, "event", "event"], [12, 13, "event", "battle"], [13, 14, "battle", "search"], [14, 15, "search", "search"], [17, 18, "search", "random"], [18, 19, "random", "event"], [12, 21, "event", "event"], [13, 21, "battle", "event"], [14, 23, "search", "event"], [17, 26, "search", "event"], [18, 26, "random", "event"], [19, 27, "event", "battle"], [2, 13, "battle", "battle"], [4, 15, "search", "search"], [5, 15, "search", "search"], [7, 18, "search", "random"], [9, 19, "random", "event"]]，恰在上下限 4
  禁邻步 第 3 条边 7（search）-17（search）：no_replacement 改了 []
  禁邻步 第 10 条边 11（event）-27（battle）：no_replacement 改了 []
  禁邻步 第 11 条边 27（battle）-26（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 20 条边 35（search）-34（battle）：no_replacement 改了 []
  禁邻步 第 25 条边 27（battle）-20（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 26 条边 20（battle）-21（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 36 条边 30（battle）-35（search）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 40 条边 23（event）-30（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 46 条边 11（event）-12（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 47 条边 12（event）-13（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 48 条边 13（battle）-14（search）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 49 条边 14（search）-15（search）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 50 条边 17（search）-18（random）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 51 条边 18（random）-19（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 52 条边 11（event）-20（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 53 条边 12（event）-21（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 54 条边 12（event）-20（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 55 条边 13（battle）-21（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 56 条边 14（search）-23（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 60 条边 17（search）-26（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 61 条边 18（random）-26（event）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 62 条边 19（event）-27（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 68 条边 2（battle）-13（battle）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 70 条边 4（search）-15（search）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 71 条边 5（search）-15（search）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 74 条边 7（search）-18（random）：no_replacement 改了 []，与前一条违规边共点
  禁邻步 第 76 条边 9（random）-19（event）：no_replacement 改了 []，与前一条违规边共点
  找替换 adjacency 点 17 排除 ["search"]：没有，{ "battle": "share,adjacent", "elite": "mandatory,share", "event": "share,adjacent", "random": "share,adjacent", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 7 排除 ["search"]：没有，{ "battle": "share,adjacent", "elite": "mandatory,quota_new,share,adjacent", "event": "share,adjacent", "random": "share,adjacent", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 27 排除 ["battle"]：没有，{ "battle": "excluded,adjacent", "elite": "mandatory,adjacent", "event": "adjacent", "random": "adjacent", "search": "adjacent" }
  找替换 adjacency 点 11 排除 ["event"]：没有，{ "battle": "adjacent", "elite": "mandatory,adjacent", "event": "excluded,adjacent", "random": "adjacent", "search": "adjacent" }
  ……（余下略，可复跑）
```

### 构造：路线保底

```
种子 1（最后一次尝试，第 2 次）：校验 { &"adjacent": 1 }
  pre：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"]]，恰在上下限 3
  weights：改 10 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [14, 15, "search", "search"], [4, 15, "search", "search"], [5, 15, "search", "search"]]，恰在上下限 4
  quota：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [14, 15, "search", "search"], [4, 15, "search", "search"], [5, 15, "search", "search"]]，恰在上下限 4
  coverage：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"], [14, 15, "search", "search"], [4, 15, "search", "search"], [5, 15, "search", "search"]]，恰在上下限 4
  adjacency：改 3 个，配额出界 无，禁邻边 [[7, 17, "search", "search"]]，恰在上下限 4
  extracts：改 1 个，配额出界 无，禁邻边 [[7, 17, "search", "search"]]，恰在上下限 4
  materials：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"]]，恰在上下限 4
  calibrate：改 0 个，配额出界 无，禁邻边 [[7, 17, "search", "search"]]，恰在上下限 4
  禁邻步 第 3 条边 7（search）-17（search）：no_replacement 改了 []
  禁邻步 第 49 条边 14（search）-15（search）：changed 改了 [14]
  禁邻步 第 70 条边 4（search）-15（search）：changed_shared 改了 [4]，与前一条违规边共点
  禁邻步 第 71 条边 5（search）-15（search）：changed_shared 改了 [5]，与前一条违规边共点
  改型 adjacency 点 14（第 4 环）search → battle
  改型 adjacency 点 4（第 5 环）search → event
  改型 adjacency 点 5（第 5 环）search → event
  找替换 adjacency 点 17 排除 ["search"]：没有，{ "battle": "share", "elite": "mandatory,share", "event": "share", "random": "share", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 7 排除 ["search"]：没有，{ "battle": "share", "elite": "mandatory,quota_new,share,adjacent", "event": "share", "random": "share", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 15 排除 ["search"]：没有，{ "battle": "share", "elite": "mandatory,share", "event": "share", "random": "share", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 15 排除 ["search"]：没有，{ "battle": "share", "elite": "mandatory,share", "event": "share", "random": "share", "search": "excluded,share,adjacent" }
  找替换 adjacency 点 15 排除 ["search"]：没有，{ "battle": "share", "elite": "mandatory,share", "event": "share", "random": "share", "search": "excluded,share,adjacent" }
```

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
