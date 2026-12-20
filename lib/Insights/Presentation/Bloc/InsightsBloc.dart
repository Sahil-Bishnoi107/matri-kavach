import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Insights/Data/InsightsRepo.dart';
import 'package:matri_kavach/Insights/Domain/Impact.dart';
import 'package:matri_kavach/Insights/Domain/ResourceGaps.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsEvents.dart';
import 'package:matri_kavach/Insights/Presentation/Bloc/InsightsStates.dart';

class InsightsBloc extends Bloc<InsightsEvents, InsightsStates>{
  final InsightsRepo insightsRepo;
  int loads = 0;

  InsightsBloc(this.insightsRepo) : super(InitialInsightsState()){
    on<LoadInsightsEvent>((event, emit) async {
      // a slow answer for the period the officer just left must not replace the one now on screen
      int mine = ++loads;
      emit(LoadingInsightsState(source: event.source));
      var res = await insightsRepo.getImpact(event.source);
      var gapsRes = await insightsRepo.getGaps(event.source);
      if(mine != loads){return;}
      if(res.statusCode != 200){ emit(ErrorInsightsState(source: event.source,statusCode: res.statusCode)); return; }
      if(gapsRes.statusCode != 200){ emit(ErrorInsightsState(source: event.source,statusCode: gapsRes.statusCode)); return; }
      Impact impact = res.data;
      ResourceGaps gaps = gapsRes.data;
      emit(LoadedInsightsState(source: event.source,impact: impact,gaps: gaps));
    },);
  }
}