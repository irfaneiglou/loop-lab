const test = require("node:test");
const assert = require("node:assert");
const { subtotal, total } = require("../src/cart");

test("subtotal sums line totals", () => {
  assert.strictEqual(subtotal([{ price: 10, qty: 2 }, { price: 5, qty: 1 }]), 25);
});

test("total with tax and no discount", () => {
  assert.strictEqual(total([{ price: 100, qty: 1 }], { taxRate: 0.1 }), 110);
});