import 'package:matri_kavach/Auth/Domain/Account.dart';

class AuthStates {}
class InitialAuthState extends AuthStates{}
class LoadingAuthState extends AuthStates{}
class LoggedInAuthState extends AuthStates{
  Account account;
  LoggedInAuthState({required this.account});
}
class LoggedOutAuthState extends AuthStates{}
class ErrorAuthState extends AuthStates{
  String message;
  ErrorAuthState({required this.message});
}