## random points, seed 7

| case | node | peek | candidates | kind | type | reveals | init keys | dropped | same as original |
|---|---|---|---|---|---|---|---|---|---|
| all on | 5 | hidden | battle,chest,event,rest,search,shop | reveal | search | 1 | event,resolved_type | — | true |
| all on | 20 | hidden | battle,chest,event,search,shop | reveal | chest | 1 | chest,resolved_type | — | true |
| all on | 43 | hidden | battle,chest,event,search,shop | reveal | battle | 1 | board,build,enemy,items,resolved_type,strength | — | true |
| search off | 5 | hidden | battle,chest,event,rest,shop | reveal | rest | 1 | event,resolved_type | — | true |
| chest off | 20 | hidden | battle,event,search,shop | reveal | event | 1 | event,resolved_type | — | true |
| revisit | 5 | revealed | battle,chest,event,rest,search,shop | revisit | search | 0 | — | — | true |
| search off after reveal | 5 | closed | battle,chest,event,rest,shop | closed | search | 0 | — | search_default | — (control stays on) |

last row: original (search on) pops the search event again; closed pass opens nothing (pending empty true, session false)
