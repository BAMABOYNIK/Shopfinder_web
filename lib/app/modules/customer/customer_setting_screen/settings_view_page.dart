import 'package:shopfinder/app/config/app_branding.dart';
// lib/app/modules/settings/settings_view_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../home_introduction/home_introduction_overlay.dart';

import 'SettingsController.dart'; // ← adjust path if needed

class SettingsViewPage extends StatelessWidget {
  const SettingsViewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SettingsController>();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_outlined),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          const SizedBox(height: 12),

          // ── NOTIFICATIONS SECTION ────────────────────────────────────────
          _buildSectionHeader('Notifications'),
          const SizedBox(height: 8),
          Obx(
            () => _buildDisabledSwitchTile(
              icon: Icons.notifications_outlined,
              title: 'Push Notifications',
              subtitle: 'Currently unavailable',
              value: controller.notificationsEnabled.value,
            ),
          ),

          const SizedBox(height: 32),

          // ── LANGUAGE SECTION ─────────────────────────────────────────────
          _buildSectionHeader('App Language'),
          const SizedBox(height: 8),
          _buildDisabledInfoTile(
            icon: Icons.language_rounded,
            title: 'Language',
            value: 'English',
            subtitle: 'Only English is currently supported',
          ),

          const SizedBox(height: 32),

          // ── APPEARANCE / THEME SECTION ───────────────────────────────────
          _buildSectionHeader('Appearance'),
          const SizedBox(height: 8),
          _buildDisabledInfoTile(
            icon: Icons.light_mode_outlined,
            title: 'Theme',
            value: 'Light',
            subtitle: 'Only Light theme is currently available',
          ),




          const SizedBox(height: 48),

          // Info / Version footer
          Center(
            child: Column(
              children: [
                Text(
                  'Version 1.0.0',
                  style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                ),
                const SizedBox(height: 6),
                Text(
                  '© ${DateTime.now().year} ${AppBranding.name}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                ),
              ],
            ),
          ),

          const SizedBox(height: 60),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: Colors.grey[800],
        ),
      ),
    );
  }

  Widget _buildDisabledSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
  }) {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: SwitchListTile(
        secondary: Icon(icon, color: Colors.grey.shade500, size: 26),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        ),
        value: value,
        activeColor: Colors.grey,
        inactiveTrackColor: Colors.grey.shade300,
        inactiveThumbColor: Colors.grey.shade100,
        onChanged: null,
        // ← disabled
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }


  Widget _buildDisabledInfoTile({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
  }) {
    return Card(
      elevation: 0,
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.grey.shade500, size: 26),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade700,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
