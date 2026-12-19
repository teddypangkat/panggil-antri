import 'package:flutter/material.dart';

import '../controllers/queue_controller.dart';

Future<void> showAddNameSheet(
  BuildContext context,
  QueueController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final inset = MediaQuery.viewInsetsOf(context).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: inset),
        child: AddNameSheet(controller: controller),
      );
    },
  );
}

class AddNameSheet extends StatefulWidget {
  const AddNameSheet({required this.controller, super.key});

  final QueueController controller;

  @override
  State<AddNameSheet> createState() => _AddNameSheetState();
}

class _AddNameSheetState extends State<AddNameSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tambah nama',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            maxLength: 40,
            decoration: const InputDecoration(
              hintText: 'Nama pelanggan',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final added = await widget.controller.addName(_name.text);
    if (!mounted) return;
    if (!added) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nama masih kosong.')));
      return;
    }
    Navigator.pop(context);
  }
}
