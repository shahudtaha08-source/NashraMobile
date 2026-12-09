import 'package:material_ui/material_ui.dart';

import '../../application/profile_controller.dart';
import '../../application/user_profile.dart';
import '../theme/nashra_tokens.dart';

/// Bottom sheet where the user tells Nashra about themselves.
Future<void> showProfileSheet(
  BuildContext context,
  ProfileController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: NashraColors.background,
    builder: (_) => _ProfileSheet(controller: controller),
  );
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet({required this.controller});

  final ProfileController controller;

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _notes;
  late UserGender _gender;
  late bool _useSampling;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.profile;
    _name = TextEditingController(text: p.name);
    _notes = TextEditingController(text: p.notes);
    _gender = p.gender;
    _useSampling = p.useSampling;
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await widget.controller.update(
      UserProfile(
        name: _name.text.trim(),
        gender: _gender,
        notes: _notes.text.trim(),
        useSampling: _useSampling,
      ),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nashra ko apne baare mein batao',
              style: NashraTypography.title,
            ),
            const SizedBox(height: 4),
            const Text(
              'Ye sab sirf is phone pe rehta hai.',
              style: NashraTypography.hint,
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('profile_name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Naam',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<UserGender>(
              segments: const [
                ButtonSegment(value: UserGender.male, label: Text('Male')),
                ButtonSegment(value: UserGender.female, label: Text('Female')),
                ButtonSegment(
                  value: UserGender.unspecified,
                  label: Text('Skip'),
                ),
              ],
              selected: {_gender},
              onSelectionChanged: (s) => setState(() => _gender = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('profile_notes'),
              controller: _notes,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Aur kuch jo Nashra ko pata hona chahiye',
                helperText: 'Ek line mein ek baat (jaise: engineering student)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('profile_sampling'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Experimental: zyada natural jawab'),
              subtitle: const Text(
                'Random sampling. Agar jawab aana band ho jaye to isse off karo.',
              ),
              value: _useSampling,
              onChanged: (v) => setState(() => _useSampling = v),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
