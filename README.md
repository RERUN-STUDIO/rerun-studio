# RERUN STUDIO til Windows og Mac

En Electron-skal, der åbner https://rerun-studio.vercel.app i sit eget vindue. Når siden opdateres, er appen også opdateret. Der skal kun bygges nye filer, når noget i denne mappe ændres.

- `main.js`: vindue, tilladelser, gem-boks og besked ved manglende net
- `preload.js`: får siden til at køre som installeret app (`APP` = login slået til) og leverer `prompt()`
- `prompt.html`: boksen, hvor man skriver et navn

## Setup

- `build/installer.nsh`: den klassiske guide til Windows med sprog, betingelser, valg af drev og mappe, genvej og "Åbn nu". Det valgte sprog går videre til appen.
- `build/mac.sh` og `build/pkg/`: Apples egen installationsguide med betingelser, valg af disk og to felter, genvej og "Åbn bagefter". Den følger Mac'ens sprog.
- `build/terms.html`: betingelserne på fem sprog, skrevet ét sted. `build/terms.mjs` laver dem om til de to guider. Hjemmesiden rerun-studio.vercel.app viser den samme fil som `terms.html`, så læg den op dér også, når teksten ændres.
- `build/check-setup.ps1`: klikker sig igennem Windows-guiden på alle fem sprog og tjekker, hvad den efterlader. Kører ved hver udgivelse.

## Udgiv

1. Læg mappens indhold i et **offentligt** GitHub-repo. Der er ingen nøgler i den. Fra et privat repo kan besøgende ikke hente filerne.
2. Ret `version` i `package.json`, lav et tag med samme nummer, fx `v0.2.0`, og push det. GitHub bygger filerne og udgiver dem samlet, når begge er klar. Er der ingen ledig Mac-maskine, begynder kørslen selv forfra. Stop den under **Actions** med **Cancel workflow**.
3. Links til hjemmesiden, som altid peger på nyeste udgave:
   - Windows: `https://github.com/RERUN-STUDIO/rerun-studio/releases/latest/download/RERUN-STUDIO-Setup.exe`
   - Mac: `https://github.com/RERUN-STUDIO/rerun-studio/releases/latest/download/RERUN-STUDIO.pkg`

## Signering

Filerne er ikke signeret.

- **Windows:** SmartScreen advarer ("Flere oplysninger" og så "Kør alligevel"). Pc'er med Smart App Control slået til afviser filen helt.
- **Mac:** filen afvises, første gang den åbnes. Den tillades under Systemindstillinger > Anonymitet og sikkerhed > "Åbn alligevel".

Med et Apple Developer ID: læg certifikatet i GitHub-hemmelighederne `CSC_LINK` og `CSC_KEY_PASSWORD` og notariseringsnøglen i `APPLE_API_KEY`, `APPLE_API_KEY_ID` og `APPLE_API_ISSUER`, giv dem videre som `env` i `release.yml`, og slet `identity` og `hardenedRuntime` i `package.json`. Selve installationsfilen skal også signeres (`productbuild --sign` i `build/mac.sh`) og notariseres (`xcrun notarytool`). Appen skal da også have en entitlements-fil med `com.apple.security.device.audio-input`.

## Licens

MP3-koderen [lamejs](https://github.com/zhuker/lamejs) 1.2.1 er LGPL-3.0 og pakkes uændret med.

## Byg lokalt

`npm ci`, så `npm start` (prøv), `npm run win` (Windows) eller `npm run mac` (kun på en Mac). På Windows skal mappen ligge på en kort sti, og Smart App Control blokerer bygningen.
