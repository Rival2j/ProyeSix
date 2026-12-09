require('dotenv').config();
const { Pool, types } = require('pg');

// Devolver columnas DATE (OID 1082) como 'YYYY-MM-DD' sin desfase por zona horaria
types.setTypeParser(1082, val => val);

const connectionString = process.env.DATABASE_URL || process.env.POSTGRES_URL;
if (!connectionString) {
  throw new Error('Falta la variable de entorno DATABASE_URL (o POSTGRES_URL) para conectar a Supabase.');
}
if (/^https?:\/\//i.test(connectionString)) {
  throw new Error('DATABASE_URL debe ser la URI de PostgreSQL (postgresql://...), no una URL https:// de API.');
}

const isLocal = /localhost|127\.0\.0\.1/.test(connectionString);

const pool = new Pool({
  connectionString,
  ssl: isLocal ? false : { rejectUnauthorized: false },
  max: 5,
  idleTimeoutMillis: 30000
});

pool.on('error', err => {
  console.error('Error inesperado en el pool de PostgreSQL:', err.message);
});

module.exports = { pool };
