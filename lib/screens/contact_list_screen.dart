import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:calendar_date_picker2/calendar_date_picker2.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;

import '../models/contact_data.dart';
import '../widgets/contact_search_delegate.dart';

class ContactListScreen extends StatefulWidget {
  const ContactListScreen({super.key});

  @override
  State<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends State<ContactListScreen> {
  List<ContactData> contacts = [];
  bool isLoading = false;
  bool showOnlyCalled = false;
  bool showOnlyNotCalled = false;
  bool showOnlyLifted = false;
  bool showOnlyNotLifted = false;
  bool showOnlyVideoSent = false;
  bool showOnlyReg175Paid = false;
  bool showOnlyMinBilling1500 = false;
  bool showOnlyEnrol7450Paid = false;

  @override
  void initState() {
    super.initState();
    loadContactsFromPrefs();
  }

  Future<void> loadContactsFromPrefs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString('contacts');
    if (jsonStr != null) {
      final List<dynamic> jsonList = json.decode(jsonStr);
      setState(() {
        contacts = jsonList.map((e) => ContactData.fromJson(e)).toList();
      });
    }
  }

  Future<void> saveContactsToPrefs() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    final String jsonStr = json.encode(contacts.map((e) => e.toJson()).toList());
    await prefs.setString('contacts', jsonStr);
  }

  Future<void> loadContactsFromDevice() async {
    if (!await Permission.contacts.request().isGranted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Contacts permission denied')));
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      if (await FlutterContacts.requestPermission()) {
        List<Contact> deviceContacts = await FlutterContacts.getContacts(
          withProperties: true,
          withPhoto: false,
        );

        List<ContactData> loadedContacts = deviceContacts.map((c) {
          String phone = c.phones.isNotEmpty ? c.phones.first.number : '';
          return ContactData(name: c.displayName, phone: phone);
        }).toList();

        setState(() {
          contacts = loadedContacts;
        });

        await saveContactsToPrefs();
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error loading contacts: $e')));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  List<ContactData> get filteredContacts {
    return contacts.where((contact) {
      if (showOnlyCalled && contact.status == CallStatus.notCalled) return false;
      if (showOnlyNotCalled && contact.status != CallStatus.notCalled) return false;
      if (showOnlyLifted && contact.status != CallStatus.lifted) return false;
      if (showOnlyNotLifted && contact.status != CallStatus.notLifted) return false;
      if (showOnlyVideoSent && !contact.videoSent) return false;
      if (showOnlyReg175Paid && !contact.reg175Paid) return false;
      if (showOnlyMinBilling1500 && !contact.minBilling1500) return false;
      if (showOnlyEnrol7450Paid && !contact.enrol7450Paid) return false;
      return true;
    }).toList();
  }

  Future<void> makePhoneCall(String phone) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not launch phone call')));
    }
  }

  Future<void> sendSms(String phone) async {
    final Uri launchUri = Uri(scheme: 'sms', path: phone);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not launch SMS')));
    }
  }

  void _showDatePicker(ContactData contact) async {
    final List<DateTime?>? pickedDates = await showCalendarDatePicker2Dialog(
      context: context,
      config: CalendarDatePicker2WithActionButtonsConfig(),
      dialogSize: const Size(325, 400),
      value: [],
    );

    if (pickedDates != null && pickedDates.isNotEmpty) {
      // Do something with selected dates if needed
    }
  }

  void _toggleStatus(ContactData contact, CallStatus status) {
    setState(() {
      contact.status = status;
    });
    saveContactsToPrefs();
  }

  void _toggleVideoSent(ContactData contact) {
    setState(() {
      contact.videoSent = !contact.videoSent;
    });
    saveContactsToPrefs();
  }

  void _toggleReg175Paid(ContactData contact) {
    setState(() {
      contact.reg175Paid = !contact.reg175Paid;
    });
    saveContactsToPrefs();
  }

  void _toggleMinBilling1500(ContactData contact) {
    setState(() {
      contact.minBilling1500 = !contact.minBilling1500;
    });
    saveContactsToPrefs();
  }

  void _toggleEnrol7450Paid(ContactData contact) {
    setState(() {
      contact.enrol7450Paid = !contact.enrol7450Paid;
    });
    saveContactsToPrefs();
  }

  void _showContactDetails(ContactData contact) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(contact.name),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Phone: ${contact.phone}'),
              Row(
                children: [
                  Checkbox(
                      value: contact.videoSent,
                      onChanged: (_) => _toggleVideoSent(contact)),
                  const Text('Video Sent'),
                ],
              ),
              Row(
                children: [
                  Checkbox(
                      value: contact.reg175Paid,
                      onChanged: (_) => _toggleReg175Paid(contact)),
                  const Text('175 Reg Paid'),
                ],
              ),
              Row(
                children: [
                  Checkbox(
                      value: contact.minBilling1500,
                      onChanged: (_) => _toggleMinBilling1500(contact)),
                  const Text('Min Billing 1500'),
                ],
              ),
              Row(
                children: [
                  Checkbox(
                      value: contact.enrol7450Paid,
                      onChanged: (_) => _toggleEnrol7450Paid(contact)),
                  const Text('Enrol 7450 Paid'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
        );
      },
    );
  }

  Future<void> exportToCSV() async {
    List<List<dynamic>> rows = [];

    rows.add([
      "Name",
      "Phone",
      "Status",
      "Video Sent",
      "175 Reg Paid",
      "Min Billing 1500",
      "Enrol 7450 Paid"
    ]);

    for (var contact in contacts) {
      rows.add([
        contact.name,
        contact.phone,
        contact.status.toString().split('.').last,
        contact.videoSent ? 'Yes' : 'No',
        contact.reg175Paid ? 'Yes' : 'No',
        contact.minBilling1500 ? 'Yes' : 'No',
        contact.enrol7450Paid ? 'Yes' : 'No',
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/contacts_export.csv';
    final file = File(path);
    await file.writeAsString(csv);

    Share.shareFiles([path], text: 'Exported Contacts CSV');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contact Caller'),
        actions: [
          IconButton(
              onPressed: () async {
                final searchResult = await showSearch(
                  context: context,
                  delegate: ContactSearchDelegate(contacts),
                );
              },
              icon: const Icon(Icons.search)),
          IconButton(
              onPressed: () async {
                await loadContactsFromDevice();
              },
              icon: const Icon(Icons.download)),
          IconButton(
              onPressed: () async {
                await exportToCSV();
              },
              icon: const Icon(Icons.upload_file)),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        itemCount: filteredContacts.length,
        itemBuilder: (context, index) {
          final contact = filteredContacts[index];
          return Card(
            child: ListTile(
              title: Text(contact.name),
              subtitle: Text(contact.phone),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                      onPressed: () => makePhoneCall(contact.phone),
                      icon: const Icon(Icons.call, color: Colors.green)),
                  IconButton(
                      onPressed: () => sendSms(contact.phone),
                      icon: const Icon(Icons.sms, color: Colors.blue)),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'Details') {
                        _showContactDetails(contact);
                      }
                      if (value == 'Set Called') {
                        _toggleStatus(contact, CallStatus.lifted);
                      }
                      if (value == 'Set Not Called') {
                        _toggleStatus(contact, CallStatus.notCalled);
                      }
                      if (value == 'Set Not Lifted') {
                        _toggleStatus(contact, CallStatus.notLifted);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'Details',
                        child: Text('Details'),
                      ),
                      const PopupMenuItem(
                        value: 'Set Called',
                        child: Text('Set Called'),
                      ),
                      const PopupMenuItem(
                        value: 'Set Not Called',
                        child: Text('Set Not Called'),
                      ),
                      const PopupMenuItem(
                        value: 'Set Not Lifted',
                        child: Text('Set Not Lifted'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Colors.blue),
              child: Text('Filters', style: TextStyle(color: Colors.white, fontSize: 24)),
            ),
            CheckboxListTile(
              title: const Text('Show Only Called'),
              value: showOnlyCalled,
              onChanged: (value) {
                setState(() {
                  showOnlyCalled = value ?? false;
                  if (showOnlyCalled) {
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Not Called'),
              value: showOnlyNotCalled,
              onChanged: (value) {
                setState(() {
                  showOnlyNotCalled = value ?? false;
                  if (showOnlyNotCalled) {
                    showOnlyCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Lifted'),
              value: showOnlyLifted,
              onChanged: (value) {
                setState(() {
                  showOnlyLifted = value ?? false;
                  if (showOnlyLifted) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Not Lifted'),
              value: showOnlyNotLifted,
              onChanged: (value) {
                setState(() {
                  showOnlyNotLifted = value ?? false;
                  if (showOnlyNotLifted) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Video Sent'),
              value: showOnlyVideoSent,
              onChanged: (value) {
                setState(() {
                  showOnlyVideoSent = value ?? false;
                  if (showOnlyVideoSent) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only 175 Reg Paid'),
              value: showOnlyReg175Paid,
              onChanged: (value) {
                setState(() {
                  showOnlyReg175Paid = value ?? false;
                  if (showOnlyReg175Paid) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyMinBilling1500 = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Min Billing 1500'),
              value: showOnlyMinBilling1500,
              onChanged: (value) {
                setState(() {
                  showOnlyMinBilling1500 = value ?? false;
                  if (showOnlyMinBilling1500) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyEnrol7450Paid = false;
                  }
                });
              },
            ),
            CheckboxListTile(
              title: const Text('Show Only Enrol 7450 Paid'),
              value: showOnlyEnrol7450Paid,
              onChanged: (value) {
                setState(() {
                  showOnlyEnrol7450Paid = value ?? false;
                  if (showOnlyEnrol7450Paid) {
                    showOnlyCalled = false;
                    showOnlyNotCalled = false;
                    showOnlyLifted = false;
                    showOnlyNotLifted = false;
                    showOnlyVideoSent = false;
                    showOnlyReg175Paid = false;
                    showOnlyMinBilling1500 = false;
                  }
                });
              },
            ),
          ],
        ),
      ),
    );
  }
}
