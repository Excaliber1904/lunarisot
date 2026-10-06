# Code signing with Microsoft Artifact Signing (D72)

Checked against Microsoft's own pages on **2026-10-05** (sources at the end). Artifact Signing is the new name for
"Trusted Signing" / "Azure Code Signing": the same service. Some tools still say "Trusted Signing".

**What it gives us:** the Lunaris Client, `Setup.exe` and the uninstaller carry your name as the publisher instead of
"Unknown publisher", and Windows 11 **Smart App Control** lets them run (it blocks unsigned, unknown programs, with
no way for a player to allow them). SmartScreen still builds trust over weeks of clean installs. Signing doesn't skip
that, but every signed release adds to the same publisher's reputation.

**Deadline:** start **this week**. Microsoft's identity check takes **1 to 20 business days**, and the beta builds
(14-30 Nov) must already be signed with the final identity so that reputation builds before launch on 12 Dec.

---

## Before you start: four checks

| Check | Why |
|---|---|
| **You live in the USA or Canada** | Individual developers outside those two countries can't sign up. Organizations can, but they need a registered business. |
| **A government photo ID** (driver's license, state ID or passport) with your **legal name** | The name on the ID becomes the publisher name players see. |
| **Proof of address, if your ID has no address or an old one:** a utility bill or bank statement from the last 3 months, with your name, address and date on page 1 | The check compares your Azure address to your documents. |
| **A phone with a camera and the Microsoft Authenticator app** (free, App Store / Google Play), plus a credit card | You scan your ID and a selfie on the phone, and Authenticator stores the "Verified ID" you share with Microsoft. Azure needs a card on file. |

**What players will see (public):** your **legal first and last name, city, state and country** in the program's
Properties > Digital Signatures and in Windows' prompts. Your street, postal code and e-mail are **not** shown (keep
the two "include" boxes unticked in Part E). The certificate can't say "LunarisOT": Microsoft allows no custom
names, and a DBA doesn't count for individuals (N-12 in `WEBSITE-WORDING-REVIEW.md`).

**Keeping your name off (owner, 2026-10-05: doesn't want players to see name and location):** a public
signature always names a verified legal identity (CA/Browser Forum rules), so the only way to keep it off is a
**business entity**. See "Privacy options" at the end. Parts A and B are fine either way (an Individual billing
account can still validate an organization later); **hold Part C until the choice is made**.

**Cost:** **$9.99 a month** (Basic: 5,000 signatures a month, far more than we use; $0.005 each above that).
Billing starts **the moment you create the Artifact Signing account (Part C)** and isn't prorated: the first month
is charged in full whatever the day. So do Parts C and D on the same day.

---

## Part A: an Azure account with a paid subscription (about 15 minutes)

Artifact Signing **does not work on free, trial or sponsored subscriptions**, so skip "Try Azure for free" and go
straight to Pay-As-You-Go.

1. Pick the sign-in e-mail. **Recommended: an address only you read**, such as `payments@lunarisot.com` (it
   already holds PayPal and Stripe) or your personal Gmail. Not `support@`, because staff may share that inbox
   later. **You must use this same e-mail for the ID check in Part D.** A mismatch is the most common failure.
2. Go to **https://azure.microsoft.com/pricing/purchase-options/pay-as-you-go** and choose **Start / Sign up for
   pay-as-you-go**. Sign in with that e-mail, or make a Microsoft account for it.
3. On the "About you" page:
   - **Account type: Individual** (not Company / Organization). This can't be changed later.
   - **First and last name exactly as on your ID** (same spelling, middle name if the ID has one).
   - **Address exactly as on your ID or your proof of address.**
4. Verify your phone, add the card and accept the agreement. Microsoft may hold about $1 on the card for a moment.
5. Turn on **two-step sign-in** if Azure asks (it requires it for the portal anyway).
6. **Check the billing account** (this decides whether Part D works): in the portal (**https://portal.azure.com**),
   search **Cost Management + Billing** > your billing account > **Properties**. Check that:
   - **Account type** = **Individual**;
   - **Name** = your legal name as on the ID;
   - **Sold-to address** = your address.
   Fix anything wrong **here, now**: Part D copies these fields and won't let you edit them there.
7. Optional but recommended: **Cost Management > Budgets > Add**, a monthly budget of **$15** with an e-mail alert,
   so a surprise charge can't go unnoticed.

## Part B: turn on the service in your subscription (2 minutes)

1. Portal > search **Subscriptions** > click your subscription ("Azure subscription 1" or similar).
2. Left menu **Settings > Resource providers**. Search **Microsoft.CodeSigning**, select it and click **Register**.
   Wait until it says **Registered** (refresh after a minute).

## Part C: create the Artifact Signing account (2 minutes; **billing starts here**)

1. Portal > search **Artifact Signing Accounts** > **Create**.
2. Fill in:
   - **Subscription:** yours;
   - **Resource group:** **Create new** > `lunarisot-signing`;
   - **Account name:** `lunarisotsign` (3-24 letters/digits, must be unique worldwide; if taken, try
     `lunarisotsign2`);
   - **Region:** **East US**;
   - **Pricing:** **Basic**.
3. **Review + Create** > **Create** > **Go to resource**.
4. **Give yourself the two signing roles.** Being the subscription's Owner is **not** enough; without them the
   buttons stay grey. In the account: left menu **Access control (IAM)** > **Add** > **Add role assignment**. Search
   **Artifact Signing Identity Verifier**, select it, **Next**, **+ Select members**, pick yourself, **Review +
   assign**. Repeat for **Artifact Signing Certificate Profile Signer**. Wait 2-5 minutes and refresh the page.

## Part D: the identity check (about 20 minutes, then 1-20 business days)

Do this somewhere bright, with the ID on a plain dark surface: no flash, no glare, nothing covering it, the whole
card in the photo with a margin.

1. In the account: **Objects > Identity validations**.
2. Switch the dropdown from **Organization** to **Individual** > **New Identity** > **Public**.
3. **Billing account:** pick yours. The form fills itself (name, e-mail, address) and is read-only. If anything is
   wrong, stop and fix it in Part A step 6, then start again.
4. Look at the **Certificate subject preview**: it should read like `CN=Your Name, O=Your Name, L=City, S=State,
   C=US`. Then click **Create**. The status becomes **In Progress**.
5. When the status changes to **Action Required** (minutes to a day; an e-mail comes too), click your name > the
   link under **"Please complete your verification here"**. Sign in with **the same e-mail as Part A**.
6. **Get verified here through our trusted ID-verifiers** > the partner (**AU10TIX**) > **Let's Begin**.
7. Enter the same e-mail, type the PIN they e-mail you, and give your phone number > **Start**.
8. A QR code shows on the PC: **scan it with your phone's camera**, keep the PC page open, tap **Start** on the
   phone, then photograph your ID (front and back if asked) and take the selfie.
9. When the phone says it's done, tap **Open Authenticator**. Back on the PC, scan the next QR code **in
   Authenticator** > **Add** (saves your Verified ID).
10. The PC shows **"Present your Verified ID"**: scan that QR code in Authenticator > choose the **Verifiable
    Credential** > **Share**.
11. The PC shows **Verification Successful**. After a few minutes the portal shows **Completed**, or it stays **In
    Progress** while Microsoft reviews (up to 20 business days; an e-mail asks if they need more documents, and you
    get 3 upload tries).

**If it fails:**
- **"You don't have permission to access this page":** you're signed in with a different e-mail than the request.
- **"Address/name doesn't match" or "FaceCheck failed":** delete the identity validation in the portal, remove
  the Verified ID from Authenticator, fix the billing details (Part A step 6), and make a new request in better
  light.
- **Authenticator errors:** close every copy of Authenticator, update it, and turn off any VPN or weak Wi-Fi. Try
  another browser or phone.

## Part E: the certificate profile (2 minutes, once Part D says **Completed**)

1. In the account: **Objects > Certificate profiles** > **Create** > **Public Trust**.
2. **Name:** `lunarisclient`. **Verified CN and O:** pick your completed identity. Leave **Include street address**
   and **Include postal code** **unticked**. Keep **Program Type = None**.
3. **Create.**
4. **Send me these four values** (none are secret):
   - the account name (`lunarisotsign`);
   - the profile name (`lunarisclient`);
   - the region (East US);
   - your **Subscription ID** (Subscriptions page).

That's all of yours. **Never** send me a password, a recovery code or a picture of your ID.

---

## Part F: what I (a client chat) do next, with your OK for each download

Our "no implicit downloads" rule applies: I list each download and wait for your yes.

1. **Downloads to approve:**
   - **Artifact Signing Client Tools** (Microsoft's MSI, via `winget install -e --id
     Microsoft.Azure.ArtifactSigningClientTools`; it brings the matching SignTool, the signing plug-in "dlib" and
     the .NET 8 runtime);
   - **Azure CLI** (Microsoft, for the one-time `az login` that lets SignTool use your account).
   - We already have Windows SDK SignTool 10.0.26100.
2. **`deploy/ltc/signing/metadata.json`** (no secrets): endpoint `https://eus.codesigning.azure.net`, account
   `lunarisotsign`, profile `lunarisclient`.
3. **You run `az login` once** (a browser window opens and you sign in). After that the build signs with no
   password stored anywhere in the repo.
4. **Wire it into the build:**
   - sign `LunarisClient.exe` and `LunarisClientDX.exe` **before** their hashes go into the update manifest;
   - turn on the `SignTool` lines and `SignedUninstaller=yes` in `deploy/ltc/installer/LunarisOT.iss` (Setup,
     the uninstaller and its temporary copies);
   - every signature uses SHA-256 and Microsoft's timestamp `http://timestamp.acs.microsoft.com`. The certificates
     last only 3 days, so **a signature without a timestamp would stop working after 3 days**;
   - a verify gate (`signtool verify /pa /v` plus a publisher check) stops the build if anything is unsigned.
5. **Test** on a clean Windows profile with Smart App Control in evaluation/on, then the first signed release.

**The Standard Client** (CipSoft's patched exe) stays unsigned on purpose: signing it would put your name on
CipSoft's program.

## Later: renewal (yearly)

The identity check expires. Microsoft e-mails you **60 days before**; click **Renew** on the identity validation
(another 1-20 business days, possibly new documents). **If it lapses, signing stops.** Certificates themselves renew
automatically every few days; nothing to do there. Deleting the account or the profile stops signing, though files
signed before stay valid.

---

## Privacy options (owner decision, open)

**Where players see it:** our Setup runs without admin (`PrivilegesRequired=lowest`), so there's no UAC "Verified
publisher" prompt. The name shows in the SmartScreen warning (while reputation is new), in Properties > Digital
Signatures, and to antivirus tools. The city and state show two clicks further in (View Certificate). It's public and
permanent: every file signed carries it, and anyone who looks can read it.

| Option | Certificate shows | Cost | Time | Notes |
|---|---|---|---|---|
| **1. Individual** (this guide as written) | your legal name, city, state, US | $9.99/month | 1-20 business days | Fastest. No way to hide or rename: no custom CN/O, and the city/state come from the address on your ID. |
| **2a. LLC + Artifact Signing (organization)** | "LunarisOT LLC" (exact registered name), the LLC's city/state, US | LLC fees + $9.99/month | LLC days-weeks, then 1-20 business days | **Likely refused for a new LLC:** Microsoft staff have said organizations need **3+ years of verifiable history** (Q&A, 2024). Current docs don't repeat it: UNVERIFIED, but don't count on it. |
| **2b. LLC + an OV certificate from a CA** (Sectigo, SSL.com, Certum...) | "LunarisOT LLC", the LLC's city/state, US | LLC fees + about $250-400/year (cloud signing or a USB key included) | LLC + EIN + a public business listing (often a free DUNS number, up to ~30 days) + CA check (days) | **The reliable way to keep your name off.** With a registered-agent address in a privacy-friendly state (Wyoming, New Mexico, Delaware), the certificate shows the agent's city, not yours, and the state registry doesn't list members. You still pass an ID check, but privately, not on the certificate. |
| 3. Don't sign | "Unknown publisher" | $0 | none | Smart App Control blocks the client outright, and the updater makes signing a hard gate. Not recommended. |
| Ruled out: Microsoft Store | your Store display name | free | | Microsoft signs Store packages, but our self-updater and CipSoft's art make the Store a poor fit (policy and IP risk). |

**If you pick an LLC:**
- Ask the accountant/lawyer already on the to-do list: an out-of-state LLC run from your home state may also need
  registering there (fees), and Stripe and PayPal would move from "unregistered business / sole proprietorship" to
  the LLC.
- The beta (14-30 Nov) is tight: the beta could ship with the LLC certificate if it's ready in time, or unsigned to a
  small group. Changing identity later resets SmartScreen reputation, so **don't sign with option 1 first and switch
  later** unless you accept that reset.

---

## Sources (read 2026-10-05)

- Quickstart (prerequisites, regions, individual identity check, certificate profile):
  https://learn.microsoft.com/azure/artifact-signing/quickstart
- Roles: https://learn.microsoft.com/azure/artifact-signing/tutorial-assign-roles
- SignTool integration (Client Tools, metadata.json, timestamp):
  https://learn.microsoft.com/azure/artifact-signing/how-to-signing-integrations
- FAQ (no free/trial subscriptions, ID check errors, no custom CN/O):
  https://learn.microsoft.com/azure/artifact-signing/faq
- Renewal: https://learn.microsoft.com/azure/artifact-signing/how-to-renew-identity-validation
- Pricing (Basic $9.99, Premium $99.99, billing from account creation, not prorated):
  https://azure.microsoft.com/pricing/details/artifact-signing/
- SmartScreen with Artifact Signing (no instant trust; reputation per identity):
  https://learn.microsoft.com/windows/apps/package-and-deploy/code-signing-options
- An individual billing account can't be switched to an organization one (Microsoft Q&A):
  https://learn.microsoft.com/answers/a/12892402
