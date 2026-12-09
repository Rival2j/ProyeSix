const express = require("express");
const { sql, poolPromise } = require("./db");

const app = express();
app.use(express.json());
app.use(express.static("public"));

// ---------- Manejo de errores de SQL Server ----------
function manejarError(res, err, msgFK) {
  console.error(err.number, err.message);
  let status = 500,
    mensaje = err.message;
  if (err.number === 547) {
    status = 400;
    mensaje = msgFK || "Restricción violada: " + err.message;
  } else if (err.number === 2601 || err.number === 2627) {
    status = 400;
    mensaje = "Registro duplicado: " + err.message;
  } else if (err.number >= 50000) status = 400; // errores lanzados con THROW en los stored procedures
  res.status(status).json({ mensaje });
}
const MSG_ANIMAL =
  "Datos inválidos: la raza o la jaula no corresponde a la especie, o un valor incumple una regla."; // error al actualizar o insertar

async function paramsAnimal(r, b) {
  return r
    .input("Nombre", sql.VarChar(40), b.nombre)
    .input("IdEspecie", sql.TinyInt, b.especie)
    .input("IdRaza", sql.Int, b.raza || null)
    .input("IdJaula", sql.Int, b.jaula || null)
    .input("Sexo", sql.Char(1), b.sexo)
    .input("FechaNacimiento", sql.Date, b.fechaNacimiento || null)
    .input("PesoKg", sql.Decimal(5, 2), b.pesoKg || null)
    .input("Tamano", sql.VarChar(10), b.tamano || null)
    .input("Color", sql.VarChar(40), b.color || null)
    .input("Estado", sql.VarChar(18), b.estado || "DISPONIBLE")
    .input("Observaciones", sql.VarChar(500), b.observaciones || null);
}

// ---------- BAJA (DELETE) ----------
app.delete("/animales/:id", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool
      .request()
      .input("Id", sql.Int, req.params.id)
      .query("DELETE FROM Animales WHERE IdAnimal = @Id");
    if (result.rowsAffected[0] === 0)
      return res.status(404).json({ mensaje: "Animal no encontrado." });
    res.json({ mensaje: "Animal eliminado correctamente" });
  } catch (err) {
    manejarError(
      res,
      err,
      "No se puede eliminar: el animal tiene adopciones, vacunas o consultas registradas.",
    );
  }
});

// ---------- ALTA (stored procedure) ----------
app.post("/animales", async (req, res) => {
  try {
    const pool = await poolPromise;
    await paramsAnimal(pool.request(), req.body).execute("sp_InsertarAnimal");
    res.status(201).json({ mensaje: "Animal agregado correctamente" });
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// ---------- MODIFICACIÓN (UPDATE) ----------
app.put("/animales/:id", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await paramsAnimal(pool.request(), req.body).input(
      "Id",
      sql.Int,
      req.params.id,
    )
      .query(`UPDATE Animales SET Nombre=@Nombre, IdEspecie=@IdEspecie, IdRaza=@IdRaza, IdJaula=@IdJaula,
                Sexo=@Sexo, FechaNacimiento=@FechaNacimiento, PesoKg=@PesoKg, Tamano=@Tamano,
                Color=@Color, Estado=@Estado, Observaciones=@Observaciones
              WHERE IdAnimal=@Id`);
    if (result.rowsAffected[0] === 0)
      return res.status(404).json({ mensaje: "Animal no encontrado." });
    res.json({ mensaje: "Animal actualizado correctamente" });
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// api get (adopciones)
app.get("/adopciones", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().query(`
    SELECT ad.IdAdopcion, an.Nombre AS Animal, concat(ap.Nombre,' ',ap.ApellidoPaterno) AS Adoptante,
    ad.FechaSolicitud, ad.FechaResolucion, ad.EstadoAdopcion, ad.Observaciones
    FROM Adopciones ad
    JOIN Animales an ON an.IdAnimal = ad.IdAnimal
    JOIN Adoptantes ap ON ap.IdAdoptante = ad.IdAdoptante
    ORDER BY ad.idAdopcion DESC`);
    res.json({ datos: result.recordset });
  } catch (err) {
    manejarError(res, err);
  }
});

// api post (adopciones)
app.post("/adopciones", async (req, res) => {
  try {
    const pool = await poolPromise;
    const {
      idAnimal,
      idAdoptante,
      fechaSolicitud,
      estadoAdopcion,
      observaciones,
    } = req.body;
    const result = await pool
      .request()
      .input("IdAnimal", sql.Int, idAnimal)
      .input("IdAdoptante", sql.Int, idAdoptante)
      .input("FechaSolicitud", sql.Date, fechaSolicitud)
      .input("EstadoAdopcion", sql.VarChar(18), estadoAdopcion)
      .input("Observaciones", sql.VarChar(500), observaciones || null)
      .query(`INSERT INTO Adopciones (IdAnimal, IdAdoptante, FechaSolicitud, EstadoAdopcion, Observaciones)
              VALUES (@IdAnimal, @IdAdoptante, @FechaSolicitud, @EstadoAdopcion, @Observaciones)`);
    res.status(201).json({ mensaje: "Adopción registrada correctamente" });
  } catch (err) {
    manejarError(res, err);
  }
});

// api put (adopciones)
app.put("/adopciones/:id", async (req, res) => {
  try {
    const pool = await poolPromise;
    const { fechaResolucion, estadoAdopcion, observaciones } = req.body;
    const result = await pool
      .request()
      .input("Id", sql.Int, req.params.id)
      .input("FechaResolucion", sql.Date, fechaResolucion || null)
      .input("EstadoAdopcion", sql.VarChar(18), estadoAdopcion)
      .input("Observaciones", sql.VarChar(500), observaciones || null)
      .query(`UPDATE Adopciones SET FechaResolucion=@FechaResolucion, EstadoAdopcion=@EstadoAdopcion, Observaciones=@Observaciones
              WHERE IdAdopcion=@Id`);
    if (result.rowsAffected[0] === 0)
      return res.status(404).json({ mensaje: "Adopción no encontrada" });
    res.json({ mensaje: "Adopción actualizada correctamente" });
  } catch (err) {
    manejarError(res, err);
  }
});

// api get (animales por id)
app.get("/animales/:id", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().input("Id", sql.Int, req.params.id)
      .query(`
    SELECT *
    FROM Animales
    WHERE IdAnimal = @Id`);
    if (result.recordset.length === 0)
      return res.status(404).json({ mensaje: "Animal no encontrado" });
    res.json(result.recordset[0]);
  } catch (err) {
    manejarError(res, err, MSG_ANIMAL);
  }
});

// api get (parametrizada)
app.get("/animales", async (req, res) => {
  try {
    const { nombre, especie, sexo, estado, jaula } = req.query;
    const r = (await poolPromise).request();
    let where = ""; // para concatenar los filtros/parametros
    if (nombre) {
      where += " AND a.nombre like @nombre";
      r.input("nombre", sql.VarChar(40), `%${nombre}%`);
    }
    if (especie) {
      where += " AND a.IdEspecie = @especie";
      r.input("especie", sql.TinyInt, parseInt(especie));
    }
    if (sexo) {
      where += " AND a.Sexo = @sexo";
      r.input("sexo", sql.Char(1), sexo);
    }
    if (estado) {
      where += " And a.Estado = @estado";
      r.input("estado", sql.VarChar(18), estado);
    }
    if (jaula) {
      where += " And a.IdJaula = @jaula";
      r.input("jaula", sql.Int, parseInt(jaula));
    }

    const result = await r.query(`
    SELECT a.*, e.NombreEspecie, rz.NombreRaza, j.CodigoJaula 
    FROM Animales a
    JOIN Especies e ON e.IdEspecie = a.IdEspecie
    LEFT Join Razas rz ON rz.IdRaza = a.IdRaza
    LEFT Join Jaulas j ON j.IdJaula = a.IdJaula
    WHERE 1=1 ${where} ORDER BY a.IdAnimal`); // LEFT JOIN para no dejar afuera los que no tengan jaula o raza
    // where 1=1 (SIEMPRE TRUE) Para concatenar los parametros/condiciones
    res.json({ datos: result.recordset });
  } catch (err) {
    manejarError(res, err);
  }
});

// ---------- CATÁLOGOS para los select ----------
app.get("/catalogos/especies", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().query(`
      SELECT IdEspecie AS valor, NombreEspecie AS texto
      FROM Especies
      ORDER BY NombreEspecie`);
    res.json({ datos: result.recordset });
  } catch (err) {
    manejarError(res, err);
  }
});

app.get("/catalogos/jaulas", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().query(`
      SELECT IdJaula AS valor,
             CodigoJaula + ' - ' + Ubicacion AS texto,
             IdEspecie AS especie
      FROM Jaulas
      ORDER BY CodigoJaula`);
    res.json({ datos: result.recordset });
  } catch (err) {
    manejarError(res, err);
  }
});

app.get("/catalogos/estados", async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().query(`
      SELECT definition
      FROM sys.check_constraints
      WHERE name = 'CK_Animales_Estado'
        AND parent_object_id = OBJECT_ID('dbo.Animales')`);

    if (result.recordset.length === 0)
      return res
        .status(404)
        .json({ mensaje: "No se encontró la restricción CK_Animales_Estado." });
    res.json({ datos: estados.map((e) => ({ valor: e, texto: e })) });
  } catch (err) {
    manejarError(res, err);
  }
});

// Servidor
const PUERTO = process.env.PORT || 3001;
app.listen(PUERTO, () => console.log("Servidor en http://localhost:" + PUERTO));
