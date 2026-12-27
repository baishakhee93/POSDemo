import 'package:get/get.dart';
import '../repositories/pos_repository.dart';

class DashboardViewModel extends GetxController {
  final PosRepository _repository = PosRepository();

  var totalSalesToday = 0.0.obs;
  var activeOrdersCount = 0.obs;
  var lowStockCount = 0.obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchSummary();
  }

  Future<void> fetchSummary() async {
    isLoading.value = true;
    try {
      final summary = await _repository.getDashboardSummary();
      if (summary is Map) {
        totalSalesToday.value = (summary['totalSalesToday'] ?? 0.0).toDouble();
        activeOrdersCount.value = summary['activeOrders'] ?? 0;
        lowStockCount.value = summary['lowStockItems'] ?? 0;
      }
    } catch (error) {
      Get.snackbar("Dashboard unavailable", error.toString());
    } finally {
      isLoading.value = false;
    }
  }
}
