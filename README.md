# AyusOS Rolling Release

AyusOS Rolling Release es la edición de actualización continua de AyusOS para equipos x86‑64. Incluye KDE Plasma, el instalador Calamares y una sesión Live para probar el escritorio antes de instalar.

> **Si ya instalaste la ISO original de AyusOS Rolling 1.5, puedes seguir usando tu instalación.** [Activa una vez el repositorio firmado](#actualizar-limine-editor) para recibir Limine Editor y las próximas actualizaciones de AyusOS mediante Pacman.

## Novedades en la 1.5

**Limine Editor 0.1.5** viene preinstalado en el sistema y en el live. Encuéntralo en **AyusOS Herramientas** y edita el menú de arranque desde una interfaz gráfica. La 1.5 también estrena los fondos **Madrid · Gran Vía**, rediseña la pantalla de arranque y corrige el fallo de particionado de Calamares. [Todas las novedades de la 1.5](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.5)

## Escritorio e instalación

| Sesión Live con KDE Plasma | Selección de escritorio en Calamares |
| --- | --- |
| ![AyusOS Bienvenida y el fondo verde en la sesión Live](docs/capturas/plasma-live.png) | ![KDE Plasma como única opción de escritorio de AyusOS Rolling](docs/capturas/calamares-plasma.png) |

![Diapositiva de AyusOS Software en el recorrido de Calamares](docs/capturas/calamares-recorrido.png)

## Galería de fondos

| Falla de Jade · claro | Anillo de Bruma · oscuro |
| --- | --- |
| ![Fondo Falla de Jade en colores claros y con una firma pequeña de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/falla-de-jade/claro.jpg) | ![Fondo Anillo de Bruma en verde oscuro con el emblema de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/anillo-de-bruma/oscuro.jpg) |

| Costa del Flysch · claro | Costa del Flysch · oscuro |
| --- | --- |
| ![Costa vasca al amanecer con el logotipo de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/costa-del-flysch/claro.jpg) | ![Costa vasca a la hora azul con el logotipo de AyusOS](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/costa-del-flysch/oscuro.jpg) |

| Patio de Azahar · claro | Patio de Azahar · oscuro |
| --- | --- |
| ![Patio andaluz con naranjos y patio de agua a la luz de la tarde](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/patio-de-azahar/claro.jpg) | ![Patio andaluz con naranjos y reflejos a la hora azul](https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/feature/ayusos-cachyos-kde/branding/wallpapers/patio-de-azahar/oscuro.jpg) |

La colección también incluye [Teide de Obsidiana](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde/branding/wallpapers/teide-de-obsidiana), [Lavanda de la Alcarria](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde/branding/wallpapers/lavanda-de-la-alcarria) y [Pulso de Terminal](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde/branding/wallpapers/pulso-de-terminal).

[Ver la colección de AyusOS Rolling](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde/branding/wallpapers)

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

**AyusOS Rolling Release 1.5 estable** para equipos x86-64.

- [Descargar la ISO completa en SourceForge](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.5/ayusos-rolling-1.5-x86_64.iso) · [SHA-256](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.5/ayusos-rolling-1.5-x86_64.iso.sha256)
- [Descargar en GitHub](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.5). La publicación contiene las dos partes de la ISO, las sumas SHA-256 y los pasos para unirlas.
- [Pruebas de instalación de la versión estable](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/runs/47711948967). Pasaron las 20 combinaciones de gestor de arranque y sistema de archivos.

Ediciones anteriores · [1.0 estable](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.0) · [1.0 BETA1 en GitHub](https://github.com/julioayusoalende-hue/AyusOS-Rolling/releases/tag/v1.0-beta1) · [ISO de 1.0 BETA1 en SourceForge](https://downloads.sourceforge.net/project/ayusos-linux/rolling/1.0-beta1/ayusos-rolling-1.0-beta1-x86_64.iso)

## Probar e instalar

1. En un equipo físico, graba la ISO en un USB con un programa de creación de medios de arranque. En una máquina virtual, conecta la ISO como unidad óptica. Las pruebas automatizadas usan un disco virtual de 32 GB.
2. Arranca la sesión Live. Desde **AyusOS Bienvenida**, abre **Instalar AyusOS** para iniciar Calamares.
3. Selecciona idioma, teclado, gestor de arranque y particiones. KDE Plasma es el escritorio de esta edición. La instalación descarga paquetes y requiere conexión a Internet.
4. Revisa el disco y las operaciones en **Resumen** antes de iniciar la instalación. Una vez terminada, reinicia y retira el medio Live.

## Aplicaciones y ajustes

- **AyusOS Bienvenida** abre los ajustes y el instalador de aplicaciones desde el sistema instalado.
- **AyusOS Software** ofrece un catálogo de aplicaciones. **AyusOS Update** avisa cuando hay actualizaciones.
- Ghostty es la terminal predeterminada. Se incluyen Dolphin, Okular, Thunderbird, GIMP, qBittorrent, htop y btop.
- Plasma usa un tema de iconos basado en Papirus Dark con carpetas teal. El lanzador lleva el símbolo de AyusOS simplificado para el panel.
- `ayusos-branding` conserva el fondo predeterminado en 3840 × 2160 e incluye siete parejas claro y oscuro en 2560 × 1440 para Plasma.
- Los fondos y la configuración predeterminada de Fastfetch se actualizan con `sudo pacman -Syu`. Fastfetch da prioridad al archivo personal `~/.config/fastfetch/config.jsonc` cuando existe.

## Actualizar Limine Editor

Limine Editor se distribuye desde el repositorio firmado `[ayusos]`. El publicador busca nuevas versiones estables del editor cada tres horas. Las versiones publicadas llegan con la actualización normal del sistema mediante AyusOS Update o `sudo pacman -Syu`.

Si instalaste desde la ISO 1.5, comprueba los repositorios habilitados con `pacman-conf --repo-list`. Si falta `ayusos`, actívalo una sola vez. Ejecuta este bloque en el sistema instalado. Descarga los tres archivos de una revisión fija del proyecto y usa el activador oficial, que comprueba la huella de la clave y exige firmas para el índice y los paquetes.

```bash
(
  set -e
  carpeta=$(mktemp -d)
  trap 'rm -rf -- "$carpeta"' EXIT
  origen=https://raw.githubusercontent.com/julioayusoalende-hue/AyusOS-Linux/dcef750936e41db35d82e1313457cfb6cdd94da7/branding/packages
  for archivo in enable-repository.sh ayusos.asc ayusos.conf; do
    curl -fsSL "$origen/$archivo" -o "$carpeta/$archivo"
  done
  printf '%s  %s\n' b4fb86fecebd399d788fc4d9801bb896639cb75fbd5546305e657d6865401201 "$carpeta/enable-repository.sh" | sha256sum -c
  sudo bash "$carpeta/enable-repository.sh"
  sudo pacman -Syu
)
```

Comprueba la versión instalada con `pacman -Q limine-editor`.

## Código y soporte

Cada release de AyusOS Rolling con una ISO se replica en SourceForge. El enlace a la imagen completa y su suma SHA-256 se añade a la publicación de GitHub tras verificar el espejo. [Automatización de los enlaces](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/workflows/enlaces-sourceforge.yml)

El repositorio de AyusOS comprueba cada tres horas las versiones de las aplicaciones de origen. Cuando detecta cambios, compila, prueba y firma los paquetes antes de publicarlos. [Automatización de los paquetes](https://github.com/julioayusoalende-hue/AyusOS-Rolling/actions/workflows/pacman.yml)

- [Código fuente de la edición Rolling](https://github.com/julioayusoalende-hue/AyusOS-Linux/tree/feature/ayusos-cachyos-kde)
- [Procedimiento automatizado para compilar la ISO](https://github.com/julioayusoalende-hue/AyusOS-Linux/blob/feature/ayusos-cachyos-kde/.github/workflows/build.yml)
- [Incidencias de AyusOS](https://github.com/julioayusoalende-hue/AyusOS-Rolling/issues)

Al informar de un problema, indica la fecha y el nombre de la ISO, si ocurre en la sesión Live o tras la instalación, y los pasos para reproducirlo. Si usas una máquina virtual, incluye el hipervisor, el gestor de arranque y el sistema de archivos seleccionados.
