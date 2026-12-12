// Publica la documentacion OpenAPI (Swagger UI) a traves del Gateway. Rutas publicas y de solo lectura.
const fs = require('fs');
const path = require('path');
const { error } = require('./errores');

const CONTRATOS = [
  ['usuarios', 'Usuarios'], ['bodegas', 'Bodegas'], ['catalogo', 'Catalogo'], ['inventario', 'Inventario'],
  ['compras', 'Compras'], ['devoluciones', 'Devoluciones'], ['reportes', 'Reportes'], ['gateway', 'API Gateway'],
];
const DIR_POR_DEFECTO = path.join(__dirname, '..', 'openapi');

function paginaDocs() {
  const urls = JSON.stringify(CONTRATOS.map(([id, nombre]) => ({ url: `/openapi/${id}.yaml`, name: nombre })));
  return `<!doctype html><html lang="es"><head><meta charset="utf-8"><title>SportMarket - API por el Gateway</title>
<link rel="stylesheet" href="https://unpkg.com/swagger-ui-dist@5/swagger-ui.css"></head>
<body><div id="ui"></div>
<script src="https://unpkg.com/swagger-ui-dist@5/swagger-ui-bundle.js"></script>
<script src="https://unpkg.com/swagger-ui-dist@5/swagger-ui-standalone-preset.js"></script>
<script>
SwaggerUIBundle({
  urls: ${urls}, 'urls.primaryName': 'Usuarios', dom_id: '#ui', persistAuthorization: true,
  presets: [SwaggerUIBundle.presets.apis, SwaggerUIStandalonePreset], layout: 'StandaloneLayout',
  requestInterceptor: (r) => { r.url = r.url.replace('http://localhost:8080', window.location.origin); return r; }
});
</script></body></html>`;
}

function montarDocumentacion(app, dir = DIR_POR_DEFECTO) {
  const validos = new Set(CONTRATOS.map(([id]) => id));
  app.get('/docs', (req, res) => res.type('html').send(paginaDocs()));
  app.get('/openapi/:archivo', (req, res) => {
    const m = /^([a-z]+)\.yaml$/.exec(req.params.archivo);
    const ruta = m && validos.has(m[1]) ? path.join(dir, `${m[1]}.yaml`) : null;
    if (!ruta || !fs.existsSync(ruta)) {
      const e = error(404, 'RECURSO_NO_ENCONTRADO', 'Contrato no encontrado', 'sin-correlacion');
      return res.status(e.status).json(e.cuerpo);
    }
    return res.type('text/yaml').send(fs.readFileSync(ruta, 'utf-8'));
  });
}
module.exports = { montarDocumentacion, CONTRATOS };
