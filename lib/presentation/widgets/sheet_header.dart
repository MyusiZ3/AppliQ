import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../core/localization/app_strings.dart';

class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title,
      {super.key, this.busy = false, this.draggable = true});

  final String title;
  final bool busy;
  final bool draggable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (draggable)
        Container(
            width: 38,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 8),
            decoration: BoxDecoration(
                color: ink.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(4))),
      Padding(
        padding: EdgeInsets.fromLTRB(20, draggable ? 0 : 12, 12, 8),
        child: Row(children: [
          Expanded(
              child: Semantics(
                  header: true,
                  child: Text(title,
                      style:
                          theme.textTheme.titleLarge?.copyWith(color: ink)))),
          IconButton(
            tooltip: AppStrings.close,
            onPressed: busy ? null : () => Navigator.pop(context),
            icon: CircleAvatar(
                radius: 15,
                backgroundColor: ink.withValues(alpha: .07),
                child: Icon(CupertinoIcons.xmark, size: 14, color: ink)),
          ),
        ]),
      ),
    ]);
  }
}
