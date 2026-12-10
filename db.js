require('dotenv').config();
const sql = require('mssql');
 
const config = {
  server: process.env.DB_SERVER,
  port: parseInt(process.env.DB_PORT),
  database: process.env.DB_NAME,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  options: {
    encrypt: false,               // sin cifrado en local
    trustServerCertificate: true  // necesario con SQL Server en Linux/local
  },
  pool: { max: 10, min: 0, idleTimeoutMillis: 30000 }
};

// Se crea el pool una sola vez y se reutiliza
const poolPromise = new sql.ConnectionPool(config)
  .connect()
  .then(pool => {
    console.log('Conectado a SQL Server');
    return pool;
  })
  .catch(err => {
    console.error('Error de conexión:', err.message);
    process.exit(1);
  });

module.exports = { sql, poolPromise };
