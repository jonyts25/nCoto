import React, { useState, useEffect, useCallback } from "react";
import {
  Text,
  View,
  StyleSheet,
  Button,
  Alert,
  ScrollView,
  Pressable,
  ActivityIndicator,
} from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { CameraView, Camera } from "expo-camera";
import { useRouter } from "expo-router";
import { decodeVisitQrPayload } from "@/src/features/visits/qr";
import { listGuardTodaysVisits } from "@/src/features/visits/repo";
import type { GuardVisitView } from "@/src/features/visits/types";
import { ScreenHeader } from "@/src/components/ScreenHeader";
import { colors } from "@/src/theme/colors";
import { formatVisitTimeRange } from "@/src/features/visits/validation";

export default function SecurityScannerScreen() {
  const [hasPermission, setHasPermission] = useState<boolean | null>(null);
  const [scanned, setScanned] = useState(false);
  const [todays, setTodays] = useState<GuardVisitView[]>([]);
  const [listLoading, setListLoading] = useState(true);
  const router = useRouter();

  const loadToday = useCallback(async () => {
    setListLoading(true);
    try {
      setTodays(await listGuardTodaysVisits());
    } finally {
      setListLoading(false);
    }
  }, []);

  useEffect(() => {
    const getCameraPermissions = async () => {
      const { status } = await Camera.requestCameraPermissionsAsync();
      setHasPermission(status === "granted");
    };

    void getCameraPermissions();
    void loadToday();
  }, [loadToday]);

  const handleBarCodeScanned = ({ data }: { type: string; data: string }) => {
    setScanned(true);

    try {
      const payload = decodeVisitQrPayload(data);

      if (payload && payload.visitId) {
        router.push(`/(security)/${payload.visitId}` as any);
      } else {
        throw new Error("Código QR no contiene un ID de visita válido.");
      }
    } catch (e: any) {
      Alert.alert("Error al escanear", e.message || "El formato del código QR es incorrecto.");
    }

    setTimeout(() => setScanned(false), 2000);
  };

  const headerStrip = (
    <View style={styles.headerStrip}>
      <ScreenHeader title="Escanear" showBack={false} />
    </View>
  );

  if (hasPermission === null) {
    return (
      <SafeAreaView style={styles.outerLight} edges={["top", "left", "right", "bottom"]}>
        {headerStrip}
        <View style={styles.bodyLight}>
          <Text>Solicitando permiso de cámara...</Text>
        </View>
      </SafeAreaView>
    );
  }
  if (hasPermission === false) {
    return (
      <SafeAreaView style={styles.outerLight} edges={["top", "left", "right", "bottom"]}>
        {headerStrip}
        <View style={styles.bodyLight}>
          <Text style={styles.permissionText}>Sin acceso a la cámara</Text>
          <Text style={styles.permissionSubtitle}>
            Habilita el permiso en la configuración de tu dispositivo.
          </Text>
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={styles.outerLight} edges={["top", "left", "right", "bottom"]}>
      {headerStrip}
      <ScrollView contentContainerStyle={styles.scroll}>
        <Text style={styles.subtitle}>Apunta la cámara al código de la visita</Text>
        <View style={styles.cameraContainer}>
          <CameraView
            onBarcodeScanned={scanned ? undefined : handleBarCodeScanned}
            barcodeScannerSettings={{ barcodeTypes: ["qr"] }}
            style={StyleSheet.absoluteFillObject}
          />
        </View>
        {scanned ? <Button title="Escanear de nuevo" onPress={() => setScanned(false)} /> : null}

        <View style={styles.todaySection}>
          <View style={styles.todayHeader}>
            <Text style={styles.todayTitle}>Previstas hoy</Text>
            <Pressable onPress={() => void loadToday()}>
              <Text style={styles.refreshLink}>Actualizar</Text>
            </Pressable>
          </View>
          {listLoading ? (
            <ActivityIndicator color={colors.primary} />
          ) : todays.length === 0 ? (
            <Text style={styles.emptyToday}>Sin pases activos para hoy.</Text>
          ) : (
            todays.map((v) => (
              <Pressable
                key={v.id}
                style={styles.todayRow}
                onPress={() => router.push(`/(security)/${v.id}` as any)}
              >
                <Text style={styles.todayGuest}>{v.guestName}</Text>
                <Text style={styles.todayMeta}>
                  {v.visitType}
                  {v.houseNumber ? ` · Casa ${v.houseNumber}` : ""}
                  {v.isDelinquent ? " · mora" : ""}
                  {formatVisitTimeRange(v) ? ` · ${formatVisitTimeRange(v)}` : ""}
                </Text>
              </Pressable>
            ))
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  outerLight: { flex: 1, backgroundColor: colors.background },
  headerStrip: { backgroundColor: colors.background, alignSelf: "stretch" },
  bodyLight: { flex: 1, alignItems: "center", justifyContent: "center", padding: 24 },
  scroll: { padding: 16, paddingBottom: 32 },
  subtitle: { fontSize: 16, color: colors.textMuted, marginBottom: 12, textAlign: "center" },
  cameraContainer: {
    width: "100%",
    maxWidth: 320,
    alignSelf: "center",
    aspectRatio: 1,
    overflow: "hidden",
    borderRadius: 16,
    marginBottom: 16,
    backgroundColor: "#111",
  },
  permissionText: { fontSize: 18, fontWeight: "700", textAlign: "center" },
  permissionSubtitle: { fontSize: 14, color: colors.textMuted, textAlign: "center", marginTop: 8 },
  todaySection: {
    marginTop: 8,
    borderRadius: 14,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: 14,
  },
  todayHeader: { flexDirection: "row", justifyContent: "space-between", marginBottom: 10 },
  todayTitle: { fontSize: 17, fontWeight: "800", color: colors.text },
  refreshLink: { fontSize: 14, fontWeight: "700", color: colors.primary },
  emptyToday: { fontSize: 14, color: colors.textMuted },
  todayRow: {
    paddingVertical: 10,
    borderTopWidth: 1,
    borderTopColor: colors.border,
  },
  todayGuest: { fontSize: 16, fontWeight: "700", color: colors.text },
  todayMeta: { fontSize: 13, color: colors.textMuted, marginTop: 4 },
});
