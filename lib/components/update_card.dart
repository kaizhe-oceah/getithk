// Project imports:
import '../imports.dart';
import '../services/app_update_service.dart';

/// Asks the player to update before entering the app.
class UpdateCard extends StatefulWidget {
  final AppUpdate update;
  final VoidCallback onContinue;

  const UpdateCard({required this.update, required this.onContinue, super.key});

  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<UpdateCard> {
  bool _storeOpened = false;

  // Shown only after a trip to the store: if the store's version number is ever
  // higher than the real build, updating can't clear this card.
  bool _canContinue = false;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_storeOpened) setState(() => _canContinue = true);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    _storeOpened = true;
    final bool opened = await AppUpdateService.openStore(widget.update);
    if (!opened && mounted) setState(() => _canContinue = true);
  }

  @override
  Widget build(BuildContext context) {
    final AppUpdate update = widget.update;
    final String notes = update.releaseNotes ?? '';

    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 16).r,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16).r,
        padding: const EdgeInsets.all(20).r,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.55,
        ),
        decoration: BoxDecoration(
          color: context.color.surface,
          borderRadius: BorderRadius.circular(20).r,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppText(
              context.tr(AppStrings.newVersion),
              fontSize: kFont18,
              fontWeight: FontWeight.bold,
            ),
            4.verticalSpace,
            AppText(
              '${update.installedVersion} → ${update.storeVersion}',
              color: AppColors.textLightColor,
            ),
            12.verticalSpace,
            AppText(
              context.tr(AppStrings.updateRequiredDesc),
              fontSize: kFont14,
            ),
            if (notes.isNotEmpty) ...[
              12.verticalSpace,
              Flexible(
                child: SingleChildScrollView(
                  child: AppText(
                    notes,
                    color: AppColors.textLightColor,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            20.verticalSpace,
            AppButtonWidget(
              text: context.tr(AppStrings.update),
              textSize: kFont15,
              padding: const EdgeInsets.symmetric(vertical: 12).r,
              onTap: _openStore,
            ),
            if (_canContinue)
              InkWellWrapper(
                cooldownDuration: const Duration(seconds: 2),
                onTap: widget.onContinue,
                child: Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 2).r,
                  child: AppText(
                    context.tr(AppStrings.alreadyUpdatedContinue),
                    color: AppColors.textLightColor,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
