// genera los stubs JS del contrato .ice usando slice2js
const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

const root = path.resolve(__dirname, "..");
const contract = path.resolve(root, "..", "codigo_base", "common", "src", "main", "slice", "BookingService.ice");
const outputDir = path.join(root, "src", "generated");
const outputFile = path.join(outputDir, "BookingService.js");
const executable = process.platform === "win32" ? "slice2js.exe" : "slice2js";

// posibles compiladores: variable de entorno, node_modules o PATH
function compilers() {
    const local = path.join(root, "node_modules", ".bin", executable);
    return [...new Set([
        process.env.SLICE2JS,
        fs.existsSync(local) ? local : "",
        executable
    ].filter(Boolean))];
}

function generate() {
    if (!fs.existsSync(contract)) {
        throw new Error("No se encontró el contrato Slice: " + contract);
    }
    fs.mkdirSync(outputDir, { recursive: true });

    // el .ice original no se modifica; la copia temporal agrega la metadata de CommonJS
    const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), "icesi-slice-"));
    const tempContract = path.join(tempDir, "BookingService.ice");
    fs.writeFileSync(tempContract, '[["js:cjs-module"]]\n' + fs.readFileSync(contract, "utf8"));

    let lastError = null;
    try {
        for (const compiler of compilers()) {
            const result = spawnSync(compiler, ["--output-dir", outputDir, tempContract], {
                stdio: "inherit"
            });
            if (result.status === 0 && fs.existsSync(outputFile)) {
                console.log("[OK] Stubs generados en " + outputFile);
                return;
            }
            lastError = result.error || new Error("slice2js falló usando " + compiler);
        }
    } finally {
        fs.rmSync(tempDir, { recursive: true, force: true });
    }

    throw new Error(
        "No se pudo ejecutar slice2js. Instala Ice 3.7, define SLICE2JS=/ruta/a/slice2js " +
        "o usa el archivo src/generated/BookingService.js ya incluido. " +
        (lastError ? lastError.message : "")
    );
}

try {
    generate();
} catch (error) {
    console.error("[ERROR] " + error.message);
    process.exit(1);
}
