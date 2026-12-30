import json
import re
import sys
import time
import urllib.parse
import urllib.request

AGENT = "duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)"


def ask(**fields):
    query = urllib.parse.urlencode({"action": "query", "format": "json", **fields})
    request = urllib.request.Request("https://yugipedia.com/api.php?" + query, headers={"User-Agent": AGENT})
    time.sleep(1.5)
    with urllib.request.urlopen(request, timeout=40) as answer:
        return json.load(answer)


found = {}
for line in open(sys.argv[1]):
    code, name = line.rstrip("\n").split("\t")
    prefix = re.sub(r"[^A-Za-z0-9@.]", "", name).lstrip("@")
    try:
        images = ask(list="allimages", aiprefix=prefix, ailimit=60, aiprop="size|url")["query"]["allimages"]
        found[code] = {"nome": name, "imagens": [[i["name"], i["width"], i["height"]] for i in images]}
    except Exception as error:
        found[code] = {"nome": name, "erro": str(error)}
print(json.dumps(found, ensure_ascii=False, indent=1))
