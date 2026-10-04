# Prompt for the website background chat (an AI polish of our night scene)

Written 2026-10-03 in the wheel chat for the owner to paste into a new chat (Opus 5.5, max effort). Everything below
the line is the prompt.

---

You are continuing LunarisOT (local repo `C:\Users\svega\TibiaOT`). This chat makes our **website's background**
better: the same night scene, painted with an AI image model in Figma Weave, more polished, more detailed, higher
quality, **keeping its identity**.

My words: "update and enhance our website background using a prompt to use figma weave to create a high quality ai
image in tibia style of basically our same background but more polished more detail and more high quality. Let's
maintain the identity though".

Quality over speed: show me options with pictures before anything goes live. At every 🛑 ask me with
AskUserQuestion: recommended option first, in plain words, with pictures.

## What exists

**The scene is layers** (`website/templates/tibiacom/index.php` 143-156, `lunaris.css` 545-640):
- the sky gradient (CSS);
- the Milky Way (`milkyway.svg`), stars (`stars.svg`) and two twinkling star layers (`stars-twinkle-a/b.svg`, animated);
- inside a 2560 x 1440 frame scaled to the page: the clouds (`clouds-back.svg`); **our moon** with its halo (CSS
  gradients), the moon picture (`website/images/lunaris/moon/moon-512` / `moon-1024`) and its fog (`moon-fog.svg`);
- the landscape **`land.webp`**: 2560 x 1440 with a transparent sky, 214 KB.

All of it is in `website/images/lunaris/scene/`.

**How it is made:** `tools\moonart\render.ps1 [-Only all|moon|scene|land|brand]`.
- `moon.php`: our moon, with real seas, about 3,200 craters, Tycho and Copernicus, lit from the upper left; `--master 2048` draws it sharper.
- `scene.php`: the sky layers and the clouds.
- `land.php`: the landscape.
- `brand.php` and `share.html`: the icons and the 1200 x 630 share picture (`templates/tibiacom/images/lunaris/share.png`).
- `deploy/LOGIN-ART-RESEARCH.md` section 1 explains the techniques.

**The identity to keep** (my look decisions, D49, and what I liked):
- **our moon**, where it is (it is our logo's moon too), with its fog and silver-lined clouds;
- **the castle** on its cliff: round towers with cone roofs, lit windows, and **our banner** (navy, a gold edge, our
  full moon);
- natural mountains with softened snow; the lake with its **sea serpent** half in the mist; the waterfall in a gorge
  under a stone bridge; pines; **fireflies**;
- the night palette (`lunaris.css` 35-76: night #070b1d; indigo #152049, #24346f, #31458c; gold #d9b45a, #f0d68a,
  #a8822e; cream #f6ecd0; silver #c9d3e3; the sky #03050f to #261f5c);
- **the composition**: everything where it is now, so the page's frames and texts still sit well over it.

**A model to follow:** our client's login painting went this way (D58). `deploy/ltc/client/data/images/SOURCES.txt`
shows how it was recorded. Also reuse `tools/moonart/login_guide.php` (a layout guide drawn by script) and
`tools/moonart/login_finish.php` (crop, scale, levels, putting our moon over a painted one).

## The job

### 1. Look and plan
- **Make our reference picture:** the current scene as one 2560 x 1440 image without the page on it (a small page like
  `share.html` shot by headless Edge). It is our own picture, the only kind of reference the model may see.
- **🛑 Pick how the painting joins the site** (recommend one, with pictures):
  - **A. A painted landscape in place of `land.webp`, sky cut away.** Our sky, Milky Way, twinkling stars, clouds and our
    moon stay live layers on top. It keeps the animation and the moon exactly, but needs a clean cut-out (mist and
    mountain edges against the sky).
  - **B. One painted picture, sky included.** Our moon and the twinkling stars go on top of it. It's simpler, and the
    sky gets painted detail too.
  - Or a mix that you can show is better.

### 2. Paint it with Figma Weave
- **How** (memory ai-art-weave): I pay for Weave Starter, so you run it through the Figma MCP. `weave_find_model`, then
  `weave_run_model`, which quotes the cost first. 🛑 **Show me every run's cost and get my OK**, reruns included.
  - Nano Banana Pro (16:9; 4K gives the most detail to scale down; Weave's list says 15-30 credits a run) unless you
    show that another model in Weave does this better.
- **References:** Weave needs a link to a picture, and its upload token didn't work from a script (memory ai-art-weave).
  Ways round it:
  - ask me to drop our reference picture into Weave's website and give you its link;
  - use a link to an earlier Weave result;
  - or a run from words alone, describing our scene exactly.
- **The prompt:**
  - describe the style in words ("classic medieval fantasy online game key art, painterly, highly detailed,
    cinematic night");
  - never write "Tibia" or any artist's name;
  - keep the composition and every element listed above; ask for more polish, depth, light and detail.
  - For option A, ask for the landscape over a plain backdrop that cuts out cleanly, or work out the best way with me.
- **Make two or three variations** and show them on the real pages (the pictures in step 4).

### 3. Finish and put it in
- **Crop and scale,** then match the palette and brightness so every frame and text on the site reads as well as today.
- **Keep our own moon:** if the model painted a moon, our moon picture goes over it (`login_finish.php --moon`).
- **Keep the page light:**
  - WebP at a sensible size (today's `land.webp` is 214 KB; tell me the new size and keep it under about 500 KB at
    2560 wide);
  - a smaller file for phones if the CSS can serve one;
  - no layout shift while it loads.
- **Keep the script's scene as the fallback:** `land.php` stays, so one switch puts the drawn scene back.
- **Make the share picture again** from the new scene (`render.ps1 -Only brand` or its `share.html`).

### 4. Check it
- `scripts\page-check.ps1` on the main pages at 1280 and 375 px (landing, news, downloads, events, highscores,
  character, support): no new flags, and the frames and texts read well over the new painting.
- The website tests (all of them pass today); the page weight before and after.
- **🛑 Pictures for my pick:** before and after, desktop and phone.

### 5. Record it
- A `SOURCES.txt` beside the art (tool, model, date, prompt, references, terms, what you changed after).
- A PATCHES.md row; the tracker: a decision row for my picks, and a session log row.
- **Tell me plainly:** a picture made by AI alone cannot be copyrighted, so others could reuse it. Our moon, our code
  and the drawn scene stay ours.

## Read first
- Memory notes: ai-art-weave, website-page-design, website-capitalization, data-pages-must-add-up, client-naming,
  use-existing-resources, offer-ways-not-limits.
- `deploy/WEBSITE-PLAN.md` (the website's look and the polish chat's notes), `deploy/LOGIN-ART-RESEARCH.md` sections 1
  and 9, `deploy/ltc/client/data/images/SOURCES.txt`, the tracker (D49, D58, D-L13).

## Hard rules (as always)

- **🛑 Before any paid run or download:** the cost or the source, files and size first, then my OK. Keep the AI source
  pictures (large PNGs) out of git unless I agree; the finished WebP files go where today's files are.
- **References:** only our own pictures (never CipSoft's or RubinOT's, never their screenshots); no "Tibia" or an
  artist's name in a prompt.
- **Other chats may be working:** the website chats ("Website chat prompt instructions", "Website polish and UX"), the
  launch kit chat and the Exaltation Forge chat. Message them before you change files they share (`lunaris.css`,
  `index.php`, `tools/moonart/*`, the share picture). Re-read a shared file right before you edit it.
- **Website:** clear the twig cache after a template change; page-check at 1280 and 375 px.
- **Commits:** `git commit --only -F` with a BOM-less UTF-8 message file, staging only your own files.
- **Findings:** anything not fixed on the spot goes into the tracker as a finding.

## At the end

- The new background live on the local site, the drawn one kept as the fallback, the share picture remade.
- All website tests and the page-check pass.
- **Give me a short plain summary:** what changed (before and after pictures), the file sizes, what is tested, and my
  decisions still waiting.
