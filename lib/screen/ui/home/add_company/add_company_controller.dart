import 'dart:convert';
import 'dart:io';

import 'package:digitalerp/screen/base/base_controller.dart';
import 'package:digitalerp/screen/ui/home/home_controller.dart';
import 'package:digitalerp/services/api_service/request_keys.dart';
import 'package:digitalerp/utils/app_constant.dart';
import 'package:digitalerp/utils/show_message.dart';
import 'package:flutter/cupertino.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

class AddCompanyController extends AppBaseController {
  final HomeController homeController = Get.find<HomeController>();

  final TextEditingController companyNameController = TextEditingController();
  final TextEditingController mobileNoController = TextEditingController();
  final TextEditingController gstNoController = TextEditingController();
  final TextEditingController contactPersonController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController panNoController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController countryController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController pincodeController = TextEditingController();
  final TextEditingController googleAddressController = TextEditingController();
  final TextEditingController latLngController = TextEditingController();

  final TextEditingController shippingAddressController = TextEditingController();
  final TextEditingController shippingCountryController = TextEditingController();
  final TextEditingController shippingStateController = TextEditingController();
  final TextEditingController shippingCityController = TextEditingController();
  final TextEditingController shippingPincodeController = TextEditingController();
  final FocusNode customerNameFocus = FocusNode();
  final FocusNode mobileNoFocus = FocusNode();
  final FocusNode gstNoFocus = FocusNode();
  final FocusNode contactPersonFocus = FocusNode();
  final FocusNode emailFocus = FocusNode();
  final FocusNode panNoFocus = FocusNode();
  final FocusNode addressFocus = FocusNode();
  final FocusNode countryFocus = FocusNode();
  final FocusNode stateFocus = FocusNode();
  final FocusNode cityFocus = FocusNode();
  final FocusNode pincodeFocus = FocusNode();
  final FocusNode latLngFocus = FocusNode();
  final FocusNode googleAddressFocus = FocusNode();
  final FocusNode shippingAddressFocus = FocusNode();
  final FocusNode shippingCountryFocus = FocusNode();
  final FocusNode shippingStateFocus = FocusNode();
  final FocusNode shippingCityFocus = FocusNode();
  final FocusNode shippingPincodeFocus = FocusNode();

  Position? currentPosition;
  bool isFetchingLocation = false;

  /// True once both the coordinates and the address have been captured.
  /// A party cannot be saved without them.
  bool get hasLocation =>
      currentPosition != null &&
      googleAddressController.text.trim().isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    fetchLocation();
  }

  /// Captures latitude/longitude and the address for them. Runs when the
  /// screen opens and again from the "Get Location" button, so a user who had
  /// GPS off or refused permission can turn it on and retry. Failures leave
  /// the fields empty, which blocks saving until a location is captured.
  Future<void> fetchLocation() async {
    if (isFetchingLocation) return;
    isFetchingLocation = true;
    update();
    try {
      final pos = await getUserCurrentPosition();
      currentPosition = pos;
      latLngController.text = '${pos.latitude}, ${pos.longitude}';
      googleAddressController.text = '';
      try {
        final placeMarks =
            await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (placeMarks.isNotEmpty) {
          final p = placeMarks.first;
          googleAddressController.text = [
            p.name,
            p.street,
            p.subLocality,
            p.locality,
            p.administrativeArea,
            p.postalCode,
            p.country,
          ]
              .map((e) => (e ?? '').trim())
              .where((e) => e.isNotEmpty)
              .toSet()
              .join(', ');
        }
      } catch (e) {
        debugPrint('Add customer: address lookup failed: $e');
      }
      if (googleAddressController.text.trim().isEmpty) {
        ShowMessage.showSnackBar('Location',
            'Could not find the address for this location. Check the internet connection and tap Get Location again.');
      }
    } catch (e) {
      /// getUserCurrentPosition already told the user why (GPS off or
      /// permission refused).
      debugPrint('Add customer: location failed: $e');
      currentPosition = null;
      latLngController.text = '';
      googleAddressController.text = '';
    } finally {
      isFetchingLocation = false;
      update();
    }
  }

  final picker = ImagePicker();
  var selectedImage = ''.obs;
  var selectedImageBase64 = ''.obs;
  var selectedImageFileName = ''.obs;

  void setSelectedImage(String value) {
    selectedImage.value = value;
    update();
  }

  void getImage(ImageSource source) async {
    Get.back();
    var pickedFile = await picker.pickImage(
      source: source,
      imageQuality: 65,
    );
    if (pickedFile != null) {
      var file = File(pickedFile.path);
      selectedImageBase64.value = base64.encode(file.readAsBytesSync());
      selectedImageFileName.value = file.path.split('/').last;
      setSelectedImage(file.path);
    }
  }

  bool isBillingAndShippingAddressSame = false;

  /// GSTIN: 2-digit state code + 10-char PAN + entity no + 'Z' + check char.
  static final RegExp _gstPattern =
      RegExp(r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$');

  /// Indian PIN code: exactly six digits, never starting with 0.
  static final RegExp _pincodePattern = RegExp(r'^[1-9][0-9]{5}$');

  /// Pincode is mandatory on every new party. On failure the snackbar says
  /// why and the field takes focus, which also scrolls it into view.
  bool _isPincodeValid(TextEditingController ctrl, FocusNode focus) {
    final pin = ctrl.text.trim();
    if (pin.isEmpty || !_pincodePattern.hasMatch(pin)) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        pin.isEmpty
            ? AppString.pleaseEnterPincodeTxt.tr
            : AppString.pleaseEnterValidPincodeTxt.tr,
      );
      focus.requestFocus();
      return false;
    }
    return true;
  }

  bool _isValidate() {
    if (companyNameController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterCompanyNameTxt.tr,
      );
      return false;
    }
    if (mobileNoController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterMobileTxt.tr,
      );
      return false;
    }
    if (mobileNoController.text.trim().length != 10 && !mobileNoController.text.isNumericOnly) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterValidMobileTxt.tr,
      );
      return false;
    }

    final gst = gstNoController.text.trim().toUpperCase();
    if (gst.isEmpty || !_gstPattern.hasMatch(gst)) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        gst.isEmpty
            ? AppString.pleaseEnterGstNoTxt.tr
            : 'Please Enter Valid GST No (15 characters, e.g. 23ABCDE1234F1Z5)',
      );
      gstNoFocus.requestFocus();
      return false;
    }


    if (contactPersonController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterContactPersonTxt.tr,
      );
      return false;
    }
    /*
    if (emailController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterEmailTxt.tr,
      );
      return false;
    }
    if (!emailController.text.trim().isEmail) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterValidEmailTxt.tr,
      );
      return false;
    }
    if (panNoController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterPanNoTxt.tr,
      );
      return false;
    }
     */
    if (addressController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterAddress.tr,
      );
      return false;
    }
    if (countryController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterCountryTxt.tr,
      );
      return false;
    }
    if (stateController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterStateTxt.tr,
      );
      return false;
    }
    if (cityController.text.trim().isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseEnterStateTxt.tr,
      );
      return false;
    }
    if (!_isPincodeValid(pincodeController, pincodeFocus)) return false;
    if (!isBillingAndShippingAddressSame) {
      if (shippingAddressController.text.trim().isEmpty) {
        ShowMessage.showSnackBar(
          AppString.requiredFieldTxt.tr,
          AppString.pleaseEnterAddress.tr,
        );
        return false;
      }
      if (shippingCountryController.text.trim().isEmpty) {
        ShowMessage.showSnackBar(
          AppString.requiredFieldTxt.tr,
          AppString.pleaseEnterCountryTxt.tr,
        );
        return false;
      }
      if (shippingStateController.text.trim().isEmpty) {
        ShowMessage.showSnackBar(
          AppString.requiredFieldTxt.tr,
          AppString.pleaseEnterStateTxt.tr,
        );
        return false;
      }
      if (shippingCityController.text.trim().isEmpty) {
        ShowMessage.showSnackBar(
          AppString.requiredFieldTxt.tr,
          AppString.pleaseEnterStateTxt.tr,
        );
        return false;
      }
      if (!_isPincodeValid(shippingPincodeController, shippingPincodeFocus)) {
        return false;
      }
    }
    if (!hasLocation) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        isFetchingLocation
            ? 'Please wait, fetching the location'
            : 'Location is required. Turn on GPS and tap Get Location.',
      );
      return false;
    }
    /*
    if (selectedImageFileName.value.isEmpty) {
      ShowMessage.showSnackBar(
        AppString.requiredFieldTxt.tr,
        AppString.pleaseUploadDocumentTxt.tr,
      );
      return false;
    }
     */
    return true;
  }

  void tapOnCheck() {
    isBillingAndShippingAddressSame = !isBillingAndShippingAddressSame;
    update();
  }

  void addCompanyApi() async {
    unfocus();
    setBusy(true);
    if (_isValidate()) {
      try {
        Map<String, String> body = {};
        body[RequestKeys.compId] = homeController.currentUserData!.compId.toString();
        body[RequestKeys.branchId] = homeController.currentUserData!.branchId.toString();
        body[RequestKeys.yearId] = homeController.currentUserData!.yearId.toString();
        body[RequestKeys.userId] = homeController.currentUserData!.userid.toString();
        body[RequestKeys.companyName] = companyNameController.text.trim();
        body[RequestKeys.mobileNo] = mobileNoController.text.trim();
        body[RequestKeys.gstNo] = gstNoController.text.trim().toUpperCase();
        body[RequestKeys.contactPerson] = contactPersonController.text.trim();
        body[RequestKeys.emailId] = emailController.text.trim();
        body[RequestKeys.panNo] = panNoController.text.trim();
        body[RequestKeys.billingAddress] = addressController.text.trim();
        body[RequestKeys.billingCountry] = countryController.text.trim();
        body[RequestKeys.billingCountryId] = '0';
        body[RequestKeys.billingState] = stateController.text.trim();
        body[RequestKeys.billingStateId] = '0';
        body[RequestKeys.billingCity] = cityController.text.trim();
        body[RequestKeys.billingCityId] = '0';
        body[RequestKeys.billingPincode] = pincodeController.text.trim();
        body[RequestKeys.shippingAddress] =
            isBillingAndShippingAddressSame ? addressController.text.trim() : shippingAddressController.text.trim();
        body[RequestKeys.shippingCountry] =
            isBillingAndShippingAddressSame ? countryController.text.trim() : shippingCountryController.text.trim();
        body[RequestKeys.shippingCountryId] = isBillingAndShippingAddressSame ? '0' : '0';
        body[RequestKeys.shippingState] =
            isBillingAndShippingAddressSame ? stateController.text.trim() : shippingStateController.text.trim();
        body[RequestKeys.shippingStateId] = isBillingAndShippingAddressSame ? '0' : '0';
        body[RequestKeys.shippingCity] =
            isBillingAndShippingAddressSame ? cityController.text.trim() : shippingCityController.text.trim();
        body[RequestKeys.shippingCityId] = isBillingAndShippingAddressSame ? '0' : '0';
        body[RequestKeys.shippingPincode] =
            isBillingAndShippingAddressSame ? pincodeController.text.trim() : shippingPincodeController.text.trim();
        body[RequestKeys.document] = selectedImageBase64.value;
        body[RequestKeys.filename] = selectedImageFileName.value;
        body[RequestKeys.latitude] = currentPosition!.latitude.toString();
        body[RequestKeys.longitude] = currentPosition!.longitude.toString();
        body[RequestKeys.location] = googleAddressController.text.trim();

        var res = await api.addCompanyJson(json.encode(body));
        if (res.status == 200) {
          backTap();
          ShowMessage.showSnackBar('addCompanyJson Success Res', res.message.toString());
        } else {
          ShowMessage.showSnackBar('addCompanyJson res.status not 200', res.message.toString());
        }
      } catch (e) {
        ShowMessage.showSnackBar('addCompanyJson catch', '$e');
      } finally {
        setBusy(false);
      }
    }
  }
}
