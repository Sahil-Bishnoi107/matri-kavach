class InsightsEvents {}

class LoadInsightsEvent extends InsightsEvents{
  String source; // live | sample
  LoadInsightsEvent({required this.source});
}