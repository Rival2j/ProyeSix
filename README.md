# ProyeSix - Refugio de Mascotas

Aplicación web para administrar un refugio de mascotas: animales, adopciones y adoptantes.
Node.js + Express en el servidor, Supabase (PostgreSQL) como base de datos (listo para Vercel) y HTML/CSS/JavaScript en el navegador.

## Cómo correrlo

### 1. Clonar el repositorio
```bash
git clone https://github.com/Rival2j/ProyeSix
cd ProyeSix
```

### 2. Instalar dependencias
```bash
npm install
```

### 3. Crear su .env
Crear un archivo `.env` en la raíz (puedes copiar `.env.example`, no se sube a Git) con la cadena de conexión de **Supabase** (en *Project Settings → Database → Connect → Connection String*, modo **Transaction pooler** o **Session pooler**):
```
DATABASE_URL=postgresql://postgres.TU_PROJECT_REF:TU_PASSWORD@aws-0-REGION.pooler.supabase.com:6543/postgres
PORT=3001
```

### 4. Crear la base de datos en Supabase
En el **SQL Editor** de Supabase, ejecutar en este orden:
1. `schema_supabase.sql` (crea las tablas, llaves, índices y restricciones `CHECK`).
2. `proyecto_refugio.sql` (crea los stored procedures en PL/pgSQL e inserta los datos de prueba).

### 5. Iniciar el servidor en local
```bash
node index.js
```
Abrir `http://localhost:3001`.

### 6. Desplegar en Vercel
1. Conectar el repositorio (o esta rama) en Vercel.
2. En **Settings → Environment Variables**, agregar `DATABASE_URL` con la URL del pooler de Supabase.
3. Desplegar (Vercel usa `vercel.json` y `api/index.js` automáticamente).

## Pantallas
- [ ] Portada
- [ ] Búsqueda de animales (consulta dinámica con 5 filtros)
- [ ] Registro de animales (alta, modificación y baja)
- [ ] Adopciones (solicitar, aprobar, rechazar, cancelar y entregar)
- [ ] Registro de adoptantes

## API

| Método | Ruta | Qué hace |
|---|---|---|
| GET | `/catalogos` | Especies, razas, jaulas y adoptantes para los select |
| GET | `/animales` | Consulta dinámica (filtros: nombre, especie, sexo, estado, jaula) |
| GET | `/animales/:id` | Un animal por ID |
| POST | `/animales` | Alta (`sp_InsertarAnimal`) |
| PUT | `/animales/:id` | Modificación |
| DELETE | `/animales/:id` | Baja |
| GET | `/adopciones` | Lista de adopciones |
| GET | `/adopciones/:id` | Una adopción por ID |
| POST | `/adopciones` | Solicitud de adopción (`sp_RegistrarAdopcion`) |
| PUT | `/adopciones/:id` | Aprobar, rechazar, cancelar o entregar (`sp_ResolverAdopcion`) |
| POST | `/adoptantes` | Alta de adoptante (`sp_InsertarAdoptante`) |

## TODO

### index.js (servidor)
- [x] Manejo de errores (`manejarError`) y `MSG_ANIMAL`
- [x] `paramsAnimal`
- [x] `GET /catalogos`
- [x] `GET /animales` (consulta dinámica con 5 filtros)
- [x] `GET /animales/:id`
- [x] `POST /animales` (sp_InsertarAnimal)
- [x] `PUT /animales/:id`
- [x] `DELETE /animales/:id`
- [x] `GET /adopciones`
- [x] `GET /adopciones/:id`
- [ ] `POST /adopciones` (sp_RegistrarAdopcion)
- [ ] `PUT /adopciones/:id` (sp_ResolverAdopcion)
- [ ] `POST /adoptantes` (sp_InsertarAdoptante)

### app.js (frontend)
- [x] Variables del inicio (`apiURL`, `adopcionesURL`, `adoptantesURL`, `catalogos`)
- [x] `sanitize` y `llenarSelect`
- [x] `cargarCatalogos` y `actualizarDependientes`
- [x] `getAnimales` (consulta dinámica, tarjetas con `appendChild`)
- [x] `guardarAnimal` (POST o PUT según haya id)
- [x] `actualizarAnimal(id)` y `eliminarAnimal(id)`
- [x] `limpiarCampos` y `limpiarFiltros`
- [x] Adopciones: `getAdopciones`, `registrarAdopcion`, `resolverAdopcion`
- [x] `refrescar` e `iniciar`
- [ ] `registrarAdoptante()` (y recargar los catálogos después del alta)
- [ ] Separar el JS por pantalla (o validar que cada elemento exista antes de usarlo), porque `iniciar()` busca elementos de todas las pantallas

### HTML y CSS
- [x] Nombres del HTML actualizados (`getAnimales`)
- [x] Estados escritos directo en el HTML
- [x] Favicon
- [x] Diseño en style.css
- [ ] Separar en pantallas: portada, búsqueda de animales, registro de animales, adopciones y adoptantes
- [ ] Formulario para registrar adoptante (campos obligatorios con `required`)
- [ ] Menú de navegación en todas las pantallas
- [ ] Etiquetas semánticas (`form`, `nav`, `article`, `footer`)
- [ ] Validaciones y mensajes amigables
- [ ] Revisar que todos los id coincidan con los de app.js

### Base de datos
- [x] Revisados SP 2 y SP 3
- [ ] Revisar SP 1 (alta de animal)
- [ ] Agregar `sp_InsertarAdoptante` a `proyecto_refugio.sql`
- [ ] Todos los integrantes: script de la maestra y luego `proyecto_refugio.sql`

### Pruebas
- [ ] Los 5 filtros solos y combinados
- [ ] Alta, modificación y baja de animal
- [ ] Registro de adoptante
- [ ] Adopción completa: solicitar, aprobar, entregar
- [ ] Errores a propósito (jaula de otra especie, animal no disponible)
- [ ] Cada integrante lo prueba en su computadora

### Repositorio y entrega
- [ ] `.gitignore` (node_modules y .env)
- [ ] Carpeta de Drive con manual en PDF y DOCX
- [ ] Video demo (12 a 15 min, con todos los integrantes)
