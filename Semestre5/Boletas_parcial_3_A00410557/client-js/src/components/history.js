// Componente del historial de reservas confirmadas del cliente.
import { state } from "../state.js";
import { money, dateTime } from "../utils.js";
import "../styles/booking-history.css";

// Dibuja la lista de compras confirmadas (código RES-XXXXXX, sillas, total y fecha).
// Se actualiza con cada refresh del controller (state.bookings).
export function render() {
    const historyPanel = document.getElementById("booking-history");
    const count = state.bookings.length;

    if (count === 0) {
        historyPanel.innerHTML = `
            <div class="history__heading">
                <h2>Mis reservas</h2>
                <span class="history__count">0</span>
            </div>
            <p class="history__empty">Aún no tienes reservas confirmadas.</p>
        `;
        return;
    }

    const items = state.bookings.map(b => `
        <li class="history__item">
            <code class="history__code">${b.bookingCode}</code>
            <p class="history__meta">${b.seatIds.join(", ")} · ${money(b.totalAmount)} · ${dateTime(b.timestamp)}</p>
        </li>
    `).join("");

    historyPanel.innerHTML = `
        <div class="history__heading">
            <h2>Mis reservas</h2>
            <span class="history__count">${count}</span>
        </div>
        <ul class="history__list">${items}</ul>
    `;
}
