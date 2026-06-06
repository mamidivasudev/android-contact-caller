enum CallStatus { notCalled, lifted, notLifted }

class ContactData {
  String name;
  final String phone;
  CallStatus status;
  bool videoSent;
  bool reg175Paid;
  bool minBilling1500;
  bool enrol7450Paid;
  String? registeredId;
  String? registeredPassword;

  ContactData({
    required this.name,
    required this.phone,
    this.status = CallStatus.notCalled,
    this.videoSent = false,
    this.reg175Paid = false,
    this.minBilling1500 = false,
    this.enrol7450Paid = false,
    this.registeredId,
    this.registeredPassword,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'phone': phone,
    'status': status.index,
    'videoSent': videoSent,
    'reg175Paid': reg175Paid,
    'minBilling1500': minBilling1500,
    'enrol7450Paid': enrol7450Paid,
    'registeredId': registeredId,
    'registeredPassword': registeredPassword,
  };

  factory ContactData.fromJson(Map<String, dynamic> json) => ContactData(
    name: json['name'],
    phone: json['phone'],
    status: CallStatus.values[json['status']],
    videoSent: json['videoSent'] ?? false,
    reg175Paid: json['reg175Paid'] ?? false,
    minBilling1500: json['minBilling1500'] ?? false,
    enrol7450Paid: json['enrol7450Paid'] ?? false,
    registeredId: json['registeredId'],
    registeredPassword: json['registeredPassword'],
  );
}
