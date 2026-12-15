import 'package:matri_kavach/District/Domain/DistrictData.dart';

class DistrictStates {}

class InitialDistrictState extends DistrictStates{}

class LoadingDistrictState extends DistrictStates{}

class LoadedDistrictState extends DistrictStates{
  DistrictData district;
  LoadedDistrictState({required this.district});
}

class ErrorDistrictState extends DistrictStates{}
