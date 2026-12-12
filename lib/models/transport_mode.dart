import 'package:flutter/material.dart';

enum TransportMode {
  flight('Flight', Icons.flight),
  train('Train', Icons.train),
  bus('Bus', Icons.directions_bus),
  car('Car', Icons.directions_car),
  bike('Bike', Icons.directions_bike),
  walk('Walk', Icons.directions_walk),
  ferry('Ferry', Icons.directions_boat),
  other('Other', Icons.route);

  const TransportMode(this.label, this.icon);
  final String label;
  final IconData icon;
}
