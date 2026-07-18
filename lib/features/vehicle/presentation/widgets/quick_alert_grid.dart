import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class QuickAlertGrid extends StatelessWidget {
  final Function(String alertType) onAlertSelected;
  final bool isSending;

  const QuickAlertGrid({
    super.key,
    required this.onAlertSelected,
    required this.isSending,
  });

  @override
  Widget build(BuildContext context) {
    final List<_AlertItem> alerts = [
      _AlertItem(
        type: 'Wrong Parking',
        icon: Icons.local_parking_rounded,
        title: 'Wrong Parking',
        subtitle: 'Blocking a driveway or other vehicles',
        color: AppColors.alertWrongParking,
      ),
      _AlertItem(
        type: 'Window Open',
        icon: Icons.sensor_window_rounded,
        title: 'Window Open',
        subtitle: 'Left open in public or during rain',
        color: AppColors.alertWindowOpen,
      ),
      _AlertItem(
        type: 'Lights On',
        icon: Icons.lightbulb_outline_rounded,
        title: 'Lights On',
        subtitle: 'Headlights or cabin lights left on',
        color: AppColors.alertLightsOn,
      ),
    ];

    // Responsive: grid layout handles different widths cleanly
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 12.0),
          child: Text(
            'QUICK ALERT OWNER',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: AppColors.textSecondary,
                ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 1, // Full width stack is easier to read, or we can make it 2 on wide screens
            mainAxisExtent: 90,
            mainAxisSpacing: 12.0,
          ),
          itemCount: alerts.length,
          itemBuilder: (context, index) {
            final alert = alerts[index];
            return _AlertCard(
              item: alert,
              onTap: () => onAlertSelected(alert.type),
              disabled: isSending,
            );
          },
        ),
      ],
    );
  }
}

class _AlertItem {
  final String type;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _AlertItem({
    required this.type,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}

class _AlertCard extends StatefulWidget {
  final _AlertItem item;
  final VoidCallback onTap;
  final bool disabled;

  const _AlertCard({
    required this.item,
    required this.onTap,
    required this.disabled,
  });

  @override
  State<_AlertCard> createState() => _AlertCardState();
}

class _AlertCardState extends State<_AlertCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered && !widget.disabled ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 150),
        child: InkWell(
          onTap: widget.disabled ? null : widget.onTap,
          borderRadius: BorderRadius.circular(16.0),
          splashColor: widget.item.color.withOpacity(0.15),
          highlightColor: widget.item.color.withOpacity(0.05),
          child: Ink(
            decoration: BoxDecoration(
              gradient: AppColors.cardGradient,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: _isHovered && !widget.disabled
                    ? widget.item.color.withOpacity(0.8)
                    : widget.item.color.withOpacity(0.2),
                width: 1.5,
              ),
              boxShadow: _isHovered && !widget.disabled
                  ? [
                      BoxShadow(
                        color: widget.item.color.withOpacity(0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                children: [
                  // Icon container with glowing colored background
                  Container(
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: widget.item.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: widget.item.color.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      widget.item.icon,
                      color: widget.item.color,
                      size: 28.0,
                    ),
                  ),
                  const SizedBox(width: 16.0),
                  
                  // Text labels
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.item.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          widget.item.subtitle,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  
                  // Arrow indicator
                  Icon(
                    Icons.chevron_right_rounded,
                    color: widget.item.color.withOpacity(0.6),
                    size: 24.0,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
