import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

enum PlaceType { attraction, food, hotel, shop, other }

class MapLocation {
  final String name;
  final String description;
  final LatLng position;
  final PlaceType type;

  MapLocation({
    required this.name,
    required this.description,
    required this.position,
    required this.type,
  });
}

class MapProvider extends ChangeNotifier {
  List<MapLocation> _allLocations = [];
  
  final Set<PlaceType> _activeFilters = {
    PlaceType.attraction,
    PlaceType.food,
    PlaceType.hotel,
    PlaceType.shop,
    PlaceType.other
  };

  Set<Marker> get markers {
    return _allLocations
        .where((loc) => _activeFilters.contains(loc.type))
        .map((loc) => Marker(
              markerId: MarkerId(loc.name),
              position: loc.position,
              infoWindow: InfoWindow(title: loc.name, snippet: loc.description),
              icon: BitmapDescriptor.defaultMarkerWithHue(_getHueForType(loc.type)),
            ))
        .toSet();
  }

  void updateLocationsFromAI(List<MapLocation> newLocations) {
    _allLocations = newLocations;
    notifyListeners();
  }

  void toggleFilter(PlaceType type) {
    if (_activeFilters.contains(type)) {
      _activeFilters.remove(type);
    } else {
      _activeFilters.add(type);
    }
    notifyListeners();
  }

  bool isFilterActive(PlaceType type) => _activeFilters.contains(type);

  double _getHueForType(PlaceType type) {
    switch (type) {
      case PlaceType.attraction: return BitmapDescriptor.hueRed;
      case PlaceType.food: return BitmapDescriptor.hueOrange;
      case PlaceType.hotel: return BitmapDescriptor.hueBlue;
      case PlaceType.shop: return BitmapDescriptor.hueViolet;
      default: return BitmapDescriptor.hueGreen;
    }
  }
}