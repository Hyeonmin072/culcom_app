# SHA-1 인증서 지문 등록 가이드

## ✅ 확인된 SHA-1 값

**SHA-1:** `56:84:03:A6:29:5D:DE:D6:E4:7C:0B:88:EA:A2:DF:16:11:74:5A:B9`

이 값을 Firebase Console에 등록해야 Google 로그인이 작동합니다.

---

## 📝 Firebase Console에 등록하는 방법

### 1단계: Firebase Console 접속
1. 웹 브라우저에서 [Firebase Console](https://console.firebase.google.com/) 접속
2. 로그인 (Google 계정 사용)

### 2단계: 프로젝트 선택
1. 상단에서 **"culcom-project"** 프로젝트 선택
2. (프로젝트가 보이지 않으면 프로젝트 목록에서 찾기)

### 3단계: 프로젝트 설정 열기
1. 왼쪽 상단의 **⚙️ (설정 아이콘)** 클릭
2. **"프로젝트 설정"** 클릭

### 4단계: Android 앱 선택
1. **"내 앱"** 섹션에서 **Android 앱** 찾기
2. Android 앱이 여러 개 있다면 패키지 이름이 `com.example.culcomApp`인 것을 선택

### 5단계: SHA 인증서 지문 추가
1. **"SHA 인증서 지문"** 섹션 찾기
2. **"지문 추가"** 또는 **"+"** 버튼 클릭
3. 아래 SHA-1 값을 복사해서 붙여넣기:

```
56:84:03:A6:29:5D:DE:D6:E4:7C:0B:88:EA:A2:DF:16:11:74:5A:B9
```

4. **"저장"** 또는 **"확인"** 클릭

### 6단계: google-services.json 다운로드 (필요시)
- SHA-1을 추가하면 Firebase가 `google-services.json` 파일을 업데이트할 수 있습니다
- 필요하다면 새로 다운로드하여 `android/app/` 폴더에 덮어쓰기

---

## ✅ 확인 방법

SHA-1이 제대로 등록되었는지 확인:
1. Firebase Console → 프로젝트 설정 → Android 앱
2. "SHA 인증서 지문" 섹션에 위의 SHA-1 값이 표시되어야 합니다

---

## 🔄 명령어를 다시 실행하려면

**PowerShell에서:**
```powershell
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

**CMD (명령 프롬프트)에서:**
```cmd
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

---

## ⚠️ 중요 사항

1. **디버그 키스토어**: 위의 SHA-1은 **개발용(디버그) 키스토어**입니다
2. **릴리즈 빌드**: 앱을 실제 배포할 때는 **릴리즈 키스토어**의 SHA-1도 등록해야 합니다
3. **변경 사항 반영**: SHA-1을 추가한 후 앱을 다시 빌드해야 변경사항이 적용됩니다

---

## 🎯 다음 단계

SHA-1 등록이 완료되면:
1. 앱을 다시 빌드: `flutter run`
2. Google 로그인 버튼 테스트
3. 정상 작동 확인!

---

## ❓ 문제 해결

**"keytool을 찾을 수 없습니다" 오류가 나는 경우:**
- Java JDK가 설치되어 있는지 확인
- JDK의 `bin` 폴더가 PATH 환경변수에 포함되어 있는지 확인
- 또는 JDK 설치 경로로 직접 이동: `C:\Program Files\Java\jdk-XX\bin\keytool.exe`

**SHA-1이 다르게 나오는 경우:**
- 다른 키스토어를 사용하고 있을 수 있습니다
- 프로젝트의 `android/app/build.gradle`에서 키스토어 경로 확인

