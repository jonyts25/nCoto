import { View, Text, FlatList, StyleSheet, ActivityIndicator } from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { useCallback, useState } from "react";
import { useFocusEffect } from "expo-router";
import { listGuardVisitLog } from "@/src/features/visits/repo";
import type { GuardVisitLogEntry } from "@/src/features/visits/repo";
import { Ionicons } from "@expo/vector-icons";
import { ScreenHeader } from "@/src/components/ScreenHeader";

export default function SecurityLogs() {
  const [entries, setEntries] = useState<GuardVisitLogEntry[]>([]);
  const [loading, setLoading] = useState(true);

  useFocusEffect(
    useCallback(() => {
      let alive = true;
      setLoading(true);
      void listGuardVisitLog().then((rows) => {
        if (!alive) return;
        setEntries(rows);
        setLoading(false);
      });
      return () => {
        alive = false;
      };
    }, [])
  );

  return (
    <SafeAreaView style={styles.container} edges={["top", "left", "right", "bottom"]}>
      <ScreenHeader title="Bitácora de accesos" showBack={false} />
      {loading ? (
        <ActivityIndicator style={{ marginTop: 24 }} size="large" color="#FF3B30" />
      ) : (
        <FlatList
          style={{ flex: 1 }}
          data={entries}
          keyExtractor={(item) => item.id}
          ListEmptyComponent={<Text style={styles.empty}>Sin registros recientes.</Text>}
          renderItem={({ item }) => (
            <View style={styles.logCard}>
              <View style={styles.iconContainer}>
                <Ionicons
                  name={item.status === "used" ? "checkmark-circle" : "time-outline"}
                  size={24}
                  color={item.status === "used" ? "#34C759" : "#FF9500"}
                />
              </View>
              <View style={styles.info}>
                <Text style={styles.visitorName}>{item.guestName}</Text>
                <Text style={styles.statusText}>
                  Casa {item.houseNumber ?? "—"} · {item.visitType}
                  {item.isDelinquent ? " · mora" : ""}
                  {" · "}
                  {item.status === "used" ? "Entrada registrada" : "Pendiente"}
                </Text>
              </View>
              <Text style={styles.time}>
                {new Date(item.createdAt).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}
              </Text>
            </View>
          )}
        />
      )}
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, padding: 20, backgroundColor: "#fff" },
  empty: { textAlign: "center", color: "#888", marginTop: 24 },
  logCard: {
    flexDirection: "row",
    alignItems: "center",
    paddingVertical: 15,
    borderBottomWidth: 1,
    borderBottomColor: "#eee",
  },
  iconContainer: { marginRight: 15 },
  info: { flex: 1 },
  visitorName: { fontSize: 16, fontWeight: "600" },
  statusText: { fontSize: 12, color: "#666" },
  time: { fontSize: 12, color: "#999" },
});
