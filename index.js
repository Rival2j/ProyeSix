const express = require('express');
const { sql, poolPromise } = require('./db');
const { pool } = require('mssql');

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
    const result =await pool.request().query(`
    SELECT ad.idAdopcion, an.Nombre AS Animal, concat(ap.Nombre,' ',ap.ApellidoPaterno) AS Adoptante,
    ad.FechaSolicitud AS FechaSol, ad.FechaResolucion AS FechaRes, ad.EstadoAdopcion, ad.Observaciones
    FROM Adopciones ad
    JOIN Animales an ON an.IdAnimal = ad.IdAnimal
    JOIN Adoptantes ap ON ap.IdAdoptante = ad.IdAdoptante
    ORDER BY ad.idAdopcion DESC`);
    res.json({datos: result.recordset});
  }catch (err){ manejarError(res,err)}
});

// api get (animales por id)
app.get('/animales/:id', async(req,res) => {
  try{
    const pool = await poolPromise;
    const result = await pool.request().input('Id',sql.Int, req.params.id).query(`
    SELECT *
    FROM Animales
    WHERE IdAnimal = @Id`);
    if ( result.recordset === 0) return res.status(404).json({mensaje: 'Animal no encontrado'});
      res.json(result.recordset[0])
  }catch(err){manejarError(res,err,MSG_ANIMAL);}
});

// Servidor
const PUERTO = process.env.PORT || 3001;
app.listen(PUERTO, () => console.log('Servidor en http://localhost:' + PUERTO));
