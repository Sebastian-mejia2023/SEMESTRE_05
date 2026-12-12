// Componente del carrito: lista de sillas retenidas con sus acciones.
import { state } from "../state.js";
import { money } from "../utils.js";
import "../styles/cart.css";

// Dibuja el resumen de la selección: sillas retenidas, total y botones de acción.
// Los botones usan data-action (checkout | release | release-all) y quedan
// deshabilitados cuando hay una RPC en vuelo o el servidor está offline.
export function render() {
    const cartPanel = document.getElementById("cart");
    const count = state.locked.length;
    const isOffline = state.connection !== "online";

    if (count === 0) {
        cartPanel.innerHTML = `
            <div class="cart__heading">
                <h2>Resumen de selección</h2>
                <span class="cart__count">0 sillas</span>
            </div>
            <p class="cart__empty">Aún no has retenido sillas. Elige una disponible en el plano.</p>
        `;
        return;
    }

    const total = state.locked.reduce((sum, s) => sum + s.price, 0);
    const items = state.locked.map(seat => `
        <li class="cart__item">
            <div class="cart__item-info">
                <span class="cart__seat-name">Silla ${seat.id}</span>
                <span class="cart__seat-meta">${seat.zone.replace("ZONE", "")} · ${money(seat.price)}</span>
            </div>
            <button type="button" class="cart__remove" data-action="release" data-seat-id="${seat.id}" ${state.isBusy ? "disabled" : ""}>Liberar</button>
        </li>
    `).join("");

    cartPanel.innerHTML = `
        <div class="cart__heading">
            <h2>Resumen de selección</h2>
            <span class="cart__count">${count} ${count === 1 ? "silla" : "sillas"}</span>
        </div>
        <ul class="cart__list" aria-label="Sillas retenidas">${items}</ul>
        <div class="cart__total">
            <span>Total</span>
            <strong>${money(total)}</strong>
        </div>
        <div class="cart__actions">
            <button type="button" class="button button--primary" data-action="checkout" ${isOffline || state.isBusy ? "disabled" : ""}>Confirmar Reserva</button>
            <button type="button" class="button button--secondary" data-action="release-all" ${isOffline || state.isBusy ? "disabled" : ""}>Liberar Sillas</button>
        </div>
        <p class="cart__hint">Las sillas se liberan automáticamente al terminar el temporizador.</p>
    `;
}

// Registra la delegación de clics del carrito una sola vez.
// Traduce data-action en los callbacks que inyecta el controller
// (el componente no conoce la API RPC ni el ciclo de refresh).
export function init({ onCheckout, onRelease, onReleaseAll }) {
    const cartPanel = document.getElementById("cart");
    cartPanel.addEventListener("click", (e) => {
        const btn = e.target.closest("button");
        if (!btn || btn.disabled) return;
        const action = btn.dataset.action;
        if (action === "checkout") onCheckout();
        if (action === "release-all") onReleaseAll();
        if (action === "release") onRelease(btn.dataset.seatId);
    });
}
