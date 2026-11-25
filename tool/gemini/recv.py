import http.server, os, re, sys
OUT = sys.argv[1]
PAGE = b"""<!doctype html><title>recv</title><script>
window.addEventListener('message', async e => {
  if (e.origin !== 'https://gemini.google.com') return;
  const {name, data} = e.data;
  const r = await fetch('/' + name, {method: 'POST', body: data});
  e.source.postMessage({name, status: r.status}, e.origin);
});
const q=new URLSearchParams(location.search).get('n');
if (q && location.hash.length > 1) fetch('/' + q, {method:'POST', body: location.hash.slice(1)}).then(r => document.body.append(' saved ' + q + ' ' + r.status));
</script>ready"""
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200); self.send_header('Content-Type', 'text/html'); self.end_headers(); self.wfile.write(PAGE)
    def do_POST(self):
        name = re.sub(r'[^a-z0-9_.-]', '', self.path.strip('/'))
        n = int(self.headers['Content-Length'])
        with open(os.path.join(OUT, name), 'wb') as f: f.write(self.rfile.read(n))
        self.send_response(200); self.end_headers(); self.wfile.write(b'ok')
http.server.HTTPServer(('127.0.0.1', 8799), H).serve_forever()
