import '../models/contact_data.dart';

String buildReport(List<ContactData> contacts) {
  final lifted = contacts.where((c) => c.status == CallStatus.lifted).length;
  final notLifted = contacts.where((c) => c.status == CallStatus.notLifted).length;
  final notCalled = contacts.where((c) => c.status == CallStatus.notCalled).length;
  final videoSent = contacts.where((c) => c.videoSent).length;
  final reg175Paid = contacts.where((c) => c.reg175Paid).length;
  final minBilling1500 = contacts.where((c) => c.minBilling1500).length;
  final enrol7450Paid = contacts.where((c) => c.enrol7450Paid).length;

  return '''
Call Report:
Lifted: $lifted
Not Lifted: $notLifted
Not Called: $notCalled
Video Sent: $videoSent
175 Reg Paid: $reg175Paid
Min Billing 1500: $minBilling1500
Enrolment 7450 Paid: $enrol7450Paid
''';
}
