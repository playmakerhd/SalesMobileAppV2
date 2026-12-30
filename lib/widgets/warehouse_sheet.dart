import 'package:flutter/material.dart';
import '../services/lookup_service.dart';
import '../theme/app_theme.dart';

Future<String?> chooseWarehouse(BuildContext context, List<LookupOption> warehouses) =>
    showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
              child: Text('Choose warehouse', style: Theme.of(context).textTheme.titleMedium),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final w in warehouses)
                    ListTile(
                      leading: const Icon(Icons.warehouse_outlined),
                      title: Text(w.label),
                      subtitle: w.detail == null ? null : Text(w.detail!),
                      onTap: () => Navigator.of(context).pop(w.id),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
