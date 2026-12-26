# AyusOS Rolling · Canal testing

**Pruebas voluntarias de AyusOS Software.** Esta rama contiene cinco paquetes candidatos firmados, no una ISO ni una versión estable. Quien no active el canal seguirá recibiendo las actualizaciones habituales de AyusOS Rolling.

## Qué estamos probando

AyusOS Software integra la gestión de actualizaciones de Pacman, Flatpak y AUR en un mismo centro de software. La actualización ordinaria se inicia desde **Actualizar todo**. Las recetas comunitarias de AUR mantienen una revisión explícita antes de ejecutarlas.

La versión candidata ha superado las pruebas de actualización firmada, el escritorio Plasma Wayland, el indicador de la bandeja y la recuperación de una instantánea de Btrfs en una máquina virtual. También se ha comprobado el funcionamiento sin Flatpak instalado. No es una validación de todo el hardware; no se ha probado la selección interactiva de la instantánea desde el menú de Limine.

## Activar el canal

Solo para instalaciones de **AyusOS Rolling** con el repositorio `[ayusos]` y la clave oficial ya configurados. Guarda tu trabajo, haz una copia externa de los datos importantes y conserva una copia del archivo `/etc/pacman.conf`. Una instantánea local no sustituye una copia externa.

Abre `sudoedit /etc/pacman.conf`. Inserta este bloque después de la sección `[options]` y sus ajustes, **antes del primer repositorio** (incluido CachyOS). Conserva el resto del archivo.

```ini
[ayusos-testing]
SigLevel = PackageRequired DatabaseRequired TrustedOnly
Server = https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Rolling/pacman-testing/$arch
```

Comprueba que `ayusos-testing` aparezca primero:

```sh
pacman-conf --repo-list
sudo pacman -Syu
```

Revisa los paquetes antes de aceptar. También pueden aparecer actualizaciones habituales del sistema. Si falla la firma, detén la actualización; no desactives la comprobación de firmas.

## Volver a estable

Retira únicamente el bloque `[ayusos-testing]` de la configuración. Las versiones instaladas no se degradan automáticamente. Si necesitas regresar a los cinco paquetes estables, verifica antes sus versiones disponibles y realiza una actualización completa con destinos explícitos:

```sh
sudo pacman -Syu ayusos/ayusos-apps ayusos/ayusos-branding ayusos/ayusos-control-center ayusos/limine-editor ayusos/limine-snapper-sync
pacman -Q ayusos-apps ayusos-branding ayusos-control-center limine-editor limine-snapper-sync
sudo pacman -Dk
```

Revisa la propuesta antes de confirmar. Si el canal estable ya ha avanzado, usa sus versiones vigentes; no fuerces versiones históricas ni uses `-Syuu`. Volver a los paquetes anteriores no restaura los datos personales. Reinicia únicamente cuando tú decidas.

## Candidata verificada · 26 de diciembre de 2026

| Paquete | Versión |
| --- | --- |
| ayusos-apps | 2026.12.26.3-1.519526620440001 |
| ayusos-branding | 2026.12.26.3-1.519526620440001 |
| ayusos-control-center | 1.0.0-8.519526620440001 |
| limine-editor | 0.1.12-1.519526620440001 |
| limine-snapper-sync | 1.33.3-1.519526620440001 |

- [Paquetes, índices, firmas y sumas SHA-256](x86_64/)
- [Pruebas en máquina virtual](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/runs/51961370362)
- [Firma oficial](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/runs/51969143131)
- [Validación pública y vuelta a estable](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/runs/51969243707)
- [Proyecto AyusOS Software](https://github.com/julioayusoalende-hue/AyusOS-Software) · [Guía de AyusOS](https://github.com/julioayusoalende-hue/AyusOS-Linux/wiki)
