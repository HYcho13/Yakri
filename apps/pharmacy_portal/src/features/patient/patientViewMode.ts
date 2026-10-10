// Presentation preference only. Server authorization remains authoritative.
export function isExplicitPatientView(accountId: string): boolean {
  try {
    return (
      sessionStorage.getItem(`yakri-patient-view:${accountId}`) === "patient"
    );
  } catch {
    return false;
  }
}
export function setPatientView(accountId: string, enabled: boolean): void {
  try {
    const key = `yakri-patient-view:${accountId}`;
    if (enabled) sessionStorage.setItem(key, "patient");
    else sessionStorage.removeItem(key);
  } catch {
    /* A blocked preference store never grants access. */
  }
}
