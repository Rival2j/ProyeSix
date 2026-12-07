const apiURL = '/animales';
const adopcionesURL = '/adopciones'
const ESTADOS = ['DISPONIBLE', 'FALLECIDO', 'ADOPTADO', 'EN TRATAMIENTO', 'CUARENTENA', 'OBSERVACION', 'RESERVADO'];

async function getAnimales(){
  try {
    const filtros = {nombre: 'fNombre', especie: 'fEspecie', sexo: 'fSexo', estado: 'fEstado', jaula: 'fJaula'}; // del html
    const params = new URLSearchParams();
  	
  } catch (err) { 
    console.err(err);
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
  document.getElementById('btnGuardar').textContent = 'Insertar Animal';
  document.getElementById('btnCancelar').style.display = 'none';
}

function limpiarFiltros(){

}
