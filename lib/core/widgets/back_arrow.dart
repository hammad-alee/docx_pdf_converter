import 'package:flutter/material.dart';

class BackArrow extends StatelessWidget {
  final VoidCallback action;
  final Color? iconColor;

  const BackArrow({super.key, required this.action, this.iconColor});

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: action,
      child: Container(
        height: 60,
        width: 50,
        alignment: Alignment.centerLeft,
        child: Icon(Icons.arrow_back, size: 20, color: iconColor),
      ),
    );
  }
}
