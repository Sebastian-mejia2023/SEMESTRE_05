# 05. Guía Maestra de Sustentación Oral: Explicación Sencilla y con Ejemplos Cotidianos ($F_s = 1.0$)

Esta guía está pensada para que hables con **tus propias palabras**, usando analogías claras de la vida real que demuestran dominio total del código sin enredarte con tecnicismos memorizados.

---

## 1. El Guion de Entrada: Cómo Romper el Hielo en 1 Minuto

Cuando el profesor te diga: *"Cuéntame de qué trata tu proyecto y cómo está armado"*, no le recites un manual técnico. Háblale así:

> *"Profe, el proyecto resuelve el problema típico de una taquilla de conciertos masivos (como TuBoleta o Ticketmaster): hay 90 sillas y muchas personas intentando comprarlas al mismo tiempo. El reto principal es evitar el **overbooking** (que dos personas terminen con la misma silla vendida).*
> 
> *Para resolverlo, armamos el sistema en dos partes separadas:*
> 1. *El **Servidor en Java con ZeroC Ice**: es el dueño de la verdad. Maneja el inventario de las 90 sillas en memoria, controla que nadie se pise las sillas usando un candado de sincronización, y da un tiempo de 90 segundos para pagar antes de liberar la silla a otros.*
> 2. *El **Frontend Web en JavaScript puro (Vanilla JS) empaquetado con Webpack**: no usamos React ni librerías pesadas, sino módulos limpios. Se conecta al Java por WebSocket y cada 1.5 segundos le pregunta al servidor cómo está el mapa para pintar en pantalla si una silla está libre (verde), apartada por mí (amarilla), bloqueada por otro (gris) o vendida (roja).*
> 
> *Todo el código está sincronizado para que sea imposible vender dos veces el mismo asiento."*

---

## 2. Las "Tripas" del Backend Java explicadas con la Vida Cotidiana

### A. La analogía de la Taquilla con un Solo Cuaderno (`synchronized (lock)`)
- **El Problema:** Imagina que el servidor de ZeroC Ice es una oficina donde trabajan 10 empleados al mismo tiempo (los hilos del *ThreadPool*). Si dos empleados intentan vender la silla `A-1` a clientes distintos a la misma fracción de segundo, podrían anotarla dos veces.
- **La Solución:** En `BookingServiceImpl.java` creamos un objeto llamado `private final Object lock = new Object();`.
  - **La analogía:** Piensa en ese `lock` como **el cerrojo de la puerta del baño** o **un único cuaderno de notas**.
  - Aunque 10 clientes lleguen corriendo al tiempo a pedir sillas, para entrar al cuaderno hay una puerta con cerrojo (`synchronized (lock)`).
  - Solo pasa **uno**. Ese que entra mira el cuaderno:
    - Si la silla dice `AVAILABLE`, le pone el nombre del cliente, le pone la hora actual y la pasa a `LOCKED`.
    - Cuando sale y abre el cerrojo, entra el segundo cliente. Este mira la silla, ve que ya dice `LOCKED` por otra persona, y el servidor le dice de inmediato: *"Lo siento, silla no disponible"* (`SeatNotAvailableException`).
  - **Resultado:** Es físicamente imposible que dos personas ganen la misma silla.

---

### B. ¿Por qué usamos un solo cerrojo (`lock`) y no un candado por cada silla?
*(Esta es una pregunta que a los profesores les encanta hacer para corchar).*

- **La analogía del restaurante y los cubiertos (El Deadlock):**
  - Supongamos que una persona quiere comprar **dos sillas juntas**: la `A-1` y la `A-2`.
  - Si cada silla tuviera su propio candado independiente:
    - El comprador Juan agarra el candado de la `A-1` y va a buscar el de la `A-2`.
    - Al mismo milisegundo, la compradora María agarra el candado de la `A-2` y va a buscar el de la `A-1`.
    - ¿Qué pasa? Juan tiene la A-1 y espera que María suelte la A-2. María tiene la A-2 y espera que Juan suelte la A-1. **Se quedan trabados para siempre mirándose las caras.** En computación eso se llama un **Deadlock (Bloqueo Mutuo)** y tumba el servidor.
  - **Nuestra decisión:** Como son solo 90 sillas y revisar una silla en la memoria RAM de Java tarda menos de un milisegundo, usamos **un solo cerrojo para todo el auditorio**. Entras, apartas tus dos sillas en microsegundos y sales. Cero riesgo de bloqueos mutuos y el sistema vuela.

---

### C. La Expiración de los 90 Segundos: ¿Cómo sabe el servidor que ya venció?
- **La forma mala (que muchos hacen mal):** Crear un reloj temporizador (`Timer` o `Thread.sleep`) por cada silla que se aparte. Si se apartan 90 sillas, tendrías 90 hilos corriendo en segundo plano comiendo memoria y procesador.
- **La forma inteligente que usamos (Expiración Pasiva):**
  - **La analogía del tiquete de estacionamiento:** Cuando entras a un parqueadero, nadie te persigue con un cronómetro. Solo te imprimen la hora en el tiquete (ej: 2:00 PM). Cuando sales a las 2:16 PM, la máquina resta: `2:16 - 2:00 = 16 minutos`. Si pasaban de 15 minutos, te cobra.
  - En nuestro código (`releaseExpiredLocks`): cuando una silla se aparta, solo guardamos `seat.lockTimestamp = System.currentTimeMillis()`.
  - Cada vez que alguien entra al servidor a consultar o comprar, el servidor mira las sillas: `ahora - horaBloqueo >= 90 segundos`. Si ya pasaron los 90 segundos, el servidor la pasa a `AVAILABLE` y le borra el dueño.
  - **Ventaja:** Cero hilos extras, cero consumo de CPU innecesario.

---

### D. Las Copias Defensivas (`copySeat` y `.clone()`)
- **La analogía de la fotocopia:**
  - Si tienes en tu casa el título original de tu casa, no se lo prestas al mensajero para que se lo lleve a la calle, porque mientras va en la moto se le puede mojar, romper o rayar. Le das una **fotocopia**.
  - En `BookingServiceImpl.java`, cuando un cliente pide ver las sillas con `getAllSeats()`, el servidor no le entrega la lista viva que está guardada en el mapa. Le saca una copia a cada silla con `copySeat(s)` (`s.clone()`).
  - **¿Por qué?** Porque ZeroC Ice se demora unos microsegundos empaquetando los datos para mandarlos por internet. Si no sacáramos copia, mientras Ice está enviando los datos por internet, otro usuario podría cambiar el estado de la silla en memoria y se generaría un error de datos corruptos o una pantalla azul de Java (`ConcurrentModificationException`).

---

## 3. Las Funciones del Backend explicadas paso a paso

Si el profesor abre `BookingServiceImpl.java` y te señala una función:

### 1. `lockSeat(seatId, clientId)` (Apartar silla por 90s)
- **Qué hace:**
  1. Entra a `synchronized (lock)`.
  2. Limpia sillas viejas que ya cumplieron 90 segundos (`releaseExpiredLocks()`).
  3. Revisa si la silla existe. Si no, lanza `SeatNotFoundException`.
  4. **Caso especial:** Si el que la pide es el *mismo* cliente que ya la tenía apartada, le renueva el tiempo por otros 90 segundos.
  5. Si la silla está libre (`AVAILABLE`), le pone: estado `LOCKED`, dueño `clientId`, y la hora actual.
  6. Devuelve un `LockResult` diciendo: *"Listo, la silla es tuya hasta dentro de 90 segundos"*.

### 2. `releaseSeat(seatId, clientId)` (Liberar silla voluntariamente)
- **Qué hace:** Si el usuario seleccionó una silla pero se arrepintió o le dio "vaciar carrito":
  1. Revisa que la silla esté bloqueada y que quien pide liberarla sea el **mismo dueño**.
  2. Si es el dueño, le quita el bloqueo y la vuelve a poner en `AVAILABLE`.
  3. Si un cliente tramposo intenta liberar la silla de otra persona, el servidor no lo deja (devuelve `false`).

### 3. `confirmBooking(seatIds, clientId, name, email)` (Comprar definitivamente)
- **Qué hace (La regla de "Todo o Nada"):**
  1. Revisa que el nombre y el correo sean válidos.
  2. **Fase de Inspección:** Revisa **una por una** todas las sillas que el cliente quiere pagar.
     - ¿Todas existen?
     - ¿Ninguna fue vendida a otro?
     - ¿Todas siguen apartadas por este cliente?
     - ¿A ninguna se le vencieron los 90 segundos?
  3. **Si una sola silla falla** (por ejemplo, seleccionó dos sillas pero una se le venció hace un segundo), **se cancela toda la compra**. No se cobra nada a medias.
  4. **Si todas están perfectas:** Cambia su estado a `BOOKED` (vendida para siempre), genera un código alfanumérico único (`RES-XXXXXX`, como el de Avianca), guarda la reserva en el historial y devuelve el comprobante.

---

## 4. La Comunicación RPC y el "Proxy" explicados con el Ejemplo del Mesero

### ¿Qué es el Proxy?
- **La analogía del Mesero en el Restaurante:**
  - En un restaurante, tú (el navegador web con JavaScript) estás sentado en la mesa.
  - La cocina (el servidor Java) está en otra habitación cerrada. Tú no puedes entrar a la cocina a meter la mano en las ollas.
  - Para pedir comida, llamas al **mesero (el Proxy)**.
  - Tú le dices al mesero en tu idioma: *"Quiero la silla A-1"* (`api.lockSeat("A-1")`).
  - El mesero anota tu pedido, camina por el pasillo (el cable WebSocket en el puerto `10002`), entra a la cocina y le dice al chef (la clase `BookingServiceImpl`): *"Chef, prepare la silla A-1"*.
  - El chef revisa, le dice *"Listo, aquí está"*, y el mesero vuelve a tu mesa y te pone el resultado en la mano.
- **Término técnico si te preguntan:** El Proxy es un objeto local en el cliente que se encarga del **Marshaling** (empaquetar los datos a bytes) y del **Unmarshaling** (desempaquetar la respuesta a objetos normales).

### ¿Por qué usamos WebSocket en el puerto 10002 y TCP en el 10000?
- **TCP (10000):** Es el canal directo de computadora a computadora. Lo usamos para el cliente de consola Java y para las pruebas unitarias.
- **WebSocket (10002):** Los navegadores como Chrome o Firefox **tienen prohibido por seguridad abrir conexiones TCP directas**. Por eso, ZeroC Ice empaqueta sus mensajes dentro de un WebSocket, permitiendo que la página web hable directamente con Java sin necesitar servidores puente intermedios (como Node.js o Express).

---

## 5. El Frontend y el "Polling": La Analogía del Tablero de Vuelos

En el frontend (`client-js`), tenemos esta línea:
```javascript
setInterval(refresh, 1500); // Polling cada 1.5 segundos
```

### ¿Por qué hicimos esto y no que el servidor nos avise solo (Push)?
- **La analogía del Aeropuerto:**
  - Imagina que estás esperando un vuelo. En vez de que una azafata tenga que buscarte por todo el aeropuerto para avisarte si tu vuelo cambió de puerta, tú simplemente **miras la pantalla del aeropuerto cada cierto tiempo**.
  - Cada 1.5 segundos, el navegador le pregunta al Java: *"¿Cómo están las sillas?"*. El Java le manda la foto actual y el navegador pinta las sillas en pantalla.
- **¿Por qué esta decisión es mejor para este proyecto? (Justificación de diseño):**
  1. **Si se cae el internet 3 segundos:** Si usáramos eventos automáticos y se te va la señal justo cuando alguien compra una silla, te pierdes el mensaje y tu pantalla queda congelada con datos falsos. Con Polling no pasa eso: apenas vuelve el internet, el siguiente sondeo de 1.5s trae la foto fresca y la pantalla se autorepara sola.
  2. **Servidor ligero:** El servidor Java no tiene que guardar una lista de los 1.000 navegadores que entraron ni preocuparse si cerraron la pestaña a la fuerza. El servidor solo contesta cuando le preguntan y sigue libre.

---

## 6. La Arquitectura del Frontend (Vanilla JS sin Frameworks)

Si el profesor te pregunta: *"¿Cómo organizaron el JavaScript para que no fuera un código espagueti?"*

Le explicas la regla de las **tres capas**:
1. **El Tablero de la Oficina (`state.js`):**
   - Es un objeto único en memoria donde guardamos la foto actual: quién soy yo (`clientId`), si hay internet (`online/offline`), la lista de sillas y lo que tengo en mi carrito.
   - **Regla sagrada:** Nadie puede modificar este tablero a lo loco, solo el controlador (`controller.js`).
2. **Los Trabajadores Especializados (Componentes en `components/`):**
   - Cada archivo hace **una sola cosa**:
     - `seatMap.js`: Solo sabe dibujar cuadritos de sillas.
     - `timer.js`: Solo sabe pintar el reloj `01:30... 01:29`.
     - `cart.js`: Solo sabe listar las sillas elegidas y sumar la plata.
     - `checkout.js`: Solo sabe mostrar el modal para meter el nombre y correo.
   - **Desacoplamiento:** Ningún componente le da órdenes a otro. Si haces clic en una silla, el mapa no llama al carrito; el mapa le avisa al controlador: *"Hicieron clic aquí"*, y el controlador decide qué hacer.
3. **El Orquestador (`controller.js`):**
   - Es el director de orquesta. Recibe los clics, llama al mesero (`api.lockSeat`), actualiza el tablero (`state`), y le dice a todos los componentes: *"Muchachos, cambió el estado, redibújense"* (`renderAll()`).

---

## 7. Banco de Preguntas Trampa del Profesor (Listas para Responder)

### Pregunta 1: *"¿Qué pasa si dos usuarios le dan clic a la misma silla en el mismo milisegundo?"*
> **Tu respuesta:**  
> *"Ambos clics viajan por WebSocket. En el servidor, Ice los recibe en dos hilos separados. El primero que logre entrar a la sección protegida con `synchronized (lock)` encuentra la silla en verde (`AVAILABLE`), la aparta con su nombre y le pone la hora. Cuando ese hilo sale, entra el segundo hilo. El segundo hilo ve que la silla ya dice `LOCKED` por otro usuario, así que el servidor le responde con una excepción `SeatNotAvailableException`. En la pantalla del segundo usuario sale un mensaje flotante rojo diciendo que la silla ya fue tomada."*

### Pregunta 2: *"Cámbiame el temporizador ahorita mismo para que dure 15 segundos en vez de 90"*
> **Tu respuesta (y acción):**  
> *"Claro, profe. La fuente de la verdad está en el backend. Abrimos `BookingServiceImpl.java`, línea 32, y cambiamos `DEFAULT_LOCK_DURATION_SECONDS = 90;` por `15;`. Guardamos y reiniciamos el servidor con `./gradlew runServer`.  
> Automáticamente el servidor empezará a expirar las sillas a los 15 segundos. Y en el frontend, como nuestro componente `timer.js` lee la duración directamente de la silla que manda el servidor, el reloj del navegador empezará a descontar desde 00:15 automáticamente."*

### Pregunta 3: *"¿Por qué guardaron el ID del cliente en `sessionStorage` y no en `localStorage`?"*
> **Tu respuesta:**  
> *"Porque `localStorage` se comparte entre todas las ventanas del navegador. Si abro dos pestañas en mi computador, ambas compartirían el mismo cliente y no podría probar cómo dos personas compiten por la misma silla. Con `sessionStorage`, cada pestaña tiene su propia memoria aislada, simulando ser dos personas distintas en computadores distintos."*

### Pregunta 4: *"¿Para qué sirve el archivo `BookingService.ice` si ya tenemos clases en Java?"*
> **Tu respuesta:**  
> *"Es el contrato Slice. Sirve como el diccionario común neutro. Como el servidor está en Java pero el cliente web está en JavaScript, ninguno de los dos habla el lenguaje del otro. `BookingService.ice` define las reglas del juego en un formato que luego se compila: `slice2java` genera el código para Java y `gen-slice.js` genera el código para JavaScript, garantizando que ambos hablen exactamente el mismo idioma y con los mismos nombres de variables."*

---

## 8. Chuleta Rápida de Comandos para Mostrar en Vivo

Si el profesor te dice: *"Muéstramelo funcionando ya"*:

1. **Lanzar todo el proyecto (servidor Java + frontend web):**
   ```bash
   node scripts/dev.js
   ```
   *(Abre en el navegador `http://localhost:3000`).*

2. **Demostrar la prueba de concurrencia automática (10 hilos al tiempo):**
   ```bash
   cd codigo_base
   ./gradlew runClient --args="--test-concurrency"
   ```
   *(Le muestras la pantalla donde dice: **1 ganador y 9 rechazados**).*

3. **Demostrar las pruebas unitarias automatizadas con JUnit:**
   ```bash
   cd codigo_base
   ./gradlew test
   ```
   *(Le muestras que todas las pruebas de concurrencia y bloqueo pasan en verde).*
