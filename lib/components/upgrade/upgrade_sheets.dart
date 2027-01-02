// Package imports:
import 'package:modal_bottom_sheet/modal_bottom_sheet.dart';

// Project imports:
import '../../controllers/upgrade_controller.dart';
import '../../imports.dart';
import '../../models/upgrade_config_model.dart';
import '../../models/upgrade_target_model.dart';
import '../../utils/upgrade_math.dart';
import '../sub_product/sub_product_parts.dart';
import 'upgrade_parts.dart';

Future<T?> _showSheet<T>(Widget child) => showBarModalBottomSheet<T>(
  context: NavigationService.context,
  barrierColor: AppColors.blackColor.wOpacity(0.54),
  shape: BottomSheetHelper.roundShapeBorder,
  backgroundColor: AppColors.surfaceColor,
  overlayStyle: AppColors.headerOverlayStyle,
  topControl: const SizedBox.shrink(),
  builder: (_) => child,
);

/// A sheet's body: its title with a close button, then [children], above
/// the keyboard.
class _Sheet extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Sheet({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16.r,
          8.r,
          16.r,
          16.r + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 40.r,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AppText(
                    context.tr(title),
                    fontSize: kFont16,
                    fontWeight: FontWeight.w700,
                  ),
                  Positioned(
                    right: 0,
                    child: InkWellWrapper(
                      onTap: () => AppNavigator.pop(context),
                      child: Padding(
                        padding: const EdgeInsets.all(4).r,
                        child: Icon(Icons.close_rounded, size: 22.r),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            10.heightSpace,
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class UpgradeSortSheet extends StatelessWidget {
  final List<UpgradeSort> options;
  final UpgradeSort selected;
  final ValueChanged<UpgradeSort> onSelected;

  const UpgradeSortSheet({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  static Future<void> show({
    required List<UpgradeSort> options,
    required UpgradeSort selected,
    required ValueChanged<UpgradeSort> onSelected,
  }) => _showSheet<void>(
    UpgradeSortSheet(
      options: options,
      selected: selected,
      onSelected: onSelected,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Color primary = context.color.primary;

    return _Sheet(
      title: AppStrings.upgradeSort,
      children: [
        for (final UpgradeSort sort in options)
          InkWellWrapper(
            onTap: () {
              AppNavigator.pop(context);
              onSelected(sort);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13).r,
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      context.tr(sort.label),
                      fontSize: kFont14,
                      fontWeight: sort == selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: sort == selected ? primary : null,
                    ),
                  ),
                  if (sort == selected)
                    Icon(Icons.check_rounded, size: 20.r, color: primary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The last look before an upgrade: what goes in, what may come out, the
/// chance, and that the cards are gone either way. Closes with true on
/// 確認升級.
class UpgradeConfirmSheet extends StatelessWidget {
  final List<UpgradePick> picks;
  final UpgradeTargetModel target;
  final UpgradeChance chance;
  final double amount;
  final int count;

  const UpgradeConfirmSheet({
    required this.picks,
    required this.target,
    required this.chance,
    required this.amount,
    required this.count,
    super.key,
  });

  static Future<bool?> show({
    required List<UpgradePick> picks,
    required UpgradeTargetModel target,
    required UpgradeChance chance,
    required double amount,
    required int count,
  }) => _showSheet<bool>(
    UpgradeConfirmSheet(
      picks: picks,
      target: target,
      chance: chance,
      amount: amount,
      count: count,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Color primary = context.color.primary;
    final EdgeInsets buttonPadding = const EdgeInsets.symmetric(vertical: 13).r;

    return _Sheet(
      title: AppStrings.upgradeConfirmTitle,
      children: [
        Row(
          children: [
            Expanded(
              child: _side(
                image: picks.firstOrNull?.stock.image,
                quantity: count,
                title: context.tr(
                  AppStrings.upgradeCardsCount,
                  args: ['$count'],
                ),
                amount: amount,
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 22.r, color: primary),
            Expanded(
              child: _side(
                image: target.image,
                title: target.name ?? '',
                amount: upgradeAmount(target.amount),
              ),
            ),
          ],
        ),
        14.heightSpace,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10).r,
          decoration: BoxDecoration(
            color: AppColors.greyBackgroundColor,
            borderRadius: BorderRadius.circular(10).r,
          ),
          child: Row(
            children: [
              Expanded(
                child: AppText(
                  context.tr(AppStrings.upgradeSuccessRate),
                  fontSize: kFont13,
                ),
              ),
              AppText(
                chance.text,
                fontSize: kFont18,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ],
          ),
        ),
        10.heightSpace,
        UpgradeNotice(
          text: context.tr(AppStrings.upgradeConfirmWarning, args: ['$count']),
        ),
        18.heightSpace,
        Row(
          children: [
            Expanded(
              child: AppButtonWidget(
                text: context.tr(AppStrings.cancel),
                radius: 10,
                fontWeight: FontWeight.w600,
                buttonColor: AppColors.greyBackgroundColor,
                textColor: AppColors.loginTextColor,
                padding: buttonPadding,
                onTap: () => AppNavigator.pop(context),
              ),
            ),
            12.widthSpace,
            Expanded(
              child: AppButtonWidget(
                text: context.tr(AppStrings.upgradeConfirmTitle),
                radius: 10,
                fontWeight: FontWeight.w600,
                textColor: AppColors.whiteColor,
                padding: buttonPadding,
                onTap: () => AppNavigator.pop(context, true),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _side({
    required String? image,
    required String title,
    required double amount,
    int quantity = 1,
  }) {
    return Column(
      children: [
        SizedBox(
          width: 64.r,
          child: AspectRatio(
            aspectRatio: SubProductTile.imageAspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppImage(
                  name: image,
                  fit: BoxFit.contain,
                  borderRadius: BorderRadius.circular(6).r,
                ),
                if (quantity > 1)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: SubProductQuantityBadge(quantity: quantity),
                  ),
              ],
            ),
          ),
        ),
        8.heightSpace,
        AppText(
          title,
          fontSize: kFont12,
          fontWeight: FontWeight.w600,
          maxLines: 1,
          isOverflow: true,
          textAlign: TextAlign.center,
        ),
        3.heightSpace,
        UpgradeAmount(amount: amount),
      ],
    );
  }
}

/// A tinted box with an icon and a line or two to take note of.
class UpgradeNotice extends StatelessWidget {
  final String text;

  const UpgradeNotice({required this.text, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10).r,
      decoration: BoxDecoration(
        color: AppColors.toastWarningColor.wOpacity(0.12),
        borderRadius: BorderRadius.circular(10).r,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1.r),
            child: Icon(
              Icons.info_outline_rounded,
              size: 16.r,
              color: AppColors.toastWarningColor,
            ),
          ),
          8.widthSpace,
          Expanded(child: AppText(text, fontSize: kFont12, height: 1.4)),
        ],
      ),
    );
  }
}

/// A label over a long value (a seed, an order number) that copies on tap.
class UpgradeCopyField extends StatelessWidget {
  final String label;
  final String value;

  const UpgradeCopyField({required this.label, required this.value, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(label, fontSize: kFont12, color: AppColors.loginHintColor),
        4.heightSpace,
        InkWellWrapper(
          onTap: () => copyToClipboard(contentToCopy: value),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10).r,
            decoration: BoxDecoration(
              color: AppColors.greyBackgroundColor,
              borderRadius: BorderRadius.circular(10).r,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AppText(value, fontSize: kFont12, height: 1.35),
                ),
                8.widthSpace,
                Icon(
                  Icons.copy_rounded,
                  size: 15.r,
                  color: AppColors.loginHintColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The seeds the next upgrade rolls with: the player can set their own
/// client seed, or rotate, which reveals the server's and starts a new one.
class UpgradeFairnessSheet extends StatefulWidget {
  final UpgradeSeedModel? seed;
  final ValueChanged<UpgradeSeedModel> onChanged;

  const UpgradeFairnessSheet({
    required this.seed,
    required this.onChanged,
    super.key,
  });

  static Future<void> show({
    required UpgradeSeedModel? seed,
    required ValueChanged<UpgradeSeedModel> onChanged,
  }) =>
      _showSheet<void>(UpgradeFairnessSheet(seed: seed, onChanged: onChanged));

  @override
  State<UpgradeFairnessSheet> createState() => _UpgradeFairnessSheetState();
}

class _UpgradeFairnessSheetState extends State<UpgradeFairnessSheet> {
  static final RegExp _validSeed = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

  late UpgradeSeedModel? _seed = widget.seed;
  late final TextEditingController _clientSeed = TextEditingController(
    text: _seed?.clientSeed,
  );

  /// The server seed the last rotation revealed.
  String? _revealed;

  @override
  void dispose() {
    _clientSeed.dispose();
    super.dispose();
  }

  void _apply(dynamic json) {
    final UpgradeSeedModel? seed = UpgradeSeedModel.tryParse(json);
    if (seed == null) return;

    widget.onChanged(seed);
    if (mounted) setState(() => _seed = seed);
  }

  Future<void> _onSave() async {
    final String text = _clientSeed.text.trim();
    if (!_validSeed.hasMatch(text)) {
      ToastHelper.warning(context.tr(AppStrings.upgradeClientSeedHint));
      return;
    }

    unfocusKeyboard();
    await ApiService.api.changeUpgradeClientSeed(
      clientSeed: text,
      showLoader: true,
      onSuccess: (response) {
        response.showMessage();
        final dynamic data = response.data;
        _apply(data is Map ? data['seed'] : null);
      },
    );
  }

  Future<void> _onRotate() async {
    unfocusKeyboard();
    await ApiService.api.rotateUpgradeSeed(
      showLoader: true,
      onSuccess: (response) {
        final dynamic data = response.data;
        if (data is! Map) return;

        response.showMessage();
        final dynamic revealed = data['revealed'];
        _revealed = revealed is Map
            ? revealed['server_seed']?.toString()
            : null;
        _apply(data['seed']);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final UpgradeSeedModel? seed = _seed;
    final String? revealed = _revealed;

    return _Sheet(
      title: AppStrings.upgradeFairness,
      children: [
        AppText(
          context.tr(AppStrings.upgradeFairnessDesc),
          fontSize: kFont12,
          color: AppColors.loginHintColor,
          height: 1.5,
        ),
        if (seed != null) ...[
          14.heightSpace,
          UpgradeCopyField(
            label: context.tr(AppStrings.upgradeServerSeedHash),
            value: seed.serverSeedHash,
          ),
          12.heightSpace,
          AppText(
            context.tr(AppStrings.upgradeClientSeed),
            fontSize: kFont12,
            color: AppColors.loginHintColor,
          ),
          4.heightSpace,
          Row(
            children: [
              Expanded(
                child: AppTextFormField(
                  controller: _clientSeed,
                  hintText: context.tr(AppStrings.upgradeClientSeedHint),
                  maxLength: 64,
                  radius: 10,
                  verticalPadding: 11,
                  horizontalPadding: 12,
                  backgroundColor: AppColors.greyBackgroundColor,
                  borderColor: AppColors.transparentColor,
                  focusBorderColor: AppColors.transparentColor,
                  textInputAction: TextInputAction.done,
                ),
              ),
              8.widthSpace,
              AppButtonWidget(
                text: context.tr(AppStrings.save),
                radius: 10,
                textSize: kFont13,
                textColor: AppColors.whiteColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ).r,
                onTap: _onSave,
              ),
            ],
          ),
          12.heightSpace,
          Row(
            children: [
              Expanded(
                child: AppText(
                  context.tr(AppStrings.upgradeNonce),
                  fontSize: kFont12,
                  color: AppColors.loginHintColor,
                ),
              ),
              AppText(
                '${seed.nonce}',
                fontSize: kFont13,
                fontWeight: FontWeight.w600,
              ),
            ],
          ),
        ],
        if (revealed != null) ...[
          14.heightSpace,
          UpgradeCopyField(
            label: context.tr(AppStrings.upgradeRevealedSeed),
            value: revealed,
          ),
        ],
        18.heightSpace,
        AppButtonWidget(
          text: context.tr(AppStrings.upgradeRotateSeed),
          radius: 10,
          fontWeight: FontWeight.w600,
          buttonColor: AppColors.greyBackgroundColor,
          textColor: AppColors.loginTextColor,
          padding: const EdgeInsets.symmetric(vertical: 13).r,
          onTap: _onRotate,
        ),
        6.heightSpace,
        AppText(
          context.tr(AppStrings.upgradeRotateSeedDesc),
          fontSize: kFont11,
          color: AppColors.loginHintColor,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// 玩法說明: the steps, with the limits as the admin has them now.
class UpgradeHelpSheet extends StatelessWidget {
  final UpgradeConfigModel? config;

  const UpgradeHelpSheet({required this.config, super.key});

  static Future<void> show({required UpgradeConfigModel? config}) =>
      _showSheet<void>(UpgradeHelpSheet(config: config));

  static String _percent(String? value) =>
      formatUpgradePercent(upgradeAmount(value));

  @override
  Widget build(BuildContext context) {
    final UpgradeConfigModel? config = this.config;
    final List<String> steps = [
      context.tr(
        AppStrings.upgradeHelp1,
        args: ['${config?.maxInputNum ?? 1}'],
      ),
      context.tr(AppStrings.upgradeHelp2),
      context.tr(
        AppStrings.upgradeHelp3,
        args: [
          _percent(config?.minSuccessPercentage),
          _percent(config?.maxSuccessPercentage ?? '100'),
        ],
      ),
      context.tr(AppStrings.upgradeHelp4),
    ];

    return _Sheet(
      title: AppStrings.upgradeHowToPlay,
      children: [
        for (final (int index, String step) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12).r,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 22.r,
                  height: 22.r,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.color.primary,
                    shape: BoxShape.circle,
                  ),
                  child: AppText(
                    '${index + 1}',
                    fontSize: kFont12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.whiteColor,
                  ),
                ),
                10.widthSpace,
                Expanded(child: AppText(step, fontSize: kFont13, height: 1.45)),
              ],
            ),
          ),
        UpgradeNotice(text: context.tr(AppStrings.upgradeHintReady)),
      ],
    );
  }
}
