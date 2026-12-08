import assert from 'node:assert/strict';
import test from 'node:test';
import { planInventoryInquiryReply } from './decision.mjs';

const now = Date.parse('2026-12-08T10:00:00Z');
const pharmacyId = 'qa-pharmacy';
const items = [
  { productCode: 'A', displayName: '품목 A_(1g/1정)' },
  { productCode: 'B', displayName: '품목 B_(2g/1정)' },
];
const inventories = items.map((item, i) => ({
  ...item, pharmacyId, source: 'csv', approved: true, quantity: i * 5,
  asOf: now - 300_000,
}));
const input = {
  enabled: true, pharmacyId, items, inventories, now,
  expiresAt: now + 60_000, maxAgeMs: 21_600_000,
};

test('one or more eligible records produce source-labelled drafts including the record time', () => {
  for (const count of [1, 2]) {
    const result = planInventoryInquiryReply({ ...input, items: items.slice(0, count) });
    assert.equal(result.kind, 'inventory_draft');
    assert.deepEqual(result.items.map(({ kind }) => kind), ['record_zero', 'record_available'].slice(0, count));
    for (const item of result.items) {
      assert.equal(item.origin, 'inventory_auto');
      assert.equal(item.asOf, inventories[0].asOf);
    }
  }
});

test('any ambiguous, stale, unapproved or mismatched item escalates the inquiry', () => {
  for (const changed of [
    [],
    [inventories[1], inventories[1]],
    [{ ...inventories[1], asOf: now - input.maxAgeMs - 1 }],
    [{ ...inventories[1], approved: false }],
    [{ ...inventories[1], displayName: '품목 B_(다른 규격)' }],
    [{ ...inventories[1], pharmacyId: 'other-pharmacy' }],
  ]) {
    const result = planInventoryInquiryReply({ ...input, inventories: [inventories[0], ...changed] });
    assert.equal(result.kind, 'needs_review');
    assert.equal(result.items[0].kind, 'record_zero');
    assert.equal(result.items[1].kind, 'needs_review');
  }
});

test('disabled automation, expired inquiries, duplicate products and unsupported bundles never produce a draft', () => {
  for (const changed of [
    { enabled: false }, { expiresAt: now }, { items: [items[0], items[0]] },
    { items: [] }, { items: Array.from({ length: 6 }, () => items[0]) },
  ]) {
    assert.equal(planInventoryInquiryReply({ ...input, ...changed }).kind, 'needs_review');
  }
});
