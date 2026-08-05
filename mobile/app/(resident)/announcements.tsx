import AnnouncementFeedScreen from "@/src/features/announcements/AnnouncementFeedScreen";

export default function ResidentAnnouncementsScreen() {
  return (
    <AnnouncementFeedScreen
      title="Avisos del coto"
      emptyHint="No hay avisos publicados para residentes en este momento."
    />
  );
}
