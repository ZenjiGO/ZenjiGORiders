import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// Hugeicons stroke-rounded glyph data used across the rider app.
typedef ZenjiIconData = List<List<dynamic>>;

/// Every icon the rider app shows.
///
/// Glyphs come from the [hugeicons] package (stroke-rounded). Change a glyph
/// here and every screen that uses [ZenjiIcons] / [ZIcon] follows.
class ZenjiIcons {
  ZenjiIcons._();

  // Rides
  static const ZenjiIconData boda = HugeIcons.strokeRoundedMotorbike01;
  static const ZenjiIconData bajaji = HugeIcons.strokeRoundedScooter01;
  static const ZenjiIconData taxi = HugeIcons.strokeRoundedTaxi;
  static const ZenjiIconData activeRide = HugeIcons.strokeRoundedCar01;
  static const ZenjiIconData car = HugeIcons.strokeRoundedCar01;

  // Map and search
  static const ZenjiIconData destination = HugeIcons.strokeRoundedLocation01;
  static const ZenjiIconData location = HugeIcons.strokeRoundedLocation01;
  static const ZenjiIconData locationOutlined = HugeIcons.strokeRoundedLocation04;
  static const ZenjiIconData locationOff = HugeIcons.strokeRoundedLocationOffline01;
  static const ZenjiIconData locationAdd = HugeIcons.strokeRoundedLocationAdd01;
  static const ZenjiIconData place = HugeIcons.strokeRoundedMapsLocation01;
  static const ZenjiIconData myLocation = HugeIcons.strokeRoundedGps01;
  static const ZenjiIconData gps = HugeIcons.strokeRoundedGps02;
  static const ZenjiIconData route = HugeIcons.strokeRoundedRoute01;
  static const ZenjiIconData routeApproximate = HugeIcons.strokeRoundedGpsDisconnected;
  static const ZenjiIconData fitRoute = HugeIcons.strokeRoundedMaximize01;
  static const ZenjiIconData waiting = HugeIcons.strokeRoundedHourglass;
  static const ZenjiIconData hourglass = HugeIcons.strokeRoundedHourglass;
  static const ZenjiIconData navigation = HugeIcons.strokeRoundedNavigation01;
  static const ZenjiIconData nearMe = HugeIcons.strokeRoundedNavigator01;
  static const ZenjiIconData shareLocation = HugeIcons.strokeRoundedShareLocation01;
  static const ZenjiIconData pin = HugeIcons.strokeRoundedPinLocation01;
  static const ZenjiIconData pushPin = HugeIcons.strokeRoundedPin;

  // Home shortcuts
  static const ZenjiIconData parcel = HugeIcons.strokeRoundedPackage01;
  static const ZenjiIconData tours = HugeIcons.strokeRoundedBeach;
  static const ZenjiIconData offers = HugeIcons.strokeRoundedTag01;
  static const ZenjiIconData offerApplied = HugeIcons.strokeRoundedDiscountTag01;
  static const ZenjiIconData offerOutlined = HugeIcons.strokeRoundedTag02;

  // Payment
  static const ZenjiIconData cash = HugeIcons.strokeRoundedMoney01;
  static const ZenjiIconData mobileMoney = HugeIcons.strokeRoundedSmartPhone01;
  static const ZenjiIconData card = HugeIcons.strokeRoundedCreditCard;
  static const ZenjiIconData addCard = HugeIcons.strokeRoundedCreditCardAdd;
  static const ZenjiIconData wallet = HugeIcons.strokeRoundedWallet01;
  static const ZenjiIconData walletOutlined = HugeIcons.strokeRoundedWallet02;
  static const ZenjiIconData payment = HugeIcons.strokeRoundedPayment01;
  static const ZenjiIconData paymentsOutlined = HugeIcons.strokeRoundedPayment02;
  static const ZenjiIconData receipt = HugeIcons.strokeRoundedInvoice01;
  static const ZenjiIconData gift = HugeIcons.strokeRoundedGift;
  static const ZenjiIconData giftOutlined = HugeIcons.strokeRoundedGiftCard;
  static const ZenjiIconData contactless = HugeIcons.strokeRoundedNfc;
  static const ZenjiIconData charity = HugeIcons.strokeRoundedCharity;
  static const ZenjiIconData openInNew = HugeIcons.strokeRoundedLinkSquare01;

  // Navigation / chrome
  static const ZenjiIconData home = HugeIcons.strokeRoundedHome01;
  static const ZenjiIconData homeOutlined = HugeIcons.strokeRoundedHome02;
  static const ZenjiIconData chat = HugeIcons.strokeRoundedBubbleChat;
  static const ZenjiIconData chatOutlined = HugeIcons.strokeRoundedMessage01;
  static const ZenjiIconData profile = HugeIcons.strokeRoundedUser;
  static const ZenjiIconData profileOutlined = HugeIcons.strokeRoundedUserCircle;
  static const ZenjiIconData person = HugeIcons.strokeRoundedUser;
  static const ZenjiIconData personOutlined = HugeIcons.strokeRoundedUserCircle;

  // Small actions
  static const ZenjiIconData saved = HugeIcons.strokeRoundedBookmark02;
  static const ZenjiIconData savedFilled = HugeIcons.strokeRoundedBookmark01;
  static const ZenjiIconData check = HugeIcons.strokeRoundedCheckmarkCircle02;
  static const ZenjiIconData checkOutline = HugeIcons.strokeRoundedCheckmarkCircle01;
  static const ZenjiIconData checkPlain = HugeIcons.strokeRoundedTick02;
  static const ZenjiIconData chevron = HugeIcons.strokeRoundedArrowRight01;
  static const ZenjiIconData arrowBack = HugeIcons.strokeRoundedArrowLeft01;
  static const ZenjiIconData arrowBackIos = HugeIcons.strokeRoundedArrowLeft02;
  static const ZenjiIconData arrowForward = HugeIcons.strokeRoundedArrowRight01;
  static const ZenjiIconData arrowDown = HugeIcons.strokeRoundedArrowDown01;
  static const ZenjiIconData close = HugeIcons.strokeRoundedCancel01;
  static const ZenjiIconData clear = HugeIcons.strokeRoundedCancel01;
  static const ZenjiIconData add = HugeIcons.strokeRoundedAdd01;
  static const ZenjiIconData addCircle = HugeIcons.strokeRoundedAddCircle;
  static const ZenjiIconData removeCircle = HugeIcons.strokeRoundedRemoveCircle;
  static const ZenjiIconData search = HugeIcons.strokeRoundedSearch01;
  static const ZenjiIconData searchOff = HugeIcons.strokeRoundedSearchRemove;
  static const ZenjiIconData send = HugeIcons.strokeRoundedSent;
  static const ZenjiIconData done = HugeIcons.strokeRoundedTick02;
  static const ZenjiIconData edit = HugeIcons.strokeRoundedEdit02;
  static const ZenjiIconData delete = HugeIcons.strokeRoundedDelete02;
  static const ZenjiIconData deleteOutline = HugeIcons.strokeRoundedDelete01;
  static const ZenjiIconData copy = HugeIcons.strokeRoundedCopy01;
  static const ZenjiIconData reply = HugeIcons.strokeRoundedReply;
  static const ZenjiIconData refresh = HugeIcons.strokeRoundedRefresh;
  static const ZenjiIconData history = HugeIcons.strokeRoundedHistory;
  static const ZenjiIconData visibility = HugeIcons.strokeRoundedView;
  static const ZenjiIconData visibilityOff = HugeIcons.strokeRoundedViewOffSlash;
  static const ZenjiIconData star = HugeIcons.strokeRoundedStar;
  static const ZenjiIconData starBorder = HugeIcons.strokeRoundedStarOff;
  static const ZenjiIconData flag = HugeIcons.strokeRoundedFlag01;
  static const ZenjiIconData cancel = HugeIcons.strokeRoundedCancelCircle;
  static const ZenjiIconData report = HugeIcons.strokeRoundedAlertCircle;
  static const ZenjiIconData selectAll = HugeIcons.strokeRoundedCheckList;
  static const ZenjiIconData checklist = HugeIcons.strokeRoundedCheckList;

  // Auth / forms
  static const ZenjiIconData email = HugeIcons.strokeRoundedMail01;
  static const ZenjiIconData emailOutlined = HugeIcons.strokeRoundedMail02;
  static const ZenjiIconData emailUnread = HugeIcons.strokeRoundedMailOpen01;
  static const ZenjiIconData landscape = HugeIcons.strokeRoundedMountain;
  static const ZenjiIconData lock = HugeIcons.strokeRoundedSquareLock01;
  static const ZenjiIconData lockOutline = HugeIcons.strokeRoundedSquareLock02;
  static const ZenjiIconData lockClock = HugeIcons.strokeRoundedTimeSetting01;
  /// Upright phone for form fields (balanced optical size).
  static const ZenjiIconData phone = HugeIcons.strokeRoundedSmartPhone01;
  static const ZenjiIconData call = HugeIcons.strokeRoundedCall;
  static const ZenjiIconData verified = HugeIcons.strokeRoundedCheckmarkBadge01;
  static const ZenjiIconData verifiedUser = HugeIcons.strokeRoundedSecurityCheck;
  static const ZenjiIconData shield = HugeIcons.strokeRoundedShield01;
  static const ZenjiIconData security = HugeIcons.strokeRoundedSecurity;
  static const ZenjiIconData radioOn = HugeIcons.strokeRoundedRadioButton;
  static const ZenjiIconData radioOff = HugeIcons.strokeRoundedCircle;

  // Profile / settings
  static const ZenjiIconData work = HugeIcons.strokeRoundedBriefcase01;
  static const ZenjiIconData hotel = HugeIcons.strokeRoundedHotel01;
  static const ZenjiIconData support = HugeIcons.strokeRoundedCustomerService01;
  static const ZenjiIconData description = HugeIcons.strokeRoundedFile01;
  static const ZenjiIconData language = HugeIcons.strokeRoundedLanguageCircle;
  static const ZenjiIconData notifications = HugeIcons.strokeRoundedNotification01;
  static const ZenjiIconData notificationsActive = HugeIcons.strokeRoundedNotification02;
  static const ZenjiIconData darkMode = HugeIcons.strokeRoundedMoon02;
  static const ZenjiIconData lightMode = HugeIcons.strokeRoundedSun01;
  static const ZenjiIconData logout = HugeIcons.strokeRoundedLogout01;
  static const ZenjiIconData camera = HugeIcons.strokeRoundedCamera01;
  static const ZenjiIconData emoji = HugeIcons.strokeRoundedSmile;

  // Extras
  static const ZenjiIconData calendar = HugeIcons.strokeRoundedCalendar03;
  static const ZenjiIconData accessTime = HugeIcons.strokeRoundedClock01;
  static const ZenjiIconData cloudOff = HugeIcons.strokeRoundedCloudOff;
  static const ZenjiIconData explore = HugeIcons.strokeRoundedCompass01;
  static const ZenjiIconData eventAvailable = HugeIcons.strokeRoundedCalendarCheckIn01;
  static const ZenjiIconData info = HugeIcons.strokeRoundedInformationCircle;
}

/// Drop-in replacement for Flutter's [Icon] that renders Hugeicons.
class ZIcon extends StatelessWidget {
  const ZIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth,
  }) : _lockToFieldSlot = false;

  /// Compact bold prefix for outlined form fields.
  ///
  /// Wrapped in a fixed slot so [InputDecoration.prefixIcon] cannot stretch
  /// the SVG to the 48px interactive minimum.
  const ZIcon.field(
    this.icon, {
    super.key,
    this.color,
  })  : size = fieldSize,
        strokeWidth = fieldStroke,
        _lockToFieldSlot = true;

  /// Optical size that sits with 15–16px field text.
  static const double fieldSize = 18;

  /// Bold stroke so small field icons still read clearly.
  static const double fieldStroke = 2.4;

  /// Prefix column width used with [prefixIconConstraints].
  static const double fieldSlot = 44;

  final ZenjiIconData icon;
  final double? size;
  final Color? color;
  final double? strokeWidth;
  final bool _lockToFieldSlot;

  /// Constraints for [InputDecoration.prefixIconConstraints].
  static const BoxConstraints fieldConstraints = BoxConstraints(
    minWidth: fieldSlot,
    maxWidth: fieldSlot,
    minHeight: fieldSlot,
    maxHeight: fieldSlot,
  );

  @override
  Widget build(BuildContext context) {
    final glyph = HugeIcon(
      icon: icon,
      size: size,
      color: color,
      strokeWidth: strokeWidth,
    );
    if (!_lockToFieldSlot) return glyph;
    return SizedBox(
      width: fieldSize,
      height: fieldSize,
      child: Center(child: glyph),
    );
  }
}
