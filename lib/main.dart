import 'dart:io';

import 'package:flutter/material.dart';
import 'package:umkm_app/data/workshop_store.dart';
import 'package:umkm_app/state/workshop_controller.dart';
import 'package:umkm_app/ui/workshop_shell.dart';
import 'package:umkm_app/ui/workshop_theme.dart';

File _resolveIsolatedStateFile() {
  final localAppData = Platform.environment['LOCALAPPDATA'];
  if (localAppData != null && localAppData.isNotEmpty) {
    return File(
      '$localAppData${Platform.pathSeparator}BengkelKu${Platform.pathSeparator}workshop_state.json',
    );
  }
  final home = Platform.environment['HOME'];
  if (home != null && home.isNotEmpty) {
    return File(
      '$home${Platform.pathSeparator}.bengkelku${Platform.pathSeparator}workshop_state.json',
    );
  }
  return File(
    '${Directory.systemTemp.path}${Platform.pathSeparator}bengkelku_workshop_state.json',
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = WorkshopController(
    store: JsonFileWorkshopStore(_resolveIsolatedStateFile()),
  );
  controller.init();
  runApp(BengkelKuApp(controller: controller));
}

class BengkelKuApp extends StatefulWidget {
  const BengkelKuApp({super.key, this.controller});

  final WorkshopController? controller;

  @override
  State<BengkelKuApp> createState() => _BengkelKuAppState();
}

class _BengkelKuAppState extends State<BengkelKuApp> {
  late final WorkshopController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = WorkshopController(store: InMemoryWorkshopStore());
      _ownsController = true;
      _controller.init();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'BengkelKu — Servis & Sparepart',
          debugShowCheckedModeBanner: false,
          theme: WorkshopTheme.light(),
          darkTheme: WorkshopTheme.dark(),
          themeMode: _controller.themeMode,
          home: WorkshopShell(controller: _controller),
        );
      },
    );
  }
}
