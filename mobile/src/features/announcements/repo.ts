import { supabase } from "@/src/lib/supabase";

export type AnnouncementCategory = "general" | "seguridad" | "proveedor";

export type AnnouncementAudience =
  | "all"
  | "residents"
  | "guards"
  | "admins"
  | "board_members";

export type AnnouncementRow = {
  id: string;
  coto_id: string;
  category: AnnouncementCategory;
  title: string;
  body: string;
  audience: AnnouncementAudience;
  pinned: boolean;
  starts_at: string;
  ends_at: string | null;
  created_at: string;
  created_by?: string;
};

export type AnnouncementEditorialStatus = "scheduled" | "active" | "archived";

const SELECT_FIELDS =
  "id, coto_id, category, title, body, audience, pinned, starts_at, ends_at, created_at, created_by";

export function announcementEditorialStatus(
  row: Pick<AnnouncementRow, "starts_at" | "ends_at">,
): AnnouncementEditorialStatus {
  const now = Date.now();
  const starts = new Date(row.starts_at).getTime();
  const ends = row.ends_at ? new Date(row.ends_at).getTime() : null;
  if (starts > now) return "scheduled";
  if (ends !== null && ends <= now) return "archived";
  return "active";
}

export function editorialStatusLabel(status: AnnouncementEditorialStatus): string {
  switch (status) {
    case "scheduled":
      return "Programado";
    case "archived":
      return "Archivado";
    default:
      return "Activo";
  }
}

/** Feed de lectura — RLS aplica audiencia por rol y ventana activa. */
export async function fetchAnnouncementFeed(): Promise<AnnouncementRow[]> {
  const { data, error } = await supabase
    .from("announcements")
    .select(SELECT_FIELDS)
    .order("pinned", { ascending: false })
    .order("created_at", { ascending: false })
    .limit(100);

  if (error) {
    console.error("[announcements feed]", error);
    return [];
  }
  return (data ?? []) as AnnouncementRow[];
}

/** Listado editorial — requiere política announcements_select_editorial. */
export async function fetchEditorialAnnouncements(
  cotoId: string,
): Promise<AnnouncementRow[]> {
  const { data, error } = await supabase
    .from("announcements")
    .select(SELECT_FIELDS)
    .eq("coto_id", cotoId)
    .order("created_at", { ascending: false })
    .limit(200);

  if (error) {
    console.error("[announcements editorial]", error);
    return [];
  }
  return (data ?? []) as AnnouncementRow[];
}

export type InsertAnnouncementInput = {
  cotoId: string;
  title: string;
  body: string;
  category: AnnouncementCategory;
  audience: AnnouncementAudience;
  pinned?: boolean;
  startsAt?: string;
  createdBy: string;
};

export async function insertAnnouncement(
  input: InsertAnnouncementInput,
): Promise<{ data?: AnnouncementRow; error?: string }> {
  const title = input.title.trim();
  const body = input.body.trim();
  if (!title) return { error: "El título es obligatorio." };
  if (!body) return { error: "El mensaje es obligatorio." };

  const { data, error } = await supabase
    .from("announcements")
    .insert({
      coto_id: input.cotoId,
      title,
      body,
      category: input.category,
      audience: input.audience,
      pinned: input.pinned ?? false,
      created_by: input.createdBy,
      starts_at: input.startsAt ?? new Date().toISOString(),
    })
    .select(SELECT_FIELDS)
    .single();

  if (error) return { error: error.message };
  return { data: data as AnnouncementRow };
}

export type UpdateAnnouncementInput = {
  title?: string;
  body?: string;
  category?: AnnouncementCategory;
  audience?: AnnouncementAudience;
  pinned?: boolean;
  startsAt?: string;
  endsAt?: string | null;
};

export async function updateAnnouncement(
  id: string,
  input: UpdateAnnouncementInput,
): Promise<{ data?: AnnouncementRow; error?: string }> {
  const patch: Record<string, unknown> = {};
  if (input.title !== undefined) patch.title = input.title.trim();
  if (input.body !== undefined) patch.body = input.body.trim();
  if (input.category !== undefined) patch.category = input.category;
  if (input.audience !== undefined) patch.audience = input.audience;
  if (input.pinned !== undefined) patch.pinned = input.pinned;
  if (input.startsAt !== undefined) patch.starts_at = input.startsAt;
  if (input.endsAt !== undefined) patch.ends_at = input.endsAt;

  if (Object.keys(patch).length === 0) {
    return { error: "No hay cambios para guardar." };
  }

  const { data, error } = await supabase
    .from("announcements")
    .update(patch)
    .eq("id", id)
    .select(SELECT_FIELDS)
    .single();

  if (error) return { error: error.message };
  return { data: data as AnnouncementRow };
}

export async function archiveAnnouncement(
  id: string,
): Promise<{ data?: AnnouncementRow; error?: string }> {
  return updateAnnouncement(id, { endsAt: new Date().toISOString() });
}

export async function deleteAnnouncement(id: string): Promise<{ error?: string }> {
  const { error } = await supabase.from("announcements").delete().eq("id", id);
  if (error) return { error: error.message };
  return {};
}
