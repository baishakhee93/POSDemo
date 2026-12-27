import 'package:get/get.dart';
import '../repositories/pos_repository.dart';
import '../api/ipypos_api.dart';

class AuthViewModel extends GetxController {
  final PosRepository _repository = PosRepository();

  var isLoggedIn = false.obs;
  var isLoading = false.obs;
  var errorMessage = ''.obs;
  var currentUser = 'Cashier 1'.obs;

  Future<bool> login(String username, String password) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      await _repository.login(username, password);
      isLoggedIn.value = true;
      currentUser.value = username;
      isLoading.value = false;
      return true;
    } catch (e) {
      errorMessage.value = 'Login failed: $e';
      isLoading.value = false;
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await AuthService().logout();
    } catch (_) {
      // The token is cleared even when the backend is unavailable.
    }
    isLoggedIn.value = false;
    currentUser.value = 'Cashier 1';
  }
}
