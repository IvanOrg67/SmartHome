import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Tarjeta de sensor/control reutilizable
class DeviceCard extends StatelessWidget {
  final String title;
  final String status;
  final IconData icon;
  final Color color;
  final bool isActive;
  final bool isLoading;
  final VoidCallback? onTap;

  const DeviceCard({
    super.key,
    required this.title,
    required this.status,
    required this.icon,
    required this.color,
    this.isActive = false,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive ? color : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isActive 
                  ? color.withOpacity(0.3) 
                  : Colors.black.withOpacity(0.05),
              blurRadius: isActive ? 20 : 10,
              offset: Offset(0, isActive ? 10 : 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isActive 
                        ? Colors.white.withOpacity(0.2)
                        : color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: isLoading
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: isActive ? Colors.white : color,
                          ),
                        )
                      : Icon(
                          icon,
                          color: isActive ? Colors.white : color,
                          size: 24,
                        ),
                ),
                if (!isLoading)
                  Icon(
                    Icons.power_settings_new,
                    color: isActive 
                        ? Colors.white.withOpacity(0.7)
                        : Colors.grey.withOpacity(0.3),
                    size: 20,
                  ),
              ],
            ),
            const Spacer(),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isActive ? Colors.white : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                fontSize: 13,
                color: isActive 
                    ? Colors.white.withOpacity(0.8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
