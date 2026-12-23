const List<String> _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "12 Dec, 10:42 PM" (the year is added only for another year).
/// [local] must already be in the phone's time zone.
String formatMessageStamp(DateTime local, {required DateTime now}) {
  final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final suffix = local.hour < 12 ? 'AM' : 'PM';
  final year = local.year == now.year ? '' : ' ${local.year}';
  return '${local.day} ${_months[local.month - 1]}$year, $hour12:$minute $suffix';
}
