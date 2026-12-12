# Target Florida: guía total para entender y sustentar

Este documento explica todo el proyecto desde cero: qué hay en `src/`, qué hace cada archivo, qué hace cada bloque de SQL, cómo se leen los diagramas y, sobre todo, qué responder si en la sustentación preguntan "¿qué pasa si quitas esta relación?", "¿qué pasa si modificas esta llave foránea?" o "¿qué pasa si cambias este trigger?".

Cada concepto importante está escrito de dos formas:

- **Técnico:** la definición formal, con las palabras que usa la profesora.
- **Sencillo:** la misma idea explicada como si tuvieras 5 años.

> Nota: los diagramas están en PDF y no pude verlos como imagen. La explicación de la notación y de las relaciones se basa en el texto extraído de los PDF y en el `README.md`. La notación es la estándar de Barker.

---

## Tabla de contenido

1. [Cómo usar esta guía](#1-cómo-usar-esta-guía)
2. [La idea en 30 segundos](#2-la-idea-en-30-segundos)
3. [Conceptos base: técnico y sencillo](#3-conceptos-base-técnico-y-sencillo)
4. [Glosario técnico completo](#4-glosario-técnico-completo)
5. [Los cuatro archivos y el orden de ejecución](#5-los-cuatro-archivos-y-el-orden-de-ejecución)
6. [DDL: target-florida-ddl.sql línea por línea](#6-ddl-target-florida-ddlsql-línea-por-línea)
7. [DML: target-florida-dml.sql bloque por bloque](#7-dml-target-florida-dmlsql-bloque-por-bloque)
8. [DQL: target-florida-dql.sql línea por línea](#8-dql-target-florida-dqlsql-línea-por-línea)
9. [PL/SQL: target-florida-plsql.sql línea por línea](#9-plsql-target-florida-plsqlsql-línea-por-línea)
10. [Los diagramas: cómo leerlos](#10-los-diagramas-cómo-leerlos)
11. [Normalización: 1FN, 2FN y 3FN](#11-normalización-1fn-2fn-y-3fn)
12. [Cómo funciona el sistema: las conexiones](#12-cómo-funciona-el-sistema-las-conexiones)
13. [Lo que la base de datos controla y lo que no](#13-lo-que-la-base-de-datos-controla-y-lo-que-no)
14. [¿Qué pasa si...? Escenarios de sustentación](#14-qué-pasa-si-escenarios-de-sustentación)
15. [Preguntas de sustentación con respuestas](#15-preguntas-de-sustentación-con-respuestas)
16. [Frases para la sustentación](#16-frases-para-la-sustentación)
17. [Errores de Oracle y qué significan](#17-errores-de-oracle-y-qué-significan)
18. [Cómo ejecutar los scripts](#18-cómo-ejecutar-los-scripts)
19. [Resumen final](#19-resumen-final)

---

## 1. Cómo usar esta guía

- Si tienes **10 minutos**: lee las secciones 2, 13 y 15.
- Si tienes **una hora**: lee todo en orden.
- Si te preguntan algo puntual en la sustentación: busca la tabla o la pregunta en las secciones 14 y 15.
- Si no entiendes una palabra: búscala en el glosario de la sección 4.

La idea no es memorizar todo, sino entender **tres cosas**:

1. Qué guarda cada tabla y con quién se conecta.
2. Qué reglas las protegen (PK, FK, UNIQUE, CHECK, NOT NULL).
3. Qué pasa cuando esas reglas se quitan o se cambian.

---

## 2. La idea en 30 segundos

Target Florida es una tienda de ropa. En vez de llevar todo en papel, usa **Oracle Database**, que es como un archivador gigante lleno de **tablas**.

- Una **tabla** es una hoja de cuaderno con filas y columnas.
- Una **fila** es un registro completo: "la venta número 5", "el producto Nike".
- Una **columna** es un dato de ese registro: nombre, precio, fecha.
- Una **llave primaria (PK)** es la cédula única de cada fila.
- Una **llave foránea (FK)** es una flecha que dice: "este dato pertenece a una fila de otro cuaderno".

Los cuatro archivos de `src/` son cuatro etapas:

| Archivo | Nombre técnico | Qué hace | Analogía |
|---|---|---|---|
| `target-florida-ddl.sql` | DDL | Construye las 25 tablas vacías y sus reglas | Construir el archivador y los cuadernos |
| `target-florida-dml.sql` | DML | Llena las tablas con datos de ejemplo | Escribir datos de prueba |
| `target-florida-plsql.sql` | PL/SQL | Crea funciones, procedimientos y triggers | Poner porteros y ayudantes automáticos |
| `target-florida-dql.sql` | DQL | Hace los tres reportes | Hacer las preguntas y sacar las cuentas |

Se ejecutan en este orden: **DDL → DML → PL/SQL → DQL**. No se puede llenar un cuaderno que no existe, ni consultar datos que no se han cargado.

---

## 3. Conceptos base: técnico y sencillo

### 3.1 Base de datos

- **Técnico:** conjunto organizado de datos almacenados electrónicamente y gestionado por un Sistema de Gestión de Bases de Datos (SGBD).
- **Sencillo:** un archivador gigante donde la tienda guarda todo.
- **En el proyecto:** Oracle Database.

### 3.2 SGBD

- **Técnico:** software que permite definir, manipular, consultar, proteger y administrar una base de datos.
- **Sencillo:** el bibliotecario que cuida el archivador y hace cumplir las reglas.
- **En el proyecto:** Oracle Database.

### 3.3 Tabla

- **Técnico:** estructura bidimensional de filas y columnas con un esquema definido.
- **Sencillo:** una hoja de cuaderno.
- **En el proyecto:** 25 tablas.

### 3.4 Fila o registro

- **Técnico:** una tupla; una ocurrencia concreta de una entidad.
- **Sencillo:** una línea escrita en la hoja.
- **En el proyecto:** una venta, un producto, una persona.

### 3.5 Columna o atributo

- **Técnico:** una propiedad con nombre y tipo de dato.
- **Sencillo:** un campo de la hoja.
- **En el proyecto:** `first_name`, `price`, `sale_date`.

### 3.6 Tipo de dato

- **Técnico:** dominio de valores permitidos y operaciones válidas.
- **Sencillo:** qué se puede escribir en la columna: números, texto o fechas.
- **En el proyecto:** `NUMBER`, `VARCHAR2`, `CHAR`, `DATE`.

### 3.7 SQL

- **Técnico:** lenguaje declarativo estándar para definir, manipular y consultar datos relacionales.
- **Sencillo:** el idioma para hablar con el archivador.
- **En el proyecto:** los cuatro scripts.

### 3.8 DDL

- **Técnico:** sublenguaje de definición de datos (`CREATE`, `ALTER`, `DROP`, `TRUNCATE`).
- **Sencillo:** construir o cambiar los cuadernos.
- **En el proyecto:** `target-florida-ddl.sql`.

### 3.9 DML

- **Técnico:** sublenguaje de manipulación de datos (`INSERT`, `UPDATE`, `DELETE`, `MERGE`).
- **Sencillo:** escribir, corregir o borrar datos.
- **En el proyecto:** `target-florida-dml.sql`.

### 3.10 DQL

- **Técnico:** sublenguaje de consulta (`SELECT`).
- **Sencillo:** hacer preguntas.
- **En el proyecto:** `target-florida-dql.sql`.

### 3.11 TCL

- **Técnico:** sublenguaje de control de transacciones (`COMMIT`, `ROLLBACK`, `SAVEPOINT`).
- **Sencillo:** guardar o deshacer.
- **En el proyecto:** `COMMIT` en el DML y `ROLLBACK` en el PL/SQL.

### 3.12 DCL

- **Técnico:** sublenguaje de control de permisos (`GRANT`, `REVOKE`).
- **Sencillo:** decir quién puede entrar y qué puede tocar.
- **En el proyecto:** no se usa.

### 3.13 PL/SQL

- **Técnico:** extensión procedural de Oracle para programar bloques, funciones, procedimientos, triggers y paquetes.
- **Sencillo:** el idioma para dar instrucciones automáticas.
- **En el proyecto:** `target-florida-plsql.sql`.

### 3.14 Esquema

- **Técnico:** conjunto de objetos (tablas, vistas, secuencias, etc.) propiedad de un usuario.
- **Sencillo:** la carpeta donde vive todo.
- **En el proyecto:** el esquema de Oracle donde se ejecutan los scripts.

### 3.15 Transacción

- **Técnico:** unidad lógica de trabajo que termina con `COMMIT` o `ROLLBACK`.
- **Sencillo:** un grupo de cambios que se guardan todos o ninguno.
- **En el proyecto:** el DML hace `COMMIT`; el procedimiento no hace `COMMIT` para que el llamador decida.

### 3.16 ACID

- **Técnico:** Atomicidad, Consistencia, Aislamiento y Durabilidad.
- **Sencillo:** todo o nada; las reglas siempre se cumplen; dos personas no se pisan; lo guardado queda guardado.
- **En el proyecto:** `COMMIT`/`ROLLBACK`, restricciones, bloqueos y redo de Oracle.

### 3.17 Integridad

- **Técnico:** conjunto de reglas que mantienen los datos correctos y consistentes.
- **Sencillo:** que no haya datos mentirosos, incompletos o apuntando a la nada.
- **Tipos:** integridad de entidad, integridad referencial e integridad de dominio.

### 3.18 Integridad de entidad

- **Técnico:** la PK debe ser única y no nula.
- **Sencillo:** cada fila tiene cédula y no se repite.

### 3.19 Integridad referencial

- **Técnico:** toda FK debe apuntar a una PK o UNIQUE existente, o ser `NULL` si la relación es opcional.
- **Sencillo:** toda flecha debe llegar a una fila real.

### 3.20 Integridad de dominio

- **Técnico:** los valores deben pertenecer al dominio definido por el tipo, `CHECK`, `NOT NULL` y `DEFAULT`.
- **Sencillo:** cada columna solo acepta lo que debe.

### 3.21 Llave primaria (PK)

- **Técnico:** restricción que identifica unívocamente cada fila; no admite `NULL`; solo hay una por tabla; puede ser compuesta; crea un índice único.
- **Sencillo:** la cédula de la fila.
- **En el proyecto:** `persons.person_id`, `variants.variant_id`, `sale_details(sale_id, variant_id)`.

### 3.22 Llave foránea (FK)

- **Técnico:** restricción que exige que los valores de una columna existan en una PK o UNIQUE de otra tabla; puede ser compuesta; puede ser `NULL` si es opcional; en Oracle no crea índice automáticamente.
- **Sencillo:** una flecha a otra hoja.
- **En el proyecto:** `variants.product_id → products.product_id`.

### 3.23 UNIQUE

- **Técnico:** restricción que impide valores repetidos; en Oracle permite múltiples `NULL`; crea un índice único.
- **Sencillo:** no se puede repetir.
- **En el proyecto:** `products.sku`, `variants(product_id, size, color, material)`.

### 3.24 CHECK

- **Técnico:** restricción de dominio que exige una condición booleana; no puede consultar otras tablas.
- **Sencillo:** solo permite ciertos valores.
- **En el proyecto:** `status IN (...)`, `amount > 0`, `variant_size IN (...)`.

### 3.25 NOT NULL

- **Técnico:** restricción que impide el valor `NULL`.
- **Sencillo:** obligatorio.
- **En el proyecto:** `first_name`, `sale_date`, `customer_id`.

### 3.26 DEFAULT

- **Técnico:** valor que se usa cuando el `INSERT` no especifica la columna.
- **Sencillo:** valor automático.
- **En el proyecto:** `customers.person_type DEFAULT 'C'`, `variants.stock DEFAULT 0`.

### 3.27 NULL

- **Técnico:** ausencia de valor; no es 0 ni cadena vacía (en Oracle, `''` se guarda como `NULL`); las comparaciones con `NULL` dan `UNKNOWN`; se usa `IS NULL`.
- **Sencillo:** "no hay dato"; no es lo mismo que 0.
- **En el proyecto:** `sales.layaway_id` es `NULL` en ventas normales.

### 3.28 Constraint

- **Técnico:** regla declarativa que el SGBD verifica.
- **Sencillo:** regla del juego.
- **En el proyecto:** `persons_pk`, `variants_combo_uk`, `payments_arc_ck`.

### 3.29 Índice

- **Técnico:** estructura auxiliar que acelera búsquedas; las PK y UNIQUE crean índices únicos; las FK no.
- **Sencillo:** el índice de un libro.
- **En el proyecto:** Oracle crea índices para las PK y UNIQUE; no hay índices manuales.

### 3.30 Secuencia

- **Técnico:** objeto que genera números secuenciales; `NEXTVAL`/`CURRVAL`; no se revierte con `ROLLBACK`; puede tener huecos.
- **Sencillo:** un contador automático.
- **En el proyecto:** `inv_adj_seq`.

### 3.31 Trigger

- **Técnico:** bloque PL/SQL que se ejecuta automáticamente ante un evento (`INSERT`, `UPDATE`, `DELETE`) sobre una tabla o vista; puede ser `BEFORE`, `AFTER` o `INSTEAD OF`; de fila o de sentencia.
- **Sencillo:** un guardia automático.
- **En el proyecto:** `trg_sale_details_stock`, `trg_scm_customer_check`.

### 3.32 Función

- **Técnico:** subprograma que devuelve un valor y puede usarse dentro de SQL; no debería modificar datos.
- **Sencillo:** una calculadora.
- **En el proyecto:** `fn_customer_credit_balance`.

### 3.33 Procedimiento

- **Técnico:** subprograma que ejecuta acciones y puede modificar datos; se invoca con `CALL` o `EXEC`.
- **Sencillo:** un ayudante que hace una tarea.
- **En el proyecto:** `sp_register_adjustment`.

### 3.34 Excepción

- **Técnico:** evento de error que interrumpe el bloque y puede capturarse con `EXCEPTION`.
- **Sencillo:** una alarma.
- **En el proyecto:** `NO_DATA_FOUND`, `RAISE_APPLICATION_ERROR`.

### 3.35 RAISE_APPLICATION_ERROR

- **Técnico:** lanza un error de usuario con un código entre -20000 y -20999.
- **Sencillo:** el guardia grita un mensaje.
- **En el proyecto:** `-20001`, `-20002`, `-20003`, `-20010`, `-20020`.

### 3.36 FOR UPDATE

- **Técnico:** bloquea las filas seleccionadas hasta el final de la transacción.
- **Sencillo:** pone un letrero de "ocupado".
- **En el proyecto:** el procedimiento y el trigger de stock lo usan para evitar que dos usuarios cambien el mismo stock a la vez.

### 3.37 COMMIT

- **Técnico:** confirma la transacción; hace los cambios permanentes y visibles; libera bloqueos.
- **Sencillo:** guardar.
- **En el proyecto:** al final del DML.

### 3.38 ROLLBACK

- **Técnico:** deshace los cambios desde el último `COMMIT`; libera bloqueos.
- **Sencillo:** deshacer.
- **En el proyecto:** al final del script PL/SQL para deshacer las pruebas.

### 3.39 Deadlock

- **Técnico:** dos sesiones se bloquean mutuamente; Oracle detecta y termina una con `ORA-00060`.
- **Sencillo:** dos personas se agarran las manos y no se sueltan.
- **En el proyecto:** posible si dos transacciones bloquean variantes en orden distinto; poco probable con este diseño.

### 3.40 Normalización

- **Técnico:** proceso de organizar atributos en tablas para eliminar redundancia y anomalías, basado en dependencias funcionales.
- **Sencillo:** ordenar los cuadernos para no repetir datos.
- **En el proyecto:** el modelo está en 3FN.

### 3.41 Dependencia funcional

- **Técnico:** `X → Y` si cada valor de `X` determina un único valor de `Y`.
- **Sencillo:** si sé `X`, puedo saber `Y`.
- **En el proyecto:** `product_id → sku, name, category_id`.

### 3.42 Llave candidata

- **Técnico:** superclave minimal; un conjunto mínimo de columnas que identifica una fila.
- **Sencillo:** una posible cédula.
- **En el proyecto:** `products.sku`; `variants(product_id, variant_size, color, material)`.

### 3.43 Entidad

- **Técnico:** objeto del mundo real con atributos y relaciones.
- **Sencillo:** una cosa importante.
- **En el proyecto:** PERSON, PRODUCT, VARIANT, SALE.

### 3.44 Relación

- **Técnico:** asociación entre entidades.
- **Sencillo:** una flecha entre cosas.
- **En el proyecto:** PRODUCT–VARIANT, SALE–CUSTOMER.

### 3.45 Cardinalidad

- **Técnico:** máximo de ocurrencias de una relación (1:1, 1:N, N:M).
- **Sencillo:** cuántos pueden ser como máximo.
- **En el proyecto:** un producto tiene muchas variantes (1:N).

### 3.46 Modalidad o participación

- **Técnico:** mínimo de ocurrencias (obligatoria u opcional).
- **Sencillo:** si es obligatorio o no.
- **En el proyecto:** una venta debe tener cliente y empleado (obligatoria); `layaway_id` es opcional.

### 3.47 Entidad asociativa

- **Técnico:** entidad que representa una relación N:M con atributos propios.
- **Sencillo:** una tabla que une dos cosas y guarda datos extra.
- **En el proyecto:** `SALE_DETAILS`, `BATCH_DETAILS`, `LAYAWAY_DETAILS`, `RETURN_DETAILS`.

### 3.48 Supertipo y subtipo

- **Técnico:** generalización/especialización; el supertipo guarda lo común y los subtipos lo propio.
- **Sencillo:** la persona general y sus tipos (cliente o empleado).
- **En el proyecto:** `PERSONS` → `CUSTOMERS` / `EMPLOYEES`.

### 3.49 Arco exclusivo

- **Técnico:** restricción que exige que una de dos o más relaciones esté presente, pero no varias.
- **Sencillo:** una cosa u otra, no ambas.
- **En el proyecto:** un pago es de una venta o de un apartado; un movimiento de crédito viene de una devolución o de un pago.

### 3.50 MER

- **Técnico:** modelo conceptual entidad-asociación.
- **Sencillo:** el dibujo de las cajas y flechas.
- **En el proyecto:** `model/diagrama_mer.pdf`.

### 3.51 Modelo relacional

- **Técnico:** representación en tablas, columnas, PK y FK.
- **Sencillo:** el mismo dibujo convertido a cuadernos.
- **En el proyecto:** `model/diagrama_relacional.pdf` y el DDL.

### 3.52 Dato derivado

- **Técnico:** atributo calculable a partir de otros datos.
- **Sencillo:** un total que se puede sacar sumando.
- **En el proyecto:** `sales.total` y `variants.stock`.

### 3.53 Redundancia

- **Técnico:** almacenar el mismo dato más de una vez.
- **Sencillo:** repetir información.
- **En el proyecto:** se evita con la normalización; la redundancia controlada de `total` y `stock` es una excepción consciente.

### 3.54 Anomalía

- **Técnico:** problema al insertar, actualizar o borrar por redundancia.
- **Sencillo:** un enredo por repetir datos.
- **En el proyecto:** se evita separando categorías, marcas, personas y detalles.

---

## 4. Glosario técnico completo

| Inglés | Técnico | Sencillo |
|---|---|---|
| `table` | estructura de filas y columnas | cuaderno |
| `row` | tupla u ocurrencia | una línea del cuaderno |
| `column` | atributo con tipo | un campo |
| `primary key` (PK) | identificador único, no nulo | cédula |
| `foreign key` (FK) | referencia a otra tabla | flecha a otro cuaderno |
| `constraint` | regla declarativa | regla del juego |
| `NOT NULL` | prohíbe nulos | obligatorio |
| `UNIQUE` | prohíbe repetidos | no se repite |
| `CHECK` | condición de dominio | solo ciertos valores |
| `DEFAULT` | valor por omisión | valor automático |
| `CREATE` | definir objeto | crear |
| `INSERT` | agregar fila | escribir |
| `SELECT` | consultar | preguntar |
| `UPDATE` | modificar filas | corregir |
| `DELETE` | borrar filas | borrar |
| `COMMIT` | confirmar transacción | guardar |
| `ROLLBACK` | revertir transacción | deshacer |
| `JOIN` | combinar tablas | unir hojas |
| `GROUP BY` | agrupar para agregar | hacer montones |
| `ORDER BY` | ordenar | poner en orden |
| `stock` | existencias | unidades disponibles |
| `batch` | lote | caja de mercancía |
| `supplier` | proveedor | quien vende al almacén |
| `layaway` | apartado | reserva |
| `special order` | encargo | pedido especial |
| `sale` | venta | venta |
| `payment` | pago | pago |
| `return` | devolución | devolución |
| `store credit` | crédito de tienda | saldo a favor |
| `trigger` | disparador | guardia automático |
| `function` | función | calculadora |
| `procedure` | procedimiento | ayudante |
| `sequence` | secuencia | contador |
| `is_active` | indicador de vigencia | está activo |
| `hire_date` | fecha de contratación | cuándo entró a trabajar |
| `due_date` | fecha límite | último día |
| `fixed_price` | precio fijo | precio de promoción |
| `unit_cost` | costo unitario | cuánto costó comprar |
| `applied_price` | precio aplicado | cuánto se cobró |
| `min_stock_threshold` | umbral mínimo | mínimo deseado |
| `origin_city` | ciudad de origen | de dónde viene |
| `resolution_type` | tipo de solución | cómo se resolvió |
| `movement_type` | tipo de movimiento | abono o redención |
| `amount` | monto | plata |
| `deposit_amount` | adelanto | abono inicial |
| `sku` | código único de producto | código de la prenda |
| `SYSDATE` | fecha y hora del sistema | hoy |
| `TRUNC(SYSDATE)` | fecha sin hora | hoy a medianoche |

---

## 5. Los cuatro archivos y el orden de ejecución

### 5.1 `target-florida-ddl.sql` (389 líneas)

Es el plano de la base. Crea las **25 tablas**, sus columnas, PK, FK, UNIQUE, CHECK, NOT NULL y la secuencia `inv_adj_seq`.

No guarda datos de negocio: solo deja la estructura lista.

### 5.2 `target-florida-dml.sql` (329 líneas)

Es el archivo de datos de prueba. Inserta **272 registros** para que los reportes tengan algo que mostrar.

Usa fechas relativas a `SYSDATE` ("hoy menos 10 días") para que el reporte del último mes siempre tenga datos.

Termina con `COMMIT`.

### 5.3 `target-florida-plsql.sql` (189 líneas)

Es el archivo de programación. Crea:

- Una función que calcula el saldo de crédito.
- Un procedimiento que registra ajustes y actualiza stock.
- Un trigger que valida el cliente del crédito.
- Un trigger que controla el stock en las ventas.
- Pruebas con casos válidos y casos de error.
- Un `ROLLBACK` final.

### 5.4 `target-florida-dql.sql` (38 líneas)

Es el archivo de consultas. Tiene los tres reportes:

1. Top 10 de prendas más vendidas en el último mes.
2. Alertas de stock bajo.
3. Consolidado mensual de ventas por empleado.

### 5.5 ¿Por qué ese orden?

Porque las tablas dependen unas de otras:

- `CUSTOMERS` y `EMPLOYEES` necesitan `PERSONS`.
- `PRODUCTS` necesita `CATEGORIES`, `BRANDS` y `EMPLOYEES`.
- `VARIANTS` necesita `PRODUCTS`.
- `SALES` necesita `CUSTOMERS`, `EMPLOYEES` y `LAYAWAYS`.
- `SALE_DETAILS` necesita `SALES` y `VARIANTS`.
- `PAYMENTS` necesita `SALES`, `LAYAWAYS` y `PAYMENT_METHODS`.
- `RETURNS` necesita `SALES`.
- `RETURN_DETAILS` necesita `RETURNS` y `SALE_DETAILS`.
- `STORE_CREDIT_MOVEMENTS` necesita `CUSTOMERS`, `RETURNS` y `PAYMENTS`.

Si creas una tabla antes de su tabla padre, Oracle se queja porque la flecha apuntaría a algo que no existe.

**Técnico:** el orden respeta las dependencias de integridad referencial; una FK requiere que la tabla referenciada y su restricción única ya existan.

**Sencillo:** no puedes colgar una foto de un clavo que todavía no has puesto.

---

## 6. DDL: `target-florida-ddl.sql` línea por línea

### 6.0 La receta de todo `CREATE TABLE`

```sql
CREATE TABLE nombre_tabla (
  columna1 TIPO,
  columna2 TIPO CONSTRAINT nombre_regla REGLA,
  ...
  CONSTRAINT nombre_pk PRIMARY KEY (columna),
  CONSTRAINT nombre_fk FOREIGN KEY (columna) REFERENCES otra_tabla (columna)
);
```

- `NUMBER(10)` = número de hasta 10 dígitos.
- `NUMBER(12,2)` = número con 12 dígitos en total y 2 decimales (dinero).
- `VARCHAR2(50)` = texto de hasta 50 caracteres.
- `CHAR(1)` = exactamente 1 carácter.
- `DATE` = fecha.
- `CONSTRAINT nombre...` = etiqueta de la regla.

### 6.1 `PERSONS` (líneas 7–23)

Es el cuaderno de todas las personas: clientes y empleados.

- **Línea 14:** `CREATE table persons (` empieza la tabla.
- **Línea 15:** `person_id NUMBER(10)` es el id.
- **Línea 16:** `first_name ... NOT NULL` nombre obligatorio.
- **Línea 17:** `last_name ... NOT NULL` apellido obligatorio.
- **Línea 18:** `phone ... NOT NULL` teléfono obligatorio.
- **Línea 19:** `person_type CHAR(1) ... NOT NULL` `'C'` cliente o `'E'` empleado.
- **Línea 20:** `PRIMARY KEY(person_id)` cédula única.
- **Línea 21:** `CHECK(person_type IN ('C','E'))` solo esas letras.
- **Línea 22:** `UNIQUE(person_id, person_type)` permite la FK compuesta de los subtipos y evita que una persona sea cliente y empleado a la vez.
- **Línea 23:** cierra.

**Conexiones:** `CUSTOMERS` y `EMPLOYEES` apuntan aquí.

### 6.2 `ROLES` (líneas 25–31)

Catálogo de cargos.

- `role_id`, `name` obligatorio y único.
- PK en `role_id`, UNIQUE en `name`.

### 6.3 `CATEGORIES` (líneas 33–39)

Catálogo de categorías.

- `category_id`, `name` obligatorio y único.

### 6.4 `BRANDS` (líneas 41–47)

Catálogo de marcas.

- `brand_id`, `name` obligatorio y único.

### 6.5 `SUPPLIERS` (líneas 49–60)

Proveedores.

- `supplier_id`, `name`, `phone`, `building`, `local_number`, `is_active`.
- `CHECK(is_active IN ('Y','N'))`.

### 6.6 `PROMOTIONS` (líneas 62–72)

Promociones con precio fijo y fechas.

- `fixed_price > 0`, `end_date >= start_date`.

### 6.7 `PAYMENT_METHODS` (líneas 74–81)

Métodos de pago.

- `payment_method_id`, `name` único.

### 6.8 `CUSTOMERS` (líneas 83–97)

Subtipo de `PERSONS` para clientes.

- `customer_id`, `person_type DEFAULT 'C'`, `is_active`.
- `CHECK(person_type = 'C')`.
- FK compuesta `(customer_id, person_type) → persons(person_id, person_type)`.

### 6.9 `EMPLOYEES` (líneas 99–111)

Subtipo de `PERSONS` para empleados.

- `employee_id`, `person_type DEFAULT 'E'`, `hire_date`, `is_active`.
- FK compuesta `(employee_id, person_type) → persons(person_id, person_type)`.

### 6.10 `EMPLOYEE_ROLES` (líneas 113–121)

Tabla intermedia N:M empleado–rol.

- PK `(employee_id, role_id)`.
- FKs a `EMPLOYEES` y `ROLES`.

### 6.11 `PRODUCTS` (líneas 123–142)

Diseños de prendas.

- `product_id`, `sku` único, `name`, `is_active`, `updated_at`.
- FKs a `CATEGORIES`, `BRANDS`, `EMPLOYEES`.

### 6.12 `VARIANTS` (líneas 144–165)

Variantes vendibles: talla, color, material, precio y stock.

- `variant_id`, `product_id`, `variant_size`, `color`, `material`, `price`, `stock`, `min_stock_threshold`.
- `UNIQUE(product_id, variant_size, color, material)`.
- Checks de talla, precio, stock y umbral.

### 6.13 `BATCHES` (líneas 167–176)

Lotes de mercancía.

- `batch_id`, `entry_date`, `supplier_id`.

### 6.14 `LAYAWAYS` (líneas 178–195)

Apartados.

- `layaway_id`, `created_date`, `due_date`, `status`, `customer_id`, `employee_id`.
- `CHECK(due_date >= created_date)` y estados válidos.

### 6.15 `LAYAWAY_DETAILS` (líneas 197–209)

Líneas del apartado.

- PK `(layaway_id, variant_id)`, `quantity`, `unit_price`.

### 6.16 `SPECIAL_ORDERS` (líneas 211–227)

Encargos.

- `special_order_id`, `description`, `order_date`, `deposit_amount`, `status`, `origin_city`, `customer_id`, `employee_id`.

### 6.17 `SALES` (líneas 229–248)

Cabecera de ventas.

- `sale_id`, `sale_date`, `total`, `customer_id`, `employee_id`, `layaway_id`.
- `UNIQUE(layaway_id)` implementa la relación 1:1 con apartados.

### 6.18 `BATCH_DETAILS` (líneas 250–262)

Líneas del lote.

- PK `(batch_id, variant_id)`, `quantity`, `unit_cost`.

### 6.19 `INVENTORY_ADJUSTMENTS` (líneas 264–278)

Ajustes manuales.

- `adjustment_id`, `quantity_change <> 0`, `reason`, `adjustment_date`, `variant_id`, `employee_id`.

### 6.20 `INV_ADJ_SEQ` (líneas 280–283)

Contador automático para los ajustes.

- `START WITH 1`, `INCREMENT BY 1`, `NOCACHE`.

### 6.21 `PROMOTION_VARIANTS` (líneas 285–293)

Tabla intermedia N:M promoción–variante.

- PK `(promotion_id, variant_id)`.

### 6.22 `SALE_DETAILS` (líneas 295–308)

Líneas de venta.

- PK `(sale_id, variant_id)`, `quantity`, `applied_price`.

### 6.23 `PAYMENTS` (líneas 310–329)

Pagos.

- `payment_id`, `amount`, `payment_date`, `payment_method_id`, `sale_id`, `layaway_id`.
- `CHECK` de arco exclusivo: exactamente uno de `sale_id` o `layaway_id`.

### 6.24 `RETURNS` (líneas 331–346)

Devoluciones.

- `return_id`, `return_date`, `resolution_type`, `sale_id`.
- `UNIQUE(return_id, sale_id)` para la FK compuesta de `RETURN_DETAILS`.

### 6.25 `RETURN_DETAILS` (líneas 348–361)

Líneas de devolución.

- PK `(return_id, variant_id)`, `sale_id`, `quantity`.
- FK compuesta a `RETURNS` y a `SALE_DETAILS`.

### 6.26 `STORE_CREDIT_MOVEMENTS` (líneas 363–389)

Historial de crédito.

- `movement_id`, `movement_type`, `amount`, `movement_date`, `customer_id`, `return_id`, `payment_id`.
- `UNIQUE(return_id)`, `UNIQUE(payment_id)`.
- `CHECK` que amarra el tipo con su origen.

---

## 7. DML: `target-florida-dml.sql` bloque por bloque

La receta de cada línea es:

```sql
INSERT INTO tabla (columna1, columna2, ...) VALUES (valor1, valor2, ...);
```

Son 272 registros. Todas las líneas siguen el mismo patrón; lo importante es qué contiene cada bloque.

| Líneas | Tabla | Qué carga |
|---|---|---|
| 7–22 | `PERSONS` | 15 personas: 10 clientes y 5 empleados |
| 24–34 | `CUSTOMERS` | 10 clientes; el 9 inactivo |
| 36–41 | `EMPLOYEES` | 5 empleados; el 15 inactivo |
| 43–46 | `ROLES` | CAJERO, BODEGUERO, ADMINISTRADOR |
| 48–56 | `EMPLOYEE_ROLES` | 8 asignaciones; varios con 2 roles |
| 58–64 | `CATEGORIES` | 6 categorías |
| 66–74 | `BRANDS` | 8 marcas |
| 76–80 | `SUPPLIERS` | 4 proveedores; el 4 inactivo |
| 82–84 | `PROMOTIONS` | 2 promociones: una vigente y una vencida |
| 86–90 | `PAYMENT_METHODS` | 4 métodos |
| 92–107 | `PRODUCTS` | 15 productos |
| 109–139 | `VARIANTS` | 30 variantes; 12 con stock bajo |
| 141–146 | `PROMOTION_VARIANTS` | 5 asignaciones |
| 148–153 | `BATCHES` | 5 lotes |
| 155–185 | `BATCH_DETAILS` | 30 líneas |
| 187–191 | `INVENTORY_ADJUSTMENTS` | 4 ajustes |
| 193–197 | `LAYAWAYS` | 4 apartados, uno por estado |
| 199–205 | `LAYAWAY_DETAILS` | 6 líneas |
| 207–210 | `SPECIAL_ORDERS` | 3 encargos |
| 212–238 | `SALES` | 26 ventas |
| 240–280 | `SALE_DETAILS` | 40 líneas |
| 282–314 | `PAYMENTS` | 32 pagos |
| 316–318 | `RETURNS` | 2 devoluciones |
| 320–322 | `RETURN_DETAILS` | 2 líneas |
| 324–327 | `STORE_CREDIT_MOVEMENTS` | 3 movimientos |
| 329 | — | `COMMIT` |

### 7.1 Detalles importantes

- **Fechas relativas:** `TRUNC(SYSDATE) - 10` = hoy menos 10 días.
- **`inv_adj_seq.NEXTVAL`:** pide el siguiente número de la secuencia.
- **Venta 26:** viene del apartado 1 completado; sus pagos están en el apartado, no en la venta.
- **Venta 5:** pagos 6 (5.000 con crédito) y 7 (175.000 efectivo) = 180.000.
- **Venta 3:** pagos 3 y 4 de 45.000 cada uno.
- **Totales:** cada venta suma exactamente sus líneas.
- **Devolución 1:** venta 1, ABONO de 50.000 al cliente 1.
- **Devolución 2:** venta 14, ABONO de 5.000 al cliente 5.
- **Cliente 5:** ABONO 5.000 y REDENCIÓN 5.000; saldo 0.
- **`COMMIT`:** sin esto, Oracle no guarda definitivamente.

### 7.2 El stock del DML ya está cuadrado

El DML no usa triggers para calcular el stock: los valores de `VARIANTS.stock` ya vienen calculados. Por eso los triggers se crean **después** del DML. Ejemplos:

| Variante | Lote | Ventas | Apartado | Ajuste | Devolución | Stock final |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 8 | 2 | 0 | 0 | 0 | 6 |
| 3 | 10 | 3 | 0 | 0 | +1 | 8 |
| 10 | 9 | 1 | 1 | 0 | 0 | 7 |
| 14 | 2 | 1 | 0 | 0 | +1 | 2 |
| 5 | 4 | 2 | 0 | -1 | 0 | 1 |
| 12 | 3 | 1 | 0 | -2 | 0 | 0 |
| 8 | 5 | 1 | 0 | +1 | 0 | 5 |
| 20 | 11 | 1 | 1 (vigente) | 0 | 0 | 9 |
| 24 | 6 | 1 | 1 (vencido, no cuenta) | 0 | 0 | 5 |
| 28 | 10 | 1 | 1 (cancelado, no cuenta) | 0 | 0 | 9 |

Esto es clave para la sustentación: si los triggers se crearan antes del DML, el trigger de stock descontaría otra vez y estos valores quedarían mal.

---

## 8. DQL: `target-florida-dql.sql` línea por línea

### 8.1 Reporte 1: Top 10 del último mes (líneas 1–15)

```sql
SELECT categories.name AS categoria, products.name AS producto, brands.name AS marca,
       SUM(sale_details.quantity) AS unidades_vendidas,
       SUM(sale_details.quantity * sale_details.applied_price) AS ingresos
FROM sale_details
JOIN sales ON sales.sale_id = sale_details.sale_id
JOIN variants ON variants.variant_id = sale_details.variant_id
JOIN products ON products.product_id = variants.product_id
JOIN categories ON categories.category_id = products.category_id
JOIN brands ON brands.brand_id = products.brand_id
WHERE sales.sale_date >= ADD_MONTHS(TRUNC(SYSDATE), -1)
GROUP BY categories.name, products.name, brands.name
ORDER BY unidades_vendidas DESC, ingresos DESC
FETCH FIRST 10 ROWS ONLY;
```

- **Línea 5:** elige categoría, producto, marca; suma unidades y dinero.
- **Línea 6:** parte de las líneas de venta.
- **Línea 7:** une con la venta para la fecha.
- **Línea 8:** une con la variante.
- **Línea 9:** une con el producto.
- **Línea 10:** une con la categoría.
- **Línea 11:** une con la marca.
- **Línea 12:** `ADD_MONTHS(TRUNC(SYSDATE), -1)` = hoy menos un mes.
- **Línea 13:** agrupa por categoría, producto y marca.
- **Línea 14:** ordena por unidades y luego por ingresos.
- **Línea 15:** solo las primeras 10.

**Técnico:** proyección, selección, reuniones (joins), agregación, agrupación, ordenamiento y top-N.

**Sencillo:** junta las hojas, suma las ventas de cada prenda y muestra las 10 más vendidas.

### 8.2 Reporte 2: stock bajo (líneas 17–26)

```sql
SELECT categories.name AS categoria, products.sku, products.name AS producto,
       variants.variant_size AS talla, variants.color, variants.material,
       variants.stock, variants.min_stock_threshold AS umbral,
       variants.min_stock_threshold - variants.stock AS unidades_faltantes
FROM variants
JOIN products ON products.product_id = variants.product_id
JOIN categories ON categories.category_id = products.category_id
WHERE variants.stock <= variants.min_stock_threshold
ORDER BY variants.stock, categories.name, products.name;
```

- **Línea 21:** muestra los datos y calcula `umbral - stock`.
- **Línea 22:** parte de `VARIANTS`.
- **Línea 23:** une con `PRODUCTS`.
- **Línea 24:** une con `CATEGORIES`.
- **Línea 25:** filtro RN-03: `stock <= umbral`.
- **Línea 26:** ordena por stock, categoría y producto.

### 8.3 Reporte 3: ventas por empleado (líneas 28–38)

```sql
SELECT persons.first_name || ' ' || persons.last_name AS empleado,
       employees.is_active AS activo,
       TO_CHAR(sales.sale_date, 'YYYY-MM') AS mes,
       COUNT(sales.sale_id) AS numero_ventas,
       NVL(SUM(sales.total), 0) AS total_vendido
FROM employees
JOIN persons ON persons.person_id = employees.employee_id
LEFT JOIN sales ON sales.employee_id = employees.employee_id
GROUP BY persons.first_name, persons.last_name, employees.is_active,
         TO_CHAR(sales.sale_date, 'YYYY-MM')
ORDER BY mes DESC, total_vendido DESC;
```

- **Línea 33:** concatena nombre y apellido; saca el mes; cuenta ventas; convierte `NULL` en 0.
- **Línea 34:** parte de `EMPLOYEES`.
- **Línea 35:** une con `PERSONS`.
- **Línea 36:** `LEFT JOIN` para que aparezcan empleados sin ventas.
- **Línea 37:** agrupa por empleado, estado y mes.
- **Línea 38:** ordena por mes y total.

**Técnico:** `LEFT JOIN` preserva las filas de la izquierda; `COUNT(columna)` ignora `NULL`; `NVL` sustituye `NULL`.

**Sencillo:** muestra a todos los vendedores, incluso a los que no vendieron nada.

---

## 9. PL/SQL: `target-florida-plsql.sql` línea por línea

### 9.0 Mapa general: qué hay en el archivo y cómo se conecta con todo lo demás

`target-florida-plsql.sql` es la capa de programación. No crea tablas ni carga datos: crea objetos que **calculan**, **validan** y **mantienen** reglas que una restricción declarativa no puede expresar. Cada objeto se apoya en tablas del DDL, en datos del DML y en reglas del README; y su efecto termina alimentando los reportes del DQL.

| Objeto | Tipo | Tablas que lee | Tablas que escribe | Regla que implementa | Quién lo usa |
|---|---|---|---|---|---|
| `fn_customer_credit_balance` | Función | `STORE_CREDIT_MOVEMENTS` | Ninguna | RN-07: calcula el saldo (ABONOS − REDENCIONES); no bloquea redenciones | Consultas SQL, aplicación, pruebas |
| `sp_register_adjustment` | Procedimiento | `EMPLOYEES`, `VARIANTS` | `INVENTORY_ADJUSTMENTS`, `VARIANTS` | Empleado activo + stock no negativo | `CALL` desde la aplicación o la consola |
| `trg_scm_customer_check` | Trigger | `RETURNS`, `SALES`, `PAYMENTS`, `LAYAWAYS` | Ninguna (solo valida) | El cliente del crédito debe ser el de la devolución o el pago | Automático al insertar/actualizar `STORE_CREDIT_MOVEMENTS` |
| `trg_sale_details_stock` | Trigger | `SALES`, `VARIANTS` | `VARIANTS` | RN-02: no vender más que el stock y descontarlo | Automático al insertar `SALE_DETAILS` |
| Bloque de pruebas | Script anónimo | Todas las anteriores | Todas las anteriores | Verificar casos válidos y errores | Se ejecuta una vez y termina con `ROLLBACK` |

La dirección de las dependencias es:

```
DDL (tablas, PK/FK/CHECK, secuencia inv_adj_seq)
  ↓
DML (datos de prueba; deja stock y totales cuadrados)
  ↓
PL/SQL (función, procedimiento, triggers y pruebas)
  ↓
DQL (los reportes leen el estado final)
```

**Quién llama a quién:**

- La **función** se invoca dentro de un `SELECT` o de otro bloque PL/SQL; no modifica datos. Ejemplo del script: `SELECT fn_customer_credit_balance(1) FROM dual;` (línea 123).
- El **procedimiento** se invoca explícitamente con `CALL`; es el único objeto que inserta y actualiza en una misma transacción, y no hace `COMMIT` porque el llamador decide.
- Los **triggers** no se llaman: se disparan solos cuando ocurre el evento. `trg_sale_details_stock` necesita `SALES.layaway_id` para distinguir una venta normal de una venta de apartado; `trg_scm_customer_check` necesita el arco de `STORE_CREDIT_MOVEMENTS` (`ABONO` o `REDENCION`) para saber por dónde buscar el cliente.
- Las **pruebas** usan filas concretas del DML: cliente 1 (saldo 50.000), cliente 5 (saldo 0), empleado 11 (activo), empleado 15 (inactivo), variantes 1, 2 y 6, venta 27, apartado 5 y pago 33. Por eso el script debe ejecutarse después del DML.

**Relación con las demás secciones:**

- **Sección 5:** explica por qué el orden es DDL → DML → PL/SQL → DQL. La razón principal es que los triggers deben crearse **después** de cargar el DML; si existieran durante la carga, descontarían stock dos veces.
- **Sección 6 (DDL):** de allí salen las tablas, PK, FK, CHECK y la secuencia `inv_adj_seq` que usan el procedimiento y los triggers.
- **Sección 7 (DML):** de allí salen los datos de prueba y los valores esperados de las pruebas.
- **Sección 8 (DQL):** los reportes no llaman a la función, pero leen tablas que el PL/SQL mantiene: el reporte 2 lee `VARIANTS.stock` (trigger de stock) y el reporte 3 lee `SALES.total` (que **no** tiene trigger de mantenimiento).
- **Sección 11 (normalización):** `SALES.total` y `VARIANTS.stock` son datos derivados; su mantenimiento es justamente el trabajo del PL/SQL.
- **Sección 12 (flujos):** muestra cómo se encadenan venta, apartado, devolución, ajuste y crédito.
- **Sección 13:** resume qué reglas controla la base y cuáles quedan en la aplicación.
- **Secciones 14.8 y 14.9:** analizan qué pasa si se quita o cambia cada trigger, función o procedimiento.
- **Sección 15.4 y 15.8:** contienen las preguntas de sustentación de PL/SQL y las preguntas adaptadas de otros proyectos.

### 9.1 Función `fn_customer_credit_balance` (líneas 1–17)

```sql
CREATE OR REPLACE FUNCTION fn_customer_credit_balance(p_customer_id IN NUMBER)
RETURN NUMBER
IS
    v_balance NUMBER(12,2);
BEGIN
    SELECT NVL(SUM(CASE WHEN movement_type = 'ABONO' THEN amount ELSE -amount END), 0)
    INTO v_balance
    FROM store_credit_movements
    WHERE customer_id = p_customer_id;

    RETURN v_balance;
END;
/
```

- **Línea 5:** crea o reemplaza la función; parámetro de entrada.
- **Línea 6:** devuelve un número.
- **Línea 8:** variable local.
- **Líneas 10–13:** suma ABONOS y resta REDENCIONES; `NVL` convierte `NULL` en 0; `INTO` guarda el resultado.
- **Línea 15:** devuelve el saldo.
- **Línea 17:** ejecuta el bloque.

**Técnico:** función almacenada, `CASE`, `SUM`, `NVL`, `SELECT INTO`.

**Sencillo:** una calculadora que dice cuánta plata a favor tiene un cliente.

**Trasfondo:** `STORE_CREDIT_MOVEMENTS` es un libro de movimientos, no un saldo almacenado. Cada `ABONO` nace de una devolución y cada `REDENCION` nace de un pago; el `CHECK` `scm_type_arc_ck` obliga a que el tipo y el origen coincidan, y los `UNIQUE(return_id)` y `UNIQUE(payment_id)` impiden duplicar el mismo movimiento. La función recorre ese libro y devuelve el neto. Si el cliente no tiene movimientos, `SUM` devuelve `NULL` y `NVL` lo convierte en 0. La función **no bloquea** una redención que exceda el saldo: solo calcula. Para RN-07 completa, la aplicación o un procedimiento tendrían que comparar el saldo antes de insertar la redención.

### 9.2 Procedimiento `sp_register_adjustment` (líneas 19–57)

- **Líneas 26–31:** parámetros: variante, cambio, motivo, empleado.
- **Líneas 33–35:** variables con `%TYPE`.
- **Línea 37:** busca el estado del empleado.
- **Líneas 38–40:** si está inactivo, error `-20001`.
- **Línea 42:** busca el stock con `FOR UPDATE`.
- **Líneas 43–45:** si quedaría negativo, error `-20002`.
- **Línea 47:** pide el siguiente id a la secuencia.
- **Líneas 49–50:** inserta el ajuste.
- **Línea 52:** actualiza el stock.
- **Líneas 53–56:** si no encuentra empleado o variante, error `-20003`.
- **No hace `COMMIT`:** el llamador decide.

**Técnico:** procedimiento almacenado, transacción, bloqueo pesimista, excepción.

**Sencillo:** un ayudante que anota el ajuste y mueve el stock, pero no guarda hasta que tú digas.

**Trasfondo:** el procedimiento existe porque un ajuste de inventario son **dos escrituras que deben ir juntas**: la fila de auditoría en `INVENTORY_ADJUSTMENTS` y el cambio de `VARIANTS.stock`. Si se hicieran por separado, una podría quedar sin la otra. El `FOR UPDATE` bloquea la variante mientras se calcula el nuevo stock, para que dos ajustes concurrentes no lean el mismo valor viejo. La secuencia `inv_adj_seq` genera el id sin coordinación entre sesiones. El procedimiento **no hace `COMMIT`**: si el llamador está dentro de una transacción más grande, el ajuste se confirma o se revierte con ella. La excepción `NO_DATA_FOUND` cubre tanto el empleado inexistente como la variante inexistente y los convierte en `ORA-20003`; los errores de negocio (`-20001`, `-20002`) se lanzan antes. Si `p_quantity_change` es 0, el `CHECK quantity_change <> 0` de la tabla lo rechaza con `ORA-02290`; el procedimiento no lo valida explícitamente. Si el `INSERT` o el `UPDATE` fallan, la sentencia completa del `CALL` se revierte.

### 9.3 Trigger `trg_scm_customer_check` (líneas 59–87)

- **Líneas 64–66:** `BEFORE INSERT OR UPDATE`, por fila.
- **Línea 68:** variable para el cliente correcto.
- **Líneas 70–74:** si es ABONO, busca el cliente de la venta devuelta.
- **Líneas 75–80:** si es REDENCIÓN, busca el cliente de la venta o apartado pagado.
- **Líneas 83–85:** si no coincide, error `-20010`.
- **`:NEW`** = la fila nueva.

**Técnico:** trigger de fila, `BEFORE`, `:NEW`, validación cruzada.

**Sencillo:** un guardia que revisa que el crédito sea del cliente correcto.

**Trasfondo:** el trigger no adivina el cliente: lo deduce del origen del movimiento. Si es `ABONO`, el origen es una devolución y el cliente es el de la venta devuelta; si es `REDENCION`, el origen es un pago y el cliente es el de la venta o el del apartado pagado. En la rama de `REDENCION`, los `LEFT JOIN` con `SALES` y `LAYAWAYS` y el `NVL` resuelven el arco exclusivo: un pago tiene venta o apartado, no ambos. El trigger **no valida** que el monto coincida, que el saldo alcance ni que la devolución sea de tipo `CREDITO`; esas reglas quedan en la aplicación. Los `UNIQUE(return_id)` y `UNIQUE(payment_id)` impiden que un mismo origen genere dos movimientos. Si el origen no existe, el `SELECT INTO` lanza `NO_DATA_FOUND` y la FK también fallaría.

### 9.4 Trigger `trg_sale_details_stock` (líneas 89–115)

- **Líneas 96–98:** `BEFORE INSERT` en `SALE_DETAILS`, por fila.
- **Línea 103:** busca si la venta viene de un apartado.
- **Línea 105:** si no viene de apartado, es venta normal.
- **Línea 106:** busca stock con `FOR UPDATE`.
- **Líneas 108–110:** si no hay suficiente, error `-20020`.
- **Línea 112:** descuenta stock.
- **Línea 113:** si viene de apartado, no descuenta otra vez.

**Técnico:** trigger de fila, `BEFORE`, control de concurrencia, `:NEW`, `FOR UPDATE`.

**Sencillo:** un guardia que revisa que haya stock y lo descuenta, pero no dos veces si era un apartado.

**Trasfondo:** el trigger asume que una venta con `layaway_id` ya tiene el stock reservado. Esa suposición es correcta si el apartado descontó stock al crearse, pero en esta entrega **no hay trigger de apartados**; el DML trae el stock ya cuadrado y el trigger solo mantiene las ventas nuevas. Además, solo cubre `INSERT`: si se actualiza o borra una línea, el stock no se ajusta; si se devuelve una prenda, no se reingresa; si se cancela o vence un apartado, no se libera. El `FOR UPDATE` evita que dos cajeros vendan la última unidad al mismo tiempo. La consulta a `SALES` y `VARIANTS` no es tabla mutante porque el trigger modifica `SALE_DETAILS`; si consultara `SALE_DETAILS`, habría `ORA-04091`.

### 9.5 Pruebas (líneas 117–189)

- **Líneas 123–132:** función: cliente 1 = 50.000; cliente 5 = 0; todos los saldos.
- **Líneas 137–140:** procedimiento válido: stock antes, ajuste -1, stock después, último ajuste.
- **Líneas 142–149:** errores: empleado inactivo (`-20001`), stock negativo (`-20002`), variante inexistente (`-20003`).
- **Líneas 155–170:** trigger de crédito: apartado 5, pago 33, redención al cliente equivocado (`-20010`), redención correcta, saldo 30.000.
- **Líneas 174–184:** trigger de stock: venta 27, variante 6 de 11 a 9; variante 2 con 2 y venta de 5 (`-20020`).
- **Línea 189:** `ROLLBACK` deshace las pruebas.

**Técnico:** pruebas unitarias de objetos PL/SQL; transacción de prueba revertida.

**Sencillo:** el ensayo: primero se prueba lo que debe funcionar y luego lo que debe fallar; al final se borra todo el ensayo.

### 9.6 Trigger: preguntas técnicas que pueden hacer

**¿Qué es un trigger de fila y uno de sentencia?**

- **Técnico:** el de fila (`FOR EACH ROW`) se ejecuta una vez por cada fila afectada y tiene `:NEW`/`:OLD`; el de sentencia se ejecuta una vez por sentencia y no tiene `:NEW`/`:OLD`.
- **Sencillo:** el de fila revisa cada prenda una por una; el de sentencia revisa el pedido completo una sola vez.
- **En el proyecto:** ambos son de fila porque necesitan los valores de cada fila.

**¿Qué diferencia hay entre BEFORE y AFTER?**

- **Técnico:** `BEFORE` se ejecuta antes de escribir la fila; puede validar y modificar `:NEW`; puede impedir la operación con un error. `AFTER` se ejecuta después; no puede modificar `:NEW`; se usa para auditoría o acciones posteriores.
- **Sencillo:** `BEFORE` es el guardia que revisa antes de dejar entrar; `AFTER` es el que anota lo que ya pasó.
- **En el proyecto:** `BEFORE` para validar stock y cliente antes de insertar.

**¿Qué pasa si el trigger lanza un error?**

- **Técnico:** la sentencia que disparó el trigger falla; la fila no se inserta/actualiza; los cambios de esa sentencia se revierten; la transacción sigue abierta y el llamador decide `COMMIT` o `ROLLBACK`.
- **Sencillo:** el guardia dice "no"; esa operación no se hace, pero lo anterior sigue ahí hasta que guardes o deshagas.

**¿Qué es una tabla mutante?**

- **Técnico:** una tabla que está siendo modificada por la sentencia que disparó el trigger; un trigger de fila no puede consultarla directamente (`ORA-04091`).
- **Sencillo:** el guardia no puede mirar la misma hoja que está escribiendo.
- **En el proyecto:** los triggers consultan otras tablas (`SALES`, `VARIANTS`, `RETURNS`, `PAYMENTS`), no la misma que modifican, así que no hay tabla mutante.

**¿Qué pasa si desactivas un trigger?**

- **Técnico:** `ALTER TRIGGER ... DISABLE`; deja de ejecutarse; la regla deja de cumplirse; los datos existentes no se validan; al reactivarlo no se corrigen los datos viejos.
- **Sencillo:** apagas al guardia; pueden pasar cosas malas; cuando lo prendes otra vez, no arregla lo que ya pasó.

**¿Qué pasa si lo eliminas?**

- **Técnico:** `DROP TRIGGER`; es DDL y hace `COMMIT` implícito; la regla desaparece permanentemente.
- **Sencillo:** botas al guardia para siempre.

**¿Por qué el trigger de stock no descuenta en ventas de apartado?**

- **Técnico:** porque el stock ya se reservó al crear el apartado; descontar otra vez produciría doble descuento.
- **Sencillo:** la prenda ya estaba separada; no la descuentas dos veces.

**¿Por qué los triggers se crean después del DML?**

- **Técnico:** porque el DML trae el stock ya calculado; si el trigger existiera durante la carga, descontaría otra vez y dejaría el stock inconsistente.
- **Sencillo:** primero se escribe el cuaderno con los números finales y después se pone el guardia; si el guardia estuviera antes, cambiaría los números.

### 9.7 Dependencias cruzadas y puntos de falla

| Si cambias... | Qué se rompe en PL/SQL | Qué se ve en DQL o en el negocio |
|---|---|---|
| `SALES.layaway_id` | `trg_sale_details_stock` no puede distinguir venta normal de venta de apartado | Descuenta dos veces o no descuenta |
| `VARIANTS.stock` | Trigger de stock y procedimiento de ajustes | Reporte 2 y RN-02 |
| `STORE_CREDIT_MOVEMENTS` | Función de saldo y trigger de crédito | Saldo del cliente y RN-07 |
| `PAYMENTS.sale_id` / `PAYMENTS.layaway_id` | `trg_scm_customer_check` no encuentra al cliente correcto | Redenciones a nombre del cliente equivocado |
| `EMPLOYEES.is_active` | `sp_register_adjustment` | Ajustes hechos por empleados inactivos |
| `INV_ADJ_SEQ` | `sp_register_adjustment` | Ids duplicados o errores de secuencia |
| El orden DDL → DML → PL/SQL | Los triggers se disparan durante la carga | Stock doblemente descontado |
| `SALE_DETAILS` (INSERT/UPDATE/DELETE) | `trg_sale_details_stock` solo cubre `INSERT` | Stock desincronizado si se corrige o borra una línea |

### 9.8 Referencias cruzadas: dónde está explicado cada tema

| Tema que toca el PL/SQL | Sección de esta guía |
|---|---|
| Tablas, PK, FK, CHECK y secuencia `inv_adj_seq` | 6 |
| Datos de prueba (cliente 1, empleado 15, variante 6, venta 27...) | 7 |
| Reportes que leen stock y totales | 8 |
| Normalización y datos derivados (`sales.total`, `variants.stock`) | 11 |
| Flujos de venta, apartado, devolución, ajuste y crédito | 12 |
| Qué controla la base y qué no | 13 |
| Qué pasa si se quita o cambia un trigger, función o procedimiento | 14.8 y 14.9 |
| Preguntas de sustentación de PL/SQL | 15.4 y 15.8 |
| Errores de Oracle | 17 |

---

## 10. Los diagramas: cómo leerlos

### 10.1 MER

- Cada **caja** es una entidad.
- Cada **línea** es una relación.
- Símbolos:
  - `#` = identificador único.
  - `*` = obligatorio.
  - `U` = único.
  - `o` = opcional.
- Extremos (Barker):
  - barra = uno.
  - pie de gallina = muchos.
  - círculo = cero/opcional.
  - línea sólida = obligatoria; punteada = opcional.
  - arco = exclusivo (una u otra, no ambas).

El MER tiene 23 entidades y 31 relaciones.

### 10.2 Relaciones principales

- PERSON → CUSTOMER / EMPLOYEE: una persona es cliente o empleado.
- EMPLOYEE — ROLE: N:M.
- CATEGORY — PRODUCT — BRAND: 1:N.
- PRODUCT — VARIANT: 1:N.
- PROMOTION — VARIANT: N:M.
- SUPPLIER — BATCH — BATCH_DETAIL — VARIANT.
- CUSTOMER — SALE — EMPLOYEE.
- SALE — SALE_DETAIL — VARIANT.
- CUSTOMER — LAYAWAY — EMPLOYEE.
- LAYAWAY — LAYAWAY_DETAIL — VARIANT.
- LAYAWAY — SALE: 1:1.
- SALE/LAYAWAY — PAYMENT — PAYMENT_METHOD: arco exclusivo.
- SALE — RETURN — RETURN_DETAIL — SALE_DETAIL.
- CUSTOMER — STORE_CREDIT_MOVEMENT: ABONO o REDENCIÓN.
- EMPLOYEE — PRODUCT: último modificador.
- VARIANT/EMPLOYEE — INVENTORY_ADJUSTMENT.

### 10.3 Modelo relacional

- `P` = PK; `U` = UNIQUE; `F` = FK; `PF` = parte de PK y FK; `FU` = FK y UNIQUE.
- Las flechas son FKs.
- 23 entidades → 25 tablas porque `EMPLOYEE_ROLES` y `PROMOTION_VARIANTS` son tablas intermedias.

### 10.4 Mapa en texto

```
PERSONS
  ├── CUSTOMERS ──────< SALES >────── EMPLOYEES
  │                       ├──< SALE_DETAILS >── VARIANTS
  │                       ├──< PAYMENTS >── PAYMENT_METHODS
  │                       └──< RETURNS >── RETURN_DETAILS >── SALE_DETAILS
  ├── EMPLOYEES ──────< LAYAWAYS >──── CUSTOMERS
  │                       ├──< LAYAWAY_DETAILS >── VARIANTS
  │                       └──< PAYMENTS
  └── EMPLOYEES ──────< SPECIAL_ORDERS >──── CUSTOMERS

CATEGORIES ──< PRODUCTS >── BRANDS
                   └──< VARIANTS
                           ├──< BATCH_DETAILS >── BATCHES >── SUPPLIERS
                           ├──< INVENTORY_ADJUSTMENTS >── EMPLOYEES
                           └──< PROMOTION_VARIANTS >── PROMOTIONS

CUSTOMERS ──< STORE_CREDIT_MOVEMENTS >── RETURNS  (ABONO)
                                      └── PAYMENTS (REDENCIÓN)
```

---

## 11. Normalización: 1FN, 2FN y 3FN

### 11.1 Qué es normalizar

- **Técnico:** organizar los atributos en tablas para eliminar redundancia y anomalías de inserción, actualización y borrado, usando dependencias funcionales.
- **Sencillo:** ordenar los cuadernos para no repetir la misma información en varios lugares.

### 11.2 1FN

- **Técnico:** todos los atributos son atómicos; no hay grupos repetidos ni listas dentro de una celda.
- **Sencillo:** cada celda tiene un solo valor; no guardas "talla S, M, L" en una sola celda.
- **En el proyecto:** las líneas de venta, apartado, lote y devolución están en tablas de detalle; no hay columnas `variant1`, `variant2`.

### 11.3 2FN (Segunda Forma Normal)

**Definición formal:** una relación está en 2FN si está en 1FN y **ningún atributo no primo depende funcionalmente de una parte de una llave candidata**. Dicho de otra forma: si la PK es compuesta `(A, B)`, no puede ocurrir que `A → C` o `B → C` para un atributo `C` que no pertenece a ninguna llave candidata. Un atributo **primo** es el que forma parte de alguna llave candidata.

**Cómo se comprueba, paso a paso:**

1. Se parte de una tabla en 1FN (todos los valores atómicos).
2. Se identifican **todas** las llaves candidatas, no solo la PK.
3. Se listan las dependencias funcionales (DF).
4. Se busca una DF cuyo lado izquierdo sea un subconjunto propio de una llave candidata y cuyo lado derecho sea un atributo no primo. Si existe, hay dependencia parcial y la tabla no está en 2FN.
5. La solución es mover el atributo a la tabla a la que pertenece su determinante.

**Por qué importa:** una dependencia parcial obliga a repetir el mismo valor en muchas filas. Eso produce anomalías de actualización (cambiar un dato exige tocar muchas filas), de inserción (no puedes registrar el dato sin una fila padre) y de borrado (al borrar la última fila se pierde el dato). Además, se pueden guardar valores contradictorios para el mismo hecho.

**En el proyecto:** las tablas cuya única llave candidata es una sola columna están en 2FN por construcción, porque no existe un subconjunto propio no vacío de la llave. En este esquema, las tablas con PK simple no tienen una llave candidata compuesta que introduzca dependencias parciales: los UNIQUE compuestos que existen, como el de `VARIANTS(product_id, variant_size, color, material)`, determinan la PK completa y no dejan atributos no primos dependiendo de una parte. El análisis real está en las seis tablas con PK compuesta:

| Tabla | PK | Atributos no clave | ¿Dependen de toda la PK? | Veredicto |
|---|---|---|---|---|
| `EMPLOYEE_ROLES` | `(employee_id, role_id)` | Ninguno | Trivial | 2FN |
| `PROMOTION_VARIANTS` | `(promotion_id, variant_id)` | Ninguno | Trivial | 2FN |
| `SALE_DETAILS` | `(sale_id, variant_id)` | `quantity`, `applied_price` | Sí: son datos de la línea venta-variante | 2FN |
| `LAYAWAY_DETAILS` | `(layaway_id, variant_id)` | `quantity`, `unit_price` | Sí: son datos de la línea apartado-variante | 2FN |
| `BATCH_DETAILS` | `(batch_id, variant_id)` | `quantity`, `unit_cost` | Sí: son datos de la línea lote-variante | 2FN |
| `RETURN_DETAILS` | `(return_id, variant_id)` | `sale_id`, `quantity` | `quantity` sí; `sale_id` depende solo de `return_id` | Matiz: redundancia controlada (ver 11.8) |

**Explicación de cada caso:**

- **`SALE_DETAILS.quantity`:** no depende solo de `sale_id`, porque una venta tiene varias líneas con cantidades distintas; tampoco depende solo de `variant_id`, porque la misma variante se vende en ventas distintas con cantidades distintas. Depende de la pareja venta-variante.
- **`SALE_DETAILS.applied_price`:** es el precio histórico que se cobró en esa línea. No depende solo de `variant_id`, porque una promoción o el momento de la venta pueden hacer que la misma variante se cobre a distinto precio. Si `applied_price` fuera siempre igual a `variants.price`, entonces `variant_id → applied_price` sería una dependencia parcial y el precio debería vivir solo en `VARIANTS`; pero aquí es un dato de la línea.
- **`LAYAWAY_DETAILS.unit_price`:** es el precio acordado al crear el apartado; puede diferir del precio actual de la variante. Por eso se guarda por línea.
- **`BATCH_DETAILS.unit_cost`:** el mismo producto puede comprarse en lotes distintos a costos distintos; el costo depende del lote y de la variante, no solo de la variante.
- **`EMPLOYEE_ROLES` y `PROMOTION_VARIANTS`:** no tienen atributos no clave; se cumple 2FN de forma trivial.
- **`VARIANTS`:** aunque su PK es de una columna (`variant_id`), tiene una llave candidata compuesta `(product_id, variant_size, color, material)`. Los atributos no clave (`price`, `stock`, `min_stock_threshold`) dependen de la variante completa, no de una parte. Si el precio estuviera determinado únicamente por el material, habría una dependencia parcial y el precio debería vivir en una tabla de materiales o tarifas; el negocio maneja rangos de precio, así que ese no es el caso.
- **`RETURN_DETAILS`:** es el único caso que merece un análisis fino; se explica en 11.8.

### 11.4 3FN (Tercera Forma Normal)

**Definición formal:** una relación está en 3FN si está en 2FN y **no existe una dependencia transitiva de un atributo no primo respecto de una llave candidata**. Es decir, no puede pasar que una llave candidata `K` determine un atributo no primo `Y`, y que `Y` determine otro atributo no primo `Z` (`K → Y → Z`). Equivalentemente: para toda DF no trivial `X → A`, o `X` es superclave, o `A` es primo.

**Ojo con la frase "todo determinante es llave":** esa es la definición de **BCNF**, que es más estricta que 3FN. La 3FN permite que un determinante no sea superclave si el atributo determinado es primo. En este proyecto, en la práctica, todas las llaves candidatas están declaradas con PK o UNIQUE y no hay determinantes no clave, así que se cumple 3FN y la mayoría de las tablas también BCNF.

**Cómo se comprueba:**

1. Verificar que la tabla esté en 2FN.
2. Listar las DF.
3. Para cada DF `X → A`, comprobar si `X` es superclave o si `A` es primo.
4. Si `X` no es superclave y `A` no es primo, hay dependencia transitiva; se separa el atributo en otra tabla.

**En el proyecto:**

- `PRODUCTS` no guarda `category_name` ni `brand_name`: guarda `category_id` y `brand_id`. Si guardara el nombre, `product_id → category_id → category_name` sería transitiva y el nombre se repetiría en todos los productos de la categoría.
- `VARIANTS` no guarda el nombre del producto, la categoría ni la marca; guarda `product_id`, y esos datos viven en `PRODUCTS`, `CATEGORIES` y `BRANDS`.
- `SALES` no guarda el nombre del cliente ni del empleado; guarda `customer_id` y `employee_id`.
- `SALE_DETAILS` no guarda el nombre del producto; guarda `variant_id`, y el producto se alcanza por `VARIANTS → PRODUCTS`.
- `CATEGORIES`, `BRANDS`, `ROLES` y `PAYMENT_METHODS`: `id → name` y `name → id` (UNIQUE); ambas son llaves candidatas, así que no hay tránsito problemático.
- `STORE_CREDIT_MOVEMENTS`: `return_id` y `payment_id` son UNIQUE, así que son llaves candidatas; no hay un determinante no clave.
- `CUSTOMERS` y `EMPLOYEES`: el `person_type` fijo (`'C'` o `'E'`) se repite desde `PERSONS` para la FK compuesta; es una redundancia controlada, no una dependencia transitiva de negocio (ver 11.9).
- `RETURN_DETAILS`: el matiz de `sale_id` se explica en 11.8.
- `sales.total` y `variants.stock`: son datos derivados; se explican en 11.10.

### 11.5 Dependencias funcionales del proyecto

- `product_id → sku, name, is_active, updated_at, category_id, brand_id, employee_id`
- `variant_id → product_id, variant_size, color, material, price, stock, min_stock_threshold`
- `(sale_id, variant_id) → quantity, applied_price`
- `(layaway_id, variant_id) → quantity, unit_price`
- `(batch_id, variant_id) → quantity, unit_cost`
- `(return_id, variant_id) → quantity`
- `return_id → sale_id` (dependencia parcial; ver el matiz en 11.8)
- `customer_id → is_active`
- `employee_id → hire_date, is_active`
- `sale_id → sale_date, total, customer_id, employee_id, layaway_id`
- `layaway_id → created_date, due_date, status, customer_id, employee_id`
- `return_id → return_date, resolution_type, sale_id`
- `movement_id → movement_type, amount, movement_date, customer_id, return_id, payment_id`
- `payment_id → amount, payment_date, payment_method_id, sale_id, layaway_id`

### 11.6 Anomalías que evita la normalización

- **Inserción:** no puedes guardar una categoría sin producto si la categoría viviera dentro de `PRODUCTS`.
- **Actualización:** cambiar el nombre de una categoría obligaría a actualizar muchos productos.
- **Borrado:** borrar el último producto de una categoría borraría la información de la categoría.

### 11.7 Datos derivados

- **Técnico:** `sales.total` y `variants.stock` se almacenan para eficiencia; dependen de otras filas, no de otro atributo de la misma fila, por lo que no violan 3FN; pero pueden quedar inconsistentes si no se mantienen.
- **Sencillo:** el total se puede sumar, pero se guarda para no sumar cada vez; el riesgo es que alguien cambie una línea y no actualice el total.
- **En el proyecto:** el DML los deja cuadrados; los triggers mantienen el stock en ventas nuevas; el total no tiene trigger que lo recalcule.

### 11.8 El matiz de `RETURN_DETAILS.sale_id`: 2FN estricta vs. integridad referencial

Esta es la pregunta más fina que puede hacer la profesora sobre normalización en este proyecto.

`RETURN_DETAILS` tiene PK `(return_id, variant_id)` y guarda `sale_id`. Como `RETURNS.return_id → RETURNS.sale_id`, se cumple `return_id → RETURN_DETAILS.sale_id`. `sale_id` no es primo (no está en la PK), así que, en una lectura **estrictamente formal**, hay una dependencia parcial y `RETURN_DETAILS` no estaría en 2FN. Además, `sale_id` no aporta información nueva: se puede obtener con un `JOIN` a `RETURNS`.

¿Por qué se guardó entonces? Porque `sale_id` es la columna que permite la FK compuesta `(sale_id, variant_id) → SALE_DETAILS(sale_id, variant_id)`, que es la que garantiza que solo se devuelva una variante que realmente se vendió en esa venta (RN-07). Sin `sale_id` en `RETURN_DETAILS`, esa FK no se puede declarar y la regla tendría que quedar en un trigger o en la aplicación.

**Cómo defenderlo en la sustentación:**

- "Es una **redundancia controlada**, no un dato de negocio duplicado por comodidad: es una columna de acarreo de llave que hace posible una restricción de integridad referencial compuesta."
- "La alternativa estricta sería quitar `sale_id` y validar con un trigger; perdemos la garantía declarativa y ganamos pureza formal."
- "Si se opta por la pureza, el diseño sería `RETURN_DETAILS(return_id, variant_id, quantity)` con un trigger que consulte `RETURNS` y `SALE_DETAILS`; o usar un `sale_detail_id` surrogate con trigger para verificar la venta."
- "La tabla sigue en 1FN; el debate es solo 2FN/3FN por esa columna."

**Si la profesora exige 2FN estricta:** hay que aceptar que esta tabla es la excepción y justificar el tradeoff, o rediseñarla. No conviene decir que "no pasa nada": lo correcto es reconocer el matiz y explicar por qué se priorizó la integridad.

**Otra cosa distinta:** la FK garantiza que la variante se vendió, pero **no** que la cantidad devuelta sea menor o igual a la vendida. Eso requiere un trigger o un procedimiento; la FK sola no lo controla.

### 11.9 Otras redundancias controladas que no son errores de normalización

- **`CUSTOMERS.person_type` y `EMPLOYEES.person_type`:** repiten el discriminador de `PERSONS`. No es una dependencia transitiva de negocio: el valor es constante (`'C'` o `'E'`) y está forzado por `DEFAULT`, `CHECK` y la FK compuesta. Su función es permitir que la FK compuesta verifique el tipo. La fuente de verdad sigue siendo `PERSONS`.
- **`RETURNS.UNIQUE(return_id, sale_id)` y `PERSONS.UNIQUE(person_id, person_type)`:** son UNIQUE "de apoyo" para que existan las FKs compuestas. No violan normalización; son superllaves.
- **`SALES.layaway_id UNIQUE`:** además de FK, es llave candidata (un apartado tiene como máximo una venta). Por eso no hay tránsito problemático.
- **`STORE_CREDIT_MOVEMENTS.UNIQUE(return_id)` y `UNIQUE(payment_id)`:** convierten esas columnas en llaves candidatas y evitan duplicar movimientos.
- **`sales.total` y `variants.stock`:** datos derivados; se explican en 11.10.

### 11.10 `sales.total` y `variants.stock`: ¿violan 3FN?

**Respuesta corta:** no en el sentido formal, pero son redundancia y hay que mantenerlos.

- **`sales.total`** no depende de otro atributo no clave de `SALES`; depende del conjunto de filas de `SALE_DETAILS`. La 3FN habla de dependencias funcionales dentro de la relación (misma fila); un agregado de otra tabla no es una DF transitiva. Si `total` se calculara como `subtotal + impuesto`, y `subtotal` e `impuesto` estuvieran en la misma fila, entonces sí habría una dependencia `sale_id → subtotal → total` y sería un problema.
- **`variants.stock`** depende de `BATCH_DETAILS`, `SALE_DETAILS`, `LAYAWAY_DETAILS`, `RETURN_DETAILS` e `INVENTORY_ADJUSTMENTS`; no de otro atributo de `VARIANTS`. Tampoco es una DF transitiva interna.
- **El precio de tenerlos:** pueden quedar desactualizados. `sales.total` no tiene trigger que lo recalcule; `variants.stock` solo se mantiene para ventas nuevas, no para devoluciones, cancelaciones de apartado, vencimientos ni ajustes directos.
- **La alternativa sin redundancia:** calcular con `SUM`/`JOIN` cada vez (siempre correcto, más lento) o usar una vista o una vista materializada. **La alternativa con redundancia:** un trigger o procedimiento que mantenga el valor (rápido, más complejo).
- En un sistema transaccional de tienda, almacenar total y stock es una decisión de ingeniería razonable; lo incorrecto sería almacenarlos y no definir quién los mantiene.

---

## 12. Cómo funciona el sistema: las conexiones

### 12.1 Venta normal

1. Cliente en `PERSONS` + `CUSTOMERS`.
2. Empleado en `PERSONS` + `EMPLOYEES`, activo.
3. Producto en `PRODUCTS`; variante en `VARIANTS` con stock.
4. `INSERT` en `SALES`.
5. `INSERT` en `SALE_DETAILS`; el trigger revisa y descuenta stock.
6. `INSERT` en `PAYMENTS`.
7. Los reportes leen `SALES` + `SALE_DETAILS` + `PRODUCTS` + `CATEGORIES` + `BRANDS`.

### 12.2 Apartado

1. `INSERT` en `LAYAWAYS` con estado `VIGENTE`.
2. `INSERT` en `LAYAWAY_DETAILS`.
3. `INSERT` en `PAYMENTS` con `layaway_id`.
4. Al completar, estado `COMPLETADO`.
5. `INSERT` en `SALES` con `layaway_id`.
6. `INSERT` en `SALE_DETAILS`; el trigger no descuenta otra vez.
7. `UNIQUE(layaway_id)` garantiza 1:1.

**Ojo:** el script PL/SQL **no tiene un trigger que descuente stock al insertar en `LAYAWAY_DETAILS`**. El trigger de ventas supone que el stock ya se reservó al crear el apartado, pero esa reserva no está implementada en la base; el DML trae el stock ya cuadrado. En producción habría que agregar un trigger o procedimiento para apartados, y liberar el stock al cancelar o vencer. Esto se detalla en la sección 15.8, pregunta 14.

### 12.3 Ingreso de mercancía

1. Proveedor activo en `SUPPLIERS`.
2. `INSERT` en `BATCHES`.
3. `INSERT` en `BATCH_DETAILS`.
4. En la aplicación real, sube el stock; en el DML ya viene calculado.

### 12.4 Devolución y crédito

1. `INSERT` en `RETURNS` con la venta original.
2. `INSERT` en `RETURN_DETAILS`; la FK compuesta exige que la variante esté en `SALE_DETAILS`.
3. Si es crédito, `INSERT` en `STORE_CREDIT_MOVEMENTS` como `ABONO`.
4. El trigger valida el cliente.
5. Al usar el crédito, pago con método `CREDITO_TIENDA` y movimiento `REDENCION`.
6. La función calcula el saldo.

**Ojo:** el trigger de stock **no se dispara en devoluciones**; `RETURN_DETAILS` no aumenta `VARIANTS.stock`. El DML trae el stock ya cuadrado. Si se quiere que la devolución reingrese la prenda, hace falta un trigger o procedimiento. Tampoco se valida que la cantidad devuelta sea menor o igual a la vendida; la FK solo garantiza que la variante se vendió en esa venta.

### 12.5 Ajuste de inventario

1. `CALL sp_register_adjustment(...)`.
2. Valida empleado activo.
3. Bloquea la variante con `FOR UPDATE`.
4. Valida que no quede negativo.
5. Inserta el ajuste y actualiza el stock.
6. No hace `COMMIT`.

### 12.6 Promoción

1. `INSERT` en `PROMOTIONS`.
2. `INSERT` en `PROMOTION_VARIANTS`.
3. La línea de venta guarda el precio aplicado.
4. La base no impide dos promociones vigentes (RN-08); lo controla la aplicación.

### 12.7 Flujo completo en una frase

La mercancía entra por `SUPPLIERS → BATCHES → BATCH_DETAILS → VARIANTS`, se vende por `SALES → SALE_DETAILS`, se paga por `PAYMENTS`, se aparta por `LAYAWAYS → LAYAWAY_DETAILS`, se devuelve por `RETURNS → RETURN_DETAILS` y el saldo queda en `STORE_CREDIT_MOVEMENTS`.

---

## 13. Lo que la base de datos controla y lo que no

| Regla | ¿La controla la BD? | ¿Con qué? |
|---|---|---|
| RN-01: SKU único y combinación de variante única | Sí | `UNIQUE` |
| RN-02: no vender más que el stock | Parcial: solo en ventas | Trigger `trg_sale_details_stock`; `LAYAWAY_DETAILS` no valida stock |
| RN-03: alerta de stock bajo | Sí, para consultar | Reporte 2 |
| RN-04: empleado activo para vender | No en ventas | Solo el procedimiento de ajustes valida empleado activo |
| RN-05: lote de proveedor activo | Parcial | FK a `SUPPLIERS`; el estado activo lo valida la aplicación |
| RN-06: pago de venta o apartado, no ambos; suma <= total | Parcial | `CHECK` de arco sí; la suma de pagos <= total no |
| RN-07: no redimir más crédito del saldo | No | La función calcula, pero no bloquea |
| RN-08: una variante en dos promociones vigentes | No | Lo controla la aplicación |

**Técnico:** las restricciones declarativas (`PK`, `FK`, `UNIQUE`, `CHECK`, `NOT NULL`) son la primera línea; los triggers cubren reglas entre filas; la aplicación cubre reglas de negocio complejas.

**Sencillo:** la base es un guardia que revisa lo que puede con reglas fijas; lo que necesita sumar muchas filas o comparar fechas lo hace otro programa.

**Brechas importantes que conviene reconocer:**

- El stock **no se reserva** al crear un apartado: `LAYAWAY_DETAILS` no tiene trigger. El trigger de ventas supone que ya se reservó, pero la base no lo hace.
- El trigger de stock solo cubre `INSERT` en `SALE_DETAILS`; no cubre `UPDATE` ni `DELETE`.
- Las devoluciones no devuelven la prenda al stock; `RETURN_DETAILS` no actualiza `VARIANTS.stock`.
- La cancelación o el vencimiento de un apartado no libera stock automáticamente.
- `SALES.total` no se recalcula automáticamente cuando cambian las líneas.
- La suma de pagos contra el total no se valida; un pago puede exceder la venta o el apartado.
- El saldo de crédito se calcula, pero no se bloquea una redención que lo exceda.
- No existe historial de estados de apartados ni de encargos; solo se guarda el estado actual.

---

## 14. ¿Qué pasa si...? Escenarios de sustentación

### 14.1 Si quito una relación (una FK)

**Técnico:** al eliminar una FK con `ALTER TABLE ... DROP CONSTRAINT`, se pierde la integridad referencial; el SGBD ya no verifica que el hijo tenga padre; se permiten filas huérfanas; los `DELETE` del padre dejan de estar bloqueados; los `JOIN` internos pueden perder filas; los reportes pueden quedar incompletos.

**Sencillo:** la flecha desaparece; puedes escribir un dato que apunta a un cuaderno que no existe.

**Cómo se quita:**

```sql
ALTER TABLE variants DROP CONSTRAINT variants_products_fk;
```

**Qué NO pasa:** la columna `product_id` sigue existiendo; los datos viejos no se borran; solo se deja de validar.

**Cómo se detectan los huérfanos:**

```sql
SELECT v.variant_id, v.product_id
FROM variants v
LEFT JOIN products p ON p.product_id = v.product_id
WHERE p.product_id IS NULL;
```

**Cómo se arregla:** limpiar los huérfanos y volver a crear la FK.

**Ejemplos concretos:**

- **Quitar `variants_products_fk`:** puedes crear una variante con `product_id = 999`; el reporte de stock bajo hace `JOIN` con `products` y esa variante desaparece; una venta de esa variante no se puede identificar por producto.
- **Quitar `sales_customers_fk`:** ventas con un cliente inexistente; RN-04 roto; el historial del cliente no cuadra.
- **Quitar `sale_details_sales_fk`:** líneas huérfanas; el total de la venta no se puede reconstruir; el trigger de stock hace `SELECT layaway_id INTO ... FROM sales WHERE sale_id = :NEW.sale_id` y lanzaría `NO_DATA_FOUND` (`ORA-01403`) antes de la FK.
- **Quitar `sale_details_variants_fk`:** líneas sin variante; el trigger no encuentra stock (`ORA-01403`); los reportes fallan.
- **Quitar `payments_sales_fk` / `payments_layaways_fk`:** pagos huérfanos; el `CHECK` de arco sigue exigiendo uno de los dos, pero no que exista; los totales no cuadran.
- **Quitar `return_details_sale_details_fk`:** se puede devolver una prenda que nunca se vendió en esa venta; fraude; RN-07 roto.
- **Quitar `scm_returns_fk` / `scm_payments_fk`:** crédito sin origen; el saldo no tiene respaldo.
- **Quitar `customers_persons_fk` / `employees_id_type_fk`:** subtipos huérfanos; una persona podría ser cliente y empleado; la jerarquía se rompe.
- **Quitar `batches_suppliers_fk`:** lotes sin proveedor; RN-05 roto.
- **Quitar `layaways_customers_fk` / `layaways_employees_fk`:** apartados sin cliente o empleado.
- **Quitar `employee_roles_*`:** roles asignados a empleados o roles inexistentes.
- **Quitar `promotion_variants_*`:** promociones o variantes huérfanas.
- **Quitar `inv_adj_*`:** ajustes sin variante o sin responsable.
- **Quitar `special_orders_*`:** encargos sin cliente o empleado.

**¿Y si en vez de quitarla le pongo `ON DELETE CASCADE`?**

- **Técnico:** al borrar el padre, el SGBD borra automáticamente los hijos; evita huérfanos, pero puede borrar historia financiera en masa.
- **Sencillo:** si borras el cliente, se borran todas sus ventas, pagos y devoluciones. Un desastre.
- **En el proyecto:** no se usa; se prefiere `NO ACTION` (el valor por defecto) y desactivar con `is_active`.

**¿Y `ON DELETE SET NULL`?**

- **Técnico:** al borrar el padre, la FK del hijo queda `NULL`; requiere que la columna sea nullable.
- **Sencillo:** la venta se queda sin cliente.
- **En el proyecto:** la mayoría de FKs son `NOT NULL`; habría que quitarles el `NOT NULL`, y eso rompería RN-04.

### 14.2 Si cambio una PK

**Técnico:** la PK es el destino de las FKs; cambiarla obliga a cambiar todas las FKs que la referencian y a migrar los datos. Si actualizas un valor de PK con hijos, Oracle lo impide (`ORA-02292`) salvo que actualices los hijos primero. Oracle no tiene `ON UPDATE CASCADE` directo; se haría con un trigger.

**Sencillo:** si cambias la cédula de una persona, todas las flechas que apuntaban a esa cédula se rompen.

**Ejemplos:**

- **Cambiar `PERSONS.person_id` por `phone`:** el teléfono puede cambiar; dos personas pueden compartirlo; todas las FKs tendrían que cambiar; es una mala llave natural.
- **Cambiar `SALE_DETAILS` PK compuesta por `sale_detail_id`:** permite dos líneas de la misma variante en la misma venta; la FK de `RETURN_DETAILS` a `(sale_id, variant_id)` ya no funcionaría; habría que rediseñar; a cambio, podrías tener descuentos separados por línea.
- **Cambiar `VARIANTS` PK por `(product_id, size, color, material)`:** funciona, pero todas las FKs se vuelven compuestas; más almacenamiento; el id surrogate es más simple y estable.
- **Quitar la PK:** Oracle permite una tabla sin PK, pero no puedes referenciarla con FK; los duplicados son posibles; los reportes se vuelven ambiguos. Mala práctica.
- **Actualizar una PK con hijos:** `ORA-02292`; hay que actualizar los hijos primero o usar `ON UPDATE CASCADE` (no soportado directamente en Oracle; se hace con trigger).

**Surrogate vs natural:**

- **Surrogate:** id artificial (`variant_id`), simple y estable.
- **Natural:** combinación del negocio (`product_id, size, color, material`).
- **En el proyecto:** surrogate como PK y natural como `UNIQUE`; es lo recomendado.

### 14.3 Si quito o cambio un UNIQUE

- **Quitar `products.sku` unique:** dos productos con el mismo SKU; RN-01 roto; la operación no sabe cuál es cuál.
- **Quitar `variants(product_id, variant_size, color, material)` unique:** dos variantes idénticas; el stock se reparte; las ventas se duplican; los reportes cuentan doble.
- **Quitar `persons(person_id, person_type)` unique:** las FKs compuestas de `CUSTOMERS`/`EMPLOYEES` no se pueden crear (`ORA-02270: no matching unique or primary key for this column-list`); si ya existen, Oracle no deja quitar el UNIQUE sin quitar las FKs.
- **Quitar `sales.layaway_id` unique:** un apartado podría generar varias ventas; la relación 1:1 se vuelve 1:N; los pagos y reportes se vuelven ambiguos.
- **Quitar `returns(return_id, sale_id)` unique:** `RETURN_DETAILS` no puede referenciar la pareja; habría que cambiar el diseño.
- **Quitar `scm.return_id` / `scm.payment_id` unique:** una devolución o un pago podrían generar varios movimientos; el saldo se duplicaría.
- **En Oracle, UNIQUE permite múltiples `NULL`:** por eso `sales.layaway_id` puede ser `NULL` en muchas ventas y único cuando tiene valor.

### 14.4 Si quito un CHECK

- **`person_type`:** se podría insertar `'X'`; la jerarquía no sabe qué es.
- **`status`:** estados inexistentes; la aplicación no los reconoce.
- **`resolution_type`:** devoluciones con tipos no previstos.
- **`movement_type`:** movimientos que no son ABONO ni REDENCIÓN; la función los restaría por el `ELSE`; el saldo se vuelve incorrecto.
- **`is_active`:** valores distintos de `Y`/`N`.
- **`variant_size`:** tallas inválidas.
- **`price/amount/quantity > 0`:** ventas con precio negativo, stock negativo, pagos negativos; sin sentido.
- **`stock >= 0`:** stock negativo.
- **`end_date >= start_date`:** promociones que terminan antes de empezar; apartados con fecha límite anterior a la creación.
- **Arco de `PAYMENTS`:** un pago podría pertenecer a una venta y a un apartado a la vez, o a ninguno; RN-06 roto.
- **Arco de `STORE_CREDIT_MOVEMENTS`:** un ABONO sin devolución o una REDENCIÓN sin pago; el saldo no tiene respaldo.
- **`quantity_change <> 0`:** ajustes de cero; no cambian nada, pero ensucian la historia.
- **`total > 0`:** ventas de cero o negativas.
- **`deposit_amount > 0`:** encargos sin adelanto.

**Técnico:** el `CHECK` es declarativo, barato y no se puede saltar; si lo quitas, la aplicación tendría que validar, y si la aplicación falla, los datos se corrompen.

**Sencillo:** es como quitarle las barandas a una escalera; puedes caminar, pero es más fácil caerte.

### 14.5 Si quito un NOT NULL

- **`persons.first_name/last_name/phone`:** personas sin nombre o teléfono.
- **`products.sku/name`:** productos sin código o nombre; RN-01 roto.
- **`variants.product_id/size/color/material/price`:** variantes sin producto, talla, color, material o precio; no se pueden vender.
- **`sales.customer_id/employee_id`:** ventas sin cliente o empleado; RN-04 roto.
- **`sale_details.sale_id/variant_id/quantity/applied_price`:** líneas sin venta, variante, cantidad o precio.
- **`payments.amount/payment_date/payment_method_id`:** pagos sin monto, fecha o método.
- **`returns.sale_id`:** devoluciones sin venta; RN-07 roto.
- **`return_details.sale_id`:** no se puede validar la venta original.
- **`scm.customer_id`:** crédito sin dueño.
- **`batches.supplier_id`:** lotes sin proveedor; RN-05 roto.
- **`layaways.customer_id/employee_id`:** apartados sin cliente o empleado.
- **`special_orders.customer_id/employee_id`:** encargos sin cliente o empleado.
- **`inventory_adjustments.variant_id/employee_id`:** ajustes sin variante o responsable.
- **Si quitas `NOT NULL` de una FK, la relación se vuelve opcional:** por ejemplo, `sales.customer_id NULL` = venta sin cliente. Puede ser válido en otro negocio (venta anónima), pero aquí RN-04 exige cliente.
- **En Oracle, `''` se guarda como `NULL`:** si quitas `NOT NULL`, un nombre vacío se convierte en `NULL` y pasa.

### 14.6 Si cambio los tipos de datos

- **`NUMBER(12,2)` → `NUMBER(12)`:** se pierden los centavos; los precios se redondean; los totales no cuadran.
- **`NUMBER(10)` → `NUMBER(3)`:** los ids se desbordan; `ORA-01438`.
- **`VARCHAR2(50)` → `VARCHAR2(10)`:** nombres se cortan o error; `ORA-12899`.
- **`VARCHAR2` → `CHAR`:** se rellena con espacios; comparaciones y longitudes cambian.
- **`DATE` → `TIMESTAMP`:** más precisión; no es malo, pero cambia el tipo y las funciones.
- **`NUMBER` sin precisión:** acepta más, pero no controla; puede haber datos inconsistentes.
- **`NUMBER(12,2)`:** permite 10 enteros y 2 decimales; máximo 9,999,999,999.99.
- **La precisión y la escala son parte del dominio:** cambiarlas es cambiar la regla del negocio.

### 14.7 Si quito una tabla

- **`DROP TABLE persons`:** Oracle bloquea si hay FKs habilitadas que la referencian (`ORA-02449`); con `CASCADE CONSTRAINTS` se borran las FKs, pero las tablas hijas quedan sin integridad; se pierden las personas.
- **`DROP TABLE sales`:** bloquea por `sale_details`, `payments`, `returns`; con cascada se pierde el historial.
- **`DROP TABLE variants`:** bloquea por `sale_details`, `layaway_details`, `batch_details`, `promotion_variants`, `inventory_adjustments`.
- **`DROP TABLE sale_details`:** se pierden las líneas; los totales no se pueden reconstruir; el reporte 1 queda vacío.
- **`DROP TABLE payments`:** se pierden los pagos; las redenciones de crédito quedan huérfanas.
- **`DROP TABLE store_credit_movements`:** se pierde el historial de crédito; el saldo se vuelve 0.
- **`DROP TABLE returns`:** se pierden las devoluciones; los abonos quedan huérfanos.
- **`DROP TABLE employees`:** bloquea por `products`, `sales`, `layaways`, `special_orders`, `inventory_adjustments`, `employee_roles`.
- **`DROP TABLE categories/brands`:** bloquea por `products`.
- **`DROP TABLE suppliers`:** bloquea por `batches`.
- **`DROP TABLE payment_methods`:** bloquea por `payments`.
- **`DROP TABLE roles`:** bloquea por `employee_roles`.
- **`DROP TABLE promotions`:** bloquea por `promotion_variants`.
- **`DROP TABLE layaways`:** bloquea por `sales`, `layaway_details`, `payments`.
- **`DROP TABLE batches`:** bloquea por `batch_details`.
- **`DROP TABLE customers`:** bloquea por `sales`, `layaways`, `special_orders`, `scm`.
- **`DROP TABLE` es DDL:** hace `COMMIT` implícito; no se puede deshacer con `ROLLBACK`; se puede recuperar con Flashback Drop si está habilitado, pero no es seguro.
- **Recomendación:** no borrar; usar `is_active` para desactivar y conservar historia.

### 14.8 Si modifico o quito los triggers

**Quitar `trg_sale_details_stock`:**

- **Técnico:** no se valida el stock ni se descuenta; se puede vender de más; el stock queda alto; el reporte 2 muestra datos viejos; RN-02 roto.
- **Sencillo:** el guardia de la bodega se va; puedes vender prendas que no tienes y el cuaderno de stock no baja.

**Cambiar el trigger para que descuente siempre (sin mirar el apartado):**

- **Técnico:** una venta de apartado descuenta dos veces (una al reservar y otra al vender); el stock queda por debajo de la realidad; falsas alertas.
- **Sencillo:** la prenda se descuenta dos veces y el sistema cree que tienes menos.

**Cambiar `BEFORE` por `AFTER`:**

- **Técnico:** el `INSERT` se hace primero; el trigger puede leer `:NEW` y actualizar `variants`; si falla, la sentencia se revierte; funciona, pero es menos eficiente y no puede modificar `:NEW`.
- **Sencillo:** el guardia revisa después de dejar entrar; si algo está mal, saca la prenda, pero es más enredado.

**Quitar `FOR EACH ROW`:**

- **Técnico:** se vuelve de sentencia; `:NEW` no existe; no compila (`ORA-04082`) o no puede validar por fila.
- **Sencillo:** el guardia revisa el pedido completo, no cada prenda; no sirve para el stock.

**Agregar un trigger de `UPDATE`/`DELETE` en `sale_details`:**

- **Técnico:** sería necesario para ajustar stock cuando se cambia la cantidad o se borra una línea; el actual solo cubre `INSERT`; sin eso, el stock se desincroniza.
- **Sencillo:** si corriges o borras una línea, el stock no se devuelve; falta ese guardia.

**Hacer que el trigger consulte `sale_details`:**

- **Técnico:** `ORA-04091` (tabla mutante); para eso se usa un trigger compuesto o un procedimiento posterior.
- **Sencillo:** el guardia no puede mirar la misma hoja que está escribiendo.

**Desactivar el trigger:**

- **Técnico:** `ALTER TRIGGER ... DISABLE`; deja de validar; los datos existentes no se revisan; al reactivar no se corrige lo que ya está mal.
- **Sencillo:** apagas al guardia; pueden pasar cosas malas; al prenderlo no arregla el pasado.

**Eliminar el trigger:**

- **Técnico:** `DROP TRIGGER`; DDL, `COMMIT` implícito; la regla desaparece permanentemente.
- **Sencillo:** botas al guardia para siempre.

**Quitar `trg_scm_customer_check`:**

- **Técnico:** se puede dar crédito al cliente equivocado; el saldo de un cliente sube y el de otro no; fraude; consistencia rota.
- **Sencillo:** el guardia del crédito se va; le pueden regalar saldo a quien no es.

**Cambiar el trigger para validar solo ABONO o solo REDENCIÓN:**

- **Técnico:** el otro caso queda sin validar; la mitad de la regla se pierde.
- **Sencillo:** el guardia solo revisa una puerta y la otra queda abierta.

**Cambiar `<>` por `=`:**

- **Técnico:** invierte la lógica; rechaza los correctos y acepta los incorrectos.
- **Sencillo:** el guardia se equivoca de regla.

**Usar `=` con `NULL`:**

- **Técnico:** `NULL = NULL` es `UNKNOWN`, no `TRUE`; hay que usar `IS NULL`; el código actual usa `IS NOT NULL` y `<>`, y `v_customer_id IS NOT NULL`.
- **Sencillo:** comparar con "no hay dato" usando `=` no funciona; hay que preguntar "¿es nulo?".

**Hacer el trigger `AFTER`:**

- **Técnico:** el movimiento ya se insertó; si falla, la sentencia se revierte; funciona, pero `BEFORE` es mejor para fallar temprano.
- **Sencillo:** el guardia revisa después de dejar pasar; si algo está mal, tiene que sacar lo que ya entró.

**Agregar `PRAGMA AUTONOMOUS_TRANSACTION`:**

- **Técnico:** el trigger podría hacer `COMMIT` por su cuenta; peligroso; rompe la atomicidad.
- **Sencillo:** el guardia podría guardar sin permiso; mal.

**Qué pasa si el trigger lanza un error:**

- **Técnico:** la sentencia falla; la fila no se inserta/actualiza; los cambios de esa sentencia se revierten; la transacción sigue abierta.
- **Sencillo:** el guardia dice "no"; esa operación no se hace, pero lo anterior sigue ahí hasta que guardes o deshagas.

**Qué pasa si el trigger actualiza stock y luego falla una FK:**

- **Técnico:** toda la sentencia se revierte, incluido el `UPDATE` del stock.
- **Sencillo:** si al final algo sale mal, se deshace todo lo de esa operación, incluso el descuento.

**Qué pasa si se crean los triggers antes del DML:**

- **Técnico:** el DML inserta `SALE_DETAILS`, el trigger descuenta stock, pero los valores del DML ya venían calculados; el stock queda doblemente descontado; el trigger podría fallar por stock insuficiente.
- **Sencillo:** el guardia cambia los números antes de que termines de escribirlos; quedan mal.

### 14.9 Si modifico el procedimiento o la función

**Quitar la validación de empleado activo:**

- **Técnico:** un empleado inactivo podría registrar ajustes; RN-04 parcialmente roto.
- **Sencillo:** el ayudante deja pasar al empleado que ya no trabaja.

**Quitar la validación de stock negativo:**

- **Técnico:** el `CHECK(stock >= 0)` todavía rechazaría el `UPDATE`, pero el `INSERT` del ajuste podría haber ocurrido; la llamada falla; el llamador debe hacer `ROLLBACK`.
- **Sencillo:** el ayudante intenta dejar el stock en negativo; la base lo frena, pero el ajuste pudo quedar escrito.

**Quitar `FOR UPDATE`:**

- **Técnico:** dos sesiones podrían leer el mismo stock y ambas actualizar; pérdida de actualización; stock incorrecto.
- **Sencillo:** dos empleados miran la misma prenda y los dos creen que hay suficiente; se pisan.

**Agregar `COMMIT` dentro del procedimiento:**

- **Técnico:** rompe la atomicidad; el llamador no puede revertir; las pruebas quedarían guardadas.
- **Sencillo:** el ayudante guarda sin preguntarte; ya no puedes deshacer.

**Usar `MAX(adjustment_id)+1` en vez de la secuencia:**

- **Técnico:** condición de carrera; dos sesiones obtienen el mismo id; `ORA-00001`.
- **Sencillo:** dos personas escriben el mismo número de ajuste y chocan.

**Quitar el manejador de excepciones:**

- **Técnico:** si falta el empleado o la variante, sale `ORA-01403` en vez de `-20003`; menos amigable.
- **Sencillo:** el ayudante grita un error raro en vez de explicar qué pasó.

**Cambiar `NO_DATA_FOUND` por `WHEN OTHERS`:**

- **Técnico:** oculta otros errores; malas prácticas.
- **Sencillo:** el ayudante dice "algo falló" y no sabes qué.

**Cambiar `v_stock + p_quantity_change < 0` por `<= 0`:**

- **Técnico:** prohibiría dejar el stock en 0; no es lo deseado.
- **Sencillo:** no dejaría que se acabe la última prenda.

**Función: quitar `NVL`:**

- **Técnico:** devuelve `NULL` cuando no hay movimientos; los llamadores pueden propagar `NULL`.
- **Sencillo:** si no hay movimientos, la calculadora no dice 0, dice "no sé".

**Función: cambiar `ELSE -amount` por `ELSE 0`:**

- **Técnico:** las redenciones no restarían; el saldo quedaría inflado.
- **Sencillo:** la calculadora no descuenta lo que ya usaste.

**Función: agregar DML o `COMMIT`:**

- **Técnico:** una función llamada desde SQL no debe modificar datos; Oracle lo restringe.
- **Sencillo:** la calculadora no debe escribir en el cuaderno.

**Llamar la función por cada fila en un reporte:**

- **Técnico:** cambio de contexto SQL/PLSQL por fila; lento con muchos datos.
- **Sencillo:** la calculadora se usa una vez por cliente; con miles, se demora.

### 14.10 Si cambio el orden de ejecución

- **DML antes del DDL:** `ORA-00942: table or view does not exist`.
- **PL/SQL antes del DML:** los triggers se crean antes de los datos; al insertar `SALE_DETAILS`, el trigger descuenta stock y el stock precalculado queda mal.
- **DQL antes del DML:** reportes vacíos.
- **DDL dos veces:** `ORA-00955: name is already used by an existing object`.
- **DML dos veces:** `ORA-00001: unique constraint violated`.
- **PL/SQL dos veces:** `CREATE OR REPLACE` reemplaza; las pruebas corren otra vez; `ROLLBACK`; la secuencia avanza.
- **DQL en cualquier momento:** es de solo lectura.

### 14.11 Si quito la secuencia

- **Técnico:** si usas `MAX(id)+1`, hay condición de carrera; dos sesiones pueden obtener el mismo id; `ORA-00001`; además es más lento.
- **Sencillo:** si dos personas preguntan "¿cuál es el último número?" al mismo tiempo, las dos escriben el mismo.
- **Los huecos de la secuencia son normales:** un `ROLLBACK` no la devuelve; `NOCACHE` reduce pero no elimina los huecos.
- **`CURRVAL` antes de `NEXTVAL`:** `ORA-08002`.

### 14.12 Si cambio la transacción

- **Sin `COMMIT`:** los datos no se guardan; otras sesiones no los ven; al desconectar se revierte.
- **`COMMIT` después de cada `INSERT`:** lento; si falla a mitad, quedan datos parciales; no hay atomicidad.
- **`ROLLBACK` después del DML:** no queda nada.
- **`SAVEPOINT`:** permite revertir hasta un punto; no se usa.
- **DDL hace `COMMIT` implícito:** `CREATE`, `ALTER`, `DROP`, `TRUNCATE` confirman; no se pueden revertir con `ROLLBACK`.
- **ACID:** atomicidad, consistencia, aislamiento y durabilidad.

### 14.13 Si cambio los datos del DML

- **Total de venta distinto a la suma de líneas:** los reportes mienten; no hay constraint que lo impida.
- **Stock que no cuadra:** el reporte 2 miente; el trigger puede fallar.
- **Pagos que no suman el total:** RN-06 roto; no hay constraint que lo impida.
- **Saldo de crédito mal:** la función devuelve un valor incorrecto.
- **Fechas fuera del último mes:** el reporte 1 queda vacío.
- **Ids duplicados:** `ORA-00001`.
- **FKs inválidas:** `ORA-02291`.
- **Estados inválidos:** `ORA-02290`.
- **Cambiar el cliente de una venta sin cambiar el crédito:** el trigger solo valida al insertar/actualizar el movimiento, no cuando cambia la venta; puede quedar inconsistente.

### 14.14 Si cambio la jerarquía

- **Una sola tabla `PERSONS` con un rol:** más simple, pero permite ser cliente y empleado a la vez; columnas nulas; no hay exclusividad.
- **Dos tablas separadas sin `PERSONS`:** se duplican datos comunes; no hay id único de persona; difícil evitar que alguien sea ambos.
- **Quitar `person_type`:** no se puede distinguir ni exigir exclusividad.
- **Quitar la FK compuesta:** un cliente podría apuntar a un empleado; el tipo no se valida.
- **Agregar un tercer subtipo:** nueva tabla, nuevo código en el `CHECK`, nuevas FKs.

### 14.15 Si cambio las relaciones N:M

- **Quitar `EMPLOYEE_ROLES`:** no se pueden tener varios roles; habría que poner un `role_id` en `EMPLOYEES` (1:N), perdiendo flexibilidad.
- **Quitar `PROMOTION_VARIANTS`:** no se puede aplicar una promoción a varias variantes; habría que poner `promotion_id` en `VARIANTS` (1:N), perdiendo el N:M.
- **Agregar atributos a la tabla intermedia:** se agregan columnas; si la PK no alcanza, se ajusta.
- **Filas duplicadas en la intermedia:** la PK compuesta lo impide.

### 14.16 Si cambio la relación 1:1

- **Poner `sale_id` en `LAYAWAYS` en vez de `layaway_id` en `SALES`:** también funciona; habría que hacerlo único; la elección actual es válida.
- **Quitar el `UNIQUE`:** se vuelve 1:N; un apartado podría generar varias ventas; ambigüedad.
- **Hacerla obligatoria:** todo apartado tendría que tener venta; no es cierto, solo los completados.
- **Dejarla opcional:** es lo actual.

### 14.17 Si cambio la participación obligatoria

- **Producto debe tener al menos una variante:** el MER lo dice, pero una FK simple no puede exigir "al menos un hijo"; se necesitaría un trigger diferido o lógica de aplicación.
- **Venta debe tener al menos una línea:** igual; no se puede con FK simple.
- **Pago debe tener exactamente un padre:** sí se puede con `CHECK` + FKs.
- **Devolución debe tener al menos una línea:** igual que venta; no se puede con FK simple.
- **Lote debe tener al menos una línea:** igual.
- **Apartado debe tener al menos una línea:** igual.
- **Diferencia:** cardinalidad es el máximo; participación es el mínimo. La FK controla el máximo y la existencia del padre, no el mínimo de hijos.

### 14.18 Si cambio triggers por constraints

- **Se puede con constraint:** unicidad, dominio, referencias, arcos exclusivos.
- **Necesita trigger:** stock entre filas, consistencia de cliente entre tablas, totales, devoluciones acumuladas.
- **Necesita aplicación:** suma de pagos, saldo de crédito, promociones solapadas, al menos un hijo.
- **Regla de oro:** constraints primero; triggers después; aplicación al final.

### 14.19 Tabla resumen: si quito algo, qué pasa

| Si quito... | Efecto técnico | Efecto sencillo | Cómo se detecta |
|---|---|---|---|
| Una **FK** | Se pierde integridad referencial; se permiten huérfanos; el borrado del padre no se bloquea | La flecha desaparece y puedes apuntar a la nada | `LEFT JOIN ... WHERE padre.id IS NULL` |
| Una **PK** | Se permiten duplicados; otras tablas no pueden referenciarla | Cada fila pierde su cédula | `GROUP BY ... HAVING COUNT(*) > 1` |
| Un **UNIQUE** | Se permiten valores repetidos | Dos cosas iguales con el mismo código | `GROUP BY ... HAVING COUNT(*) > 1` |
| Un **CHECK** | Se permiten valores fuera del dominio | Cualquier valor entra, aunque no tenga sentido | Buscar valores fuera de la lista o negativos |
| Un **NOT NULL** | Se permiten datos incompletos | Filas a medias | `WHERE columna IS NULL` |
| El **trigger de stock** | No se valida ni descuenta stock; sobreventa | El guardia de bodega se va | Comparar stock con lotes - ventas - ajustes |
| El **trigger de crédito** | Se puede asignar crédito al cliente equivocado | Le regalan saldo a otro | Comparar cliente del movimiento con cliente de la venta/pago |
| El **COMMIT** | Los datos no se guardan | Escribiste en el cuaderno con lápiz mágico que se borra | Otra sesión no ve los cambios |
| La **secuencia** | Se puede usar `MAX+1`; riesgo de ids repetidos | Dos personas escriben el mismo número | `ORA-00001` |
| El **orden DDL → DML → PL/SQL → DQL** | Errores o datos inconsistentes | Construyes, llenas, pones guardias y preguntas; si cambias el orden, todo se enreda | `ORA-00942`, `ORA-00001`, stock mal |

---

## 15. Preguntas de sustentación con respuestas

### 15.1 Modelo y diseño

**P: ¿Qué es una llave primaria?**
R: Restricción que identifica de forma única cada fila; no admite `NULL`; puede ser compuesta. En el proyecto: `persons.person_id`, `variants.variant_id`, `sale_details(sale_id, variant_id)`.

**P: ¿Qué diferencia hay entre PK y UNIQUE?**
R: La PK es única por tabla, no admite `NULL` y es el identificador principal; `UNIQUE` puede haber varias, admite `NULL` (múltiples en Oracle) y no identifica por sí sola. Ejemplo: `products.product_id` es PK; `products.sku` es UNIQUE.

**P: ¿Qué es una llave foránea?**
R: Restricción que exige que los valores de una columna existan en una PK o UNIQUE de otra tabla; puede ser compuesta; puede ser `NULL` si es opcional. Ejemplo: `variants.product_id → products.product_id`.

**P: ¿Qué es integridad referencial?**
R: Garantía de que toda FK apunta a una fila existente o es `NULL`; evita huérfanos. Sin ella, un hijo puede apuntar a un padre inexistente.

**P: ¿Qué pasa si inserto un hijo sin padre?**
R: `ORA-02291: integrity constraint violated - parent key not found`; la fila no se inserta.

**P: ¿Qué pasa si borro un padre con hijos?**
R: `ORA-02292: integrity constraint violated - child record found`; el borrado se bloquea. Con `ON DELETE CASCADE` se borrarían los hijos; con `SET NULL`, la FK quedaría nula.

**P: ¿Por qué `CUSTOMERS` y `EMPLOYEES` tienen FK compuesta?**
R: Para garantizar que el id del subtipo exista en `PERSONS` y que el tipo coincida (`'C'` o `'E'`); así una persona no puede ser cliente y empleado a la vez.

**P: ¿Por qué `PERSONS` tiene `UNIQUE(person_id, person_type)` si `person_id` ya es PK?**
R: Porque una FK compuesta necesita una restricción única sobre la lista exacta de columnas referenciadas. La pareja es única (trivialmente, por `person_id`) y permite que `CUSTOMERS` y `EMPLOYEES` apunten a `(person_id, person_type)`.

**P: ¿Qué pasa si quito ese UNIQUE?**
R: Las FKs compuestas de `CUSTOMERS`/`EMPLOYEES` no se pueden crear (`ORA-02270`); si ya existen, Oracle no deja quitar el UNIQUE sin quitar las FKs.

**P: ¿Qué es un arco exclusivo?**
R: Restricción que exige que una de dos o más relaciones esté presente, pero no varias. En `PAYMENTS`, un pago es de una venta o de un apartado, nunca de ambos ni de ninguno.

**P: ¿Cómo se implementa el arco exclusivo en `PAYMENTS`?**
R: Con dos FKs opcionales (`sale_id`, `layaway_id`) y un `CHECK` que exige exactamente uno no nulo.

**P: ¿Qué pasa si quito ese `CHECK`?**
R: Un pago podría pertenecer a ambos o a ninguno; RN-06 roto; los totales se duplican o se pierden.

**P: ¿Por qué `RETURN_DETAILS` tiene dos FKs compuestas?**
R: Una `(return_id, sale_id) → RETURNS` garantiza que la venta de la devolución sea la misma; la otra `(sale_id, variant_id) → SALE_DETAILS` garantiza que la variante se vendió en esa venta. Sin ellas, se podría devolver cualquier cosa.

**P: ¿Por qué `RETURN_DETAILS` tiene `sale_id` si ya está en `RETURNS`?**
R: Para poder formar la FK compuesta hacia `SALE_DETAILS`; la columna se repite para que la restricción pueda verificar la pareja completa.

**P: ¿Por qué `SALES.layaway_id` es UNIQUE?**
R: Para implementar la relación 1:1: un apartado genera como máximo una venta. Sin el UNIQUE, un apartado podría generar varias ventas.

**P: ¿Por qué las tablas de detalle tienen PK compuesta?**
R: Porque la línea se identifica por su padre + la variante; la PK compuesta evita duplicar la misma variante en la misma venta/apartado/lote/devolución.

**P: ¿Qué pasa si el mismo producto se vende dos veces en la misma venta?**
R: Se suman las cantidades en una sola línea; la PK `(sale_id, variant_id)` impide dos líneas con la misma variante. Si se necesitaran líneas separadas (por ejemplo, descuentos distintos), habría que usar un id surrogate para la línea.

**P: ¿Por qué `STORE_CREDIT_MOVEMENTS` tiene `UNIQUE(return_id)` y `UNIQUE(payment_id)`?**
R: Para que una devolución o un pago no generen más de un movimiento; evita duplicar el crédito.

**P: ¿Qué pasa si quito esos UNIQUE?**
R: Una devolución podría generar varios ABONOS y un pago varias REDENCIONES; el saldo se duplica.

### 15.2 Normalización

**P: ¿Qué es normalizar?**
R: Organizar atributos en tablas para eliminar redundancia y anomalías, usando dependencias funcionales.

**P: ¿Qué es 1FN?**
R: Todos los atributos son atómicos; no hay grupos repetidos. En el proyecto, las líneas están en tablas de detalle.

**P: ¿Qué es 2FN?**
R: En tablas con PK compuesta, los atributos no clave dependen de la llave completa. `SALE_DETAILS.quantity` depende de `(sale_id, variant_id)`.

**P: ¿Qué es 3FN?**
R: No hay dependencias transitivas; todo atributo no clave depende solo de las llaves. `PRODUCTS` no guarda el nombre de la categoría; guarda `category_id`.

**P: ¿Qué es una dependencia funcional?**
R: `X → Y` si cada valor de `X` determina un único valor de `Y`. Ejemplo: `product_id → sku`.

**P: ¿Qué es una llave candidata?**
R: Superclave minimal; un conjunto mínimo de columnas que identifica una fila. Ejemplo: `products.sku`; `variants(product_id, variant_size, color, material)`.

**P: ¿Qué es una anomalía?**
R: Un problema al insertar, actualizar o borrar por redundancia. Ejemplo: si el nombre de la categoría estuviera en `PRODUCTS`, cambiar una categoría obligaría a actualizar muchos productos.

**P: ¿`sales.total` viola 3FN?**
R: No, porque depende de otras filas (las líneas), no de otro atributo no clave de la misma fila. Es redundancia controlada por eficiencia; el riesgo es que quede desactualizado.

**P: ¿`variants.stock` viola 3FN?**
R: No, por la misma razón: depende de lotes, ventas, apartados y ajustes, no de otro atributo de la misma fila. Se mantiene con triggers y con el DML.

### 15.3 SQL y consultas

**P: ¿Qué hace un `JOIN`?**
R: Combina filas de dos tablas usando una condición; en el proyecto, une la línea de venta con su venta, variante, producto, categoría y marca.

**P: ¿Qué diferencia hay entre `JOIN` y `LEFT JOIN`?**
R: `JOIN` (interno) descarta las filas sin pareja; `LEFT JOIN` conserva todas las filas de la izquierda y pone `NULL` donde no hay pareja. El reporte 3 usa `LEFT JOIN` para mostrar empleados sin ventas.

**P: ¿Qué hace `GROUP BY`?**
R: Agrupa filas para calcular agregados (`SUM`, `COUNT`, etc.); cada grupo produce una fila.

**P: ¿Qué hace `ORDER BY`?**
R: Ordena el resultado; `DESC` es descendente.

**P: ¿Qué hace `FETCH FIRST 10 ROWS ONLY`?**
R: Devuelve solo las primeras 10 filas; es el top 10.

**P: ¿Qué hace `ADD_MONTHS(TRUNC(SYSDATE), -1)`?**
R: Resta un mes a la fecha de hoy, sin hora; se usa para el último mes.

**P: ¿Qué hace `NVL`?**
R: Sustituye `NULL` por un valor; en el reporte 3, `NVL(SUM(total), 0)` pone 0 cuando no hay ventas.

**P: ¿Qué hace `TO_CHAR(fecha, 'YYYY-MM')`?**
R: Convierte la fecha a texto con año y mes; se usa para agrupar por mes.

**P: ¿Qué hace `||`?**
R: Concatena texto; en el reporte 3, une nombre y apellido.

**P: ¿Por qué el reporte 1 no resta devoluciones?**
R: Porque cuenta unidades vendidas, no ventas netas; si se quisiera neto, habría que restar `RETURN_DETAILS`. Es una decisión de negocio.

**P: ¿Por qué el reporte 2 ordena por stock?**
R: Para mostrar primero las variantes más críticas (menos stock).

**P: ¿Por qué el reporte 3 muestra empleados inactivos?**
R: Porque el `LEFT JOIN` parte de `EMPLOYEES` y no filtra por `is_active`; el estado se muestra en la columna `activo`. Es útil para el consolidado histórico.

### 15.4 PL/SQL y triggers

**P: ¿Qué diferencia hay entre función y procedimiento?**
R: La función devuelve un valor y se puede usar en SQL; el procedimiento ejecuta acciones y puede modificar datos. En el proyecto, `fn_customer_credit_balance` y `sp_register_adjustment`.

**P: ¿Qué es un trigger?**
R: Bloque PL/SQL que se ejecuta automáticamente ante un evento (`INSERT`, `UPDATE`, `DELETE`) en una tabla o vista.

**P: ¿Qué diferencia hay entre `BEFORE` y `AFTER`?**
R: `BEFORE` se ejecuta antes de escribir la fila; puede validar y modificar `:NEW`; `AFTER` se ejecuta después; no puede modificar `:NEW`; se usa para auditoría.

**P: ¿Qué diferencia hay entre trigger de fila y de sentencia?**
R: El de fila (`FOR EACH ROW`) se ejecuta una vez por fila y tiene `:NEW`/`:OLD`; el de sentencia se ejecuta una vez por sentencia y no los tiene.

**P: ¿Qué es `:NEW`?**
R: La fila nueva que se está insertando o actualizando; en `INSERT`, `:OLD` es `NULL`.

**P: ¿Qué es una tabla mutante?**
R: La tabla que está siendo modificada por la sentencia que disparó el trigger; un trigger de fila no puede consultarla (`ORA-04091`).

**P: ¿Por qué los triggers del proyecto no tienen tabla mutante?**
R: Porque consultan otras tablas (`SALES`, `VARIANTS`, `RETURNS`, `PAYMENTS`), no la misma que modifican.

**P: ¿Qué hace `FOR UPDATE`?**
R: Bloquea las filas seleccionadas hasta el final de la transacción; evita que dos sesiones cambien el mismo stock a la vez.

**P: ¿Por qué el trigger de stock no descuenta en ventas de apartado?**
R: Porque el stock ya se reservó al crear el apartado; descontar otra vez sería doble descuento.

**P: ¿Por qué los triggers se crean después del DML?**
R: Porque el DML trae el stock ya calculado; si el trigger existiera durante la carga, descontaría otra vez.

**P: ¿Qué pasa si desactivo un trigger?**
R: Deja de ejecutarse; la regla deja de cumplirse; los datos existentes no se validan; al reactivarlo no se corrige lo viejo.

**P: ¿Qué pasa si un trigger lanza un error?**
R: La sentencia falla; la fila no se inserta/actualiza; los cambios de esa sentencia se revierten; la transacción sigue abierta.

**P: ¿Qué es `RAISE_APPLICATION_ERROR`?**
R: Lanza un error de usuario con un código entre -20000 y -20999; en el proyecto, `-20001`, `-20002`, `-20003`, `-20010`, `-20020`.

**P: ¿Por qué el procedimiento no hace `COMMIT`?**
R: Porque el llamador debe decidir si guarda o deshace; así el procedimiento se puede usar dentro de una transacción más grande.

### 15.5 Transacciones y concurrencia

**P: ¿Qué es una transacción?**
R: Unidad lógica de trabajo que termina con `COMMIT` o `ROLLBACK`.

**P: ¿Qué hace `COMMIT`?**
R: Confirma los cambios; los hace permanentes y visibles; libera bloqueos.

**P: ¿Qué hace `ROLLBACK`?**
R: Deshace los cambios desde el último `COMMIT`; libera bloqueos.

**P: ¿Qué pasa si no hago `COMMIT`?**
R: Los datos no se guardan; otras sesiones no los ven; al desconectar se revierte.

**P: ¿Qué es ACID?**
R: Atomicidad, consistencia, aislamiento y durabilidad.

**P: ¿Qué pasa si dos usuarios venden la última unidad al mismo tiempo?**
R: Sin `FOR UPDATE`, ambos podrían leer el mismo stock y vender de más; con `FOR UPDATE`, uno espera al otro y el stock se descuenta correctamente.

**P: ¿Qué es un deadlock?**
R: Dos sesiones se bloquean mutuamente; Oracle detecta y termina una con `ORA-00060`.

**P: ¿El DDL se puede revertir con `ROLLBACK`?**
R: No; en Oracle, el DDL hace `COMMIT` implícito. `CREATE`, `ALTER`, `DROP` y `TRUNCATE` no se revierten.

### 15.6 "Qué pasa si..."

**P: ¿Qué pasa si quito una FK?**
R: Se pierde la integridad referencial; se permiten huérfanos; los `DELETE` del padre no se bloquean; los `JOIN` pueden perder filas. La columna sigue existiendo, pero ya no se valida.

**P: ¿Qué pasa si quito un `UNIQUE`?**
R: Se permiten duplicados; en `products.sku`, dos productos con el mismo código; en `variants`, dos variantes idénticas; en `sales.layaway_id`, un apartado con varias ventas.

**P: ¿Qué pasa si quito un `CHECK`?**
R: Se permiten valores inválidos; estados inexistentes, montos negativos, pagos con dos orígenes o ninguno; la aplicación tendría que validar.

**P: ¿Qué pasa si quito un `NOT NULL`?**
R: Se permiten datos incompletos; ventas sin cliente, productos sin SKU, pagos sin monto; los reportes muestran `NULL`.

**P: ¿Qué pasa si cambio `NUMBER(12,2)` por `NUMBER(12)`?**
R: Se pierden los centavos; los precios se redondean; los totales pueden no cuadrar.

**P: ¿Qué pasa si cambio una PK?**
R: Todas las FKs que la referencian deben cambiar; si hay hijos, Oracle impide actualizarla (`ORA-02292`); hay que migrar los datos.

**P: ¿Qué pasa si borro una tabla padre?**
R: Oracle lo bloquea si hay FKs habilitadas (`ORA-02449`); con `CASCADE CONSTRAINTS` se borran las FKs y los hijos quedan sin integridad.

**P: ¿Qué pasa si borro una tabla hija?**
R: Se pierde el detalle; por ejemplo, si borras `SALE_DETAILS`, las ventas quedan sin líneas y los totales no se pueden reconstruir.

**P: ¿Qué pasa si creo los triggers antes del DML?**
R: El trigger de stock descuenta durante la carga y el stock precalculado queda mal; puede fallar por stock insuficiente.

**P: ¿Qué pasa si cambio `BEFORE` por `AFTER`?**
R: El trigger se ejecuta después de insertar; puede actualizar otras tablas, pero no modificar `:NEW`; si falla, la sentencia se revierte. Es menos eficiente para validar.

**P: ¿Qué pasa si quito `FOR EACH ROW`?**
R: Se vuelve de sentencia; `:NEW` no existe; no compila (`ORA-04082`) o no puede validar por fila.

**P: ¿Qué pasa si el trigger consulta la misma tabla?**
R: `ORA-04091` (tabla mutante); se necesita un trigger compuesto o un procedimiento posterior.

**P: ¿Qué pasa si se modifica la cantidad de una línea de venta?**
R: El trigger actual solo cubre `INSERT`; el stock no se ajusta; queda desincronizado. Haría falta un trigger de `UPDATE`/`DELETE`.

**P: ¿Qué pasa si se borra una línea de venta?**
R: El stock no se devuelve; el trigger no cubre `DELETE`; queda desincronizado.

**P: ¿Qué pasa si se devuelve una prenda? ¿Vuelve al stock?**
R: En el modelo, `RETURN_DETAILS` registra la devolución, pero no hay trigger que aumente el stock; el DML trae el stock ya cuadrado. En producción haría falta un trigger o procedimiento.

**P: ¿Qué pasa si se cancela un apartado? ¿Se libera el stock?**
R: No automáticamente; no hay trigger que lo haga; el DML trae el stock ya cuadrado. En producción haría falta lógica adicional.

**P: ¿Qué pasa si se inserta un ajuste directo sin procedimiento?**
R: Se registra el ajuste, pero el stock no se actualiza; el procedimiento es el camino seguro.

**P: ¿Qué pasa si se inserta un pago que supera el total?**
R: Se permite; RN-06 no está totalmente implementada; la aplicación debería validar la suma.

**P: ¿Qué pasa si se redime más crédito del saldo?**
R: Se permite; la función calcula el saldo, pero no bloquea; la aplicación debería validar.

**P: ¿Qué pasa si se solapan dos promociones?**
R: Se permite; RN-08 no está implementada; la aplicación debería validar.

**P: ¿Qué pasa si un producto no tiene variantes?**
R: La FK no lo impide; el MER dice que debería tener al menos una, pero SQL no puede exigir "al menos un hijo" con una FK simple; haría falta un trigger diferido o lógica de aplicación.

**P: ¿Qué pasa si una venta no tiene líneas?**
R: La FK no lo impide; la venta podría existir con total y sin detalle; la aplicación debería validar.

**P: ¿Qué pasa si una devolución no tiene líneas?**
R: Igual; no se puede exigir con FK simple.

### 15.7 Diagramas

**P: ¿Qué significa `#` en el MER?**
R: Es el identificador único de la entidad; equivale a la llave primaria.

**P: ¿Qué significa `*`?**
R: Atributo obligatorio; no puede ser nulo.

**P: ¿Qué significa `U`?**
R: Atributo único; no se repite.

**P: ¿Qué significa `o`?**
R: Atributo opcional; puede ser nulo.

**P: ¿Qué significa una barra en el extremo de una relación?**
R: "Uno"; del otro lado hay una sola ocurrencia.

**P: ¿Qué significa un pie de gallina?**
R: "Muchos"; del otro lado hay muchas ocurrencias.

**P: ¿Qué significa un círculo?**
R: "Cero o uno"; la relación es opcional.

**P: ¿Qué significa un arco?**
R: Relación exclusiva: se cumple una de las dos opciones, no ambas.

**P: ¿Qué es una relación identificadora?**
R: Una relación en la que la llave del padre forma parte de la llave del hijo; por eso las tablas de detalle tienen PK compuesta.

**P: ¿Por qué el MER tiene 23 entidades y el relacional 25 tablas?**
R: Porque las dos relaciones N:M sin atributos (`EMPLOYEE_ROLES` y `PROMOTION_VARIANTS`) se convierten en tablas intermedias.

**P: ¿Qué significa `P`, `U`, `F`, `PF`, `FU` en el relacional?**
R: `P` = PK; `U` = UNIQUE; `F` = FK; `PF` = parte de la PK y además FK; `FU` = FK y además UNIQUE.

**P: ¿Cómo se lee una caja del relacional?**
R: Cada línea es una columna con su tipo; las letras al inicio indican si es PK, FK o UNIQUE; debajo se listan los nombres de las restricciones.

**P: ¿Cómo se transforma una relación 1:N?**
R: Se agrega una FK en el lado N; si es obligatoria, la FK es `NOT NULL`.

**P: ¿Cómo se transforma una relación N:M?**
R: Se crea una tabla intermedia con PK compuesta por las dos FKs.

**P: ¿Cómo se transforma una relación 1:1?**
R: Se agrega una FK en uno de los lados y se le pone `UNIQUE`; en el proyecto, `sales.layaway_id`.

**P: ¿Cómo se transforma una jerarquía?**
R: Una tabla por tipo; el subtipo usa como PK el mismo id del supertipo y una FK compuesta con el discriminador.

### 15.8 Preguntas de otras sustentaciones adaptadas a Target Florida

> Estas preguntas vienen de proyectos con otro dominio (hoteles, apartamentos y reservas). Aquí están traducidas al dominio de Target Florida: personas que son clientes o empleados, ventas, apartados, pagos, devoluciones y crédito de tienda. La idea es que puedas responder lo mismo que preguntaron en esos proyectos, pero con las tablas, triggers y reglas de este.

#### 1. ¿Qué ocurre con los datos cuando una persona es cliente y empleado a la vez?

**P:** En el proyecto original preguntaban qué pasaba si un cliente también era huésped. En Target Florida no existe el rol "huésped"; los roles de una persona son **cliente** o **empleado**. La pregunta adaptada es: ¿qué ocurre si una persona intenta ser cliente y empleado al mismo tiempo?

**R:** En este modelo eso **no puede pasar**, y está bloqueado por tres capas:

1. `PERSONS` es el supertipo y guarda los datos comunes (nombre, apellido, teléfono) una sola vez. Tiene un discriminador `person_type` que solo admite `'C'` (cliente) o `'E'` (empleado).
2. `CUSTOMERS` y `EMPLOYEES` son subtipos. Cada uno tiene `person_type` fijo (`'C'` o `'E'`) con `DEFAULT` y `CHECK`, y una **FK compuesta** hacia `PERSONS(person_id, person_type)`.
3. `PERSONS` tiene `UNIQUE(person_id, person_type)`, que es lo que permite que las FKs compuestas existan.

**Qué pasa si lo intentas:**

- Insertas la persona 1 como cliente: `PERSONS(1, ..., 'C')` y `CUSTOMERS(1, 'C', 'Y')`. Correcto.
- Intentas insertar `EMPLOYEES(1, 'E', ...)`: la FK compuesta busca `(1, 'E')` en `PERSONS`, pero solo existe `(1, 'C')`; falla con `ORA-02291` (parent key not found).
- Si intentas insertar `EMPLOYEES(1, 'C', ...)` para "hacerla pasar", el `CHECK employees_person_type_ck` falla con `ORA-02290`.
- Si intentas cambiar `PERSONS.person_type` de `'C'` a `'E'`, la FK de `CUSTOMERS` queda huérfana y Oracle bloquea la actualización con `ORA-02292` (child record found).

**Qué pasa con los datos:** no se duplican. El nombre y el teléfono viven una sola vez en `PERSONS`; el subtipo solo agrega el id, el tipo y los atributos propios (`is_active` para cliente, `hire_date` e `is_active` para empleado). Eso es precisamente la ventaja del supertipo/subtipo.

**Si el negocio necesitara que una persona fuera ambas cosas:** habría que rediseñar la jerarquía. Opciones: quitar la exclusividad y permitir dos filas de subtipo para el mismo id (con un `person_type` compuesto o un rol), o modelar los roles con una tabla `PERSON_ROLES`. Hoy la exclusividad es una decisión de diseño y está garantizada por la base.

#### 2. ¿Qué ocurre si un pago es anulado o rechazado?

**P:** ¿Qué pasa si un pago con Sistecrédito, transferencia o efectivo se rechaza o se anula después de registrado?

**R:** El esquema actual **no tiene estado de pago**. `PAYMENTS` solo guarda `amount`, `payment_date`, `payment_method_id`, `sale_id` y `layaway_id`. Un pago, una vez insertado, es un hecho contable. Esto tiene varias consecuencias:

- **Pago rechazado:** si el proveedor rechaza el pago (por ejemplo, Sistecrédito), lo correcto es **no insertarlo**. La validación debe hacerla la aplicación antes del `INSERT`. Si se insertó por error, hay que borrarlo o compensarlo; la base no lo marca como rechazado.
- **Pago anulado:** si el pago ya estaba aprobado y luego se anula, el esquema no tiene una fila de reverso ni un estado `ANULADO`. Borrar la fila es posible, pero se pierde la trazabilidad y puede romper referencias:
  - Si el pago es una **redención de crédito**, existe una fila en `STORE_CREDIT_MOVEMENTS` con `payment_id`; el `UNIQUE(payment_id)` impide que un pago tenga dos redenciones. Para borrar el pago habría que borrar primero el movimiento, y el saldo del cliente cambiaría.
  - Si el pago pertenece a un apartado, borrarlo puede hacer que el apartado ya no alcance el total y quede en un estado inconsistente.
  - Los reportes que usan `SALES.total` no cambian, pero la conciliación de caja y la suma de pagos sí.
- **Qué se debería agregar en producción:** una columna `status` en `PAYMENTS` (`PENDIENTE`, `APROBADO`, `RECHAZADO`, `ANULADO`), una tabla o fila de reverso, y validaciones que solo cuenten pagos aprobados. También habría que decidir si una redención anulada se revierte con un movimiento de tipo `AJUSTE`; hoy el `CHECK scm_type_arc_ck` solo permite `ABONO` desde una devolución y `REDENCION` desde un pago, así que un ajuste manual no se puede representar sin cambiar el modelo.
- **Efecto en las reglas:** RN-06 (suma de pagos ≤ total) se vuelve más delicada: si hay pagos rechazados o anulados, la suma debe excluirlos. Hoy, como no hay estado, todos los pagos cuentan.

**Respuesta corta para la sustentación:** "El modelo actual no soporta anulación ni rechazo; un pago rechazado no debe insertarse y una anulación requeriría estado, reverso y auditoría. Es una brecha de la entrega, no una funcionalidad implementada."

#### 3. ¿Cuándo se activa el trigger del historial de estados?

**P:** ¿Cuándo se dispara el trigger que guarda el historial de estados de un apartado o de un encargo?

**R:** En este proyecto **no existe ese trigger ni esa tabla de historial**. `LAYAWAYS.status` y `SPECIAL_ORDERS.status` guardan únicamente el estado actual. Cambiar el estado es un `UPDATE` normal y no queda registro de quién lo cambió, cuándo ni por qué.

Los triggers que sí existen son otros dos:

| Evento | Trigger | ¿Se activa? |
|---|---|---|
| `INSERT` o `UPDATE` en `STORE_CREDIT_MOVEMENTS` | `trg_scm_customer_check` | Sí |
| `INSERT` en `SALE_DETAILS` | `trg_sale_details_stock` | Sí |
| `INSERT` en `LAYAWAYS` | Ninguno | No |
| `UPDATE LAYAWAYS.status` | Ninguno | No |
| `INSERT` en `PAYMENTS` | Ninguno | No |
| `INSERT` en `RETURNS` | Ninguno | No |
| `UPDATE SPECIAL_ORDERS.status` | Ninguno | No |

**Si se quisiera implementar un historial de estados**, el trigger se dispararía:

- `AFTER INSERT ON LAYAWAYS`, para registrar el estado inicial (`VIGENTE`).
- `AFTER UPDATE OF status ON LAYAWAYS`, para registrar el cambio cuando `:OLD.status <> :NEW.status`.
- Lo mismo para `SPECIAL_ORDERS` (`SOLICITADO`, `EN_GESTION`, `RECIBIDO`, `ENTREGADO`, `CANCELADO`).

Se usaría `AFTER` porque el cambio ya ocurrió y solo se está auditando; `FOR EACH ROW` porque se necesita `:OLD` y `:NEW`; y una tabla de historial con `layaway_id`, `old_status`, `new_status`, `changed_at`, `employee_id` y `reason`. En la sección 15.8, pregunta 5, hay un ejemplo.

#### 4. ¿Qué hace cada uno de los triggers?

**R:** En el script hay exactamente **dos triggers**:

| Trigger | Evento | Qué hace | Error que lanza |
|---|---|---|---|
| `trg_scm_customer_check` | `BEFORE INSERT OR UPDATE` en `STORE_CREDIT_MOVEMENTS`, por fila | Verifica que el cliente del movimiento de crédito sea el mismo de la devolución (si es `ABONO`) o del pago (si es `REDENCION`) | `ORA-20010` |
| `trg_sale_details_stock` | `BEFORE INSERT` en `SALE_DETAILS`, por fila | Verifica stock suficiente y lo descuenta; si la venta viene de un apartado, no descuenta | `ORA-20020` |

**`trg_scm_customer_check` en una frase:** es el guardia que impide que le abonen crédito a un cliente que no es el dueño de la devolución o del pago. No valida montos, no valida saldo y no valida que el tipo de movimiento corresponda al origen (eso lo hace el `CHECK scm_type_arc_ck`).

**`trg_sale_details_stock` en una frase:** es el guardia que impide vender más unidades de las que hay y descuenta el stock en la misma sentencia. Solo cubre `INSERT` en `SALE_DETAILS`; no cubre `UPDATE`, `DELETE`, apartados ni devoluciones.

**Lo que ningún trigger hace:** validar la suma de pagos contra el total (RN-06), validar el saldo de crédito antes de redimir (RN-07), validar que un empleado esté activo al vender (RN-04), validar promociones vigentes (RN-08), ni mantener `SALES.total`. Esas reglas quedan en la aplicación o son brechas reconocidas.

#### 5. ¿Cómo queda el historial de un apartado nuevo?

**P:** En el proyecto original preguntaban por el historial de un apartamento nuevo. Aquí el equivalente es un **apartado nuevo** (`LAYAWAYS`).

**R:** Hoy un apartado nuevo **no tiene historial**. Lo que queda es:

1. Una fila en `LAYAWAYS`: `layaway_id`, `created_date`, `due_date`, `status` (por `DEFAULT 'VIGENTE'`), `customer_id`, `employee_id`.
2. Una o varias filas en `LAYAWAY_DETAILS`: `layaway_id`, `variant_id`, `quantity`, `unit_price`.
3. Si el cliente paga el adelanto, una o varias filas en `PAYMENTS` con `layaway_id` (y `sale_id` nulo).

Ejemplo con el apartado 5 de las pruebas:

```sql
INSERT INTO layaways (layaway_id, created_date, due_date, status, customer_id, employee_id)
VALUES (5, SYSDATE, SYSDATE + 30, 'VIGENTE', 1, 11);
```

En ese momento el "historial" es solo esa fila con estado `VIGENTE`. Si luego se completa, se hace `UPDATE LAYAWAYS SET status = 'COMPLETADO'` y se inserta la venta con `layaway_id`; si se cancela o vence, se hace `UPDATE` a `CANCELADO` o `VENCIDO`. **No queda rastro de la transición.**

**Si se agregara una tabla de historial**, el apartado nuevo tendría una primera fila con `old_status = NULL` y `new_status = 'VIGENTE'`, y cada cambio agregaría otra fila. Un diseño didáctico sería:

```sql
CREATE TABLE layaway_status_history (
    history_id  NUMBER(10) PRIMARY KEY,
    layaway_id  NUMBER(10) NOT NULL,
    old_status  VARCHAR2(10),
    new_status  VARCHAR2(10) NOT NULL,
    changed_at  DATE NOT NULL,
    employee_id NUMBER(10),
    reason      VARCHAR2(200),
    CONSTRAINT layaway_hist_layaways_fk FOREIGN KEY (layaway_id) REFERENCES layaways(layaway_id),
    CONSTRAINT layaway_hist_employees_fk FOREIGN KEY (employee_id) REFERENCES employees(employee_id),
    CONSTRAINT layaway_hist_status_ck CHECK (new_status IN ('VIGENTE', 'COMPLETADO', 'VENCIDO', 'CANCELADO'))
);

CREATE SEQUENCE layaway_hist_seq START WITH 1 INCREMENT BY 1;
```

Y el trigger:

```sql
CREATE OR REPLACE TRIGGER trg_layaway_status_history
AFTER INSERT OR UPDATE OF status ON layaways
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO layaway_status_history
            (history_id, layaway_id, old_status, new_status, changed_at, employee_id, reason)
        VALUES
            (layaway_hist_seq.NEXTVAL, :NEW.layaway_id, NULL, :NEW.status, SYSDATE, :NEW.employee_id, 'Creación del apartado');
    ELSIF UPDATING AND :OLD.status <> :NEW.status THEN
        INSERT INTO layaway_status_history
            (history_id, layaway_id, old_status, new_status, changed_at, employee_id, reason)
        VALUES
            (layaway_hist_seq.NEXTVAL, :NEW.layaway_id, :OLD.status, :NEW.status, SYSDATE, :NEW.employee_id, NULL);
    END IF;
END;
/
```

Ese trigger **no está en el proyecto**; es la respuesta a "cómo se haría". Para `SPECIAL_ORDERS` sería análogo.

#### 6. ¿Para qué sirve el historial de estados?

**R:** Sirve para responder preguntas que el estado actual no puede responder:

- **Auditoría y trazabilidad:** quién cambió el estado, cuándo y por qué. Sin historial, un apartado `CANCELADO` no dice si lo canceló el cliente, el empleado o el sistema por vencimiento.
- **Métricas de operación:** cuánto tiempo estuvo un apartado en `VIGENTE` antes de completarse, cuántos se vencen, cuánto tarda un encargo en pasar de `SOLICITADO` a `ENTREGADO`.
- **Resolución de disputas:** un cliente reclama que su apartado se canceló sin aviso; el historial muestra la fecha y el responsable.
- **Automatización:** un proceso puede vencer apartados cuando `due_date` pasa; el historial permite verificar que el proceso actuó y cuándo.
- **Depuración:** si un estado quedó mal, se puede reconstruir la secuencia de cambios.

**En el proyecto actual:** el estado actual es suficiente para operar (saber si un apartado está vigente), pero **no** para auditar ni para analizar tiempos. Si la profesora pregunta "¿para qué sirve?", la respuesta correcta es: "para auditoría, trazabilidad y métricas; en esta entrega no está implementado, solo se guarda el estado actual".

#### 7. ¿Qué tablas intervienen en recibir un pago o en una devolución? ¿Se activan triggers?

**P:** ¿Qué tablas se tocan cuando se recibe un pago? ¿Y en una devolución? ¿Se dispara algún trigger?

**R:**

**En un pago:**

- `PAYMENTS`: la fila del pago (`amount`, `payment_date`, `payment_method_id`, `sale_id` o `layaway_id`).
- `PAYMENT_METHODS`: el método usado (efectivo, transferencia, Sistecrédito, crédito de tienda).
- `SALES` **o** `LAYAWAYS`: el pago pertenece a una venta o a un apartado, nunca a ambos (arco exclusivo `payments_arc_ck`).
- `CUSTOMERS`: el cliente se alcanza a través de la venta o del apartado.
- `STORE_CREDIT_MOVEMENTS`: solo si el pago es con `CREDITO_TIENDA`; se inserta una `REDENCION` con `payment_id`.
- Si la venta viene de un apartado, también intervienen `LAYAWAYS` y `SALES.layaway_id`.

**Triggers en un pago:**

- Insertar solo `PAYMENTS` **no dispara ningún trigger**.
- Si además insertas la `REDENCION` en `STORE_CREDIT_MOVEMENTS`, se dispara `trg_scm_customer_check` y valida que el cliente del movimiento sea el del pago.
- `trg_sale_details_stock` **no** se dispara: ese trigger es de `SALE_DETAILS`, no de `PAYMENTS`.
- No hay trigger que valide la suma de pagos contra el total.

**En una devolución:**

- `RETURNS`: la devolución (`return_date`, `resolution_type`, `sale_id`).
- `RETURN_DETAILS`: las variantes devueltas (`return_id`, `variant_id`, `sale_id`, `quantity`).
- `SALES` y `SALE_DETAILS`: la venta original y la línea vendida; la FK compuesta `(sale_id, variant_id)` garantiza que la variante se vendió en esa venta.
- `VARIANTS`: la variante devuelta (a través de las FKs).
- `CUSTOMERS`: el cliente de la venta.
- `STORE_CREDIT_MOVEMENTS`: si la resolución es `CREDITO`, se inserta un `ABONO` con `return_id`.
- Si la resolución es `CAMBIO`, se puede registrar una nueva venta, pero el modelo no la enlaza formalmente con la devolución.

**Triggers en una devolución:**

- Insertar `RETURNS` o `RETURN_DETAILS` **no dispara** `trg_sale_details_stock`, porque no se inserta en `SALE_DETAILS`.
- Si se inserta el `ABONO` en `STORE_CREDIT_MOVEMENTS`, se dispara `trg_scm_customer_check`.
- **No hay trigger que devuelva la prenda al stock.** `RETURN_DETAILS` no actualiza `VARIANTS.stock`; el DML trae el stock ya cuadrado.
- **No hay trigger que valide que la cantidad devuelta sea menor o igual a la vendida.** La FK solo garantiza que la variante existe en la venta, no la cantidad.
- **No hay trigger que valide el saldo de crédito** antes de redimir; la función lo calcula, pero no bloquea.

#### 8. ¿Hay alguna validación que impida pagos por encima del valor de la reserva?

**P:** En el proyecto original hablaban de reservas. Aquí el equivalente es el valor de una **venta** (`SALES.total`) o de un **apartado** (suma de `LAYAWAY_DETAILS.quantity * unit_price`).

**R:** **No.** La base actual no impide que los pagos superen el total:

- `payments_amount_ck` solo exige `amount > 0`.
- `payments_arc_ck` solo exige que el pago sea de una venta o de un apartado, no de ambos.
- No hay `CHECK`, trigger ni procedimiento que sume los pagos y los compare con el total.
- RN-06 dice que la suma de pagos no puede superar el total, pero **esa parte de la regla no está implementada**; queda en la aplicación.

**Para detectar pagos en exceso hoy** se pueden usar consultas como estas:

```sql
-- Ventas: total almacenado vs suma de pagos
SELECT s.sale_id, s.total, SUM(p.amount) AS pagado
FROM sales s
JOIN payments p ON p.sale_id = s.sale_id
GROUP BY s.sale_id, s.total
HAVING SUM(p.amount) > s.total;

-- Apartados: total calculado desde el detalle vs suma de pagos
WITH total_apartado AS (
    SELECT layaway_id, SUM(quantity * unit_price) AS total
    FROM layaway_details
    GROUP BY layaway_id
),
total_pagado AS (
    SELECT layaway_id, SUM(amount) AS pagado
    FROM payments
    WHERE layaway_id IS NOT NULL
    GROUP BY layaway_id
)
SELECT l.layaway_id,
       NVL(t.total, 0) AS total_apartado,
       NVL(p.pagado, 0) AS pagado
FROM layaways l
LEFT JOIN total_apartado t ON t.layaway_id = l.layaway_id
LEFT JOIN total_pagado p ON p.layaway_id = l.layaway_id
WHERE NVL(p.pagado, 0) > NVL(t.total, 0);
```

**Por qué no se puede con un `CHECK`:** un `CHECK` es una restricción de fila; no puede consultar otras filas ni agregar. Para comparar la suma de pagos con el total hace falta un trigger, un procedimiento o lógica de aplicación.

**Matiz importante:** `SALES.total` es un valor almacenado; `LAYAWAYS` no tiene columna `total`, así que el total del apartado se calcula sumando su detalle. Si se agrega un pago a una venta que viene de un apartado, hay que decidir si los pagos hechos al apartado cuentan para la venta; el modelo actual los deja separados.

#### 9. ¿Cómo se incluiría esa validación?

**R:** Hay dos caminos correctos y un camino incorrecto.

**Camino incorrecto:** un trigger de fila `BEFORE INSERT ON PAYMENTS` que haga `SELECT SUM(amount) FROM PAYMENTS ...`. Eso produce `ORA-04091` (tabla mutante): un trigger de fila no puede consultar la misma tabla que está modificando.

**Camino recomendado: procedimiento almacenado.** El procedimiento bloquea la fila padre, calcula el total, suma los pagos existentes y recién ahí inserta:

```sql
CREATE OR REPLACE PROCEDURE sp_register_payment(
    p_payment_id        IN NUMBER,
    p_amount            IN NUMBER,
    p_payment_method_id IN NUMBER,
    p_sale_id           IN NUMBER,
    p_layaway_id        IN NUMBER
) IS
    v_total  NUMBER(12,2);
    v_paid   NUMBER(12,2);
    v_lock   NUMBER(10);
BEGIN
    IF (p_sale_id IS NULL AND p_layaway_id IS NULL)
       OR (p_sale_id IS NOT NULL AND p_layaway_id IS NOT NULL) THEN
        RAISE_APPLICATION_ERROR(-20030, 'El pago debe ser de una venta o de un apartado, no de ambos');
    END IF;

    IF p_sale_id IS NOT NULL THEN
        SELECT total INTO v_total FROM sales WHERE sale_id = p_sale_id FOR UPDATE;
        SELECT NVL(SUM(amount), 0) INTO v_paid FROM payments WHERE sale_id = p_sale_id;
    ELSE
        SELECT layaway_id INTO v_lock FROM layaways WHERE layaway_id = p_layaway_id FOR UPDATE;
        SELECT NVL(SUM(quantity * unit_price), 0) INTO v_total FROM layaway_details WHERE layaway_id = p_layaway_id;
        SELECT NVL(SUM(amount), 0) INTO v_paid FROM payments WHERE layaway_id = p_layaway_id;
    END IF;

    IF v_paid + p_amount > v_total THEN
        RAISE_APPLICATION_ERROR(-20031, 'El pago excede el total de la transacción');
    END IF;

    INSERT INTO payments (payment_id, amount, payment_date, payment_method_id, sale_id, layaway_id)
    VALUES (p_payment_id, p_amount, SYSDATE, p_payment_method_id, p_sale_id, p_layaway_id);
END;
/
```

El `FOR UPDATE` es clave: si dos cajeros intentan registrar pagos al mismo tiempo para la misma venta o apartado, el segundo espera a que el primero termine; así la suma no se calcula sobre datos viejos. En producción, el `payment_id` saldría de una secuencia.

**Camino alternativo: trigger compuesto.** Si se quiere que la validación aplique incluso a inserciones directas (no solo a las que pasan por el procedimiento), se puede usar un trigger compuesto, que evita la tabla mutante:

```sql
CREATE OR REPLACE TRIGGER trg_payments_total
FOR INSERT OR UPDATE OF amount, sale_id, layaway_id ON payments
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF NUMBER;
    v_sales    t_ids;
    v_layaways t_ids;

    BEFORE STATEMENT IS
    BEGIN
        v_sales    := t_ids();
        v_layaways := t_ids();
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
    BEGIN
        IF :NEW.sale_id IS NOT NULL THEN
            v_sales.EXTEND;
            v_sales(v_sales.COUNT) := :NEW.sale_id;
        END IF;
        IF :NEW.layaway_id IS NOT NULL THEN
            v_layaways.EXTEND;
            v_layaways(v_layaways.COUNT) := :NEW.layaway_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_total NUMBER(12,2);
        v_paid  NUMBER(12,2);
    BEGIN
        FOR i IN 1 .. v_sales.COUNT LOOP
            SELECT total INTO v_total FROM sales WHERE sale_id = v_sales(i);
            SELECT NVL(SUM(amount), 0) INTO v_paid FROM payments WHERE sale_id = v_sales(i);
            IF v_paid > v_total THEN
                RAISE_APPLICATION_ERROR(-20030, 'Los pagos de la venta ' || v_sales(i) || ' exceden el total');
            END IF;
        END LOOP;

        FOR i IN 1 .. v_layaways.COUNT LOOP
            SELECT NVL(SUM(quantity * unit_price), 0) INTO v_total FROM layaway_details WHERE layaway_id = v_layaways(i);
            SELECT NVL(SUM(amount), 0) INTO v_paid FROM payments WHERE layaway_id = v_layaways(i);
            IF v_paid > v_total THEN
                RAISE_APPLICATION_ERROR(-20031, 'Los pagos del apartado ' || v_layaways(i) || ' exceden el total');
            END IF;
        END LOOP;
    END AFTER STATEMENT;
END;
/
```

**Advertencia de concurrencia:** el trigger compuesto valida al final de la sentencia, pero dos sesiones concurrentes podrían insertar pagos a la vez y ambas pasar la validación antes de hacer `COMMIT`. Para cerrar esa ventana, el trigger debería bloquear la fila padre (`SELECT ... FOR UPDATE`) o la validación debe hacerse en el procedimiento con `FOR UPDATE`. La opción más robusta es el procedimiento; el trigger compuesto sirve como defensa adicional.

**Otras consideraciones:**

- Si se agrega estado a los pagos, la suma debe filtrar solo los aprobados.
- Si se permite anular pagos, hay que decidir si se borra la fila o se inserta un reverso; el trigger debe considerar el reverso.
- Si el pago es una redención de crédito, el procedimiento también debería validar el saldo con `fn_customer_credit_balance` e insertar el movimiento en la misma transacción.

#### 10. ¿Si el proceso fue MER → MR → DDL, por qué las tablas están en plural y las entidades del MER en singular?

**P:** En el proyecto original preguntaban por qué las entidades del MER estaban en plural. En este proyecto el MER usa entidades en **singular** (`PERSON`, `CUSTOMER`, `SALE`, `VARIANT`) y el modelo relacional/DDL usa tablas en **plural** (`PERSONS`, `CUSTOMERS`, `SALES`, `VARIANTS`). La pregunta adaptada es: ¿por qué ese cambio?

**R:** Porque son dos niveles distintos y cada uno sigue una convención:

- **MER (modelo conceptual):** una entidad representa un **tipo** o concepto, y se nombra en singular: `PERSON` es "una persona", `SALE` es "una venta". Es una convención de modelado, no una regla de SQL.
- **Modelo relacional/DDL (implementación):** una tabla representa un **conjunto de filas**, y se nombra en plural: `PERSONS` contiene muchas personas, `SALES` contiene muchas ventas. Es la convención que adoptó el equipo y que quedó registrada en el README (sección 7.1: "Todas las tablas se renombraron en plural").
- **Transformación:** el paso MER → MR no exige conservar el nombre. Una entidad se convierte en tabla; una relación 1:N en FK; una N:M en tabla intermedia; un atributo en columna. El nombre puede cambiar por convención.
- **Oracle:** los identificadores no distinguen mayúsculas/minúsculas si no se usan comillas; `PERSONS`, `persons` y `Persons` son lo mismo. El equipo usa mayúsculas en la documentación y minúsculas en el DDL, pero es el mismo objeto.
- **Constraints:** los nombres siguen el patrón `tabla_columna_pk`, `tabla_tablareferenciada_fk`, etc. Por eso `persons_pk`, `products_categories_fk`; la FK usa el nombre de la PK referenciada (`variant_id`), no el nombre de la tabla.
- **Si en otro MER las entidades están en plural:** no es un error de modelo, es otra convención. Lo que sí conviene es ser consistente: en este proyecto se eligió singular para las entidades del MER y plural para las tablas. Lo importante es que cada entidad se mapee a una tabla y que las relaciones se transformen correctamente.

**Respuesta corta:** "El MER nombra tipos en singular; las tablas nombran conjuntos en plural. Es una convención de nomenclatura; el proceso de transformación no obliga a mantener el mismo nombre."

#### 11. ¿Qué hace cada trigger y cómo funciona? (explicación a fondo)

**P:** ¿Qué hace exactamente un trigger como `trg_sale_details_stock` o `trg_scm_customer_check` y cómo funciona por dentro?

**R:** Aquí va el detalle de los dos, con pseudocódigo, ejemplo y casos límite.

**Trigger `trg_sale_details_stock` (líneas 89–115):**

```sql
CREATE OR REPLACE TRIGGER trg_sale_details_stock
BEFORE INSERT ON sale_details
FOR EACH ROW
DECLARE
    v_stock variants.stock%TYPE;
    v_layaway_id sales.layaway_id%TYPE;
BEGIN
    SELECT layaway_id INTO v_layaway_id FROM sales WHERE sale_id = :NEW.sale_id;

    IF v_layaway_id IS NULL THEN
        SELECT stock INTO v_stock FROM variants WHERE variant_id = :NEW.variant_id FOR UPDATE;

        IF v_stock < :NEW.quantity THEN
            RAISE_APPLICATION_ERROR(-20020, 'Stock insuficiente: ...');
        END IF;

        UPDATE variants SET stock = stock - :NEW.quantity WHERE variant_id = :NEW.variant_id;
    END IF;
END;
/
```

**Paso a paso:**

1. Se dispara **antes** de insertar cada fila en `SALE_DETAILS`, una vez por fila (`FOR EACH ROW`).
2. `:NEW.sale_id` y `:NEW.variant_id` son los valores de la línea que se está insertando.
3. Busca el `layaway_id` de la venta. Si la venta no existe, el `SELECT INTO` lanza `NO_DATA_FOUND` (`ORA-01403`); la FK también fallaría, pero el trigger se ejecuta antes.
4. Si `layaway_id` es `NULL`, es una venta normal: bloquea la fila de la variante con `FOR UPDATE`, lee el stock y compara.
5. Si el stock es menor que la cantidad, lanza `ORA-20020` y la fila no se inserta.
6. Si hay stock, actualiza `VARIANTS.stock` restando la cantidad. El `UPDATE` ocurre en la misma transacción que el `INSERT`; si algo falla después, se revierte todo.
7. Si `layaway_id` no es `NULL`, la venta viene de un apartado y el trigger **no descuenta**. Supone que el stock ya se reservó al crear el apartado.

**Ejemplo de las pruebas:** la variante 6 tiene 11 unidades; se inserta una línea con cantidad 2 y el stock baja a 9. Luego se intenta vender 5 unidades de la variante 2, que tiene 2; el trigger lanza `ORA-20020`.

**Casos límite y brechas:**

- **Solo cubre `INSERT`.** Si se actualiza la cantidad de una línea o se borra, el stock no se ajusta.
- **No cubre apartados.** `LAYAWAY_DETAILS` no tiene trigger; el stock no se descuenta al reservar. El trigger de ventas supone una reserva que la base no hace.
- **No cubre devoluciones.** `RETURN_DETAILS` no aumenta el stock.
- **No cubre cancelaciones ni vencimientos de apartados.** No hay liberación de stock.
- **La condición `layaway_id IS NULL` es una suposición.** Si el apartado se creó sin descontar stock, la venta de ese apartado tampoco lo descuenta y el stock queda inflado.
- **Concurrencia:** `FOR UPDATE` serializa a dos cajeros que venden la misma variante; el segundo espera y ve el stock actualizado. Sin `FOR UPDATE`, ambos podrían leer el mismo stock y vender de más.
- **Tabla mutante:** el trigger consulta `SALES` y `VARIANTS`, no `SALE_DETAILS`; por eso no hay `ORA-04091`.
- **Error:** si el trigger falla, la sentencia `INSERT` falla, la fila no se inserta y el `UPDATE` de stock se revierte; la transacción sigue abierta.

**Trigger `trg_scm_customer_check` (líneas 59–87):**

```sql
CREATE OR REPLACE TRIGGER trg_scm_customer_check
BEFORE INSERT OR UPDATE ON store_credit_movements
FOR EACH ROW
DECLARE
    v_customer_id customers.customer_id%TYPE;
BEGIN
    IF :NEW.return_id IS NOT NULL THEN
        SELECT sales.customer_id INTO v_customer_id
        FROM returns
        JOIN sales ON sales.sale_id = returns.sale_id
        WHERE returns.return_id = :NEW.return_id;
    ELSIF :NEW.payment_id IS NOT NULL THEN
        SELECT NVL(sales.customer_id, layaways.customer_id) INTO v_customer_id
        FROM payments
        LEFT JOIN sales ON sales.sale_id = payments.sale_id
        LEFT JOIN layaways ON layaways.layaway_id = payments.layaway_id
        WHERE payments.payment_id = :NEW.payment_id;
    END IF;

    IF v_customer_id IS NOT NULL AND v_customer_id <> :NEW.customer_id THEN
        RAISE_APPLICATION_ERROR(-20010, 'El cliente del movimiento no coincide...');
    END IF;
END;
/
```

**Paso a paso:**

1. Se dispara antes de insertar o actualizar un movimiento de crédito, por fila.
2. Si el movimiento tiene `return_id`, es un `ABONO`: busca el cliente de la venta original de la devolución.
3. Si tiene `payment_id`, es una `REDENCION`: busca el cliente del pago, que puede ser de una venta o de un apartado. El `NVL(sales.customer_id, layaways.customer_id)` resuelve el arco: si es venta, usa el cliente de la venta; si es apartado, el del apartado.
4. Si encontró un cliente y no coincide con `:NEW.customer_id`, lanza `ORA-20010`.
5. Si no encontró cliente (`v_customer_id IS NULL`), deja pasar; el `CHECK scm_type_arc_ck` y las FKs se encargan de que el movimiento tenga un origen válido.

**Ejemplo de las pruebas:** el pago 33 es del cliente 1. Se intenta registrar una `REDENCION` a nombre del cliente 2: el trigger la rechaza con `ORA-20010`. A nombre del cliente 1: la acepta y el saldo baja de 50.000 a 30.000.

**Casos límite y brechas:**

- **No valida el saldo.** Se puede redimir más crédito del disponible; la función calcula, pero no bloquea.
- **No valida el monto.** El `CHECK amount > 0` sí, pero no que el monto coincida con el pago o la devolución.
- **No valida que un `ABONO` corresponda a una devolución con `resolution_type = 'CREDITO'`.** Eso lo podría validar la aplicación.
- **No evita dos movimientos para el mismo pago o devolución.** Eso lo hacen los `UNIQUE(return_id)` y `UNIQUE(payment_id)`.
- **Si el `return_id` o el `payment_id` no existen,** el `SELECT INTO` lanza `NO_DATA_FOUND`; la FK también fallaría.
- **Tabla mutante:** consulta `RETURNS`, `SALES`, `PAYMENTS` y `LAYAWAYS`, no `STORE_CREDIT_MOVEMENTS`; por eso no hay `ORA-04091`.

#### 12. ¿Por qué guardar `sales.total` (total revenue) en lugar de calcularlo cuando se necesite?

**P:** ¿Por qué almacenar un valor calculado como `SALES.total` si se puede obtener sumando `SALE_DETAILS`?

**R:** Por eficiencia y por practicidad, a cambio de asumir el riesgo de desactualización.

**Razones a favor de almacenarlo:**

- **Rendimiento:** el reporte 3, la validación de pagos y el cálculo de comisiones leen una sola fila en lugar de agregar todas las líneas de todas las ventas. Con muchas ventas, `SUM` + `GROUP BY` en cada consulta es más costoso. El reporte 1 sí necesita las líneas porque agrupa por producto.
- **Valor canónico:** existe un número único contra el cual comparar los pagos y detectar inconsistencias. Si solo se calcula al vuelo, cada consulta podría usar un criterio distinto.
- **Simplicidad para la aplicación:** al registrar una venta, el total queda disponible sin tener que reconstruir el detalle; la aplicación puede validar pagos contra `SALES.total`.
- **Historial:** `applied_price` ya guarda el precio histórico de cada línea, así que el total se puede reconstruir; almacenarlo no reemplaza ese historial, pero sí lo resume.

**Razones en contra:**

- **Puede quedar desactualizado** si se inserta, actualiza o borra una línea y nadie recalcula el total. Hoy no hay trigger que lo haga.
- **Es redundancia:** el mismo dato está en `SALE_DETAILS` (como suma) y en `SALES.total`. Hay que definir cuál es la fuente de verdad.
- **Requiere mantenimiento:** trigger, procedimiento o proceso periódico. Si se olvida, los reportes y las comisiones quedan mal.

**¿Viola 3FN?** No en el sentido formal: `total` depende del conjunto de líneas, no de otro atributo no clave de la misma fila. Es una **redundancia controlada** por eficiencia. Si `total` se calculara como `subtotal + impuesto` y ambos estuvieran en la misma fila, entonces sí habría una dependencia transitiva `sale_id → subtotal → total` y sería un problema de normalización.

**Alternativas:**

- Calcular con `SUM` cada vez: siempre correcto, más lento.
- Una vista `v_sale_totals`: no almacena, siempre correcto, puede ser más lento.
- Una vista materializada: rápido para leer, pero hay que refrescarla.
- Un trigger o procedimiento que mantenga `SALES.total`: rápido para leer, más complejo de mantener.
- Una columna virtual: Oracle no permite que una columna virtual agregue filas de otra tabla, así que no sirve para este caso.

**En el proyecto:** `SALES.total` se almacena y el DML lo deja cuadrado, pero **no hay trigger que lo mantenga**. `VARIANTS.stock` es el mismo caso: se almacena para que RN-02 y el reporte 2 sean eficientes, y el trigger de ventas lo mantiene solo para ventas nuevas.

#### 13. ¿Cómo se garantiza que el total revenue esté actualizado?

**P:** Si `SALES.total` se guarda, ¿qué garantiza que siempre coincida con la suma de `SALE_DETAILS`?

**R:** En la entrega actual, **nada lo garantiza automáticamente**. El DML inserta totales consistentes y el trigger de stock no toca `SALES.total`; si alguien inserta, actualiza o borra una línea, el total puede quedar viejo. Hay varias formas de garantizarlo:

**Opción 1: trigger incremental en `SALE_DETAILS`.** Un trigger de fila que sume o reste el valor de la línea al total de la venta. No consulta `SALE_DETAILS` (solo actualiza `SALES`), así que no hay tabla mutante:

```sql
CREATE OR REPLACE TRIGGER trg_sale_details_total
AFTER INSERT OR UPDATE OR DELETE ON sale_details
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        UPDATE sales
        SET total = total + :NEW.quantity * :NEW.applied_price
        WHERE sale_id = :NEW.sale_id;
    ELSIF DELETING THEN
        UPDATE sales
        SET total = total - :OLD.quantity * :OLD.applied_price
        WHERE sale_id = :OLD.sale_id;
    ELSIF UPDATING THEN
        IF :OLD.sale_id = :NEW.sale_id THEN
            UPDATE sales
            SET total = total - :OLD.quantity * :OLD.applied_price
                        + :NEW.quantity * :NEW.applied_price
            WHERE sale_id = :NEW.sale_id;
        ELSE
            UPDATE sales
            SET total = total - :OLD.quantity * :OLD.applied_price
            WHERE sale_id = :OLD.sale_id;

            UPDATE sales
            SET total = total + :NEW.quantity * :NEW.applied_price
            WHERE sale_id = :NEW.sale_id;
        END IF;
    END IF;
END;
/
```

**Ojo con la convención:** este trigger supone que `SALES.total` empieza en 0 y se va acumulando con las líneas. Si la venta se inserta con el total final y además se insertan las líneas, se contaría dos veces. Además, si el trigger se creara antes del DML, la carga de prueba duplicaría los totales que el DML ya trae calculados; por eso se crearía después, igual que el trigger de stock. Hay que elegir una de estas dos convenciones:

- Insertar la venta con `total = 0` (habría que cambiar el `CHECK total > 0` a `>= 0`) y dejar que el trigger lo construya.
- Insertar la venta con el total final y usar un trigger que **recalcule desde cero** después de cada cambio, no que sume incrementalmente.

**Opción 2: trigger compuesto que recalcule desde cero.** Después de la sentencia, recalcula el total de las ventas afectadas:

```sql
CREATE OR REPLACE TRIGGER trg_sale_details_total_recalc
FOR INSERT OR UPDATE OR DELETE ON sale_details
COMPOUND TRIGGER
    TYPE t_ids IS TABLE OF NUMBER;
    v_ids t_ids := t_ids();

    AFTER EACH ROW IS
    BEGIN
        IF INSERTING OR UPDATING THEN
            v_ids.EXTEND;
            v_ids(v_ids.COUNT) := :NEW.sale_id;
        END IF;
        IF DELETING OR UPDATING THEN
            v_ids.EXTEND;
            v_ids(v_ids.COUNT) := :OLD.sale_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
    BEGIN
        FOR i IN 1 .. v_ids.COUNT LOOP
            UPDATE sales
            SET total = NVL((SELECT SUM(d.quantity * d.applied_price)
                             FROM sale_details d
                             WHERE d.sale_id = v_ids(i)), 0)
            WHERE sale_id = v_ids(i);
        END LOOP;
    END AFTER STATEMENT;
END;
/
```

Este enfoque no depende de la convención inicial, pero puede dejar `total = 0` si se borran todas las líneas, y el `CHECK total > 0` lo rechazaría. Habría que decidir si una venta sin líneas es válida (hoy la base no lo impide, pero el `CHECK` del total sí).

**Opción 3: procedimiento único para registrar la venta.** Un `sp_register_sale` que inserte la venta, las líneas y calcule el total en la misma transacción. Es la opción más controlada, pero obliga a que toda la aplicación use el procedimiento.

**Opción 4: no almacenar el total.** Calcularlo con `SUM` en una vista o en cada consulta. Siempre está correcto; se pierde rendimiento.

**Cómo detectar inconsistencias hoy:**

```sql
SELECT s.sale_id, s.total, NVL(SUM(d.quantity * d.applied_price), 0) AS calculado
FROM sales s
LEFT JOIN sale_details d ON d.sale_id = s.sale_id
GROUP BY s.sale_id, s.total
HAVING s.total <> NVL(SUM(d.quantity * d.applied_price), 0);
```

**Respuesta corta:** "Hoy no se garantiza; el DML lo deja bien, pero no hay mantenimiento automático. Se garantizaría con un trigger de `SALE_DETAILS`, con un procedimiento transaccional o calculándolo al vuelo."

#### 14. Si ya existe un apartado vigente para la misma variante, ¿qué impide insertar otro que se cruce?

**P:** En el proyecto original preguntaban por dos reservas confirmadas en las mismas fechas. En Target Florida no hay reservas por fecha de estadía; hay **apartados** que reservan unidades de una variante hasta una fecha límite. La pregunta adaptada es: si ya existe un apartado vigente para una variante, ¿qué impide crear otro apartado que se cruce o que exceda el stock?

**R:** **Nada en la base actual.** Este es uno de los puntos más débiles del modelo y conviene reconocerlo:

- `LAYAWAY_DETAILS` no tiene trigger. Insertar un apartado no descuenta stock ni valida disponibilidad.
- `trg_sale_details_stock` solo se dispara en `SALE_DETAILS`, no en `LAYAWAY_DETAILS`.
- Por lo tanto, se pueden crear dos apartados `VIGENTE` para la misma variante cuyas cantidades juntas superen el stock. Incluso un solo apartado puede pedir más unidades de las que hay.
- Cuando el apartado se convierte en venta, `trg_sale_details_stock` ve `SALES.layaway_id` no nulo y **no descuenta**; supone que el stock ya se reservó. Si nunca se reservó, el stock queda inflado.
- Tampoco hay un proceso que marque automáticamente los apartados `VENCIDOS` al pasar `due_date`, ni que libere stock al cancelar.

**Qué sí existe:** para ventas inmediatas, `trg_sale_details_stock` impide vender más que el stock en el momento del `INSERT`, con `FOR UPDATE` para serializar concurrencia. Pero no considera las unidades comprometidas en apartados vigentes.

**Cómo se implementaría correctamente:**

**Modelo A: reservar stock al crear el apartado.** Insertar en `LAYAWAY_DETAILS` descuenta `VARIANTS.stock` (con un trigger o procedimiento), y al cancelar/vencer se devuelve. La venta desde el apartado no vuelve a descontar, que es lo que ya supone el trigger actual. Es el modelo que hace coherente el código existente.

**Modelo B: no descontar stock, pero calcular disponibilidad.** El stock sigue siendo físico y la disponibilidad es `stock − reservado por apartados vigentes`. Habría que cambiar también el trigger de ventas para restar las reservas. Es más flexible, pero más complejo.

**Para el Modelo A**, un procedimiento de alta de detalle de apartado sería:

```sql
CREATE OR REPLACE PROCEDURE sp_add_layaway_detail(
    p_layaway_id IN NUMBER,
    p_variant_id IN NUMBER,
    p_quantity   IN NUMBER,
    p_unit_price IN NUMBER
) IS
    v_stock NUMBER(10);
BEGIN
    SELECT stock INTO v_stock FROM variants WHERE variant_id = p_variant_id FOR UPDATE;

    IF p_quantity > v_stock THEN
        RAISE_APPLICATION_ERROR(-20040, 'No hay stock suficiente para el apartado');
    END IF;

    INSERT INTO layaway_details (layaway_id, variant_id, quantity, unit_price)
    VALUES (p_layaway_id, p_variant_id, p_quantity, p_unit_price);

    UPDATE variants SET stock = stock - p_quantity WHERE variant_id = p_variant_id;
END;
/
```

En el Modelo A, `VARIANTS.stock` ya queda neto de reservas, así que la disponibilidad es simplemente `v_stock`; no hay que restar otra vez los apartados vigentes. Al cancelar o vencer el apartado, un procedimiento debe devolver la cantidad con `UPDATE variants SET stock = stock + ...`. El procedimiento también debería validar que el apartado exista y esté `VIGENTE` antes de agregar detalles; la tabla complementa con `CHECK(quantity > 0)` y las FKs.

**Por qué un procedimiento y no un trigger de fila:** en el Modelo A no se consulta `LAYAWAY_DETAILS`, solo `VARIANTS`, así que un trigger de fila también serviría. En el Modelo B (no descontar stock y calcular disponibilidad restando apartados vigentes), un trigger `BEFORE INSERT ON LAYAWAY_DETAILS` que consulte `LAYAWAY_DETAILS` lanzaría `ORA-04091` (tabla mutante); se resolvería con un trigger compuesto o con un procedimiento. En ambos modelos, el `FOR UPDATE` sobre la variante serializa dos apartados concurrentes.

**Si el negocio realmente reservara por fechas** (por ejemplo, alquiler de prendas por días), habría que agregar `start_date` y `end_date` y validar solapamiento con una condición como `nuevo_start < existente_end AND nuevo_end > existente_start`. Oracle no tiene una restricción de exclusión como PostgreSQL; se haría con trigger/procedimiento y bloqueo. En Target Florida el apartado no reserva un rango de fechas de uso, sino unidades hasta `due_date`; por eso el conflicto real es de **stock**, no de calendario.

**Si "reserva" se refiere a un encargo:** `SPECIAL_ORDERS` tampoco reserva stock ni valida solapamiento; solo guarda descripción, ciudad de origen, estado y abono. Además, el abono es un campo (`deposit_amount`), no una fila de `PAYMENTS`, así que no pasa por las validaciones de pago.

**Respuesta corta:** "Nada lo impide hoy. El control de stock solo existe para ventas; los apartados no reservan stock en la base. Se corregiría con un trigger/procedimiento en `LAYAWAY_DETAILS`, bloqueo `FOR UPDATE`, liberación al cancelar/vencer y, si se quiere, una tabla de historial de estados."

---

## 16. Frases para la sustentación

- "Este proyecto implementa una base de datos relacional en Oracle para una tienda de ropa, con 25 tablas en 3FN."
- "La integridad se garantiza en tres capas: restricciones declarativas, triggers y lógica de aplicación."
- "La jerarquía de personas se implementa con un supertipo `PERSONS` y dos subtipos con FK compuesta y discriminador `person_type`."
- "El arco exclusivo de `PAYMENTS` se implementa con dos FKs opcionales y un `CHECK` que exige exactamente una."
- "La devolución solo puede incluir variantes que se vendieron en la venta original, gracias a la FK compuesta hacia `SALE_DETAILS`."
- "El trigger de stock se creó después del DML porque los datos de prueba ya traen el stock final; si se creara antes, se descontaría dos veces."
- "El trigger usa `FOR UPDATE` para evitar condiciones de carrera entre cajeros."
- "El trigger no descuenta en ventas de apartado porque el stock ya se reservó al crear el apartado."
- "La base de datos no puede sola con reglas que dependen de sumar muchas filas o comparar fechas; eso queda en la aplicación."
- "Si se elimina esta FK, se pierde la integridad referencial y se permiten filas huérfanas."
- "Si se elimina este `UNIQUE`, se permiten duplicados y los reportes se vuelven ambiguos."
- "Si se elimina este `CHECK`, se permiten valores inválidos y la regla de negocio deja de cumplirse."
- "La decisión de diseño fue usar un id surrogate como PK y la combinación natural como `UNIQUE`."
- "El tradeoff de guardar `total` y `stock` es rendimiento vs. riesgo de inconsistencia; se mitiga con triggers y datos consistentes."

---

## 17. Errores de Oracle y qué significan

| Error | Significado | Ejemplo en el proyecto |
|---|---|---|
| `ORA-00001` | unique constraint violated | insertar un SKU repetido |
| `ORA-00942` | table or view does not exist | ejecutar DML antes del DDL |
| `ORA-00955` | name is already used | ejecutar el DDL dos veces |
| `ORA-01400` | cannot insert NULL | omitir un `NOT NULL` |
| `ORA-01403` | no data found | `SELECT INTO` sin filas |
| `ORA-01438` | value larger than specified precision | id en `NUMBER(3)` |
| `ORA-01722` | invalid number | texto donde va un número |
| `ORA-02290` | check constraint violated | estado inválido, monto negativo |
| `ORA-02291` | parent key not found | FK a un padre inexistente |
| `ORA-02292` | child record found | borrar un padre con hijos |
| `ORA-02270` | no matching unique or primary key | FK compuesta sin UNIQUE destino |
| `ORA-02449` | unique/primary keys referenced by foreign keys | `DROP TABLE` de un padre |
| `ORA-04091` | table is mutating | trigger de fila consulta su propia tabla |
| `ORA-04082` | no NEW/OLD in statement-level trigger | quitar `FOR EACH ROW` y usar `:NEW` |
| `ORA-06502` | numeric or value error | asignar un valor incompatible |
| `ORA-06512` | line number | traza del error PL/SQL |
| `ORA-20001` | empleado inactivo | procedimiento de ajustes |
| `ORA-20002` | stock negativo | procedimiento de ajustes |
| `ORA-20003` | empleado o variante inexistente | procedimiento de ajustes |
| `ORA-20010` | cliente del crédito no coincide | trigger de crédito |
| `ORA-20020` | stock insuficiente | trigger de stock |
| `ORA-00060` | deadlock detected | dos transacciones se bloquean |
| `ORA-08002` | sequence CURRVAL not yet defined | usar `CURRVAL` sin `NEXTVAL` |

---

## 18. Cómo ejecutar los scripts

| Paso | Script | Qué hace |
|---|---|---|
| 1 | `src/target-florida-ddl.sql` | Crea las 25 tablas, restricciones y la secuencia |
| 2 | `src/target-florida-dml.sql` | Carga los 272 registros y hace `COMMIT` |
| 3 | `src/target-florida-plsql.sql` | Crea función, procedimiento y triggers; corre pruebas |
| 4 | `src/target-florida-dql.sql` | Ejecuta los tres reportes |

Recomendaciones:

- Ejecutar en un esquema vacío.
- No ejecutar el DDL dos veces; daría `ORA-00955`.
- No ejecutar el DML dos veces; daría `ORA-00001`.
- Para el PL/SQL, usar transacción manual para que el `ROLLBACK` final deshaga solo las pruebas.
- El DML hace `COMMIT`; el PL/SQL no.
- El DQL no modifica nada.

---

## 19. Resumen final

### 19.1 Las 25 tablas por grupo

| Grupo | Tablas |
|---|---|
| Gente | `PERSONS`, `CUSTOMERS`, `EMPLOYEES`, `ROLES`, `EMPLOYEE_ROLES` |
| Catálogo | `CATEGORIES`, `BRANDS`, `PRODUCTS`, `VARIANTS`, `PROMOTIONS`, `PROMOTION_VARIANTS` |
| Inventario | `SUPPLIERS`, `BATCHES`, `BATCH_DETAILS`, `INVENTORY_ADJUSTMENTS` |
| Ventas | `SALES`, `SALE_DETAILS`, `LAYAWAYS`, `LAYAWAY_DETAILS`, `SPECIAL_ORDERS` |
| Dinero | `PAYMENT_METHODS`, `PAYMENTS` |
| Devoluciones | `RETURNS`, `RETURN_DETAILS`, `STORE_CREDIT_MOVEMENTS` |

### 19.2 La frase para recordar

**Producto** es el diseño; **variante** es la prenda concreta que se vende y tiene stock. **Venta** es la cabecera; **detalle de venta** son las líneas. **Lote** es la entrada de mercancía; **detalle de lote** son las líneas. **Apartado** reserva; **pago** mueve dinero; **devolución** devuelve; **crédito** guarda el saldo a favor. La **PK** es la cédula; la **FK** es la flecha; el **trigger** es el guardia; la **transacción** es el "todo o nada".

### 19.3 Si te preguntan y no sabes qué decir

1. Identifica la tabla y su función.
2. Identifica la llave y a quién apunta.
3. Di qué regla protege (PK, FK, UNIQUE, CHECK, NOT NULL, trigger).
4. Di qué pasaría si se quita: huérfanos, duplicados, valores inválidos, datos incompletos o regla incumplida.
5. Di dónde se controla: base de datos, trigger o aplicación.

Con eso puedes responder casi cualquier pregunta de sustentación.

---

Documento local de estudio. No se debe commitear ni pushear.
