'use strict'

const fp = require('fastify-plugin')
const { Pool } = require('pg')
const seedProducts = require('../seed-products.json')

const SCHEMA = `
  CREATE TABLE IF NOT EXISTS products (
    id          serial PRIMARY KEY,
    name        text NOT NULL,
    price       numeric(10,2) NOT NULL CHECK (price >= 0),
    description text NOT NULL,
    image       text NOT NULL
  );
  CREATE TABLE IF NOT EXISTS orders (
    id          serial PRIMARY KEY,
    customer_id text NOT NULL,
    items       jsonb NOT NULL,
    status      int NOT NULL DEFAULT 0, -- 0 = pending, 1 = completed
    created_at  timestamptz NOT NULL DEFAULT now()
  );`

async function initSchema (pool) {
  const client = await pool.connect()
  try {
    await client.query('BEGIN')
    // Only one replica creates and seeds the tables at a time
    await client.query('SELECT pg_advisory_xact_lock(1)')
    await client.query(SCHEMA)
    const { rows } = await client.query('SELECT count(*)::int AS n FROM products')
    if (rows[0].n === 0) {
      for (const p of seedProducts) {
        await client.query(
          'INSERT INTO products (name, price, description, image) VALUES ($1, $2, $3, $4)',
          [p.name, p.price, p.description, p.image])
      }
    }
    await client.query('COMMIT')
  } catch (err) {
    await client.query('ROLLBACK').catch(() => {})
    throw err
  } finally {
    client.release()
  }
}

// Connection comes from the standard PGHOST / PGUSER / PGPASSWORD / PGDATABASE / PGSSLMODE
// variables (Kubernetes secret "order-db", filled from Key Vault by pipeline 04).
// If the database is unreachable the process exits and Kubernetes restarts it.
module.exports = fp(async function (fastify) {
  const pool = new Pool({ connectionTimeoutMillis: 8000 })
  pool.on('error', (err) => fastify.log.error(err, 'idle database connection failed'))
  fastify.addHook('onClose', () => pool.end())
  await initSchema(pool)
  fastify.decorate('db', pool)
})
