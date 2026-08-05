import AsyncStorage from "@react-native-async-storage/async-storage";

/** Sin tabla de lecturas en BD — estado local por dispositivo (limitación documentada). */
const STORAGE_KEY = "@ncoto/announcements_read_ids";

export async function loadReadAnnouncementIds(): Promise<Set<string>> {
  try {
    const raw = await AsyncStorage.getItem(STORAGE_KEY);
    if (!raw) return new Set();
    const parsed = JSON.parse(raw) as unknown;
    if (!Array.isArray(parsed)) return new Set();
    return new Set(parsed.filter((id): id is string => typeof id === "string"));
  } catch {
    return new Set();
  }
}

export async function markAnnouncementRead(id: string): Promise<Set<string>> {
  const ids = await loadReadAnnouncementIds();
  ids.add(id);
  await AsyncStorage.setItem(STORAGE_KEY, JSON.stringify([...ids]));
  return ids;
}

export async function markAllAnnouncementsRead(ids: string[]): Promise<Set<string>> {
  const current = await loadReadAnnouncementIds();
  for (const id of ids) current.add(id);
  await AsyncStorage.setItem(STORAGE_KEY, JSON.stringify([...current]));
  return current;
}
