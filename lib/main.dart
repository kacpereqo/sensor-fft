import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:fftea/fftea.dart';

void main() => runApp(const MyApp());

const int fftSize = 128;
final fft = FFT(fftSize);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      home: const MyHomePage(title: 'Sensor FFT (Hz)'),
    );
  }
}

class FreqData {
  final double hz;
  final double magnitude;
  FreqData(this.hz, this.magnitude);
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;
  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final List<double> _rawBuffer = [];
  List<FreqData> _chartData = [];

  StreamSubscription<AccelerometerEvent>? _subscription;

  DateTime? _lastTimestamp;
  double _samplingRate = 0.0;
  int _skipCounter = 0;
  final hannWindow = Window.hanning(fftSize);

  @override
  void initState() {
    super.initState();
    _subscription =
        accelerometerEventStream(
          samplingPeriod: SensorInterval.fastestInterval,
        ).listen((AccelerometerEvent event) {
          _processSensorData(event.x);
        });
  }

  void _processSensorData(double xVal) {
    final now = DateTime.now();
    if (_lastTimestamp != null) {
      double diff = now.difference(_lastTimestamp!).inMicroseconds / 1000000.0;
      if (diff > 0) {
        double instantFs = 1.0 / diff;
        _samplingRate = (_samplingRate == 0)
            ? instantFs
            : (_samplingRate * 0.98) + (instantFs * 0.02);
      }
    }
    _lastTimestamp = now;

    _rawBuffer.add(xVal);
    if (_rawBuffer.length > fftSize) _rawBuffer.removeAt(0);

    _skipCounter++;
    // Update UI every 3rd sample for performance
    if (_rawBuffer.length == fftSize && _skipCounter >= 3) {
      _skipCounter = 0;
      final magnitudes = _runFFT(_rawBuffer);

      // 4. Map Bins to Hz
      final List<FreqData> newPoints = [];
      for (int i = 0; i < magnitudes.length; i++) {
        double hz = (i * _samplingRate) / fftSize;
        newPoints.add(FreqData(hz, magnitudes[i]));
      }

      setState(() {
        _chartData = newPoints;
      });
    }
  }

  List<double> _runFFT(List<double> data) {
    double mean = data.reduce((a, b) => a + b) / data.length;
    List<double> windowedData = List.generate(fftSize, (i) {
      return (data[i] - mean) * hannWindow[i];
    });
    final freq = fft.realFft(windowedData);
    return freq.magnitudes().take(fftSize ~/ 2).toList();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.title} (${_samplingRate.toStringAsFixed(1)} Hz)"),
      ),
      body: SfCartesianChart(
        primaryYAxis: const NumericAxis(
          minimum: 0,
          maximum: 15,
          title: AxisTitle(text: "Magnitude"),
        ),
        primaryXAxis: const LogarithmicAxis(
          title: AxisTitle(text: "Frequency (Hz)"),
          labelFormat: '{value}Hz',
          minimum: 1,
          maximum: 10000,
        ),
        series: <LineSeries<FreqData, double>>[
          LineSeries<FreqData, double>(
            dataSource: _chartData,
            xValueMapper: (FreqData data, _) => data.hz,
            yValueMapper: (FreqData data, _) => data.magnitude,
            animationDuration: 0,
            color: Colors.deepPurple,
          ),
        ],
      ),
    );
  }
}
