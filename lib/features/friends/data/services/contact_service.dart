import 'package:flutter_contacts/flutter_contacts.dart';

class ContactService {
  Future<List<Map<String, dynamic>>> getPhoneContacts() async {
    final permission = await FlutterContacts.requestPermission(
      readonly: true,
    );

    if (!permission) {
      throw Exception('اجازه دسترسی به مخاطبین داده نشد');
    }

    final contacts = await FlutterContacts.getContacts(
      withProperties: true,
      withPhoto: false,
    );

    final results = <Map<String, dynamic>>[];

    for (final contact in contacts) {
      final numbers = contact.phones
          .map((phone) => phone.number.trim())
          .where((number) => number.isNotEmpty)
          .toSet()
          .toList();

      if (numbers.isEmpty) continue;

      results.add({
        'id': contact.id,
        'name': contact.displayName,
        'phoneNumbers': numbers,
      });
    }

    return results;
  }
}
