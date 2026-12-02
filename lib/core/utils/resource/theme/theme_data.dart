part of '../r.dart';

class MyTheme {
  ThemeData lightTheme() => ThemeData(
        fontFamily: 'Roboto',
        colorScheme: const ColorScheme.light().copyWith(
          primary: R.palette.primary,
          primaryContainer: R.palette.primaryLight,
          surface: R.palette.white,
          onSurface: R.palette.white,
          error: Colors.red,
        ),
        iconTheme: IconThemeData(
          color: const Color.fromRGBO(142, 142, 143, 1),
          size: 20,
        ),
        dialogBackgroundColor: R.palette.white,
        scaffoldBackgroundColor: R.palette.white,
        dividerColor: R.palette.disabledColor,
        unselectedWidgetColor: R.palette.lightGrey,

        buttonTheme: ButtonThemeData(
          buttonColor: R.palette.primary,
          textTheme: ButtonTextTheme.primary,
        ),
        textTheme: TextTheme(
            displayLarge: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.w700),
            displayMedium: TextStyle(color: const Color.fromRGBO(165, 168, 170, 1), fontSize: 14, fontWeight: FontWeight.w400),
            displaySmall: TextStyle(color: const Color(0xff0667EB), fontSize: 18, fontWeight: FontWeight.bold),
            headlineMedium: TextStyle(color: Colors.black, fontSize: 14, fontWeight: FontWeight.w500),
            headlineSmall: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.w500),
            titleLarge: TextStyle(color: const Color(0xff0667EB), fontSize: 16, fontWeight: FontWeight.bold),
            titleSmall: TextStyle(color: const Color.fromRGBO(142, 142, 143, 1), fontSize: 17, fontWeight: FontWeight.normal),
            labelLarge: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w400),
            bodyLarge: TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w400),
            bodyMedium: TextStyle(color: Colors.black, fontSize: 17, fontWeight: FontWeight.w400),
            titleMedium: TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.w500),
            labelSmall: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.w400)),
      );
}
