import type { PaymentSubmissionRow } from "@/lib/admin/paymentsRepo";

function csvEscape(value: string): string {
  if (/[",\n\r]/.test(value)) {
    return `"${value.replace(/"/g, '""')}"`;
  }
  return value;
}

export function buildPaymentSubmissionsCsv(
  rows: PaymentSubmissionRow[],
  propertyLookup: Map<string, { house_number: string; display_label: string | null }>
): string {
  const header = [
    "id",
    "casa",
    "estado",
    "monto",
    "nota_admin",
    "fecha_envio",
    "property_id",
  ].join(",");

  const lines = rows.map((r) => {
    const prop = propertyLookup.get(r.property_id);
    const house = prop?.house_number ?? r.property_id;
    return [
      csvEscape(r.id),
      csvEscape(house),
      csvEscape(r.status),
      r.amount != null ? String(r.amount) : "",
      csvEscape(r.admin_notes ?? ""),
      csvEscape(new Date(r.created_at).toISOString()),
      csvEscape(r.property_id),
    ].join(",");
  });

  return [header, ...lines].join("\n");
}

export function downloadCsv(filename: string, csv: string): void {
  const blob = new Blob(["\uFEFF" + csv], { type: "text/csv;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const a = document.createElement("a");
  a.href = url;
  a.download = filename;
  a.click();
  URL.revokeObjectURL(url);
}
