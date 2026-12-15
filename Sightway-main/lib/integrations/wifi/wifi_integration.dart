abstract class WifiIntegration {
  bool get isConnected;
  Stream<List<int>> get receivedData;
  Future<bool> connect();
  Future<void> disconnect();
}