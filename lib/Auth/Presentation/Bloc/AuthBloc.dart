import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Auth/Data/AuthRepo.dart';
import 'package:matri_kavach/Auth/Domain/Account.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthEvents.dart';
import 'package:matri_kavach/Auth/Presentation/Bloc/AuthStates.dart';

class AuthBloc extends Bloc<AuthEvents, AuthStates>{
  final AuthRepo authRepo;
  AuthBloc(this.authRepo) : super(InitialAuthState()){
    on<RestoreSessionEvent>((event, emit) async {
      emit(LoadingAuthState());
      var res = await authRepo.restoreSession();
      if(res.statusCode != 200){ emit(LoggedOutAuthState()); return; }
      Account account = res.data;
      if(!account.isKnown){ await authRepo.logout(); emit(LoggedOutAuthState()); return; }
      emit(LoggedInAuthState(account: account));
    },);
    on<LoginEvent>((event, emit) async {
      emit(LoadingAuthState());
      var res = await authRepo.login(event.phone, event.password);
      if(res.statusCode == 401 || res.statusCode == 400){ emit(ErrorAuthState(message: "Wrong phone number or password")); return; }
      if(res.statusCode != 200){ emit(ErrorAuthState(message: "Could not reach the server. Try again.")); return; }
      Account account = res.data;
      if(!account.isKnown){ await authRepo.logout(); emit(ErrorAuthState(message: "This account has no screen in the app.")); return; }
      emit(LoggedInAuthState(account: account));
    },);
    on<LogoutEvent>((event, emit) async {
      await authRepo.logout();
      emit(LoggedOutAuthState());
    },);
  }
}