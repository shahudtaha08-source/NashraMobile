import 'package:material_ui/material_ui.dart';

import '../../application/checkin_schedule.dart';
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
  late bool _reminders;
  late List<int> _minutes;
  late bool _followUps;

  @override
  void initState() {
    super.initState();
    final p = widget.controller.profile;
    _name = TextEditingController(text: p.name);
    _notes = TextEditingController(text: p.notes);
    _gender = p.gender;
    _useSampling = p.useSampling;
    _reminders = p.remindersEnabled;
    _minutes = List<int>.of(p.reminderMinutes);
    _followUps = p.followUpsEnabled;
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _minutes = normalizeCheckInMinutes([
        ..._minutes,
        picked.hour * 60 + picked.minute,
      ]);
    });
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    await widget.controller.update(
      UserProfile(
        name: _name.text.trim(),
        gender: _gender,
        notes: _notes.text.trim(),
        useSampling: _useSampling,
        remindersEnabled: _reminders,
        reminderMinutes: normalizeCheckInMinutes(_minutes),
        followUpsEnabled: _followUps,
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
              key: const Key('profile_reminders'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Check-in reminder'),
              subtitle: const Text(
                'Apne chune hue waqt pe Nashra tumhara haal poochegi.',
              ),
              value: _reminders,
              onChanged: (v) => setState(() => _reminders = v),
            ),
            if (_reminders)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final m in _minutes)
                    Chip(
                      key: Key('reminder_time_$m'),
                      label: Text(formatMinutes(m)),
                      deleteIcon: Icon(
                        Icons.close,
                        key: Key('reminder_delete_$m'),
                        size: 18,
                      ),
                      onDeleted: () => setState(
                        () => _minutes = _minutes.where((x) => x != m).toList(),
                      ),
                    ),
                  if (_minutes.length < maxCheckIns)
                    ActionChip(
                      key: const Key('reminder_add'),
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Time add karo'),
                      onPressed: _addTime,
                    ),
                ],
              ),
            SwitchListTile(
              key: const Key('profile_followups'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Chup rehne pe Nashra khud yaad dilaye'),
              subtitle: const Text(
                'Agar 3 ghante baat na ho to ek halka sa message, 6 ghante pe doosra. Raat 11 se subah 8 tak nahi.',
              ),
              value: _followUps,
              onChanged: (v) => setState(() => _followUps = v),
            ),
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
