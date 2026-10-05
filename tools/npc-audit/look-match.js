// LunarisOT look matcher (game content chat, 2026-10-04): matches an NPC's TibiaWiki sprite pixel by pixel to an
// outfit (look type, direction, walk frame, addons) and each coloured part (head, body, legs, feet) to the 133 outfit
// palette colours. Owner rule 2026-10-04: every look we cannot verify is researched to the most accurate version.
//
// How to run (browser pane):
//   1. Open https://outfit-images.ots.me/latest/outfit.php?id=128 (the renders must be same-origin to read pixels).
//   2. Paste this file into javascript_tool once (it defines window.lookMatch / window.lookScan).
//   3. TibiaWiki's file URL: on a tibia.fandom.com tab, fetch
//      /api.php?action=query&format=json&prop=imageinfo&iiprop=url&titles=File:<Name>.gif
//      (name clashes have their own page and file: "Willow (NPC)"; check the page's gender too).
//   4. await lookMatch(fileUrl, [currentLookType], { dirs: [3] })
//      -> { id, a (addons), d, fi (walk frame), s (overlap 0..1), fit: { h, b, l, f: "colour:error ..." }, finalColourDiff }
//      An exact match: s about 1 and every part's best colour with an error near 1-2 (GIF noise), the next colour
//      10+ away. A low s: wrong outfit -> await lookScan(fileUrl, [all looktypes of the gender from
//      data/XML/outfits.xml], [3]) (the long runs: start without await and poll a window variable; a call times out
//      after 45 s), then lookMatch on the best ids.
//
// Traps found: static.wikia answers 404 to other sites' referrers (fetch with referrerPolicy 'no-referrer') and a
// placeholder without &format=original; the green name drawn over the sprite can hide parts (Narai's feather tips,
// Scott's long feather): only those pixels differ; idle animations (Rafzan lifting his hat) are not in the walk
// renders; direction 0 renders blank (use 1-4); with addons the renderer may colour a few hat pixels that the real
// client leaves plain (look at the samples before doubting the colour).
(() => {
	const pal = (color) => {
		const HS = 19, SI = 7;
		if (color >= HS * SI) color = 0;
		let l1 = 0, l2 = 0, l3 = 0;
		if (color % HS != 0) {
			l1 = (color % HS) / 18; l2 = 1; l3 = 1;
			switch (Math.floor(color / HS)) {
				case 0: l2 = 0.25; l3 = 1; break;
				case 1: l2 = 0.25; l3 = 0.75; break;
				case 2: l2 = 0.5; l3 = 0.75; break;
				case 3: l2 = 0.667; l3 = 0.75; break;
				case 4: l2 = 1; l3 = 1; break;
				case 5: l2 = 1; l3 = 0.75; break;
				case 6: l2 = 1; l3 = 0.5; break;
			}
		} else {
			l3 = 1 - color / HS / SI;
		}
		if (l3 == 0) return [0, 0, 0];
		if (l2 == 0) { const v = Math.floor(l3 * 255); return [v, v, v]; }
		let r = 0, g = 0, b = 0;
		if (l1 < 1 / 6) { r = l3; b = l3 * (1 - l2); g = b + (l3 - b) * 6 * l1; }
		else if (l1 < 2 / 6) { g = l3; b = l3 * (1 - l2); r = g - (l3 - b) * (6 * l1 - 1); }
		else if (l1 < 3 / 6) { g = l3; r = l3 * (1 - l2); b = r + (l3 - r) * (6 * l1 - 2); }
		else if (l1 < 4 / 6) { b = l3; r = l3 * (1 - l2); g = b - (l3 - r) * (6 * l1 - 3); }
		else if (l1 < 5 / 6) { b = l3; g = l3 * (1 - l2); r = g + (l3 - g) * (6 * l1 - 4); }
		else { r = l3; g = l3 * (1 - l2); b = r - (l3 - g) * (6 * l1 - 5); }
		return [Math.floor(r * 255), Math.floor(g * 255), Math.floor(b * 255)];
	};

	const render = (o) => `https://outfit-images.ots.me/latest_walk/animoutfit.php?id=${o.id}&addons=${o.a ?? 0}&head=${o.h ?? 0}&body=${o.b ?? 0}&legs=${o.l ?? 0}&feet=${o.f ?? 0}&mount=0&direction=${o.d ?? 3}`;

	const cache = new Map();
	const decode = async (buf, type, all) => {
		const dec = new ImageDecoder({ data: buf, type });
		await dec.tracks.ready;
		const n = all ? dec.tracks.selectedTrack.frameCount : 1;
		const out = [];
		for (let i = 0; i < n; i++) {
			const { image } = await dec.decode({ frameIndex: i });
			const c = new OffscreenCanvas(image.displayWidth, image.displayHeight);
			const x = c.getContext('2d');
			x.drawImage(image, 0, 0);
			image.close();
			out.push(x.getImageData(0, 0, c.width, c.height));
		}
		return out;
	};
	const frames = async (u) => {
		if (!cache.has(u)) cache.set(u, await decode(await (await fetch(u)).arrayBuffer(), 'image/gif', true));
		return cache.get(u);
	};

	// TibiaWiki's first frame without the green name and its black outline (top 34 rows only)
	const loadWiki = async (url) => {
		if (!url.includes('format=original')) url += (url.includes('?') ? '&' : '?') + 'format=original';
		const r = await fetch(url, { referrerPolicy: 'no-referrer', cache: 'no-store' });
		if (!r.ok) throw new Error('TibiaWiki ' + r.status);
		const d = (await decode(await r.arrayBuffer(), r.headers.get('content-type'), false))[0];
		const W = d.width, H = Math.min(34, d.height), D = d.data;
		const green = new Uint8Array(W * H);
		for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
			const o = (y * W + x) * 4;
			if (D[o + 3] > 128 && D[o + 1] > 120 && D[o] < 90 && D[o + 2] < 90) green[y * W + x] = 1;
		}
		const kill = [];
		for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
			const o = (y * W + x) * 4;
			if (D[o + 3] < 128) continue;
			if (green[y * W + x]) { kill.push(o); continue; }
			if (D[o] < 40 && D[o + 1] < 40 && D[o + 2] < 40) {
				let near = false;
				for (let j = -2; j <= 2 && !near; j++) for (let i = -2; i <= 2; i++) {
					const yy = y + j, xx = x + i;
					if (yy >= 0 && yy < H && xx >= 0 && xx < W && green[yy * W + xx]) { near = true; break; }
				}
				if (near) kill.push(o);
			}
		}
		for (const o of kill) D[o + 3] = 0;
		return d;
	};

	const opaque = (img) => {
		const pts = [];
		for (let y = 0; y < img.height; y++) for (let x = 0; x < img.width; x++) if (img.data[(y * img.width + x) * 4 + 3] > 128) pts.push([x, y]);
		return pts;
	};
	// offset (render = wiki + d) with the best intersection over union, searched around the centroids
	const align = (Wi, Ri) => {
		const wp = opaque(Wi), rp = opaque(Ri);
		if (!wp.length || !rp.length) return { s: 0 };
		const mean = (p, k) => p.reduce((a, q) => a + q[k], 0) / p.length;
		const bx = Math.round(mean(rp, 0) - mean(wp, 0)), by = Math.round(mean(rp, 1) - mean(wp, 1));
		const ws = new Set(wp.map((q) => q[0] + ',' + q[1]));
		let best = { s: -1 };
		for (let dy = by - 5; dy <= by + 5; dy++) for (let dx = bx - 5; dx <= bx + 5; dx++) {
			let m = 0;
			for (const [x, y] of rp) if (ws.has(x - dx + ',' + (y - dy))) m++;
			const s = m / (wp.length + rp.length - m);
			if (s > best.s) best = { dx, dy, s };
		}
		return best;
	};

	const scan = async (wikiUrl, ids, addons = [0, 1, 2, 3], dirs = [3]) => {
		const Wi = await loadWiki(wikiUrl);
		const res = [];
		for (const id of ids) for (const a of addons) for (const d of dirs) {
			let fr;
			try { fr = await frames(render({ id, a, d })); } catch (e) { continue; }
			let best = { s: -1 };
			fr.forEach((F, fi) => { const r = align(Wi, F); if (r.s > best.s) best = { id, a, d, fi, ...r }; });
			res.push(best);
		}
		return res.sort((x, y) => y.s - x.s);
	};

	const match = async (wikiUrl, ids, opt = {}) => {
		const Wi = await loadWiki(wikiUrl);
		const best = (await scan(wikiUrl, ids, opt.addons ?? [0, 1, 2, 3], opt.dirs ?? [1, 2, 3, 4]))[0];
		const at = (fr) => fr[best.fi].data;
		const base = at(await frames(render(best)));
		const fit = {};
		const pick = {};
		for (const k of ['h', 'b', 'l', 'f']) {
			// the part's pixels: those that change when only this part is dark grey (114)
			const t = at(await frames(render({ ...best, [k]: 114 })));
			const px = [];
			for (let i = 0; i < 4096; i++) {
				const o = i * 4;
				if (base[o + 3] < 128) continue;
				if (Math.abs(t[o] - base[o]) + Math.abs(t[o + 1] - base[o + 1]) + Math.abs(t[o + 2] - base[o + 2]) <= 60) continue;
				const x = (i % 64) - best.dx, y = Math.floor(i / 64) - best.dy;
				if (x < 0 || y < 0 || x >= Wi.width || y >= Wi.height) continue;
				const w = (y * Wi.width + x) * 4;
				if (Wi.data[w + 3] < 128) continue;
				px.push([base[o], base[o + 1], base[o + 2], Wi.data[w], Wi.data[w + 1], Wi.data[w + 2]]);
			}
			// colour 0 renders the part white, so the render's pixel times the palette colour is the coloured pixel
			const sc = [];
			for (let c = 0; c < 133; c++) {
				const p = pal(c);
				let e = 0;
				for (const q of px) for (let ch = 0; ch < 3; ch++) e += Math.abs(Math.floor((q[ch] * p[ch]) / 255) - q[3 + ch]);
				sc.push([c, px.length ? +(e / px.length / 3).toFixed(1) : null]);
			}
			sc.sort((x, y) => x[1] - y[1]);
			pick[k] = sc[0][0];
			fit[k] = { n: px.length, top: sc.slice(0, 4).map((z) => z.join(':')).join(' ') };
		}
		const fin = at(await frames(render({ ...best, ...pick })));
		let e = 0, n = 0;
		for (let i = 0; i < 4096; i++) {
			const o = i * 4;
			if (fin[o + 3] < 128) continue;
			const x = (i % 64) - best.dx, y = Math.floor(i / 64) - best.dy;
			if (x < 0 || y < 0 || x >= Wi.width || y >= Wi.height) continue;
			const w = (y * Wi.width + x) * 4;
			if (Wi.data[w + 3] < 128) continue;
			e += Math.abs(fin[o] - Wi.data[w]) + Math.abs(fin[o + 1] - Wi.data[w + 1]) + Math.abs(fin[o + 2] - Wi.data[w + 2]);
			n++;
		}
		return { ...best, s: +best.s.toFixed(4), fit, look: { lookType: best.id, lookHead: pick.h, lookBody: pick.b, lookLegs: pick.l, lookFeet: pick.f, lookAddons: best.a }, finalColourDiff: n ? +(e / n / 3).toFixed(2) : null };
	};

	window.lookPalette = pal;
	window.lookScan = scan;
	window.lookMatch = match;
	return 'lookMatch ready';
})();
