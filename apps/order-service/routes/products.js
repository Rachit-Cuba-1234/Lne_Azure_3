'use strict'

const COLUMNS = 'id, name, price::float8 AS price, description, image'
const id = { type: 'integer', minimum: 1, maximum: 2147483647 }
const idParams = { type: 'object', properties: { id } }
const text = { type: 'string', pattern: '\\S' }
const product = {
  name: text,
  price: { type: 'number', minimum: 0, maximum: 99999999 },
  description: text,
  image: text
}
const required = Object.keys(product)
const bodyLimit = 10 * 1024 * 1024 // images may be sent as base64

module.exports = async function (fastify, opts) {
  fastify.get('/products', async function () {
    const { rows } = await fastify.db.query(`SELECT ${COLUMNS} FROM products ORDER BY id`)
    return rows
  })

  fastify.get('/products/:id', { schema: { params: idParams } }, async function (request, reply) {
    const { rows } = await fastify.db.query(`SELECT ${COLUMNS} FROM products WHERE id = $1`, [request.params.id])
    return rows[0] || reply.notFound()
  })

  fastify.post('/products', {
    bodyLimit, schema: { body: { type: 'object', required, properties: product } }
  }, async function (request) {
    const { name, price, description, image } = request.body
    const { rows } = await fastify.db.query(
      `INSERT INTO products (name, price, description, image) VALUES ($1, $2, $3, $4) RETURNING ${COLUMNS}`,
      [name, price, description, image])
    return rows[0]
  })

  fastify.put('/products', {
    bodyLimit, schema: { body: { type: 'object', required: ['id', ...required], properties: { id, ...product } } }
  }, async function (request, reply) {
    const p = request.body
    const { rows } = await fastify.db.query(
      `UPDATE products SET name = $2, price = $3, description = $4, image = $5 WHERE id = $1 RETURNING ${COLUMNS}`,
      [p.id, p.name, p.price, p.description, p.image])
    return rows[0] || reply.notFound()
  })

  fastify.delete('/products/:id', { schema: { params: idParams } }, async function (request, reply) {
    const { rowCount } = await fastify.db.query('DELETE FROM products WHERE id = $1', [request.params.id])
    return rowCount ? reply.code(204).send() : reply.notFound()
  })
}
