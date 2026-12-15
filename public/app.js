const apiURL = '/animales';
const adopcionesURL = '/adopciones'
const adoptantesURL = '/adoptantes'
let catalogos = { especies: [], razas: [], jaulas: [], adoptantes: [] };

//convertir el html a texto (por los innerHTML)
function sanitize(texto){
  return String(texto ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
// ponerle las opciones al select
function llenarSelect(id,items,valor,texto,primera) {
  const select = document.getElementById(id);
  if (!select) return;

  select.innerHTML = (primera !== undefined ? `<option value="">${primera}</option>` : '') + items.map( i => `<option value="${sanitize(i[valor])}">${sanitize(i[texto])}</option>`).join('');
}

// llenar razas, especies, jaulas ...
async function cargarCatalogos() {
  const idsCatalogos = ['fEspecie', 'fJaula', 'especie', 'adAdoptante'];
  if (!idsCatalogos.some(id => document.getElementById(id))) return;

  try {
    const res = await fetch('/catalogos');
    const data = await res.json();
    if (!res.ok) throw new Error(data.mensaje || 'Error al cargar los catálogos');
    catalogos = data;

    llenarSelect(`fEspecie`, catalogos.especies, 'IdEspecie','NombreEspecie','Todas' );
    llenarSelect('fJaula', catalogos.jaulas, 'IdJaula', 'CodigoJaula', 'Todas');

    llenarSelect('especie', catalogos.especies, 'IdEspecie', 'NombreEspecie');
    llenarSelect('adAdoptante', catalogos.adoptantes, 'IdAdoptante', 'NombreCompleto');
    actualizarDependientes();
  	
  } catch (error) {
    alert("Error al cargar los catalogos")
    console.error(error)
  }
}

// Raza y jaula dependen de la especie elegida
function actualizarDependientes(idRaza = '',idJaula = ''){
  const selectEspecie = document.getElementById('especie');
  if (!selectEspecie) return;

  const idEspecie = parseInt(selectEspecie.value);

  llenarSelect('raza', catalogos.razas.filter(r => r.IdEspecie === idEspecie), 'IdRaza', 'NombreRaza', '(sin raza)');
  llenarSelect('jaula', catalogos.jaulas.filter(j => j.IdEspecie === idEspecie), 'IdJaula', 'CodigoJaula', '(sin jaula)');

  const selectRaza = document.getElementById('raza');
  const selectJaula = document.getElementById('jaula');
  if (selectRaza) selectRaza.value = idRaza ?? '';
  if (selectJaula) selectJaula.value = idJaula ?? '';

}

async function getAnimales(){
  const animalesDiv = document.getElementById('animales');
  if (!animalesDiv) return;

  try {
    const filtros = {nombre: 'fNombre', especie: 'fEspecie', sexo: 'fSexo', estado: 'fEstado', jaula: 'fJaula'}; // del html
    const params = new URLSearchParams();

    // agregar solo los filtros que el usuario puso
    for(const [clave, id] of Object.entries(filtros)){
      const el = document.getElementById(id);
      const valor = el ? el.value.trim() : '';
      if(valor) params.set(clave,valor);
    }

    const res = await fetch(`${apiURL}?${params}`);
    const data = await res.json();
    if (!res.ok) throw new Error(data.mensaje || 'Error al consultar animales');

    animalesDiv.innerHTML = '';

    if(data.datos.length === 0) {
      animalesDiv.innerHTML = '<p class ="vacio"> Ningun animal coincide con los filtros.</p>';
      return;
    }

    data.datos.forEach( animal =>{
      const card = document.createElement('article');
      card.className = 'animal';
      card.innerHTML = `
	  <h3>${sanitize(animal.Nombre)}</h3>
	  <span class="estado ${animal.Estado.replace(/ /g, '-')}">${sanitize(animal.Estado)}</span>
                <p><strong>Especie:</strong> ${sanitize(animal.NombreEspecie)}</p>
                <p><strong>Raza:</strong> ${sanitize(animal.NombreRaza || '—')}</p>
                <p><strong>Jaula:</strong> ${sanitize(animal.CodigoJaula || '—')}</p>
                <p><strong>Sexo:</strong> ${animal.Sexo === 'M' ? 'Macho' : 'Hembra'}</p>
                <p><strong>Peso:</strong> ${animal.PesoKg ?? '—'} kg</p>

                <div class="card-buttons">
                    <button onclick="actualizarAnimal(${animal.IdAnimal})">
                        Actualizar
                    </button>

                    <button class="delete" onclick="eliminarAnimal(${animal.IdAnimal})">
                        Eliminar
                    </button>
                </div>
      `;
      animalesDiv.appendChild(card);
    });
  	
  } catch (err) { 
    console.error(err);
    animalesDiv.innerHTML = '<p class="vacio">No se pudieron cargar los animales. Revisa tu conexión e intenta de nuevo. </p>';
  }
}

function mostrarMensaje(id, texto, tipo = 'error') {
  const el = document.getElementById(id);
  if (!el) {
    if (texto) alert(texto);
    return;
  }
  el.textContent = texto;
  el.className = `mensaje-form ${tipo}`;
  el.style.display = texto ? 'block' : 'none';
}

async function guardarAnimal(event){
  if (event) event.preventDefault();

  const form = document.getElementById('formAnimal');
  if (form && !form.reportValidity()) {
    mostrarMensaje('msgAnimal', 'Revisa los campos marcados: nombre y especie son obligatorios.', 'error');
    return;
  }

  const id = document.getElementById('animalId').value;
  const nombre = document.getElementById('nombre').value.trim();
  const idEspecie = parseInt(document.getElementById('especie').value);

  if (!nombre || isNaN(idEspecie)) {
    mostrarMensaje('msgAnimal', 'El nombre y la especie son obligatorios.', 'error');
    return;
  }

  const animal = {
    nombre,
    especie: idEspecie,
    raza: document.getElementById('raza').value || null,
    jaula: document.getElementById('jaula').value || null,
    sexo: document.getElementById('sexo').value,
    fechaNacimiento: document.getElementById('fnac').value || null,
    pesoKg: document.getElementById('peso').value || null,
    tamano: document.getElementById('tamano').value || null,
    color: document.getElementById('color').value.trim() || null,
    estado: document.getElementById('estado').value,
    observaciones: document.getElementById('obs').value.trim() || null
  };

  try {
    const res = await fetch(id ? `${apiURL}/${id}` : apiURL, {
      method: id ? 'PUT' : 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(animal)
    });

    const data = await res.json();

    if (res.ok) {
      limpiarCampos();
      mostrarMensaje('msgAnimal', data.mensaje || 'Animal guardado correctamente.', 'ok');
      refrescar();
    } else {
      mostrarMensaje('msgAnimal', data.mensaje || 'No se pudo guardar el animal.', 'error');
    }

  } catch (error) {
    mostrarMensaje('msgAnimal', 'Error de conexión al guardar el animal. Intenta de nuevo.', 'error');
    console.error(error);
  }
}

// Metodo para eliminar animales de la API
async function eliminarAnimal(id) {

  if (!confirm("¿Estás seguro de eliminar este animal?")) return;

  try {
    const res = await fetch(`${apiURL}/${id}`, {
      method: 'DELETE'
    });

    const data = await res.json();

    alert(data.mensaje || "Animal eliminado correctamente");

    refrescar();

  } catch (error) {
    alert("Error al eliminar animal");
    console.error(error);
  }
}

// Metodo para consultar animales por ID para la actualizacion
async function actualizarAnimal(id) {
  if (!document.getElementById('animalId')) {
    window.location.href = `mascotas.html?id=${encodeURIComponent(id)}`;
    return;
  }

  try {
    const res = await fetch(`${apiURL}/${id}`);
    
    if (res.status === 404) {
        window.location.href = '/404.html?tipo=animal';
        return;
    }

    const animal = await res.json();
    if (!res.ok) throw new Error(animal.mensaje || 'Error al cargar animal');

    document.getElementById('animalId').value = animal.IdAnimal;
    document.getElementById('nombre').value = animal.Nombre;
    document.getElementById('especie').value = animal.IdEspecie;
    actualizarDependientes(animal.IdRaza, animal.IdJaula);
    document.getElementById('sexo').value = animal.Sexo;
    document.getElementById('fnac').value = animal.FechaNacimiento ? String(animal.FechaNacimiento).slice(0, 10) : '';
    document.getElementById('peso').value = animal.PesoKg ?? '';
    document.getElementById('tamano').value = animal.Tamano ?? '';
    document.getElementById('color').value = animal.Color ?? '';
    document.getElementById('estado').value = animal.Estado;
    document.getElementById('obs').value = animal.Observaciones ?? '';

    document.getElementById('btnGuardar').textContent = 'Guardar cambios';
    document.getElementById('btnCancelar').style.display = 'inline-block';

    window.scrollTo(0, 0);

  } catch (error) {
    alert(error.message || "Error al cargar animal");
    console.error(error);
  }
}

// ===================== ADOPCIONES =====================

// Metodo GET para obtener las adopciones y los animales disponibles
async function getAdopciones() {
  const adopcionesDiv = document.getElementById('adopciones');
  const adAnimalSelect = document.getElementById('adAnimal');
  if (!adopcionesDiv && !adAnimalSelect) return;

  try {
    const [resAdop, resDisp] = await Promise.all([
      fetch(adopcionesURL),
      fetch(`${apiURL}?estado=DISPONIBLE`)
    ]);
    const adopData = await resAdop.json();
    const dispData = await resDisp.json();
    if (!resAdop.ok) throw new Error(adopData.mensaje || 'Error al consultar adopciones');
    if (!resDisp.ok) throw new Error(dispData.mensaje || 'Error al consultar animales disponibles');
    const adopciones = adopData.datos;
    const disponibles = dispData.datos;

    llenarSelect('adAnimal', disponibles, 'IdAnimal', 'Nombre');

    if (!adopcionesDiv) return;
    adopcionesDiv.innerHTML = '';

    if (adopciones.length === 0) {
      adopcionesDiv.innerHTML = '<p class="vacio">Aún no hay adopciones registradas.</p>';
      return;
    }

    adopciones.forEach(adopcion => {
      const card = document.createElement('article');
      card.className = 'adopcion';

      const activa = adopcion.EstadoAdopcion === 'SOLICITADA' || adopcion.EstadoAdopcion === 'APROBADA';
      const botones = !activa ? '' : `
                <div class="card-buttons">
                    ${adopcion.EstadoAdopcion === 'SOLICITADA'
                      ? `<button onclick="resolverAdopcion(${adopcion.IdAdopcion}, 'APROBADA')">Aprobar</button>`
                      : `<button onclick="resolverAdopcion(${adopcion.IdAdopcion}, 'ENTREGADA')">Entregar</button>`}
                    <button onclick="resolverAdopcion(${adopcion.IdAdopcion}, 'RECHAZADA')">Rechazar</button>
                    <button class="delete" onclick="resolverAdopcion(${adopcion.IdAdopcion}, 'CANCELADA')">Cancelar</button>
                </div>`;

      card.innerHTML = `
                <h3>${sanitize(adopcion.Animal)}</h3>
                <span class="estado ${sanitize(adopcion.EstadoAdopcion)}">${sanitize(adopcion.EstadoAdopcion)}</span>
                <p><strong>Adoptante:</strong> ${sanitize(adopcion.Adoptante)}</p>
                <p><strong>Solicitud:</strong> ${String(adopcion.FechaSolicitud).slice(0, 10)}</p>
                <p><strong>Resolución:</strong> ${adopcion.FechaResolucion ? String(adopcion.FechaResolucion).slice(0, 10) : '—'}</p>
                ${botones}
            `;

      adopcionesDiv.appendChild(card);
    });

  } catch (error) {
    alert("Error al obtener las adopciones");
    console.error(error);
  }
}


// Metodo POST para registrar una solicitud de adopcion (stored procedure)
async function registrarAdopcion() {

  const idAnimal = parseInt(document.getElementById('adAnimal').value);
  const idAdoptante = parseInt(document.getElementById('adAdoptante').value);

  if (isNaN(idAnimal) || isNaN(idAdoptante)) {
    alert("Selecciona un animal disponible y un adoptante.");
    return;
  }

  try {
    const res = await fetch(adopcionesURL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        idAnimal,
        idAdoptante,
        observaciones: document.getElementById('adObs').value.trim()
      })
    });

    const data = await res.json();

    alert(data.mensaje);

    if (res.ok) {
      document.getElementById('adObs').value = '';
      refrescar();
    }

  } catch (error) {
    alert("Error al registrar la adopción");
    console.error(error);
  }
}

// Metodo PUT para aprobar, rechazar, cancelar o entregar una adopcion (stored procedure)
async function resolverAdopcion(id, resultado) {
  try {
    const res = await fetch(`${adopcionesURL}/${id}`, {
      method: 'PUT',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ resultado })
    });

    const data = await res.json();

    alert(data.mensaje);

    refrescar();

  } catch (error) {
    alert("Error al actualizar la adopción");
    console.error(error);
  }
}

// Metodo POST para registrar un adoptante (stored procedure)
async function registrarAdoptante(event) {
  if (event) event.preventDefault();   // si el formulario es un <form>, evita que recargue la página

  const valor = id => document.getElementById(id).value.trim();

  const adoptante = {
    nombre: valor('aNombre'),
    apellidoPaterno: valor('aApPaterno'),
    apellidoMaterno: valor('aApMaterno') || null,
    telefono: valor('aTelefono'),
    correo: valor('aCorreo') || null,
    calle: valor('aCalle'),
    numero: valor('aNumero'),
    colonia: valor('aColonia'),
    codigoPostal: valor('aCP'),
    ciudad: valor('aCiudad'),
    estado: valor('aEstado')
  };

  const obligatorios = ['nombre','apellidoPaterno','telefono','calle','numero','colonia','codigoPostal','ciudad','estado'];
  if (obligatorios.some(c=> !adoptante[c])){
    alert('Completa los campos obligatorios (no pueden ser espacios).');
    return;
  }
  if (!/^[0-9+() -]{10,15}$/.test(adoptante.telefono)){
    alert('El telefono debe ser de 15 digitos');
    return;
  }

  try {
    const res = await fetch(adoptantesURL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(adoptante)
    });

    const data = await res.json();

    alert(data.mensaje);

    if (res.ok) {
      ['aNombre', 'aApPaterno', 'aApMaterno', 'aTelefono', 'aCorreo', 'aCalle',
       'aNumero', 'aColonia', 'aCP', 'aCiudad', 'aEstado']
        .forEach(id => document.getElementById(id).value = '');
    }

  } catch (error) {
    alert("Error al registrar adoptante");
    console.error(error);
  }
}

function limpiarCampos(){
  const setVal = (id, val) => {
    const el = document.getElementById(id);
    if (el) el.value = val;
  };
  setVal('animalId', '');
  setVal('nombre', '');
  setVal('fnac', '');
  setVal('peso', '');
  setVal('tamano', '');
  setVal('color', ''); //todos los id's del html
  setVal('obs', '');
  setVal('sexo', 'M');
  setVal('estado', 'DISPONIBLE');
  actualizarDependientes();
  const btnGuardar = document.getElementById('btnGuardar');
  const btnCancelar = document.getElementById('btnCancelar');
  if (btnGuardar) btnGuardar.textContent = 'Registrar Animal';
  if (btnCancelar) btnCancelar.style.display = 'none';
  mostrarMensaje('msgAnimal', '', 'ok');

  const params = new URLSearchParams(window.location.search);
  if (params.has('id')) {
    history.replaceState(null, '', window.location.pathname);
  }
}

function limpiarFiltros(){
  ['fNombre', 'fEspecie', 'fSexo', 'fEstado', 'fJaula'].forEach(id => {
    const el = document.getElementById(id);
    if (el) el.value = '';
  });
  getAnimales();
}

function refrescar() {
  getAnimales();
  getAdopciones();
 // getAdoptantes();
}

async function iniciar(){
  await cargarCatalogos();

  const idEditar = new URLSearchParams(window.location.search).get('id');
  if (idEditar && document.getElementById('animalId')) {
    await actualizarAnimal(idEditar);
  }

  refrescar();
}

iniciar();
