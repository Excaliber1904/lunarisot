# Login background and wordmark for the Lunaris Client: research (2026-10-03)

Gathered in the Helper 2 chat for the chat that makes the new login art (D52, prompt
`deploy/WHEEL-AND-LOGIN-ART-PROMPT.md`). It was read-only research: no art was made and nothing was downloaded.

## 1. How the website's art is made (reuse it)

`tools\moonart\render.ps1 [-Only all|moon|scene|land|brand] [-Seed 1212] [-Quality 82]`.

**The pipeline**
- PHP scripts (`tools\php\php.exe` with GD) write **SVG** as text, using a seeded random generator.
- Headless Edge draws the SVG to PNG (`--headless=new --force-device-scale-factor=1 --default-background-color=00000000 --window-size=2560,1440 --virtual-time-budget=4000 --screenshot`).
- GD saves the PNG as WebP or PNG.
- No outside code or downloads.

**Outputs**

| Script | Makes |
|---|---|
| `moon.php` | the moon at 512, 256, 128, 96, 64 and 32 px (a 768 px master, disc radius 330) |
| `scene.php` | stars, the Milky Way, clouds and the moon's fog |
| `land.php` | the 2560x1440 landscape (`land.webp`): mountains, lake, castle with our banner, waterfall, pines, fireflies |
| `brand.php` | favicons and the home-screen icon |
| `share.html` | the 1200x630 share picture |

**Techniques worth reusing (`land.php`, `scene.php`)**
- **Mountains:** concave slopes, a shaded face away from the moon, hatching, snow lines and moonlit rims.
- **Fog:** gradient ellipses broken into wisps by a noise displacement filter (`wisp`). The moon fog adds thin bands and small clouds.
- **Clouds:** puffs drawn twice, once in moonlight and once offset in shade, which gives a silver lining. A turbulence filter softens the edges.
- **Moonlit edges everywhere:**
  - `litForest` (a light copy shifted toward the moon behind dark trees);
  - `rim` (strokes only where an edge faces the moon);
  - `softglow`.
- **Castle:** round towers with cone roofs, a keep, lit windows (the `lightglow` filter) and **our banner** (navy, gold edge, our full moon).
- **Fireflies:** radial halos, #f4ffc2 to #d8ff7a.
- **The moon** (`moon.php`): real seas, about 3,200 craters, Tycho and Copernicus with rays, lit from the upper left.

**Owner's look decisions (D49):**
- Gold frames with crescent caps.
- Marcellus SC titles; Uncial Antiqua only in the logo.
- The new moon everywhere.
- Our own drawn scene.
- The owner liked:
  - the moon's fog and clouds;
  - the castle banner;
  - natural mountains;
  - softened snow;
  - fireflies.

**Palette (`website\templates\tibiacom\lunaris.css` 35-76)**

| Colour | Values |
|---|---|
| Night | #070b1d |
| Indigo | #152049, #24346f, #31458c |
| Gold | #d9b45a, #f0d68a, #a8822e |
| Rules | #d4b062 |
| Cream | #f6ecd0 |
| Silver | #c9d3e3 |

The sky gradient is #03050f, #070b22, #0d1336, #191a4c, #261f5c and #1d1a4a.

## 2. How the client shows the background

**The widget**
- `modules\client_background\background.otui`: `image-source: /images/background`, `image-smooth: true`, `image-fixed-ratio: true`. The picture **covers** the window and is cropped evenly on each side.
- **PNG only.** No JPEG or WebP.
- Keep each side at 4,096 px or less, or the GPU may refuse it and draw nothing.
- **Particles** drift over it (the particle part of `deploy\ltc\fixes\login-screen-look.diff`). They can be retuned to fireflies or pale mist.

**Sizes**
- **PC:**
  - The smallest window is 1020x644 and the first start is maximized. The UI is not scaled on PC.
  - The login box is 380x216 in the middle. The logo widget (520x144) sits above it.
  - Three bottom panels total 1000x128, 22 px from the bottom, with a 1000x32 top bar.
- **Phones:** landscape only, HUD scale 1.5x by default. A 2400x1080 phone lays out like a 1600x720 window.

**Where the UI covers a 2560x1440 picture** (image pixels):

| Window | Visible part | Logo | Login box | Bottom panels |
|---|---|---|---|---|
| 1020x644 (smallest) | x 140-2420 | x 699-1861, y 148-470 | x 855-1705, y 479-961 | x 162-2398, y 1105-1391 |
| 1280x800 | x 128-2432 | x 812-1748, y 259-518 | x 938-1622, y 526-914 | x 380-2180, y 1170+ |
| 1920x1009 (FHD maximized) | y 47-1393 | x 933-1627, y 379-571 | x 1027-1533, y 576-864 | x 613-1947, y 1193+ |
| 2560x1369 (QHD maximized) | y 36-1404 | x 1020-1540, y 464-608 | x 1090-1470, y 612-828 | x 780-1780, y 1254+ |
| Phone 2400x1080 at 1.5x | y 144-1296 | x 864-1696, y 310-541 | x 976-1584, y 547-893 | x 480-2080, y 1056-1261 |

- **The top bar:** y < 95 on PC, y 150-202 on phones.
- **4:3 tablets** show only x 320-2240.
- **Safe bands for the key figures:** **x 170-680 (left) and x 1880-2400 (right), y 230-1040.**
- **The centre** (x 700-1860, y 150-960) stays calm. It sits under the logo and the login box.

**File size**
- Today: `background.png` 647 KB, `logo.png` 61 KB.
- Android reads all of `data.zip` (136 / 228 MB) into memory at start, so every MB counts.
- Aim for **2560x1440, 24-bit PNG without alpha, 3 MB or less**. Painterly AI art may reach 5-8 MB; if so, try 2304x1296.

**Brightness**
- **Today's art is too dark:** mean brightness 10.2%, and 36.7% of pixels under 6%.
- The website's share picture: 18.6% mean, 20.9% under 6%.
- **Targets for "dark but not too dark":**
  - mean 18-24%;
  - under 15% of pixels below 6%;
  - 3-8% of pixels above 60% (moon, rims, spells, windows);
  - the darkest tones near #0b0e2a, never large areas of pure black;
  - midtones in the website's indigos (#1b1f56 to #4c529e);
  - far things lighter and bluer.

## 3. A layout that works at every size (2560x1440)

| Element | Where | Why |
|---|---|---|
| Big moon | centre about (2100, 470), radius 260-300 | visible at every size, clear of the logo and of the phones' top crop |
| Werewolf | x 1880-2400, y 300-1040, head about (2120, 560) in front of the moon | a backlit silhouette with a silver rim and red eyes |
| Four heroes | x 170-680, y 300-1050, faces at y 380-720, staggered in depth (knight in front) | facing right into the moonlight, so their faces are lit |
| Castle, close | x 0-1100, top at y 150-460, keep about x 800-1000 | behind the heroes; the left towers always show, the keep shows above the logo on big screens |
| Centre | x 700-1860, y 150-960 | mist, a road or bridge to the castle gate, far mountains, a soft navy veil behind the wordmark |
| Ground | y > 1050 | rocks and mist; pines, ferns and fireflies in the outer corners |
| Sky | y < 200 | stars and high clouds |

**Light**
- Cool moonlight from the upper right: it lights the heroes from the front and the werewolf from behind.
- Warm torches and windows behind the heroes.
- Spell light on faces:
  - sorcerer: violet-blue energy and orange fire;
  - druid: icy blue and green;
  - paladin: golden white.

## 4. The figures (recognisable without copying any sprite)

**Werewolf** (the game's creature; our own sprite is `website\images\monsters\werewolf.gif`, to look at only):
- hunched, low and long-armed;
- charcoal fur on head, shoulders, back and legs, with patches of bare tan skin on arms and chest;
- long dark claws and red eyes;
- a fanged mouth stained red;
- a bushy grey tail.

Our Full Moon event (the 12th-15th) and Feroxa, the lycanthrope boss, fit the theme.

**The four heroes** (the classic outfits; the colours are free):

| Vocation | Look | Fights with |
|---|---|---|
| Knight | armour over a coloured tunic, a crested helmet, a sword and a shield | melee |
| Paladin | the hunter look: a hood or a cap with tall white feathers, a crossbow | distance and holy magic |
| Sorcerer | the mage look: a robe and a tall pointed hat (a wide brim and long beard on the male, a gold circlet on the female), a staff with a glowing orb | energy, fire and death |
| Druid | a robe with an animal-pelt hood that keeps the beast's head, a staff | ice, earth and healing |

Put our full-moon emblem on the knight's shield and the castle banner.

## 5. "Tibia client art" style (traits only, never copied)

**Login screens**
- Painterly digital illustrations, not photo-real, with slightly stylised heroes and expressive faces.
- A party of vocations in action against a big creature.
- Strong warm against cool light (fire and spells against blue-violet night), with spells as light sources.
- Backlit silhouettes with rim light.
- Many storytelling props: banners, castles, skulls, ravens.
- Clear depth layers and jewel tones.
- Figures along the sides and lower third, with a landmark at the top centre.
- TibiaWiki's "Background Artworks" page lists them, from the 2007 dungeon scene to 15.x.

**In-game art**
- 32x32 squares seen from above at a slant, with hand-placed pixels and dark outlines.
- One shared palette, lit from the upper left (tibia.com, "Tibia is Made of Pixels", 2013).

**Rules**
- No "Tibia" in our names or art.
- No CipSoft logos.
- Never use CipSoft's or RubinOT's art as a reference, an input to an AI or something to trace.
- Describe the style in AI prompts; never name Tibia or an artist.

## 6. AI image tools in this environment

| Tool | State | Control | Terms |
|---|---|---|---|
| **Canva** connector (`generate-image`) | works now | a prompt and an aspect ratio (16:9); no size, seed or model choice; up to 4 images; references must be uploaded to Canva first | Canva's AI Product Terms: the user owns the output and may use it commercially; outputs may not be unique |
| **Figma Weave** (`weave_run_model`) | connected, but **the owner must link Weave** (https://app.weavy.ai/settings?section=profile) | Nano Banana Pro (up to 4K, up to 14 reference images), GPT Image 1.5, Flux 2 Pro, Seedream, Recraft, Topaz upscale; every run is quoted first and needs the owner's OK | Weave's terms: the user owns the output, with full commercial rights on all plans; the free plan gives 150 credits a month, about 13 Nano Banana Pro images |
| **SpriteCook** (`generate_game_art`) | **needs the owner's sign-in** (`/mcp`) | HD art at 1K/2K/4K, 16:9, a palette lock of up to 64 colours, style images | Its terms allow commercial use, including in sold games; 40 free credits a month |

Rules:
- **The owner's rule for generated art** (`deploy/WEBSITE-POLISH-PROMPT.md` 124-129):
  - only a generator the owner approves;
  - under terms that allow commercial use;
  - recorded in a `SOURCES.txt` beside the art;
  - ask before using any outside service.
- **Downloads:** say the source, files and size first (memory `use-existing-resources`).
- **Copyright:** in the US, purely AI-made pictures can't be copyrighted (Copyright Office, January 2025), so others could reuse ours. Our scripted art is fully ours. Tell the owner.

## 7. The wordmark (match the website's)

**Today's client logo** (`deploy\ltc\client\data\images\lunaris\logo.png`, drawn by `deploy\ltc\make-login-art.ps1` 186-216):
- Uncial Antiqua with a silver gradient fill, a 5 px dark outline and a heavy blue glow.
- No moon and no tagline.

**The website's** (`website\templates\tibiacom\index.php` 161-170; `lunaris.css` 652-694):
- **Moon:** our moon (`moon-128`) at 92 px with a soft glow.
- **Name:** "LunarisOT" in Uncial Antiqua, 50 px, **#f8f0d8**, with the shadows `0 0 18px rgba(170,190,255,.35), 0 2px 3px #000, 0 4px 14px rgba(0,0,0,.8)`. No gradient and no outline.
- **Tagline:** "Real map. Fair play. No wipes." in Marcellus SC, 14 px, **#f0d68a**, under a thin gold rule `rgba(212,176,98,.55)`.
- **The big version** (`share.html`) has a 112 px name, a 40 px glow, a gold gradient rule and a 34 px tagline.

**How:**
- Render it like `share.png`: a small HTML page with the same CSS (for example `tools\moonart\wordmark.html`).
- Shoot it with headless Edge (`--default-background-color=00000000 --force-device-scale-factor=2`) for a sharp transparent PNG.
- It replaces `logo.png`. Then adjust the logo widget's size in the fix (`entergame.lua`, `login-screen-look.diff` 661-680), for example to about 540x150.
- Fonts: `website\templates\tibiacom\uncial-antiqua.ttf` and `marcellus-sc.ttf`, both OFL. Add Marcellus SC to `LICENSES.txt` if the tagline is used.

## 8. Also

- **Icons:** the client's window icon and the Android launcher icons (`deploy\ltc\make-placeholder-art.ps1`, `deploy\ltc\android\res`) still show the old placeholder moon. `brand.php` can make them from the new moon (tracker finding).
- **Raise the APK version code** for a release (`deploy\ltc\ANDROID.md`).

## 9. Outcome (wheel chat, 2026-10-03, D58)

- **Option A** (`tools\moonart\login.php`, our own script): dropped by the owner after its first figures. Coded figures
  could not reach painted key art; the owner showed RubinOT's client login screen as the quality bar.
- **Option B, the AI painting** (`deploy\ltc\client\data\images\background.png`, sources in `SOURCES.txt` beside it):
  the owner's new brief: five heroes from behind (the monk added), the moon in the middle, a big werewolf on the right,
  our castle on the left, mostly symmetrical. Made with Nano Banana Pro in Figma Weave from our prompt and our layout
  guide (`tools\moonart\login_guide.php`); kept as it is, only scaled to 2560x1440 (`tools\moonart\login_finish.php`).
- **Brightness:** mean 38 %, far above section 2's 18-24 % target. The owner keeps it, and the logo, the login box and
  the panels read at every size (pictures in `logs\ai-login\final-*.png`). File size 4.3 MB (over the 3 MB guide).
- **The moon in the middle sits behind the logo**, so the website's cream logo lost contrast and its small moon doubled
  the big one. Three looks were shown (`tools\moonart\wordmark.html?v=website|clean|epic`); the owner picked the
  **epic** gold one. The logo widget grows with the window (540 to 760 wide).
- **Particles:** warm embers (`login-screen-look.diff`). OTClient places emitters from the widget's middle unless
  `reference-pos` is set, and its "addition" blending is one minus the source colour (amber turned teal): use normal.
- **Icons** from the website's moon: `tools\moonart\client_icons.php`.

**Sources:**
- OTClient source (`uiwidgetimage.cpp`, `texturemanager.cpp`, `texture.cpp`, `graphicalapplication.cpp`).
- Terms: https://www.canva.com/policies/ai-product-terms/, https://content.weave.figma.com/terms-of-service, https://weave.figma.com/pricing, https://spritecook.ai/terms.
- https://www.copyright.gov/ai/Copyright-and-Artificial-Intelligence-Part-2-Copyrightability-Report.pdf.
- TibiaWiki: Background_Artworks, Werewolf, Feroxa and the outfit pages.
- tibia.com news id 2590.
