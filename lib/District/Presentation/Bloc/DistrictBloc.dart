import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/District/Domain/DistrictData.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictEvents.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictStates.dart';

class DistrictBloc extends Bloc<DistrictEvents, DistrictStates>{
  final DistrictRepo districtRepo;
  DistrictBloc(this.districtRepo) : super(InitialDistrictState()){
    on<LoadDistrictEvent>((event, emit) async {
      emit(LoadingDistrictState());
      var res = await districtRepo.loadDistrict();
      if(res.statusCode != 200){ emit(ErrorDistrictState()); return; }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);

    on<SaveCheckinEvent>((event, emit) async {
      var res = await districtRepo.saveCheckin(event.checkin);
      if(res.statusCode != 200){ emit(ErrorDistrictState()); return; }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);

    on<SetFullEvent>((event, emit) async {
      var res = await districtRepo.setFull(event.facilityId, event.isFull);
      if(res.statusCode != 200){ emit(ErrorDistrictState()); return; }
      DistrictData district = res.data;
      emit(LoadedDistrictState(district: district));
    },);
  }
}
