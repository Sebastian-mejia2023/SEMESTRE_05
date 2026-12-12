// Componente de notificaciones flotantes (toasts).
// Se auto-contiene: solo depende del contenedor estático del HTML y de CSS propio.
import "../styles/toast.css";

// Muestra una notificación flotante con tipo visual ("info" | "success" | "warning" | "error").
// Se cierra sola a los 4.2 s o manualmente con su botón "×".
export function notify(message, type = "info") {
    const toastContainer = document.getElementById("toast-container");
    const toast = document.createElement("div");
    toast.className = `toast toast--${type}`;
    toast.setAttribute("role", type === "error" ? "alert" : "status");
    toast.innerHTML = `
        <span class="toast__text">${message}</span>
        <button type="button" class="toast__close" aria-label="Cerrar">×</button>
    `;
    toast.querySelector(".toast__close").onclick = () => toast.remove();
    toastContainer.appendChild(toast);
    setTimeout(() => toast.remove(), 4200);
}
