import 'package:matri_kavach/Insights/Domain/Impact.dart';
import 'package:matri_kavach/Insights/Domain/ResourceGaps.dart';

class InsightsStates {}

class InitialInsightsState extends InsightsStates{}

class LoadingInsightsState extends InsightsStates{
  String source;
  LoadingInsightsState({required this.source});
}

class LoadedInsightsState extends InsightsStates{
  String source;
  Impact impact;
  ResourceGaps gaps;
  LoadedInsightsState({required this.source,required this.impact,required this.gaps});
}

class ErrorInsightsState extends InsightsStates{
  String source;
  int statusCode; // 401 signed out, 403 not a district account, else offline or failed
  ErrorInsightsState({required this.source,required this.statusCode});
}