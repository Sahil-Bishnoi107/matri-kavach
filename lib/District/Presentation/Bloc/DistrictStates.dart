import 'package:matri_kavach/District/Domain/DistrictData.dart';

class DistrictStates {}

class InitialDistrictState extends DistrictStates{}

class LoadingDistrictState extends DistrictStates{}

class LoadedDistrictState extends DistrictStates{
  DistrictData district;
  LoadedDistrictState({required this.district});
}

// after a check-in save: still loaded, so every page keeps working; the check-in page tells the user which one it was
class SavedCheckinDistrictState extends LoadedDistrictState{
  SavedCheckinDistrictState({required super.district});
}
class SaveFailedDistrictState extends LoadedDistrictState{
  SaveFailedDistrictState({required super.district});
}

// pressing FULL / taking mothers did not save: the page slides the switch back
class SetFullFailedDistrictState extends LoadedDistrictState{
  SetFullFailedDistrictState({required super.district});
}

class ErrorDistrictState extends DistrictStates{}
