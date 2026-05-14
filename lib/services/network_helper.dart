import 'dart:io';

class NetworkHelper {
  /// 핫스팟/로컬 네트워크 IP 주소 후보 목록 반환 (IPv4만).
  /// 호스트 폰이 핫스팟 켜면 보통 172.20.10.1 (iOS) 또는 192.168.x.x (Android)
  static Future<List<String>> getLocalIPs() async {
    final ips = <String>[];
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
        includeLinkLocal: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          ips.add(addr.address);
        }
      }
    } catch (_) {}
    return ips;
  }

  /// 가장 그럴듯한 핫스팟 IP 하나 선택 (휴리스틱)
  static Future<String?> guessHotspotIP() async {
    final ips = await getLocalIPs();
    // 흔한 핫스팟 대역 우선
    const priority = ['172.20.10.', '192.168.43.', '192.168.', '10.'];
    for (final prefix in priority) {
      for (final ip in ips) {
        if (ip.startsWith(prefix)) return ip;
      }
    }
    return ips.isNotEmpty ? ips.first : null;
  }
}
