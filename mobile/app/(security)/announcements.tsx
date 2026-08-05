import AnnouncementFeedScreen from "@/src/features/announcements/AnnouncementFeedScreen";

export default function GuardAnnouncementsScreen() {
  return (
    <AnnouncementFeedScreen
      title="Avisos de caseta"
      emptyHint="No hay avisos vigentes para guardia (p. ej. cortes de servicio o alertas operativas)."
    />
  );
}
