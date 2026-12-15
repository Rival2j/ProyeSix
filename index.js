const path = require('path');
const express = require('express');
const { pool } = require('./db');

const app = express();
app.use(express.json());

app.use((req, res, next) => {
  if (req.url.startsWith('/api/')) req.url = req.url.slice(4);
  next();
});
app.use(express.static(path.join(__dirname, 'public')));

// ---------- Manejo de errores de PostgreSQL / Supabase ----------
function manejarError(res, err, msgFK) {
  console.error(err.code, err.message);
  let status = 500;
  let mensaje = err.message;

  if (err.code === '23503' || err.code === '23514' || err.code === '23502') {
    status = 400;
    mensaje = msgFK || 'Restricción violada: ' + err.message;
  } else if (err.code === '23505') {
    status = 400;
    mensaje = 'Registro duplicado: ' + err.message;
  } else if (err.code === '22P02' || err.code === '22001' || err.code === '22007' || err.code === '22008') {
    status = 400;
    mensaje = msgFK || 'Formato de dato inválido: ' + err.message;
  } else if (err.code && err.code.startsWith('P0')) {
    status = 400; // errores lanzados con RAISE EXCEPTION en los stored procedures
  }

  res.status(status).json({ mensaje });
}

const MSG_ANIMAL = 'Datos inválidos: la raza o la jaula no corresponde a la especie, o un valor incumple una regla.';

function parseIntOrNull(val) {
  if (val === undefined || val === null || val === '') return null;
  const n = parseInt(val, 10);
  return Number.isNaN(n) ? null : n;
}

function parseFloatOrNull(val) {
  if (val === undefined || val === null || val === '') return null;
  const n = Number(val);
  return Number.isNaN(n) ? null : n;
}

function animalParams(b) {
  return [
    b.nombre,
    parseInt(b.especie, 10),
    parseIntOrNull(b.raza),
    parseIntOrNull(b.jaula),
    b.sexo,
    b.fechaNacimiento || null,
    parseFloatOrNull(b.pesoKg),
    b.tamano || null,
    b.color || null,
    b.estado || 'DISPONIBLE',
    b.observaciones || null
  ];
}

app.get('/catalogos', async (req, res) => {
  try {
    const [e, r, j, a] = await Promise.all([
      pool.query('SELECT idespecie AS "IdEspecie", nombreespecie AS "NombreEspecie" FROM especies ORDER BY idespecie'),
      pool.query('SELECT idraza AS "IdRaza", idespecie AS "IdEspecie", nombreraza AS "NombreRaza" FROM razas ORDER BY idraza'),
      pool.query('SELECT idjaula AS "IdJaula", idespecie AS "IdEspecie", codigojaula AS "CodigoJaula" FROM jaulas ORDER BY idjaula'),
      pool.query(`SELECT idadoptante AS "IdAdoptante", CONCAT(nombre, ' ', apellidopaterno) AS "NombreCompleto" FROM adoptantes ORDER BY nombre`)
    ]);
    res.json({ especies: e.rows, razas: r.rows, jaulas: j.rows, adoptantes: a.rows });
  } catch (err) {
    manejarError(res, err);
  }
});

// ---------- BAJA (DELETE) ----------
app.delete('/animales/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (Number.isNaN(id)) return res.status(400).json({ mensaje: 'ID de animal inválido.' });
    const result = await pool.query('DELETE FROM animales WHERE idanimal = $1', [id]);
    if (result.rowCount === 0) return res.status(404).json({ mensaje: 'Animal no encontrado.' });
    res.json({ mensaje: 'Animal eliminado correctamente' });
  } catch (err) {
    manejarError(res, err, 'No se puede eliminar: el animal tiene adopciones, vacunas o consultas registradas.');
  }
});

// ---------- ALTA (stored procedure) ----------
app.post('/animales', async (req, res) => {
  try {
    await pool.query(
      `CALL sp_insertar_animal(
        $1::varchar, $2::smallint, $3::integer, $4::integer, $5::char(1),
        $6::date, $7::numeric, $8::varchar, $9::varchar, $10::varchar, $11::varchar
      )`,
      animalParams(req.body)
    );
    res.status(201).json({ mensaje: 'Animal agregado correctamente' });
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// ---------- MODIFICACIÓN (UPDATE) ----------
app.put('/animales/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (Number.isNaN(id)) return res.status(400).json({ mensaje: 'ID de animal inválido.' });
    const result = await pool.query(
      `UPDATE animales
       SET nombre = $1, idespecie = $2, idraza = $3, idjaula = $4,
           sexo = $5, fechanacimiento = $6, pesokg = $7, tamano = $8,
           color = $9, estado = $10, observaciones = $11
       WHERE idanimal = $12`,
      [...animalParams(req.body), id]
    );
    if (result.rowCount === 0) return res.status(404).json({ mensaje: 'Animal no encontrado.' });
    res.json({ mensaje: 'Animal actualizado correctamente' });
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// api get (adopciones)
app.get('/adopciones', async (req, res) => {
  try {
    const result = await pool.query(`
      SELECT ad.idadopcion AS "IdAdopcion",
             an.nombre AS "Animal",
             CONCAT(ap.nombre, ' ', ap.apellidopaterno) AS "Adoptante",
             ad.fechasolicitud AS "FechaSolicitud",
             ad.fecharesolucion AS "FechaResolucion",
             ad.estadoadopcion AS "EstadoAdopcion",
             ad.observaciones AS "Observaciones"
      FROM adopciones ad
      JOIN animales an ON an.idanimal = ad.idanimal
      JOIN adoptantes ap ON ap.idadoptante = ad.idadoptante
      ORDER BY ad.idadopcion DESC
    `);
    res.json({ datos: result.rows });
  } catch (err) {
    manejarError(res, err);
  }
});

// api get (adopciones por id)
app.get('/adopciones/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (Number.isNaN(id)) return res.status(400).json({ mensaje: 'ID de adopción inválido.' });
    const result = await pool.query(`
      SELECT idadopcion AS "IdAdopcion",
             idanimal AS "IdAnimal",
             idadoptante AS "IdAdoptante",
             fechasolicitud AS "FechaSolicitud",
             fecharesolucion AS "FechaResolucion",
             estadoadopcion AS "EstadoAdopcion",
             observaciones AS "Observaciones"
      FROM adopciones
      WHERE idadopcion = $1
    `, [id]);
    if (result.rows.length === 0) return res.status(404).json({ mensaje: 'no encontrado' });
    res.json(result.rows[0]);
  } catch (err) {
    manejarError(res, err);
  }
});

// api post (adopciones) - stored procedure
app.post('/adopciones', async (req, res) => {
  try {
    await pool.query(
      'CALL sp_registrar_adopcion($1::integer, $2::integer, $3::varchar)',
      [parseInt(req.body.idAnimal, 10), parseInt(req.body.idAdoptante, 10), req.body.observaciones || null]
    );
    res.status(201).json({ mensaje: 'Solicitud de adopción registrada' });
  } catch (err) {
    manejarError(res, err, 'El animal o el adoptante no existe, o el animal ya tiene una adopción en proceso.');
  }
});

// api put (adopciones) - stored procedure
app.put('/adopciones/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (Number.isNaN(id)) return res.status(400).json({ mensaje: 'ID de adopción inválido.' });
    await pool.query(
      'CALL sp_resolver_adopcion($1::integer, $2::varchar)',
      [id, req.body.resultado]
    );
    res.json({ mensaje: 'Adopción actualizada: ' + req.body.resultado });
  } catch (err) {
    manejarError(res, err);
  }
});

// api get (animales por id)
app.get('/animales/:id', async (req, res) => {
  try {
    const id = parseInt(req.params.id, 10);
    if (Number.isNaN(id)) return res.status(400).json({ mensaje: 'ID de animal inválido.' });
    const result = await pool.query(`
      SELECT idanimal AS "IdAnimal",
             nombre AS "Nombre",
             idespecie AS "IdEspecie",
             idraza AS "IdRaza",
             idjaula AS "IdJaula",
             sexo AS "Sexo",
             fechanacimiento AS "FechaNacimiento",
             fechaingreso AS "FechaIngreso",
             pesokg AS "PesoKg",
             tamano AS "Tamano",
             color AS "Color",
             senasparticulares AS "SenasParticulares",
             estado AS "Estado",
             observaciones AS "Observaciones"
      FROM animales
      WHERE idanimal = $1
    `, [id]);
    if (result.rows.length === 0) return res.status(404).json({ mensaje: 'Animal no encontrado' });
    res.json(result.rows[0]);
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// api get (parametrizada)
app.get('/animales', async (req, res) => {
  try {
    const { nombre, especie, sexo, estado, jaula } = req.query;
    const condiciones = [];
    const valores = [];
    const agregarFiltro = (sqlExpr, valor) => {
      valores.push(valor);
      condiciones.push(`${sqlExpr} $${valores.length}`);
    };

    if (nombre) agregarFiltro('a.nombre ILIKE', `%${nombre}%`);
    if (especie) agregarFiltro('a.idespecie =', parseInt(especie, 10));
    if (sexo) agregarFiltro('a.sexo =', sexo);
    if (estado) agregarFiltro('a.estado =', estado);
    if (jaula) agregarFiltro('a.idjaula =', parseInt(jaula, 10));

    const where = condiciones.length ? `WHERE ${condiciones.join(' AND ')}` : '';
    const result = await pool.query(
      `SELECT a.idanimal AS "IdAnimal",
              a.nombre AS "Nombre",
              a.idespecie AS "IdEspecie",
              a.idraza AS "IdRaza",
              a.idjaula AS "IdJaula",
              a.sexo AS "Sexo",
              a.fechanacimiento AS "FechaNacimiento",
              a.fechaingreso AS "FechaIngreso",
              a.pesokg AS "PesoKg",
              a.tamano AS "Tamano",
              a.color AS "Color",
              a.senasparticulares AS "SenasParticulares",
              a.estado AS "Estado",
              a.observaciones AS "Observaciones",
              e.nombreespecie AS "NombreEspecie",
              rz.nombreraza AS "NombreRaza",
              j.codigojaula AS "CodigoJaula"
       FROM animales a
       JOIN especies e ON e.idespecie = a.idespecie
       LEFT JOIN razas rz ON rz.idraza = a.idraza
       LEFT JOIN jaulas j ON j.idjaula = a.idjaula
       ${where}
       ORDER BY a.idanimal`,
      valores
    );
    res.json({ datos: result.rows });
  } catch (err) {
    manejarError(res, err);
  }
});

// api post (adoptantes)
app.post('/adoptantes', async (req, res) => {
  try {
    const b = req.body;
    await pool.query(
      `CALL sp_insertar_adoptante(
        $1::varchar, $2::varchar, $3::varchar, $4::varchar, $5::varchar,
        $6::varchar, $7::varchar, $8::varchar, $9::char(5), $10::varchar, $11::varchar
      )`,
      [
        b.nombre,
        b.apellidoPaterno,
        b.apellidoMaterno || null,
        b.telefono,
        b.correo || null,
        b.calle,
        b.numero,
        b.colonia,
        b.codigoPostal,
        b.ciudad,
        b.estado
      ]
    );
    res.status(201).json({ mensaje: 'Adoptante registrado correctamente' });
  } catch (err) {
    manejarError(res, err, 'Revisa los datos: el teléfono, el código postal o el correo no tienen un formato válido.');
  }
});


app.use((req, res) => {
  if (req.accepts(['json', 'html']) === 'html') {
    return res.status(404).sendFile(path.join(__dirname, 'public', '404.html'));
  }
  res.status(404).json({ mensaje: 'Recurso no encontrado' });
});




// Servidor local (en Vercel se exporta la app sin listen)
if (require.main === module) {
  const PUERTO = process.env.PORT || 3001;
  app.listen(PUERTO, () => console.log('Servidor en http://localhost:' + PUERTO));
}

module.exports = app;
