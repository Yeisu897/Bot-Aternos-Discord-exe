// Puente TikTok Live -> Roblox Studio
// 1. Lee los comentarios de tu live: si alguien escribe un nombre de usuario de Roblox, se guarda.
// 2. Cuando esa persona manda un regalo, se mete en la fila.
// 3. Roblox Studio pregunta cada segundo a http://localhost:3000/siguiente quién sigue.

import http from 'node:http';
import { readFileSync } from 'node:fs';
import { TikTokLiveConnection, WebcastEvent, ControlEvent } from 'tiktok-live-connector';

const config = JSON.parse(readFileSync(new URL('./config.json', import.meta.url), 'utf8'));
const PUERTO = config.puerto ?? 3000;
const USUARIO_TIKTOK = String(config.usuarioTikTok ?? '').replace(/^@/, '').trim();

const NOMBRE_ROBLOX = /^[A-Za-z0-9_]{3,20}$/;
const pedidos = new Map(); // usuario de TikTok -> usuario de Roblox que escribió
const cola = [];

function confDelRegalo(nombreRegalo) {
  const regalos = config.regalos ?? {};
  const clave = Object.keys(regalos).find(
    (k) => k.toLowerCase() === String(nombreRegalo ?? '').toLowerCase()
  );
  return clave ? regalos[clave] : regalos['*'] ?? null;
}

function encolar({ nick, roblox, regalo }) {
  const conf = confDelRegalo(regalo);
  if (!conf) {
    console.log(`  (regalo "${regalo}" no está en config.json, se ignora)`);
    return;
  }
  const item = { nick, roblox, regalo, entrada: conf.entrada ?? 'caminar' };
  if (conf.prioridad) cola.unshift(item);
  else cola.push(item);
  console.log(`🌹 ${nick} -> ${roblox} (${regalo}, entrada: ${item.entrada}). En fila: ${cola.length}`);
}

// ---------- Servidor para Roblox Studio ----------
function responder(res, codigo, datos) {
  res.writeHead(codigo, { 'Content-Type': 'application/json; charset=utf-8' });
  res.end(JSON.stringify(datos));
}

http
  .createServer((req, res) => {
    const url = new URL(req.url, `http://localhost:${PUERTO}`);

    if (url.pathname === '/siguiente') {
      return responder(res, 200, cola.shift() ?? {});
    }

    // Para probar sin estar en live:
    // http://localhost:3000/probar?roblox=Builderman&regalo=Rose&nick=Prueba
    if (url.pathname === '/probar') {
      const roblox = url.searchParams.get('roblox') ?? '';
      if (!NOMBRE_ROBLOX.test(roblox)) {
        return responder(res, 400, { error: 'Pon ?roblox=UsuarioDeRoblox' });
      }
      encolar({
        nick: url.searchParams.get('nick') ?? roblox,
        roblox,
        regalo: url.searchParams.get('regalo') ?? 'Rose',
      });
      return responder(res, 200, { ok: true, enFila: cola.length });
    }

    if (url.pathname === '/estado') {
      return responder(res, 200, { conectadoA: USUARIO_TIKTOK || null, cola });
    }

    responder(res, 404, { error: 'No existe' });
  })
  .listen(PUERTO, () => {
    console.log(`✅ Puente listo en http://localhost:${PUERTO}`);
    console.log(`   Prueba: http://localhost:${PUERTO}/probar?roblox=Builderman&regalo=Rose`);
  });

// ---------- Conexión al live ----------
if (!USUARIO_TIKTOK) {
  console.log('⚠️  No pusiste "usuarioTikTok" en config.json. Solo funciona el modo de prueba (/probar).');
} else {
  const conexion = new TikTokLiveConnection(USUARIO_TIKTOK);

  const conectar = () => {
    console.log(`Conectando al live de @${USUARIO_TIKTOK}...`);
    conexion
      .connect()
      .then((estado) => console.log(`✅ Conectado al live (sala ${estado.roomId})`))
      .catch((err) => {
        console.log(`❌ No se pudo conectar (¿estás en live?): ${err?.message ?? err}`);
        console.log('   Reintento en 30 segundos...');
        setTimeout(conectar, 30_000);
      });
  };

  conexion.on(WebcastEvent.CHAT, (data) => {
    const usuario = data.user?.uniqueId;
    const texto = String(data.comment ?? '').trim().replace(/^@/, '');
    if (usuario && NOMBRE_ROBLOX.test(texto)) {
      pedidos.set(usuario, texto);
      console.log(`💬 ${usuario} quiere salir como "${texto}"`);
    }
  });

  conexion.on(WebcastEvent.GIFT, (data) => {
    // Los regalos en racha llegan varias veces; solo cuenta cuando termina la racha.
    if (data.giftDetails?.giftType === 1 && !data.repeatEnd) return;

    const usuario = data.user?.uniqueId;
    const regalo = data.giftDetails?.giftName ?? String(data.giftId);
    const roblox = pedidos.get(usuario);
    if (!roblox) {
      console.log(`🎁 ${usuario} mandó ${regalo}, pero no ha escrito su usuario de Roblox.`);
      return;
    }
    encolar({ nick: data.user?.nickname || usuario, roblox, regalo });
  });

  conexion.on(ControlEvent.DISCONNECTED, () => {
    console.log('🔌 Desconectado del live. Reintento en 30 segundos...');
    setTimeout(conectar, 30_000);
  });

  conectar();
}
