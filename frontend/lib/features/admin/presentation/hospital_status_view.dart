import 'dart:ui';

import '../../../core/theme/app_theme.dart';
import '../../hospitals/data/hospital.dart';

extension HospitalStatusView on HospitalStatus {
  String get label => switch (this) {
        HospitalStatus.pending => 'Waiting for approval',
        HospitalStatus.approved => 'Approved',
        HospitalStatus.rejected => 'Rejected',
      };

  Color get color => switch (this) {
        HospitalStatus.pending => AppColors.warning,
        HospitalStatus.approved => AppColors.success,
        HospitalStatus.rejected => AppColors.muted,
      };
}
