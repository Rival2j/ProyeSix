const app = express();
require("../index.js").config();

async function llenarSelect(idSelect, url, textoDefault = "Todos") {
  const select = document.getElementById(idSelect);
  try {
    const resp = await fetch(url);
    const { datos } = await resp.json();

    select.innerHTML = `<option value="">${textoDefault}</option>`;
    datos.forEach((d) => {
      const opt = document.createElement("option");
      opt.value = d.valor;
      opt.textContent = d.texto;
      select.appendChild(opt);
    });
  } catch (err) {
    console.error("Error al cargar " + idSelect, err);
    select.innerHTML = '<option value="">Error al cargar</option>';
  }
}

// Carga todos los filtros al abrir la página
function cargarFiltros() {
  llenarSelect("fEspecie", "/catalogos/especies");
  llenarSelect("fEstado", "/catalogos/estados");
  llenarSelect("fJaula", "/catalogos/jaulas");
}

document.addEventListener("DOMContentLoaded", cargarFiltros);

function limpiarFiltros() {
  document.getElementById("fNombre").value = "";
  document.getElementById("fEspecie").value = "";
  document.getElementById("fSexo").value = "";
  document.getElementById("fEstado").value = "";
  document.getElementById("fJaula").value = "";
  obtenerAnimales();
}
