import json, re, subprocess, time, urllib.parse, urllib.request
import xml.etree.ElementTree as ET

AGENT = "gx-project-imagens/1.0 (https://github.com/PedroPedrassolli/gx-project)"
MEDIA = "{http://search.yahoo.com/mrss/}"
BEST = ["alanmac95", "shapesnatchx", "xxantinomyxx1", "ligerrfanart", "thehungdx", "demonkyrishtar", "gena97random"]


def get(url):
    time.sleep(9)
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as r:
        return r.read()


def plain(text):
    return re.sub(r"[^a-z0-9]", "", (text or "").lower())


def rank(row):
    author = row[1].lower()
    return (BEST.index(author) if author in BEST else 50, -int(row[3] or 0))


lines, note = [], ""
try:
    page = "https://www.deviantart.com/alanmac95/art/Arcana-Force-VIII-The-Strength-743623555"
    answer = json.loads(get("https://backend.deviantart.com/oembed?format=json&url=" + urllib.parse.quote(page, safe="")))
    note = f"oembed {answer.get('type')} {answer.get('width')}x{answer.get('height')} {answer.get('url', '')[:260]}"
    open("a.img", "wb").write(get(answer["url"]))
    note += " | " + subprocess.run(["identify", "-format", "%m %wx%h", "a.img"], capture_output=True, text=True).stdout
except Exception as error:
    note += f" ERRO {error}"
print("::notice title=oembed::" + note)
for name in [n for n in open("medir/nomes.txt").read().split("\n") if n]:
    try:
        rows = []
        url = "https://backend.deviantart.com/rss.xml?type=deviation&q=" + urllib.parse.quote(f"{name} yugioh")
        for item in ET.fromstring(get(url)).iter("item"):
            media, credit = item.find(MEDIA + "content"), item.find(MEDIA + "credit")
            title = item.findtext("title")
            if media is not None and plain(name) in plain(title):
                rows.append((title, credit.text if credit is not None else "?", item.findtext("link"), media.get("width"), media.get("height")))
        rows.sort(key=rank)
        lines.append(f"{name} => " + (" , ".join(f"{a} {w}x{h} {l.rsplit('-', 1)[1]}" for t, a, l, w, h in rows[:7]) or "NADA"))
    except Exception as error:
        lines.append(f"{name} => ERRO {error}")
        if "403" in str(error):
            break
step = max(1, len(lines) // 8 + 1)
for i in range(0, len(lines), step):
    print("::notice title=achadas::" + ";".join(l.replace(";", ",") for l in lines[i:i + step]))
