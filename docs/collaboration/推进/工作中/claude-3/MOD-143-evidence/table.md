## rest point 19, seed 7

| case | step | role | vit | restored | rested | used (rest/altar/forge) | visited | remaining | same as original |
|---|---|---|---|---|---|---|---|---|---|
| no faith, vit 2 | rest | rest | 2→3 | 1 | 1 | rest/-/- | true | forge | true |
| no faith, vit 5 | rest | rest | 5→5 | 0 | 1 | rest/-/- | true | forge | true |
| faith, rest first | rest | rest | 2→3 | 1 | 1 | rest/-/- | false | altar,forge | true |
| faith, rest first | revisit, altar | altar | 3→3 | 0 | 0 | rest/-/- | false | altar,forge | true |
| faith, rest first | offering (simulated) | — | 3 | — | — | rest/altar/- | true | forge | true |
| faith, altar first | altar | altar | 2→2 | 0 | 0 | -/-/- | false | rest,altar,forge | true |
| faith, altar first | offering, back to camp (simulated) | — | 2 | — | — | -/altar/- | false | rest,forge | true |
| faith, altar first | rest | rest | 2→3 | 1 | 1 | rest/altar/- | true | forge | true |
| rest off | rest | refused mod143:off | 2 | — | — | -/-/- | false | rest,altar,forge | — |
| rest off | leave | leave | 2→2 | 0 | 0 | -/-/- | false | rest,altar,forge | — |
| altar+forge off | forge | refused mod143:off | 2 | — | — | -/-/- | false | rest,altar,forge | — |
| altar+forge off | rest | rest | 2→3 | 1 | 1 | rest/-/- | false | altar,forge | — |

altar+forge off: player walks away after rest: true
