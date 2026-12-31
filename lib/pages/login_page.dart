// Dart imports:
import 'dart:math' as math;

// Package imports:
import 'package:intl_phone_number_input/intl_phone_number_input.dart';

// Project imports:
import '../components/default/bottom_nav_bar_widget.dart';
import '../controllers/login_controller.dart';
import '../controllers/register_controller.dart';
import '../controllers/reset_password_controller.dart';
import '../imports.dart';
import 'tnc_page.dart';

/// 登入 and 註冊 tabs, each a list of ways in, then the picked one's form.
class LoginPage extends StatefulWidget {
  final bool isRegister;
  final bool isTab;

  const LoginPage({this.isRegister = false, this.isTab = false, super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  static const String _emailHint = 'example@getithk.com';
  static const String _phoneHint = '91234567';
  static const int _minPasswordLength = ResetPasswordController.minLength;
  static const double _fieldRadius = 12;

  /// One instance: the phone field resets whenever it gets a new one.
  static final PhoneNumber _initialPhoneNumber = PhoneNumber(
    isoCode: 'HK',
    dialCode: '+852',
  );

  late final TabController _tabController = TabController(
    length: 2,
    initialIndex: widget.isRegister ? 1 : 0,
    vsync: this,
  )..addListener(unfocusKeyboard);

  /// Whether each tab is on its form, past the list of ways in.
  bool _loginFormOpen = false;
  bool _registerFormOpen = false;

  late final TapGestureRecognizer _termsRecognizer = TapGestureRecognizer()
    ..onTap = () => TncPage.open(context, TncType.terms);
  late final TapGestureRecognizer _privacyRecognizer = TapGestureRecognizer()
    ..onTap = () => TncPage.open(context, TncType.privacy);

  double get _fieldHeight => math.max(kMinInteractiveDimension, 48.r);

  @override
  void initState() {
    super.initState();
    context.read<AppController>().loadSocialLogins().ignore();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  void _onBack() {
    if (Navigator.of(context).canPop()) {
      AppNavigator.pop(context);
      return;
    }

    context.read<AppController>().navigateToTab(kBottomNavHome);
    AppNavigator.pushReplacementNamed(context, RouteName.mainPage);
  }

  void _openLogin(LoginController controller, LoginMethod method) {
    controller.onSelectMethod(method);
    setState(() => _loginFormOpen = true);
  }

  void _closeLogin(LoginController controller) {
    unfocusKeyboard();
    controller.passwordController.clear();
    setState(() => _loginFormOpen = false);
  }

  void _openRegister(RegisterController controller, ContactType type) {
    controller.onSelectType(type);
    setState(() => _registerFormOpen = true);
  }

  void _closeRegister(RegisterController controller) {
    unfocusKeyboard();
    controller.passwordController.clear();
    controller.confirmPasswordController.clear();
    controller.otpController.clear();
    setState(() => _registerFormOpen = false);
  }

  // as long as the hint asks for; the shared one takes 6
  String? _newPasswordValidator(RegisterController controller, String? value) {
    final int length = value?.length ?? 0;
    return length > 0 && length < _minPasswordLength
        ? context.tr(
            AppStrings.passwordMinimumLength,
            args: ['$_minPasswordLength'],
          )
        : controller.passwordValidator(value);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => LoginController()),
        ChangeNotifierProvider(create: (_) => RegisterController()),
      ],
      child: AppScaffold.basic(
        backgroundColor: AppColors.backgroundColor,
        forceOverlayStyle: AppColors.pageOverlayStyle,
        headerWidgets: [
          AppBarWidget(
            backgroundColor: AppColors.backgroundColor,
            isDivider: false,
            leading: widget.isTab ? null : AppBarBackButton(onTap: _onBack),
            title: AppLogo(height: 34.r),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20).r,
              child: _tabs(),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _tabPage(
                    Consumer<LoginController>(
                      builder: (context, controller, _) => _loginFormOpen
                          ? _loginForm(controller)
                          : _loginOptions(controller),
                    ),
                  ),
                  _tabPage(
                    Consumer<RegisterController>(
                      builder: (context, controller, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _registerFormOpen
                              ? _registerForm(controller)
                              : _registerOptions(controller),
                          16.heightSpace,
                          _registerAgreement(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabs() {
    final List<String> titles = [
      context.tr(AppStrings.login),
      context.tr(AppStrings.register),
    ];
    final Animation<double> animation = _tabController.animation!;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => Column(
        children: [
          Row(
            children: [
              for (int i = 0; i < titles.length; i++)
                _tab(
                  titles[i],
                  index: i,
                  selected: 1 - (animation.value - i).abs().clamp(0.0, 1.0),
                ),
            ],
          ),
          Align(
            alignment: Alignment(
              -1 + 2 * animation.value / (titles.length - 1),
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / titles.length,
              child: Container(height: 2, color: context.color.primary),
            ),
          ),
          Container(height: 1, color: AppColors.loginDividerColor),
        ],
      ),
    );
  }

  Widget _tab(String title, {required int index, required double selected}) {
    return Expanded(
      child: InkWellWrapper(
        onTap: () => _tabController.animateTo(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14).r,
          child: AppText(
            title,
            fontSize: kFont16,
            fontWeight: FontWeight.w600,
            color: Color.lerp(
              AppColors.loginHintColor,
              context.color.primary,
              selected,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _tabPage(Widget child) {
    final double bottomInset = widget.isTab
        ? BottomNavigationWidget.contentBottomInset(context)
        : 16.r + MediaQuery.paddingOf(context).bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20.r, 24.r, 20.r, bottomInset),
      child: child,
    );
  }

  Widget _loginOptions(LoginController controller) {
    return _options(
      emailText: context.tr(AppStrings.loginWithEmail),
      phoneText: context.tr(AppStrings.loginWithPhone),
      providerTextKey: AppStrings.loginWithProvider,
      onEmail: () => _openLogin(controller, LoginMethod.email),
      onPhone: () => _openLogin(controller, LoginMethod.phone),
      onSocial: controller.onSocialLogin,
    );
  }

  Widget _registerOptions(RegisterController controller) {
    return _options(
      emailText: context.tr(AppStrings.registerWithEmail),
      phoneText: context.tr(AppStrings.registerWithPhone),
      providerTextKey: AppStrings.registerWithProvider,
      onEmail: () => _openRegister(controller, ContactType.email),
      onPhone: () => _openRegister(controller, ContactType.phone),
      onSocial: controller.onSocialRegister,
    );
  }

  Widget _options({
    required String emailText,
    required String phoneText,
    required String providerTextKey,
    required VoidCallback onEmail,
    required VoidCallback onPhone,
    required ValueChanged<SocialProvider> onSocial,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _optionButton(
          icon: Icon(Icons.mail, size: 22.r, color: AppColors.whiteColor),
          text: emailText,
          onTap: onEmail,
        ),
        12.heightSpace,
        _optionButton(
          icon: Icon(Icons.call, size: 22.r, color: AppColors.whiteColor),
          text: phoneText,
          onTap: onPhone,
        ),
        Consumer<AppController>(
          builder: (context, app, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final SocialProvider provider in app.socialLogins) ...[
                12.heightSpace,
                _socialButton(
                  provider,
                  text: context.tr(providerTextKey, args: [provider.label]),
                  onTap: () => onSocial(provider),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _socialButton(
    SocialProvider provider, {
    required String text,
    required VoidCallback onTap,
  }) {
    final bool isGoogle = provider == SocialProvider.google;

    return _optionButton(
      icon: AppImage(
        name: switch (provider) {
          SocialProvider.google => AppAssets.icGoogle,
          SocialProvider.facebook => AppAssets.icFacebook,
          SocialProvider.apple => AppAssets.icApple,
        },
        width: 20.r,
        height: 20.r,
        color: isGoogle ? null : AppColors.whiteColor,
      ),
      text: text,
      buttonColor: switch (provider) {
        SocialProvider.google => AppColors.loginFieldColor,
        SocialProvider.facebook => AppColors.facebookColor,
        SocialProvider.apple => AppColors.blackColor,
      },
      textColor: isGoogle ? AppColors.loginTextColor : AppColors.whiteColor,
      onTap: onTap,
    );
  }

  Widget _optionButton({
    required Widget icon,
    required String text,
    Color? buttonColor,
    Color textColor = AppColors.whiteColor,
    required VoidCallback onTap,
  }) {
    return AppButtonWidget(
      buttonColor: buttonColor,
      radius: 16,
      padding: EdgeInsets.zero,
      onTap: onTap,
      builder: SizedBox(
        height: 52.r,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 18.r,
              width: 22.r,
              child: Center(child: icon),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48).r,
              child: AppText(
                text,
                fontSize: kFont14,
                fontWeight: FontWeight.w600,
                color: textColor,
                textAlign: TextAlign.center,
                isOverflow: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backToOptions(VoidCallback onTap) {
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWellWrapper(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 8, 4).r,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_back,
                size: 16.r,
                color: AppColors.loginLinkColor,
              ),
              4.widthSpace,
              AppText(
                context.tr(AppStrings.backToOptions),
                fontSize: kFont14,
                fontWeight: FontWeight.w500,
                color: AppColors.loginLinkColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _loginForm(LoginController controller) {
    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _backToOptions(() => _closeLogin(controller)),
          12.heightSpace,

          if (controller.method == LoginMethod.email)
            _textField(
              key: const ValueKey('email'),
              controller: controller.emailController,
              validator: StringValidator.emailValidator,
              textInputType: TextInputType.emailAddress,
              labelText: context.tr(AppStrings.email),
              hintText: _emailHint,
            )
          else
            _phoneField(
              key: const ValueKey('phone'),
              controller: controller.phoneController,
              onChanged: controller.onPhoneChanged,
            ),
          18.heightSpace,

          _textField(
            controller: controller.passwordController,
            validator: StringValidator.passwordValidator,
            obscureText: true,
            labelText: context.tr(AppStrings.password),
            hintText: _passwordHint,
          ),
          6.heightSpace,
          Align(
            alignment: Alignment.centerRight,
            child: InkWellWrapper(
              onTap: () => ToastHelper.showToast(
                context.tr(AppStrings.passwordResetUnavailable),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6).r,
                child: AppText(
                  context.tr(AppStrings.forgotPassword),
                  fontSize: kFont12,
                  color: AppColors.loginLinkColor,
                ),
              ),
            ),
          ),
          16.heightSpace,

          _submitButton(context.tr(AppStrings.login), controller.onLogin),
        ],
      ),
    );
  }

  Widget _registerForm(RegisterController controller) {
    final bool isEmail = controller.type == ContactType.email;

    return Form(
      key: controller.formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _backToOptions(() => _closeRegister(controller)),
          12.heightSpace,

          if (isEmail)
            _textField(
              key: const ValueKey('register_email'),
              controller: controller.emailController,
              validator: StringValidator.registerEmailValidator,
              textInputType: TextInputType.emailAddress,
              labelText: context.tr(AppStrings.email),
              hintText: _emailHint,
            )
          else
            _phoneField(
              key: const ValueKey('register_phone'),
              controller: controller.phoneController,
              onChanged: controller.onPhoneChanged,
              onChecking: controller.onPhoneChecking,
            ),
          18.heightSpace,

          _textField(
            controller: controller.passwordController,
            validator: (value) => _newPasswordValidator(controller, value),
            obscureText: true,
            labelText: context.tr(AppStrings.password),
            hintText: _passwordHint,
          ),
          18.heightSpace,

          _textField(
            controller: controller.confirmPasswordController,
            validator: controller.confirmPasswordValidator,
            obscureText: true,
            labelText: context.tr(AppStrings.confirmPassword),
            hintText: context.tr(AppStrings.reEnterPassword),
          ),
          18.heightSpace,

          _otpField(controller, isEmail: isEmail),
          18.heightSpace,

          _textField(
            controller: controller.referralCodeController,
            validator: (_) => null, // optional
            labelText: context.tr(AppStrings.referralCodeLabel),
            hintText: context.tr(AppStrings.referralCodeHint),
          ),
          24.heightSpace,

          _submitButton(context.tr(AppStrings.signUp), controller.onRegister),
        ],
      ),
    );
  }

  String get _passwordHint =>
      context.tr(AppStrings.passwordHint, args: ['$_minPasswordLength']);

  Widget _submitButton(String text, VoidCallback onTap) {
    return AppButtonWidget(
      text: text,
      radius: 28,
      textSize: kFont16,
      textColor: AppColors.whiteColor,
      padding: const EdgeInsets.symmetric(vertical: 15).r,
      onTap: onTap,
    );
  }

  Widget _textField({
    Key? key,
    required TextEditingController controller,
    required String? Function(String?) validator,
    String? labelText,
    required String hintText,
    TextInputType textInputType = TextInputType.text,
    List<TextInputFormatter>? textInputFormatter,
    bool obscureText = false,
  }) {
    return AppTextFormField(
      key: key,
      controller: controller,
      validator: validator,
      textInputType: textInputType,
      textInputFormatter: textInputFormatter,
      obscureText: obscureText ? true : null,
      obscureTextDisabledColor: AppColors.loginHintColor,
      errorTextSize: kFont12,
      radius: _fieldRadius,
      labelText: labelText,
      labelTextSize: kFont14,
      labelColor: AppColors.loginTextColor,
      textColor: AppColors.loginTextColor,
      textSize: kFont14,
      hintText: hintText,
      hintTextColor: AppColors.loginHintColor,
      borderColor: AppColors.loginDividerColor,
      prefixIcon: SizedBox(width: 16.r, height: _fieldHeight),
    );
  }

  Widget _phoneField({
    Key? key,
    required TextEditingController controller,
    required ValueChanged<PhoneNumber> onChanged,
    ValueChanged<bool>? onChecking,
  }) {
    return AppPhoneFormField(
      key: key,
      controller: controller,
      initPhoneNumber: _initialPhoneNumber,
      onChanged: onChanged,
      onChecking: onChecking ?? (_) {},
      separateCountry: true,
      height: _fieldHeight,
      radius: _fieldRadius,
      errorTextSize: kFont12,
      labelText: context.tr(AppStrings.phoneNumber),
      labelTextSize: kFont14,
      labelColor: AppColors.loginTextColor,
      textColor: AppColors.loginTextColor,
      textSize: kFont14,
      hintText: _phoneHint,
      hintTextColor: AppColors.loginHintColor,
      borderColor: AppColors.loginDividerColor,
    );
  }

  Widget _otpField(RegisterController controller, {required bool isEmail}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 5).r,
          child: AppText(
            context.tr(AppStrings.otp),
            fontSize: kFont14,
            fontWeight: FontWeight.w600,
            color: AppColors.loginTextColor,
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _textField(
                controller: controller.otpController,
                validator: StringValidator.otpValidator,
                textInputType: TextInputType.number,
                textInputFormatter: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                hintText: context.tr(AppStrings.otpHint),
              ),
            ),
            8.widthSpace,
            SizedBox(
              height: _fieldHeight,
              child: _otpButton(controller, isEmail: isEmail),
            ),
          ],
        ),
        if (isEmail) ...[
          6.heightSpace,
          AppText(
            context.tr(AppStrings.otpEmailNote),
            fontSize: kFont12,
            color: AppColors.loginLinkColor,
          ),
        ],
      ],
    );
  }

  /// 獲取驗證碼, then a countdown after a send, then 重新傳送. Only tappable
  /// when the email / phone is valid and not cooling down.
  Widget _otpButton(RegisterController controller, {required bool isEmail}) {
    final TextEditingController target = isEmail
        ? controller.emailController
        : controller.phoneController;

    return ListenableBuilder(
      listenable: Listenable.merge([
        target,
        controller.otpCooldown,
        controller.phoneValid,
      ]),
      builder: (context, _) {
        final int seconds = controller.otpCooldown.value;
        final bool canSend =
            seconds == 0 && controller.canSendOtpTo(target.text);

        return ConstrainedBox(
          // fixed minimum so the OTP field doesn't shift as the label changes
          constraints: BoxConstraints(minWidth: 96.r),
          child: AppButtonWidget(
            text: seconds > 0
                ? '${seconds}s'
                : context.tr(
                    controller.otpSent
                        ? AppStrings.resendOtp
                        : AppStrings.getOtp,
                  ),
            isMinWidth: true,
            radius: _fieldRadius,
            textSize: kFont13,
            textColor: AppColors.whiteColor,
            disabledColor: context.color.primary.wOpacity(0.5),
            padding: const EdgeInsets.symmetric(horizontal: 12).r,
            onTap: canSend ? controller.onSendOtp : null,
          ),
        );
      },
    );
  }

  Widget _registerAgreement() {
    final Color primary = context.color.primary;
    final TextStyle style = TextStyle(
      fontSize: kFont12.sp,
      color: AppColors.loginHintColor,
    );
    final TextStyle linkStyle = style.copyWith(
      color: primary,
      decoration: TextDecoration.underline,
      decorationColor: primary,
    );
    final List<TextSpan> links = [
      TextSpan(
        text: context.tr(AppStrings.termsOfService),
        style: linkStyle,
        recognizer: _termsRecognizer,
      ),
      TextSpan(
        text: context.tr(AppStrings.privacyPolicy),
        style: linkStyle,
        recognizer: _privacyRecognizer,
      ),
    ];

    final List<String> parts = context
        .tr(AppStrings.registerAgreement)
        .split('{}');

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (int i = 0; i < parts.length; i++) ...[
            TextSpan(text: parts[i]),
            if (i < parts.length - 1 && i < links.length) links[i],
          ],
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
