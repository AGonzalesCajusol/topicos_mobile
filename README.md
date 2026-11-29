# RSU-Project

Aplicación móvil Flutter para el personal conductor del Sistema de Gestión de Residuos Sólidos. Permite consultar programaciones, iniciar y finalizar recorridos y registrar su trazado mediante ubicaciones GPS.

## Requisitos

- Flutter estable con Dart compatible con `pubspec.yaml`.
- Android SDK y licencias aceptadas.
- Acceso a Internet para consultar el backend y los mapas de OpenStreetMap.

## Seguimiento GPS en Android

1. Inicia el recorrido desde su pantalla de detalle mientras la aplicación está visible.
2. Mantén habilitados los permisos de ubicación precisa y ubicación en segundo plano.
3. La aplicación muestra una notificación persistente mientras el seguimiento GPS está activo.
4. En teléfonos Samsung, revisa que el uso de batería de RSU-Project no esté restringido si el sistema suspende la app al apagar la pantalla.

La aplicación registra una ruta GPS; **no implementa un contador de pasos del acelerómetro**. El backend evita guardar puntos consecutivos a menos de 15 metros del último punto aceptado, para reducir ruido y duplicados. Por eso el trazo no añade una coordenada cada cinco segundos si el dispositivo no se ha desplazado lo suficiente.

La ubicación se comparte únicamente mientras el conductor mantiene un recorrido iniciado. Al finalizar, la app envía el punto GPS final antes de cerrar el recorrido.

## Backend

La URL base se configura en `lib/config/api_config.dart` y puede sustituirse al compilar mediante `--dart-define=API_BASE_URL=...`.

## Comprobaciones y APK

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://project-topicos-1.onrender.com
```

El APK se genera en `build/app/outputs/flutter-apk/app-release.apk`.
