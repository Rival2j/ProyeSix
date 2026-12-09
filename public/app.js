const apiURL = '/animales';
const adopcionesURL = '/adopciones'
const ESTADOS = ['DISPONIBLE', 'FALLECIDO', 'ADOPTADO', 'EN TRATAMIENTO', 'CUARENTENA', 'OBSERVACION', 'RESERVADO'];

//convertir el html a texto (por los innerHTML)
function sanitize(texto){
  return String(texto ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
}
// ponerle las opciones al select
function llenarSelect(id,items,valor,texto,primera) {
  const select = document.getElementById(id);

  select.innerHTML = (primera !== undefined ? `<option value="">${primera}</option>` : '') + items.map( i => `<option value="${sanitize(i[valor])}">${sanitize(i[texto])}</option>`).join('');
}

async function getAnimales(){
  try {
    const filtros = {nombre: 'fNombre', especie: 'fEspecie', sexo: 'fSexo', estado: 'fEstado', jaula: 'fJaula'}; // del html
    const params = new URLSearchParams();

    // agregar solo los filtros que el usuario puso
    for(const [clave, id] of Object.entries(filtros)){
      const valor = document.getElementById(id).value.trim();
      if(valor) params.set(clave,valor);
    }

    const res = await fetch(`${apiURL}?${params}`);
    const data = await res.json();

    const animalesDiv = document.getElementById('animales');
    animalesDiv.innerHTML = '';

    if(data.datos.length === 0) {
      animalesDiv.innerHTML = '<p class ="vacio"> Ningun animal coincide con los filtros.</p>';
      return;
    }

    data.datos.forEach( animal =>{
      const div = document.createElement('div');
      div.className = 'animal';
      div.innerHTML = `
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
      animalesDiv.appendChild(div);
    });
  	
  } catch (err) { 
    console.error(err);
  }
}

async function guardarAnimal(){
}

function limpiarCampos(){
  document.getElementById('animalId').value = '';
  document.getElementById('nombre').value = '';
  document.getElementById('fnac').value = '';
  document.getElementById('peso').value = '';
  document.getElementById('tamano').value = '';
  document.getElementById('color').value = ''; //todos los id's del html
  document.getElementById('obs').value = '';
  document.getElementById('sexo').value = 'M';
  document.getElementById('estado').value = 'DISPONIBLE';
  actualizarDependientes();
  document.getElementById('btnGuardar').textContent = 'Registrar Animal';
  document.getElementById('btnCancelar').style.display = 'none';
}

function limpiarFiltros(){

}
