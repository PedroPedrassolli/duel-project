import json, re, subprocess, time, urllib.parse, urllib.request
import xml.etree.ElementTree as ET

AGENT = "gx-project-imagens/1.0 (https://github.com/PedroPedrassolli/gx-project)"
MEDIA = "{http://search.yahoo.com/mrss/}"


def get(url):
    time.sleep(1.5)
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as r:
        return r.read()


def plain(text):
    return re.sub(r"[^a-z0-9]", "", re.sub(r"\[.*?\]|\(.*?\)", "", (text or "")).lower())


def search(query):
    url = "https://backend.deviantart.com/rss.xml?type=deviation&q=" + urllib.parse.quote(query)
    found = []
    for item in ET.fromstring(get(url)).iter("item"):
        media = item.find(MEDIA + "content")
        credit = item.find(MEDIA + "credit")
        if media is not None:
            found.append((item.findtext("title"), credit.text if credit is not None else "?", item.findtext("link"), media.get("url"), media.get("width"), media.get("height")))
    return found


def measure(url):
    open("carta.img", "wb").write(get(url))
    detail = subprocess.run([".github/scripts/nitidez.sh", "carta.img"], capture_output=True, text=True).stdout.strip()
    size = subprocess.run(["identify", "-format", "%wx%h", "carta.img"], capture_output=True, text=True).stdout
    return f"{size} {detail}"


lines, first = [], None
for name in [n for n in open("medir/nomes.txt").read().split("\n") if n]:
    rows = []
    try:
        author = [r for r in search(f"by:alanmac95 {name}") if plain(r[0]) == plain(name)]
        rows = author[:2]
        if not rows:
            rows = [r for r in search(f"{name} yugioh") if plain(name) in plain(r[0])][:4]
        first = first or (rows and rows[0][3])
        for title, credit, link, media, w, h in rows:
            try:
                lines.append(f"{name} | {title} | {credit} | {w}x{h} | {measure(media)} | {link}")
            except Exception as error:
                lines.append(f"{name} | {title} | {credit} | {w}x{h} | {error} | {link}")
        if not rows:
            lines.append(f"{name} | NADA")
    except Exception as error:
        lines.append(f"{name} | ERRO {error}")
print("::notice title=url::" + str(first))
step = max(1, len(lines) // 8 + 1)
for i in range(0, len(lines), step):
    print("::notice title=achadas::" + ";".join(l.replace(";", ",") for l in lines[i:i + step]))
