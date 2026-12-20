@Tags(['render'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:stronger/content/library.dart';
import 'package:stronger/content/pose.dart';

void main() {
  testWidgets('render demo sheet', (tester) async {
    final key = GlobalKey();
    final items = Library.all;
    tester.view.physicalSize = const Size(2440, 3400);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: Container(
            color: Colors.white,
            child: Wrap(
              children: [
                for (final m in items)
                  SizedBox(
                    width: 305,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            DemoView(
                              Demo([m.demo.frames.first], view: m.demo.view, anchor: m.demo.anchor, props: m.demo.props),
                              size: 150,
                              playing: false,
                            ),
                            DemoView(
                              Demo(
                                [m.demo.frames.length > 1 ? m.demo.frames[1] : m.demo.frames.first],
                                view: m.demo.view,
                                anchor: m.demo.anchor,
                                props: m.demo.props,
                              ),
                              size: 150,
                              playing: false,
                            ),
                          ],
                        ),
                        Text(m.id, style: const TextStyle(fontSize: 10)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/demos.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  });
}
