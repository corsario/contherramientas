# Obras Control — Fase 5

Aplicación Android en Flutter para controlar herramientas de construcción distribuidas entre varias obras. Esta fase incluye la **base técnica (Fase 1)**, los módulos de **Obras, Herramientas y Trabajadores (Fase 2)**, **Almacén, Traslados y Reportes (Fase 3)**, **Configuración, alertas y respaldo (Fase 4)** y ahora **Códigos QR y de barras (Fase 5)**. No quedan fases pendientes del plan original.

## Qué incluye

- Proyecto Flutter (Dart + Material 3) con diseño adaptable a teléfono y tableta.
- Base de datos relacional local con `sqflite`: tablas `obras`, `herramientas`, `trabajadores`, `movimientos`, `traslados`, `detalle_traslado`, `usuarios` y `configuracion`.
- Restricciones de integridad en SQLite: llaves foráneas, `CHECK`, índices y disparadores que hacen inmutables los movimientos e impiden borrar obras, herramientas o trabajadores con registros.
- Datos de ejemplo cargados automáticamente la primera vez que se abre la aplicación.
- Inicio de sesión con correo y contraseña. Las contraseñas se guardan con PBKDF2-HMAC-SHA256 y sal aleatoria; nunca en texto plano.
- Roles `administrador`, `almacenista` y `consulta`, con permisos centralizados en `lib/domain/permisos.dart`.
- Módulo **Obras**: alta, edición, desactivación/reactivación, filtros, buscador e inventario de herramientas por obra.
- Módulo **Herramientas**: registro con código único, categoría, marca, modelo, serie, foto, fecha y valor de compra, observaciones, estado, ubicación (almacén central u obra) y responsable; control individual o por cantidad; filtros por obra, categoría, estado y trabajador; kardex (historial inmutable).
- Módulo **Trabajadores**: alta, edición, desactivación/reactivación, foto, obra asignada, herramientas a su cargo e historial de movimientos.
- Módulo **Almacén**: salidas de herramientas disponibles a un trabajador en una obra y devoluciones con estado de llegada, con validación de obra y trabajador.
- Módulo **Traslados**: solicitud, envío, recepción y cancelación entre ubicaciones, con bloqueo de herramientas no disponibles y actualización de ubicación al recibir.
- Módulo **Reportes**: generación de PDF de herramientas y traslados y Excel de movimientos (kardex), guardados en el almacenamiento de la app.
- Módulo **Configuración**: días para alerta de devolución, listado de alertas (asignaciones vencidas, estados críticos, traslados pendientes, herramientas en obras finalizadas) y respaldo/restauración en JSON.
- Módulo **Códigos**: generación de QR y código de barras por herramienta y escaneo para abrir su detalle.
- Pantallas con botones grandes, buscador y filtros; modo solo lectura para roles sin permiso de gestión.
- Pruebas automatizadas de esquema, datos de ejemplo, login, sesión, roles, inmutabilidad, restricciones y repositorios de Fase 2.
- Flujo de GitHub Actions que analiza, prueba y compila el APK de release.

## Usuarios de ejemplo

| Rol | Correo | Contraseña | Permisos |
|---|---|---|---|
| Administrador | `admin@obrascontrol.app` | `Admin123!` | Control total |
| Almacenista | `almacen@obrascontrol.app` | `Almacen123!` | Ingresos, salidas, devoluciones y traslados |
| Consulta | `consulta@obrascontrol.app` | `Consulta123!` | Solo lectura y exportación de reportes |

En la pantalla de login, los botones de **Accesos de ejemplo** completan el correo y la contraseña e inician sesión directamente.

## Datos de ejemplo

- **3 obras:** Residencial Los Álamos (activa), Puente Río Verde (activa) y Centro Comercial Mirador (finalizada).
- **5 trabajadores** activos, asignados a las obras.
- **16 herramientas:** individuales y por cantidad (lote de 3 cintas, 50 pares de guantes, 20 conos), en todos los estados: disponible, asignada, en traslado, en mantenimiento, dañada, perdida y dada de baja.
- **3 traslados:** uno en tránsito, uno recibido y uno en estado solicitud.
- **30 movimientos** de kardex que respaldan el estado y la ubicación actual de cada herramienta.

## Dependencias añadidas en Fase 2 y 3

- `flutter_localizations` (SDK): interfaz en español.
- `image_picker: ^1.1.2`: tomar o elegir fotos de herramientas y trabajadores.
- `path_provider: ^2.1.4`: guardar archivos en el almacenamiento de la app.
- `pdf: ^3.11.1`: generación de reportes PDF.
- `excel: ^4.0.6`: generación de reportes XLSX.
- `file_picker: ^8.1.2`: selección de archivos de respaldo.
- `qr_flutter: ^4.1.0`, `barcode_widget: ^2.0.4` y `mobile_scanner: ^5.2.3`: generación y escaneo de códigos.

## Modelo de datos

| Tabla | Campos principales |
|---|---|
| `usuarios` | nombre, correo único, hash de contraseña, rol, activo |
| `obras` | nombre, código único, dirección, responsable, fecha de inicio, fecha de fin, estado, activo |
| `herramientas` | código único, nombre, categoría, marca, modelo, número de serie, foto, fecha y valor de compra, observaciones, es_por_cantidad, cantidad, estado, ubicación (almacén central u obra), trabajador responsable |
| `trabajadores` | nombre, documento único, cargo, teléfono, obra asignada, foto, activo |
| `movimientos` | herramienta, tipo, cantidad, origen, destino, trabajador, estado resultante, condición, traslado, usuario, fecha y hora |
| `traslados` | origen, destino, estado, responsables de envío y recepción, fechas, observaciones |
| `detalle_traslado` | traslado, herramienta, cantidad, estado previo de la herramienta |

### Reglas ya protegidas en la base de datos

- Una herramienta individual solo tiene una ubicación y un responsable a la vez; su cantidad debe ser 1.
- Una herramienta `asignada` debe tener trabajador; una ubicada en obra debe indicar la obra.
- Los movimientos no se pueden actualizar ni eliminar (triggers `movimientos_no_actualizar` y `movimientos_no_eliminar`).
- No se pueden eliminar herramientas, obras ni trabajadores con movimientos o registros asociados; solo desactivarlos.
- Los traslados no pueden tener el mismo origen y destino.
- El correo del usuario es único sin distinguir mayúsculas.

### Reglas de negocio de Fase 2 (capa de datos)

- Toda alta, edición o baja de herramienta genera un movimiento en el kardex.
- Una herramienta solo puede ubicarse en una obra o asignarse a un trabajador si la obra está activa y el trabajador está activo; en edición se conserva la asignación anterior aunque ya no esté activa.
- El código de obra y de herramienta y el documento del trabajador se normalizan a mayúsculas y se validan sin distinguir mayúsculas.
- No se eliminan obras, herramientas ni trabajadores: se desactivan (obras y trabajadores con `activo = 0`; herramientas con `estado = 'baja'`).
- Un trabajador con herramientas asignadas puede desactivarse; la aplicación avisa en la confirmación y conserva el historial.
- El administrador es el único rol con permiso para crear, editar o desactivar obras, herramientas y trabajadores; el almacenista y la consulta son de solo lectura en estos módulos.

## Estructura del proyecto

```text
.
├── .github/workflows/build-apk.yml       # Compila y publica el APK en GitHub Actions
├── android/                              # Proyecto Android (Gradle Kotlin DSL, Flutter 3.50)
├── lib/
│   ├── main.dart                         # Punto de entrada
│   ├── app.dart                          # MaterialApp, localización en español y decisión carga/login/inicio
│   ├── core/
│   │   ├── formato.dart                  # Fechas y números
│   │   ├── fotos/foto_servicio.dart      # Copia de fotos al almacenamiento de la app
│   │   ├── theme.dart                    # Colores y estilos
│   │   └── seguridad/password_hasher.dart# PBKDF2-HMAC-SHA256 con sal
│   ├── data/
│   │   ├── database/
│   │   │   ├── app_database.dart         # Apertura de SQLite
│   │   │   ├── esquema.dart              # Tablas, índices, CHECK y triggers
│   │   │   └── seed_datos.dart           # Datos de ejemplo
│   │   ├── models/
│   │   │   ├── enums.dart                # Roles, estados, categorías, tipos
│   │   │   ├── entradas.dart             # Datos de formularios
│   │   │   ├── modelos.dart              # Usuario, Obra, Herramienta, Trabajador, Movimiento, ...
│   │   │   └── vistas.dart               # HerramientaVista, TrabajadorVista
│   │   └── repositories/
│   │       ├── almacen_repository.dart   # Salidas y devoluciones
│   │       ├── auth_repository.dart      # Login y sesión
│   │       ├── consulta_util.dart        # Utilidades de búsqueda (LIKE)
│   │       ├── datos_exception.dart      # Errores de datos y permisos
│   │       ├── herramientas_repository.dart
│   │       ├── movimientos_helper.dart   # Registro de movimientos
│   │       ├── movimientos_repository.dart
│   │       ├── obras_repository.dart
│   │       ├── resumen_repository.dart   # Conteo de tablas
│   │       ├── traslados_repository.dart # Solicitudes, envío, recepción, cancelación
│   │       └── trabajadores_repository.dart
│   ├── domain/permisos.dart              # Permisos por rol
│   ├── state/sesion_controller.dart      # Estado de sesión (ChangeNotifier)
│   ├── widgets/
│   │   ├── campo_fecha.dart
│   │   ├── campo_foto.dart
│   │   ├── comunes.dart
│   │   └── movimiento_tile.dart
│   └── features/
│       ├── auth/login_screen.dart        # Login responsive
│       ├── inicio/inicio_screen.dart     # Inicio y acceso a módulos
│       ├── obras/                       # Obras: lista, formulario, detalle
│       ├── herramientas/                # Herramientas: lista, formulario, detalle, tarjeta
│       ├── trabajadores/                # Trabajadores: lista, formulario, detalle
│       ├── almacen/                     # Almacén: salida y devolución
│       ├── traslados/                   # Traslados: lista, solicitud, detalle
│       ├── reportes/                    # Reportes: PDF y Excel
│       ├── configuracion/               # Configuración, alertas y respaldo
│       └── codigos/                     # QR y código de barras
├── test/
│   ├── almacen_repository_test.dart
│   ├── auth_repository_test.dart
│   ├── formato_test.dart
│   ├── herramientas_repository_test.dart
│   ├── obras_repository_test.dart
│   ├── password_hasher_test.dart
│   ├── permisos_test.dart
│   ├── traslados_repository_test.dart
│   └── trabajadores_repository_test.dart
├── tool/generate_icons.ps1               # Regenera los iconos del lanzador (Windows)
├── pubspec.yaml
├── analysis_options.yaml
└── README.md
```

## Compilar el APK en GitHub Actions

No hace falta instalar Flutter ni Android SDK en tu equipo. El repositorio incluye el flujo `.github/workflows/build-apk.yml`.

1. Crea un repositorio en GitHub y sube el contenido de esta carpeta a la rama `main` (o `master`).
2. Entra a la pestaña **Actions** del repositorio.
3. Abre el flujo **Compilar APK Android**. Se ejecuta solo con cada `push` a `main`/`master`, o puedes lanzarlo a mano con **Run workflow**.
4. Cuando termine en verde, abre la ejecución y descarga el artefacto **`obras-control-apk`**.
5. Descomprime el artefacto: dentro está `app-release.apk`, listo para instalar en un Android.

El flujo ejecuta, en orden:

```bash
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build apk --release
```

y publica `build/app/outputs/flutter-apk/app-release.apk`.

Notas:

- El flujo usa Java 17 y la rama estable de Flutter (plantilla Android generada con Flutter 3.50: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20).
- El APK de release se firma con la clave de depuración para que se pueda instalar directamente. Para publicar en Google Play debes configurar tu propio keystore y no subirlo al repositorio.
- El APK incluye todas las arquitecturas (universal). Si necesitas un APK más liviano por arquitectura, ejecuta `flutter build apk --split-per-abi` en un equipo con Flutter.

## Compilar localmente (opcional)

Si tienes Flutter 3.50 estable y JDK 17 instalados:

```bash
flutter pub get
flutter test
flutter build apk --release
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`.

## Verificación de esta entrega

Esta entrega se creó en un entorno sin Flutter ni Android SDK y sin instalar herramientas, según lo solicitado. Por eso el APK no se compiló aquí: la compilación, el análisis y las pruebas se ejecutan en GitHub Actions al subir el proyecto.

Se hizo una revisión estática local: 59 archivos Dart con delimitadores balanceados, imports relativos y de paquete resueltos, sin `print(` ni marcadores TODO/FIXME, y `pubspec.yaml` sin tabuladores. Además, el SQL de `esquema.dart` se ejecutó en SQLite real con Python en la Fase 1: se crearon las 9 tablas y 8 índices, y se comprobaron los 5 disparadores y 12 reglas de restricción. No se ejecutó `flutter analyze`, `flutter test` ni `flutter build apk` en este equipo.

## Estado del plan

Todas las fases del plan original están implementadas. No quedan módulos pendientes.
