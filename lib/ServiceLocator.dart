import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/Networking/DioClient.dart';
import 'package:matri_kavach/Referral/Data/ReferralRepo.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';

final sl = GetIt.instance;

void initServiceLocator(){
  sl.registerLazySingleton<Dio>(() => buildDio());

  sl.registerLazySingleton<DistrictRepo>(() => DistrictRepo(sl<Dio>()));
  sl.registerLazySingleton<ReferralRepo>(() => ReferralRepo(sl<Dio>()));

  sl.registerLazySingleton<DistrictBloc>(() => DistrictBloc(sl<DistrictRepo>()));
  sl.registerLazySingleton<ReferralBloc>(() => ReferralBloc(sl<ReferralRepo>(), sl<DistrictRepo>()));
}
