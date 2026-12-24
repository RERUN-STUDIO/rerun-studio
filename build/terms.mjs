// The terms are written once, in terms.html (the app shows the same page at /terms.html). This makes the copies the setups need:
// terms_<language>.rtf for Windows and pkg/<language>.lproj/terms.html for Mac. Start: node build/terms.mjs
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
const dir = new URL('.', import.meta.url), html = readFileSync(new URL('terms.html', dir), 'utf8');
const plain = s => s.replace(/<[^>]+>/g, '').replaceAll('&nbsp;', '\u00a0');
const rtf = s => plain(s).replace(/[\\{}]/g, '\\$&').replace(/[^\x20-\x7e]/g, c => `\\u${c.charCodeAt()}?`);
const style = { h1: '\\b\\fs24 ', h2: '\\b\\fs18\\sb140 ', p: '\\fs18\\sb40 ' };
for (const [, lang, body] of html.matchAll(/<article id="(\w\w)"[^>]*>(.*?)<\/article>/gs)) {
  const parts = [...body.matchAll(/<(h1|h2|p)[^>]*>(.*?)<\/\1>/gs)].map(([, tag, text]) => `{\\pard${style[tag]}${rtf(text)}\\par}`);
  writeFileSync(new URL(`terms_${lang}.rtf`, dir), `{\\rtf1\\ansi\\deff0{\\fonttbl{\\f0\\fswiss Segoe UI;}}\\f0\n${parts.join('\n')}\n}`);
  mkdirSync(new URL(`pkg/${lang}.lproj/`, dir), { recursive: true });
  writeFileSync(new URL(`pkg/${lang}.lproj/terms.html`, dir), `<!doctype html><html lang="${lang}"><meta charset="utf-8"><style>
:root{color-scheme:light dark}body{font:12px/1.5 -apple-system,sans-serif}h1{font-size:16px}h2{font-size:12px;margin:14px 0 2px}p{margin:0}</style>${body}</html>`);
}
