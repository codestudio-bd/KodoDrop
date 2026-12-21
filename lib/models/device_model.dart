class DeviceModel {
  final String name;
  final String address;
  final int port;
  final String platform;

  const DeviceModel({
    required this.name,
    required this.address,
    this.port = 4040,
    this.platform = 'Unknown',
  });
}
