# S1 research notes: sprite tools, asset editors, artists and the law (snapshot 2026-10-07)

Researched 2026-10-06/07 for the S1 chat (a research helper read web pages only; nothing installed). Prices and terms
as the pages showed them on 6-7 October 2026. "(estimate)" marks the helper's own judgement, not a sourced fact. The
summary and the recommendation are in `deploy/content-research/S1-boss-research.md`.

## 1. AI sprite generators

| Tool | 4 directions at 32/64 px | Walk / idle | Consistency, references, palette | Price | Rights | Known problems |
|---|---|---|---|---|---|---|
| **PixelLab** (Swedish terms, 23 Nov 2025) | 4 or 8 directions, views such as "low top-down", up to 128 px [13]; "Instant Character" 32 x 32 with a 4-frame walk [15] | templates (walk, idle, 40+) per direction; v3 mode 4-16 frames, so an 8-frame walk works [13] | concept art plus a reference sprite into directions [11]; "single color black outline"; forced palette from an image [13]; works inside Aseprite and Pixelorama [16]; MCP server [14] | trial 40 generations; Tier 1 $12/month (2,000); Tier 2 $24 [11] | you own the output, commercial use allowed; no training on it by others; images not stored [11][12] | clean-up still needed [32] |
| **Retro Diffusion** | 4-direction walk preset 48 px only; "Rotate" any 32-256 px sprite into 8 directions for $0.10 [18] | from our start frame, 4-16 frames, $0.14-0.25 a run [18] | up to 9 references; palette lock [17][18] | per use: $0.03-0.18 an image [17] | **it may train on outputs; free-usage outputs may be public** [19] | fixed walk size |
| **SpriteCook** (Netherlands; terms 7 Sep 2026) | no documented 4-direction set; each facing from a "prep pose" [4][5] | idle, walk, attack, run presets; 2-16 frames; up to 320 px [3][6][10] | style references; palette up to 64 colours [3]; runs on OpenAI, Gemini and xAI models [2] | free 40 credits / 30 days; Starter $8 (800); about 8 credits a sprite, 20-26 an animation [1][6] | "you may use, reproduce, and distribute outputs" [2]; private assets from Starter [1] | sometimes redraws a facing on a wrong pixel grid (refunded) [7] |
| **Scenario** | through its hosted Retro Diffusion model or custom models [21][23] | through Retro Diffusion | palette lock [23] | $15-75/month [21] | "you own your Generated Assets"; private; no training [21][22] | general platform |
| **Ludo.ai** | 8 directions, 5 camera views [25] | 641 presets, 4-64 frames, 32-384 px [25] | style references [25] | $20/month [24] | commercial licence; no explicit ownership clause found [26] | not a pixel specialist |
| **God Mode AI** | view detected from the upload [27] | 16-96 px, 5-25 frames [27] | animates an upload [27] | $29/month, **outputs shared publicly** [27] | rights assigned to you [28] | new uploads paused when checked [27] |

All tools: image models "draw pictures of pixels" at about 1,024 px and need grid detection [7]; noise between pixels,
colour bleeding, uneven pixel widths [9]; new facings on another grid [7]; smeared mid-loop frames [6]. Free fixers:
Pixel Snapper (MIT) [34][35].

## 2. Weave (Nano Banana Pro, Seedream)

- Outputs 1K, 2K or 4K only, with a SynthID watermark [40]; Seedream up to 4K [41].
- Nano Banana makes pixel-art-looking images not on a true grid: grid snapping and colour reduction needed; "32x32"
  in a prompt "sometimes works, sometimes gets ignored" [9]; SpriteCook uses Nano Banana Pro with a checkerboard grid
  reference for 16-32 px sprites [8].
- (estimate) Weave for concept art, turnarounds and still base frames; not for a consistent 4-direction, 9-frame set.
- Terms (30 Jul 2026): "you are the owner of all Output" [38]; Nano Banana Pro, Nano Banana 2 and Seedream 4.5 / V5
  Edit are "Verified" (no training on our content; list of 29 Sep 2026) [39]; "full commercial rights and we never
  train on your work" [36].
- Cost: Starter $19/month billed yearly (1,500 credits); Nano Banana Pro 15-30 credits a run [36][37].

## 3. Pixel editors

- **LibreSprite** v1.3 (2 Oct 2026, security fixes): GPL-2.0, a fork of Aseprite's last GPLv2 code; onion skin,
  layers, palettes, animation preview, sprite-sheet export with JSON, JavaScript and Lua scripting; Windows installer
  29.8 MB, zip 41.6 MB [42][43][44].
- **Aseprite**: $19.99; the EULA allows compiling for your own use, not redistributing; art made with it may be sold
  [45][46].
- **Pixelorama** v1.2.3 (15 Sep 2026): MIT, Godot 4.7.2; timeline, onion skin, indexed colour; PixelLab inside it;
  zip 39 MB, installer 76.6 MB [47][48].
- **GraphicsGale** 2.11.03: freeware since 2017 [49][50].

## 4. Editors and writers for 15.x assets

- **Assets Editor (Arch-Mina)**: Tibia 12+ and 10.98; creates, copies and deletes objects; edits sprite sheets;
  Canary's README calls it "the single asset source of truth" [51][57]. It writes CipSoft's format: a 32-byte header
  with `70 0A FA 80 24`, an end marker, LZMA lc3/lp0/pb2, a 32 MB dictionary [54]. Release V2.0.0 (Nov 2023,
  2.96 MB, .NET 8; .NET 8 support ends 10 Nov 2026); main (11 Jul 2026) needs .NET 10 [51][52][69]. **No licence**
  (GitHub's API returns null) [53]: without one we have no permission to use it [68].
- opentibiabr `client-editor` (Go, GPL-3.0) patches clients and appearance flags, not sprites [58];
  `Canary-monster-editor` (GPL-3.0) edits monsters and bosses in staticdata [59]. LapisItemEditor (MIT) writes OTB and
  appearances.dat, not sheets [60]. Object Builder: old formats only [61][62].
- The library already on this PC: `github.com/ulikunitz/xz/lzma` v0.5.17 (BSD-3-Clause) has a classic-LZMA writer with
  an end-marker option [66]; advisory GO-2025-3922 was fixed in 0.5.15 [67].

## 5. Hiring a pixel artist

- Where: OTLand Jobs [71][72], Fiverr (a Tibia-sprite gig from $15) [76], ArtStation [80], r/gameDevClassifieds [81].
- Prices: OTLand lists are old (2014-2018): an outfit $20-25, a 64 x 64 monster $30 (2014) [73]; 32 x 32 outfit 8 EUR,
  64 x 64 outfit or monster 22 EUR, items 3-4 EUR plus 1 EUR a frame (2017) [74]. 2026 market: $15-30 an hour; a
  character sheet $100-300; a fully animated character 20-40 hours [78]; one artist: a character from $75, animation
  from $120 a cycle, 1-3 weeks [79]. (estimate) One 64 x 64 boss with 4 directions, an 8-frame walk and standing
  frames: about $300-1,200 in 2026.
- Rights: Fiverr's default gives the buyer the rights once paid [77]; some artists keep copyright [79]; a US "work made
  for hire" needs a written agreement signed by both and must fit one of 9 categories [82]; in Brazil a transfer of
  rights must be written and moral rights stay with the author (Lei 9.610/98 arts. 27, 50) [93]. Use a signed
  assignment.

## 6. The law on AI art

- US Copyright Office report, 29 Jan 2025: prompts alone are not enough; human expressive input visible in the
  output, selection and arrangement, and creative modifications can be protected case by case; the AI-generated
  material itself is not [83][84]. Thaler: the human-authorship rule upheld (Mar 2025), Supreme Court review declined
  (2 Mar 2026) [85][86]. Allen: registration refused for not disclaiming the AI parts [87][88].
- EU: fully AI outputs unprotected, work under human creative control may be protected [89][90]; AI Act Article 50
  from 2 Aug 2026 marks AI content at the vendors; users label deepfakes only [91][92].
- Brazil: the author is a natural person (Lei 9.610/98 art. 11) [93]; the AI bill PL 2338/2023 still in the Chamber
  (2 Sep 2026) [94].
- In short: our hand changes are protectable, the AI parts are not; keep the working files.

## Sources

1. https://www.spritecook.ai/pricing
2. https://www.spritecook.ai/terms
3. https://www.spritecook.ai/api-docs
4. https://www.spritecook.ai/docs/guide-create-character
5. https://www.spritecook.ai/blog/custom-character-animations
6. https://www.spritecook.ai/blog/pixel-engine-v1-5-sprite-animation-model
7. https://www.spritecook.ai/blog/why-ai-cant-match-pixel-art-resolution
8. https://www.spritecook.ai/blog/tiny-pixel-art-animations
9. https://www.spritecook.ai/blog/nanobanana-pixel-art-for-games
10. https://www.spritecook.ai/
11. https://www.pixellab.ai/#checkout
12. https://www.pixellab.ai/termsofservice
13. https://api.pixellab.ai/mcp/docs
14. https://www.pixellab.ai/mcp
15. https://www.pixellab.ai/docs/tools/create-instant-character
16. https://www.pixellab.ai/docs/tools/text2animation
17. https://retrodiffusion.ai/
18. https://github.com/Retro-Diffusion/api-examples
19. https://retrodiffusion.ai/terms
21. https://www.scenario.com/pricing
22. https://www.scenario.com/terms-and-conditions
23. https://help.scenario.com/articles/4202673551-retro-diffusion-models-the-essentials
24. https://ludo.ai/pricing
25. https://ludo.ai/features/sprite-generator
26. https://ludo.ai/terms
27. https://www.godmodeai.co/ai-pixel-art-sprite-generator
28. https://www.godmodeai.co/term-of-use
32. https://gamedevaihub.com/retro-diffusion-vs-pixellab/
34. https://github.com/Hugo-Dz/spritefusion-pixel-snapper
35. https://www.spritefusion.com/pixel-snapper
36. https://weave.figma.com/pricing
37. https://content.weave.figma.com/models-pricing
38. https://content.weave.figma.com/terms-of-service
39. https://content.weave.figma.com/figma-weave-verified-and-unverified-models
40. https://ai.google.dev/gemini-api/docs/image-generation
41. https://seed.bytedance.com/en/seedream4_0
42. https://github.com/LibreSprite/LibreSprite
43. https://github.com/LibreSprite/LibreSprite/releases
44. https://github.com/LibreSprite/LibreSprite/blob/master/src/app/commands/cmd_export_sprite_sheet.cpp
45. https://www.aseprite.org/faq/
46. https://github.com/aseprite/aseprite/blob/main/EULA.txt
47. https://github.com/Orama-Interactive/Pixelorama
48. https://github.com/Orama-Interactive/Pixelorama/releases
49. https://graphicsgale.com/us/
50. https://graphicsgale.com/us/download.html
51. https://github.com/Arch-Mina/Assets-Editor
52. https://github.com/Arch-Mina/Assets-Editor/releases
53. https://api.github.com/repos/Arch-Mina/Assets-Editor
54. https://raw.githubusercontent.com/Arch-Mina/Assets-Editor/main/Assets%20Editor/LZMA.cs
57. https://github.com/opentibiabr/canary
58. https://github.com/opentibiabr/client-editor
59. https://github.com/opentibiabr/Canary-monster-editor
60. https://github.com/giuinktse7/LapisItemEditor
61. https://github.com/ottools/ObjectBuilder
62. https://github.com/punkice3407/ObjectBuilder
66. https://pkg.go.dev/github.com/ulikunitz/xz/lzma
67. https://osv.dev/vulnerability/GO-2025-3922
68. https://choosealicense.com/no-permission/
69. https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core
71. https://otland.net/forums/jobs.61/
72. https://otland.net/threads/looking-for-a-pixel-artist-for-a-new-project-paid.305474/
73. https://otland.net/threads/i-offer-myself-to-sprite.225842/
74. https://otland.net/threads/selling-sprites-outfits-items-objects.249148/
76. https://www.fiverr.com/willaldra/create-tibia-sprites-monsters-or-itens-for-your-project
77. https://www.fiverr.com/legal-portal/legal-terms/terms-of-service
78. https://www.upwork.com/hire/pixel-art-freelancers/
79. https://snorpixel.com/pixel-art-commissions/
80. https://www.artstation.com/hire
81. https://www.reddit.com/r/gameDevClassifieds/
82. https://www.copyright.gov/circs/circ30.pdf
83. https://www.copyright.gov/newsnet/2025/1060.html
84. https://www.copyright.gov/ai/Copyright-and-Artificial-Intelligence-Part-2-Copyrightability-Report.pdf
85. https://media.cadc.uscourts.gov/opinions/docs/2025/03/23-5233.pdf
86. https://www.scotusblog.com/cases/thaler-v-perlmutter/
87. https://www.copyright.gov/rulings-filings/review-board/docs/Theatre-Dopera-Spatial.pdf
88. https://www.jdsupra.com/legalnews/how-to-copyright-an-ai-generated-image-7658022/
89. https://www.europarl.europa.eu/RegData/etudes/STUD/2025/774095/IUST_STU(2025)774095_EN.pdf
90. https://www.twobirds.com/en/insights/2024/czech-republic/czech-court-denies-copyright-protection-of-ai-generated-work-in-first-ever-ruling
91. https://artificialintelligenceact.eu/article/50/
92. https://www.paulweiss.com/insights/client-memos/eu-finalises-transparency-rules-for-ai-generated-content
93. https://www.planalto.gov.br/ccivil_03/leis/l9610.htm
94. https://casrai.org/guides/brazil-ai-bill-pl-2338-status
