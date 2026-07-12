import { supabase } from "@/src/lib/supabase";

export async function reportEmergency(): Promise<{ alertId: string | null; error?: string }> {
  const { data, error } = await supabase.rpc("report_emergency");

  if (error) {
    return { alertId: null, error: error.message };
  }

  return { alertId: data != null ? String(data) : null };
}
