/**
 * A tiny same-origin liveness route for the app's top status watermark.
 *
 * The web client polls `/api/health` to tell whether the Node/Vite backend is
 * reachable. A static package (or a sleeping host) answers nothing, which the
 * client shows as offline. The route deliberately does no provider work and
 * touches no keys, so it is safe on a public instance.
 */
export function healthPlugin() {
  const install = (server) => {
    server.middlewares.use('/api/health', (req, res) => {
      if (req.method !== 'GET' && req.method !== 'HEAD') {
        res.writeHead(405, {
          'Content-Type': 'application/json',
          'Cache-Control': 'no-store',
          Allow: 'GET, HEAD',
        });
        res.end(JSON.stringify({ error: 'Method Not Allowed' }));
        return;
      }
      const body = JSON.stringify({
        ok: true,
        service: 'isfntir-sky',
        status: 'online',
        time: new Date().toISOString(),
      });
      res.writeHead(200, {
        'Content-Type': 'application/json',
        'Cache-Control': 'no-store',
        'Content-Length': Buffer.byteLength(body),
      });
      res.end(req.method === 'HEAD' ? undefined : body);
    });
  };
  return {
    name: 'app-health',
    configureServer: install,
    configurePreviewServer: install,
  };
}
