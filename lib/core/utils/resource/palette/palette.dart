part of '../r.dart';

//// this class is used to handle different colors in app
class Palette {
  Palette._();

  static const _primary = Color.fromRGBO(58, 135, 239, 1.0);
  static const _primaryLight = Color(0xffd9eeff);
  static const _black = Color(0xff222222);
  static const _lightGrey = Color(0xffBDBDBD);
  static const _white = Color(0xffffffff);
  static const _disabledColor = Color(0xffE5EFFD);
  static const _dividerColor = Color(0xffe5effd);
  static const _skyBlue = Color(0xffE5EEFD);
  static const _red = Color(0xffeb0621);
  static const _success = Color(0xff077c19);

  Color get success => _success;
  Color get primaryLight => _primaryLight;

  Color get disabledColor => _disabledColor;

  Color get white => _white;

  Color get lightGrey => _lightGrey;

  Color get primary => _primary;

  Color get blackColor => _black;

  Color get dividerColor => _dividerColor;

  Color get red => _red;

  Color get skyBlue => _skyBlue;
}
