# Firebase 인증 설정 가이드

Firebase 인증이 성공적으로 연동되었습니다. Google 로그인을 사용하려면 추가 설정이 필요합니다.

## ✅ 완료된 작업

1. ✅ Firebase Core 초기화 (`main.dart`)
2. ✅ Firebase Auth 패키지 추가
3. ✅ Google Sign In 패키지 추가
4. ✅ 이메일/비밀번호 로그인 구현
5. ✅ Google 로그인 구현
6. ✅ 에러 처리 및 사용자 친화적 메시지

## 📱 플랫폼별 추가 설정

### Android 설정

#### 1. SHA-1 인증서 지문 등록

Google 로그인을 사용하려면 Firebase Console에 SHA-1 인증서 지문을 등록해야 합니다.

**디버그 키스토어 SHA-1 가져오기:**
```bash
# Windows
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android

# macOS/Linux
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

**출력 예시:**
```
SHA1: XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX:XX
```

#### 2. Firebase Console에서 SHA-1 등록

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 선택 → 프로젝트 설정
3. "내 앱" 섹션에서 Android 앱 선택
4. "SHA 인증서 지문" 섹션에 SHA-1 값 추가

#### 3. `android/app/build.gradle` 확인

최소 SDK 버전이 21 이상인지 확인:
```gradle
android {
    defaultConfig {
        minSdkVersion 21  // Google Sign In 최소 요구사항
    }
}
```

### iOS 설정

#### 1. `ios/Runner/Info.plist` 설정

Google 로그인을 위한 URL Scheme 추가:

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>com.googleusercontent.apps.YOUR_CLIENT_ID</string>
        </array>
    </dict>
</array>
```

**YOUR_CLIENT_ID 찾는 방법:**
1. Firebase Console → 프로젝트 설정
2. iOS 앱 선택
3. "GoogleService-Info.plist" 다운로드
4. `REVERSED_CLIENT_ID` 값을 URL Scheme으로 사용

#### 2. `ios/Runner.xcodeproj` 설정

1. Xcode에서 프로젝트 열기
2. Runner → Signing & Capabilities
3. Team 선택 및 Bundle Identifier 확인

### Web 설정

Web에서 Google 로그인을 사용하려면 Firebase Console에서 승인된 JavaScript 원본을 추가해야 합니다.

1. Firebase Console → Authentication → Settings
2. "승인된 도메인" 섹션에 도메인 추가

## 🧪 테스트 방법

### 이메일/비밀번호 로그인

1. Firebase Console → Authentication → Users
2. "사용자 추가" 버튼 클릭
3. 이메일과 비밀번호 입력하여 테스트 계정 생성
4. 앱에서 해당 계정으로 로그인 테스트

### Google 로그인

1. 앱 실행
2. "Google로 로그인" 버튼 클릭
3. Google 계정 선택
4. 권한 승인

## ⚠️ 주의사항

1. **SHA-1 등록 필수**: Android에서 Google 로그인을 사용하려면 반드시 SHA-1을 등록해야 합니다.
2. **릴리즈 빌드**: 프로덕션 빌드 시 릴리즈 키스토어의 SHA-1도 등록해야 합니다.
3. **에러 처리**: 네트워크 오류, 취소 등 다양한 상황에 대한 에러 처리가 구현되어 있습니다.

## 📝 다음 단계

1. Firestore에 사용자 프로필 저장 (선택한 지점 정보 등)
2. 인증 상태 관리 (로그인 유지)
3. 회원가입 화면 구현
4. 비밀번호 재설정 기능 구현

## 🔗 참고 자료

- [Firebase Auth 문서](https://firebase.google.com/docs/auth)
- [Google Sign In 플러그인](https://pub.dev/packages/google_sign_in)
- [FlutterFire 문서](https://firebase.flutter.dev/)

