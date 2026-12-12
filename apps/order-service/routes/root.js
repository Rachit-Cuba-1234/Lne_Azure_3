'use strict'

const id = { type: 'integer', minimum: 1, maximum: 2147483647 }
const idParams = { type: 'object', properties: { id } }

const orderBody = {
  type: 'object',
  required: ['customerId', 'items'],
  properties: {
    customerId: { type: 'string', minLength: 1 },
    items: {
      type: 'array',
      minItems: 1,
      items: {
        type: 'object',
        required: ['productId', 'quantity'],
        properties: { productId: id, quantity: { type: 'integer', minimum: 1 } }
      }
    }
  }
}

const toOrder = (row) => ({
  orderId: String(row.id),
  customerId: row.customer_id,
  items: row.items,
  status: row.status
})

module.exports = async function (fastify, opts) {
  // Place an order (store-front)
  fastify.post('/', { schema: { body: orderBody } }, async function (request, reply) {
    const { customerId, items } = request.body
    const { rows } = await fastify.db.query(
      'SELECT id, price::float8 AS price FROM products WHERE id = ANY($1::int[])',
      [items.map((i) => i.productId)])
    const prices = new Map(rows.map((p) => [p.id, p.price]))
    if (items.some((i) => !prices.has(i.productId))) {
      return reply.badRequest('Order contains an unknown product')
    }
    // Prices come from the database, not from the browser
    const lines = items.map(({ productId, quantity }) => ({ productId, quantity, price: prices.get(productId) }))
    const result = await fastify.db.query(
      'INSERT INTO orders (customer_id, items) VALUES ($1, $2) RETURNING *',
      [customerId, JSON.stringify(lines)])
    return reply.code(201).send(toOrder(result.rows[0]))
  })

  // Pending orders (store-admin)
  fastify.get('/order/fetch', async function () {
    const { rows } = await fastify.db.query('SELECT * FROM orders WHERE status = 0 ORDER BY id')
    return rows.map(toOrder)
  })

  fastify.get('/order/:id', { schema: { params: idParams } }, async function (request, reply) {
    const { rows } = await fastify.db.query('SELECT * FROM orders WHERE id = $1', [request.params.id])
    return rows.length ? toOrder(rows[0]) : reply.notFound()
  })

  // Change the status of an order (store-admin "Complete Order")
  fastify.put('/order', {
    schema: {
      body: {
        type: 'object',
        required: ['orderId', 'status'],
        properties: { orderId: id, status: { type: 'integer', minimum: 0, maximum: 2 } }
      }
    }
  }, async function (request, reply) {
    const { orderId, status } = request.body
    const { rows } = await fastify.db.query(
      'UPDATE orders SET status = $2 WHERE id = $1 RETURNING *', [orderId, status])
    return rows.length ? reply.code(202).send(toOrder(rows[0])) : reply.notFound()
  })

  fastify.get('/health', async function () {
    return { status: 'ok', version: process.env.APP_VERSION || '0.1.0' }
  })
}
