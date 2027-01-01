"""Writes site/feed.json from the public Shorts feeds of the channels in Core/Sources.swift."""
import concurrent.futures, json, pathlib, re, sys, urllib.request
import xml.etree.ElementTree as ET

root = pathlib.Path(__file__).resolve().parent.parent
swift = (root / "Core/Sources.swift").read_text()
video = (root / "Core/Video.swift").read_text()
groups = {t: g for g, topics in re.findall(r"case \.(\w+): return \[(\.[^\]]+)\]", video)
          for t in re.findall(r"\.(\w+)", topics)}
sources = re.findall(r'Source\(id: "(UC[\w-]{22})", name: "([^"]+)", interest: \.(\w+)\)', swift)
ns = {"a": "http://www.w3.org/2005/Atom", "yt": "http://www.youtube.com/xml/schemas/2015"}

def load(source):
    channel, name, topic = source
    url = f"https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH{channel[2:]}"
    try:
        entries = ET.fromstring(urllib.request.urlopen(url, timeout=20).read()).findall("a:entry", ns)
    except Exception as error:
        print(f"skipped {name}: {error}", file=sys.stderr)
        return []
    return [{"id": e.findtext("yt:videoId", "", ns), "title": e.findtext("a:title", "", ns),
             "creator": name, "topic": topic, "group": groups[topic]} for e in entries[:2]]

with concurrent.futures.ThreadPoolExecutor(8) as pool:
    videos = [v for found in pool.map(load, sources) for v in found if re.fullmatch(r"[\w-]{11}", v["id"]) and v["title"]]
print(f"{len(videos)} videos from {len({v['creator'] for v in videos})} of {len(sources)} channels")
if len(videos) < 40:
    sys.exit("Too few videos, so nothing was written.")
(root / "site/feed.json").write_text(json.dumps({"videos": videos}, ensure_ascii=False))
