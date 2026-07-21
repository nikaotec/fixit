import 'dart:async';
import 'dart:convert';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:geolocator/geolocator.dart';

class MQTTLocationService {
  MqttClient? _client;
  String? _currentOrderId;
  Timer? _locationTimer;
  bool _isTracking = false;

  static const String _brokerHost = 'broker.hivemq.com';
  static const int _brokerPort = 1883;
  static const Duration _locationInterval = Duration(seconds: 30);

  bool get isTracking => _isTracking;
  String? get currentOrderId => _currentOrderId;

  Future<bool> startTracking(String orderId) async {
    if (_isTracking) {
      await stopTracking();
    }

    try {
      _client = MqttClient(
        _brokerHost,
        'fixit_tech_${orderId}_${DateTime.now().millisecondsSinceEpoch}',
      );

      _client!.port = _brokerPort;
      _client!.keepAlivePeriod = 20;
      _client!.onDisconnected = () {
        _isTracking = false;
      };

      final connMessage = MqttConnectMessage()
          .withClientIdentifier('fixit_tech_$orderId')
          .withWillTopic('fixit/orders/$orderId/status')
          .withWillMessage('{"status": "offline"}')
          .startClean();
      _client!.connectionMessage = connMessage;

      final conn = await _client!.connect();

      if (conn == null || conn.state != MqttConnectionState.connected) {
        return false;
      }

      _currentOrderId = orderId;
      _isTracking = true;

      _startLocationUpdates();

      return true;
    } catch (e) {
      return false;
    }
  }

  void _startLocationUpdates() {
    _locationTimer = Timer.periodic(_locationInterval, (_) async {
      if (!_isTracking || _currentOrderId == null) return;

      try {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );

        await publishLocation(
          position.latitude,
          position.longitude,
          0,
        );
      } catch (_) {
      }
    });
  }

  bool get _isConnected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<void> publishLocation(
    double lat,
    double lng,
    int etaMinutes,
  ) async {
    if (!_isConnected || _currentOrderId == null) {
      return;
    }

    try {
      final payload = {
        'lat': lat,
        'lng': lng,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'eta': etaMinutes,
        'orderId': _currentOrderId,
        'status': 'en_route',
      };

      final topic = 'fixit/orders/$_currentOrderId/location';
      final builder = MqttClientPayloadBuilder();
      builder.addString(jsonEncode(payload));

      final payloadBytes = builder.payload;
      if (payloadBytes != null) {
        _client!.publishMessage(topic, MqttQos.atLeastOnce, payloadBytes);
      }
    } catch (_) {
    }
  }

  Future<void> publishStatusUpdate(String status, {String? message}) async {
    if (!_isConnected || _currentOrderId == null) {
      return;
    }

    try {
      final payload = {
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'orderId': _currentOrderId,
        'status': status,
        if (message != null) 'message': message,
      };

      final topic = 'fixit/orders/$_currentOrderId/status';
      final builder = MqttClientPayloadBuilder();
      builder.addString(jsonEncode(payload));

      final payloadBytes = builder.payload;
      if (payloadBytes != null) {
        _client!.publishMessage(topic, MqttQos.atLeastOnce, payloadBytes);
      }
    } catch (_) {
    }
  }

  Future<void> stopTracking() async {
    _isTracking = false;
    _locationTimer?.cancel();
    _locationTimer = null;

    if (_currentOrderId != null) {
      await publishStatusUpdate('completed');
    }

    try {
      if (_isConnected) {
        _client!.disconnect();
      }
    } catch (_) {
    }

    _client = null;
    _currentOrderId = null;
  }

  void dispose() {
    stopTracking();
  }
}