import { useCallback, useState } from "react";
import {
  View,
  Text,
  StyleSheet,
  FlatList,
  ActivityIndicator,
  Pressable,
  RefreshControl,
} from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { useFocusEffect } from "expo-router";
import { Ionicons } from "@expo/vector-icons";
import { ScreenHeader } from "@/src/components/ScreenHeader";
import { colors } from "@/src/theme/colors";
import {
  fetchAnnouncementFeed,
  type AnnouncementRow,
} from "@/src/features/announcements/repo";
import {
  audienceLabel,
  categoryLabel,
} from "@/src/features/announcements/constants";
import {
  loadReadAnnouncementIds,
  markAnnouncementRead,
  markAllAnnouncementsRead,
} from "@/src/features/announcements/readState";

function formatWhen(iso: string): string {
  try {
    return new Date(iso).toLocaleString("es-MX", {
      dateStyle: "short",
      timeStyle: "short",
    });
  } catch {
    return iso;
  }
}

type Props = {
  title?: string;
  emptyHint?: string;
};

export function AnnouncementFeedScreen({
  title = "Avisos",
  emptyHint = "No hay avisos vigentes para tu cuenta en este coto.",
}: Props) {
  const [rows, setRows] = useState<AnnouncementRow[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [readIds, setReadIds] = useState<Set<string>>(new Set());

  const load = useCallback(async () => {
    const [feed, read] = await Promise.all([
      fetchAnnouncementFeed(),
      loadReadAnnouncementIds(),
    ]);
    setRows(feed);
    setReadIds(read);
  }, []);

  useFocusEffect(
    useCallback(() => {
      setLoading(true);
      void load().finally(() => setLoading(false));
    }, [load]),
  );

  const onRefresh = useCallback(async () => {
    setRefreshing(true);
    await load();
    setRefreshing(false);
  }, [load]);

  const onOpen = useCallback(async (item: AnnouncementRow) => {
    const next = await markAnnouncementRead(item.id);
    setReadIds(new Set(next));
  }, []);

  const onMarkAllRead = useCallback(async () => {
    const next = await markAllAnnouncementsRead(rows.map((r) => r.id));
    setReadIds(new Set(next));
  }, [rows]);

  const unreadCount = rows.filter((r) => !readIds.has(r.id)).length;

  return (
    <SafeAreaView style={styles.safe} edges={["top", "left", "right"]}>
      <ScreenHeader title={title} />
      <View style={styles.toolbar}>
        <Text style={styles.toolbarHint}>
          {unreadCount > 0
            ? `${unreadCount} sin leer (solo en este dispositivo)`
            : "Al día en este dispositivo"}
        </Text>
        {rows.length > 0 ? (
          <Pressable onPress={() => void onMarkAllRead()} hitSlop={8}>
            <Text style={styles.markAll}>Marcar todo leído</Text>
          </Pressable>
        ) : null}
      </View>
      {loading && rows.length === 0 ? (
        <ActivityIndicator size="large" color={colors.primary} style={styles.loader} />
      ) : (
        <FlatList
          data={rows}
          keyExtractor={(item) => item.id}
          contentContainerStyle={styles.listPad}
          refreshControl={
            <RefreshControl refreshing={refreshing} onRefresh={() => void onRefresh()} />
          }
          ListEmptyComponent={<Text style={styles.empty}>{emptyHint}</Text>}
          renderItem={({ item }) => {
            const unread = !readIds.has(item.id);
            return (
              <Pressable
                onPress={() => void onOpen(item)}
                style={[
                  styles.card,
                  item.pinned && styles.cardPinned,
                  unread && styles.cardUnread,
                ]}
              >
                <View style={styles.cardTop}>
                  <View style={styles.badges}>
                    {item.pinned ? (
                      <View style={styles.badgePinned}>
                        <Text style={styles.badgePinnedText}>FIJADO</Text>
                      </View>
                    ) : null}
                    {unread ? (
                      <View style={styles.badgeUnread}>
                        <Text style={styles.badgeUnreadText}>Nuevo</Text>
                      </View>
                    ) : null}
                  </View>
                  <Text style={styles.time}>{formatWhen(item.created_at)}</Text>
                </View>
                <Text style={styles.cardTitle}>{item.title}</Text>
                <Text style={styles.cardBody}>{item.body}</Text>
                <Text style={styles.meta}>
                  {categoryLabel(item.category)} · {audienceLabel(item.audience)}
                </Text>
              </Pressable>
            );
          }}
        />
      )}
      <View style={styles.footnote}>
        <Ionicons name="information-circle-outline" size={14} color={colors.textMuted} />
        <Text style={styles.footnoteText}>
          Lectura/no leído es local al dispositivo — la BD no tiene tabla de lecturas.
        </Text>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: colors.background },
  toolbar: {
    flexDirection: "row",
    justifyContent: "space-between",
    alignItems: "center",
    paddingHorizontal: 16,
    paddingBottom: 8,
  },
  toolbarHint: { fontSize: 12, color: colors.textMuted, flex: 1 },
  markAll: { fontSize: 13, fontWeight: "700", color: colors.primary },
  loader: { marginTop: 32 },
  listPad: { paddingHorizontal: 16, paddingBottom: 8 },
  empty: { fontSize: 15, color: colors.textMuted, textAlign: "center", marginTop: 24 },
  card: {
    backgroundColor: colors.surface,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: colors.border,
    padding: 14,
    marginBottom: 12,
  },
  cardPinned: { borderColor: colors.danger, borderWidth: 2 },
  cardUnread: { backgroundColor: "#F0F9FF" },
  cardTop: {
    flexDirection: "row",
    justifyContent: "space-between",
    alignItems: "flex-start",
    marginBottom: 8,
  },
  badges: { flexDirection: "row", gap: 6, flexWrap: "wrap", flex: 1 },
  badgePinned: {
    backgroundColor: colors.danger,
    paddingHorizontal: 8,
    paddingVertical: 2,
    borderRadius: 6,
  },
  badgePinnedText: { color: "#fff", fontSize: 10, fontWeight: "800" },
  badgeUnread: {
    backgroundColor: colors.primary,
    paddingHorizontal: 8,
    paddingVertical: 2,
    borderRadius: 6,
  },
  badgeUnreadText: { color: "#fff", fontSize: 10, fontWeight: "700" },
  time: { fontSize: 11, color: colors.textMuted, marginLeft: 8 },
  cardTitle: { fontSize: 16, fontWeight: "800", color: colors.text, marginBottom: 6 },
  cardBody: { fontSize: 14, color: colors.text, lineHeight: 20 },
  meta: { fontSize: 11, color: colors.textMuted, marginTop: 10 },
  footnote: {
    flexDirection: "row",
    gap: 6,
    alignItems: "flex-start",
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  footnoteText: { flex: 1, fontSize: 11, color: colors.textMuted, lineHeight: 16 },
});

export default AnnouncementFeedScreen;
