# Google Sign-In Web Client ID 설정 가이드

## 🔍 문제 상황

Web 플랫폼에서 Google 로그인을 사용할 때 **"ClientID not set"** 오류가 발생합니다.

## ✅ 해결 방법

Firebase Console에서 Web 앱의 **OAuth 2.0 Client ID**를 가져와서 설정해야 합니다.

---

## 📝 Client ID 찾는 방법

### 방법 1: Firebase Console에서 확인

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. **culcom-project** 프로젝트 선택
3. ⚙️ **프로젝트 설정** 클릭
4. **"일반"** 탭 선택
5. **"내 앱"** 섹션에서 **Web 앱** 찾기
6. **"구성"** 또는 **"설정"** 버튼 클릭
7. **OAuth 2.0 Client ID** 확인

### 방법 2: Google Cloud Console에서 확인

1. [Google Cloud Console](https://console.cloud.google.com/) 접속
2. 프로젝트 선택: **culcom-project**
3. 왼쪽 메뉴 → **"API 및 서비스"** → **"사용자 인증 정보"**
4. **"OAuth 2.0 클라이언트 ID"** 섹션에서 Web 클라이언트 찾기
5. Client ID 복사 (형식: `숫자-문자열.apps.googleusercontent.com`)

---

## 🔧 설정 방법

### 1. `web/index.html`에 Meta 태그 추가

`web/index.html` 파일의 `<head>` 섹션에 다음을 추가:

```html
<meta name="google-signin-client_id" content="YOUR_CLIENT_ID_HERE">
```

**예시:**
```html
<meta name="google-signin-client_id" content="352902909380-9baf1293a13387fc2ca891.apps.googleusercontent.com">
```

### 2. `AuthRepository`에서 Client ID 설정 (선택적)

`lib/features/auth/repository/auth_repository.dart`에서:

```dart
final GoogleSignIn _googleSignIn = GoogleSignIn(
  clientId: kIsWeb 
      ? 'YOUR_WEB_CLIENT_ID_HERE' 
      : null,
);
```

---

## ⚠️ 중요 사항

1. **Client ID 형식**: 
   - 올바른 형식: `숫자-문자열.apps.googleusercontent.com`
   - 예시: `352902909380-9baf1293a13387fc2ca891.apps.googleusercontent.com`

2. **Web 전용**: 
   - Android/iOS는 자동으로 처리되므로 Client ID가 필요 없습니다
   - Web에서만 명시적으로 설정이 필요합니다

3. **보안**: 
   - Client ID는 공개되어도 안전합니다 (OAuth 2.0 표준)
   - 하지만 Client Secret은 절대 공개하지 마세요

---

## 🧪 테스트

1. `web/index.html`에 meta 태그 추가 확인
2. 앱을 Web으로 실행: `flutter run -d chrome`
3. Google 로그인 버튼 클릭
4. 정상 작동 확인

---

## ❓ 문제 해결

### "ClientID not set" 오류가 계속 발생하는 경우

1. **Client ID 확인**: Firebase Console에서 정확한 Client ID를 복사했는지 확인
2. **형식 확인**: `숫자-문자열.apps.googleusercontent.com` 형식인지 확인
3. **캐시 삭제**: 브라우저 캐시를 삭제하고 다시 시도
4. **앱 재시작**: `flutter run`을 중지하고 다시 실행

### Client ID를 찾을 수 없는 경우

1. Firebase Console → 프로젝트 설정 → 일반
2. Web 앱이 없다면 **"앱 추가"** → **"웹"** 선택
3. 앱을 추가하면 Client ID가 생성됩니다

---

## 📚 참고 자료

- [Google Sign-In for Web](https://developers.google.com/identity/sign-in/web)
- [Firebase Authentication](https://firebase.google.com/docs/auth)
- [OAuth 2.0 Client IDs](https://developers.google.com/identity/protocols/oauth2)

