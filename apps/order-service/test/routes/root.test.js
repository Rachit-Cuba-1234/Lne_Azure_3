'use strict'

// Needs a PostgreSQL database, given by the PG* environment variables.
const { test } = require('tap')
const { build } = require('../helper')

test('order lifecycle', async (t) => {
  const app = await build(t)
  const order = { customerId: 'café-1', items: [{ productId: 1, quantity: 2, price: 0.01 }] }

  let res = await app.inject({ method: 'POST', url: '/', payload: order })
  t.equal(res.statusCode, 201)
  const created = res.json()
  t.same(created.items, [{ productId: 1, quantity: 2, price: 9.99 }], 'price comes from the database')

  const pending = async () => (await app.inject('/order/fetch')).json().some((o) => o.orderId === created.orderId)
  t.ok(await pending())
  res = await app.inject({ method: 'PUT', url: '/order', payload: { ...created, status: 1 } })
  t.equal(res.statusCode, 202)
  t.notOk(await pending())
  t.equal((await app.inject(`/order/${created.orderId}`)).json().status, 1)
})

test('rejects bad orders', async (t) => {
  const app = await build(t)
  for (const payload of [
    { customerId: 'x', items: [] },
    { customerId: 'x', items: [{ productId: 999999, quantity: 1 }] },
    { customerId: 'x', items: [{ productId: 1, quantity: 0 }] }
  ]) {
    t.equal((await app.inject({ method: 'POST', url: '/', payload })).statusCode, 400)
  }
})

test('product CRUD', async (t) => {
  const app = await build(t)
  t.ok((await app.inject('/products')).json().length >= 10)
  const p = { id: 0, name: 'Toy', price: 1.5, description: 'd', image: '/placeholder.png', tags: '' }
  const created = (await app.inject({ method: 'POST', url: '/products', payload: p })).json()
  const res = await app.inject({ method: 'PUT', url: '/products', payload: { ...created, price: 2 } })
  t.equal(res.json().price, 2)
  t.equal((await app.inject({ method: 'DELETE', url: `/products/${created.id}` })).statusCode, 204)
  t.equal((await app.inject(`/products/${created.id}`)).statusCode, 404)
})
