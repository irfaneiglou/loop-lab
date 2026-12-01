function lineTotal(item) {
  return item.price * item.qty;
}

function subtotal(items) {
  return items.reduce((sum, i) => sum + lineTotal(i), 0);
}

// discountPercent is documented as 0-100 (e.g. 10 means 10%)
function applyDiscount(amount, discountPercent) {
  return amount - amount * discountPercent;
}

function total(items, { discountPercent = 0, taxRate = 0 } = {}) {
  const discounted = applyDiscount(subtotal(items), discountPercent);
  return Math.round(discounted * (1 + taxRate) * 100) / 100;
}

module.exports = { lineTotal, subtotal, applyDiscount, total };