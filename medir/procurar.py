import json, re, subprocess, time, urllib.parse, urllib.request

AGENT = "duel-project-imagens/1.0 (https://github.com/PedroPedrassolli/duel-project)"
CARDS = """Sinister Serpent|Alien Infiltrator|Destiny HERO - Disk Commander|Rescue Cat|Lorelei, the Symphonic Arsenal|Makyura the Destructor|Ultimate Tyranno|Darkness Approaches|Senet Switch|Cyber Blader|Splendid Venus|Wulf, Lightsworn Beast|Cipher Soldier|Emissary of the Afterlife|Metalmorph|Tyr, the Vanquishing Warlord|Chaos Emperor Dragon - Envoy of the End|Goyo Guardian|Ojamandala|Last Machine Acid Virus|Crystal Slicer|Hot Sauce Bottle|Dizzy Tiger|Zero Sprite|Dark Psycho Eye|Jurraegg Token|Black Sheep Token|Doppel Token|Fireball Token|Eva Token|Mecha Phantom Beast Token|Baby Mantis Token|Alligator Token|Dragon Token|Speedroid Token|Hippo Token|Manipulator Token|Wyvern Token|Machine Token|Lord of Darkness Token|Armament Reincarnation Token|Ice Pillar Token""".split("|")
TOKENS = [18905770, 42427231, 52768391, 53770667, 88477150, 17228909, 67284109, 67284110, 67284111, 53855411, 23116809, 64382841, 16943771, 30811117, 31480216, 31533705, 41329459, 4417408, 66200211, 67489920, 67922703, 70875956, 72291079, 94973029, 20368764, 22110648, 31600514, 34479659, 64583601, 69550260, 18027140, 18027141, 32446631, 18027139, 9995767, 100000101]


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as answer:
        return answer.read()


def gallery(name):
    pages, more = [], {}
    while True:
        query = {"action": "query", "format": "json", "generator": "images", "titles": f"Card Gallery:{name}", "gimlimit": "max",
                 "prop": "imageinfo", "iiprop": "size", "redirects": "1", **more}
        answer = json.loads(get("https://yugipedia.com/api.php?" + urllib.parse.urlencode(query)))
        pages += answer.get("query", {}).get("pages", {}).values()
        more = answer.get("continue")
        time.sleep(1.2)
        if not more:
            return pages


for name in CARDS:
    try:
        found = {}
        for page in gallery(name):
            for info in page.get("imageinfo", []):
                found[page["title"][5:]] = f"{info['width']}x{info['height']}"
        kept = [f"{f} {s}" for f, s in sorted(found.items()) if re.search(r"-(EN|NA|EU|AE)-", f) or "Token" in name or "artwork" in f]
        print("YUGI", name, "|", "; ".join(kept) or "nada", flush=True)
    except Exception as error:
        print("YUGI", name, "| erro", error, flush=True)

for code in TOKENS:
    try:
        open("carta.img", "wb").write(get(f"https://images.ygoprodeck.com/images/cards/{code}.jpg"))
        print("DECK", code, subprocess.run(["identify", "-format", "%wx%h", "carta.img"], capture_output=True, text=True).stdout, flush=True)
    except Exception as error:
        print("DECK", code, error, flush=True)
    time.sleep(0.3)

try:
    cards = json.loads(get("https://db.ygoprodeck.com/api/v7/cardinfo.php?type=Token"))["data"]
    names = {c for c in CARDS if "Token" in c}
    for card in cards:
        if card["name"] in names or re.search("Pillar|Darkness|Creator|Armament|Wyvern|Machine|Jurra|Eva", card["name"]):
            print("API", card["id"], card["name"], [i["id"] for i in card["card_images"]], flush=True)
except Exception as error:
    print("API", error)
