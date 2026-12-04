# RSU-Project — Aplicación móvil

Aplicación móvil desarrollada con Flutter para el personal conductor del Sistema de Gestión de Residuos Sólidos (SGRS JLO) de la Municipalidad Distrital de José Leonardo Ortiz. Permite autenticarse, consultar las programaciones asignadas y gestionar recorridos con seguimiento de ubicación GPS.

## Tecnologías

- Flutter y Dart.
- Android SDK y Gradle para compilar la versión Android.
- Laravel como backend mediante API HTTP.
- Almacenamiento seguro local para las credenciales de sesión.
- Geolocator para obtener la ubicación del dispositivo.
- Flutter Map y OpenStreetMap para visualizar mapas.

## Requisitos previos

Para instalar y ejecutar el proyecto desde el código fuente se necesita:

- Git.
- Flutter SDK estable compatible con Dart `^3.14.0` (el proyecto declara ese rango en `pubspec.yaml`).
- Android Studio o Android SDK instalado.
- Android SDK Platform Tools y las herramientas de compilación de Android requeridas por la versión de Flutter instalada.
- Un dispositivo Android con depuración USB habilitada o un emulador configurado.
- Conexión a Internet.

> No es necesario instalar PHP, Composer, Laravel ni MySQL en el equipo donde se ejecuta esta aplicación móvil. Esos componentes pertenecen al backend, que debe estar desplegado y accesible por separado.

## 1. Obtener el código fuente

Clona el repositorio y entra en la carpeta del proyecto:

```bash
git clone https://github.com/AGonzalesCajusol/topicos_mobile.git
cd topicos_mobile
```

La rama de trabajo del repositorio es `secondary`. Para descargarla explícitamente:

```bash
git checkout secondary
```

## 2. Configurar Flutter y Android

Comprueba que Flutter esté disponible desde la terminal:

```bash
flutter --version
flutter doctor
```

Revisa el resultado de `flutter doctor` y completa la instalación del Android SDK si aparece como faltante. Desde Android Studio, instala las herramientas de Android SDK y acepta las licencias:

```bash
flutter doctor --android-licenses
```

Acepta las licencias solicitadas. Después verifica que Flutter reconozca el dispositivo o emulador:

```bash
flutter devices
```

En Windows, agrega la carpeta `bin` del Flutter SDK al `PATH` para poder ejecutar los comandos desde PowerShell o CMD.

## 3. Instalar las dependencias

Desde la raíz del proyecto ejecuta:

```bash
flutter pub get
```

Este comando instala las dependencias declaradas en `pubspec.yaml`. No modifiques las versiones de paquetes para una instalación normal; utiliza las versiones fijadas por el proyecto y su archivo `pubspec.lock`.

## 4. Configurar la conexión con el backend

La aplicación consume la API del sistema Laravel. La URL base se define en:

`lib/config/api_config.dart`

Actualmente, la configuración predeterminada del proyecto es:

```text
https://project-topicos-1.onrender.com
```

La clase `ApiConfig` agrega el prefijo `/api/` a las rutas de los servicios. Por ello, el valor de `API_BASE_URL` debe contener únicamente el dominio raíz del backend: no agregues `/api` al final.

Para utilizar otro entorno sin modificar el código, pasa la URL al ejecutar o compilar:

```bash
flutter run --dart-define=API_BASE_URL=https://TU-DOMINIO-BACKEND
```

Sustituye `https://TU-DOMINIO-BACKEND` por el dominio HTTPS real donde se encuentre desplegada la API Laravel. El backend debe estar operativo, exponer las rutas API que utiliza la aplicación y permitir las solicitudes desde el dispositivo.

## 5. Ejecutar la aplicación en modo desarrollo

Conecta un teléfono Android con depuración USB habilitada o inicia un emulador. Luego ejecuta:

```bash
flutter run --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

Para un backend diferente, reemplaza el valor por su dominio raíz. La aplicación se instalará y abrirá en el dispositivo seleccionado.

## 6. Generar el APK para Android

Para generar el APK de distribución:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

El archivo se genera en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Copia ese APK al dispositivo Android e instálalo. Es posible que Android solicite permitir la instalación desde esa fuente.

### Firma de publicación

La configuración actual de `android/app/build.gradle.kts` firma el tipo `release` con la configuración de depuración. Esto permite generar un APK de prueba, pero antes de distribuir una versión oficial o publicar en Google Play se debe configurar una clave de firma de publicación propia y mantenerla protegida. No compartas el archivo de clave ni sus contraseñas en el repositorio.

## 7. Permisos de ubicación

La aplicación declara permisos Android para Internet, ubicación aproximada y precisa, ubicación en segundo plano, servicio en primer plano y mantenimiento del dispositivo activo.

Al utilizar el seguimiento de recorridos:

1. Activa la ubicación/GPS del teléfono.
2. Concede el permiso de ubicación precisa cuando Android lo solicite.
3. Permite el acceso a ubicación en segundo plano cuando el sistema lo solicite y sea necesario para continuar el recorrido con la aplicación fuera de pantalla.
4. Mantén habilitadas las notificaciones de la aplicación para visualizar el servicio de seguimiento.
5. En algunos equipos, como Samsung, revisa que el ahorro de batería no restrinja la ejecución de RSU-Project durante un recorrido.

El seguimiento GPS se utiliza durante un recorrido iniciado y se detiene al finalizarlo. El backend filtra puntos consecutivos que estén a menos de 15 metros del último punto aceptado; por ello, no necesariamente se registra un nuevo punto en cada intervalo si el vehículo no se ha desplazado lo suficiente.

## 8. Verificaciones recomendadas

Antes de entregar o instalar una compilación, ejecuta:

```bash
flutter analyze
flutter test
```

Comprueba además en un dispositivo Android:

- Que la aplicación se abra correctamente.
- Que el conductor pueda autenticarse contra el backend.
- Que se muestren las programaciones asignadas.
- Que se soliciten y concedan los permisos de ubicación.
- Que se pueda iniciar un recorrido y visualizar el seguimiento.
- Que al finalizar el recorrido se envíe el último punto de ubicación.

## Solución de problemas

**Flutter no reconoce el comando:** verifica que Flutter esté instalado y que su carpeta `bin` esté incluida en la variable de entorno `PATH`.

**No se encuentra Android SDK o no se aceptaron las licencias:** abre Android Studio, instala Android SDK y ejecuta `flutter doctor --android-licenses`.

**No se detecta el teléfono:** habilita las opciones de desarrollador y la depuración USB, acepta la autorización en el dispositivo y comprueba con `flutter devices`.

**La aplicación no conecta con el servidor:** confirma que el backend esté activo, que el dominio sea accesible desde el teléfono y que `API_BASE_URL` sea el dominio raíz correcto, sin añadir `/api`.

**No se actualiza la ubicación con la pantalla apagada:** revisa los permisos de ubicación en segundo plano, las notificaciones y las restricciones de batería del fabricante.

**Error al generar el APK:** ejecuta `flutter doctor -v`, revisa que las herramientas de Android estén instaladas y vuelve a ejecutar `flutter pub get` antes de compilar.

## Repositorios relacionados

- Aplicación móvil: https://github.com/AGonzalesCajusol/topicos_mobile
- Backend y aplicación web SGRS JLO: https://github.com/ErickCJS/project-topicos
- Guía de despliegue web en Render: https://github.com/ErickCJS/project-topicos/blob/main/docs/deployment/web-render.md
