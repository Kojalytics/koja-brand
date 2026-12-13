# Kojalytics brand tools

Tools that keep the Koja apps (Kojalytics' builds of the open-source ArtCraft apps, and Koja Mail
from UCS Labs' MailCraft) branded:

| File | What it does |
|---|---|
| `rebrand.sh <id> <KojaName>` | Applies the Kojalytics branding to a Craft app (customer-visible text, logos, license check, NOTICE, DMG background) |
| `apps.sh` | Where each app comes from (`storytold/<id>`, or `UCSLabs/mailcraft`) and its original name |
| `patches/<id>.sh` | What one app needs beyond the general rules (Koja Mail: UCS Labs marks out, no self-update or reports, Help on kojalytics.com) |
| `patches/<id>.keep` | Texts that name a file or folder and keep the app's one-word name when it gets its kojalytics.com name (Koja Motion's "EffectKoja Auto-Save" folder beside each project) |
| `brand-guard.sh <repo> <id>` | Fails when anything a customer sees still shows ArtCraft, a Craft name, Discord, ArtCraft's links or developer ID, or when the license check is missing |
| `sync-upstream.sh <id> <KojaName>` | Merges the original's newest release, rebrands, runs the guard and the tests |
| `koja-sync.yml` | Monthly GitHub workflow in each app repo: sync, build, sign and notarize; publishes the Mac build at once as a pre-release (free) and tests the Windows build unsigned |
| `kojalytics-ask.yml`, `kojalytics-approve.yml` | Ask the owner by email whether to sign the Windows build (paid per signature); a reply "Ja" signs and publishes it (`kojalytics-publish.yml`), no reply costs nothing |
| `secure-upstream.sh` | Keeps Kojalytics copies of the ArtCraft code the apps build from (craft-libs, winprint.rs, indd-utils, craft-fonts, pdfcraft, filmcraft) and of UCS Labs' winit (Koja Mail), so the apps still build if those repos disappear: the app workflows switch to these copies on their own when ArtCraft or UCS Labs do not answer (`force_kojalytics_copies` in kojalytics-windows.yml tests it). It runs by itself twice a month, on the 8th and the 22nd (`.github/workflows/secure-upstream.yml`, token `KOJA_UPSTREAM_TOKEN`) |

The apps are MIT/Apache-2.0 licensed by the ArtCraft Team; Kojalytics is not affiliated with,
sponsored or endorsed by the ArtCraft Team. Koja Mail is based on MailCraft (MIT/Apache-2.0, the
MailCraft contributors); Kojalytics is not affiliated with UCS Labs or UCS Care Group Limited. The Kojalytics name and logo are Kojalytics' own.
Inter (fonts/) is licensed under the SIL Open Font License (fonts/OFL-Inter.txt).
