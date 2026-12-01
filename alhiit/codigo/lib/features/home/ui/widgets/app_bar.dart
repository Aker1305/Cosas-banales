import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';
import 'package:alhiit/features/settings/ui/settings.dart';

class ListTimersAppBar extends StatefulWidget implements PreferredSizeWidget {
  const ListTimersAppBar({super.key});

  @override
  State<ListTimersAppBar> createState() => _ListTimersAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _ListTimersAppBarState extends State<ListTimersAppBar> {
  @override
  Widget build(BuildContext context) {
    return AppBar(
      actions: [
        IconButton(
          icon: const Icon(BrushIcons.settings),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const SettingsPage(),
              ),
            );
          },
        ),
      ],
    );
  }
}
