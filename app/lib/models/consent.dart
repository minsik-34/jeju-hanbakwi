/// 개인정보 수집 · 이용 동의 상태 (GET /me/consent).
/// 버전은 서버가 정합니다. 동의서가 바뀌면 서버 버전이 올라가 agreed 가 false 가 됩니다.
class ConsentStatus {
  const ConsentStatus({
    required this.version,
    required this.agreed,
    this.agreedAt,
  });

  final String version;
  final bool agreed;
  final String? agreedAt;

  factory ConsentStatus.fromJson(Map<String, dynamic> json) => ConsentStatus(
    version: json['version'] as String,
    agreed: json['agreed'] as bool,
    agreedAt: json['agreed_at'] as String?,
  );
}
