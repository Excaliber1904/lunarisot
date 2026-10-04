# Hosting Research (Phase 6: the host recommendation; the owner buys)

Written 2026-10-04 by the overnight chat (a research helper read the providers' pages; the two picks re-checked on the
providers' own pages and OVH's public catalog API the same night). **Nothing was ordered, signed up for or paid.**
Prices in US dollars without tax, as the providers show them. Tracker: Phase 6 row "Host recommendation; owner buys"
(steps (a)-(d)); timeline: buy the host by **Fri 16 Oct** (`deploy/LAUNCH-TIMELINE.md`, "At Risk").

## Update, 2026-10-04 morning (owner present): the pick is now OVH

Re-checked live before the owner buys (owner: "make sure we have the most up to date info and are choosing the best
option"). **Pick: OVHcloud RISE-GAME-1, 32 GB, Vint Hill (US East), monthly: $90 a month + $90 setup** (12 months:
$1,026, no setup). **Tempest is no longer recommended.**

- **Tempest:** the plan and price are unchanged ($99.99, checked on tempest.net/vds), but its Trustpilot reviews turned
  clearly negative in 2026 (2.8 of 5, 203 reviews): from June to August 2026 several 1-star reviews (a server dead
  within a day and the refund ignored, "becoming very shady", "went from greatness to killing my business", support
  blaming its upstream, refunds only as credit; a January 2026 review: DDoS protection not working), several pointing
  at new management. Its terms ban hosting "unlicensed copyrighted material" (the Open Tibia risk). Too much risk for
  the one server everything runs on.
- **OVH RISE-GAME-1:** price unchanged (OVH's public catalog API); **in stock** in Vint Hill and Hillsboro ("1H-high":
  delivered within an hour; the availabilities API). OVH's Game DDoS Protection page (us.ovhcloud.com/security/
  game-ddos-protection) now says it is **"permanently turned on, working from the very first bad/malicious packet"**,
  unmetered and included; the game firewall has profiles for listed games only (none for Tibia: custom rules for TCP
  7171/7172 with "default deny"). Bare metal: no neighbours, **2 × 512 GB NVMe in RAID 1** (a failed disk doesn't stop
  the server), 32 GB ECC. Ryzen 5 5600X: single-thread about 3 % below the Tempest VDS's 5950X (PassMark 3,366 vs
  3,477), not noticeable. OTLand's 2025 advice for Open Tibia hosting: "OVH or Hetzner" (Hetzner has no US bare metal).
  Vint Hill vs Miami: Brazil about 113 ms vs 108 ms (WonderNetwork), the US East coast closer.
- **Also checked this morning and not better:** Bloom.host Miami VPS (Ryzen 9 9950X, Cloudflare Magic Transit):
  every location on a waitlist. ExtraVM Miami 32 GB $112 (shared "Ryzen 9 / EPYC" cores, DDoS via DataPacket or
  ReliableSite, game-port filtering not described). ReliableSite Miami bare metal from $129 (DDoS capacity not
  published; an older announcement: 10 Gbps). GameServerKings (Cosmic Guard network, per-port firewall) Ashburn:
  Ryzen 5600X $100, 5950X $200; Trustpilot 3.5 of 419 with recent DDoS complaints. Cosmic Guard direct: no Miami or
  Ashburn below $400. Pufferfish 9950X: $380. INANetworks Miami 9950X VPS: a small unknown provider.
- **Tempest's sales chat answered the owner's four questions the same morning ("Jack"):** (1) Open Tibia servers
  allowed; (2) a default-deny firewall, the owner chooses the rules; (3) **"vCores are effectively threads"**: 8 vCores =
  8 threads, about 4 physical cores (8 physical cores only on its dedicated servers); (4) no null routes in Miami, only
  degraded performance under an attack too big to filter, "extremely rare". Recommendation kept: OVH (6 real cores and
  12 threads of its own, bare metal, mirrored disks, the steadier company); Tempest is the ready fallback if attacks get
  through during the beta or the stress test (it confirmed Open Tibia in writing: keep the chat transcript). Before
  choosing Tempest instead: ask whether both threads of each core go to the same VDS.
- OVH's known weak spot: slow support. Keep the off-site backups on (DEPLOY.md "Backups") so a move to another host
  takes hours, not days.

The tables below are last night's comparison (Tempest as the pick then).

## The Short Answer (last night's)

| | Pick | Runner-up |
|---|---|---|
| Plan | **Tempest VDS, Budget tier, 32 GB** (Miami) | **OVHcloud RISE-GAME-1, 32 GB** (Vint Hill, Virginia: US East) |
| Machine | AMD Ryzen 9 5950X, 8 dedicated vCores, 32 GB DDR4, 400 GB NVMe, 1 Gbps unmetered, IPv4 + IPv6 | Bare metal: AMD Ryzen 5 5600X (6 cores, 12 threads), 32 GB ECC, 2 × 512 GB NVMe (RAID 1), 1 Gbps unmetered |
| Price | **$99.99 a month**, month to month | **$90 a month + $90 setup** month to month (12 months: $1,026, no setup) |
| DDoS on the game ports | Always-on, Path.net's network (filters any TCP; firewall panel drops everything not allowed) | OVH's VAC (huge capacity, but scrubbing starts after an attack is detected) + its Edge and Game firewalls |
| Why | Miami as decided (D4); the strongest always-on filtering for TCP game traffic in budget; the most recent OT evidence (an OTLand admin, Sept 2025: the only setup that held against "raw.exe" attacks was a Tempest machine) | In stock now, bare metal, every number from OVH's own catalog; the most-used host for OT servers |

Both fit D8's budget (about EUR 100-150 a month: roughly EUR 85-90 at recent exchange rates, not checked tonight).
**Buy monthly, not yearly**: the beta (14-30 Nov) and the stress test (4-7 Dec) show whether it holds; switch before
12 Dec if it doesn't.

**Before paying Tempest, ask its sales chat** (their terms ban "unlicensed copyrighted material", and the VDS page
doesn't describe its DDoS filter):
1. "Do you allow Open Tibia (Tibia emulator) game servers?"
2. "Does the Miami VDS get the same always-on Path filtering, firewall panel and TCP Symmetric filter as your dedicated
   servers? Can I allow TCP 7171 and 7172 only?"
3. "Are the 8 vCores dedicated physical cores, and is the 32 GB Miami VDS in stock with Ubuntu 24.04?"
4. "What happens under an attack your filter can't take (null route)?"
Refunds there are within 48 hours only, as account credit. If any answer is no, buy the OVH runner-up.

## What the Server Must Do

- **Where:** US East / Miami (D4: English-first, the Americas). Brazil's players are a plus: São Paulo is about 108 ms
  from Miami and about 113 ms from Washington (WonderNetwork's measurements 20 Sep - 4 Oct 2026, between its own test
  servers; real routes differ: ask a Brazilian tester to run `mtr` against the host's looking glass).
- **DDoS on 7171/7172:** Cloudflare's free proxy covers the website and `login.php` only. The game client connects to
  the VPS's address directly (the login server hands it out), so the host's own always-on filtering must protect the
  game ports. OT servers are frequent targets.
- **Size for 300-700 players on Canary:** Canary runs the game on one main thread (the dispatcher): **single-core speed
  matters most**. The other cores run Canary's helper threads, MariaDB, nginx/PHP and the login server.
  - CPU: a single-thread PassMark score of about 3,300 or more (Ryzen 5 5600X 3,366; Ryzen 9 5950X 3,477; Ryzen 7 9700X
    4,642; cpubenchmark.net). An OTLand post (Sept 2025) says a VPS on a 1.8-2.4 GHz Xeon/EPYC "will hardly support
    more than 300-500 players".
  - RAM: **32 GB**. We measured Canary at 1.5-1.7 GB with the real map and 10 bots; Canary's own sizing guide
    (`docs/hardware-sizing.md` on GitHub) gives about 10 MB and 0.003-0.004 of a core per player and asks for 25-30 %
    spare: about 5-9 GB for Canary at 700 players, plus MariaDB's buffer and the web stack. 16 GB is tight at 700.
  - Disk: NVMe; 400 GB or more (the database is small: 11 MB today; the room is for logs, backups, client downloads).
  - Network: 1 Gbps; unmetered or 30 TB+ (game traffic is small; the client downloads at the launch and attacks are
    not). Avoid plans capped at 1-3 TB.
  - Ubuntu 24.04 LTS (`install.sh` targets it), root access, a dedicated IPv4.

## The Comparison

"Checked" = re-read on the provider's own page or API by the overnight chat on 2026-10-04; the rest from the research
helper's reading of the providers' own pages the same day (URLs below). Reputation notes come from OTLand and are
anecdotes.

| Provider and plan | Where | Machine | Network | DDoS on TCP 7171/7172 | Per month (setup) | Game or OT servers in the terms |
|---|---|---|---|---|---|---|
| **Tempest VDS Budget 32 GB** (checked) | Miami | Ryzen 9 5950X, 8 dedicated vCores, 32 GB DDR4, 400 GB NVMe | 1 Gbps unmetered | Path.net (Tempest's upstream; "Always-on DDoS mitigation" on tempest.net); firewall panel drops all by default, a "TCP Symmetric" filter caps packets per connection (the panel's details: help pages, to confirm for the VDS) | **$99.99** | No game ban seen; bans proxying for others and "unlicensed copyrighted material" (ask) |
| **OVHcloud RISE-GAME-1 32 GB** (checked: catalog and stock API) | Vint Hill VA (in stock; also Hillsboro OR) | Ryzen 5 5600X 6c/12t 3.7/4.6 GHz, 32 GB ECC (64 GB +$14), 2 × 512 GB NVMe RAID 1 | 1 Gbps unmetered | VAC (17 Tbps) with always-on detection, scrubbing after detection; Edge Network Firewall (about 20 rules); Game firewall "Default Deny" but no Tibia profile | **$90 (+$90)**; 12 months $1,026 | No game ban found; may reduce quality during mitigation |
| OVHcloud RISE-GAME-2 (checked: catalog) | Vint Hill / Hillsboro | Ryzen 7 5800X, 64 GB ECC, 2 × 960 GB NVMe | 1 Gbps | as above | $104 (+$104) | as above |
| Bloom.host bare metal | Ashburn VA (**waitlist**) | Ryzen 5 5600X, 64 GB, 2 × 500 GB NVMe | 1 Gbps, 30 TB cap | Cloudflare Magic Transit (L3/4); game filters only for listed games | $99 (+$39) | No game limits; DDoS outside the SLA |
| Tempest Cost-Optimized | Dallas only in the US | Ryzen 5 5600X, 64 GB, 2 × 500 GB NVMe | 1 Gbps | Path.net, bare metal | $139.99 | as Tempest above |
| OVHcloud RISE-S | Beauharnois, Canada only | Ryzen 7 9700X, 64 GB DDR5, 2 × 512 GB NVMe | 1 Gbps | VAC only | $77 (+$77) | - |
| Vultr vhf-8c-32gb | Miami | 8 shared vCPU, 32 GB, 512 GB | 7 TB | detection "within 60 seconds"; null route above its limits | $192 | - |
| Hetzner Cloud CCX33 | Ashburn | 8 dedicated vCPU, 32 GB, 240 GB | **3 TB** | basic, capacity not published | not shown ("currently unavailable") | No dedicated servers in the US |
| NFOservers dedicated | New York / Atlanta | Xeon E-2288G or W-1290P, 64 GB | 70 TB | in-house, not published | $229.99 / $249.99 | a game host |

Also looked at and ruled out on price or fit: OVH GAME-1 (Ryzen 7 9800X3D) $357 + setup; OVH Advance-1 $147 + setup
without game DDoS; DataPacket (EPYC 4245P) from $221; Tempest Miami dedicated $269.99 / $299.99 (out of stock); Akamai
G8 dedicated about $307 with no transfer included; Vultr bare metal (EPYC 4345P) Miami $365; Gcore Miami from $65.39
(an old Xeon E3-1270v5, DDoS capacity not published); Psychz Ashburn (no public prices).

## What to Order

**Tempest (after the four answers above):** <https://tempest.net/vds> > location **Miami, US** > tier **Budget** >
**32GB** (8 vCores, 400 GB NVMe) > Configure Server > OS **Ubuntu 24.04 LTS** (the page says "Ubuntu": pick 24.04) >
the included IPv4 and IPv6 > monthly. Add your SSH key if the order asks for one (`deploy/DEPLOY.md` step 1).

**OVH runner-up:** <https://us.ovhcloud.com> > Bare Metal > Rise > **RISE-GAME-1** > region **US East (Vint Hill)** >
32 GB, 2 × 512 GB NVMe, 1 Gbps > **monthly** > OS **Ubuntu Server 24.04 LTS** > your SSH key.

## The First Steps After Buying

1. **SSH in** with your key (`deploy/DEPLOY.md` step 1) and note the public IPv4.
2. **The host's firewall** (it is what protects the game ports):
   - Tempest's panel drops everything by default: allow TCP **7171** and **7172** with the "TCP Symmetric" filter (start
     around 200 packets a second per connection and tune it during the beta), TCP **22** from your own address, TCP
     **80/443** (from Cloudflare's addresses only if the panel takes source ranges; `www.cloudflare.com/ips`).
   - OVH: turn on the Edge Network Firewall (allow TCP 7171, 7172, 22 from your address, 80/443, established TCP;
     deny the rest) and in the Game firewall add rules for 7171/7172 with "Apply Default Deny".
3. **Cloudflare** (tracker step (a)-(b)): the Claude Code Cloudflare plugin if you want it (tracker step (a)), then an
   **A record** for `lunarisot.com` to the VPS's IPv4. Proxied (orange cloud) is fine for the website and `login.php`
   (install.sh reads the real visitor address behind Cloudflare since 2026-10-04); the game ports go to the IP anyway.
4. **Build and upload the bundle** on this PC: `deploy\build-bundle.ps1 -Domain lunarisot.com` (also builds the clients
   pointing at `https://lunarisot.com/login.php`), then `scp` (DEPLOY.md steps 3-5).
5. **Install:** `sudo bash install.sh --domain lunarisot.com --email support@lunarisot.com --admin-ip <your IP>` (DNS must
   point at the VPS for the HTTPS certificate; re-run once it does). It prints the admin password.
6. **The SSH steps by hand** (DEPLOY.md "Security"), **off-site backups** and the key copy (DEPLOY.md "Backups"),
   **the staff Discord webhook** for the health check (DEPLOY.md "Monitoring").
7. Tracker step (c) (mail) is done (Google Workspace). Step (d) = step 2 here.
8. Then the Phase 6 chat: the load test on the VPS (pause the engine side project on this PC first), our own Canary
   build on the VPS (D54/D55), `maxPlayers`, and the status port's three fixes before the otservlist listing on
   Sat 14 Nov (tracker, launch kit finding (1)).

## Risks

- **Any host can act on a DMCA notice** (Tibia is CipSoft's); keep backups off-site so a move is quick (DEPLOY.md).
- **Tempest:** VDS filtering and the firewall panel are not described on the VDS page (ask); refunds 48 hours, as credit.
- **OVH:** its terms say mitigation starts only once an attack is detected and the server takes it directly until then;
  its permanent-mitigation option was reportedly switched off on 8 Sep 2025 (LowEndTalk; GitHub
  ovh/infrastructure-roadmap #282): ask "is TCP 7171/7172 scrubbed only after detection, and can the Edge Network
  Firewall rules stay on permanently?". OTLand admins report both "down in seconds for hours" and "filtered about 80 %".
- The Standard Client can't use the proxy tricks some big OT servers use (OTCv8's proxy system), so the host's filter
  is our main defence.

## Sources (read 2026-10-04)

- Tempest: tempest.net/vds (the Miami 32 GB configuration, checked in the browser), tempest.net (homepage: "Always-on
  DDoS mitigation"), tempest.net/terms-of-service, tempest.net/cost-optimized; Path as upstream: bgp.he.net; the Miami
  site: PeeringDB (Digital Realty MIA).
- OVHcloud US: api.us.ovhcloud.com/1.0/order/catalog/public/eco?ovhSubsidiary=US (RISE-GAME-1 `24risegame012-us`
  $90/$90/$1,026; RISE-GAME-2 `24risegame022-v1-us` $104), .../baremetalServers (GAME-1 $357),
  .../dedicated/server/datacenter/availabilities (in stock in `vin` and `hil`), eco.us.ovhcloud.com/rise/rise-game-1/,
  docs.ovhcloud.com (game firewall, DDoS), us.ovhcloud.com/legal/service-specific-terms.
- Bloom.host bare-metal, DDoS and terms pages; Vultr api.vultr.com/v2/plans and docs.vultr.com/ddos-protection; Hetzner
  hetzner.com/cloud and docs.hetzner.com; NFOservers order page; DataPacket, Akamai, Gcore, Psychz pages.
- Canary: github.com/opentibiabr/canary/blob/main/docs/hardware-sizing.md. OTLand: threads 298146 (VPS limits, Sept
  2025), Gesior's Tempest note (Sept 2025), 275185 and 262708 (bandwidth). PassMark: cpubenchmark.net. Latency:
  WonderNetwork (Miami-São Paulo, Washington-São Paulo).
