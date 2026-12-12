// Controlador de la aplicación: dueño del flujo de datos.
// - Ejecuta las acciones RPC (lockSeat / releaseSeat) sobre la API.
// - Sincroniza el estado global con refresh() y vuelve a dibujar con renderAll().
// - Administra el polling, el temporizador y el ciclo de vida de la conexión.
// Los componentes nunca lo importan: él los invoca a ellos (grafo acíclico).
import * as api from "./iceClient.js";
import { state } from "./state.js";
import { notify } from "./components/toast.js";
import { render as renderConnection, init as initConnection } from "./components/connection.js";
import { render as renderEvent } from "./components/eventInfo.js";
import { render as renderCart, init as initCart } from "./components/cart.js";
import { render as renderHistory } from "./components/history.js";
import { render as renderTimer } from "./components/timer.js";
import { init as initCheckout, open as openCheckout, isShowingReceipt } from "./components/checkout.js";
import { renderSeatMap } from "./seatMap.js";

// Frecuencia de sincronización con el backend (ms) y del refresco del reloj (ms)
const POLL_INTERVAL = 1500;
const TIMER_INTERVAL = 500;

// Punto de montaje del plano de sillas
const seatMapPanel = document.getElementById("seat-map");

// Guarda contra refresh() solapados (si uno está en vuelo, el siguiente se omite)
let isRefreshing = false;

// ------------------------------------------------------- Render de la UI

// Redibuja todos los componentes a partir del estado global.
// Es la única función que conoce el listado completo de componentes.
function renderAll() {
    renderConnection();
    renderEvent();
    renderSeatMap(seatMapPanel, state.seats, state.event, state.clientId, onSelectSeat);
    renderCart();
    renderHistory();
    renderTimer();
}

// -------------------------------------------------- Acciones del usuario

// Maneja el clic en una silla del plano: alterna liberar (si es mía),
// advierte (si está ocupada) o solicita el bloqueo temporal de 90 s.
async function onSelectSeat(seatId) {
    if (state.isBusy || state.connection !== "online") return;

    const seat = state.seats.find(s => s.id === seatId);
    if (!seat) return;

    // Si ya está bloqueada por mí, hacer clic la libera
    if (seat.state === "LOCKED" && seat.lockedByClientId === state.clientId) {
        await releaseSeat(seatId);
        return;
    }

    if (seat.state !== "AVAILABLE") {
        notify(`La silla ${seatId} ya no está disponible.`, "warning");
        return;
    }

    state.isBusy = true;
    try {
        await api.lockSeat(seatId, state.clientId);
        notify(`Silla ${seatId} retenida por 90 segundos.`, "success");
        await refresh();
    } catch (err) {
        notify(err.reason || err.message || "No se pudo retener la silla", "error");
        await refresh();
    } finally {
        state.isBusy = false;
    }
}

// Libera una sola silla retenida (la remueve del carrito local al confirmar el RPC).
export async function releaseSeat(seatId) {
    if (state.isBusy) return;
    state.isBusy = true;
    try {
        await api.releaseSeat(seatId, state.clientId);
        state.locked = state.locked.filter(s => s.id !== seatId);
        notify(`Silla ${seatId} liberada.`, "info");
        await refresh();
    } catch (err) {
        notify(err.reason || err.message || "No se pudo liberar la silla", "error");
    } finally {
        state.isBusy = false;
    }
}

// Libera todas las sillas retenidas de una vez (liberación masiva del carrito).
export async function releaseAll() {
    if (state.isBusy || state.locked.length === 0) return;
    state.isBusy = true;
    try {
        await Promise.all(state.locked.map(s => api.releaseSeat(s.id, state.clientId)));
        state.locked = [];
        notify("Todas las sillas han sido liberadas.", "info");
        await refresh();
    } catch (err) {
        notify("Error al liberar algunas sillas.", "warning");
        await refresh();
    } finally {
        state.isBusy = false;
    }
}

// ------------------------------------------------- Sincronización (polling)

// Trae evento, sillas, bloqueos y reservas del backend, actualiza el estado
// global y vuelve a dibujar la UI. Si falla, marca la conexión como offline
// y reconecta el communicator de Ice. Avisos de bloqueos expirados: solo si
// no se está mostrando un comprobante de compra recién emitido.
export async function refresh() {
    if (isRefreshing) return;
    isRefreshing = true;
    try {
        const [event, seats, locked, bookings] = await Promise.all([
            api.getEventInfo(),
            api.getAllSeats(),
            api.getMyLockedSeats(state.clientId),
            api.getMyBookings(state.clientId)
        ]);

        // Notifica si alguna silla retenida expiró entre ciclos
        const prevLockedIds = state.locked.map(s => s.id);
        const currentLockedIds = locked.map(s => s.id);
        const lost = prevLockedIds.filter(id => !currentLockedIds.includes(id));
        if (lost.length > 0 && !isShowingReceipt()) {
            notify(`El bloqueo de la silla ${lost.join(", ")} expiró.`, "warning");
        }

        state.event = event;
        state.seats = seats;
        state.locked = locked;
        state.bookings = bookings;
        state.connection = "online";
        renderAll();
    } catch (err) {
        if (state.connection !== "offline") {
            state.connection = "offline";
            await api.resetConnection();
            renderConnection();
        }
    } finally {
        isRefreshing = false;
    }
}

// Vuelve al estado "Conectando" y fuerza un refresh inmediato (botón Reintentar).
export function retryConnection() {
    state.connection = "connecting";
    renderConnection();
    refresh();
}

// ---------------------------------------------------------- Arranque

// Conecta los callbacks de los componentes (cart → acciones, checkout → refresh,
// conexión → reintento), dibuja el estado inicial y lanza los dos intervalos:
// polling de datos y refresco del temporizador. También limpia el communicator
// al cerrar la pestaña.
export function start() {
    initConnection({ onRetry: retryConnection });
    initCart({ onCheckout: openCheckout, onRelease: releaseSeat, onReleaseAll: releaseAll });
    initCheckout({ refresh });

    renderAll();
    refresh();
    setInterval(refresh, POLL_INTERVAL);
    setInterval(renderTimer, TIMER_INTERVAL);

    window.addEventListener("beforeunload", () => {
        api.resetConnection();
    });
}
