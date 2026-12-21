import sqlite3,os,sys
from repo_paths import REPO, ASSETS, cache_db, repo  # machine-independent paths
c=sqlite3.connect(cache_db("Civ5DebugDatabase.db"))
for q in sys.argv[1:]:
    cur=c.execute(q); 
    print('#',q); print([d[0] for d in cur.description])
    for r in cur.fetchall(): print(r)
