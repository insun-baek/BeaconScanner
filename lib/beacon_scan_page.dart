import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dchs_flutter_beacon/dchs_flutter_beacon.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';

class BeaconScanPage extends StatefulWidget {
  const BeaconScanPage({super.key});

  @override
  State<BeaconScanPage> createState() => BeaconScanPageState();
}

class BeaconScanPageState extends State<BeaconScanPage> {

  StreamSubscription<RangingResult>? sub;
  final newBeacons = <Beacon>[];
  String? place;

  @override
  void initState() {
    super.initState();
    initBeacon();
  }

  Future<void> initBeacon() async {
    //Permission request
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse,
    ].request();

    //Scan initialize
    await flutterBeacon.initializeScanning;

    final regions = [Region(identifier: 'all')];

    sub = flutterBeacon.ranging(regions).listen((result) {
      //list up only majutalk beacons
      final majutalkBeacons = result.beacons.where((b) => b.major == 3333).toList();

      if (!mounted) return;

      debugPrint(formatBeaconList(majutalkBeacons));

      //select the closest beacon
      final closest = getClosestBeacon(majutalkBeacons);

      //identify place
      final newPlace = closest == null
          ? null
          : (closest.minor == 1 ? 'Hospital'
          : closest.minor == 2 ? 'School'
          : null);

      if (newPlace != place) {
        setState(() {
          place = newPlace;
          newBeacons.clear();
          newBeacons.addAll(majutalkBeacons);
        });
      }
      if (closest != null) print(
          '현재 장소: $place (minor: ${closest.minor}, rssi: ${closest.rssi})');
    });
  }

  Beacon? getClosestBeacon(List<Beacon> list) {
    if (list.isEmpty) return null;
    list.sort((a, b) => b.rssi.compareTo(a.rssi));
    return list.first;
  }

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  String formatBeaconList(List<Beacon> list) {
    if (list.isEmpty) return '[비콘 없음]';
    final items = list.map((b) =>
    'UUID:${b.proximityUUID}, Major:${b.major}, Minor:${b.minor}, RSSI:${b
        .rssi}');
    return '현재 비콘 리스트 (${list.length}개):\n${items.join('\n')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(place ?? 'Beacon Scan'), // place가 null이면 'Beacon Scan'
      ),
      body: ListView.builder(
        itemCount: newBeacons.length,
        itemBuilder: (_, i) {
          final b = newBeacons[i];
          return ListTile(
            title: Text('${b.proximityUUID}'),
            subtitle: Text(
                'Major: ${b.major}, Minor: ${b.minor}, RSSI: ${b.rssi}'),
          );
        },
      ),
    );
  }
}

