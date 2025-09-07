import 'package:flutter/material.dart';

class BubbleWidget extends StatelessWidget {
  final VoidCallback onTap;
  const BubbleWidget({required this.onTap});
  @override Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          color: Colors.indigo,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)]
        ),
        child: Icon(Icons.chat, color: Colors.white),
      ),
    );
  }
}
