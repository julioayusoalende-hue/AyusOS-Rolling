# Auditoría de AyusOS Rolling · 16 de diciembre de 2026

**Decisión recomendada** — Mantener la ISO pública 1.5. Bloquear la promoción de la rama de desarrollo hasta reconciliar el perfil de escritorio, el instalador y el repositorio de paquetes.

## Evidencias

| Objeto | Resultado |
| --- | --- |
| [1.5, 42c3790](https://github.com/julioayusoalende-hue/AyusOS-Linux/actions/runs/49370076853) | 20 de 20 instalaciones históricas correctas. El SHA-256 local coincide con el fichero de entrega, 52b13bd8735ad853a5b3bfaeef3d693eac59d91fb24e8b6b8a9aacb3f967f651. |
| [Rama release/rolling-1.5.1, fd1d13a](https://github.com/julioayusoalende-hue/AyusOS-Linux/actions/runs/49435483426) | 20 de 20 correctas. Pasa el ensayo local de servidores, rechazo de firmas y desmontaje. |
| [Desarrollo, 440abe1](https://github.com/julioayusoalende-hue/AyusOS-Linux/actions/runs/49516650352) | 0 de 20. En el trabajo 152464363637, Limine con ext4, la captura muestra fondo blanco antes de abrir Calamares. Los 20 registros se dividen en 11 fallos del control de fondo verde y 9 tiempos de espera al buscar el texto de bienvenida de Calamares. Ninguno demuestra un error de particionado. Revisar la captura, el foco y el idioma antes de modificar el reconocimiento. |
| Pacman | Índice y cuatro firmas válidos. SHA-256 correcto en apps y branding 2026.12.15.41-1, Limine Editor 0.1.11-1 y limine-snapper-sync 1.33.2-1. |
| Pruebas aisladas | Migración repetida, conservación de preferencias de Ghostty, copia de Limine y rechazo de una ISO alterada del mismo tamaño superados. |

## Riesgos por prioridad

1. **Bloqueante**. Las ramas difieren en el tema global, el panel, la selección de aplicaciones y la comprobación previa al particionado. Desarrollo contiene qBittorrent y pierde KTorrent, LibreOffice Still en español y Discos. La receta de paquetes tampoco incorpora todo el tema de 1.5. Integrar los cambios conservando la protección de configuraciones personales. Reproducir el fondo blanco con una cuenta nueva y verificar el inicio de Plasma.
2. **Bloqueante**. Dos flujos manuales podían seleccionar una revisión antigua. Ahora exigen la matriz exacta, el perfil completo, canal estable y coincidencia de clave y configuración en la imagen. Otros flujos históricos de publicación usan identificadores fijos y deben revisarse antes de reutilizarlos. La auditoría diaria no deshabilita la firma automática de Pacman.
3. **Alta**. La rama de ISO fija Limine Editor 0.1.9 y conserva Madrid. La fuente de Pacman distribuye 0.1.11 y agrega Templario y Tempestad, pero omite Madrid. Comprobar la unión de ambas colecciones y el editor tras una instalación limpia y una actualización real.
4. **Alta**. La matriz comprueba cuatro cargadores y cinco sistemas de archivos. Solo la rama de lanzamiento verifica también el escritorio instalado en Btrfs. Ampliar la comprobación posterior al reinicio a otros sistemas de archivos y probar restauración de instantáneas en disco desechable.

## Reproducción y límites

Ejecutar «Auditoría de AyusOS Rolling» desde Actions o consultar la ejecución diaria a las 06:37 UTC. Se consulta la última ejecución de la revisión actual de cada rama. La auditoría no genera una ISO ni repite instalaciones. Los ensayos locales usan entornos temporales. La prueba de SourceForge simula la red. No se validaron hardware físico, restauración de copias ni una nueva instalación local. La comprobación de la ISO en los flujos manuales se ejecuta únicamente al solicitar la sustitución.

[Primera ejecución de la auditoría](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/runs/49912080558) con las dos ramas evaluadas por separado.
