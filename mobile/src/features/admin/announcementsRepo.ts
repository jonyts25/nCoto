export {
  type AnnouncementCategory,
  type AnnouncementAudience,
  type AnnouncementRow,
  type AnnouncementEditorialStatus,
  announcementEditorialStatus,
  editorialStatusLabel,
  fetchEditorialAnnouncements,
  fetchAnnouncementFeed,
  insertAnnouncement,
  updateAnnouncement,
  archiveAnnouncement,
  deleteAnnouncement,
} from "@/src/features/announcements/repo";

import {
  fetchEditorialAnnouncements,
  type AnnouncementRow,
} from "@/src/features/announcements/repo";

/** Alias histórico usado en pantalla admin. */
export type CotoAlertRow = AnnouncementRow;

export const fetchAlertsForCoto = fetchEditorialAnnouncements;

export function priorityFromRow(
  row: Pick<CotoAlertRow, "category" | "pinned">,
): "urgent" | "maintenance" | "general" {
  if (row.category === "seguridad" || row.pinned) return "urgent";
  if (row.category === "proveedor") return "maintenance";
  return "general";
}
