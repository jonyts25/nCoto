import type { AnnouncementAudience, AnnouncementCategory } from "./repo";

export const AUDIENCE_OPTIONS: {
  value: AnnouncementAudience;
  label: string;
  hint: string;
}[] = [
  { value: "all", label: "Todo el coto", hint: "Residentes, caseta y administración" },
  { value: "residents", label: "Residentes", hint: "Solo cuentas residente" },
  { value: "guards", label: "Caseta", hint: "Solo guardias" },
  { value: "admins", label: "Administración", hint: "Admin y coto_admin" },
  { value: "board_members", label: "Mesa directiva", hint: "Solo board_member" },
];

export const CATEGORY_OPTIONS: {
  value: AnnouncementCategory;
  label: string;
}[] = [
  { value: "general", label: "General" },
  { value: "seguridad", label: "Seguridad" },
  { value: "proveedor", label: "Proveedor / mantenimiento" },
];

export function audienceLabel(audience: string): string {
  return AUDIENCE_OPTIONS.find((o) => o.value === audience)?.label ?? audience;
}

export function categoryLabel(category: string): string {
  return CATEGORY_OPTIONS.find((o) => o.value === category)?.label ?? category;
}
