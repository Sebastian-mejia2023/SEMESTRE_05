// Renderizado del plano interactivo de sillas del auditorio.
// Muestra las 90 sillas organizadas por zonas (VIP, Platea, General) y filas,
// aplicando clases visuales dinámicas según el estado y asignando eventos de clic.
const ZONES = [
    { key: "ZONEVIP", name: "VIP", priceKey: "vipPrice" },
    { key: "ZONEPLATEA", name: "Platea", priceKey: "plateaPrice" },
    { key: "ZONEGENERAL", name: "General", priceKey: "generalPrice" }
];

const formatCOP = new Intl.NumberFormat("es-CO", {
    style: "currency", currency: "COP", maximumFractionDigits: 0
});

/**
 * Renderiza el plano de sillas en el contenedor especificado.
 * Configura la delegación de eventos para la selección interactiva de asientos.
 *
 * @param {HTMLElement} container - Elemento del DOM donde se dibuja el mapa.
 * @param {Array<Object>} seats - Lista de sillas proveniente del servidor.
 * @param {Object|null} event - Metadatos del evento con precios por zona.
 * @param {string} clientId - Identificador de sesión del cliente actual.
 * @param {Function} onSelectSeat - Callback invocado al hacer clic en una silla.
 */
export function renderSeatMap(container, seats, event, clientId, onSelectSeat) {
    // Delegación de eventos para clics en sillas
    container.onclick = (e) => {
        const btn = e.target.closest("[data-seat-id]");
        if (btn && !btn.disabled) {
            onSelectSeat(btn.dataset.seatId);
        }
    };

    if (!seats || seats.length === 0) {
        container.innerHTML = '<p class="seat-map__empty">Cargando inventario de sillas...</p>';
        return;
    }

    let html = `
        <div class="seat-map__heading">
            <h2 id="seat-map-title">Plano de sillas</h2>
            <p class="seat-map__hint">Haz clic en una silla disponible para retenerla durante 90 segundos.</p>
        </div>
        <div class="stage" aria-label="Escenario del auditorio">ESCENARIO</div>
        <ul class="seat-legend" aria-label="Leyenda de estados">
            <li class="seat-legend__item"><span class="seat-legend__swatch seat-legend__swatch--available" aria-hidden="true"></span><span>Disponible</span></li>
            <li class="seat-legend__item"><span class="seat-legend__swatch seat-legend__swatch--mine" aria-hidden="true"></span><span>Seleccionada (mía)</span></li>
            <li class="seat-legend__item"><span class="seat-legend__swatch seat-legend__swatch--blocked" aria-hidden="true"></span><span>Bloqueada (otro)</span></li>
            <li class="seat-legend__item"><span class="seat-legend__swatch seat-legend__swatch--booked" aria-hidden="true"></span><span>Vendida</span></li>
        </ul>
    `;

    for (const z of ZONES) {
        const zoneSeats = seats.filter(s => s.zone === z.key);
        if (zoneSeats.length === 0) continue;

        const price = event ? formatCOP.format(event[z.priceKey] || 0) : "";
        const rows = [...new Set(zoneSeats.map(s => s.row))].sort();

        html += `<section class="zone">
            <h3 class="zone__title">${z.name} · ${price}</h3>`;

        for (const row of rows) {
            const rowSeats = zoneSeats.filter(s => s.row === row).sort((a, b) => a.number - b.number);
            html += `<div class="seat-row">
                <span class="seat-row__label" aria-hidden="true">${row}</span>
                <div class="seat-row__seats">`;

            rowSeats.forEach((seat, idx) => {
                if (idx === 5) {
                    html += '<span class="seat-row__aisle" aria-hidden="true"></span>';
                }

                let stateClass = "available";
                let disabled = false;

                if (seat.state === "BOOKED") {
                    stateClass = "booked";
                    disabled = true;
                } else if (seat.state === "LOCKED") {
                    if (seat.lockedByClientId === clientId) {
                        stateClass = "mine";
                    } else {
                        stateClass = "blocked";
                        disabled = true;
                    }
                }

                html += `<button type="button" 
                    class="seat seat--${stateClass}" 
                    data-seat-id="${seat.id}"
                    title="Silla ${seat.id} (${stateClass})"
                    aria-label="Silla ${seat.id}, fila ${seat.row}, número ${seat.number}"
                    ${disabled ? "disabled" : ""}>${seat.number}</button>`;
            });

            html += `</div></div>`;
        }

        html += `</section>`;
    }

    container.innerHTML = html;
}
