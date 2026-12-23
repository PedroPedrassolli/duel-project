import subprocess, time, urllib.request

AGENT = "gx-project-imagens/1.0 (https://github.com/PedroPedrassolli/gx-project)"


def run(*command):
    return subprocess.run(command, capture_output=True, text=True).stdout.strip()


report = []
for number, line in enumerate(filter(None, open("medir/urls.txt").read().split("\n")), 1):
    name, author, url = line.split("\t")
    time.sleep(1)
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": AGENT}), timeout=40) as answer:
            open("carta.img", "wb").write(answer.read())
        report.append(f"{number} {name} | {author} | {run('identify', '-format', '%m %wx%h', 'carta.img')} | {run('.github/scripts/nitidez.sh', 'carta.img')}")
    except Exception as error:
        report.append(f"{number} {name} | {author} | {error}")
step = max(1, len(report) // 9 + 1)
for i in range(0, len(report), step):
    print("::notice title=candidatas::" + ";".join(report[i:i + step]))
