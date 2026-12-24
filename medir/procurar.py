import json, time, urllib.parse, urllib.request

AGENT = "duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)"
FILES = [line.strip() for line in open("medir/arquivos.txt") if line.strip()]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as answer:
        return answer.read()


for start in range(0, len(FILES), 50):
    query = {"action": "query", "format": "json", "titles": "|".join("File:" + f for f in FILES[start:start + 50]), "prop": "imageinfo", "iiprop": "size"}
    for page in json.loads(get("https://yugipedia.com/api.php?" + urllib.parse.urlencode(query)))["query"]["pages"].values():
        for info in page.get("imageinfo", []):
            print("ARQ", page["title"][5:], f"{info['width']}x{info['height']}", flush=True)
    time.sleep(5)
