// LunarisOT NPC looks audit, the browser side (game content chat, 2026-10-05; report deploy/NPC-LOOKS-AUDIT.md). The
// same method as look-match.js, extended by the audit: the green name's rows left out of every comparison, the
// standing pose besides the walk frames, four directions, a per-part colour check, and a cache emptied per NPC (a
// shared cache grows to hundreds of MB over 1,000 NPCs).
//
// How to run (browser pane):
//   1. Open https://outfit-images.ots.me/latest/outfit.php?id=128 (renders must be same-origin to read their pixels).
//   2. Paste this file into javascript_tool once: it defines window.LA.
//   3. TibiaWiki from the same tab (its API allows origin=*): await LA.q('action=query&list=categorymembers&...').
//      An NPC's sprite: the page in Category:NPCs (match names case-insensitively; "Willow" is "Willow (NPC)"), then
//      File:<page>.gif via prop=imageinfo (prop=pageimages skips GIFs). Read the page's gender for people.
//   4. Per NPC: LA.cache = new Map(); const W = await LA.loadWiki(url);
//        await LA.quick(W, look)          -> { s, diff }: our look as is (walk frames). Exact: s >= 0.95 and diff <= 5.
//        await LA.quickStill(W, look)     -> the same on the standing pose (many TibiaWiki NPC sprites stand still).
//        await LA.parts(W, look)          -> each paintable part: best colour, its error, our colour's error, pixels.
//        await LA.search(W, cands)        -> best { id, a, d, fi, dx, dy, s } over candidates { id, a, d } (walk).
//        await LA.fit(W, best, dflt)      -> colours for that outfit (walk); dflt = colours kept where a part is unclear.
//        await LA.fitStill(W, look, d)    -> addons and colours on the standing pose.
//      A look = { id, a, h, b, l, f, d } (look type, addons, head, body, legs, feet, direction 1-4; 3 = south).
//   5. Change a part only when its colour fits with an error <= 5 over >= 10 pixels; write the list with
//      tools/npc-audit/npc-looks-apply.php, regenerate deploy/tests/looks2_npcs.lua with
//      tools/npc-audit/npc-looks-test.php, restart, run it.
//   Long loops: start them without await, keep results in window.LA.res, poll (a javascript_tool call stops after
//   45 s). Return compact text only. The browser blocks https pages from calling 127.0.0.1: lists go in by paste.
//   Be gentle with outfit-images.ots.me: one request at a time.
(() => {
	const LA = {};
	LA.pal = (color) => {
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
	LA.q = async (params) => (await (await fetch('https://tibia.fandom.com/api.php?format=json&origin=*&' + params, { referrerPolicy: 'no-referrer' })).json());
	const qs = (o) => `id=${o.id}&addons=${o.a ?? 0}&head=${o.h ?? 0}&body=${o.b ?? 0}&legs=${o.l ?? 0}&feet=${o.f ?? 0}`;
	LA.AN = (o) => `https://outfit-images.ots.me/latest_walk/animoutfit.php?${qs(o)}&mount=0&direction=${o.d ?? 3}`;
	LA.ST = (o) => `https://outfit-images.ots.me/latest/outfit.php?${qs(o)}&direction=${o.d ?? 3}`;
	LA.cache = new Map();
	LA.requests = 0;
	LA.decode = async (buf, type, all) => {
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
		dec.close();
		return out;
	};
	// all walk frames of a look
	LA.frames = async (u) => {
		if (!LA.cache.has(u)) {
			const r = await fetch(u);
			if (!r.ok) throw new Error('render ' + r.status);
			LA.cache.set(u, await LA.decode(await r.arrayBuffer(), 'image/gif', true));
			LA.requests++;
		}
		return LA.cache.get(u);
	};
	// the standing pose (one frame)
	LA.still = async (u) => {
		if (!LA.cache.has(u)) {
			const r = await fetch(u);
			if (!r.ok) throw new Error('render ' + r.status);
			LA.cache.set(u, await LA.decode(await r.arrayBuffer(), r.headers.get('content-type') || 'image/png', false));
			LA.requests++;
		}
		return LA.cache.get(u);
	};
	// TibiaWiki's sprite: first frame, the green name and its black outline removed; tb = the first row below the name
	LA.loadWiki = async (url) => {
		const u = url + (url.includes('?') ? '&' : '?') + 'format=original';
		const r = await fetch(u, { referrerPolicy: 'no-referrer', cache: 'no-store' });
		if (!r.ok) throw new Error('wiki ' + r.status);
		const d = (await LA.decode(await r.arrayBuffer(), r.headers.get('content-type'), false))[0];
		const W = d.width, H = Math.min(40, d.height), D = d.data;
		const green = new Uint8Array(W * H);
		let tb = 0;
		for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
			const o = (y * W + x) * 4;
			if (D[o + 3] > 128 && D[o + 1] > 120 && D[o] < 90 && D[o + 2] < 90) { green[y * W + x] = 1; tb = Math.max(tb, y + 3); }
		}
		for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
			const o = (y * W + x) * 4;
			if (D[o + 3] < 128) continue;
			if (green[y * W + x]) { D[o + 3] = 0; continue; }
			if (D[o] < 40 && D[o + 1] < 40 && D[o + 2] < 40) {
				let near = false;
				for (let j = -2; j <= 2 && !near; j++) for (let i = -2; i <= 2; i++) {
					const yy = y + j, xx = x + i;
					if (yy >= 0 && yy < H && xx >= 0 && xx < W && green[yy * W + xx]) { near = true; break; }
				}
				if (near) D[o + 3] = 0;
			}
		}
		return { img: d, tb };
	};
	const pts = (img, minY = 0) => {
		const p = [];
		for (let y = minY; y < img.height; y++) for (let x = 0; x < img.width; x++) if (img.data[(y * img.width + x) * 4 + 3] > 128) p.push([x, y]);
		return p;
	};
	// best offset (render = wiki + d); the overlap counts only wiki rows >= tb
	LA.align = (Wi, tb, R) => {
		const wp = pts(Wi, tb), rp = pts(R);
		if (!wp.length || !rp.length) return { s: 0 };
		const mean = (p, k) => p.reduce((a, q) => a + q[k], 0) / p.length;
		const bx = Math.round(mean(rp, 0) - mean(wp, 0)), by = Math.round(mean(rp, 1) - mean(wp, 1));
		const ws = new Set(wp.map((q) => q[0] * 1000 + q[1]));
		let best = { s: -1 };
		for (let dy = by - 8; dy <= by + 8; dy++) for (let dx = bx - 8; dx <= bx + 8; dx++) {
			let m = 0, r = 0;
			for (const [x, y] of rp) {
				const wy = y - dy;
				if (wy < tb) continue;
				r++;
				if (ws.has((x - dx) * 1000 + wy)) m++;
			}
			const s = m / (wp.length + r - m);
			if (s > best.s) best = { dx, dy, s };
		}
		return best;
	};
	// mean colour difference over the pixels both images cover
	LA.diff = (Wi, tb, R, dx, dy) => {
		let e = 0, n = 0;
		for (let y = 0; y < R.height; y++) for (let x = 0; x < R.width; x++) {
			const o = (y * R.width + x) * 4;
			if (R.data[o + 3] < 128) continue;
			const wx = x - dx, wy = y - dy;
			if (wy < tb || wx < 0 || wy < 0 || wx >= Wi.width || wy >= Wi.height) continue;
			const w = (wy * Wi.width + wx) * 4;
			if (Wi.data[w + 3] < 128) continue;
			e += Math.abs(R.data[o] - Wi.data[w]) + Math.abs(R.data[o + 1] - Wi.data[w + 1]) + Math.abs(R.data[o + 2] - Wi.data[w + 2]);
			n++;
		}
		return n ? e / n / 3 : 99;
	};
	LA.quick = async (W, look) => {
		const fr = await LA.frames(LA.AN(look));
		let best = { s: -1 };
		fr.forEach((F, fi) => { const al = LA.align(W.img, W.tb, F); if (al.s > best.s) best = { ...al, fi }; });
		best.diff = LA.diff(W.img, W.tb, fr[best.fi], best.dx, best.dy);
		return best;
	};
	LA.quickStill = async (W, look) => {
		const F = (await LA.still(LA.ST(look)))[0];
		const al = LA.align(W.img, W.tb, F);
		return { ...al, diff: LA.diff(W.img, W.tb, F, al.dx, al.dy) };
	};
	// the sprite's pixels of one paintable part (k = h, b, l, f) for a base frame
	const partPixels = (W, base, t, al) => {
		const Wi = W.img, px = [];
		for (let i = 0; i < 4096; i++) {
			const o = i * 4;
			if (base[o + 3] < 128) continue;
			if (Math.abs(t[o] - base[o]) + Math.abs(t[o + 1] - base[o + 1]) + Math.abs(t[o + 2] - base[o + 2]) <= 60) continue;
			const x = (i % 64) - al.dx, y = Math.floor(i / 64) - al.dy;
			if (y < W.tb || x < 0 || y < 0 || x >= Wi.width || y >= Wi.height) continue;
			const w = (y * Wi.width + x) * 4;
			if (Wi.data[w + 3] < 128) continue;
			px.push([base[o], base[o + 1], base[o + 2], Wi.data[w], Wi.data[w + 1], Wi.data[w + 2]]);
		}
		return px;
	};
	const errOf = (px, c) => {
		const p = LA.pal(c);
		let e = 0;
		for (const q of px) for (let ch = 0; ch < 3; ch++) e += Math.abs(Math.floor((q[ch] * p[ch]) / 255) - q[3 + ch]);
		return e / px.length / 3;
	};
	const bestColour = (px) => {
		let bc = 0, be = 1e9;
		for (let c = 0; c < 133; c++) { const e = errOf(px, c); if (e < be) { be = e; bc = c; } }
		return [bc, be];
	};
	// per part: { best, bestErr, cur, curErr, px } on the walk frame our look matches best (null: too few pixels)
	LA.parts = async (W, look) => {
		const q = await LA.quick(W, look);
		const base = (await LA.frames(LA.AN({ id: look.id, a: look.a, d: look.d })))[q.fi].data;
		const out = {};
		for (const k of ['h', 'b', 'l', 'f']) {
			const t = (await LA.frames(LA.AN({ id: look.id, a: look.a, d: look.d, [k]: 114 })))[q.fi].data;
			const px = partPixels(W, base, t, q);
			if (px.length < 6) { out[k] = null; continue; }
			const [bc, be] = bestColour(px);
			out[k] = { best: bc, bestErr: +be.toFixed(1), cur: look[k], curErr: +errOf(px, look[k]).toFixed(1), px: px.length };
		}
		return { q, out };
	};
	LA.search = async (W, cands) => {
		let best = { s: -1 };
		for (const c of cands) {
			let fr;
			try { fr = await LA.frames(LA.AN(c)); } catch (e) { continue; }
			fr.forEach((F, fi) => { const al = LA.align(W.img, W.tb, F); if (al.s > best.s + 0.002) best = { ...c, ...al, fi }; });
		}
		return best;
	};
	// colours for the outfit `best` found on the walk frames; a part changes only with error <= 5 over >= 10 pixels
	LA.fit = async (W, best, dflt) => {
		const at = (fr) => fr[best.fi].data;
		const base = at(await LA.frames(LA.AN({ id: best.id, a: best.a, d: best.d })));
		const pick = { ...dflt }, err = {};
		for (const k of ['h', 'b', 'l', 'f']) {
			const t = at(await LA.frames(LA.AN({ id: best.id, a: best.a, d: best.d, [k]: 114 })));
			const px = partPixels(W, base, t, best);
			if (px.length < 6) { err[k] = null; continue; }
			const [bc, be] = bestColour(px);
			err[k] = [+be.toFixed(1), px.length];
			if (be <= 5 && px.length >= 10) pick[k] = bc;
		}
		const look = { id: best.id, a: best.a, d: best.d, ...pick };
		const q = await LA.quick(W, look);
		return { look, err, s: +q.s.toFixed(3), diff: +q.diff.toFixed(1) };
	};
	// addons and colours on the standing pose, direction d
	LA.fitStill = async (W, look, d = 3) => {
		let best = { s: -1 };
		for (const a of [look.a ?? 0, 0, 1, 2, 3].filter((v, i, x) => x.indexOf(v) === i)) {
			const F = (await LA.still(LA.ST({ id: look.id, a, d })))[0];
			const al = LA.align(W.img, W.tb, F);
			if (al.s > best.s + 0.002) best = { ...al, a };
		}
		const base = (await LA.still(LA.ST({ id: look.id, a: best.a, d })))[0].data;
		const pick = { h: look.h ?? 0, b: look.b ?? 0, l: look.l ?? 0, f: look.f ?? 0 }, err = {};
		for (const k of ['h', 'b', 'l', 'f']) {
			const t = (await LA.still(LA.ST({ id: look.id, a: best.a, d, [k]: 114 })))[0].data;
			const px = partPixels(W, base, t, best);
			if (px.length < 6) { err[k] = null; continue; }
			const [bc, be] = bestColour(px);
			err[k] = [+be.toFixed(1), px.length];
			if (be <= 5 && px.length >= 10) pick[k] = bc;
		}
		const res = { id: look.id, a: best.a, d, ...pick };
		const q = await LA.quickStill(W, res);
		return { look: res, err, s: +q.s.toFixed(3), diff: +q.diff.toFixed(1) };
	};
	// the player outfits (server/data/XML/outfits.xml), for searching a person's outfit type by TibiaWiki gender
	LA.OUTFITS_F = [136,137,138,139,140,141,142,147,148,149,150,155,156,157,158,252,269,270,279,288,324,329,336,366,431,433,464,466,471,513,514,542,575,578,618,620,632,635,636,664,666,683,694,696,698,724,732,745,749,759,845,852,874,885,900,909,929,956,958,963,965,967,969,971,973,975,1020,1024,1043,1050,1057,1070,1095,1103,1128,1147,1162,1174,1187,1203,1205,1207,1211,1244,1246,1252,1271,1280,1283,1289,1293,1323,1332,1339,1372,1383,1385,1387,1416,1437,1445,1450,1456,1461,1490,1501,1569,1576,1582,1598,1613,1619,1663,1676,1681,1714,1723,1726,1746,1775,1777,1808,1832,1825,1838,1861];
	LA.OUTFITS_M = [128,129,130,131,132,133,134,143,144,145,146,151,152,153,154,251,268,273,278,289,325,328,335,367,430,432,463,465,472,512,516,541,574,577,610,619,633,634,637,665,667,684,695,697,699,725,733,746,750,760,846,853,873,884,899,908,931,955,957,962,964,966,968,970,972,974,1021,1023,1042,1051,1056,1069,1094,1102,1127,1146,1161,1173,1186,1202,1204,1206,1210,1243,1245,1251,1270,1279,1282,1288,1292,1322,1331,1338,1371,1382,1384,1386,1415,1436,1444,1449,1457,1460,1489,1500,1568,1575,1581,1597,1612,1618,1662,1675,1680,1713,1722,1725,1745,1774,1776,1809,1831,1824,1837,1860];
	LA.res = {};
	window.LA = LA;
	return 'LA ready';
})();
