const express = require('express');
const { sql, poolPromise } = require('./db');

const app = express();
app.use(express.json());
app.use(express.static('public'));

// ---------- Manejo de errores de SQL Server ----------
function manejarError(res, err, msgFK) {
  console.error(err.number, err.message);
  let status = 500, mensaje = err.message;
  if (err.number === 547) { status = 400; mensaje = msgFK || 'Restricción violada: ' + err.message; }
  else if (err.number === 2601 || err.number === 2627) { status = 400; mensaje = 'Registro duplicado: ' + err.message; }
  else if (err.number >= 50000) status = 400;   // errores lanzados con THROW en los stored procedures
  res.status(status).json({ mensaje });
}
const MSG_ANIMAL = 'Datos inválidos: la raza o la jaula no corresponde a la especie, o un valor incumple una regla.'; // error al actualizar o insertar

app.get('/catalogos',async(req,res) => {
  try{
  const pool = await poolPromise;
  const [e, r, j, a] = await Promise.all([
  pool.request().query(`SELECT IdEspecie, NombreEspecie From Especies e ORDER BY IdEspecie`),
  pool.request().query(`SELECT IdRaza, IdEspecie, NombreRaza FROM Razas r ORDER BY IdRaza`),
  pool.request().query(`SELECT IdJaula, IdEspecie, CodigoJaula FROM Jaulas j ORDER BY IdJaula`),
  pool.request().query(`SELECT IdAdoptante, CONCAT(Nombre,' ',ApellidoPaterno) AS NombreCompleto FROM Adoptantes ORDER BY Nombre`) ]);
  res.json({especies: e.recordset, razas: r.recordset, jaulas: j.recordset, adoptantes: a.recordset });
  }catch(err){ manejarError(res,err);}
});

function paramsAnimal(r,b){
  return r
  .input('Nombre',sql.VarChar(40), b.nombre)
  .input('IdEspecie', sql.TinyInt,b.especie)
  .input('IdRaza', sql.Int, b.raza || null)
  .input('IdJaula',sql.Int, b.jaula || null)
  .input('Sexo',sql.Char(1), b.sexo)
  .input('FechaNacimiento', sql.Date, b.fechaNacimiento || null)
  .input('PesoKg',sql.Decimal(5,2),b.pesoKg || null)
  .input('Tamano', sql.VarChar(10), b.tamano || null)
  .input('Color', sql.VarChar(40), b.color || null)
  .input('Estado',sql.VarChar(18),b.estado || 'DISPONIBLE')
  .input('Observaciones',sql.VarChar(500), b.observaciones || null);
}

// ---------- BAJA (DELETE) ----------
app.delete('/animales/:id', async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().input('Id', sql.Int, req.params.id)
      .query('DELETE FROM Animales WHERE IdAnimal = @Id');
    if (result.rowsAffected[0] === 0) return res.status(404).json({ mensaje: 'Animal no encontrado.' });
    res.json({ mensaje: 'Animal eliminado correctamente' });
  } catch (err) { manejarError(res, err, 'No se puede eliminar: el animal tiene adopciones, vacunas o consultas registradas.'); }
});

// ---------- ALTA (stored procedure) ----------
app.post('/animales', async (req, res) => {
  try {
    const pool = await poolPromise;
    await paramsAnimal(pool.request(), req.body).execute('sp_InsertarAnimal');
    res.status(201).json({ mensaje: 'Animal agregado correctamente' });
  } catch (err) { manejarError(res, err, MSG_ANIMAL); }
});

// ---------- MODIFICACIÓN (UPDATE) ----------
app.put('/animales/:id', async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await paramsAnimal(pool.request(), req.body)
      .input('Id', sql.Int, req.params.id)
      .query(`UPDATE Animales SET Nombre=@Nombre, IdEspecie=@IdEspecie, IdRaza=@IdRaza, IdJaula=@IdJaula,
                Sexo=@Sexo, FechaNacimiento=@FechaNacimiento, PesoKg=@PesoKg, Tamano=@Tamano,
                Color=@Color, Estado=@Estado, Observaciones=@Observaciones
              WHERE IdAnimal=@Id`);
    if (result.rowsAffected[0] === 0) return res.status(404).json({ mensaje: 'Animal no encontrado.' });
    res.json({ mensaje: 'Animal actualizado correctamente' });
  } catch (err) { manejarError(res, err, MSG_ANIMAL); }
});

// api get (adopciones)
app.get('/adopciones', async(req,res)=>{
  try{
    const pool = await poolPromise;
    const result = await pool.request().query(`
    SELECT ad.IdAdopcion, an.Nombre AS Animal, concat(ap.Nombre,' ',ap.ApellidoPaterno) AS Adoptante,
    ad.FechaSolicitud, ad.FechaResolucion, ad.EstadoAdopcion, ad.Observaciones
    FROM Adopciones ad
    JOIN Animales an ON an.IdAnimal = ad.IdAnimal
    JOIN Adoptantes ap ON ap.IdAdoptante = ad.IdAdoptante
    ORDER BY ad.idAdopcion DESC`);
    res.json({datos: result.recordset});
  }catch (err){ manejarError(res,err)}
});

// api get (adopciones por id)
app.get('/adopciones/:id', async(req,res) => {
  try{
    const pool = await poolPromise;
    const result = await pool.request().input('Id',sql.Int, req.params.id).query(`
    SELECT *
    FROM Adopciones
    WHERE IdAdopcion = @Id`);
    if ( result.recordset.length === 0) return res.status(404).json({mensaje: 'no encontrado'});
      res.json(result.recordset[0])
  }catch(err){manejarError(res,err);}
});

// api post (adopciones) - stored procedure
app.post('/adopciones', async (req, res) => {
  try {
    const pool = await poolPromise;

    await pool.request()
      .input('nombreAnimal', sql.VarChar(40), req.body.nombreAnimal)
      .input('IdAdoptante', sql.Int, req.body.idAdoptante)
      .input('Observaciones', sql.VarChar(500), req.body.observaciones || null)
      .execute('sp_RegistrarAdopcion');
    res.status(201).json({ mensaje: 'Solicitud de adopción registrada' });
  } catch (err) { manejarError(res, err, 'El animal o el adoptante no existe, o el animal ya tiene una adopción en proceso.'); }
});

// api put (adopciones) - stored procedure
app.put('/adopciones/:id', async (req, res) => {
  try {
    const pool = await poolPromise;
    await pool.request()
      .input('IdAdopcion', sql.Int, req.params.id)
      .input('ResultadoEstadoAdopcion', sql.VarChar(15), req.body.resultado)
      .execute('sp_ResolverAdopcion');
    res.json({ mensaje: 'Adopción actualizada: ' + req.body.resultado });
  } catch (err) { manejarError(res, err); }
});

// api get (animales por id)
app.get('/animales/:id', async(req,res) => {
  try{
    const pool = await poolPromise;
    const result = await pool.request().input('Id',sql.Int, req.params.id).query(`
    SELECT *
    FROM Animales
    WHERE IdAnimal = @Id`);
    if ( result.recordset.length === 0) return res.status(404).json({mensaje: 'Animal no encontrado'});
      res.json(result.recordset[0])
  }catch(err){manejarError(res,err,MSG_ANIMAL);}
});

// api get (parametrizada)
app.get('/animales', async(req,res) => {
  try{
    const {nombre,especie,sexo,estado,jaula} = req.query;
    const r = (await poolPromise).request();
    let where = '' // para concatenar los filtros/parametros 
    if (nombre) { where += ' AND a.nombre like @nombre'; r.input('nombre',sql.VarChar(40), `${nombre}%`);}
    if (especie) { where += ' AND a.IdEspecie = @especie'; r.input('especie', sql.TinyInt,parseInt(especie));}
    if (sexo) { where += ' AND a.Sexo = @sexo'; r.input('sexo',sql.Char(1), sexo); }
    if (estado) { where += ' And a.Estado = @estado'; r.input('estado',sql.VarChar(18), estado);}
    if (jaula) { where += ' And a.IdJaula = @jaula'; r.input('jaula',sql.Int,parseInt(jaula));}

    const result = await r.query(`
    SELECT a.*, e.NombreEspecie, rz.NombreRaza, j.CodigoJaula 
    FROM Animales a
    JOIN Especies e ON e.IdEspecie = a.IdEspecie
    LEFT Join Razas rz ON rz.IdRaza = a.IdRaza
    LEFT Join Jaulas j ON j.IdJaula = a.IdJaula
    WHERE 1=1 ${where} ORDER BY a.IdAnimal`); // LEFT JOIN para no dejar afuera los que no tengan jaula o raza 
			  // where 1=1 (SIEMPRE TRUE) Para concatenar los parametros/condiciones
    res.json({datos: result.recordset});
  }catch(err){ manejarError(res,err);}
});

// api post (adoptantes)
app.post('/adoptantes', async (req, res) => {
  try {
    const pool = await poolPromise;
    const b = req.body;
    await pool.request()
      .input('Nombre', sql.VarChar(60), b.nombre)
      .input('ApellidoPaterno', sql.VarChar(40), b.apellidoPaterno)
      .input('ApellidoMaterno', sql.VarChar(40), b.apellidoMaterno || null)
      .input('Telefono', sql.VarChar(15), b.telefono)
      .input('Correo', sql.VarChar(100), b.correo || null)
      .input('Calle', sql.VarChar(80), b.calle)
      .input('Numero', sql.VarChar(12), b.numero)
      .input('Colonia', sql.VarChar(60), b.colonia)
      .input('CodigoPostal', sql.Char(5), b.codigoPostal)
      .input('Ciudad', sql.VarChar(60), b.ciudad)
      .input('Estado', sql.VarChar(60), b.estado)
      .execute('sp_InsertarAdoptante');
    res.status(201).json({ mensaje: 'Adoptante registrado correctamente' });
  } catch (err) { manejarError(res, err, 'Revisa los datos: el teléfono, el código postal o el correo no tienen un formato válido.'); }
});

// Servidor
const PUERTO = process.env.PORT || 3001;
app.listen(PUERTO, () => console.log('Servidor en http://localhost:' + PUERTO));
