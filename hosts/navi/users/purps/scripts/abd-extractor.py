import re
import sys
import html

site = sys.argv[1]
page = sys.stdin.read()

mp3s = []
title = ""

if site == "goldenaudiobooks":
    patterns = [
        r"href=[\"']([^\"']*\.mp3[^\"']*)[\"']",
        r"(?<![\"'/])https?://[^\s<>\"']+\.mp3(?:\?[^\s<>\"']*)?",
    ]
    seen = set()
    for pat in patterns:
        for m in re.finditer(pat, page, re.IGNORECASE):
            url = html.unescape(m.group(1) if m.lastindex else m.group(0))
            if url not in seen:
                seen.add(url)
                mp3s.append(url)

    def sort_key(u):
        m = re.search(r"/(\d+)\.mp3", u)
        return int(m.group(1)) if m else 0
    mp3s.sort(key=sort_key)

    m = re.search(r"<h1[^>]*>(.*?)</h1>", page, re.IGNORECASE | re.DOTALL)
    if not m:
        m = re.search(r"<title>(.*?)</title>", page, re.IGNORECASE | re.DOTALL)
    if m:
        title = re.sub(r"<[^>]+>", "", m.group(1)).strip()
        title = html.unescape(title)
        title = re.sub(r"\s*[-|]\s*[Gg]olden[Aa]udio[Bb]ooks.*$", "", title).strip()
        title = re.sub(r"\s+[Aa]udiobook\s*$", "", title, flags=re.IGNORECASE).strip()

if not mp3s:
    print("ERROR: no MP3 URLs found on page", file=sys.stderr)
    sys.exit(1)

print(f"TITLE={title}")
for u in mp3s:
    print(f"MP3={u}")
