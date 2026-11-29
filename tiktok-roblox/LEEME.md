# Alfombra roja TikTok → Roblox Studio (tipo ratz.live)

Alguien escribe su **usuario de Roblox** en el chat de tu live, manda una **rosa** 🌹
y su avatar real sale en la alfombra roja de tu Roblox Studio. Arriba de su cabeza aparece
su nombre de TikTok y un contador que sube hasta lo que vale su outfit en Robux. A los lados
salen los iconos de cada prenda con su precio.

## Lo que necesitas (una sola vez)

1. **Node.js** (versión LTS) desde nodejs.org. Es lo único que se instala en la PC.
2. **Roblox Studio**.

## Paso 1: el puente (PC)

1. Abre `puente/config.json` y pon tu usuario de TikTok sin @:
   ```json
   "usuarioTikTok": "tu_usuario",
   ```
2. Doble clic en `puente/iniciar.bat`. La primera vez instala lo necesario y luego se conecta a tu live.
   Déjalo abierto mientras transmites.

## Paso 2: Roblox Studio

1. Abre un place nuevo (Baseplate).
2. **Home → Game Settings → Security → Allow HTTP Requests → ON** y guarda.
3. En **ServerScriptService** crea un **Script**, bórrale lo que trae y pega
   `roblox/EscenarioTikTok.server.lua`.
4. En **StarterPlayer → StarterPlayerScripts** crea un **LocalScript** y pega
   `roblox/Camara.client.lua`.
5. Pulsa **Play** (F5). La alfombra se arma sola.

## Probar sin estar en live

Con el puente abierto, pon esto en el navegador de la PC:

```
http://localhost:3000/probar?roblox=Builderman&regalo=Rose
```

Cambia `Builderman` por cualquier usuario de Roblox y `Rose` por otro regalo para ver otra entrada.

## Regalos y entradas

Se cambian en `puente/config.json` (el nombre del regalo va en inglés, como lo manda TikTok):

| Regalo        | Entrada      | Qué hace                                         |
|---------------|--------------|--------------------------------------------------|
| Rose          | `caminar`    | Camina por toda la alfombra                      |
| Finger Heart  | `deslizar`   | Entra deslizándose de lado con brillos           |
| Doughnut      | `meteoro`    | Cae del cielo en llamas y explota al aterrizar   |
| Perfume       | `celebridad` | Camina lento con confeti y flashes; se salta la fila (`"prioridad": true`) |
| `*`           | `caminar`    | Cualquier otro regalo                            |

Si quieres que solo funcionen ciertos regalos, borra la línea `"*"`.

## Si algo falla

Mira la ventana **Output** de Studio (View → Output):

- *No conecta con el puente*: revisa que `iniciar.bat` esté abierto y que esté activado Allow HTTP Requests.
- *El usuario de Roblox no existe*: la persona escribió mal su usuario.
- El puente dice *No se pudo conectar*: no estás en live o TikTok cambió algo. Reintenta solo cada 30 segundos.
