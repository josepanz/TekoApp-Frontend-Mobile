// Regenera los PDFs (ejecutivo y completo) y MANIFEST.sha256, y copia openspec/ecosystem/ a los repos hermanos.
// Uso (desde esta carpeta): npm install && node sync.mjs [--pdf-only]
import { createHash } from 'node:crypto';
import { cpSync, existsSync, readdirSync, readFileSync, statSync, writeFileSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { Marked } from 'marked';
import { chromium } from 'playwright-core';

const TOOLS = dirname(fileURLToPath(import.meta.url));
const ECO = resolve(TOOLS, '..');
const REPOS = ['TekoApp-Backend', 'TekoApp-Frontend-Web', 'TekoApp-Frontend-Mobile'];
// Dos PDFs: el ejecutivo (para compartir, sin detalle técnico) y el completo (todos los .md, con detalle).
const DOCS = [
  {
    file: 'teko-ecosystem-ejecutivo.pdf',
    title: 'TEKO — Resumen ejecutivo',
    subtitle: 'Resumen ejecutivo del ecosistema',
    parts: ['executive-summary.md'],
  },
  {
    file: 'teko-ecosystem-completo.pdf',
    title: 'TEKO — Documento completo del ecosistema',
    subtitle: 'Documento completo del ecosistema: visión, estado, hoja de ruta y detalle técnico',
    parts: [
      'vision.md',
      'current-state.md',
      'roadmap.md',
      'e2e-master-plan.md',
      'gitflow.md',
      'qa-doc-standard.md',
      'dinelco-checkout-spec.md',
    ],
  },
];
const SKIP = new Set(['node_modules', '.render.html']);

const slug = (s) =>
  s
    .toLowerCase()
    .normalize('NFD')
    .replace(/[̀-ͯ]/g, '')
    .replace(/<[^>]+>/g, '')
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-|-$/g, '');

function buildHtml(doc) {
  const PARTS = doc.parts;
  const multi = PARTS.length > 1;
  const toc = [];
  const sections = PARTS.map((file, i) => {
    const partId = `part-${file.replace('.md', '')}`;
    const marked = new Marked();
    marked.use({
      renderer: {
        code({ text, lang }) {
          if (lang === 'mermaid') return `<div class="mermaid">${text}</div>`;
          const esc = text.replace(/&/g, '&amp;').replace(/</g, '&lt;');
          return `<pre><code>${esc}</code></pre>`;
        },
        heading({ tokens, depth }) {
          const html = this.parser.parseInline(tokens);
          const id = depth === 1 ? partId : `${partId}--${slug(html)}`;
          if (depth === 2 || (multi && depth === 1)) toc.push({ depth, html, id, part: i + 1 });
          return `<h${depth} id="${id}">${html}</h${depth}>`;
        },
        link({ href, tokens }) {
          const text = this.parser.parseInline(tokens);
          const md = PARTS.find((p) => href === p || href === `./${p}`);
          if (md) return `<a href="#part-${md.replace('.md', '')}">${text}</a>`;
          return `<a href="${href}">${text}</a>`;
        },
      },
    });
    const body = marked.parse(readFileSync(join(ECO, file), 'utf8'));
    return `<section class="part">${body}</section>`;
  });

  const logo = resolve(ECO, '../../brand/logo.png');
  const logoTag = existsSync(logo) ? `<img class="logo" src="${pathToFileURL(logo)}" alt="TEKO">` : '';
  const tocHtml = toc
    .map(
      (t) =>
        `<li class="${multi && t.depth === 2 ? 'd2' : 'd1'}"><a href="#${t.id}">${t.html}</a></li>`,
    )
    .join('');
  const today = new Date().toISOString().slice(0, 10);

  return `<!DOCTYPE html><html lang="es"><head><meta charset="utf-8">
<base href="${pathToFileURL(ECO)}/">
<title>${doc.title}</title>
<style>
  @page { size: A4; margin: 18mm 16mm 18mm 16mm; }
  :root { --primary:#1e7e34; --accent:#17BEBB; --ink:#1f2933; --muted:#5f6b7a; --line:#d9dee5; }
  body { font-family: "Segoe UI", Roboto, Arial, sans-serif; color: var(--ink); font-size: 10.5pt; line-height: 1.5; }
  .cover { height: 245mm; display:flex; flex-direction:column; justify-content:center; page-break-after: always; }
  .cover .logo { width: 70mm; margin-bottom: 14mm; }
  .cover h1 { font-size: 30pt; margin: 0; color: var(--primary); border: 0; }
  .cover .sub { font-size: 14pt; color: var(--muted); margin-top: 4mm; }
  .cover .meta { margin-top: 18mm; font-size: 10pt; color: var(--muted); border-left: 3px solid var(--accent); padding-left: 4mm; }
  .toc { page-break-after: always; }
  .toc ul { list-style: none; padding: 0; }
  .toc li.d1 { font-weight: 600; margin-top: 3mm; }
  .toc li.d2 { margin-left: 6mm; font-size: 9.5pt; }
  .toc a { color: var(--ink); text-decoration: none; }
  .part { page-break-before: always; }
  h1 { font-size: 20pt; color: var(--primary); border-bottom: 2px solid var(--accent); padding-bottom: 2mm; }
  h2 { font-size: 14pt; color: var(--primary); margin-top: 8mm; page-break-after: avoid; }
  h3 { font-size: 12pt; page-break-after: avoid; }
  a { color: #0b6e6c; }
  table { border-collapse: collapse; width: 100%; margin: 3mm 0; font-size: 9pt; }
  th, td { border: 1px solid var(--line); padding: 1.5mm 2mm; vertical-align: top; text-align: left; }
  th { background: #eef6f0; }
  tr { page-break-inside: avoid; }
  code { font-family: Consolas, monospace; font-size: 8.8pt; background: #f3f5f7; padding: 0 1mm; border-radius: 2px; }
  pre { background: #f3f5f7; padding: 3mm; overflow-wrap: anywhere; white-space: pre-wrap; font-size: 8.5pt; page-break-inside: avoid; }
  pre code { background: none; padding: 0; }
  blockquote { margin: 3mm 0; padding: 2mm 4mm; border-left: 3px solid var(--accent); background: #f2fbfb; color: #334; }
  img { max-width: 100%; display: block; margin: 4mm auto; page-break-inside: avoid; }
  .mermaid { text-align: center; margin: 4mm 0; page-break-inside: avoid; }
  .mermaid svg { max-width: 100%; max-height: 120mm; height: auto; }
</style></head><body>
<div class="cover">${logoTag}
  <h1>TEKO</h1>
  <div class="sub">${doc.subtitle}</div>
  <div class="meta">Edición del ${today}<br>
  Marketplace · Enterprise · Academy · Fundación<br>
  Documento confidencial — © José Panza. Todos los derechos reservados</div>
</div>
<nav class="toc"><h1>Índice</h1><ul>${tocHtml}</ul></nav>
${sections.join('\n')}
<script src="tools/vendor/mermaid.min.js"></script>
<script>
  mermaid.initialize({ startOnLoad: false, securityLevel: 'loose', theme: 'neutral', themeVariables: { fontSize: '15px' },
    flowchart: { htmlLabels: true, useMaxWidth: true } });
  mermaid.run({ querySelector: '.mermaid' }).then(() => { window.__done = true; })
    .catch((e) => { window.__error = String(e); window.__done = true; });
</script></body></html>`;
}

async function launch() {
  for (const opts of [{}, { channel: 'msedge' }, { channel: 'chrome' }]) {
    try {
      return await chromium.launch(opts);
    } catch {
      /* siguiente opción */
    }
  }
  throw new Error('No hay Chromium, Edge ni Chrome disponible para renderizar el PDF');
}

async function renderPdf(doc) {
  const htmlPath = join(ECO, '.render.html');
  writeFileSync(htmlPath, buildHtml(doc));
  const browser = await launch();
  try {
    const page = await browser.newPage();
    await page.goto(pathToFileURL(htmlPath).href);
    await page.waitForFunction(() => window.__done === true, null, { timeout: 60_000 });
    const err = await page.evaluate(() => window.__error);
    if (err) throw new Error(`Mermaid: ${err}`);
    await page.pdf({
      path: join(ECO, doc.file),
      format: 'A4',
      printBackground: true,
      displayHeaderFooter: true,
      headerTemplate: '<span></span>',
      footerTemplate:
        '<div style="font-size:8px;width:100%;padding:0 16mm;color:#888;display:flex;justify-content:space-between">' +
        `<span>${doc.title}</span><span class="pageNumber"></span></div>`,
      margin: { top: '16mm', bottom: '18mm', left: '0', right: '0' },
    });
  } finally {
    await browser.close();
    await import('node:fs').then((fs) => fs.rmSync(htmlPath, { force: true }));
  }
}

function listFiles(dir) {
  return readdirSync(dir).flatMap((name) => {
    if (SKIP.has(name)) return [];
    const full = join(dir, name);
    return statSync(full).isDirectory() ? listFiles(full) : [full];
  });
}

function writeManifest() {
  const lines = listFiles(ECO)
    .filter((f) => !f.endsWith('MANIFEST.sha256'))
    .map((f) => relative(ECO, f).replaceAll('\\', '/'))
    .sort()
    .map((rel) => `${createHash('sha256').update(readFileSync(join(ECO, rel))).digest('hex')}  ${rel}`);
  writeFileSync(join(ECO, 'MANIFEST.sha256'), `${lines.join('\n')}\n`);
}

function syncSiblings() {
  const workspace = resolve(ECO, '../../..');
  const self = resolve(ECO, '../..');
  for (const repo of REPOS) {
    const root = join(workspace, repo);
    if (resolve(root) === self || !existsSync(join(root, '.git'))) continue;
    const target = join(root, 'openspec', 'ecosystem');
    cpSync(ECO, target, {
      recursive: true,
      filter: (src) => !src.split(/[\\/]/).some((part) => SKIP.has(part)),
    });
    console.log(`copiado a ${relative(workspace, target)}`);
  }
}

for (const doc of DOCS) await renderPdf(doc);
writeManifest();
console.log('PDFs y MANIFEST.sha256 regenerados');
if (!process.argv.includes('--pdf-only')) syncSiblings();
