// Pure policy: no database access, medical advice, network calls, or automatic sending.
export function decideInventoryReply({ enabled, pharmacyId, productCode, inventory, now, maxAgeMs = 86400000 }) {
  const unknown = { kind: 'needs_review', message: '약국 확인이 필요해요.', origin: 'inventory_auto' };
  if (enabled !== true || !pharmacyId || !productCode || !inventory || !Number.isFinite(now) || !Number.isFinite(maxAgeMs) || maxAgeMs <= 0) return unknown;
  if (inventory.pharmacyId !== pharmacyId || inventory.productCode !== productCode || inventory.source !== 'csv' || inventory.approved !== true) return unknown;
  if (!Number.isSafeInteger(inventory.quantity) || inventory.quantity < 0 || !Number.isFinite(inventory.asOf) || inventory.asOf > now || now - inventory.asOf > maxAgeMs) return unknown;
  if (inventory.quantity === 0) return { kind: 'record_zero', message: '등록된 재고 기록은 0입니다. 실제 재고와 주문 가능 여부는 약국에 확인해 주세요.', asOf: inventory.asOf, origin: 'inventory_auto' };
  return { kind: 'record_available', message: '등록된 재고 기록이 있습니다. 실제 재고와 조제 가능 여부는 약국에 확인해 주세요.', asOf: inventory.asOf, origin: 'inventory_auto' };
}

// Produce an inquiry-level draft without writing or sending a patient response.
export function planInventoryInquiryReply({
  enabled, pharmacyId, items, inventories, now, expiresAt, maxAgeMs = 21_600_000,
}) {
  if (!Array.isArray(items) || items.length === 0 || items.length > 5 ||
      !Array.isArray(inventories) || !Number.isFinite(now) ||
      !Number.isFinite(expiresAt) || expiresAt <= now) {
    return { kind: 'needs_review', items: [] };
  }

  const itemCodes = new Set(items.map((item) => item?.productCode));
  if (itemCodes.size !== items.length) {
    return { kind: 'needs_review', items: [] };
  }

  const decisions = items.map((item) => {
    const matches = inventories.filter((record) =>
      record?.pharmacyId === pharmacyId && record?.productCode === item?.productCode
    );
    const candidate = matches.length === 1 ? matches[0] : undefined;
    const nameMatches = typeof item?.displayName === 'string' &&
      item.displayName.trim() !== '' && item.displayName === candidate?.displayName;
    return {
      productCode: item?.productCode,
      ...decideInventoryReply({
        enabled, pharmacyId, productCode: item?.productCode,
        inventory: nameMatches ? candidate : undefined, now, maxAgeMs,
      }),
    };
  });

  return {
    kind: decisions.some((item) => item.kind === 'needs_review')
      ? 'needs_review'
      : 'inventory_draft',
    items: decisions,
  };
}
