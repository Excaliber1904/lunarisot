<?php
// The trust pages (LunarisOT launch plan, Phase 2): rules, terms, refunds, privacy and where the money goes.
// Owner decisions they follow: D6 (clients and helpers), D7 (pillars), D12 (VIP), D14 (providers), D15 (prices),
// D17 (Founder packs), D18 (multi-client, real-money trading, refunds). Plain language; NOT legal advice: the owner
// reviews them (and may have them checked) before going live.
//
// setup/myaac-bootstrap.php adds each page when it is missing and replaces MyAAC's default rules. After that the
// pages are edited in Admin > Pages, and the bootstrap leaves them alone.

$contact = '{% if config.lua.ownerEmail %}<a href="mailto:{{ config.lua.ownerEmail }}">{{ config.lua.ownerEmail }}</a>{% else %}the support address on this page (published before the launch){% endif %}';

return [
	'rules' => ['Server Rules', <<<HTML
<!-- lunarisot-trust v1 -->
<p>These rules keep {{ config.lua.serverName }} fair and friendly. Staff decide on warnings, bans and deletions depending on how serious a case is.</p>
<h3>1. Play the Game Yourself</h3>
<ul>
<li>Bots, cavebots, macros and any program that plays for you are banned.</li>
<li>Allowed: the official client, and the Lunaris Client with its built-in Helper (both on the Downloads page).</li>
<li><b>The Helper</b> may heal and cure you, use potions, runes and food, keep you hasted or shielded, put your ring and amulet back on, change gold, skin corpses, train your magic level with a spell and start your next exercise weapon. <b>Attacking monsters with it (auto-target, spells and runes) is allowed only while you are at the keyboard:</b> it stops by itself after 5 minutes without keyboard or mouse, never walks, never attacks players and waits in arenas. After 15 minutes away everything stops but exercise training.</li>
<li><b>Multi-client:</b> at most <b>2 characters online at the same time</b> per person, and each one played by hand.</li>
<li>Using a bug on purpose (copying items, reaching places you shouldn't) gets you banned, and what you gained is removed. Report bugs instead: finding one is welcome.</li>
</ul>
<h3>2. Names</h3>
<ul>
<li>No names that insult, are racist, sexual or hateful, or look like staff (GM, CM, God, Admin, Support).</li>
<li>Such characters are renamed or deleted.</li>
</ul>
<h3>3. Behaviour</h3>
<ul>
<li>No harassment, hate speech, threats, spam, or advertising for other servers.</li>
<li>Never pretend to be staff. <b>Staff never ask for your password.</b></li>
</ul>
<h3>4. Accounts and Trading</h3>
<ul>
<li>Keep your password to yourself. If you share your account, what happens to it is your responsibility.</li>
<li><b>Real-money trading is forbidden:</b> selling or buying characters, items or gold for real money outside the game gets the accounts involved banned.</li>
<li>Trades inside the game are your own choice: staff do not return items or gold lost to scams.</li>
</ul>
<h3>5. PvP</h3>
<p>On this world (Optional PvP) players cannot attack each other outside arenas.</p>
<h3>6. Appeals</h3>
<p>Write to {$contact} with your character name. Staff answer every appeal.</p>
HTML],

	'terms' => ['Terms of Service', <<<HTML
<!-- lunarisot-trust v1 -->
<p>By creating an account or buying anything on {{ config.lua.serverName }} you agree to these terms, the <a href="/rules">Server Rules</a> and the <a href="/refunds">refund policy</a>. They are written in plain words; if something is unclear, ask us.</p>
<h3>Who We Are</h3>
<p>{{ config.lua.serverName }} is an independent fan-made game server. It is not made, endorsed or supported by CipSoft GmbH. Tibia is a trademark of CipSoft GmbH.</p>
<h3>Your Account</h3>
<ul>
<li>You must be at least 13 years old. If you are under 18, ask a parent before you buy anything.</li>
<li>You are responsible for your account and password. One person may own several accounts; the multi-client limit in the rules still applies.</li>
</ul>
<h3>Lunari, VIP and Founder Packs</h3>
<ul>
<li>Lunari are store coins for use on {{ config.lua.serverName }} only. They have no cash value, cannot be exchanged back for money, and cannot be moved to another account.</li>
<li>VIP gives the perks listed on the <a href="/vip">VIP page</a> while it lasts. Everyone plays with premium for free.</li>
<li>Founder packs are sold only until the launch; their exclusive items are never sold or given again.</li>
<li>Money can't buy power you can't earn by playing. We may change the game, including the store, but we don't take away what you bought except under the refund policy or for breaking the rules.</li>
</ul>
<h3>The Server</h3>
<ul>
<li><b>We never wipe characters after the launch.</b> The beta before the launch may be reset.</li>
<li>The server restarts daily and may be down for maintenance or problems. We don't pay compensation for downtime, but we tell you in the news when something big happens.</li>
<li>Accounts that break the rules can be banned or closed without a refund.</li>
</ul>
<h3>Changes</h3>
<p>If these terms change, we post it in the news before the change applies.</p>
<h3>Contact</h3>
<p>{$contact}</p>
HTML],

	'refunds' => ['Refunds and Chargebacks', <<<HTML
<!-- lunarisot-trust v1 -->
<h3>Refunds</h3>
<ul>
<li><b>Lunari you have not spent</b> can be refunded within <b>14 days</b> of buying them. Write to {$contact} with your order number (it starts with LN-, see <a href="/coins">Buy Lunari</a>).</li>
<li>Lunari already spent, VIP time that has started, and store items can't be refunded.</li>
<li><b>Founder packs</b> can be refunded until the launch. After they are delivered in the game, they can't.</li>
<li>Card and PayPal refunds go back to the same card or account. Crypto refunds go to a wallet address you give us, in the same coin, minus the network fee.</li>
<li>Bought the wrong pack by mistake? Write to us within 14 days and we sort it out.</li>
</ul>
<h3>Chargebacks and Disputes</h3>
<p>Please write to us before asking your bank or PayPal to reverse a payment: we answer faster, and it costs nobody a fee.</p>
<ul>
<li>When a payment is reversed, the Lunari from it are taken back.</li>
<li>If they were already spent, the account is locked until the case is closed. If the case is closed in our favour, the account is unlocked and the Lunari come back.</li>
<li>We keep a record of every purchase and what was delivered, so we can answer disputes.</li>
</ul>
<p><i>Nothing here limits rights the law gives you.</i></p>
HTML],

	'privacy' => ['Privacy', <<<HTML
<!-- lunarisot-trust v2 -->
<h3>What We Store</h3>
<ul>
<li>Your account: e-mail address, password (stored scrambled, never readable), country if you give one, and when you created the account and last logged in.</li>
<li>Your characters and everything in the game.</li>
<li>IP addresses of logins and purchases, to stop cheating, fraud and attacks.</li>
<li>Purchases: order number, what you bought, the amount, the payment provider's reference and what was delivered.</li>
</ul>
<p><b>We never see or store card numbers or bank details.</b> Payments are handled by Stripe, PayPal and NOWPayments under their own privacy policies.</p>
<h3>Why</h3>
<p>To run the game, keep it fair, answer support, and answer payment disputes.</p>
<h3>Who Else Sees It</h3>
<p>Only the payment providers (for your payment), our hosting company (the server it runs on) and Discord: our Discord server shows what the website already shows (news, deaths from level 150, Hall of Fame firsts, players online) and, in a staff-only channel, anti-bot flags to review (character name and reason). Never IP addresses, e-mail addresses or payment details.</p>
<p>Every picture on our pages, outfits included, comes from our own server: no picture service sees your visit. We never sell or share your data for advertising.</p>
<h3>Cookies</h3>
<p>The website uses one cookie to keep you logged in. No advertising or tracking cookies.</p>
<h3>How Long We Keep It</h3>
<p>Account and game data: as long as the account exists. Purchase records: as long as needed for disputes and taxes.</p>
<h3>Your Choices</h3>
<p>Write to {$contact} to get a copy of your data or to delete your account. Deleting an account removes its characters; purchase records are kept as long as the law requires.</p>
HTML],

	'where-your-money-goes' => ['Where Your Money Goes', <<<HTML
<!-- lunarisot-trust v1 -->
<p>{{ config.lua.serverName }} has no investors and no ads. It runs on the players who buy Lunari, VIP and Founder packs. This is what that money pays for:</p>
<ul>
<li><b>The Server</b>: a fast machine with protection against DDoS attacks, so the game stays online. This is the biggest cost, every month.</li>
<li><b>Staying Safe</b>: backups, monitoring and the domain.</li>
<li><b>Finding New Players</b>: advertising on server lists around the launch.</li>
<li><b>Making the Game Better</b>: development and testing time, events, and later a second world.</li>
</ul>
<h3>What Money Can't Buy</h3>
<ul>
<li>No gear, damage or power you can't earn by playing.</li>
<li>Loyalty comes from time played, never from buying.</li>
<li>Everyone plays with premium for free. VIP adds comfort and a small experience bonus (all listed on the <a href="/vip">VIP page</a>), never gear or damage.</li>
</ul>
<p>Thank you for keeping {{ config.lua.serverName }} online.</p>
HTML],
];
