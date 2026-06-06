import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;

void main() {
  runApp(const ContactCallerApp());
}

class ContactCallerApp extends StatelessWidget {
  const ContactCallerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Contact Caller',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const ContactListScreen(),
    );
  }
}

enum CallStatus { notCalled, lifted, notLifted }

class ContactData {
  String name;
  final String phone;
  CallStatus status;
  bool videoSent;
  bool reg175Paid;
  bool minBilling1500;
  bool enrol7450Paid;
  String? registeredId;        // New field for saved ID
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

class ContactListScreen extends StatefulWidget {
  const ContactListScreen({super.key});

  @override
  State<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends State<ContactListScreen> {
  final TextEditingController _inputController = TextEditingController();
  final Future<SharedPreferences> _prefs = SharedPreferences.getInstance();
  FocusNode _inputFocusNode = FocusNode();

  List<ContactData> _contacts = [];
  List<String> _savedDates = [];
  DateTime? _selectedDate;
  String _searchText = '';
  String _statusMessage = '';
  Color _statusColor = Colors.green;

  @override
  void initState() {
    super.initState();

    // 👇 This keeps the TextField from grabbing focus on load
    Future.delayed(Duration.zero, () {
      _inputFocusNode.unfocus();
    });

    _loadSavedDates().then((_) {
      if (_selectedDate == null) {
        _selectedDate = DateTime.now();
        _loadSession(_formatDate(_selectedDate!));
      }
    });
  }

  void _showPasteDialog() {
    TextEditingController tempController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Rounded corners
          ),
          title: const Text(
            'Paste Contacts',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: 300, // Bigger paste area
            child: TextField(
              controller: tempController,
              maxLines: null,
              expands: true, // Fill the given height
              textAlignVertical: TextAlignVertical.top, // Align text to top
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                hintText: 'Enter Name followed by Number (one per line)',
                hintStyle: const TextStyle(fontSize: 14, color: Colors.grey),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.check, size: 20),
              label: const Text('Parse Contacts'),
              onPressed: () {
                _inputController.text = tempController.text.trim();
                Navigator.pop(context);
                _parseContacts();
              },
            ),
          ],
        );
      },
    );
  }


  void _showTopMessage(String msg, {bool isError = false}) {
    setState(() {
      _statusMessage = msg;
      _statusColor = isError ? Colors.red : Colors.green;
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _statusMessage = '');
    });
  }
  Future<void> _showContactDetails(ContactData contact) async {
    TextEditingController idController =
    TextEditingController(text: contact.registeredId ?? '');
    TextEditingController passController =
    TextEditingController(text: contact.registeredPassword ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.person, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                contact.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Phone row with copy button
            Row(
              children: [
                Expanded(child: Text('Phone: ${contact.phone}')),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: contact.phone));
                    _showTopMessage('Phone copied to clipboard');
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Editable ID with copy
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: idController,
                    decoration: const InputDecoration(
                      labelText: 'Generated ID',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: idController.text));
                    _showTopMessage('ID copied to clipboard');
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Editable Password with copy (not hidden)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: passController,
                    decoration: const InputDecoration(
                      labelText: 'Generated Password',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, size: 18, color: Colors.grey),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: passController.text));
                    _showTopMessage('Password copied to clipboard');
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      setState(() {
        contact.registeredId =
        idController.text.trim().isEmpty ? null : idController.text.trim();
        contact.registeredPassword =
        passController.text.trim().isEmpty ? null : passController.text.trim();
      });
      _saveSession();
      _showTopMessage('ID and Password saved for ${contact.name}');
    }
  }



  Future<void> _loadSavedDates() async {
    final prefs = await _prefs;
    setState(() {
      _savedDates = (prefs.getStringList('saved_dates') ?? [])
        ..sort((a, b) => b.compareTo(a));
    });
  }

  Future<void> _saveDates(List<String> dates) async {
    final prefs = await _prefs;
    dates.sort((a, b) => b.compareTo(a));
    await prefs.setStringList('saved_dates', dates);
    _loadSavedDates();
  }

  Future<void> _exportToExcel() async {
    final prefs = await _prefs;
    final xls.Workbook workbook = xls.Workbook();
    final xls.Worksheet sheet = workbook.worksheets[0];
    List<String> headers = [
      'Date', 'Name', 'Phone', 'Status',
      'Video Sent', '175 Received', '1500 Billing', '7450 Enrol'
    ];
    for (int i = 0; i < headers.length; i++) {
      sheet.getRangeByIndex(1, i + 1).setText(headers[i]);
    }
    int rowIndex = 2;
    for (String date in _savedDates) {
      final jsonString = prefs.getString('session_$date');
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        for (var item in jsonList) {
          final c = ContactData.fromJson(item);
          sheet.getRangeByIndex(rowIndex, 1).setText(date);
          sheet.getRangeByIndex(rowIndex, 2).setText(c.name);
          sheet.getRangeByIndex(rowIndex, 3).setText(c.phone);
          sheet.getRangeByIndex(rowIndex, 4).setText(c.status.toString().split('.').last);
          sheet.getRangeByIndex(rowIndex, 5).setText(c.videoSent ? 'Yes' : 'No');
          sheet.getRangeByIndex(rowIndex, 6).setText(c.reg175Paid ? 'Yes' : 'No');
          sheet.getRangeByIndex(rowIndex, 7).setText(c.minBilling1500 ? 'Yes' : 'No');
          sheet.getRangeByIndex(rowIndex, 8).setText(c.enrol7450Paid ? 'Yes' : 'No');
          rowIndex++;
        }
      }
    }
    sheet.autoFitColumn(1);
    sheet.autoFitColumn(2);
    sheet.autoFitColumn(3);
    final List<int> bytes = workbook.saveAsStream();
    workbook.dispose();
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/contact_report.xlsx');
    await file.writeAsBytes(bytes);
    Share.shareFiles([file.path], text: 'Contact Caller Report XLSX');
  }
  Future<void> _pickDate() async {
    final pickedDate = await showDialog<DateTime>(
      context: context,
      builder: (context) {
        DateTime? tempSelected = _selectedDate ?? DateTime.now();
        return AlertDialog(
          title: const Text('Select Date', style: TextStyle(fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 350,
            height: 350,
            child: CalendarDatePicker2(
              config: CalendarDatePicker2Config(
                calendarType: CalendarDatePicker2Type.single,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              ),
              value: [tempSelected],
              onValueChanged: (dates) {
                if (dates.isNotEmpty && dates.first != null) {
                  Navigator.of(context).pop(dates.first!);
                }
              },
            ),
          ),
        );
      },
    );
    if (pickedDate != null) {
      setState(() {
        _selectedDate = pickedDate;
      });
      _loadSession(_formatDate(pickedDate));
    }
  }

  String _formatDate(DateTime dt) =>
      "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}";

  String _formattedToday(DateTime date) {
    const suffixes = {1: 'st', 2: 'nd', 3: 'rd'};
    int dayNum = date.day;
    String suffix = suffixes.containsKey(dayNum) && !(dayNum >= 11 && dayNum <= 13)
        ? suffixes[dayNum]!
        : 'th';
    String month = [
      'Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'
    ][date.month-1];
    String weekday = [
      'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'
    ][date.weekday-1];
    return "$dayNum$suffix $month ${date.year}, $weekday";
  }

  void _parseContacts() {
    final rawText = _inputController.text.trim();
    if (rawText.isEmpty) return;
    final phoneRegex = RegExp(r'^\+?\d[\d\s-]{6,14}$');
    final lines = rawText.split('\n');
    final List<ContactData> toAdd = [];
    final List<String> duplicates = [];
    for (var line in lines) {
      line = line.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      final number = parts.last.trim();
      final name = parts.sublist(0, parts.length - 1).join(' ').trim();
      if (phoneRegex.hasMatch(number)) {
        if (_contacts.any((c) => c.phone == number)) {
          duplicates.add(number);
        } else {
          toAdd.add(ContactData(name: name, phone: number));
        }
      }
    }
    setState(() { _contacts.addAll(toAdd); });
    if (duplicates.isNotEmpty) {
      _showTopMessage('Duplicate contact(s) ignored: ${duplicates.join(', ')}', isError: true);
    } else if (toAdd.isNotEmpty) {
      _showTopMessage('Contacts parsed successfully');
    }
    _inputController.clear();
  }

  Future<void> _callNumber(String number) async {
    final Uri callUri = Uri(scheme: 'tel', path: number);
    if (await canLaunchUrl(callUri)) { await launchUrl(callUri);}
    else { _showTopMessage('Cannot call $number', isError: true);}
  }
  Future<void> _sendWhatsAppMessage(String phone) async {
    String internationalPhone = phone.replaceAll(RegExp(r'\s+'), '');
    if (!internationalPhone.startsWith('+')) {
      // Remove the trailing semicolon from here
      internationalPhone = '+91$internationalPhone'; // No semicolon
    }
    final Uri whatsappUrl = Uri.parse('https://wa.me/$internationalPhone');
    if (await canLaunchUrl(whatsappUrl)) {
      await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
    } else {
      _showTopMessage('Could not open WhatsApp', isError: true);
    }
  }

  Future<void> _saveSession() async {
    final prefs = await _prefs;
    final dateKey = _formatDate(_selectedDate ?? DateTime.now());
    final jsonString = jsonEncode(_contacts.map((c) => c.toJson()).toList());
    await prefs.setString('session_$dateKey', jsonString);
    if (!_savedDates.contains(dateKey)) {
      _savedDates.add(dateKey);
      await _saveDates(_savedDates);
    }
    _showTopMessage("Data saved for $dateKey");
  }

  Future<void> _loadSession(String dateKey) async {
    final prefs = await _prefs;
    final jsonString = prefs.getString('session_$dateKey');
    if (jsonString == null) {
      setState(() => _contacts = []);
      _showTopMessage('No saved session for $dateKey', isError: true);
      return;
    }
    final List<dynamic> jsonList = jsonDecode(jsonString);
    setState(() {
      _contacts = jsonList.map((j) => ContactData.fromJson(j)).toList();
      _inputController.clear();
      _selectedDate = DateTime.tryParse(dateKey);
    });
    _showTopMessage("Session loaded: $dateKey");
  }
  void _showReport() {
    final total = _contacts.length;

    // Connected = Lifted calls
    final connected = _contacts.where((c) => c.status == CallStatus.lifted).length;

    // Count only if Lifted AND toggle is true
    final videoSentCount = _contacts
        .where((c) => c.status == CallStatus.lifted && c.videoSent)
        .length;

    final reg175 = _contacts
        .where((c) => c.status == CallStatus.lifted && c.reg175Paid)
        .length;

    // Enrollment count is always same as 175 count
    final enrol7450 = reg175;

    final billing1500 = _contacts
        .where((c) => c.status == CallStatus.lifted && c.minBilling1500)
        .length;

    final reportText =
        "Date: ${_formatDate(_selectedDate ?? DateTime.now())}\n"
        "Name: Vasudev\n"
        "Number of dial: $total\n"
        "Connected calls: $connected\n"
        "Video sent: $videoSentCount\n"
        "175/- received: $reg175\n"
        "Enrollment: $enrol7450\n"
        "Minimum billing: $billing1500\n"
        "Upline Name: Hemanth sir";

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Work Report'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              _buildReportRow(Icons.call, 'Number of dial:', total, Colors.blue),
              _buildReportRow(Icons.phone_in_talk, 'Connected calls:', connected, Colors.green),
              _buildReportRow(Icons.video_library, 'Video sent:', videoSentCount, Colors.purple),
              _buildReportRow(Icons.payment, '175/- received:', reg175, Colors.orange),
              _buildReportRow(Icons.check_circle, 'Enrollment:', enrol7450, Colors.redAccent),
              _buildReportRow(Icons.receipt_long, 'Minimum billing:', billing1500, Colors.teal),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: reportText));
                _showTopMessage("Report Copied to Clipboard");
              },
              child: const Text('Copy 📋')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK')),
        ],
      ),
    );
  }


  Widget _buildReportRow(IconData icon, String label, int value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        Text(value.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
      ]),
    );
  }

  Future<void> _exportToCSV() async {
    final prefs = await _prefs;
    List<List<String>> csvData = [
      ['Date','Name','Phone','Status','Video Sent','175 Received','1500 Billing','7450 Enrol']
    ];
    for (String date in _savedDates) {
      final jsonString = prefs.getString('session_$date');
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        for (var item in jsonList) {
          final c = ContactData.fromJson(item);
          csvData.add([
            date, c.name, c.phone, c.status.toString().split('.').last,
            c.videoSent ? 'Yes':'No',
            c.reg175Paid ? 'Yes':'No',
            c.minBilling1500 ? 'Yes':'No',
            c.enrol7450Paid ? 'Yes':'No',
          ]);
        }
      }
    }
    String csv = const ListToCsvConverter().convert(csvData);
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/contact_report.csv');
    await file.writeAsString(csv);
    Share.shareFiles([file.path], text: 'Contact Caller Report CSV');
  }
  Future<void> _enterIdPassword(ContactData contact) async {
    TextEditingController idController =
    TextEditingController(text: contact.registeredId ?? '');
    TextEditingController passController =
    TextEditingController(text: contact.registeredPassword ?? '');

    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Registration Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: idController,
              decoration: const InputDecoration(labelText: 'Generated ID'),
            ),
            SizedBox(height: 8),
            TextField(
              controller: passController,
              decoration: const InputDecoration(labelText: 'Generated Password'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );

    if (save == true) {
      setState(() {
        contact.registeredId =
        idController.text.trim().isEmpty ? null : idController.text.trim();
        contact.registeredPassword =
        passController.text.trim().isEmpty ? null : passController.text.trim();
      });
      _saveSession(); // save changes
    }
  }


  Future<void> _saveContactToDevice(ContactData c) async {
    TextEditingController nameController = TextEditingController(text: c.name);
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Contact Name', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Contact Name'),
        ),
        actions: [
          TextButton(onPressed: ()=> Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: () async {
            Navigator.pop(context);
            if (await Permission.contacts.request().isGranted) {
              final existing = await FlutterContacts.getContacts(withProperties: true);
              if (existing.any((e) => e.phones.any((p) => p.number == c.phone.trim()))) {
                _showTopMessage('Contact already exists', isError: true); return;
              }
              final newContact = Contact(name: Name(first: nameController.text.trim()), phones: [Phone(c.phone)]);
              await FlutterContacts.insertContact(newContact);
              _showTopMessage('Contact saved: ${nameController.text.trim()}');
            } else { _showTopMessage('Contacts permission denied', isError: true);}
          }, child: const Text('Save')),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final filteredContacts = _searchText.isEmpty
        ? _contacts
        : _contacts.where((c) =>
    c.name.toLowerCase().contains(_searchText) ||
        c.phone.contains(_searchText)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Caller'),
        actions: [
          IconButton(
              icon: const Icon(Icons.search),
              onPressed: () async {
                final query = await showSearch(
                    context: context,
                    delegate: ContactSearchDelegate(_contacts));
                if (query != null && query.isNotEmpty) {
                  setState(() {
                    _searchText = query.toLowerCase();
                  });
                }
              }),
          IconButton(icon: const Icon(Icons.calendar_month), onPressed: _pickDate),
          IconButton(icon: const Icon(Icons.save), onPressed: _saveSession),
          IconButton(icon: const Icon(Icons.bar_chart), onPressed: _showReport),
          IconButton(icon: const Icon(Icons.download), onPressed: _exportToCSV),
          IconButton(
              icon: const Icon(Icons.file_present),
              tooltip: 'Export Excel',
              onPressed: _exportToExcel),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formattedToday(_selectedDate ?? DateTime.now()),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  // Bold plus icon with nice round shape and shadow
                  GestureDetector(
                    onTap: _showPasteDialog,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,           // Button background color
                        shape: BoxShape.circle,       // Circular button shape
                        boxShadow: [                  // Subtle shadow for depth
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: Offset(2, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(12), // Padding to make it larger tap area
                      child: const Icon(
                        Icons.add,
                        size: 32,              // Bigger icon size for prominence
                        color: Colors.white,   // White icon color for contrast
                        weight: 700,           // Bold icon weight - works with some icon packs or use custom bold icon
                      ),
                    ),
                  ),
                ],
              ),

              if (_statusMessage.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(_statusMessage,
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: _statusColor))),
              const SizedBox(height: 8),

              // Contact List
              Expanded(
                flex: 5,
                child: filteredContacts.isEmpty
                    ? const Center(
                    child: Text(
                        'No contacts parsed yet. Tap + to paste and parse.'))
                    : ListView.builder(
                    itemCount: filteredContacts.length,
                    itemBuilder: (context, index) {
                      final contact = filteredContacts[index];
                      return Dismissible(
                        key: ValueKey(contact.phone),
                        direction: DismissDirection.horizontal,
                        confirmDismiss: (direction) async {
                          return await showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Confirm Delete',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold)),
                                content: Text(
                                    'Are you sure you want to delete "${contact.name}"?'),
                                actions: [
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(false),
                                      child: const Text('Cancel')),
                                  TextButton(
                                      onPressed: () =>
                                          Navigator.of(ctx).pop(true),
                                      child: const Text('Delete',
                                          style: TextStyle(
                                              color: Colors.red))),
                                ],
                              ));
                        },
                        onDismissed: (_) {
                          setState(() {
                            _contacts.removeWhere(
                                    (c) => c.phone == contact.phone);
                          });
                          _showTopMessage('Deleted ${contact.name}',
                              isError: true);
                        },
                        background: Container(
                            color: Colors.red,
                            alignment: Alignment.centerLeft,
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20),
                            child: const Icon(Icons.delete,
                                color: Colors.white)),
                        secondaryBackground: Container(
                            color: Colors.red,
                            alignment: Alignment.centerRight,
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20),
                            child: const Icon(Icons.delete,
                                color: Colors.white)),
                        child: InkWell(
                          onTap: () => _showContactDetails(contact),
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(children: [
                                Row(children: [
                                  CircleAvatar(
                                      backgroundColor: Colors.blue,
                                      child: Text('${index + 1}',
                                          style: const TextStyle(
                                              color: Colors.white))),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(contact.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold)),
                                            Text(contact.phone),
                                          ])),
                                  Switch(
                                      value: contact.status ==
                                          CallStatus.lifted,
                                      activeColor: Colors.green,
                                      inactiveThumbColor: Colors.red,
                                      onChanged: (val) {
                                        setState(() {
                                          contact.status = val
                                              ? CallStatus.lifted
                                              : CallStatus.notCalled;
                                        });
                                      }),
                                  IconButton(
                                      tooltip: 'Save Contact',
                                      icon: const Icon(Icons.person_add),
                                      onPressed: () =>
                                          _saveContactToDevice(contact)),
                                  IconButton(
                                      tooltip: 'Send WhatsApp',
                                      onPressed: () =>
                                          _sendWhatsAppMessage(
                                              contact.phone),
                                      icon: CircleAvatar(
                                          backgroundColor:
                                          const Color(0xFF25D366),
                                          radius: 16,
                                          child: const FaIcon(
                                              FontAwesomeIcons.whatsapp,
                                              color: Colors.white,
                                              size: 18))),
                                  IconButton(
                                      icon: const Icon(Icons.phone),
                                      onPressed: () =>
                                          _callNumber(contact.phone)),
                                ]),
                                if (contact.status == CallStatus.lifted) ...[
                                  const Divider(),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [
                                        FilterChip(
                                          label:
                                          const Text('Video Sent'),
                                          selected: contact.videoSent,
                                          onSelected: (v) => setState(() =>
                                          contact.videoSent = v),
                                          selectedColor:
                                          Colors.green.shade300,
                                          backgroundColor:
                                          Colors.grey.shade200,
                                          checkmarkColor:
                                          Colors.transparent,
                                        ),
                                        const SizedBox(width: 8),
                                        FilterChip(
                                          label: const Text('₹175 Received'),
                                          selected: contact.reg175Paid,
                                          onSelected: (v) {
                                            setState(() => contact.reg175Paid = v);
                                          },

                                          selectedColor: Colors.green.shade300,
                                          backgroundColor: Colors.grey.shade200,
                                          checkmarkColor: Colors.transparent,
                                        ),

                                        const SizedBox(width: 8),
                                        FilterChip(
                                          label: const Text('₹1500 Billing'),
                                          selected: contact.minBilling1500,
                                          onSelected: (v) => setState(() =>
                                          contact.minBilling1500 = v),
                                          selectedColor:
                                          Colors.green.shade300,
                                          backgroundColor:
                                          Colors.grey.shade200,
                                          checkmarkColor:
                                          Colors.transparent,
                                        ),
                                        const SizedBox(width: 8),
                                        FilterChip(
                                          label: const Text('₹7450 Enrol'),
                                          selected: contact.enrol7450Paid,
                                          onSelected: (v) => setState(() =>
                                          contact.enrol7450Paid = v),
                                          selectedColor:
                                          Colors.green.shade300,
                                          backgroundColor:
                                          Colors.grey.shade200,
                                          checkmarkColor:
                                          Colors.transparent,
                                        ),
                                      ],
                                    ),
                                  ),
                                ]
                              ]),
                            ),
                          ),
                        ),
                      );
                    }),
              )
            ]),
      ),
    );
  }

}
class ContactSearchDelegate extends SearchDelegate<String> {
  final List<ContactData> contacts;
  ContactSearchDelegate(this.contacts);
  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(icon: const Icon(Icons.clear), onPressed: ()=>query='')];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(icon: const Icon(Icons.arrow_back), onPressed: ()=>close(context,''));
  @override
  Widget buildResults(BuildContext context) {
    final results = contacts.where((c)=>c.name.toLowerCase().contains(query.toLowerCase()) || c.phone.contains(query)).toList();
    return _buildList(results, context);
  }
  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = contacts.where((c)=>c.name.toLowerCase().contains(query.toLowerCase()) || c.phone.contains(query)).toList();
    return _buildList(suggestions, context);
  }
  Widget _buildList(List<ContactData> items, BuildContext context) {
    Widget _buildCopyRow(String label, String value) {
      return Row(
        children: [
          Expanded(
            child: Text(
              '$label: $value',
              style: TextStyle(fontSize: 14),
            ),
          ),
          IconButton(
            icon: Icon(Icons.copy, size: 18, color: Colors.grey[700]),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              // Optional feedback
              // You could use Fluttertoast here instead
            },
          ),
        ],
      );
    }

    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (ctx, i) => ListTile(
        title: Text(items[i].name ?? ''),
        subtitle: Text(items[i].phone ?? ''),
        onTap: () {
          close(context, ''); // ✅ close search first
          Future.delayed(const Duration(milliseconds: 50), () {
            showDialog(
              context: ctx,
              builder: (context) {
                return AlertDialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Row(
                    children: [
                      Icon(Icons.person, color: Colors.blue),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          items[i].name ?? '',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCopyRow('Phone', items[i].phone ?? ''),
                      SizedBox(height: 8),
                      _buildCopyRow('ID', items[i].registeredId ?? ''),
                      SizedBox(height: 8),
                      _buildCopyRow('Password', items[i].registeredPassword ?? ''),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                );
              },
            );
          });
        },
      ),
    );
  }
}
