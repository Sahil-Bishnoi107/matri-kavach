import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';

class DistrictBloc extends Bloc<DistrictEvents, DistrictStates>{
  final DistrictRepo districtRepo;
  Timer? refresher;

  DistrictBloc(this.districtRepo) : super(InitialDistrictState()){
    on<LoadDistrictEvent>((event, emit) async {
      emit(LoadingDistrictState());
      var res = await districtRepo.loadDistrict();
      if(res.statusCode != 200){ emit(ErrorDistrictState()); return; }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);

    // other phones check in and press FULL, so every few seconds this phone asks again and keeps what it has if the network blips
    on<RefreshDistrictEvent>((event, emit) async {
      var res = await districtRepo.refreshDistrict();
      if(res.statusCode != 200){ return; }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);

    on<SaveCheckinEvent>((event, emit) async {
      var res = await districtRepo.saveCheckin(event.checkin);
      if(res.statusCode != 200){
        if(state is LoadedDistrictState){ emit(SaveFailedDistrictState(district: (state as LoadedDistrictState).district)); }
        else{ emit(ErrorDistrictState()); }
        return;
      }
      DistrictData district = res.data;
      emit(SavedCheckinDistrictState(district: district));
    },);

    on<SetFullEvent>((event, emit) async {
      var res = await districtRepo.setFull(event.facilityId, event.isFull);
      if(res.statusCode != 200){
        if(state is LoadedDistrictState){ emit(SetFullFailedDistrictState(district: (state as LoadedDistrictState).district)); }
        return;
      }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);

    // check-ins and FULL change rarely: every 10 s is enough
    refresher = Timer.periodic(const Duration(seconds: 10), (_) => add(RefreshDistrictEvent()));
  }

  @override
  Future<void> close() {
    refresher?.cancel();
    return super.close();
  }
}
