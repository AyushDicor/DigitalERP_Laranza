# Laranza app: changes from 27 Nov to 4 Dec 2026

The Laranza Flutter app (`com.laranza.app`). Sections 3 to 7 are in commit **`fd4242c`** ("minor
changes", 4 Dec 2026) on branch **`latest`** of `https://github.com/AyushDicor/DigitalERP_Laranza.git`.
The commit before these changes is `ca338a4`.

**Not committed yet:** section 6a (Collection: Payment Mode hidden, fixed to Cash) and the version bump to 1.0.0+10. Commit and
push them from the Windows machine before pulling on the Mac, or use the patch file, which
includes them.

## Contents

1. [Getting these changes on the Mac](#1-getting-these-changes-on-the-mac)
2. [Builds and what each one contains](#2-builds-and-what-each-one-contains)
3. [Pincode mandatory on Add Customer](#3-pincode-mandatory-on-add-customer)
4. [GST number mandatory on Add Customer](#4-gst-number-mandatory-on-add-customer)
5. [Location mandatory on Add Customer](#5-location-mandatory-on-add-customer)
6. [Order PDF file named after the buyer](#6-order-pdf-file-named-after-the-buyer)
   - [6a. Collection: Payment Mode hidden, always Cash](#6a-collection-payment-mode-hidden-always-cash)
7. [Forgot Password blank screen fixed](#7-forgot-password-blank-screen-fixed)
8. [Checklist](#8-checklist)
9. [Known gaps, not changed](#9-known-gaps-not-changed)

---

## 1. Getting these changes on the Mac

**If the Mac copy is a clone of the same GitHub repo** (recommended):

```bash
git status                      # must be clean; commit or stash local work first
git fetch laranzaayush          # use whatever this remote is called on the Mac (git remote -v)
git checkout latest
git pull laranzaayush latest
git log -1 --format=%h          # expect fd4242c, or a later commit that holds section 6a
```

**If the Mac copy is not linked to that repo**, apply the patch file
`laranza-all-changes.patch` (on the Windows Desktop) from the project root. It covers everything
in this document, section 6a included:

```bash
git apply --check laranza-all-changes.patch   # test only, changes nothing
git apply laranza-all-changes.patch
```

If `--check` reports errors, the Mac files differ from `ca338a4`. Make the changes by hand,
using sections 3 to 7 as the guide.

The patch also changes `pubspec.yaml` to `version: 1.0.0+10`. **Before building a new release after that,
set it to `1.0.0+11` or higher** (see section 2).

Then:

```bash
flutter pub get
flutter analyze lib/screen/ui/home/add_company lib/screen/ui/fotgot_password lib/screen/ui/home/order/order_detail lib/screen/ui/home/account_module/collection
```

Expect only warnings that were already there (unused imports, an unused `_blueD` field, deprecated
`Share`). There should be no errors.

---

## 2. Builds and what each one contains

| Build | Date | Play Store | Contains |
|---|---|---|---|
| 1.0.0+5 | 27 Nov | Uploaded | Pincode mandatory (section 3) |
| 1.0.0+6 | 30 Nov | Not known | + GST mandatory (4), PDF named after buyer (6) |
| 1.0.0+7 | 3 Dec | Not known | + Forgot Password fix (7) |
| 1.0.0+8 | 4 Dec | **Uploaded (live)** | + **Location mandatory (5)** |
| 1.0.0+9 | 4 Dec | **Do not upload** | Hid the Collection Ledger by mistake. Replaced by +10. |
| 1.0.0+10 | 4 Dec | Not yet | + **Collection Payment Mode hidden, always Cash (6a)**. Contains everything in this document. |

All builds are signed with the Laranza upload key (SHA-1 `A6:E8:B5:42:…:37:68:49:87`).
The next build after 1.0.0+10 must be **1.0.0+11**, because Play refuses a version code it has already received.

---

## 3. Pincode mandatory on Add Customer

**Where users see it:** Place Order → Select Customer → **Add Customer** button. The Customer List
screen opens the same form.

**Files:**
- `lib/screen/ui/home/add_company/add_company_controller.dart`
- `lib/screen/ui/home/add_company/add_company_view.dart`

**What changed:**
- An empty billing pincode was already rejected before this work. What was missing was any sign
  that the field is required, and the box accepted more than 6 digits.
- Both pincode fields (billing, and shipping when "same as billing" is unticked) now show a red
  **\*** and stop at 6 digits.
- New check `_isPincodeValid()`: the pincode must match `^[1-9][0-9]{5}$`, meaning 6 digits that
  do not start with 0.
- On failure the app shows a snackbar ("Please Enter Pincode" or "Please Enter Valid Pincode") and
  moves the cursor to that pincode field.
- The view's `_field()` helper gained a `required:` flag, which draws the red asterisk.

**How to verify:**

| Do this | Expected |
|---|---|
| Leave billing Pincode empty, tap Add Customer | "Please Enter Pincode"; cursor jumps to Pincode |
| Type `012345` | "Please Enter Valid Pincode" |
| Try typing 7 digits | The box stops at 6 |
| Untick "same as billing", leave shipping Pincode empty | Same messages for the shipping Pincode |
| Look at the label | "Pincode \*" with a red asterisk |

---

## 4. GST number mandatory on Add Customer

**Files:** the same two `add_company` files as section 3.

**What changed:**
- An empty GST number was already rejected. The format is now checked too, against the GSTIN
  pattern `^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$`. That is 15 characters: state code,
  PAN, entity number, `Z`, check character. Example: `23ABCDE1234F1Z5`.
- The field shows a red **\***, stops at 15 characters, accepts only letters and digits, and turns
  letters into capitals as you type (`_UpperCaseFormatter`, at the bottom of the view file).
- The GST number is sent to the server in capitals.
- On failure the app shows a snackbar ("Please Enter GST No" or "Please Enter Valid GST No
  (15 characters, e.g. 23ABCDE1234F1Z5)") and moves the cursor to the GST field.

**How to verify:**

| Do this | Expected |
|---|---|
| Leave GST empty, tap Add Customer | GST required message; cursor jumps to GST |
| Type `23abcde1234f1z5` | The box shows `23ABCDE1234F1Z5` |
| Type `12345` | "Please Enter Valid GST No …" |
| Type `-`, a space or `/` | Not accepted |
| Save a valid customer, then check the party in the web ERP | GST stored in capitals |

**Note:** customers without a regular GST registration (unregistered, composition, etc.) cannot be
added from the app now. If that is a problem, the check needs relaxing.

---

## 5. Location mandatory on Add Customer

**Files:** the same two `add_company` files as section 3.

**What was wrong before:**
- The location was fetched once, when the screen opened.
- If GPS was off or permission was refused, the party was still saved with latitude `0`,
  longitude `0` and an empty location, and there was no way to retry.
- The Map Address and Lat/Lng boxes also appeared twice, under billing and under shipping.

**What changed:**
- New `fetchLocation()` in the controller. It runs when the screen opens and again from a new
  button. It fills Lat/Lng from the GPS and then the address by reverse geocoding.
- New `hasLocation`: true only when both the coordinates and the address are captured.
- A new block under the **billing** address only (`_locationBlock()` in the view):
  - Map Address \* and Lat/Lng \*. Both are read-only and filled by the phone, never typed.
  - A **Get Location** button. It reads **Refresh Location** once a location is captured and shows
    a spinner while fetching.
  - Status text next to it: "Location captured" (green) or "Location required" (red).
- Saving is blocked until `hasLocation` is true. The message is "Location is required. Turn on GPS
  and tap Get Location.", or "Please wait, fetching the location" while a fetch is running.
- The fallback that sent latitude/longitude `0` was removed. The request always sends the real
  `latitude`, `longitude` and `location`.

**How to verify:**

| Do this | Expected |
|---|---|
| Open Add Customer with GPS on and internet on | Spinner, then address + Lat/Lng fill in; "Location captured" |
| Open with GPS **off** | System message about location services; fields empty; "Location required" |
| Tap Add Customer with no location | "Location is required…" and nothing is saved |
| Turn GPS on, tap **Get Location** | Fields fill in; saving now works |
| Refuse the location permission | Permission message; saving stays blocked |
| GPS on but **no internet** | Lat/Lng fill in, address stays empty, message asks to retry; saving blocked until it works with internet |
| Untick "same as billing" | The location block does **not** repeat under shipping |
| Save, then check the party in the web ERP | Real latitude/longitude/location stored (not 0) |

---

## 6. Order PDF file named after the buyer

**File:** `lib/screen/ui/home/order/order_detail/order_detail_controller.dart`, getter `_pdfFileName`.

**What changed:**
- Order Detail → **View PDF** → Download or Share now names the file after the buyer
  (`partyname`), e.g. `Sharma Traders.pdf`. It used to be the order number, e.g.
  `Laranza-02245-22-22.pdf`.
- Characters that a file name cannot contain (`\ / : * ? " < > |`) are replaced by the existing
  `PdfPreviewScreen` code.
- Downloading again for the same buyer gives `Sharma Traders (2).pdf`. Nothing is overwritten.
- If the order has no party name, the file falls back to the order number, then to the order id.
- The title at the top of the preview screen is still the order number.

**How to verify:**

| Do this | Expected |
|---|---|
| Open an order → View PDF → Download | Saved as `<buyer name>.pdf` in Downloads |
| Download the same order again | `<buyer name> (2).pdf` |
| Share | The shared file has the buyer's name |
| Buyer name contains `/` or `:` | Those characters are replaced; download still works |

---

## 6a. Collection: Payment Mode hidden, always Cash

**Where users see it:** Accounts → **Collection**.

**Files:**
- `lib/screen/ui/home/account_module/collection/collection_controller.dart`
- `lib/screen/ui/home/account_module/collection/collection_view.dart`

**What changed:**
- The **Payment Mode** section (Cash / Cheque / Online) is **hidden**, and every collection is
  saved as **Cash**. The switch is `CollectionController.showPaymentMode` (`false`); set it to
  `true` to bring the selector back.
- Because the mode is always Cash, the cheque fields (cheque no, cheque date, cheque image)
  never appear and are not required.
- The **Select Collection Ledger** dropdown is **still visible**. It is pre-filled with the
  ledger named CASH, and the user can change it. Laranza (compid 59) has CASH (203710) and
  BANK (203711). The match is on the ledger *name*, because ids differ per company; if there is
  no CASH ledger, the user picks one.
- If the ledger list fails to load, Save says "Collection ledger could not be loaded. Please go
  back and open Collection again."

**How to verify:**

| Do this | Expected |
|---|---|
| Open Collection | No Payment Mode section; Collection Ledger dropdown shown with CASH selected |
| Save a collection, then open it in the web ERP | Payment mode = Cash, ledger = CASH |
| Change the ledger to BANK, then save | Saved with ledger = BANK, payment mode still Cash |

---

## 7. Forgot Password blank screen fixed

**Where users see it:** Login → **Forgot Password** → enter mobile → OTP → **Reset Password**.
The app has no other change-password screen.

**Files:**
- `lib/screen/ui/fotgot_password/forgot_password_view.dart`
- `lib/screen/ui/fotgot_password/forgot_pass_otp/forgot_pass_otp_controller.dart`
- `lib/screen/ui/fotgot_password/forgot_pass_otp/forgot_pass_otp_view.dart`
- `lib/screen/ui/fotgot_password/forgot_pass_otp/reset_password/reset_password_controller.dart`
- `lib/screen/ui/fotgot_password/forgot_pass_otp/reset_password/reset_password_view.dart`

**Why the screen went blank:**
1. After a correct OTP, the OTP screen used `Get.offAndToNamed(resetPassword)`. That closes the OTP
   screen, and GetX then deletes `ForgotPassOtpController`.
2. `ResetPasswordController` held `final ... = Get.find<ForgotPassOtpController>();` as a field, to
   read the user id from it.
3. Each view is `GetBuilder(init: XController(), ...)`. The `init:` part runs on **every** rebuild,
   and the screen rebuilds when the keyboard opens.
4. Tapping a password box therefore created a new `ResetPasswordController`, its `Get.find` failed
   because the OTP controller was gone, and a release build shows an error during build as a
   **plain blank/grey screen** (debug builds show a red error screen).

**The fix:**
- OTP screen: `Get.offAndToNamed(AppRoutes.resetPassword, arguments: responseData)`. The user id
  is passed to the reset screen directly.
- `ResetPasswordController`: the `Get.find` field is gone. `_userId` is read once from
  `Get.arguments`, and only falls back to the OTP controller if that controller still exists.
- If the user id is missing, the snackbar reads "Session expired. Please request the OTP again."
  instead of the reset request being sent with an empty or "null" user id.
- In all three views, `init:` is now
  `Get.isRegistered<X>() ? Get.find<X>() : X()`, so a keyboard rebuild reuses the existing
  controller instead of creating a new one.

**How to verify.** This must be tested on a **release** build (`flutter run --release` or the
AAB/APK), because a debug build behaves differently. Use a test account whose password may be
changed.

| Do this | Expected |
|---|---|
| Login → Forgot Password → enter mobile → Send OTP | OTP screen opens |
| Tap the OTP box (keyboard opens), enter OTP, Verify | Reset Password screen opens |
| Tap the New Password box (keyboard opens) | **Screen stays visible**. Before the fix it went blank here. |
| Enter matching passwords, Reset | "success" message, back to Login |
| Log in with the new password | Works |
| Press Back on the Reset Password screen | Returns to Forgot Password (the OTP screen was closed) |

The same bug exists in the other DigitalERP white-label apps that share this code. It was fixed
earlier in Globenex and Balaji (SBAC Connect).

---

## 8. Checklist

Tick each item on a **release** build installed on a real phone.

- [ ] Code is at `fd4242c` (or the patch applied cleanly) and `flutter analyze` shows no errors
- [ ] Upload **1.0.0+10**, not +9; the next build after it must be **1.0.0+11**
- [ ] **Pincode**: empty / starts with 0 / 7 digits all handled; red \* shown; shipping pincode too
- [ ] **GST**: empty and invalid rejected; letters become capitals; 15-char limit; red \* shown
- [ ] **Location**: blocked without GPS; Get Location works after turning GPS on; shown once only;
      real lat/long saved in the ERP
- [ ] **Customer saved** with all three fields shows correctly in the web ERP party master
- [ ] **PDF**: file named after the buyer; second download gets "(2)"; Share uses the same name
- [ ] **Collection**: no Payment Mode section; ledger dropdown visible with CASH pre-selected; saves as Cash
- [ ] **Forgot Password**: Reset screen stays visible when the keyboard opens; new password works
- [ ] **AAB** signed with the Laranza upload key (SHA-1 `A6:E8:B5:42…87`)

---

## 9. Known gaps, not changed

These were noticed during this work and left as they are on purpose:

- **OTP shown on screen (security issue):** the Forgot Password OTP screen prints the OTP in green
  text. Anyone who knows a user's mobile number can therefore reset that user's password without
  having their phone. The Balaji app no longer shows it.
- **Mobile number length not checked:** on Add Customer, the check
  `length != 10 && !isNumericOnly` never fires, because the box only accepts digits. A number
  shorter than 10 digits is accepted. The fix is a one-line change (`&&` → `||`).
- **Other required fields have no asterisk:** company name, mobile, contact person, address,
  country, state and city are required by the code, but only Pincode, GST and Location show the
  red \*.
- **Visit Plan "Timing" shows 12 AM everywhere:** the time comes from the server
  (`visittime` from `Visitplandetail/visitlist` and `allvisitlistwithbranch/visitlistwithbranch`),
  not from the app.
