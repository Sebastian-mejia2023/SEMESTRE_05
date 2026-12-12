// Componente del panel de información del evento (nombre, precios y aforo).
import { state } from "../state.js";
import { money } from "../utils.js";
import "../styles/event-info.css";

// Dibuja los datos del evento y los contadores en tiempo real
// (disponibles, retenidas, ocupadas y aforo total).
export function render() {
    const eventPanel = document.getElementById("event-info");

    if (!state.event) {
        eventPanel.innerHTML = '<p class="event-info__loading">Cargando información del evento...</p>';
        return;
    }
    const ev = state.event;
    eventPanel.innerHTML = `
        <p class="panel__eyebrow">Evento</p>
        <h2 class="event-info__title">${ev.name}</h2>
        <p class="event-info__meta">${ev.date} · ${ev.venue} · VIP ${money(ev.vipPrice)} / Platea ${money(ev.plateaPrice)} / General ${money(ev.generalPrice)}</p>
        <dl class="stats" aria-live="polite">
            <div class="stats__item"><dt class="stats__label">Disponibles</dt><dd class="stats__value stats__value--available">${ev.availableSeats}</dd></div>
            <div class="stats__item"><dt class="stats__label">Retenidas</dt><dd class="stats__value stats__value--locked">${ev.lockedSeats}</dd></div>
            <div class="stats__item"><dt class="stats__label">Ocupadas</dt><dd class="stats__value stats__value--booked">${ev.bookedSeats}</dd></div>
            <div class="stats__item"><dt class="stats__label">Aforo total</dt><dd class="stats__value">${ev.totalSeats}</dd></div>
        </dl>
    `;
}
