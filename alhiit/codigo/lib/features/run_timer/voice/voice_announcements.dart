import 'package:openhiit/core/models/interval_info.dart';

/// Builds the Spanish text spoken at the start of each interval.
///
/// Terminology:
/// - "serie": one full pass of the block (timer restarts + 1).
/// - "tanda": one work interval inside a serie (timer activeIntervals).
/// - "parte": one part of a tanda in asymmetric mode.
///
/// [infos] describes the workout intervals in order (see
/// generateIntervalPlan). Returns a map from interval index to the text to
/// speak. Intervals without an entry are not announced.
Map<int, String> buildVoiceAnnouncements({
  required List<IntervalInfo> infos,
  required int totalTandas,
  required int totalSets,
}) {
  final Map<int, String> announcements = {};

  for (int i = 0; i < infos.length; i++) {
    final info = infos[i];
    switch (info.kind) {
      case IntervalKind.work:
        announcements[i] = workAnnouncement(
          serie: info.serie,
          totalSets: totalSets,
          tanda: info.tanda,
          totalTandas: totalTandas,
        );
      case IntervalKind.part:
        final String partText = partAnnouncement(info);
        if (info.part == 1) {
          final String start = workAnnouncement(
            serie: info.serie,
            totalSets: totalSets,
            tanda: info.tanda,
            totalTandas: totalTandas,
          );
          announcements[i] =
              start == "Adelante." ? partText : "$start $partText";
        } else {
          announcements[i] = partText;
        }
      case IntervalKind.setBreak:
        final int nextSerie = info.serie + 1;
        announcements[i] = nextSerie <= totalSets
            ? "Descanso. Siguiente: serie $nextSerie de $totalSets."
            : "Descanso final.";
      default:
        break;
    }
  }

  return announcements;
}

String workAnnouncement({
  required int serie,
  required int totalSets,
  required int tanda,
  required int totalTandas,
}) {
  final String seriePart = "Serie $serie de $totalSets.";
  final String tandaPart = "Tanda $tanda de $totalTandas.";

  if (totalSets <= 1 && totalTandas <= 1) return "Adelante.";
  if (totalSets <= 1) return tandaPart;
  if (totalTandas <= 1) return seriePart;
  return "$seriePart $tandaPart";
}

/// "Sprint, 30 segundos." or, without a name, "Parte 2 de 3, 20 segundos."
String partAnnouncement(IntervalInfo info) {
  final String label = info.partName.isNotEmpty
      ? info.partName
      : "Parte ${info.part} de ${info.partCount}";
  return "$label, ${spokenDuration(info.seconds)}.";
}

/// Spanish duration as spoken: "1 segundo", "45 segundos",
/// "1 minuto", "1 minuto y 30 segundos".
String spokenDuration(int seconds) {
  String unit(int n, String one, String many) => "$n ${n == 1 ? one : many}";

  final int minutes = seconds ~/ 60;
  final int rest = seconds % 60;
  if (minutes == 0) return unit(seconds, "segundo", "segundos");
  final String m = unit(minutes, "minuto", "minutos");
  if (rest == 0) return m;
  return "$m y ${unit(rest, "segundo", "segundos")}";
}
