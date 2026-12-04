# Ejemplo: escritorio de tubos

Usa este esquema para separar los datos del perfil, la geometría reutilizable, las conexiones y el diseño concreto. El repositorio `escritorio-tubos` contiene la estructura inicial; sus carpetas incluyen notas sobre el papel de cada una.

## Qué va en cada carpeta

| Carpeta | Pregunta | Contenido |
|---|---|---|
| `materiales/` | ¿Qué existe? | Datos de perfiles disponibles: sección, ancho, alto, espesor y material cuando se conozca. |
| `piezas/` | ¿Cómo se dibuja? | Geometría reutilizable; por ejemplo, un módulo de tubo que recibe un perfil y una longitud. |
| `uniones/` | ¿Cómo se conectan? | Un archivo por tipo de unión, con su geometría y parámetros. |
| `proyecto/` | ¿Qué construyo? | Medidas particulares del escritorio y el ensamblaje final. |

Mantén las dimensiones en milímetros. Los datos reutilizables van en `materiales/` y `piezas/`; las medidas elegidas para un escritorio específico van en `proyecto/`.

## Archivos sugeridos

- `materiales/perfiles.scad`: definiciones de los perfiles que se van a usar.
- `piezas/tubo.scad`: geometría paramétrica de un tramo de tubo.
- `uniones/<tipo>.scad`: un archivo por tipo de conexión seleccionado.
- `proyecto/medidas.scad`: ancho, fondo, alto y otras medidas del diseño, una vez definidas.
- `proyecto/ensamblaje.scad`: punto de entrada que combina las piezas y uniones para formar el escritorio.

Estos nombres son una propuesta. Añade los archivos cuando las decisiones de perfil y unión estén tomadas; no inventes dimensiones antes de medirlas o elegir el material.

## Flujo

1. Elige el perfil y registra sus dimensiones en `materiales/`.
2. Modela la pieza tubular de forma genérica en `piezas/`.
3. Describe cada tipo de conexión por separado en `uniones/`.
4. Define las medidas del escritorio y coloca las piezas en `proyecto/`.
5. Abre `proyecto/ensamblaje.scad` en OpenSCAD para revisar el conjunto.
