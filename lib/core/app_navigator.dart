import 'package:flutter/widgets.dart';

/// The app's root navigator, for flows that start outside a screen: the
/// device-change code sheet and the return to sign-in when the account
/// moved to another device.
abstract final class AppNavigator {
  static final GlobalKey<NavigatorState> key = GlobalKey<NavigatorState>();
}
