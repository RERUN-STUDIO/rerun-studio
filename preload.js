const { contextBridge, ipcRenderer } = require('electron');
if (location.origin === 'https://rerun-studio.vercel.app') {
  // the page loads again when its language is changed
  addEventListener('DOMContentLoaded', () => ipcRenderer.send('lang', document.documentElement.lang));
  contextBridge.executeInMainWorld({
    func: ask => {
      // keep this: the page only opens as an installed app and shows an install window otherwise; Electron reports itself as a browser tab
      const mm = window.matchMedia.bind(window);
      window.matchMedia = q => mm(q.replace('(display-mode: standalone)', '(min-width: 0px)'));
      window.prompt = (text = '', value = '') => ask(String(text), String(value));
    },
    args: [(text, value) => ipcRenderer.sendSync('prompt', text, value)],
  });
} else if (location.protocol === 'file:') contextBridge.exposeInMainWorld('answer', v => ipcRenderer.send('answer', v));
