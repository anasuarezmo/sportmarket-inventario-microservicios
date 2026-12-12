const test = require('node:test');
const assert = require('node:assert');
const { crearApp } = require('../src/app');
const { CONTRATOS } = require('../src/documentacion');

const config = {
  jwtSecret: 's', tokenInterno: 't', timeoutMs: 500,
  servicios: { usuarios: 'http://u', bodegas: 'http://b', catalogo: 'http://c', inventario: 'http://i', compras: 'http://co', devoluciones: 'http://d', reportes: 'http://r' },
};

async function conServidor(fn) {
  const srv = crearApp(config).listen(0);
  try { await fn(`http://127.0.0.1:${srv.address().port}`); } finally { srv.close(); }
}

test('/docs es publica y muestra Swagger UI con los contratos', async () => {
  await conServidor(async (base) => {
    const r = await fetch(`${base}/docs`);
    assert.strictEqual(r.status, 200);
    assert.match(r.headers.get('content-type'), /html/);
    const html = await r.text();
    assert.match(html, /SwaggerUIBundle/);
    for (const [id] of CONTRATOS) assert.ok(html.includes(`/openapi/${id}.yaml`), id);
  });
});

test('cada contrato OpenAPI se sirve sin token', async () => {
  await conServidor(async (base) => {
    for (const [id] of CONTRATOS) {
      const r = await fetch(`${base}/openapi/${id}.yaml`);
      assert.strictEqual(r.status, 200, id);
      assert.match(await r.text(), /^openapi:/m, id);
    }
  });
});

test('no sirve archivos fuera de la lista de contratos', async () => {
  await conServidor(async (base) => {
    for (const ruta of ['/openapi/otro.yaml', '/openapi/..%2Fsrc%2Fapp.js', '/openapi/usuarios.yml', '/openapi/package.json']) {
      const r = await fetch(`${base}${ruta}`);
      assert.strictEqual(r.status, 404, ruta);
    }
  });
});

test('las rutas protegidas siguen exigiendo token', async () => {
  await conServidor(async (base) => {
    const r = await fetch(`${base}/api/bodegas`);
    assert.strictEqual(r.status, 401);
  });
});
