// Map pin picker (TASK-MOB-003 AC2): OSM tiles via flutter_map, owner taps
// to drop the pin — no geocoding service involved (§6.2).
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapPinResult {
  const MapPinResult(this.lat, this.lng);

  final double lat;
  final double lng;
}

class MapPinPickerScreen extends StatefulWidget {
  const MapPinPickerScreen({super.key, this.initialLat, this.initialLng});

  final double? initialLat;
  final double? initialLng;

  @override
  State<MapPinPickerScreen> createState() => _MapPinPickerScreenState();
}

class _MapPinPickerScreenState extends State<MapPinPickerScreen> {
  static const _fallback = LatLng(-6.2, 106.8166266); // Depok-ish default

  LatLng? _pin;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLng != null) {
      _pin = LatLng(widget.initialLat!, widget.initialLng!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.pickPinTitle)),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _pin ?? _fallback,
              initialZoom: 15,
              onTap: (_, latLng) => setState(() => _pin = latLng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'id.lokalaku.app',
              ),
              if (_pin != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pin!,
                      width: 40,
                      height: 40,
                      child: const Icon(Icons.place, size: 40, color: Colors.red),
                    ),
                  ],
                ),
            ],
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: FilledButton.icon(
              onPressed: _pin == null
                  ? null
                  : () => Navigator.of(context).pop(
                      MapPinResult(_pin!.latitude, _pin!.longitude)),
              icon: const Icon(Icons.check),
              label: Text(AppLocalizations.of(context)!.confirmPin),
            ),
          ),
        ],
      ),
    );
  }
}
