// The shell opens the hosted app: login only works from that address, and a new version of the page needs no new installer.
// The page's own service worker (sw.js) opens it without a connection after the first start.
const { app, BrowserWindow, Menu, dialog, ipcMain, net, protocol, session, shell } = require('electron');
const path = require('path'), { pathToFileURL } = require('url');
const HOME = 'https://rerun-studio.vercel.app';
const LAME = 'https://cdn.jsdelivr.net/npm/lamejs@1.2.1/lame.min.js';
const mac = process.platform === 'darwin';
const isHome = url => URL.canParse(url) && new URL(url).origin === HOME;
let win;

protocol.registerSchemesAsPrivileged([{ scheme: 'rerun', privileges: { standard: true, secure: true } }]);

// two copies would fight over the same saved mixes
if (!app.requestSingleInstanceLock()) app.quit();
else {
  app.on('second-instance', () => { if (win.isMinimized()) win.restore(); win.focus(); });
  app.on('window-all-closed', () => app.quit());
  app.whenReady().then(start);
}

function start() {
  const s = session.defaultSession;
  // the page asks a CDN for the MP3 encoder; it gets the copy that is packed with the app
  protocol.handle('rerun', () => net.fetch(pathToFileURL(require.resolve('lamejs/lame.min.js')).href));
  s.webRequest.onBeforeRequest({ urls: [LAME] }, (d, cb) => cb({ redirectURL: 'rerun://app/lame.min.js' }));
  // without a title the save dialog shows the page's blob: address
  s.on('will-download', (e, item) => item.setSaveDialogOptions({ title: 'Gem mix', defaultPath: path.join(app.getPath('downloads'), item.getFilename()) }));
  s.setPermissionRequestHandler((wc, perm, cb, d) => cb(isHome(d.requestingUrl)));
  s.setPermissionCheckHandler((wc, perm, origin) => isHome(origin));

  win = new BrowserWindow({ width: 1440, height: 900, backgroundColor: '#000000', webPreferences: { preload: path.join(__dirname, 'preload.js') } });
  win.maximize();
  const wc = win.webContents;
  // the login pages have no way back, so a menu offers one; the app has its own menu bar
  Menu.setApplicationMenu(Menu.buildFromTemplate([
    ...(mac ? [{ role: 'appMenu' }, { role: 'editMenu' }, { role: 'windowMenu' }] : []),
    { label: '← Tilbage', submenu: [{ label: 'Tilbage til RERUN STUDIO', accelerator: 'Alt+Left', click: () => { if (!isHome(wc.getURL())) win.loadURL(HOME); } }] }]));
  wc.on('did-navigate', (e, url) => win.setMenuBarVisibility(!isHome(url)));
  wc.setWindowOpenHandler(({ url }) => { if (url.startsWith('https://')) shell.openExternal(url); return { action: 'deny' }; });
  // a file dropped beside the drop zone must not replace the app
  wc.on('will-navigate', e => { if (!e.url.startsWith('https://')) e.preventDefault(); });
  wc.on('did-fail-load', (e, code, text, url, main) => {
    if (!main || code === -3) return; // -3: replaced by another navigation
    const again = dialog.showMessageBoxSync(win, { type: 'warning', title: 'RERUN STUDIO', message: 'Kunne ikke få forbindelse',
      detail: 'Første gang og ved login skal computeren være på internettet. Tjek forbindelsen, og prøv igen.', buttons: ['Prøv igen', 'Luk'], cancelId: 1 }) === 0;
    again ? win.loadURL(HOME) : app.quit();
  });
  win.loadURL(HOME);
}

// Electron has no prompt(), and the app uses it to name mixes. The page waits until returnValue is set.
ipcMain.on('prompt', (e, text, value) => {
  if (!isHome(e.senderFrame?.url)) { e.returnValue = null; return; }
  let answer = null;
  const p = new BrowserWindow({ parent: win, modal: true, width: 440, height: 190, useContentSize: true, resizable: false, minimizable: false, maximizable: false,
    title: 'RERUN STUDIO', backgroundColor: '#111111', webPreferences: { preload: path.join(__dirname, 'preload.js') } });
  p.setMenu(null);
  p.webContents.ipc.on('answer', (_, v) => { answer = v; p.close(); });
  p.on('closed', () => { e.returnValue = answer; });
  p.loadFile('prompt.html', { query: { text: String(text), value: String(value) } });
});
