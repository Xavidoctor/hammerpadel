# Contrato de mensajes reloj ↔ 2TRAIN

Un archivo JSON por cada mensaje y cada orden de `docs/PROTOCOLO-RELOJ.md`. Las pruebas del reloj
de Apple (`RelojCore`) comprueban que:

- cada orden que manda el reloj es **idéntica** a su ejemplo (`orden-*.json`);
- cada mensaje del móvil (`catalogo`, `maquina`, `estado`, `confirmacion`, `enlace`, `voz`, `voz_parar`) se lee bien
  y ninguno cae en «tipo desconocido»;
- `hola` va vacío e `info` es idéntico a su ejemplo;
- si aparece una orden nueva en esta carpeta que el reloj no sabe mandar, la prueba avisa;
- los mensajes de `futuro/` (versión 2, campos nuevos, tipos nuevos) se leen sin fallar.

**Fuente de verdad:** la versión de 2TRAIN. Cuando cambie el protocolo, 2TRAIN deja aquí (y en la
Biblioteca del proyecto, carpeta `reloj/protocolo/`) los ejemplos nuevos, y los dos relojes pasan
las mismas pruebas. Estos ejemplos son los de 2TRAIN 1.6.2 / reloj Wear OS 0.7.0 (`docs/protocolo-reloj/ejemplos/` en
2TRAIN, rama `claude/base-iphone`), copiados tal cual. Protocolo `v: 1`.
