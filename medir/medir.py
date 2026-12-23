import json, os, re, subprocess, time, urllib.error, urllib.parse, urllib.request, zlib
import xml.etree.ElementTree as ET

AGENT = "gx-project-imagens/1.0 (https://github.com/PedroPedrassolli/gx-project)"
MEDIA = "{http://search.yahoo.com/mrss/}"
refused = False


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as r:
        return r.read()


def ask(url):
    global refused
    if refused:
        raise RuntimeError("parado")
    time.sleep(15)
    try:
        return get(url)
    except urllib.error.HTTPError as error:
        refused = error.code in (403, 429)
        raise


def plain(text):
    return re.sub(r"[^a-z0-9]", "", (text or "").lower())


def run(*command):
    return subprocess.run(command, capture_output=True, text=True).stdout.strip()


found, report = [], []


def keep(name, page, media):
    open("carta.img", "wb").write(get(media))
    code = 400_000_000 + zlib.crc32(page.encode()) % 100_000_000
    found.append(f"{name} {code} {run('identify', '-format', '%m %wx%h', 'carta.img')} {run('.github/scripts/nitidez.sh', 'carta.img')} {page.replace('https://www.deviantart.com/', '')}")


for name in filter(None, open("medir/faltam.txt").read().split("\n")):
    try:
        feed = ET.fromstring(ask("https://backend.deviantart.com/rss.xml?type=deviation&q=" + urllib.parse.quote(name + " yugioh")))
        rows = []
        for item in feed.iter("item"):
            media = item.find(MEDIA + "content")
            ratio = int(media.get("height") or 0) / max(1, int(media.get("width") or 1)) if media is not None else 0
            if plain(name) in plain(item.findtext("title")) and 1.4 < ratio < 1.52:
                rows.append((int(media.get("width")), item.findtext("link"), media.get("url")))
        for _width, page, media in sorted(rows, reverse=True)[:3]:
            keep(name, page, media)
        if not rows:
            report.append(f"{name}: feed sem nada")
    except Exception as error:
        report.append(f"{name}: feed {error}")
for line in filter(None, open("medir/candidatos.tsv").read().split("\n")):
    name, page = line.split("\t")
    try:
        keep(name, page, json.loads(ask("https://backend.deviantart.com/oembed?format=json&url=" + urllib.parse.quote(page, safe="")))["url"])
    except Exception as error:
        report.append(f"{name}: {page.rsplit('-', 1)[1]} {error}")
report += sorted(found)
step = max(1, len(report) // 9 + 1)
for i in range(0, len(report), step):
    print("::notice title=candidatos::" + ";".join(line.replace(";", ",") for line in report[i:i + step]))
