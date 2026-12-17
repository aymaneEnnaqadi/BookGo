import 'package:bookgo/data/models/auth_model.dart';
import 'package:bookgo/data/models/user_model.dart';
import 'package:bookgo/data/services/account_api.dart';
import 'package:bookgo/data/services/token_storage.dart';
import 'package:bookgo/domain/models/app_exception.dart';

const salma = UserModel(
  id: '10000000-0000-4000-8000-000000000001',
  fullName: 'Salma Bennani',
  email: 'salma.bennani@example.com',
  phone: '+212661234567',
  roles: ['MEMBER'],
);

/// The long name and email of the mockups.
const fatima = UserModel(
  id: '10000000-0000-4000-8000-000000000002',
  fullName: 'Fatima-Zahra El Idrissi Benjelloun',
  email: 'fatimazahra.elidrissi@example.com',
  phone: '+212661234567',
  roles: ['MEMBER'],
);

const networkError = AppException(
  code: AppException.networkCode,
  message:
      'Connexion au serveur impossible. Vérifiez votre réseau, puis '
      'réessayez.',
);

const emailTaken = AppException(
  code: 'EMAIL_ALREADY_EXISTS',
  message: 'Cette adresse email est déjà utilisée.',
);

class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage({this.token, this.email});

  String? token;
  String? email;

  @override
  Future<String?> read() async => token;
  @override
  Future<void> save(String token) async => this.token = token;
  @override
  Future<void> clear() async => token = null;
  @override
  Future<String?> readEmail() async => email;
  @override
  Future<void> saveEmail(String email) async => this.email = email;
  @override
  Future<void> clearEmail() async => email = null;
}

/// Answers like User Service. Replace a function to make it fail or wait.
class FakeAccountApi implements AccountApi {
  /// Method names and values received, in order.
  final calls = <String>[];

  Future<UserModel> Function() onRegister = () async => salma;
  Future<AuthModel> Function() onLogin = () async =>
      const AuthModel(accessToken: 'jwt', user: salma);
  Future<UserModel> Function() onGetProfile = () async => salma;
  Future<UserModel> Function(UserModel user) onUpdate = (user) async => user;

  @override
  Future<UserModel> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) {
    calls.add('register $fullName, $email, $phone, $password');
    return onRegister();
  }

  @override
  Future<AuthModel> login({required String email, required String password}) {
    calls.add('login $email, $password');
    return onLogin();
  }

  @override
  Future<UserModel> getProfile() {
    calls.add('getProfile');
    return onGetProfile();
  }

  @override
  Future<UserModel> updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) {
    calls.add('updateProfile $fullName, $email, $phone');
    return onUpdate(
      UserModel(
        id: salma.id,
        fullName: fullName,
        email: email,
        phone: phone,
        roles: salma.roles,
      ),
    );
  }
}
