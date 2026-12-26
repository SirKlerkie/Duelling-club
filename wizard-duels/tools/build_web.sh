#!/bin/sh
# Maakt een webversie in build/web voor de test-pagina (voor Claude).
# De .wasm is te groot om los te publiceren; daarom wordt hij ingepakt (gzip, extensie .gz.wasm)
# en pakt een klein script in index.html hem in de browser weer uit.
# Gebruik: tools/build_web.sh /pad/naar/godot
set -e
G="$1"
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
"$G" --headless --path . --export-release "Web" build/web/index.html
cd build/web
gzip -9 -c index.wasm > engine.gz.wasm
gzip -9 -c index.pck > pack.gz.wasm
python3 - <<'PY'
s = open('index.html').read()
shim = """<script>
// De game (index.wasm en index.pck) is ingepakt; hier pakt de browser hem uit.
(function () {
	const realFetch = window.fetch.bind(window);
	window.fetch = function (input, init) {
		const url = typeof input === 'string' ? input : (input && input.url) || '';
		const m = url.match(/index\\.(wasm|pck)(\\?|$)/);
		if (m && 'DecompressionStream' in window) {
			const type = m[1] === 'wasm' ? 'application/wasm' : 'application/octet-stream';
			return realFetch(url.replace('index.' + m[1], m[1] === 'wasm' ? 'engine.gz.wasm' : 'pack.gz.wasm'), init).then(function (r) {
				if (!r.ok) { return r; }
				return r.arrayBuffer().then(function (buf) {
					const b = new Uint8Array(buf, 0, 2);
					const hdr = { status: 200, headers: { 'Content-Type': type } };
					if (b[0] === 0x1f && b[1] === 0x8b) {
						return new Response(new Blob([buf]).stream().pipeThrough(new DecompressionStream('gzip')), hdr);
					}
					return new Response(buf, hdr);
				});
			});
		}
		return realFetch(input, init);
	};
})();
</script>
"""
site = """<script>
// Spelers van de duelwebsite: de site stuurt de lijst, de game haalt hem hier op (scripts/players.gd).
window.wizardDuels = {
	latest: '', receive: null,
	listen: function (receive) {
		this.receive = receive;
		if (this.latest) { receive(this.latest); }
		if (window.parent !== window) { window.parent.postMessage({ type: 'wizard-duels-ready' }, window.location.origin); }
	},
};
// Kopieren mag in een browser alleen tijdens een tik (scripts/ui/copy_button.gd).
Object.assign(window.wizardDuels, {
	copyResult: '', copyText: null,
	prepareCopy: function (text) { this.copyText = text; this.copyResult = ''; },
	copyNow: function () {
		if (this.copyText === null) { return; }
		const text = this.copyText;
		this.copyText = null;
		const done = () => { this.copyResult = 'copied'; };
		const oldWay = () => {
			const area = document.createElement('textarea');
			area.value = text;
			area.style.cssText = 'position:fixed;top:0;opacity:0';
			document.body.appendChild(area);
			area.select();
			let ok = false;
			try { ok = document.execCommand('copy'); } catch (e) { ok = false; }
			area.remove();
			const canvas = document.querySelector('canvas');
			if (canvas) { canvas.focus(); }
			this.copyResult = ok ? 'copied' : 'refused';
		};
		if (navigator.clipboard && navigator.clipboard.writeText) {
			navigator.clipboard.writeText(text).then(done, oldWay);
		} else {
			oldWay();
		}
	},
});
for (const up of ['touchend', 'mouseup']) {
	window.addEventListener(up, function () { window.wizardDuels.copyNow(); }, true);
}
window.addEventListener('message', function (e) {
	if (e.origin !== window.location.origin || e.source !== window.parent || !e.data || e.data.type !== 'wizard-duels-players') { return; }
	const text = JSON.stringify(e.data);
	if (text === window.wizardDuels.latest) { return; }
	window.wizardDuels.latest = text;
	if (window.wizardDuels.receive) { window.wizardDuels.receive(text); }
});
</script>
"""
shim = site + shim
i = s.index('<script src="index.js"')
s = s[:i] + shim + s[i:]
s = s.replace('<title>Wizard Duels</title>', '<title>Wizard Duels (test)</title>')
meta = '<meta name="claude:search" content="A playable mobile wizard duel game. The player draws runes with a finger to cast damage, control, force and shield spells, picks four of sixteen spells, and swipes to dodge between three lanes in a purple moonlit hall, against nine toy-like 3D wizards on a ladder of teachers and legends, plus a daily duel with a score to share, a spellbook, unlock challenges and duels against club members.">'
s = s.replace('</title>', '</title>\n' + meta, 1)
open('index.html', 'w').write(s)
PY
ls -la
