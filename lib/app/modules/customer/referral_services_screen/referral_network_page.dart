import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referal_network_controller.dart';

class ViewAllReferralNetworkPage extends StatelessWidget {
  const ViewAllReferralNetworkPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ViewAllReferralNetworkController());

    return Scaffold(
      appBar: AppBar(title: const Text("All Referrals")),
      body: Column(
        children: [
          // 🔍 Search Bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: controller.filterNetwork,
              decoration: InputDecoration(
                hintText: "Search users...",
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          // 📋 List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (controller.filteredNetwork.isEmpty) {
                return const Center(child: Text("No referrals found"));
              }

              return ListView.builder(
                itemCount: controller.filteredNetwork.length,
                itemBuilder: (context, index) {
                  final user = controller.filteredNetwork[index];

                  return Card(
                    margin: const EdgeInsets.all(8),
                    child: ExpansionTile(
                      title: Text(user.name),
                      subtitle: Text(
                        "Joined: ${user.joined.toString().substring(0, 10)}",
                      ),
                      children:
                          user.level2Users.map((l2) {
                            return ListTile(
                              leading: const Icon(Icons.arrow_right),
                              title: Text(l2.name),
                              subtitle: Text(
                                "Joined: ${l2.joined.toString().substring(0, 10)}",
                              ),
                            );
                          }).toList(),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
