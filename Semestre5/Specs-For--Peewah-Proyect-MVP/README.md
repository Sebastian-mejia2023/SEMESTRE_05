# Peewah · Recomendador de eventos

App Flutter que ayuda al administrador de un evento recurrente a configurarlo en tres pasos: describe el evento, revisa los bloques sugeridos (formulario, cronograma y tareas) y revisa las fechas sugeridas para abrir inscripciones y enviar recordatorios. Las sugerencias salen de los eventos anteriores de su organización.

El backend es Supabase: Auth para las cuentas, la base de datos para organizaciones, eventos y recomendaciones, y Storage para las fotos de perfil. No hay servidor propio.

## Requisitos

- Flutter 3.x (Dart 3.x).
- Un proyecto de Supabase.
- El CLI de Supabase, para aplicar las migraciones.

## 1. Preparar Supabase

Las tablas, el bucket `avatars` y sus permisos se crean con las migraciones de `app/supabase/migrations/`. No se crean a mano en el dashboard.

Desde la carpeta `app/`:

```shell
supabase login
supabase link --project-ref <id-del-proyecto>
supabase db push
```

El id del proyecto es la parte de la URL antes de `.supabase.co`.

En el dashboard, en *Authentication → Providers → Email*, se puede dejar activo o apagado *Confirm email*. Si está activo, al registrarse llega un correo para confirmar la cuenta antes de iniciar sesión.

## 2. Variables de entorno

La app necesita dos valores de Supabase. No van escritos en el código ni se suben al repositorio.

| Variable | Dónde se encuentra |
|---|---|
| `SUPABASE_URL` | Dashboard → *Project Settings → API* → Project URL |
| `SUPABASE_PUBLISHABLE_KEY` | Dashboard → *Project Settings → API Keys* → Publishable key |

La publishable key es pública por diseño. Nunca uses la *secret key* ni la *service_role key* en la app.

Desde `app/`, copia la plantilla y llena los valores:

```shell
cp env.example.json env.json
```

En Windows (PowerShell): `Copy-Item env.example.json env.json`.

`env.json` está en `.gitignore`, así que no se sube.

## 3. Ejecutar

Desde `app/`:

```shell
flutter pub get
flutter run -d chrome --dart-define-from-file=env.json
```

Si falta `env.json` o algún valor, la app se detiene al arrancar con un mensaje que lo dice.

## 4. Probar

Desde `app/`:

```shell
flutter analyze
flutter test
```

Las pruebas no necesitan Supabase: usan un servicio de eventos falso (`test/helpers/`).

## Documentación

El proyecto sigue Spec Driven Development. Todo está en `docs/`:

- [PRD](docs/prd.md), [requisitos](docs/requisitos.md) y [architectural spine](docs/architectural_spine.md).
- [Modelo de datos](docs/modelo.md).
- [Specs funcionales](docs/specs/README.md) (`F-xx`) y el [reporte de la crítica](docs/specs/reporte.md).
- [Specs técnicas](docs/tecnicas/) (`TS-xx`), con sus tareas `T-xx`.
- [Avance de la implementación](docs/impl_progress.md): qué tareas están hechas.
- [Estándar de código](docs/standard_code.md).

Las skills que se usaron con la IA están en `.agents/skills/`.

## Entrega anterior

[Recorrido del prototipo navegable (MP4, 1:35)](peewah-recorrido-pc.mp4), con datos simulados.
