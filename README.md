# TODO

## APIS
### GET
- [x] Catalogos
- [x] Animales (consulta dinamica)
- [x] Animales (por id)
- [x] Adopciones
- [ ] Catalogos (para los select de los formularios)
### PUT
- [x] Animales (por id)
- [ ] Adopcopnes (por id) 
### POST
- [x] Animales
- [ ] Adopciones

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
--- - 

> [!IMPORTANT]
> * REVISAR EL SQL Y LA BD DE LA MAESTRA PARA HACER LAS APIS
> * Revisar index.js (apis)

--- -

### Ejemplo api get adopciones
```javascript
app.get('/adopciones', async (req, res) => {
  try {
    const pool = await poolPromise;
    const result = await pool.request().query(`
      SELECT ad.IdAdopcion, an.Nombre AS Animal, CONCAT(p.Nombre,' ',p.ApellidoPaterno) AS Adoptante,
             ad.FechaSolicitud, ad.FechaResolucion, ad.EstadoAdopcion, ad.Observaciones
      FROM Adopciones ad
      JOIN Animales an   ON an.IdAnimal = ad.IdAnimal
      JOIN Adoptantes p  ON p.IdAdoptante = ad.IdAdoptante
      ORDER BY ad.IdAdopcion DESC`);
    res.json({ datos: result.recordset });
  } catch (err) { manejarError(res, err); }
});
```
