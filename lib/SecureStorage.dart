import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// the sign-in token and the signed-in account, kept in the phone's keystore so the app stays signed in after a restart
class SecureStorage{
  final FlutterSecureStorage storage = const FlutterSecureStorage();

  Future<void> saveSession(String token,String accountJson)async{
    await storage.write(key: "token",value: token);
    await storage.write(key: "account",value: accountJson);
  }

  Future<String?> readToken()async{
    return storage.read(key: "token");
  }

  Future<String?> readAccount()async{
    return storage.read(key: "account");
  }

  Future<void> clear()async{
    await storage.delete(key: "token");
    await storage.delete(key: "account");
  }
}