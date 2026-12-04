# POS Fácil (`pos_movil`)

Aplicación móvil y de tablet de **Punto de Venta (POS)** desarrollada en **Flutter**, diseñada para comercios minoristas, tiendas de abarrotes y fruterías (como *Frutería Doña Lupe*). Funciona completamente **offline** con base de datos local, control de inventario, cortes de caja por turno, auditoría de movimientos y un sistema granular de roles y permisos personalizables por usuario.

---

## Tabla de contenidos

1. [Características principales](#características-principales)
2. [Stack tecnológico](#stack-tecnológico)
3. [Arquitectura y estructura del proyecto](#arquitectura-y-estructura-del-proyecto)
4. [Sistema de roles y permisos](#sistema-de-roles-y-permisos)
5. [Requisitos previos](#requisitos-previos)
6. [Instalación y ejecución](#instalación-y-ejecución)
7. [Pruebas unitarias](#pruebas-unitarias)
8. [Compilación para producción](#compilación-para-producción)

---

## Características principales

### Punto de Venta y Cobro
- **Múltiples ventas abiertas en paralelo:** Permite atender a varios clientes al mismo tiempo manteniendo carritos independientes.
- **Venta por pieza o por peso (kg):** Cálculo automático tanto para productos por unidad como a granel (en gramos/kilogramos).
- **Cálculo exacto en centavos:** Toda la aritmética monetaria se maneja con enteros mediante `MoneyUtils` para evitar errores de redondeo con números flotantes.

### Productos e Inventario
- **Catálogo completo:** Alta, edición, búsqueda por nombre o código de barras, precio de venta, costo y stock mínimo.
- **Alertas de stock bajo:** Indicadores visuales en el panel principal y en inventario cuando un producto está agotado o por acabarse.
- **Exportación a CSV (`InventoryExportService`):** Genera archivos CSV con codificación **UTF-8 BOM** (compatible con acentos y "ñ" en Excel) listos para compartir. Oculta automáticamente columnas de costos y valuación si el usuario no tiene permiso para ver costos.

### Usuarios, Roles y Seguridad
- **Inicio de sesión con PIN de 4 dígitos:** Acceso rápido por usuario con soporte para PINs compartidos si el negocio lo requiere.
- **Roles base y permisos personalizados:** Roles de **Administrador** y **Cajero**, con la posibilidad de activar o desactivar permisos específicos por persona (`customPermissions`).
- **Auditoría de actividad:** Registro de movimientos por usuario consultable desde configuración o desde el perfil de cada empleado.

### Corte de Caja y Reportes
- **Gestión de turnos:** Apertura y cierre de caja por usuario con indicador de estado en tiempo real en el Dashboard.
- **Reportes:** Consulta de ventas, estadísticas y ganancias protegida por permisos.

### Experiencia de Usuario (UX)
- **Diseño responsivo:** Interfaz optimizada para pantallas de **celular** (2 columnas y bottom sheets) y **tablet** (cuadrículas amplias y diálogos centrados).
- **Temas de apariencia:** Soporte para modo **Claro**, **Oscuro** y **Automático** (según el sistema) con paleta personalizada (`PosColors`).
- **Configuración del negocio:** Personalización del nombre del comercio y acceso al asistente de primera vez (`/onboarding`).

---

## Stack tecnológico

| Categoría | Tecnología / Paquete |
| :--- | :--- |
| **Framework** | Flutter & Dart |
| **Gestión de estado** | `flutter_riverpod` |
| **Navegación** | `go_router` |
| **Base de datos local** | SQLite / Drift (`app_database.dart`) |
| **Formato de fechas y moneda** | `intl`, `MoneyUtils` |
| **Exportación y archivos** | `path_provider`, `share_plus` |
| **Pruebas** | `flutter_test` |

---

## Arquitectura y estructura del proyecto

El proyecto sigue una arquitectura modular orientada a funcionalidades (*feature-first*), separando el núcleo compartido (`core`), los widgets reutilizables (`shared`) y cada módulo de negocio (`features`):

```text
pos_movil/
├── lib/
│   ├── core/
│   │   ├── database/            # AppDatabase (Drift/SQLite) y entidades (User, Product, etc.)
│   │   ├── models/              # Modelos base como AppRole
│   │   ├── permissions/         # AppPermission y PermissionService
│   │   ├── theme/               # PosColors y themeModeProvider (claro/oscuro/auto)
│   │   └── utils/               # MoneyUtils (parseo y formateo exacto en centavos)
│   ├── features/
│   │   ├── auth/                # Login por PIN, AuthRepository y authStateProvider
│   │   ├── cash_close/          # Turnos activos y corte de caja
│   │   ├── dashboard/           # Pantalla principal responsiva con resumen y accesos
│   │   ├── inventory/           # Existencias, alertas de stock e InventoryExportService
│   │   ├── products/            # Catálogo, buscador y formulario de productos
│   │   ├── reports/             # Reportes de ventas y ganancias
│   │   ├── sales/               # Carritos múltiples y flujo de cobro
│   │   └── settings/            # Configuración del negocio, usuarios y UserPermissionsSheet
│   └── shared/
│       └── widgets/             # PermissionGate, SearchField, StateViews (Loading/Error)
├── test/                        # Pruebas unitarias de reglas de negocio y permisos
└── pubspec.yaml
```

---

## Sistema de roles y permisos

El control de acceso se centraliza en `PermissionService` (`lib/core/permissions/permission_service.dart`) y se aplica en la interfaz mediante `PermissionService.canUser(user, permission)` y el widget `PermissionGate`.

### Permisos disponibles (`AppPermission`)

| Permiso | Descripción | Admin (defecto) | Cajero (defecto) |
| :--- | :--- | :---: | :---: |
| `sell` | Cobrar y hacer ventas | Sí | Sí |
| `viewProducts` | Ver catálogo y precios | Sí | Sí |
| `manageProducts` | Crear, modificar o borrar productos | Sí | No |
| `viewCosts` | Ver costos de compra y valuación | Sí | No |
| `manageInventory` | Registrar entradas, ajustes y mermas | Sí | No |
| `ownCashClose` | Abrir turno y cerrar su propia caja | Sí | Sí |
| `shareOwnCashClose` | Compartir resumen de su corte | Sí | Sí |
| `viewAllCashCloses` | Consultar cortes de otros usuarios | Sí | No |
| `viewReports` | Acceder a estadísticas y ventas | Sí | No |
| `exportReports` | Exportar archivos CSV / Excel | Sí | No |
| `manageSettings` | Administrar usuarios, permisos y negocio | Sí | No |
| `changeTheme` | Alternar entre modo claro y oscuro | Sí | Sí |

> **Nota:** Si un usuario tiene `customPermissions` configurado en la base de datos, estos sobrescriben los permisos por defecto de su rol.

---

## Requisitos previos

- **Flutter SDK** (versión estable 3.x o superior)
- **Dart SDK** (incluido con Flutter)
- **Android Studio / VS Code** con emulador Android, dispositivo físico o simulador iOS configurado

---

## Instalación y ejecución

1. **Clonar el repositorio:**
   ```bash
   git clone <URL_DEL_REPOSITORIO>
   cd pos_movil
   ```

2. **Instalar dependencias:**
   ```bash
   flutter pub get
   ```

3. **Generar archivos de código (Drift / Riverpod):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Ejecutar la aplicación en modo desarrollo:**
   ```bash
   flutter run
   ```

---

## Pruebas unitarias

El proyecto incluye pruebas unitarias para validar la lógica crítica del negocio:
- Conversión y formateo exacto de centavos (`MoneyUtils`).
- Cálculo de totales en carritos mixtos (productos por pieza y por kilo).
- Reglas de permisos por defecto entre Cajero y Administrador (`PermissionService`).

Para ejecutarlas:

```bash
flutter test
```

---

## Compilación para producción

- **Generar APK para Android (instalación directa):**
  ```bash
  flutter build apk --release
  ```

- **Generar App Bundle para Google Play:**
  ```bash
  flutter build appbundle --release
  ```