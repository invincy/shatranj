"""Generate cache-safe Pages filenames from a freshly prepared Web export."""
from pathlib import Path
import hashlib
import json
import re
import sys

site = Path(sys.argv[1])
worker = site.joinpath("sw.js").read_text(encoding="utf-8")
assets = json.loads(re.search(r"^const ASSETS=(.+);$", worker, re.M)[1])
ordinary = [name for name in assets if not re.fullmatch(r"index\.pck\.\d+\.bin", name) and name != "index.js"]
old_parts = sorted((site / name for name in assets if re.fullmatch(r"index\.pck\.\d+\.bin", name)), key=lambda path: int(path.name.split(".")[2]))
if not old_parts:
    raise SystemExit("Run prepare_web.py on a fresh export first.")
data = b"".join(path.read_bytes() for path in old_parts)
prefix = "court-" + hashlib.sha256(data).hexdigest()[:12]
size = 1572864
parts = []
for index, start in enumerate(range(0, len(data), size)):
    name = f"{prefix}.{index}.bin"
    (site / name).write_bytes(data[start:start + size])
    parts.append(name)
loader = (site / "index.js").read_text(encoding="utf-8")
needle = "fetch(file + '.' + part + '.bin'"
assert loader.count(needle) == 1
loader = loader.replace(needle, "fetch(file.replace(/index\\.pck$/, '" + prefix + "') + '.' + part + '.bin'")
loader, count = re.subn(r"while \(part < \d+\)", f"while (part < {len(parts)})", loader)
assert count == 1
loader_name = f"{prefix}-{size}.js"
(site / loader_name).write_text(loader, encoding="utf-8")
html = (site / "index.html").read_text(encoding="utf-8")
html, count = re.subn(r'src="index\.js(?:\?[^"]*)?"', f'src="{loader_name}"', html)
assert count == 1
(site / "index.html").write_text(html, encoding="utf-8")
assets = ordinary + parts + [loader_name]
version = hashlib.sha256(b"".join((site / name).read_bytes() for name in assets)).hexdigest()[:14]
worker = re.sub(r"^const CACHE=.*?;$", f"const CACHE='shatranj-{version}';", worker, flags=re.M)
worker = re.sub(r"^const ASSETS=.*?;$", lambda _: "const ASSETS=" + json.dumps(assets) + ";", worker, flags=re.M)
(site / "sw.js").write_text(worker, encoding="utf-8")
for path in old_parts + [site / "index.js"]:
    path.unlink()
print(f"{len(parts)} game data parts and {loader_name}")
