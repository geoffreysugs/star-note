import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../location/site_controller.dart';
import 'equipment_controller.dart';
import 'setup_wizard_page.dart';

/// Opens the setup wizard over [child] on the very first launch.
///
/// `setupCompleted` is stored as soon as the first launch has been looked at,
/// so neither skipping nor later removing every site brings the wizard back.
/// Nothing happens when saved data cannot be read or cannot be kept: the
/// wizard would return at every launch.
class FirstRunWizard extends StatefulWidget {
  const FirstRunWizard({super.key, required this.child});

  final Widget child;

  @override
  State<FirstRunWizard> createState() => _FirstRunWizardState();
}

class _FirstRunWizardState extends State<FirstRunWizard> {
  SiteController? _sites;
  EquipmentController? _equipment;
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_sites != null) return;
    _sites = LocationScope.of(context).sites..addListener(_check);
    _equipment = EquipmentScope.of(context)..addListener(_check);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  void _check() {
    final SiteController sites = _sites!;
    final EquipmentController equipment = _equipment!;
    if (!mounted || _checked || !sites.loaded || !equipment.loaded) return;
    _checked = true;
    if (equipment.value.setupCompleted ||
        equipment.readFailed ||
        equipment.sessionOnly ||
        sites.readFailed ||
        sites.sessionOnly) {
      return;
    }
    final bool fresh =
        sites.value.sites.isEmpty && equipment.value.profiles.isEmpty;
    // A failed write only means the question is asked again next time.
    unawaited(equipment.markSetupCompleted().catchError((Object _) {}));
    if (!fresh) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => const SetupWizardPage(firstRun: true),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sites?.removeListener(_check);
    _equipment?.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
