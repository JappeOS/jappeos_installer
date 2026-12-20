//  jappeos_installer, Installer app for JappeOS.
//  Copyright (C) 2026  The JappeOS team.
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU Affero General Public License as
//  published by the Free Software Foundation, either version 3 of the
//  License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU Affero General Public License for more details.
//
//  You should have received a copy of the GNU Affero General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'package:provider/provider.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../disk_operation_stringifier.dart';
import '../provider/install_provider.dart';
import '../provider/page_provider.dart';
import '../widgets/page_loading_indicator.dart';
import 'installer_page.dart';

class SummaryPage extends InstallerPage {
  SummaryPage() : super('Summary', 'Install');

  @override
  List<Widget> widget(BuildContext context, int index) {
    return [Expanded(child: _SummaryPageWidget(pageIndex: index))];
  }
}

class _SummaryPageWidget extends StatefulWidget {
  final int pageIndex;

  const _SummaryPageWidget({required this.pageIndex});

  @override
  State<_SummaryPageWidget> createState() => _SummaryPageWidgetState();
}

class _SummaryPageWidgetState extends State<_SummaryPageWidget> {
  late PageProvider _pageProvider;
  Future? _createPlanFuture;
  bool _done = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    final installProvider = context.read<InstallProvider>();

    String? currentTimezone;
    String? currentLocale;
    (String, String)? currentKeyboardLayout;
    try {
      currentTimezone = installProvider.service.currentTimezone;
      currentLocale = installProvider.service.currentLocale;
      currentKeyboardLayout = installProvider.service.currentKeyboardLayout;
    } catch (e) {
      // Ignore, this can throw if the service isn't ready yet,
      // but it will be called again when it is.
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      installProvider.installPlan = installProvider.installPlan.copyWith(
        timezone: currentTimezone,
        locale: currentLocale,
        keyboardLayout: currentKeyboardLayout,
      );
      _createPlanFuture = installProvider.createPlan();
    });

    final nav = context.read<PageProvider>();
    nav.registerFormHandler(widget.pageIndex, _handleSubmit);
  }

  Future<bool> _handleSubmit() async {
    if (!_done || _error) {
      return false;
    }
    return true;
  }

  @override
  void didChangeDependencies() {
    _pageProvider = context.read<PageProvider>();
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _pageProvider.unregisterFormHandler(widget.pageIndex);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaling = Theme.of(context).scaling;
    return FutureBuilder(
      future: _createPlanFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: PageLoadingIndicator());
        }
        if (snapshot.hasError) _error = true;
        _done = true;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text("Summary").h3(),
            Gap(2 * scaling),
            const Text("Here's a summary of your choices. You can not go back and change them after this step.").muted(),
            Gap(8 * scaling),
            if (snapshot.hasError)
              ..._buildError(snapshot)
            else
              ..._buildSuccess(),
          ],
        );
      },
    );
  }

  List<Widget> _buildError(AsyncSnapshot snapshot) {
    return [
      Alert.destructive(
        leading: const Icon(Icons.error),
        title: const Text("Error!"),
        content: Text("Installation cannot proceed: ${snapshot.error ?? "<empty>"}"),
      ),
    ];
  }

  List<Widget> _buildSuccess() {
    List<Widget> widgets = [];
    final installProvider = context.watch<InstallProvider>();
    final scaling = Theme.of(context).scaling;

    void title(String text, [Color? color]) {
      widgets.add(Gap(8 * scaling));
      widgets.add(
        Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      );
    }

    void container(Widget child) {
      widgets.add(
        OutlinedContainer(
          padding: EdgeInsets.all(8 * scaling),
          child: child,
        ),
      );
    }

    if (installProvider.planWarnings.isNotEmpty) {
      title("Warnings:", Colors.amber);
      container(
        Text(() {
          String res = "";
          for (int i = 0; i < installProvider.planWarnings.length; i++) {
            final warn = installProvider.planWarnings[i];
            res += "* $warn";
            if (i < installProvider.planWarnings.length - 1) {
              res += "\n";
            }
          }
          return res;
        }()),
      );
    }

    String? currentTimezone;
    String? currentLocale;
    (String, String)? currentKeyboardLayout;
    try {
      currentTimezone = installProvider.service.currentTimezone;
      currentLocale = installProvider.service.currentLocale;
      currentKeyboardLayout = installProvider.service.currentKeyboardLayout;
    } catch (e) {
      // Ignore, this can throw if the service isn't ready yet,
      // but it will be called again when it is.
    }

    final layout = installProvider.localeInfo?.keyboardLayouts.layouts[currentKeyboardLayout?.$1];
    final variant = currentKeyboardLayout?.$2 ?? '';
    final layoutName = layout?.id ?? currentKeyboardLayout?.$1 ?? '';
    final keyboardLabel = variant.isEmpty ? layoutName : '$layoutName (${layout?.variants[variant] ?? variant})';
    title("Localization:");
    container(
      Text("Timezone: $currentTimezone\nLocale: $currentLocale\nKeyboard Layout: $keyboardLabel"),
    );

    title("User and this PC:");
    container(
      Text("Username: ${installProvider.installPlan.username}\nHostname: ${installProvider.installPlan.hostname}"),
    );

    title("Software:");
    container(
      Text("Install recommended proprietary software: ${installProvider.installPlan.installProprietary}\nInstall recommended drivers automatically: ${installProvider.installPlan.installRecommendedDrivers}"),
    );

    title("Install target and storage operations:");
    container(
      installProvider.storageInfo != null ? Text(stringifyDiskOperations(
        installProvider.storageInfo!,
        installProvider.installPlan.disk,
      )) : const Text("..."),
    );

    return widgets;
  }
}