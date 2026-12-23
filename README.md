# RERUN STUDIO til Windows og Mac

En Electron-skal, der åbner https://rerun-studio.vercel.app i sit eget vindue. Når siden opdateres, er appen også opdateret. Der skal kun bygges nye filer, når noget i denne mappe ændres.

- `main.js`: vindue, tilladelser, gem-boks og besked ved manglende net
- `preload.js`: får siden til at køre som installeret app (`APP` = login slået til) og leverer `prompt()`
- `prompt.html`: boksen, hvor man skriver et navn

## Udgiv

1. Læg mappens indhold i et **offentligt** GitHub-repo. Der er ingen nøgler i den. Fra et privat repo kan besøgende ikke hente filerne.
2. Lav et tag, fx `v0.1.0`, og push det. GitHub bygger filerne og lægger hver fil på en release, når den er klar. Stopper Mac-jobbet i køen, så åbn kørslen under **Actions** og vælg **Re-run failed jobs**.
3. Links til hjemmesiden, som altid peger på nyeste udgave:
   - Windows: `https://github.com/RERUN-STUDIO/rerun-studio/releases/latest/download/RERUN-STUDIO-Setup.exe`
   - Mac: `https://github.com/RERUN-STUDIO/rerun-studio/releases/latest/download/RERUN-STUDIO.dmg`

Ved næste udgave: ret `version` i `package.json`, og push et nyt tag.

## Signering

Filerne er ikke signeret.

- **Windows:** SmartScreen advarer ("Flere oplysninger" og så "Kør alligevel"). Pc'er med Smart App Control slået til afviser filen helt.
- **Mac:** første start afvises. Den tillades under Systemindstillinger > Anonymitet og sikkerhed > "Åbn alligevel".

Med et Apple Developer ID: læg certifikatet i GitHub-hemmelighederne `CSC_LINK` og `CSC_KEY_PASSWORD` og notariseringsnøglen i `APPLE_API_KEY`, `APPLE_API_KEY_ID` og `APPLE_API_ISSUER`, giv dem videre som `env` i `release.yml`, og slet `identity` og `hardenedRuntime` i `package.json`. Appen skal da også have en entitlements-fil med `com.apple.security.device.audio-input`.

## Licens

MP3-koderen [lamejs](https://github.com/zhuker/lamejs) 1.2.1 er LGPL-3.0 og pakkes uændret med.

## Byg lokalt

`npm ci`, så `npm start` (prøv), `npm run win` (Windows) eller `npm run mac` (kun på en Mac). På Windows skal mappen ligge på en kort sti, og Smart App Control blokerer bygningen.
