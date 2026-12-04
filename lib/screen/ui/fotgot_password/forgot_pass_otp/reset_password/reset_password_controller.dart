import 'package:digitalerp/app_routes/app_routes.dart';
import 'package:digitalerp/screen/base/base_controller.dart';
import 'package:digitalerp/screen/ui/fotgot_password/forgot_pass_otp/forgot_pass_otp_controller.dart';
import 'package:digitalerp/services/api_service/request_keys.dart';
import 'package:digitalerp/utils/app_constant.dart';
import 'package:digitalerp/utils/show_message.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

class ResetPasswordController extends AppBaseController {
  /// The user whose password is being reset. Read once from the route
  /// argument. It used to be `Get.find<ForgotPassOtpController>()` in a field:
  /// the OTP screen is already closed by then, so when the keyboard opened and
  /// the view rebuilt, that lookup threw and the release app showed a blank
  /// screen.
  final String? _userId = _resolveUserId();

  static String? _resolveUserId() {
    final arg = Get.arguments;
    if (arg != null && arg.toString().trim().isNotEmpty) {
      return arg.toString().trim();
    }
    if (Get.isRegistered<ForgotPassOtpController>()) {
      return Get.find<ForgotPassOtpController>().responseData;
    }
    return null;
  }

  final TextEditingController confirmPasswordCtrl = TextEditingController();
  final TextEditingController passwordCtrl = TextEditingController();
  final FocusNode passwordFocus = FocusNode();
  final FocusNode confirmPasswordFocus = FocusNode();
  bool isShowPassword = true;

  Future<void> clickOResetPassword() async {
    passwordFocus.unfocus();
    confirmPasswordFocus.unfocus();
    setBusy(true);
    try {
      if (_isValidate()) {
        if ((_userId ?? '').isEmpty || _userId == 'null') {
          ShowMessage.showSnackBar('Could not reset',
              'Session expired. Please request the OTP again.');
          return;
        }
        Map<String, String> body = {};
        body[RequestKeys.userId] = _userId!;
        body[RequestKeys.newPassword] = confirmPasswordCtrl.text.trim();
        var res = await api.resetPassword(body);
        if (res.status == 200) {
          Get.offAllNamed(AppRoutes.login);
          ShowMessage.showSnackBar('success', res.message.toString());
        } else {
          ShowMessage.showSnackBar('Server Res', res.message.toString());
        }
      }
    } catch (e) {
      ShowMessage.showSnackBar('Server Res', '$e');
    } finally {
      setBusy(false);
    }
  }

  void tapOnShowPassword() {
    isShowPassword = !isShowPassword;
    update();
  }

  bool _isValidate() {
    if (passwordCtrl.text.isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterPasswordTxt.tr,
      );
      return false;
    }
    if (passwordCtrl.text.toString() != confirmPasswordCtrl.text.toString()) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.passAnConPassNotMatchTxt.tr,
      );
      return false;
    }
    return true;
  }
}
