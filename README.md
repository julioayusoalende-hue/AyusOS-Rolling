# AyusOS Rolling Release

AyusOS Rolling Release es la edición de actualización continua de AyusOS para equipos x86‑64. Incluye KDE Plasma, el instalador Calamares y una sesión Live para probar el escritorio antes de instalar.

## Escritorio e instalación

| Sesión Live con KDE Plasma | Selección de escritorio en Calamares |
| --- | --- |
| ![AyusOS Bienvenida y el fondo verde en la sesión Live](docs/capturas/plasma-live.png) | ![KDE Plasma como única opción de escritorio de AyusOS Rolling](docs/capturas/calamares-plasma.png) |

![Diapositiva de AyusOS Software en el recorrido de Calamares](docs/capturas/calamares-recorrido.png)

## Galería de fondos

| Falla de Jade · claro | Anillo de Bruma · oscuro |
| --- | --- |
| ![Fondo Falla de Jade en colores claros y con una firma pequeña de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/falla-de-jade/claro.jpg) | ![Fondo Anillo de Bruma en verde oscuro con el emblema de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/anillo-de-bruma/oscuro.jpg) |

[Ver las cuatro versiones de los fondos](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde/branding/wallpapers)

## AyusOS Rolling y AyusOS Debian

| | AyusOS Rolling Release | AyusOS Linux 1.5 |
| --- | --- | --- |
| Base | Arch Linux con el conjunto de paquetes de CachyOS | Debian 13 «trixie» estable |
| Actualizaciones | Continuas con pacman | Actualizaciones de Debian estable con APT |
| Escritorio | KDE Plasma y Dolphin | GNOME y Archivos |
| Aplicaciones de mantenimiento | AyusOS Bienvenida, AyusOS Software y AyusOS Update | AiO Debian GUI |
| Aspecto | Paleta teal, Papirus Dark, fondos verdes y parejas claro/oscuro | Personalización de GNOME y colección de fondos de AyusOS |
| Prueba e instalación | Sesión Live con Calamares y opciones de gestor de arranque | Sesión Live GNOME con Calamares |

[AyusOS Linux 1.5, edición Debian](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/v1.5-recovery)

## Descargar y verificar la ISO

**AyusOS Rolling Release 1.0 BETA1** para equipos x86-64.

- [Descargar la ISO completa en SourceForge](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.0-beta1/ayusos-rolling-1.0-beta1-x86_64.iso) · [SHA-256 de la ISO](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.0-beta1/ayusos-rolling-1.0-beta1-x86_64.iso.sha256)
- [Descargar las dos partes en GitHub y consultar las instrucciones de verificación](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.0-beta1)

Tras descargar la ISO completa y su archivo SHA-256 en el mismo directorio, verifica la imagen con `sha256sum -c ayusos-rolling-1.0-beta1-x86_64.iso.sha256`.

## Probar e instalar

1. En un equipo físico, graba la ISO en un USB con un programa de creación de medios de arranque. En una máquina virtual, conecta la ISO como unidad óptica. Las pruebas automatizadas usan un disco virtual de 32 GB.
2. Arranca la sesión Live. Desde **AyusOS Bienvenida**, abre **Instalar AyusOS** para iniciar Calamares.
3. Selecciona idioma, teclado, gestor de arranque y particiones. KDE Plasma es el escritorio de esta edición. La instalación descarga paquetes y requiere conexión a Internet.
4. Revisa el disco y las operaciones en **Resumen** antes de iniciar la instalación. Una vez terminada, reinicia y retira el medio Live.

## Aplicaciones y ajustes

- **AyusOS Bienvenida** abre los ajustes y el instalador de aplicaciones desde el sistema instalado.
- **AyusOS Software** ofrece un catálogo de aplicaciones. **AyusOS Update** avisa cuando hay actualizaciones.
- Ghostty es la terminal predeterminada. Se incluyen Dolphin, Okular, Thunderbird, GIMP, qBittorrent, htop y btop.
- Plasma incluye la colección de fondos verdes de AyusOS y un tema de iconos basado en Papirus Dark con carpetas teal.
- **Falla de Jade** y **Anillo de Bruma** tienen variantes clara y oscura. Se pueden elegir en las preferencias del fondo de Plasma y alternar con el esquema de color del escritorio.

## Código y soporte

El repositorio de AyusOS comprueba cada tres horas las versiones de las aplicaciones de origen. Cuando detecta cambios, compila, prueba y firma los paquetes antes de publicarlos. [Automatización de los paquetes](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/workflows/pacman.yml)

- [Código fuente de la edición Rolling](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde)
- [Procedimiento automatizado para compilar la ISO](https://github.com/julioayusoalende-hue/AyusOS-Linux/blob/feature/ayusos-cachyos-kde/.github/workflows/build.yml)
- [Incidencias de AyusOS](https://github.com/julioayusoalende-hue/AyusOS-Rolling/issues)

Al informar de un problema, indica la fecha y el nombre de la ISO, si ocurre en la sesión Live o tras la instalación, y los pasos para reproducirlo. Si usas una máquina virtual, incluye el hipervisor, el gestor de arranque y el sistema de archivos seleccionados.
