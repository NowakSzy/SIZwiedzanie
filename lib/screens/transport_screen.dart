import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class TransportScreen extends StatefulWidget {
  const TransportScreen({super.key});

  @override
  State<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends State<TransportScreen> {
  final TextEditingController _destinationController = TextEditingController();

  Future<void> _launchApp(String schemeUrl, String fallbackWebUrl) async {
    final Uri uri = Uri.parse(schemeUrl);
    
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(Uri.parse(fallbackWebUrl), mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Nie udało się otworzyć aplikacji: $e')),
      );
    }
  }

 void _openUber() {
    String url = "uber://?action=setPickup&pickup=my_location"; 
    _launchApp(url, "https://m.uber.com/ul");
  }

  void _openBolt() {
    String url = "bolt://"; 
    _launchApp(url, "https://bolt.eu/");
  }

  void _openPublicTransport() {
    String query = _destinationController.text.trim();
    String url = "https://www.google.com/maps/dir/?api=1&destination=$query&travelmode=transit";
    
    if (query.isEmpty) {
      url = "https://maps.google.com/";
    }
    
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Transport & Dojazd"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDestinationInput(),
            
            const SizedBox(height: 20),
            
            _buildSectionHeader("Szybki Przejazd (Ride-hailing)"),
            _buildExpandableCard(
              title: "Uber",
              subtitle: "Zamów przejazd",
              color: Colors.black,
              icon: Icons.local_taxi,
              content: _buildAppAction(
                "Otwórz Uber", 
                "Średni czas oczekiwania: ~4 min", 
                Colors.black, 
                _openUber
              ),
            ),
            _buildExpandableCard(
              title: "Bolt",
              subtitle: "Często tańsza alternatywa",
              color: Colors.green, 
              icon: Icons.electric_bolt,
              content: _buildAppAction(
                "Otwórz Bolt", 
                "Popularny w Europie", 
                Colors.green, 
                _openBolt
              ),
            ),
             _buildExpandableCard(
              title: "Grab",
              subtitle: "Niezbędny w Azji",
              color: Colors.green.shade800,
              icon: Icons.local_taxi_outlined,
              content: _buildAppAction(
                "Otwórz Grab", 
                "SuperApp: Taxi, Jedzenie i więcej", 
                Colors.green.shade800, 
                () => _launchApp("grab://", "https://www.grab.com/"),
              ),
            ),

            const SizedBox(height: 20),

            _buildSectionHeader("Komunikacja Publiczna"),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.directions_bus, color: Colors.blue),
                ),
                title: const Text("Sprawdź dojazd autobusem"),
                subtitle: const Text("Rozkłady jazdy Google Transit"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: _openPublicTransport,
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  Widget _buildDestinationInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _destinationController,
        decoration: const InputDecoration(
          icon: Icon(Icons.search, color: Colors.grey),
          hintText: "Dokąd chcesz jechać?",
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildExpandableCard({
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required Widget content,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        childrenPadding: const EdgeInsets.all(16),
        children: [content],
      ),
    );
  }

  Widget _buildAppAction(String btnText, String infoText, Color btnColor, VoidCallback onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(infoText, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: onTap,
          icon: const Icon(Icons.open_in_new, color: Colors.white, size: 18),
          label: Text(btnText, style: const TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(
            backgroundColor: btnColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ],
    );
  }
}