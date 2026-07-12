import type { SupabaseClient } from "@supabase/supabase-js";

export type EmergencyAlert = {
  id: string;
  houseNumber: string | null;
  status: "active" | "acknowledged";
  createdAt: string;
};

function mapRow(row: Record<string, unknown>): EmergencyAlert {
  return {
    id: String(row.id),
    houseNumber: row.house_number != null ? String(row.house_number) : null,
    status: row.status === "acknowledged" ? "acknowledged" : "active",
    createdAt: String(row.created_at ?? ""),
  };
}

export async function listActiveEmergencies(
  supabase: SupabaseClient,
  cotoId: string
): Promise<EmergencyAlert[]> {
  const { data, error } = await supabase
    .from("emergency_alerts")
    .select("id, house_number, status, created_at")
    .eq("coto_id", cotoId)
    .eq("status", "active")
    .order("created_at", { ascending: false })
    .limit(20);

  if (error || !data) return [];
  return (data as Record<string, unknown>[]).map(mapRow);
}

export async function acknowledgeEmergency(
  supabase: SupabaseClient,
  alertId: string
): Promise<{ ok: boolean; error?: string }> {
  const { data, error } = await supabase.rpc("acknowledge_emergency", {
    p_alert_id: alertId,
  });

  if (error) return { ok: false, error: error.message };
  return { ok: Boolean(data) };
}
