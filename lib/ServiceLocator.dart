import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:matri_kavach/Auth/Data/AuthRepo.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthBloc.dart';
import 'package:matri_kavach/Call/Data/AgoraEngine.dart';
import 'package:matri_kavach/Call/Data/CallRepo.dart';
import 'package:matri_kavach/Call/Data/PushService.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/District/Data/DistrictRepo.dart';
import 'package:matri_kavach/Insights/Data/InsightsRepo.dart';
import 'package:matri_kavach/Networking/CallHubClient.dart';
import 'package:matri_kavach/District/Presentation/Bloc/DistrictBloc.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageBloc.dart';
import 'package:matri_kavach/Networking/DioClient.dart';
import 'package:matri_kavach/Referral/Data/ReferralRepo.dart';
import 'package:matri_kavach/Referral/Presentation/Bloc/ReferralBloc.dart';
import 'package:matri_kavach/SecureStorage.dart';

final sl = GetIt.instance;

void initServiceLocator(){
  sl.registerLazySingleton<Dio>(() => buildDio());

  sl.registerLazySingleton<SecureStorage>(() => SecureStorage());
  sl.registerLazySingleton<AuthRepo>(() => AuthRepo(sl<Dio>(), sl<SecureStorage>()));
  sl.registerLazySingleton<DistrictRepo>(() => DistrictRepo(sl<Dio>()));
  sl.registerLazySingleton<ReferralRepo>(() => ReferralRepo(sl<Dio>(), sl<DistrictRepo>()));
  sl.registerLazySingleton<InsightsRepo>(() => InsightsRepo(sl<Dio>(), sl<SecureStorage>()));

  sl.registerLazySingleton<CallRepo>(() => CallRepo(sl<Dio>()));
  sl.registerLazySingleton<CallHubClient>(() => CallHubClient());
  sl.registerLazySingleton<AgoraEngine>(() => AgoraEngine());
  sl.registerLazySingleton<PushService>(() => PushService(sl<Dio>()));

  sl.registerLazySingleton<CallBloc>(() => CallBloc(sl<CallRepo>(), sl<CallHubClient>(), sl<AgoraEngine>(), sl<PushService>()));
  sl.registerLazySingleton<DistrictBloc>(() => DistrictBloc(sl<DistrictRepo>()));
  sl.registerLazySingleton<LanguageBloc>(() => LanguageBloc());
  sl.registerLazySingleton<AuthBloc>(() => AuthBloc(sl<AuthRepo>()));
  sl.registerLazySingleton<ReferralBloc>(() => ReferralBloc(sl<ReferralRepo>(), sl<DistrictRepo>()));
}
