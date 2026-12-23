import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';

enum AccountType {
  donor('Donor', 'Donate or ask for blood', Icons.volunteer_activism),
  hospital('Hospital', 'Or a blood bank', Icons.local_hospital);

  const AccountType(this.label, this.hint, this.icon);

  final String label;
  final String hint;
  final IconData icon;
}

/// Remembers the choice between creating the account and filling in the
/// profile, which are separate pages.
class AccountTypeChoice extends ValueNotifier<AccountType> {
  AccountTypeChoice() : super(AccountType.donor);
}

class AccountTypeSelector extends StatelessWidget {
  const AccountTypeSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final choice = context.watch<AccountTypeChoice>();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final type in AccountType.values) ...[
            if (type != AccountType.values.first) const SizedBox(width: 12),
            Expanded(
              child: _TypeCard(
                type: type,
                selected: type == choice.value,
                onTap: () => choice.value = type,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final AccountType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? AppColors.tint : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected ? AppColors.primary : AppColors.outline,
              width: selected ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Icon(
                    type.icon,
                    size: 32,
                    color: selected ? AppColors.primary : AppColors.muted,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    type.label,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    type.hint,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
