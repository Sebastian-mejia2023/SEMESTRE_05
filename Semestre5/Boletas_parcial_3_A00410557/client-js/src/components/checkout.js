// Componente del modal de checkout: formulario de compra y comprobante de éxito.
// Se comunica con la API RPC de forma directa (es el único componente que lo hace)
// y delega la sincronización posterior al controller vía deps.refresh.
import * as api from "../iceClient.js";
import { state } from "../state.js";
import { money } from "../utils.js";
import { notify } from "./toast.js";
import "../styles/checkout-modal.css";

// Referencias a los elementos estáticos del modal (viven en index.html)
const checkoutModal = document.getElementById("checkout-modal");
const checkoutFormContainer = document.getElementById("checkout-form-container");
const checkoutForm = document.getElementById("checkout-form");
const checkoutTitle = document.getElementById("checkout-title");
const modalSeats = document.getElementById("modal-seats");
const modalTotal = document.getElementById("modal-total");
const checkoutError = document.getElementById("checkout-error");
const btnCancelCheckout = document.getElementById("btn-cancel-checkout");
const btnSubmitCheckout = document.getElementById("btn-submit-checkout");
const modalClose = document.getElementById("modal-close");
const checkoutSuccess = document.getElementById("checkout-success");
const successMessage = document.getElementById("success-message");
const successCode = document.getElementById("success-code");
const successSeats = document.getElementById("success-seats");
const successTotal = document.getElementById("success-total");
const btnCloseSuccess = document.getElementById("btn-close-success");

// Callback de sincronización que inyecta el controller al inicializar.
let refreshApp = () => {};

// Indica si el comprobante de éxito está visible.
// Lo usa el controller para no avisar de "bloqueos expirados" tras una compra.
export function isShowingReceipt() {
    return !checkoutSuccess.hidden;
}

// Abre el modal con el resumen de las sillas retenidas y enfoca el campo de nombre.
export function open() {
    if (state.locked.length === 0) {
        notify("Primero selecciona al menos una silla.", "info");
        return;
    }
    const total = state.locked.reduce((sum, s) => sum + s.price, 0);
    modalSeats.textContent = state.locked.map(s => s.id).join(", ");
    modalTotal.textContent = money(total);
    checkoutError.hidden = true;

    // Muestra el formulario y oculta la vista de éxito
    checkoutFormContainer.hidden = false;
    checkoutSuccess.hidden = true;
    checkoutTitle.textContent = "Confirmar reserva";
    modalClose.hidden = false;
    checkoutModal.classList.remove("modal--success");

    checkoutModal.hidden = false;
    document.body.classList.add("modal-open");
    document.getElementById("checkout-name").focus();
}

// Cierra el modal (formulario o comprobante) y restaura el scroll de la página.
function close() {
    checkoutModal.hidden = true;
    document.body.classList.remove("modal-open");
}

// Envía la confirmación de la reserva al backend.
// Valida datos locales, llama a confirmBooking, muestra el comprobante
// con el código RES-XXXXXX y sincroniza el estado con refresh().
async function handleSubmit(e) {
    e.preventDefault();
    const name = document.getElementById("checkout-name").value.trim();
    const email = document.getElementById("checkout-email").value.trim();

    if (!name || !email) {
        checkoutError.textContent = "Por favor completa todos los campos.";
        checkoutError.hidden = false;
        return;
    }
    if (state.locked.length === 0) {
        checkoutError.textContent = "Tus sillas retenidas expiraron. Regresa al plano.";
        checkoutError.hidden = false;
        return;
    }

    btnSubmitCheckout.disabled = true;
    btnSubmitCheckout.textContent = "Procesando...";
    checkoutError.hidden = true;

    try {
        const seatIds = state.locked.map(s => s.id);
        const res = await api.confirmBooking(seatIds, state.clientId, name, email);

        // Cambia a la vista de éxito con el comprobante
        checkoutFormContainer.hidden = true;
        checkoutSuccess.hidden = false;
        checkoutTitle.textContent = "¡Reserva Confirmada!";
        modalClose.hidden = true;
        checkoutModal.classList.add("modal--success");

        successMessage.textContent = res.message || "Tu compra fue confirmada con éxito.";
        successCode.textContent = res.bookingCode;
        successSeats.textContent = res.seatIds.join(", ");
        successTotal.textContent = money(res.totalAmount);

        state.locked = [];
        checkoutForm.reset();
        notify(`Reserva confirmada: ${res.bookingCode}`, "success");
        await refreshApp();
    } catch (err) {
        checkoutError.textContent = err.reason || err.message || "No se pudo confirmar la reserva.";
        checkoutError.hidden = false;
    } finally {
        btnSubmitCheckout.disabled = false;
        btnSubmitCheckout.textContent = "Finalizar y Pagar";
    }
}

// Registra todos los eventos del modal una sola vez:
// botones, envío del formulario, clic en el fondo y tecla Escape.
export function init({ refresh }) {
    refreshApp = refresh;

    modalClose.onclick = close;
    btnCancelCheckout.onclick = close;
    btnCloseSuccess.onclick = close;
    checkoutForm.onsubmit = handleSubmit;

    checkoutModal.onclick = (e) => {
        if (e.target === checkoutModal) close();
    };

    document.addEventListener("keydown", (e) => {
        if (e.key === "Escape" && !checkoutModal.hidden) {
            close();
        }
    });
}
