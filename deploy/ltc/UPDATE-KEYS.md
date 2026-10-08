# The Lunaris Client's Update Keys

Every update the Lunaris Client takes is signed on this PC; the client checks the signature before it trusts anything,
so a hacked website or VPS cannot push an update (`deploy/CLIENT-LAUNCH-RESEARCH.md` 1.3).

## The keys

| Key | Signs | Its private half |
|---|---|---|
| `stable-a` | the players' updates (`release-update.ps1 -Channel stable`) | on this PC (`%USERPROFILE%\LunarisOT-signing\update-keys`), protected by Windows for this user |
| `stable-b` | nothing yet: the spare, trusted by every player's client | **offline only**: in the backup on a USB stick |
| `test` | the test channel (our test builds, the owner's test copy) | on this PC; players' clients never trust it |

Made with `deploy\ltc\new-update-key.ps1` (RSA-3072). Only names and fingerprints are ever printed.

## Backups

```powershell
powershell -ExecutionPolicy Bypass -File deploy\ltc\backup-update-keys.ps1 -Out E:\LunarisOT-update-keys.lunbak -RemoveOffline
```

One file, protected by a passphrase you choose (keep it in your password manager), holding every key here and in
`offline\`. `-RemoveOffline` then deletes the spares from this PC once the backup reads back. Do it again after any
new key. A dead PC without this backup means a new key in every player's client: a new download for everyone.

## If stable-a is lost or leaked: the spare takes over

1. Put the spare back on this PC from the backup:
   `backup-update-keys.ps1 -Restore E:\LunarisOT-update-keys.lunbak -Name stable-b`
2. Make the next spare, offline: `new-update-key.ps1 -Name stable-c -Offline`
3. Commit, then build the client to trust the spare and the next spare only (not stable-a), and release it signed with
   the spare, in one command:
   `build-bundle.ps1 -Domain <domain> -Trust stable-b,stable-c -Key stable-b`
   (by hand: `build-ltc.ps1 ... -Trust stable-b,stable-c`, then `release-update.ps1 -Client deploy\out\LunarisClient
   -Channel stable -Key stable-b -Baseline -Zip`). The release step checks that the client trusts the key it signs
   with, and that the release published now checks out with one of our keys.
   (The release build chat, 2026-10-08: by hand, `build-ltc.ps1` now needs the release check's `-ReleaseList` and
   `-ReleaseServer` for a stable build, and `release-update.ps1 -Channel stable` refuses a client without that check's
   stamp beside it, so the one command above is the way: `build-bundle.ps1` gives them. The players' channel carries
   only game files the release list lets through, D101.)
4. Upload the feed (`deploy/DEPLOY.md`, "Give players the client"). Every client takes it with its next update check
   and from then on trusts stable-b and stable-c only: a release signed with stable-a is refused.
5. Make them the defaults, so no later build trusts stable-a again: in the keys folder, a file `stable-trust.txt`
   holding `stable-b,stable-c` and a file `stable-key.txt` holding `stable-b` (build-ltc.ps1 and release-update.ps1
   read them; `-Trust` and `-Key` still win).
6. Back up again (`backup-update-keys.ps1 -Out ... -RemoveOffline`): stable-b now signs, stable-c is the spare.

Rehearsed with throwaway test keys (test, then a spare test-b): `deploy\ltc\feasibility\takeover-run.ps1` (a client
that trusts both takes the spare's release, then refuses one signed with the old key).
