import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  View,
  Text,
  StyleSheet,
  FlatList,
  TextInput,
  ActivityIndicator,
  Alert,
  Pressable,
  KeyboardAvoidingView,
  Platform,
  Modal,
  ScrollView,
  Switch,
} from "react-native";
import { SafeAreaView } from "react-native-safe-area-context";
import { useRouter, useFocusEffect } from "expo-router";
import { Ionicons } from "@expo/vector-icons";
import { useAuth } from "@/src/features/auth/useAuth";
import { useCotoScope } from "@/src/context/CotoScopeContext";
import { ScreenHeader } from "@/src/components/ScreenHeader";
import { SuperCotoSelector } from "@/src/features/profiles/SuperCotoSelector";
import { Button } from "@/src/components/Button";
import { colors } from "@/src/theme/colors";
import {
  archiveAnnouncement,
  announcementEditorialStatus,
  deleteAnnouncement,
  editorialStatusLabel,
  fetchEditorialAnnouncements,
  insertAnnouncement,
  updateAnnouncement,
  type AnnouncementAudience,
  type AnnouncementCategory,
  type AnnouncementRow,
} from "@/src/features/announcements/repo";
import {
  AUDIENCE_OPTIONS,
  CATEGORY_OPTIONS,
  audienceLabel,
  categoryLabel,
} from "@/src/features/announcements/constants";

type ListFilter = "all" | "active" | "archived";

const FILTERS: { key: ListFilter; label: string }[] = [
  { key: "active", label: "Activos" },
  { key: "archived", label: "Archivados" },
  { key: "all", label: "Todos" },
];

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

function statusColor(status: ReturnType<typeof announcementEditorialStatus>): string {
  switch (status) {
    case "archived":
      return colors.textMuted;
    case "scheduled":
      return "#F9A825";
    default:
      return colors.success;
  }
}

export default function AdminAlertsScreen() {
  const router = useRouter();
  const { session, userRole, isLoading: authLoading } = useAuth();
  const { effectiveCotoId, scopeVersion } = useCotoScope();
  const kickRef = useRef<string | null>(null);

  const [alerts, setAlerts] = useState<AnnouncementRow[]>([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState<ListFilter>("active");
  const [title, setTitle] = useState("");
  const [body, setBody] = useState("");
  const [category, setCategory] = useState<AnnouncementCategory>("general");
  const [audience, setAudience] = useState<AnnouncementAudience>("residents");
  const [pinned, setPinned] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  const [editOpen, setEditOpen] = useState(false);
  const [editing, setEditing] = useState<AnnouncementRow | null>(null);
  const [editTitle, setEditTitle] = useState("");
  const [editBody, setEditBody] = useState("");
  const [editCategory, setEditCategory] = useState<AnnouncementCategory>("general");
  const [editAudience, setEditAudience] = useState<AnnouncementAudience>("residents");
  const [editPinned, setEditPinned] = useState(false);
  const [editBusy, setEditBusy] = useState(false);

  const canView = userRole === "admin" || userRole === "coto_admin";
  const uid = session?.user?.id;

  const load = useCallback(async () => {
    if (!effectiveCotoId || !canView) {
      setAlerts([]);
      setLoading(false);
      return;
    }
    setLoading(true);
    try {
      setAlerts(await fetchEditorialAnnouncements(effectiveCotoId));
    } finally {
      setLoading(false);
    }
  }, [effectiveCotoId, canView, scopeVersion]);

  useFocusEffect(
    useCallback(() => {
      void load();
    }, [load]),
  );

  useEffect(() => {
    if (authLoading) return;
    if (canView) return;
    const key = `alerts-kick:${userRole ?? "null"}`;
    if (kickRef.current === key) return;
    kickRef.current = key;
    router.replace("/");
  }, [authLoading, canView, userRole, router]);

  const filteredAlerts = useMemo(() => {
    return alerts.filter((row) => {
      const st = announcementEditorialStatus(row);
      if (filter === "active") return st === "active" || st === "scheduled";
      if (filter === "archived") return st === "archived";
      return true;
    });
  }, [alerts, filter]);

  const canMutateRow = useCallback(
    (row: AnnouncementRow) => {
      if (!uid) return false;
      if (userRole === "admin" || userRole === "coto_admin") return true;
      return row.created_by === uid;
    },
    [uid, userRole],
  );

  const onSubmit = useCallback(async () => {
    if (!effectiveCotoId || !uid) {
      Alert.alert("Coto no seleccionado", "Elige el fraccionamiento activo antes de publicar.");
      return;
    }
    const trimmedTitle = title.trim();
    const trimmedBody = body.trim();
    if (!trimmedTitle || !trimmedBody) {
      Alert.alert("Campos incompletos", "Indica título y mensaje.");
      return;
    }

    Alert.alert(
      "Publicar aviso",
      `Audiencia: ${audienceLabel(audience)}.\n\nEl trigger SQL disparará push si está configurado en Supabase.`,
      [
        { text: "Cancelar", style: "cancel" },
        {
          text: "Publicar",
          onPress: () => {
            void (async () => {
              setSubmitting(true);
              const res = await insertAnnouncement({
                cotoId: effectiveCotoId,
                title: trimmedTitle,
                body: trimmedBody,
                category,
                audience,
                pinned,
                createdBy: uid,
              });
              setSubmitting(false);
              if (res.error) {
                Alert.alert("No se pudo publicar", res.error);
                return;
              }
              setTitle("");
              setBody("");
              setCategory("general");
              setAudience("residents");
              setPinned(false);
              if (res.data) setAlerts((prev) => [res.data!, ...prev]);
              else void load();
            })();
          },
        },
      ],
    );
  }, [audience, body, category, effectiveCotoId, load, pinned, title, uid]);

  const openEdit = (row: AnnouncementRow) => {
    setEditing(row);
    setEditTitle(row.title);
    setEditBody(row.body);
    setEditCategory(row.category);
    setEditAudience(row.audience);
    setEditPinned(row.pinned);
    setEditOpen(true);
  };

  const onSaveEdit = async () => {
    if (!editing) return;
    setEditBusy(true);
    const res = await updateAnnouncement(editing.id, {
      title: editTitle,
      body: editBody,
      category: editCategory,
      audience: editAudience,
      pinned: editPinned,
    });
    setEditBusy(false);
    if (res.error) {
      Alert.alert("No se pudo guardar", res.error);
      return;
    }
    setEditOpen(false);
    setEditing(null);
    if (res.data) {
      setAlerts((prev) => prev.map((r) => (r.id === res.data!.id ? res.data! : r)));
    } else void load();
  };

  const onArchive = (row: AnnouncementRow) => {
    Alert.alert("Archivar aviso", "Dejará de mostrarse en el muro (ends_at = ahora).", [
      { text: "Cancelar", style: "cancel" },
      {
        text: "Archivar",
        onPress: () => {
          void (async () => {
            const res = await archiveAnnouncement(row.id);
            if (res.error) Alert.alert("Error", res.error);
            else if (res.data) {
              setAlerts((prev) => prev.map((r) => (r.id === res.data!.id ? res.data! : r)));
            } else void load();
          })();
        },
      },
    ]);
  };

  const onDelete = (row: AnnouncementRow) => {
    Alert.alert("Eliminar aviso", "Esta acción no se puede deshacer.", [
      { text: "Cancelar", style: "cancel" },
      {
        text: "Eliminar",
        style: "destructive",
        onPress: () => {
          void (async () => {
            const res = await deleteAnnouncement(row.id);
            if (res.error) Alert.alert("Error", res.error);
            else setAlerts((prev) => prev.filter((r) => r.id !== row.id));
          })();
        },
      },
    ]);
  };

  const listHeader = useMemo(
    () => (
      <View style={styles.formBlock}>
        <Text style={styles.formTitle}>Nuevo aviso</Text>
        <Text style={styles.formHint}>
          Segmentación por rol (enum `announcement_audience`). No hay torre/sección en BD.
        </Text>

        <Text style={styles.label}>Audiencia</Text>
        <View style={styles.optionGrid}>
          {AUDIENCE_OPTIONS.map((opt) => {
            const active = audience === opt.value;
            return (
              <Pressable
                key={opt.value}
                onPress={() => setAudience(opt.value)}
                style={[styles.optionChip, active && styles.optionChipActive]}
              >
                <Text style={[styles.optionChipLabel, active && styles.optionChipLabelActive]}>
                  {opt.label}
                </Text>
                <Text style={styles.optionChipHint}>{opt.hint}</Text>
              </Pressable>
            );
          })}
        </View>

        <Text style={styles.label}>Categoría</Text>
        <View style={styles.rowChips}>
          {CATEGORY_OPTIONS.map((opt) => {
            const active = category === opt.value;
            return (
              <Pressable
                key={opt.value}
                onPress={() => setCategory(opt.value)}
                style={[styles.smallChip, active && styles.smallChipActive]}
              >
                <Text style={[styles.smallChipText, active && styles.smallChipTextActive]}>
                  {opt.label}
                </Text>
              </Pressable>
            );
          })}
        </View>

        <View style={styles.switchRow}>
          <Text style={styles.labelInline}>Fijar arriba del muro</Text>
          <Switch value={pinned} onValueChange={setPinned} />
        </View>

        <Text style={styles.label}>Título</Text>
        <TextInput
          style={styles.input}
          value={title}
          onChangeText={setTitle}
          placeholder="Ej. Corte de luz programado"
          placeholderTextColor={colors.textMuted}
          editable={!submitting}
        />

        <Text style={styles.label}>Mensaje</Text>
        <TextInput
          style={[styles.input, styles.inputMultiline]}
          value={body}
          onChangeText={setBody}
          placeholder="Detalle para la audiencia seleccionada…"
          placeholderTextColor={colors.textMuted}
          multiline
          textAlignVertical="top"
          editable={!submitting}
        />

        <Button
          title={submitting ? "Publicando…" : "Publicar aviso"}
          loading={submitting}
          disabled={submitting || !effectiveCotoId}
          onPress={() => void onSubmit()}
        />

        <Text style={styles.historyTitle}>Avisos publicados</Text>
        <View style={styles.filterRow}>
          {FILTERS.map((f) => (
            <Pressable
              key={f.key}
              onPress={() => setFilter(f.key)}
              style={[styles.filterChip, filter === f.key && styles.filterChipActive]}
            >
              <Text
                style={[styles.filterChipText, filter === f.key && styles.filterChipTextActive]}
              >
                {f.label}
              </Text>
            </Pressable>
          ))}
        </View>
      </View>
    ),
    [audience, body, category, filter, onSubmit, pinned, submitting, title, effectiveCotoId],
  );

  if (!canView) {
    return (
      <SafeAreaView style={styles.safe} edges={["top", "left", "right", "bottom"]}>
        <View style={styles.kickWrap}>
          <ActivityIndicator size="large" color={colors.success} />
          <Text style={styles.kickText}>Volviendo al inicio…</Text>
        </View>
      </SafeAreaView>
    );
  }

  return (
    <SafeAreaView style={styles.safe} edges={["top", "left", "right"]}>
      <ScreenHeader title="Avisos del Coto" />
      <SuperCotoSelector />
      <KeyboardAvoidingView
        style={styles.flex}
        behavior={Platform.OS === "ios" ? "padding" : undefined}
        keyboardVerticalOffset={8}
      >
        {loading && alerts.length === 0 ? (
          <ActivityIndicator size="large" color={colors.success} style={{ marginTop: 24 }} />
        ) : (
          <FlatList
            data={filteredAlerts}
            keyExtractor={(item) => item.id}
            contentContainerStyle={styles.listPad}
            ListHeaderComponent={listHeader}
            ListEmptyComponent={
              <Text style={styles.empty}>No hay avisos en este filtro.</Text>
            }
            renderItem={({ item }) => {
              const status = announcementEditorialStatus(item);
              const mutable = canMutateRow(item);
              return (
                <View style={styles.alertCard}>
                  <View style={styles.alertCardTop}>
                    <View style={[styles.statusBadge, { backgroundColor: statusColor(status) }]}>
                      <Text style={styles.statusBadgeText}>{editorialStatusLabel(status)}</Text>
                    </View>
                    <Text style={styles.alertTime}>{formatWhen(item.created_at)}</Text>
                  </View>
                  <Text style={styles.alertTitle}>{item.title}</Text>
                  <Text style={styles.alertBody}>{item.body}</Text>
                  <Text style={styles.alertMeta}>
                    {categoryLabel(item.category)} · {audienceLabel(item.audience)}
                    {item.pinned ? " · Fijado" : ""}
                  </Text>
                  {mutable ? (
                    <View style={styles.actions}>
                      <Pressable style={styles.actionBtn} onPress={() => openEdit(item)}>
                        <Ionicons name="create-outline" size={18} color={colors.primary} />
                        <Text style={styles.actionText}>Editar</Text>
                      </Pressable>
                      {status !== "archived" ? (
                        <Pressable style={styles.actionBtn} onPress={() => onArchive(item)}>
                          <Ionicons name="archive-outline" size={18} color={colors.textMuted} />
                          <Text style={styles.actionText}>Archivar</Text>
                        </Pressable>
                      ) : null}
                      <Pressable style={styles.actionBtn} onPress={() => onDelete(item)}>
                        <Ionicons name="trash-outline" size={18} color={colors.danger} />
                        <Text style={[styles.actionText, { color: colors.danger }]}>Eliminar</Text>
                      </Pressable>
                    </View>
                  ) : (
                    <Text style={styles.readOnlyHint}>Solo lectura (otro autor)</Text>
                  )}
                </View>
              );
            }}
          />
        )}
      </KeyboardAvoidingView>

      <Modal visible={editOpen} animationType="slide" onRequestClose={() => setEditOpen(false)}>
        <SafeAreaView style={styles.modalSafe}>
          <View style={styles.modalHeader}>
            <Text style={styles.modalTitle}>Editar aviso</Text>
            <Pressable onPress={() => setEditOpen(false)}>
              <Ionicons name="close" size={28} color={colors.text} />
            </Pressable>
          </View>
          <ScrollView contentContainerStyle={styles.modalBody}>
            <Text style={styles.label}>Audiencia</Text>
            <View style={styles.optionGrid}>
              {AUDIENCE_OPTIONS.map((opt) => {
                const active = editAudience === opt.value;
                return (
                  <Pressable
                    key={opt.value}
                    onPress={() => setEditAudience(opt.value)}
                    style={[styles.optionChip, active && styles.optionChipActive]}
                  >
                    <Text style={[styles.optionChipLabel, active && styles.optionChipLabelActive]}>
                      {opt.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            <Text style={styles.label}>Categoría</Text>
            <View style={styles.rowChips}>
              {CATEGORY_OPTIONS.map((opt) => {
                const active = editCategory === opt.value;
                return (
                  <Pressable
                    key={opt.value}
                    onPress={() => setEditCategory(opt.value)}
                    style={[styles.smallChip, active && styles.smallChipActive]}
                  >
                    <Text style={[styles.smallChipText, active && styles.smallChipTextActive]}>
                      {opt.label}
                    </Text>
                  </Pressable>
                );
              })}
            </View>
            <View style={styles.switchRow}>
              <Text style={styles.labelInline}>Fijado</Text>
              <Switch value={editPinned} onValueChange={setEditPinned} />
            </View>
            <Text style={styles.label}>Título</Text>
            <TextInput style={styles.input} value={editTitle} onChangeText={setEditTitle} />
            <Text style={styles.label}>Mensaje</Text>
            <TextInput
              style={[styles.input, styles.inputMultiline]}
              value={editBody}
              onChangeText={setEditBody}
              multiline
              textAlignVertical="top"
            />
            <Button
              title={editBusy ? "Guardando…" : "Guardar cambios"}
              loading={editBusy}
              disabled={editBusy}
              onPress={() => void onSaveEdit()}
            />
          </ScrollView>
        </SafeAreaView>
      </Modal>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  safe: { flex: 1, backgroundColor: colors.background },
  flex: { flex: 1 },
  listPad: { paddingHorizontal: 16, paddingBottom: 32 },
  formBlock: { paddingTop: 8, paddingBottom: 12 },
  formTitle: { fontSize: 18, fontWeight: "800", color: colors.text },
  formHint: { fontSize: 13, color: colors.textMuted, marginTop: 4, marginBottom: 12, lineHeight: 18 },
  label: { fontSize: 13, fontWeight: "700", color: colors.textMuted, marginBottom: 6, marginTop: 8 },
  labelInline: { fontSize: 14, fontWeight: "600", color: colors.text },
  optionGrid: { gap: 8, marginBottom: 4 },
  optionChip: {
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: 12,
    padding: 10,
    backgroundColor: colors.surface,
  },
  optionChipActive: { borderColor: colors.primary, backgroundColor: "#E3F2FD" },
  optionChipLabel: { fontSize: 14, fontWeight: "600", color: colors.text },
  optionChipLabelActive: { color: colors.primary, fontWeight: "800" },
  optionChipHint: { fontSize: 11, color: colors.textMuted, marginTop: 2 },
  rowChips: { flexDirection: "row", flexWrap: "wrap", gap: 8 },
  smallChip: {
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: 20,
    paddingHorizontal: 12,
    paddingVertical: 8,
  },
  smallChipActive: { borderColor: colors.primary, backgroundColor: "#E3F2FD" },
  smallChipText: { fontSize: 13, color: colors.text },
  smallChipTextActive: { color: colors.primary, fontWeight: "700" },
  switchRow: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    marginVertical: 8,
  },
  input: {
    backgroundColor: colors.surface,
    borderWidth: 1,
    borderColor: colors.border,
    borderRadius: 12,
    paddingHorizontal: 14,
    paddingVertical: 12,
    fontSize: 16,
    color: colors.text,
    marginBottom: 4,
  },
  inputMultiline: { minHeight: 96, paddingTop: 12 },
  historyTitle: { fontSize: 17, fontWeight: "800", color: colors.text, marginTop: 20 },
  filterRow: { flexDirection: "row", gap: 8, marginTop: 8, marginBottom: 8 },
  filterChip: {
    paddingHorizontal: 12,
    paddingVertical: 8,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: colors.border,
  },
  filterChipActive: { backgroundColor: colors.success, borderColor: colors.success },
  filterChipText: { fontSize: 13, color: colors.text },
  filterChipTextActive: { color: "#fff", fontWeight: "700" },
  empty: { fontSize: 15, color: colors.textMuted, textAlign: "center", marginTop: 16 },
  alertCard: {
    borderRadius: 14,
    borderWidth: 1,
    borderColor: colors.border,
    backgroundColor: colors.surface,
    padding: 14,
    marginBottom: 12,
  },
  alertCardTop: {
    flexDirection: "row",
    justifyContent: "space-between",
    alignItems: "center",
    marginBottom: 8,
  },
  statusBadge: { paddingHorizontal: 8, paddingVertical: 3, borderRadius: 6 },
  statusBadgeText: { color: "#fff", fontSize: 10, fontWeight: "800" },
  alertTime: { fontSize: 11, color: colors.textMuted },
  alertTitle: { fontSize: 16, fontWeight: "800", color: colors.text, marginBottom: 6 },
  alertBody: { fontSize: 14, color: colors.text, lineHeight: 20 },
  alertMeta: { fontSize: 11, color: colors.textMuted, marginTop: 8 },
  actions: { flexDirection: "row", flexWrap: "wrap", gap: 12, marginTop: 12 },
  actionBtn: { flexDirection: "row", alignItems: "center", gap: 4 },
  actionText: { fontSize: 13, fontWeight: "600", color: colors.primary },
  readOnlyHint: { fontSize: 12, color: colors.textMuted, marginTop: 10, fontStyle: "italic" },
  kickWrap: { flex: 1, justifyContent: "center", alignItems: "center", padding: 24 },
  kickText: { marginTop: 12, fontSize: 15, color: colors.textMuted },
  modalSafe: { flex: 1, backgroundColor: colors.background },
  modalHeader: {
    flexDirection: "row",
    justifyContent: "space-between",
    alignItems: "center",
    paddingHorizontal: 16,
    paddingVertical: 12,
    borderBottomWidth: 1,
    borderBottomColor: colors.border,
  },
  modalTitle: { fontSize: 18, fontWeight: "800", color: colors.text },
  modalBody: { padding: 16, paddingBottom: 40 },
});
