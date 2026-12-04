# RSU-Project — Manual de instalación y compilación para Android

Aplicación móvil desarrollada con Flutter para el personal conductor del Sistema de Gestión de Residuos Sólidos (SGRS JLO) de la Municipalidad Distrital de José Leonardo Ortiz. Permite iniciar sesión, consultar las programaciones asignadas, iniciar y finalizar recorridos y enviar la ubicación GPS asociada al recorrido.

## 1. Tecnologías utilizadas

- Flutter y Dart para el desarrollo móvil.
- Android SDK, Kotlin y Gradle para la compilación Android.
- Laravel como backend mediante API HTTP.
- `http` para las solicitudes a la API.
- `flutter_secure_storage` para el almacenamiento seguro de datos de sesión.
- `geolocator` para obtener la ubicación del dispositivo.
- `flutter_map` y OpenStreetMap para la visualización cartográfica.

## 2. Requisitos previos

Para instalar y ejecutar el proyecto desde el código fuente se requiere:

- Git.
- Flutter SDK en el canal estable, con Dart compatible con el rango `^3.14.0` declarado en `pubspec.yaml`.
- Android Studio con Android SDK instalado.
- Android SDK Platform-Tools y las herramientas de compilación solicitadas por la versión de Flutter instalada.
- Un teléfono Android con depuración USB habilitada o un emulador configurado.
- Conexión a Internet.
- Acceso al backend Laravel desplegado.

> **Importante:** no necesitas instalar PHP, Composer, Laravel ni MySQL en el equipo donde ejecutarás esta aplicación móvil. Esos componentes corresponden al backend, que funciona por separado.

## 3. Descargar el proyecto

Clona el repositorio y accede a su carpeta:

```bash
git clone https://github.com/AGonzalesCajusol/topicos_mobile.git
cd topicos_mobile
```

La rama estable de trabajo indicada por este repositorio es `secondary`. Para seleccionarla expresamente:

```bash
git checkout secondary
```

## 4. Preparar Flutter y Android

Comprueba que Flutter esté instalado:

```bash
flutter --version
flutter doctor -v
```

Si Android Studio o el Android SDK todavía no están configurados, instálalos desde Android Studio y completa la configuración del SDK. Luego acepta las licencias:

```bash
flutter doctor --android-licenses
```

Acepta las licencias solicitadas y vuelve a ejecutar:

```bash
flutter doctor -v
```

En Windows, agrega la carpeta `bin` de Flutter a la variable de entorno `PATH`. Así podrás ejecutar `flutter` desde PowerShell o CMD.

Verifica que Flutter detecte el teléfono o emulador:

```bash
flutter devices
```

En un teléfono físico, activa las Opciones de desarrollador y la Depuración USB. Al conectarlo, acepta el mensaje de autorización que aparece en el teléfono.

## 5. Instalar las dependencias

Desde la carpeta raíz del proyecto ejecuta:

```bash
flutter pub get
```

El comando descarga las dependencias especificadas en `pubspec.yaml`. El repositorio incluye `pubspec.lock`; conserva ese archivo para mantener las versiones resueltas del proyecto.

## 6. Configurar la URL del backend

La dirección del backend se configura en:

`lib/config/api_config.dart`

La configuración predeterminada actual es:

```text
https://project-topicos-1.onrender.com
```

La clase `ApiConfig` construye las rutas agregando automáticamente el prefijo `/api/`. Por ese motivo, el valor de `API_BASE_URL` debe ser únicamente el dominio raíz: **no agregues `/api` al final**.

Para usar otro servidor, puedes indicar la URL al ejecutar o compilar la aplicación mediante `--dart-define`, sin modificar el código:

```bash
flutter run --dart-define=API_BASE_URL=https://TU-DOMINIO-BACKEND
```

Reemplaza `https://TU-DOMINIO-BACKEND` por el dominio HTTPS real donde se encuentre desplegada la API Laravel. El servidor debe estar disponible desde el teléfono y contar con las rutas API que consume la aplicación.

## 7. Ejecutar la aplicación

Conecta un dispositivo Android o inicia un emulador. Desde la raíz del proyecto ejecuta:

```bash
flutter run --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

Para utilizar otro entorno, reemplaza el dominio por el correspondiente. Flutter compilará e instalará la aplicación en el dispositivo seleccionado.

## 8. Generar el APK de Android

Para generar una versión instalable:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

Al finalizar correctamente, el archivo estará en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Copia `app-release.apk` al teléfono Android y ábrelo para iniciar la instalación. Android puede solicitar que habilites temporalmente la instalación de aplicaciones desde esa fuente.

### Consideración sobre la firma

La configuración actual de `android/app/build.gradle.kts` utiliza la firma de depuración para el tipo `release`. Esto permite generar un APK de prueba e instalación directa, pero **no equivale a una firma de publicación propia**. Antes de distribuir una versión oficial o publicar en Google Play, configura una clave de firma de publicación y guárdala de forma segura. No subas el archivo de claves ni sus contraseñas al repositorio.

## 9. Permisos de ubicación y seguimiento GPS

En Android, la aplicación declara permisos para Internet, ubicación aproximada y precisa, ubicación en segundo plano, servicio en primer plano y mantenimiento del dispositivo activo.

Para utilizar el seguimiento de recorridos:

1. Activa la ubicación/GPS del teléfono.
2. Concede el permiso de ubicación precisa cuando Android lo solicite.
3. Cuando el sistema lo solicite y sea necesario para continuar el recorrido fuera de pantalla, concede el permiso de ubicación en segundo plano.
4. Mantén habilitadas las notificaciones de la aplicación mientras el servicio de seguimiento esté activo.
5. En equipos que administran agresivamente la batería, como algunos Samsung, evita que el ahorro de energía suspenda la aplicación durante el recorrido.

El seguimiento GPS se utiliza mientras el conductor mantiene un recorrido iniciado y se detiene al finalizarlo. El backend filtra puntos consecutivos ubicados a menos de 15 metros del último punto aceptado; por ello, no se guarda necesariamente una coordenada en cada intervalo si el dispositivo no se ha desplazado lo suficiente.

## 10. Comprobaciones posteriores a la instalación

Antes de entregar la aplicación, comprueba que:

- La aplicación se inicia sin cerrarse inesperadamente.
- El conductor puede iniciar sesión con credenciales válidas.
- Se muestran las programaciones asignadas desde el backend.
- Se solicitan los permisos de ubicación necesarios.
- Es posible iniciar un recorrido y visualizar el mapa.
- La ubicación se registra durante el recorrido conforme a las reglas del sistema.
- Al finalizar el recorrido se envía la última ubicación y se completa la operación.

También puedes ejecutar las comprobaciones de desarrollo desde la raíz del proyecto:

```bash
flutter analyze
flutter test
```

## 11. Solución de problemas frecuentes

### El comando `flutter` no se reconoce

Verifica que Flutter esté instalado y que la carpeta `bin` del SDK se encuentre agregada a la variable de entorno `PATH`. Cierra y vuelve a abrir la terminal.

### Flutter no encuentra Android SDK o faltan licencias

Abre Android Studio, instala Android SDK y sus herramientas desde SDK Manager. Después ejecuta:

```bash
flutter doctor --android-licenses
flutter doctor -v
```

### No aparece el teléfono en Flutter

Habilita la Depuración USB, conecta el dispositivo con un cable que permita transferencia de datos y acepta la autorización en el teléfono. Comprueba nuevamente:

```bash
flutter devices
```

### La aplicación no se conecta al backend

Comprueba que el servidor esté activo y sea accesible desde el teléfono. Verifica que `API_BASE_URL` contenga el dominio raíz y no termine en `/api`.

### El seguimiento se interrumpe al apagar la pantalla

Revisa los permisos de ubicación precisa y en segundo plano, las notificaciones y las restricciones de batería del fabricante. Comprueba también que el recorrido siga iniciado.

### La compilación Android falla

Ejecuta `flutter doctor -v` para identificar componentes faltantes, confirma que Android SDK esté instalado y vuelve a resolver las dependencias:

```bash
flutter pub get
flutter build apk --release --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

Si el error menciona una versión concreta de Android SDK, Build-Tools o NDK, instala desde Android Studio SDK Manager la versión solicitada por el proyecto o por Flutter; no reemplaces versiones al azar.

## 12. Repositorios relacionados

- Aplicación móvil: https://github.com/AGonzalesCajusol/topicos_mobile
- Backend y aplicación web SGRS JLO: https://github.com/ErickCJS/project-topicos
- Guía de despliegue web en Render: https://github.com/ErickCJS/project-topicos/blob/main/docs/deployment/web-render.md
