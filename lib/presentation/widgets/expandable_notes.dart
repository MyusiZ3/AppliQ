import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../../utils/language_manager.dart';

class ExpandableNotes extends StatefulWidget {
  final String text;
  final TextStyle style;
  const ExpandableNotes(this.text, {super.key, required this.style});
  @override
  State<ExpandableNotes> createState() => _ExpandableNotesState();
}

class _ExpandableNotesState extends State<ExpandableNotes> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        const limit = 5;
        final style = DefaultTextStyle.of(context).style.merge(widget.style);
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: limit,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        final labels = switch (LanguageManager.current) {
          AppLanguage.id => ('Lihat semua detail', 'Ringkas'),
          AppLanguage.en => ('Show all details', 'Show less'),
          AppLanguage.ja => ('詳細をすべて表示', '折りたたむ'),
          AppLanguage.ko => ('상세 정보 모두 보기', '접기'),
        };
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.text,
              style: style,
              maxLines: expanded ? null : limit,
              overflow:
                  expanded ? TextOverflow.visible : TextOverflow.ellipsis),
          if (overflows)
            TextButton.icon(
                style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    padding: EdgeInsets.zero),
                onPressed: () => setState(() => expanded = !expanded),
                icon: Icon(
                    expanded
                        ? CupertinoIcons.chevron_up
                        : CupertinoIcons.chevron_down,
                    size: 14),
                label: Text(expanded ? labels.$2 : labels.$1)),
        ]);
      });
}
