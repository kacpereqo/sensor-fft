import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      home: const MyHomePage(title: 'Sensor Realtime Chart'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final List<SensorData> _accelerometerData = [];
  ChartSeriesController? _chartSeriesController;
  StreamSubscription<AccelerometerEvent>? _subscription;
  int _counter = 0;

  @override
  void initState() {
    super.initState();

    _subscription =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.fastestInterval,
        ).listen((AccelerometerEvent event) {
          _updateData(event.x);
        });
  }

  void _updateData(double xVal) {
    _counter++;
    final newData = SensorData(_counter, xVal);

    _accelerometerData.add(newData);

    if (_accelerometerData.length > 100) {
      _accelerometerData.removeAt(0);

      if (_chartSeriesController != null) {
        _chartSeriesController?.updateDataSource(
          addedDataIndex: _accelerometerData.length - 1,
          removedDataIndex: 0,
        );
      } else {
        _chartSeriesController?.updateDataSource(
          addedDataIndex: _accelerometerData.length - 1,
        );
      }
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SfCartesianChart(
        primaryXAxis: const NumericAxis(isVisible: false),
        series: <LineSeries<SensorData, int>>[
          LineSeries<SensorData, int>(
            onRendererCreated: (ChartSeriesController controller) {
              _chartSeriesController = controller;
            },
            dataSource: _accelerometerData,
            xValueMapper: (SensorData data, _) => data.time,
            yValueMapper: (SensorData data, _) => data.value,
            animationDuration: 0,
          ),
        ],
      ),
    );
  }
}

class SensorData {
  final int time;
  final double value;
  SensorData(this.time, this.value);
}
