import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  final String name;
  final String? avatarUrl;
  final double size;

  const UserAvatar({
    super.key,
    required this.name,
    this.avatarUrl,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl!) : null,
      child: avatarUrl == null
          ? Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'U',
        style: TextStyle(
          fontSize: size * 0.4,
          fontWeight: FontWeight.bold,
        ),
      )
          : null,
    );
  }
}