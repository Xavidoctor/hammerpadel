# Contrato de mensajes reloj ↔ 2TRAIN

Un archivo JSON por cada mensaje y cada orden de `docs/PROTOCOLO-RELOJ.md`. Las pruebas del reloj
de Apple (`RelojCore`) comprueban que:

- cada orden que manda el reloj es **idéntica** a su ejemplo (`orden-*.json`);
- cada mensaje del móvil (`catalogo`, `maquina`, `estado`) se lee bien;
- si aparece una orden nueva en esta carpeta que el reloj no sabe mandar, la prueba avisa;
- los mensajes de `futuro/` (versión 2, campos nuevos, tipos nuevos) se leen sin fallar.

**Fuente de verdad:** la versión de 2TRAIN. Cuando cambie el protocolo, 2TRAIN deja aquí (y en la
Biblioteca del proyecto, carpeta `reloj/protocolo/`) los ejemplos nuevos, y los dos relojes pasan
las mismas pruebas. Estos ejemplos son los de la versión 1 publicada en el prototipo Wear OS.
