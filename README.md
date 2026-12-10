# Kojalytics brand tools

Tools that keep the Koja apps (Kojalytics' builds of the open-source ArtCraft apps) branded:

| File | What it does |
|---|---|
| `rebrand.sh <id> <KojaName>` | Applies the Kojalytics branding to a Craft app (customer-visible text, logos, license check, NOTICE, DMG background) |
| `brand-guard.sh <repo> <id>` | Fails when anything a customer sees still shows ArtCraft, a Craft name, Discord, ArtCraft's links or developer ID, or when the license check is missing |
| `sync-upstream.sh <id> <KojaName>` | Merges ArtCraft's newest release, rebrands, runs the guard and the tests |
| `koja-sync.yml` | Monthly GitHub workflow in each app repo: sync, build, sign and notarize; publishes the Mac build at once as a pre-release (free) and tests the Windows build unsigned |
| `kojalytics-ask.yml`, `kojalytics-approve.yml` | Ask the owner by email whether to sign the Windows build (paid per signature); a reply "Ja" signs and publishes it (`kojalytics-publish.yml`), no reply costs nothing |
| `secure-upstream.sh` | Keeps Kojalytics copies of the ArtCraft code the apps build from (craft-libs, winprint.rs, indd-utils, craft-fonts, pdfcraft, filmcraft), so the apps still build if ArtCraft's repos disappear. Run it after every update from ArtCraft; the emergency switch is in its header |

The apps are MIT/Apache-2.0 licensed by the ArtCraft Team; Kojalytics is not affiliated with,
sponsored or endorsed by the ArtCraft Team. The Kojalytics name and logo are Kojalytics' own.
Inter (fonts/) is licensed under the SIL Open Font License (fonts/OFL-Inter.txt).
