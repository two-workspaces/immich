// Railway notice page: every path shows why Immich is not running and answers 200, so
// the healthcheck passes and Railway doesn't restart the service in a loop.
const http = require('http');
const reason = process.env.NOTICE_REASON || 'Immich could not start.';
const esc = (s) => s.replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);
const page = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Immich is not running</title><style>body{font:16px/1.5 system-ui,sans-serif;max-width:40rem;margin:4rem auto;padding:0 1rem;color:#222}
code{background:#f2f2f2;padding:0 .25rem;border-radius:3px}</style></head><body>
<h1>Immich is not running yet</h1><p>${esc(reason)}</p>
<p>Fix it in the Immich service on Railway (its <b>Variables</b> or <b>Settings</b> tab), then redeploy. Nothing was started, so no photos or settings were touched.</p>
</body></html>`;
http.createServer((req, res) => {
  if (req.url.startsWith('/api/server/ping')) {
    res.writeHead(200, { 'content-type': 'text/plain' });
    return res.end('notice: open the site to see why Immich is not running\n');
  }
  res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'no-store' });
  res.end(page);
}).listen(Number(process.env.PORT || 2283), '::', () => console.log('NOTICE: ' + reason));
