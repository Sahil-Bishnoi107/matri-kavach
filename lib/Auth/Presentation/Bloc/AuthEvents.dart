class AuthEvents {}

class RestoreSessionEvent extends AuthEvents{}

class LoginEvent extends AuthEvents{
  String phone;
  String password;
  LoginEvent({required this.phone,required this.password});
}

class LogoutEvent extends AuthEvents{}