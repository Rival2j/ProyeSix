## TODO - ProyeSix

## index.js (servidor)
- [x] Manejo de errores (`manejarError`) y `MSG_ANIMAL`
- [x] `paramsAnimal` (sin async)
- [x] `GET /catalogos` (con IdEspecie en razas y jaulas)
- [x] `GET /animales` (consulta dinámica con 5 filtros)
- [x] `GET /animales/:id`
- [x] `POST /animales` (sp_InsertarAnimal)
- [x] `PUT /animales/:id`
- [x] `DELETE /animales/:id`
- [x] `GET /adopciones`
- [ ] `POST /adopciones` (sp_RegistrarAdopcion)
- [ ] `PUT /adopciones/:id` (sp_ResolverAdopcion)

## app.js (frontend)
- [x] Variables del inicio: `apiURL`, `adopcionesURL`, `ESTADOS`
- [x] `sanitize` y `llenarSelect`
- [x] `getAnimales` (consulta dinámica, tarjetas con `appendChild`)
- [x] `limpiarCampos`
- [ ] Declarar `let catalogos = {...}` (la va a usar `cargarCatalogos`)
- [ ] `cargarCatalogos()` (llenar los select: especie, estado, filtros, adoptantes)
- [ ] `actualizarDependientes()` (raza y jaula según la especie; ya la llama `limpiarCampos`)
- [ ] `limpiarFiltros()` (existe vacía)
- [ ] `guardarAnimal()` (existe vacía; POST o PUT según haya id)
- [ ] `actualizarAnimal(id)` (consulta por ID y llena el formulario)
- [ ] `eliminarAnimal(id)`
- [ ] Adopciones: `obtenerAdopciones()`, `registrarAdopcion()`, `resolverAdopcion(id, resultado)`
- [ ] `refrescar()` e `iniciar()` al final del archivo 

## index.html y style.css
- [x] Nombres del HTML actualizados (`getAnimales`)
- [ ] Revisar que todos los id coincidan con los de app.js
- [x] Texto del botón: HTML dice "Crear Animal" y `limpiarCampos` pone "Insertar Animal"
- [x] Favicon (opcional)
- [x] Diseño en style.css

## Base de datos
- [x] Revisados SP 2 y SP 3
- [ ] Revisar SP 1 (alta de animal)
- [ ] Todos los integrantes: script de la maestra y luego proyecto_refugio.sql

## Pruebas
- [ ] Los 5 filtros solos y combinados
- [ ] Alta, modificación y baja de animal
- [ ] Adopción completa: solicitar, aprobar, entregar
- [ ] Errores a propósito (jaula de otra especie, animal no disponible)
- [ ] Cada integrante lo prueba en su computadora


## Clonar el repositorio
```bash
git clone https://github.com/Rival2j/ProyeSix
```

## Crear su .env
 ### Ejemplo de .env
 ``` 
DB_SERVER=localhost
DB_PORT=1433
DB_NAME=RefugioMascotas
DB_USER=sa
DB_PASSWORD=password
PORT=3001
```

## instalar dependencias
```bash
npm install
```
