import sqlite3,os,sys
from repo_paths import REPO, ASSETS, cache_db, repo  # machine-independent paths
c=sqlite3.connect(cache_db("Localization-Merged.db"))
for t in sys.argv[1:]:
    op = 'like' if '%' in t else '='
    for r in c.execute(f"select Tag,Text from LocalizedText where Language='en_US' and Tag {op} ?", (t,)): print(r[0], '=>', r[1]); print()
