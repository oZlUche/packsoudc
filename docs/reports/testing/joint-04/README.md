# JOINT-04 · 四种联合服务走查

`walk.gd` 复制到 `tools/` 下用 `xvfb-run godot` 运行（参数见文件头），`walk-output.txt` 是这次的输出。全部是三档，用固定地图 `tests/fixtures/maps/two_shops_beasts.json`，不跑整局。

- `setup`、`setup-en`：出征页第二页的四种；`twelve`（`-en`）：JOINT-05 进来后十二种全开，说明写在最上面一行，卡片在里面滚
- `ecology-pick`、`ecology-marked`：挑哪一片；标完，图上写着活动区和绕行的第几步
- `trail-pick`、`trail-seen`：交作物、挑方向；看完写着「有野兽」「靠近兽群」
- `seeds-pick`、`seeds-got`：店里交两件、挑一种；弹窗说得到了什么
- `order-ask`、`order-lock`（`-en`）、`order-map`、`order-shelf`：问两种、付定金、地图上写着还差多少、那家店货架上真的有

看图时改掉的：店里的小纸片内容变宽后右边出屏，改成从货架左边往左让；九种服务全开时出征页最后一行出屏，改成滚动。
