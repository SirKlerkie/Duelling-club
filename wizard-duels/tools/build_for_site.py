#!/usr/bin/env python3
"""Zet de webversie van Wizard Duels klaar voor de duelwebsite (map game/ in SirKlerkie/Duelling-club).

Gebruik:
  1. tools/build_web.sh <godot>                  (in de game-map; maakt build/web)
  2. python3 build_for_site.py <build/web> <Duelling-club>/game

De engine en het spelpakket gaan ingepakt (gzip) mee, anders is de download 43 MB in plaats van 14 MB.
De pagina pakt ze tijdens het downloaden uit, zodat de voortgangsbalk meeloopt.
"""
import pathlib, re, shutil, sys

SHIM = """<script>
// index.wasm and index.pck are stored gzipped; unpack them while they download.
(function () {
	const realFetch = window.fetch.bind(window);
	const files = { wasm: ['engine.gz.wasm', 'application/wasm'], pck: ['pack.gz.wasm', 'application/octet-stream'] };
	window.fetch = async function (input, init) {
		const url = typeof input === 'string' ? input : (input && input.url) || '';
		const m = url.match(/index\\.(wasm|pck)(\\?|$)/);
		if (!m) { return realFetch(input, init); }
		const [file, type] = files[m[1]];
		const r = await realFetch(url.replace('index.' + m[1], file), init);
		if (!r.ok || !r.body) { return r; }
		// Look at the first bytes: a server or browser may already have unpacked the file.
		const reader = r.body.getReader();
		let head = new Uint8Array(0), done = false;
		while (head.length < 2 && !done) {
			const c = await reader.read();
			done = c.done;
			if (c.value) { const n = new Uint8Array(head.length + c.value.length); n.set(head); n.set(c.value, head.length); head = n; }
		}
		let body = new ReadableStream({
			start(ctl) { if (head.length) { ctl.enqueue(head); } if (done) { ctl.close(); } },
			async pull(ctl) { const c = await reader.read(); if (c.done) { ctl.close(); } else { ctl.enqueue(c.value); } },
			cancel(why) { return reader.cancel(why); },
		});
		if (head[0] === 0x1f && head[1] === 0x8b) { body = body.pipeThrough(new DecompressionStream('gzip')); }
		return new Response(body, { status: 200, headers: { 'Content-Type': type } });
	};
})();
</script>
"""

src, dst = map(pathlib.Path, sys.argv[1:3])
s = (src / "index.html").read_text()
s = re.sub(r'<meta name="claude:search"[^>]*>\n?', "", s)
s = s.replace("<title>Wizard Duels (test)</title>", "<title>Wizard Duels</title>")
s, n = re.subn(r"<script>\n// De game \(index\.wasm.*?</script>\n", lambda _: SHIM, s, flags=re.S)
assert n == 1, "uitpakscript niet gevonden; is build_web.sh veranderd?"
s = s.replace("background-color: #242424;", "background-color: #13112a;").replace("background-color: black;", "background-color: #13112a;")

if dst.exists():
    shutil.rmtree(dst)
dst.mkdir(parents=True)
(dst / "index.html").write_text(s)
for f in src.iterdir():
    if f.is_file() and f.name not in ("index.html", "index.wasm", "index.pck"):
        shutil.copy(f, dst / f.name)
print("Klaar:", dst, sum(f.stat().st_size for f in dst.iterdir()) // 1_000_000, "MB")

# De lettertypes hebben de OFL-licentie; die tekst moet mee.
root = src.resolve().parent.parent
for f in list(root.glob("art/fonts/OFL*.txt")) + list(root.glob("tools/ui/OFL*.txt")):
    (dst / "licenses").mkdir(exist_ok=True)
    shutil.copy(f, dst / "licenses" / f.name)
