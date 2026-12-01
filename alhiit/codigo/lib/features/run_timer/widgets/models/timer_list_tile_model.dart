class TimerListTileModel<E> {
  TimerListTileModel({
    required this.action,
    required this.showMinutes,
    required this.interval,
    required this.total,
    required this.seconds,
    this.part = 0,
    this.partCount = 0,
  });

  String action;
  int showMinutes;
  int interval;
  int total;
  int seconds;

  /// Part number and count inside an asymmetric work interval (0 if none).
  int part;
  int partCount;

  String intervalString() {
    if (interval == 0) {
      return "";
    }
    if (partCount > 0) {
      return "$interval de $total · parte $part/$partCount";
    }
    return "$interval de $total";
  }

  String timeString() {
    if (showMinutes == 1) {
      int secondsRemainder = seconds % 60;
      int minutes = ((seconds - secondsRemainder) / 60).round();

      if (minutes == 0) {
        return "${seconds.toString()}s";
      }

      String secondsString = secondsRemainder.toString();
      if (secondsRemainder < 10) {
        secondsString = "0$secondsRemainder";
      }

      return "$minutes:$secondsString";
    } else {
      return ("${seconds.toString()}s");
    }
  }
}
