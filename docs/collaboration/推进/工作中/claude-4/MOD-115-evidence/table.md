## levels

`{"pack":2,"safe_box":2,"warehouse":2}`，效果关 = `{"camp.tech_effects_off":["warehouse"]}`

## pages

| case | target | now | needed | states | adjust | after | layout same | levels same | raw apply pages | raw layout same |
|---|---|---|---|---|---|---|---|---|---|---|
| last page used + middle gap | 1 | 3 | 3 | keep,keep_gap,keep_occupied | ok | 3 | true | true | 3 | true |
| last item moved away | 1 | 3 | 1 | keep,drop,drop | ok | 1 | true | true | 1 | true |
| back on | 3 | 1 | 3 | keep,add,add | ok | 3 | true | true | 3 | true |
| old preview, item added after | 1 | 3 | 3 | keep,keep_gap,keep_occupied | stale | 3 | true | true | 3 | true |
| fresh preview after add | 1 | 3 | 3 | keep,keep_gap,keep_occupied | ok | 3 | true | true | 3 | true |
| toggle 0 off | 1 | 3 | 1 | keep,drop,drop | ok | 1 | true | true | 1 | true |
| toggle 0 on | 3 | 1 | 3 | keep,add,add | ok | 3 | true | true | 3 | true |
| toggle 1 off | 1 | 3 | 1 | keep,drop,drop | ok | 1 | true | true | 1 | true |
| toggle 1 on | 3 | 1 | 3 | keep,add,add | ok | 3 | true | true | 3 | true |
| toggle 2 off | 1 | 3 | 1 | keep,drop,drop | ok | 1 | true | true | 1 | true |
| toggle 2 on | 3 | 1 | 3 | keep,add,add | ok | 3 | true | true | 3 | true |

## save / load

| round | loaded pages | layout same | adjust | after | layout same |
|---|---|---|---|---|---|
| 1 | 3 | true | ok | 2 | true |
| 2 | 3 | true | ok | 2 | true |

uids: a=1 (page 1)
