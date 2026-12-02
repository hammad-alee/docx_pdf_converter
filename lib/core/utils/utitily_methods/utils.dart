import 'dart:async';
import 'dart:io';

import 'package:docx_pdf_converter/core/services/permissions/permission_engine.dart';
import 'package:flutter/widgets.dart';

class Utility {
  static void closeKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  static Future<bool> getPermission(CustomPermission customPermission, PermissionEngine permissionEngine) async {
    var doHavePermission = await permissionEngine.hasPermission(customPermission);
    if (!doHavePermission) {
      doHavePermission = await permissionEngine.resolvePermission(customPermission);
    }
    return doHavePermission;
  }

  // this method used get file size
  static Future<int> getFileSize(String path) async {
    final fileBytes = await File(path).readAsBytes();

    return fileBytes.lengthInBytes;
  }

  // static Future<bool?> showToast({required String message, Color? backGroundColor, Color? textColor}) {
  //   return Fluttertoast.showToast(
  //     msg: message.ntr(),
  //     toastLength: Toast.LENGTH_SHORT,
  //     gravity: ToastGravity.BOTTOM,
  //     timeInSecForIosWeb: 1,
  //     backgroundColor: backGroundColor ?? R.palette.blackColor,
  //     textColor: textColor ?? R.palette.white,
  //     fontSize: 16.0,
  //   );
  // }
}
