// Utilidades de formato compartidas por todos los componentes.

// Formateador de dinero en pesos colombianos sin decimales.
const formatCOP = new Intl.NumberFormat("es-CO", {
    style: "currency", currency: "COP", maximumFractionDigits: 0
});

// Formateador de fecha y hora local (legible para el usuario).
const formatDate = new Intl.DateTimeFormat("es-CO", {
    dateStyle: "medium", timeStyle: "short"
});

// Convierte cualquier valor numérico a texto monetario (COP).
export const money = (val) => formatCOP.format(Number(val) || 0);

// Convierte un timestamp (epoch ms) a fecha legible; devuelve "" si no hay fecha.
export const dateTime = (ts) => (ts ? formatDate.format(new Date(Number(ts))) : "");
