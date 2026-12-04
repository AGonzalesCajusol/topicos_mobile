# RSU-Project — Aplicación móvil para conductores

Aplicación Android desarrollada con **Flutter y Dart** para el personal conductor del Sistema de Gestión de Residuos Sólidos (SGRS JLO). Permite iniciar sesión, consultar programaciones asignadas, iniciar y finalizar recorridos y registrar la ruta mediante GPS.

## ¿Quieres instalar la aplicación en tu teléfono?

Si solo quieres utilizar la aplicación, **no necesitas instalar Flutter, Android Studio ni descargar el código fuente**. Necesitas un teléfono Android y el archivo APK generado por el proyecto.

1. Descarga el archivo `app-release.apk` que te comparta el equipo del proyecto.
2. Copia el archivo al teléfono Android o descárgalo directamente desde el teléfono.
3. Abre el APK desde el administrador de archivos.
4. Si Android lo solicita, autoriza la instalación desde esa fuente.
5. Pulsa **Instalar** y abre RSU-Project.

> **Importante:** el repositorio contiene el código fuente; el APK no aparece automáticamente al descargarlo desde GitHub. Para obtenerlo, alguien debe compilar el proyecto siguiendo los pasos de esta guía. Además, la aplicación necesita conexión a Internet y acceso al backend para iniciar sesión y consultar las programaciones.

## Requisitos para generar el APK

Si deseas compilar el proyecto desde tu computadora, instala lo siguiente:

- **Git**, para descargar el repositorio.
- **Flutter SDK estable**, con una versión de Dart compatible con la indicada en `pubspec.yaml` (`^3.14.0`).
- **Android Studio**, con Android SDK y las herramientas de compilación de Android.
- **Java JDK 17**, requerido por la configuración Gradle del proyecto.
- Conexión a Internet para descargar dependencias.
- Un equipo con Windows, macOS o Linux.

No necesitas instalar PHP, Composer, Laravel ni MySQL para compilar la aplicación móvil. Esos componentes pertenecen al backend, que funciona por separado.

## Generar el APK paso a paso

### 1. Descargar el código

Abre una terminal y ejecuta:

```bash
git clone https://github.com/AGonzalesCajusol/topicos_mobile.git
cd topicos_mobile
git checkout secondary
```

### 2. Comprobar las herramientas

```bash
flutter --version
flutter doctor -v
```

Si Android solicita licencias pendientes, ejecútalo y acepta las condiciones:

```bash
flutter doctor --android-licenses
```

### 3. Descargar las dependencias

Desde la carpeta principal del proyecto:

```bash
flutter pub get
```

### 4. Configurar el backend

La URL de la API se define en `lib/config/api_config.dart`. Actualmente, el proyecto utiliza:

```text
https://project-topicos-1.onrender.com
```

Para compilar con ese servidor no necesitas modificar el archivo. Si vas a utilizar otro backend, coloca su dominio HTTPS raíz en el parámetro `API_BASE_URL`. **No agregues `/api` al final**, porque la aplicación lo incorpora automáticamente.

### 5. Compilar el APK de instalación

Ejecuta este comando desde la raíz del proyecto:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

Espera a que Flutter termine la compilación sin errores. El APK quedará generado en:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Ese es el archivo que debes copiar o compartir con el usuario para instalar la aplicación en su teléfono Android.

### 6. (Opcional) Verificar el proyecto antes de entregar

Puedes ejecutar estas comprobaciones:

```bash
flutter analyze
flutter test
```

## Permisos y seguimiento GPS

Para registrar correctamente los recorridos, el conductor debe habilitar la ubicación del teléfono y conceder los permisos de ubicación precisa y, cuando Android lo solicite, ubicación en segundo plano. La aplicación muestra una notificación mientras el seguimiento GPS está activo.

En algunos teléfonos, especialmente aquellos con restricciones agresivas de batería, puede ser necesario permitir que RSU-Project se ejecute sin restricciones durante el recorrido. La ubicación se comparte mientras el conductor mantiene un recorrido iniciado; al finalizarlo, la aplicación envía la última ubicación.

El backend filtra puntos GPS consecutivos que se encuentren a menos de 15 metros del último punto aceptado para reducir ruido y duplicados. Por ello, no se registra necesariamente una coordenada en cada intervalo si el teléfono no se ha desplazado lo suficiente.

## Consideración sobre la firma del APK

La configuración actual de `android/app/build.gradle.kts` utiliza la firma de depuración para el tipo `release`. Esto permite generar un APK para pruebas e instalación directa, pero no es una firma de publicación propia. Para distribuir una versión oficial o publicar en Google Play, configura una clave de firma de publicación y mantenla fuera del repositorio. **No compartas ni subas la clave privada o sus contraseñas.**

## Documentación completa

Para consultar más detalles sobre configuración de Android, ejecución en un dispositivo, permisos GPS y solución de problemas, revisa el [Manual de instalación y compilación para Android](docs/installation/README.md).

## Repositorios relacionados

- Aplicación móvil: https://github.com/AGonzalesCajusol/topicos_mobile
- Backend y aplicación web SGRS JLO: https://github.com/ErickCJS/project-topicos
