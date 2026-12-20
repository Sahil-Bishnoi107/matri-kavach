class Timing{
  int n;
  double? median;
  double? mean;
  double? p90;
  Timing({required this.n,required this.median,required this.mean,required this.p90});

  factory Timing.fromJson(Map<String, dynamic> json){
    return Timing(n: json["n"] ?? 0,median: (json["median"] as num?)?.toDouble(),mean: (json["mean"] as num?)?.toDouble(),p90: (json["p90"] as num?)?.toDouble());
  }
}

// what happened to the referrals sent in the period, counted on the server
class Impact{
  String source;
  DateTime from;
  DateTime to;
  DateTime asOf;
  DateTime? trackingStarts;
  int sent;
  int confirmed;
  double? confirmedRate;
  Timing confirmSec;
  int unconfirmed;
  int rerouted;
  int confirmedAfterReroute;
  int asks;
  int answered;
  int declined;
  double? declineRate;
  int unanswered;
  int closed;
  int discharged;
  int transferred;
  int notArrived;
  int cancelledAfterSend;
  int stillOpen;
  int readyYes;
  int readyNo;
  int readyUnknown;
  double? mismatchRate;
  int expectedShifts;
  int updatedShifts;
  double? shiftCompliance;
  Impact({required this.source,required this.from,required this.to,required this.asOf,required this.trackingStarts,required this.sent,required this.confirmed,required this.confirmedRate,required this.confirmSec,required this.unconfirmed,required this.rerouted,required this.confirmedAfterReroute,required this.asks,required this.answered,required this.declined,required this.declineRate,required this.unanswered,required this.closed,required this.discharged,required this.transferred,required this.notArrived,required this.cancelledAfterSend,required this.stillOpen,required this.readyYes,required this.readyNo,required this.readyUnknown,required this.mismatchRate,required this.expectedShifts,required this.updatedShifts,required this.shiftCompliance});

  factory Impact.fromJson(Map<String, dynamic> json){
    return Impact(
      source: json["source"] ?? "",
      from: DateTime.parse(json["from"]),
      to: DateTime.parse(json["to"]),
      asOf: DateTime.parse(json["asOf"]),
      trackingStarts: json["trackingStarts"] == null ? null : DateTime.parse(json["trackingStarts"]),
      sent: json["sent"] ?? 0,
      confirmed: json["confirmed"] ?? 0,
      confirmedRate: (json["confirmedRate"] as num?)?.toDouble(),
      confirmSec: Timing.fromJson(json["confirmSec"] ?? {}),
      unconfirmed: json["unconfirmed"] ?? 0,
      rerouted: json["rerouted"] ?? 0,
      confirmedAfterReroute: json["confirmedAfterReroute"] ?? 0,
      asks: json["asks"] ?? 0,
      answered: json["answered"] ?? 0,
      declined: json["declined"] ?? 0,
      declineRate: (json["declineRate"] as num?)?.toDouble(),
      unanswered: json["unanswered"] ?? 0,
      closed: json["closed"] ?? 0,
      discharged: json["discharged"] ?? 0,
      transferred: json["transferred"] ?? 0,
      notArrived: json["notArrived"] ?? 0,
      cancelledAfterSend: json["cancelledAfterSend"] ?? 0,
      stillOpen: json["stillOpen"] ?? 0,
      readyYes: json["readyYes"] ?? 0,
      readyNo: json["readyNo"] ?? 0,
      readyUnknown: json["readyUnknown"] ?? 0,
      mismatchRate: (json["mismatchRate"] as num?)?.toDouble(),
      expectedShifts: json["expectedShifts"] ?? 0,
      updatedShifts: json["updatedShifts"] ?? 0,
      shiftCompliance: (json["shiftCompliance"] as num?)?.toDouble(),
    );
  }
}