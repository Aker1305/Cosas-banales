import 'package:alhiit/core/ui/brush_icons.dart';
import 'package:flutter/material.dart';

class EditTimerAppBar extends StatefulWidget implements PreferredSizeWidget {
  final String title;
  final TabBar? bottom;

  const EditTimerAppBar({super.key, this.title = "Editar temporizador", this.bottom});

  @override
  EditTimerAppBarState createState() => EditTimerAppBarState();

  @override
  Size get preferredSize =>
      Size.fromHeight(45 + (bottom?.preferredSize.height ?? 0));
}

class EditTimerAppBarState extends State<EditTimerAppBar> {
  @override
  Widget build(BuildContext context) {
    return AppBar(
      elevation: 2,
      backgroundColor: Theme.of(context).primaryColor,
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(BrushIcons.more_vert),
          onSelected: (value) {
            // Handle menu selection
          },
          itemBuilder: (BuildContext context) => [
            const PopupMenuItem(
              value: 'Copy',
              child: Row(
                children: [
                  Icon(BrushIcons.copy, size: 20),
                  SizedBox(width: 8),
                  Text('Copiar'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'Delete',
              child: Row(
                children: [
                  Icon(BrushIcons.delete, size: 20),
                  SizedBox(width: 8),
                  Text('Eliminar'),
                ],
              ),
            ),
          ],
        ),
      ],
      bottom: widget.bottom,
    );
  }
}
