// Draws the frames, buttons and ornaments of the interface (art/ui/*.png) at twice their size in the game.
// Everything is our own vector work. NODE_PATH=$(npm root -g) node tools/ui/build_ui.cjs art/ui
const { chromium } = require('playwright');
const out = process.argv[2];

const defs = `<defs>
<linearGradient id="brass" x1="0" y1="0" x2="0.35" y2="1"><stop offset="0" stop-color="#f6dc97"/><stop offset=".35" stop-color="#c8974a"/><stop offset=".6" stop-color="#8d6128"/><stop offset="1" stop-color="#d9ad5f"/></linearGradient>
<linearGradient id="plate" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f3d58c"/><stop offset=".48" stop-color="#d5a552"/><stop offset=".52" stop-color="#c79443"/><stop offset="1" stop-color="#a87530"/></linearGradient>
<linearGradient id="ebony" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#34405a"/><stop offset=".5" stop-color="#212a40"/><stop offset="1" stop-color="#161c2d"/></linearGradient>
<linearGradient id="stone" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1e2638"/><stop offset="1" stop-color="#101523"/></linearGradient>
<linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff"/><stop offset=".4" stop-color="#e2e2e2"/><stop offset=".55" stop-color="#b9b9b9"/><stop offset="1" stop-color="#8c8c8c"/></linearGradient>
<radialGradient id="soft"><stop offset="0" stop-color="#fff" stop-opacity=".9"/><stop offset=".45" stop-color="#fff" stop-opacity=".32"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<radialGradient id="dark" r=".72"><stop offset=".45" stop-color="#05070f" stop-opacity="0"/><stop offset="1" stop-color="#05070f" stop-opacity=".92"/></radialGradient>
<radialGradient id="well"><stop offset="0" stop-color="#26304a"/><stop offset="1" stop-color="#0c101c"/></radialGradient>
<filter id="grain" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".9" numOctaves="2" seed="3"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 .5 -.14"/><feComposite in2="SourceGraphic" operator="in"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode/></feMerge></filter>
<filter id="torn" x="-.05" y="-.05" width="1.1" height="1.1"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="4" seed="8" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="9"/></filter>
<filter id="spots" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".014 .02" numOctaves="4" seed="5"/><feColorMatrix values="0 0 0 0 .48  0 0 0 0 .29  0 0 0 0 .1  0 0 0 1.6 -.62"/><feComposite in2="SourceGraphic" operator="in"/></filter>
<filter id="fibres" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".25 .6" numOctaves="2" seed="9"/><feColorMatrix values="0 0 0 0 .35  0 0 0 0 .2  0 0 0 0 .08  0 0 0 .7 -.26"/><feComposite in2="SourceGraphic" operator="in"/></filter>
<clipPath id="sheet"><rect x="14" y="13" width="232" height="230"/></clipPath>
<filter id="blur8" x="-1" y="-1" width="3" height="3"><feGaussianBlur stdDeviation="8"/></filter><filter id="blur3" x="-.2" y="-.2" width="1.4" height="1.4"><feGaussianBlur stdDeviation="3"/></filter>
</defs>`;

// Half of a corner ornament; the other half is its mirror image over the diagonal.
const half = `<path d="M9 9 C24 7 47 8 57 16 C65 23 58 33 50 30 C44 27 47 20 52 22"/><path d="M27 10 C33 17 32 24 25 25 C20 25 19 19 23 18"/><path d="M57 16 C68 13 76 12 86 9"/>`;
const curl = `${half}<g transform="matrix(0 1 1 0 0 0)">${half}</g><path d="M9 9 L20 20" /><circle cx="22" cy="22" r="2.6" fill="currentColor"/>`;
const corners = (w, h, inset, colour, width, scale = 1) => [[1, 1, inset, inset], [-1, 1, w - inset, inset], [1, -1, inset, h - inset], [-1, -1, w - inset, h - inset]]
	.map(([a, b, x, y]) => `<g transform="translate(${x} ${y}) scale(${a * scale} ${b * scale})" fill="none" stroke="${colour}" color="${colour}" stroke-width="${width}" stroke-linecap="round">${curl}</g>`).join('');
// A plate with corners that are bitten off round, like an old name plate.
const plate = (x, y, w, h, r) => `M${x + r} ${y} H${x + w - r} A${r} ${r} 0 0 0 ${x + w} ${y + r} V${y + h - r} A${r} ${r} 0 0 0 ${x + w - r} ${y + h} H${x + r} A${r} ${r} 0 0 0 ${x} ${y + h - r} V${y + r} A${r} ${r} 0 0 0 ${x + r} ${y} Z`;

const button = (fill, line, edge) => `
<path d="${plate(6, 9, 148, 76, 13)}" fill="#000" opacity=".45" filter="url(#blur3)"/>
<path d="${plate(5, 5, 150, 76, 13)}" fill="${edge}"/>
<path d="${plate(8, 8, 144, 70, 12)}" fill="${fill}" filter="url(#grain)"/>
<path d="${plate(13, 13, 134, 60, 11)}" fill="none" stroke="${line}" stroke-width="1.6"/>`;

const art = {
	paper: [260, 260, `
<path d="M14 17 H246 V247 H14 Z" fill="#000" opacity=".6" filter="url(#blur3)"/>
<g filter="url(#torn)"><rect x="14" y="13" width="232" height="230" fill="#e6cf9c"/>
<rect x="14" y="13" width="232" height="230" fill="#000" filter="url(#spots)" opacity=".5"/><rect x="14" y="13" width="232" height="230" fill="#000" filter="url(#fibres)" opacity=".45"/>
<g clip-path="url(#sheet)"><rect x="14" y="13" width="232" height="230" fill="none" stroke="#6f441a" stroke-width="16" opacity=".55" filter="url(#blur8)"/><rect x="14" y="13" width="232" height="230" fill="none" stroke="#4a2a10" stroke-width="4" opacity=".7" filter="url(#blur3)"/></g></g>
<rect x="27" y="26" width="206" height="204" fill="none" stroke="#8a5d28" stroke-width="1.6" opacity=".8"/>
${corners(260, 260, 27, '#83551f', 2, 0.62)}`],
	panel: [200, 200, `
<rect x="9" y="11" width="182" height="182" rx="6" fill="#000" opacity=".5" filter="url(#blur3)"/>
<rect x="7" y="7" width="186" height="186" rx="6" fill="url(#brass)"/><rect x="10" y="10" width="180" height="180" rx="4" fill="url(#stone)" filter="url(#grain)"/>
<rect x="16" y="16" width="168" height="168" fill="none" stroke="#b98a45" stroke-width="1.4" opacity=".75"/>
${corners(200, 200, 13, 'url(#brass)', 2.2, 0.55).replaceAll('color="url(#brass)"', 'color="#d9ad5f"')}`],
	button_gold: [160, 88, button('url(#plate)', '#7b5220', '#5d3c14')],
	button_dark: [160, 88, button('url(#ebony)', '#b98a45', 'url(#brass)')],
	button_off: [160, 88, button('#252a36', '#565248', '#454238')],
	slot: [90, 90, `
<rect x="5" y="6" width="80" height="80" rx="9" fill="#000" opacity=".5" filter="url(#blur3)"/>
<rect x="4" y="4" width="82" height="82" rx="9" fill="url(#brass)"/><rect x="6.5" y="6.5" width="77" height="77" rx="7" fill="url(#stone)" filter="url(#grain)"/>
<rect x="10.5" y="10.5" width="69" height="69" rx="4" fill="none" stroke="#b98a45" stroke-width="1" opacity=".6"/>
${[[10.5, 10.5], [79.5, 10.5], [10.5, 79.5], [79.5, 79.5]].map(([x, y]) => `<path d="M${x} ${y - 4} l4 4 l-4 4 l-4 -4 Z" fill="#e7c277"/>`).join('')}`],
	// White, coloured in the game: a line around a chosen slot.
	slot_line: [90, 90, `<rect x="5" y="5" width="80" height="80" rx="8" fill="none" stroke="#fff" stroke-width="7" opacity=".45" filter="url(#blur3)"/><rect x="5" y="5" width="80" height="80" rx="8" fill="none" stroke="#fff" stroke-width="3"/>`],
	bar: [60, 40, `<path d="M12 3 H48 L57 20 L48 37 H12 L3 20 Z" fill="url(#brass)"/><path d="M13.5 6 H46.5 L53.5 20 L46.5 34 H13.5 L6.5 20 Z" fill="#0b0e18"/>`],
	bar_fill: [16, 28, `<rect width="16" height="28" fill="url(#gloss)"/>`],
	glow: [128, 128, `<circle cx="64" cy="64" r="64" fill="url(#soft)"/>`],
	vignette: [180, 320, `<rect width="180" height="320" fill="url(#dark)"/>`],
	medal: [140, 140, `<circle cx="70" cy="73" r="62" fill="#000" opacity=".5" filter="url(#blur3)"/><circle cx="70" cy="70" r="64" fill="url(#brass)"/><circle cx="70" cy="70" r="58" fill="#3b2710"/><circle cx="70" cy="70" r="56" fill="url(#well)"/><circle cx="70" cy="70" r="46" fill="none" stroke="#b98a45" stroke-width="1" opacity=".55"/>
${[...Array(12).keys()].map(i => `<circle cx="70" cy="9" r="1.8" fill="#5d3c14" transform="rotate(${i * 30} 70 70)"/>`).join('')}`],
	divider: [480, 36, `<g fill="none" stroke="url(#line)" stroke-width="2" stroke-linecap="round"><linearGradient id="line" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="480" y2="0"><stop offset="0" stop-color="#d9ad5f" stop-opacity="0"/><stop offset=".25" stop-color="#d9ad5f"/><stop offset=".75" stop-color="#d9ad5f"/><stop offset="1" stop-color="#d9ad5f" stop-opacity="0"/></linearGradient>
${[1, -1].map(k => `<g transform="translate(240 18) scale(${k} 1)"><path d="M22 0 C36 -14 58 -12 56 -1 C54 7 43 5 45 -2"/><path d="M22 0 C36 14 58 12 70 2 C78 -4 92 0 230 0"/></g>`).join('')}</g><path d="M240 5 L253 18 L240 31 L227 18 Z" fill="url(#brass)"/><path d="M240 11 L247 18 L240 25 L233 18 Z" fill="#1a2135"/>`],
	candle: [100, 150, `<radialGradient id="halo"><stop offset="0" stop-color="#ffb35a" stop-opacity=".6"/><stop offset="1" stop-color="#ff8a2a" stop-opacity="0"/></radialGradient><circle cx="50" cy="50" r="50" fill="url(#halo)"/><g transform="translate(30 26)"><path d="M20 8 C28 20 27 32 20 34 C13 32 12 20 20 8" fill="#ffb648"/><path d="M20 18 C24 25 24 32 20 33 C16 32 16 25 20 18" fill="#fff3c4"/><rect x="19" y="32" width="2" height="7" fill="#3a2513"/>
<linearGradient id="wax"><stop offset="0" stop-color="#b99a6c"/><stop offset=".4" stop-color="#f7e8c6"/><stop offset="1" stop-color="#a98957"/></linearGradient><path d="M12 40 Q20 36 28 40 V104 Q20 109 12 104 Z" fill="url(#wax)"/><path d="M12 40 Q14 58 15.5 56 Q17 44 20 43 Q24 52 25.5 49 Q27 44 28 40 Q20 36 12 40" fill="#fff6dd"/></g>`],
	logo: [680, 236, `<g stroke-linecap="round">${[1, -1].map(k => `<g transform="translate(340 104) scale(${k} 1) rotate(-32)"><path d="M-150 0 L128 0" stroke="#000" stroke-width="12" opacity=".5" filter="url(#blur3)"/><path d="M-150 0 L-88 0" stroke="#4b2a14" stroke-width="13"/><path d="M-90 0 L130 0" stroke="#7a4a24" stroke-width="7"/><path d="M-90 -1.5 L130 -1" stroke="#b67c45" stroke-width="2"/><path d="M-90 -7 V7 M-98 -7 V7 M-146 -7 V7" stroke="url(#brass)" stroke-width="4"/><circle cx="134" cy="0" r="26" fill="url(#soft)"/><path d="M134 -13 L137 -3 L147 0 L137 3 L134 13 L131 3 L121 0 L131 -3 Z" fill="#fff6d8"/></g>`).join("")}</g>
<g font-family="Logo" font-size="78" text-anchor="middle"><g fill="#0a0d18" stroke="#0a0d18" stroke-width="14" stroke-linejoin="round" opacity=".85"><text x="340" y="103">Wizard</text><text x="340" y="184">Duels</text></g><g fill="url(#plate)" stroke="#5d3c14" stroke-width="1.5"><text x="340" y="103">Wizard</text><text x="340" y="184">Duels</text></g></g><g transform="translate(100 198)">DIVIDER</g>`],
};

art.logo[2] = art.logo[2].replace('DIVIDER', art.divider[2]);
const font = require('fs').readFileSync(require('path').join(__dirname, 'CinzelDecorative.ttf')).toString('base64');

(async () => {
	const browser = await chromium.launch();
	const page = await browser.newPage({ deviceScaleFactor: 2 });
	for (const [name, [w, h, body]] of Object.entries(art)) {
		await page.setViewportSize({ width: w, height: h });
		await page.setContent(`<style>@font-face{font-family:Logo;src:url(data:font/ttf;base64,${font})}</style><body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" style="display:block">${defs}${body}</svg>`);
		await page.evaluate(() => document.fonts.ready);
		await page.screenshot({ path: `${out}/${name}.png`, omitBackground: true });
	}
	await browser.close();
})();
