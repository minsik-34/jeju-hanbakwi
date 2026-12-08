# 앱 스토어 배포 안내 (Flutter)

`app/` 을 Google Play 와 App Store 에 올리는 순서입니다. 수업 프로젝트에서는 **4번(내부 테스트)까지**를 목표로 합니다.
비용 · 정책은 자주 바뀝니다. 올리기 전에 각 스토어 콘솔의 안내를 다시 확인하세요. (이 문서 기준일 2026-12-04)

## 1. 한눈에 비교

| | Google Play | App Store (iOS) |
|---|---|---|
| 개발자 계정 | Play Console, **25달러 한 번** | Apple Developer Program, **1년 99달러**(매년) |
| 필요한 컴퓨터 | Windows 로 충분 | **Mac + Xcode 필수** (iOS 빌드 · 업로드) |
| 올리는 파일 | `.aab`(Android App Bundle) | `.ipa` (Xcode 또는 Transporter 로 업로드) |
| 서명 | 업로드 키로 서명 → Google 이 배포 키로 다시 서명(Play App Signing) | Apple 인증서 · 프로비저닝 프로필 (Xcode 자동 관리) |
| 새 개인 계정 조건 | 프로덕션 공개 전 **비공개 테스트 12명 이상 · 14일 연속** | 없음. 대신 모든 빌드가 **사람 심사** |
| 심사 | 보통 몇 시간 ~ 며칠 | 보통 1~2일, 거절 사유를 고쳐 다시 제출 |
| 본인 확인 | 신분증 · 연락처 확인(조직은 D-U-N-S 번호) | Apple 계정 2단계 인증, 조직은 D-U-N-S 번호 |

## 2. 두 스토어 공통 준비물

| 준비물 | 이 프로젝트 상태 |
|---|---|
| 개인정보 처리방침 **공개 URL** | ✅ <https://my-jeju-web.vercel.app/privacy> |
| 앱 이름 · 짧은 설명 · 긴 설명 | `lib/brand.dart` 문구를 다듬어 씀 |
| 아이콘 512×512(Play) · 1024×1024(Apple), 스크린샷(휴대폰 2장 이상) | ⏳ |
| 연령 등급 설문 | 술 정보가 있으므로 **성인 대상** 으로 답함. 앱 안에 만 19세 안내가 있어야 함 |
| 데이터 수집 신고 (Play "데이터 보안" / Apple "개인정보 라벨") | 아래 3번 표 그대로 |
| 서버 주소 | 배포 서버(`https://my-jeju-api.vercel.app`)가 자료까지 동작해야 함 — ⏳ Vercel 환경 변수 |

## 3. 데이터 수집 신고에 적을 내용

[처리방침](privacy-policy.md)과 맞춰 적습니다.

| 항목 | 수집 | 목적 | 공유(제3자) |
|---|---|---|---|
| 이메일 · 이름 · 사용자 ID | 예 (Google 로그인) | 계정 관리 · 앱 기능 | 아니요 (처리 위탁만) |
| 앱 활동(상담 횟수) | 예 | 앱 기능 | 아니요 |
| 상담 내용 | 전송만, 저장 안 함 | 앱 기능 (Gemini 답변) | 처리 위탁 |
| 위치 · 연락처 · 사진 | 아니요 | — | — |
| 전송 암호화 | 예 (HTTPS) | | |

## 4. Google Play — 순서

### 4-1. 업로드 키 만들기 (처음 한 번)

Android Studio 에 들어 있는 `keytool` 을 씁니다. **키 파일은 저장소 밖**에 둡니다.

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore C:\keys\jeju-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

비밀번호를 묻습니다. 비밀번호와 `.jks` 파일을 잃으면 Play Console 에서 업로드 키 재설정을 요청해야 하므로 안전한 곳에 따로 보관합니다.

### 4-2. key.properties 만들기

`app/android/key.properties.example` 을 `app/android/key.properties` 로 복사하고 값을 채웁니다.

```properties
storePassword=(4-1에서 정한 비밀번호)
keyPassword=(4-1에서 정한 비밀번호)
keyAlias=upload
storeFile=C:/keys/jeju-upload.jks
```

- `key.properties`, `*.jks` 는 `app/android/.gitignore` 에 있어 git 에 올라가지 않습니다. 커밋 전에 `git status` 로 한 번 더 확인합니다.
- 파일이 없으면 연습용 release APK(`flutter run --release`, `flutter build apk --release`)는 디버그 키로 서명합니다. 스토어용 `flutter build appbundle` 은 디버그 키로 만들지 않고 빌드를 멈춥니다(`app/android/app/build.gradle.kts`). **디버그 키로 만든 파일은 Play 에 올릴 수 없습니다.**

### 4-3. 버전 올리고 빌드

`app/pubspec.yaml` 의 `version: 1.0.0+1` 에서 `+` 뒤 숫자(versionCode)는 올릴 때마다 1씩 키웁니다.

```powershell
cd app
flutter build appbundle --release --dart-define-from-file=env.json
```

결과: `app/build/app/outputs/bundle/release/app-release.aab`

- `env.json` 의 `API_URL` 은 배포 서버(`https://my-jeju-api.vercel.app`)로 바꿉니다. `10.0.2.2` 는 에뮬레이터 전용입니다.
- 앱 ID 는 `com.goldmagnet.jeju_hanbakwi` 입니다. **한 번 올리면 바꿀 수 없으니** 바꾸려면 첫 업로드 전에 바꿉니다.
- 대상 API 수준(targetSdk)은 Flutter 가 정합니다. Play 는 매년 요구 수준을 올리므로 오래된 Flutter 면 `flutter upgrade` 뒤 다시 빌드합니다.

### 4-4. Play Console 에서

1. <https://play.google.com/console> 가입 → 25달러 결제 → 본인 확인.
2. **앱 만들기** → 이름 "제주 한 모금", 앱 · 무료 선택.
3. **앱 콘텐츠**: 개인정보 처리방침 URL, 데이터 보안(3번 표), 콘텐츠 등급 설문, 타깃 연령(성인), 광고 없음.
4. **테스트 → 내부 테스트** 트랙에 `.aab` 업로드 → 테스터 이메일 추가 → 링크로 설치해 확인. *(수업 목표는 여기까지)*
5. 2023-11-13 이후 만든 **개인 계정**은 **비공개 테스트에 12명 이상이 14일 연속** 참여해야 프로덕션 신청 버튼이 열립니다.
6. 프로덕션 출시 → 심사 → 공개.

## 5. App Store — 순서 (Mac 이 있을 때)

1. <https://developer.apple.com/programs/> 가입(1년 99달러).
2. Mac 에서 `cd app` → `flutter build ios --release --dart-define-from-file=env.json` → `open ios/Runner.xcworkspace`.
3. Xcode > Runner > Signing & Capabilities 에서 팀 선택, Bundle ID(`com.goldmagnet.jejuHanbakwi` 처럼 고유하게) 정하기.
4. <https://appstoreconnect.apple.com> 에서 앱 등록 → 개인정보 라벨(3번 표) · 처리방침 URL · 연령 등급(술 → 높은 등급).
5. Xcode > Product > Archive → Distribute App → App Store Connect 업로드 → **TestFlight** 로 시험 설치.
6. 심사 제출. 자주 거절되는 이유:
   - Google 로그인만 있음 → **Apple 로그인** 또는 그와 같은 수준의 개인정보 보호 로그인을 함께 제공해야 할 수 있음
   - 심사자가 쓸 **테스트 계정**이나 로그인 없이 쓰는 방법을 적지 않음

## 6. 하면 안 되는 것

- `key.properties`, `.jks`, `env.json`, `api/.env` 를 커밋하거나 메신저 · 문서에 붙여 넣기
- 앱(`env.json`)에 Supabase 서버 비밀 키나 Gemini 키 넣기 — 앱에는 공개 키만 넣습니다. 앱 파일은 누구나 풀어 볼 수 있습니다.
- 디버그 키로 만든 파일을 배포용으로 쓰기

## 7. 이 저장소에서 확인한 것

| 확인 | 결과 |
|---|---|
| 키 없이 `flutter build appbundle --release` | ✅ (2026-12-08 바꿈) "key.properties 가 없어…" 안내와 함께 빌드가 멈춤. 키 없이 `flutter build apk --release` 는 디버그 키로 만들어짐 |
| 임시 업로드 키 + `key.properties` 로 빌드 | ✅ 그 키(CN=test)로 서명됨을 `keytool -printcert` 로 확인 → 임시 키는 삭제 |
| `key.properties` 가 git 에 안 잡힘 | ✅ `git status` 에 나오지 않음 |
| 실제 Play Console 업로드 · 심사 | ⏳ 개발자 계정(25달러)이 없어 안 함 |
| iOS 빌드 | ⏳ Mac 이 없어 안 함 |
