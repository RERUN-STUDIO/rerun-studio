// The shell opens the hosted app: login only works from that address, and a new version of the page needs no new installer.
// The page's own service worker (sw.js) opens it without a connection after the first start.
const { app, BrowserWindow, Menu, dialog, ipcMain, net, protocol, session, shell } = require('electron');
const fs = require('fs'), path = require('path'), { pathToFileURL } = require('url');
const HOME = 'https://rerun-studio.vercel.app';
const LAME = 'https://cdn.jsdelivr.net/npm/lamejs@1.2.1/lame.min.js';
const mac = process.platform === 'darwin';
const isHome = url => URL.canParse(url) && new URL(url).origin === HOME;
let win;

const TEXTS = {
  en: { save: 'Save mix', back: '← Back', home: 'Back to RERUN STUDIO', fail: 'Could not connect', retry: 'Try again', close: 'Close', cancel: 'Cancel',
    online: 'The computer has to be online the first time and when you log in. Check your connection and try again.' },
  da: { save: 'Gem mix', back: '← Tilbage', home: 'Tilbage til RERUN STUDIO', fail: 'Kunne ikke få forbindelse', retry: 'Prøv igen', close: 'Luk', cancel: 'Annullér',
    online: 'Første gang og ved login skal computeren være på internettet. Tjek forbindelsen, og prøv igen.' },
  de: { save: 'Mix speichern', back: '← Zurück', home: 'Zurück zu RERUN STUDIO', fail: 'Keine Verbindung möglich', retry: 'Noch einmal versuchen', close: 'Schließen', cancel: 'Abbrechen',
    online: 'Beim ersten Start und zum Anmelden muss der Computer online sein. Prüfe die Verbindung und versuche es noch einmal.' },
  fr: { save: 'Enregistrer le mix', back: '← Retour', home: 'Retour à RERUN STUDIO', fail: 'Connexion impossible', retry: 'Réessayer', close: 'Fermer', cancel: 'Annuler',
    online: 'L’ordinateur doit être connecté à Internet au premier démarrage et pour se connecter. Vérifiez la connexion, puis réessayez.' },
  es: { save: 'Guardar mix', back: '← Volver', home: 'Volver a RERUN STUDIO', fail: 'No se ha podido conectar', retry: 'Reintentar', close: 'Cerrar', cancel: 'Cancelar',
    online: 'El ordenador tiene que estar conectado a internet la primera vez y para iniciar sesión. Comprueba la conexión e inténtalo de nuevo.' },
};
// the page's language, kept in a file so it is known without a connection; before the page has ever opened, the computer decides
let lang;
const langFile = () => path.join(app.getPath('userData'), 'lang');
// the language chosen in the Windows setup (build/installer.nsh writes it): the page gets it once, before it draws anything
const setupFile = () => path.join(app.getPath('userData'), 'setup-lang');
ipcMain.on('setup-lang', e => { let l; try { l = fs.readFileSync(setupFile(), 'utf8'); } catch {} e.returnValue = Object.hasOwn(TEXTS, l) ? l : ''; });
function firstLang() {
  let kept; try { kept = fs.readFileSync(langFile(), 'utf8'); } catch {}
  const system = (app.getPreferredSystemLanguages()[0] || '').slice(0, 2), country = { DK: 'da', DE: 'de', FR: 'fr', ES: 'es' }[app.getLocaleCountryCode()];
  return [kept, system === 'en' ? '' : system, country].find(l => Object.hasOwn(TEXTS, l)) || 'en';
}

protocol.registerSchemesAsPrivileged([{ scheme: 'rerun', privileges: { standard: true, secure: true } }]);

// two copies would fight over the same saved mixes
if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (win.isMinimized()) win.restore(); win.focus(); });
  app.on('window-all-closed', () => app.quit());
  app.whenReady().then(start);
}

function start() {
  lang = firstLang();
  const s = session.defaultSession;
  // the page asks a CDN for the MP3 encoder; it gets the copy that is packed with the app
  protocol.handle('rerun', () => net.fetch(pathToFileURL(require.resolve('lamejs/lame.min.js')).href));
  s.webRequest.onBeforeRequest({ urls: [LAME] }, (d, cb) => cb({ redirectURL: 'rerun://app/lame.min.js' }));
  // without a title the save dialog shows the page's blob: address
  s.on('will-download', (e, item) => item.setSaveDialogOptions({ title: TEXTS[lang].save, defaultPath: path.join(app.getPath('downloads'), item.getFilename()) }));
  s.setPermissionRequestHandler((wc, perm, cb, d) => cb(isHome(d.requestingUrl)));
  s.setPermissionCheckHandler((wc, perm, origin) => isHome(origin));

  win = new BrowserWindow({ width: 1440, height: 900, backgroundColor: '#000000', webPreferences: { preload: path.join(__dirname, 'preload.js') } });
  win.maximize();
  const wc = win.webContents;
  // the login pages have no way back, so a menu offers one; the app has its own menu bar
  const menu = () => Menu.setApplicationMenu(Menu.buildFromTemplate([
    ...(mac ? [{ role: 'appMenu' }, { role: 'editMenu' }, { role: 'windowMenu' }] : []),
    { label: TEXTS[lang].back, submenu: [{ label: TEXTS[lang].home, accelerator: 'Alt+Left', click: () => { if (!isHome(wc.getURL())) win.loadURL(HOME); } }] }]));
  menu();
  ipcMain.on('lang', (e, l) => {
    if (!isHome(e.senderFrame?.url) || !Object.hasOwn(TEXTS, l)) return;
    fs.rm(setupFile(), { force: true }, () => {});
    lang = l; menu(); win.setMenuBarVisibility(!isHome(wc.getURL()));
    fs.writeFile(langFile(), l, err => { if (err) console.warn('lang', err); });
  });
  wc.on('did-navigate', (e, url) => win.setMenuBarVisibility(!isHome(url)));
  wc.setWindowOpenHandler(({ url }) => { if (url.startsWith('https://')) shell.openExternal(url); return { action: 'deny' }; });
  // a file dropped beside the drop zone must not replace the app
  wc.on('will-navigate', e => { if (!e.url.startsWith('https://')) e.preventDefault(); });
  wc.on('did-fail-load', (e, code, text, url, main) => {
    if (!main || code === -3) return; // -3: replaced by another navigation
    const t = TEXTS[lang], again = dialog.showMessageBoxSync(win, { type: 'warning', title: 'RERUN STUDIO', message: t.fail,
      detail: t.online, buttons: [t.retry, t.close], cancelId: 1 }) === 0;
    again ? win.loadURL(HOME) : app.quit();
  });
  win.loadURL(HOME);
}

// Electron has no prompt(), and the app uses it to name mixes. The page waits until returnValue is set.
ipcMain.on('prompt', (e, text, value) => {
  if (!isHome(e.senderFrame?.url)) { e.returnValue = null; return; }
  let answer = null;
  // without x and y the box opens on the main screen, also when the app is on another one
  const b = win.getBounds(), x = Math.round(b.x + (b.width - 440) / 2), y = Math.round(b.y + (b.height - 190) / 2);
  const p = new BrowserWindow({ parent: win, modal: true, x, y, width: 440, height: 190, useContentSize: true, resizable: false, minimizable: false, maximizable: false,
    title: 'RERUN STUDIO', backgroundColor: '#111111', webPreferences: { preload: path.join(__dirname, 'preload.js') } });
  p.setMenu(null);
  p.webContents.ipc.on('answer', (_, v) => { answer = v; p.close(); });
  p.on('closed', () => { e.returnValue = answer; });
  p.loadFile('prompt.html', { query: { text: String(text), value: String(value), lang, cancel: TEXTS[lang].cancel } });
});
