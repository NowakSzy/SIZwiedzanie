import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/map_provider.dart';
import 'package:geolocator/geolocator.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const CameraPosition _initialPosition = CameraPosition(
    target: LatLng(52.2297, 21.0122),
    zoom: 12,
  );

  GoogleMapController? _mapController;

  @override
  Widget build(BuildContext context) {
    final mapProvider = Provider.of<MapProvider>(context);

    if (mapProvider.markers.isNotEmpty && _mapController != null) {
    }

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialPosition,
            markers: mapProvider.markers,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            mapToolbarEnabled: false,
            onMapCreated: (controller) {
              _mapController = controller;
            },
          ),
          SafeArea(
            child: Container(
              height: 50,
              margin: const EdgeInsets.only(top: 10),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _buildFilterChip(context, "Zwiedzanie", PlaceType.attraction, Icons.museum),
                  _buildFilterChip(context, "Jedzenie", PlaceType.food, Icons.restaurant),
                  _buildFilterChip(context, "Hotele", PlaceType.hotel, Icons.hotel),
                  _buildFilterChip(context, "Sklepy", PlaceType.shop, Icons.shopping_bag),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 4,
        onPressed: () async {
          if (_mapController == null) return;

          try {
            Position position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.high
            );

            _mapController!.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(
                  target: LatLng(position.latitude, position.longitude),
                  zoom: 16,
                ),
              ),
            );
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Nie udało się pobrać lokalizacji.")),
            );
          }
        },
        child: const Icon(Icons.my_location),
      ),
    );
  }

  Widget _buildFilterChip(BuildContext context, String label, PlaceType type, IconData icon) {
    final provider = Provider.of<MapProvider>(context);
    final isSelected = provider.isFilterActive(type);

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text(label),
        avatar: Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.black54),
        selected: isSelected,
        onSelected: (bool value) {
          provider.toggleFilter(type);
        },
        backgroundColor: Colors.white,
        selectedColor: Colors.teal,
        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
        elevation: 3,
        showCheckmark: false,
      ),
    );
  }
}