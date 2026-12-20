// The server's clock decides every deadline. Each response tells us its time, so countdowns on this phone match even if the phone clock is off.
class ServerClock{
  static Duration offset = Duration.zero;

  static void sync(String serverNow){
    offset = DateTime.parse(serverNow).difference(DateTime.now().toUtc());
  }

  // the current time as the server sees it, in the phone's time zone
  static DateTime now(){
    return DateTime.now().add(offset);
  }

  static DateTime parse(String s){
    return DateTime.parse(s).subtract(offset).toLocal();
  }

  static DateTime? parseOrNull(String? s){
    return s == null ? null : parse(s);
  }
}
