import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'dart:convert';

void main() {
  runApp(const SahaApp());
}

class SahaApp extends StatelessWidget {
  const SahaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SAHA Voice Khata',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF087E70),
        scaffoldBackgroundColor: const Color(0xFFF4F7F7),
      ),
      home: const Dashboard(),
    );
  }
}

class Entry {
  String customer, item, date;
  double amount;

  Entry(this.customer, this.item, this.amount, this.date);

  Map<String, dynamic> toJson() => {
    'customer': customer,
    'item': item,
    'amount': amount,
    'date': date,
  };

  factory Entry.fromJson(Map<String, dynamic> j) =>
      Entry(j['customer'], j['item'], 
      (j['amount'] as num).toDouble(), j['date']);
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final speech = SpeechToText();
  final customer = TextEditingController();
  final item = TextEditingController();
  final amount = TextEditingController();

  List<Entry> entries = [];
  bool listening = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final p = await SharedPreferences.getInstance();
    final data = p.getString('saha_entries');
    if (data != null) {
      setState(() {
        entries = (jsonDecode(data) as List)
            .map((e) => Entry.fromJson(e)).toList();
      });
    }
  }

  Future<void> saveData() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('saha_entries',
        jsonEncode(entries.map((e) => e.toJson()).toList()));
  }

  double get total =>
      entries.fold(0, (sum, e) => sum + e.amount);

  Future<void> startVoice() async {
    bool available = await speech.initialize();
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Voice recognition unavailable')),
        );
      }
      return;
    }

    setState(() => listening = true);
    speech.listen(
      onResult: (result) {
        item.text = result.recognizedWords;
        final numbers = RegExp(r'\d+(?:\.\d+)?')
            .allMatches(result.recognizedWords);
        if (numbers.isNotEmpty) {
          amount.text = numbers.last.group(0)!;
        }
        setState(() {});
      },
    );
  }

  void stopVoice() {
    speech.stop();
    setState(() => listening = false);
  }

  Future<void> addEntry() async {
    final a = double.tryParse(amount.text.trim());
    if (customer.text.trim().isEmpty ||
        item.text.trim().isEmpty || a == null || a <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter customer, item and amount')),
      );
      return;
    }

    setState(() {
      entries.insert(0, Entry(
        customer.text.trim(),
        item.text.trim(),
        a,
        DateTime.now().toString().substring(0, 10),
      ));
    });

    await saveData();
    customer.clear();
    item.clear();
    amount.clear();

    if (mounted) Navigator.pop(context);
  }

  void showAddEntry() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: StatefulBuilder(
          builder: (context, refresh) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('New Customer Entry',
                style: TextStyle(fontSize: 22,
                  fontWeight: FontWeight.bold)),
              const SizedBox(height: 18),
              TextField(
                controller: customer,
                decoration: const InputDecoration(
                  labelText: 'Customer Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: item,
                decoration: const InputDecoration(
                  labelText: 'Item / Details',
                  prefixIcon: Icon(Icons.inventory_2),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Amount (PKR)',
                  prefixIcon: Icon(Icons.currency_exchange),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () async {
                  if (!listening) {
                    await startVoice();
                  } else {
                    stopVoice();
                  }
                  refresh(() {});
                },
                icon: Icon(listening ? Icons.stop : Icons.mic),
                label: Text(listening
                    ? 'Stop Listening' : 'Speak Item / Amount'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: addEntry,
                child: const Text('SAVE CUSTOMER ENTRY'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    speech.stop();
    customer.dispose();
    item.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF087E70),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SAHA', style: TextStyle(
              fontWeight: FontWeight.bold, fontSize: 22)),
            Text('VOICE KHATA',
              style: TextStyle(fontSize: 11, letterSpacing: 2)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Business Overview',
            style: TextStyle(fontSize: 23,
              fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF087E70), Color(0xFF13AA91)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TOTAL ENTRIES VALUE',
                  style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 10),
                Text('Rs. ${total.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white, fontSize: 32,
                    fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Text('${entries.length} customer entries',
                  style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _statCard(
                'Customers',
                entries.map((e) => e.customer).toSet().length.toString(),
                Icons.people_alt_outlined)),
              const SizedBox(width: 12),
              Expanded(child: _statCard(
                'Today',
                entries.where((e) =>
                  e.date == DateTime.now().toString().substring(0, 10))
                  .length.toString(),
                Icons.today_outlined)),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: showAddEntry,
              icon: const Icon(Icons.add),
              label: const Text('NEW CUSTOMER ENTRY',
                style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 26),
          const Text('Recent Entries',
            style: TextStyle(fontSize: 20,
              fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          if (entries.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_outlined,
                      size: 42, color: Colors.grey),
                    SizedBox(height: 10),
                    Text('No entries yet'),
                    Text('Tap New Customer Entry to begin',
                      style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ...entries.map((e) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFDDF3ED),
                child: Text(e.customer.isNotEmpty
                    ? e.customer[0].toUpperCase() : '?',
                  style: const TextStyle(
                    color: Color(0xFF087E70))),
              ),
              title: Text(e.customer,
                style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${e.item}\n${e.date}'),
              isThreeLine: true,
              trailing: Text(
                'Rs. ${e.amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Color(0xFF087E70),
                  fontWeight: FontWeight.bold),
              ),
            ),
          )),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: showAddEntry,
        child: const Icon(Icons.mic),
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF087E70)),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(
              fontSize: 25, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
