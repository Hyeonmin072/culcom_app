# Firebase Storage 설정 가이드

## 📋 개요

게시글에 이미지를 업로드하기 위해 Firebase Storage를 활성화하고 설정해야 합니다.

---

## ✅ 1단계: Firebase Console에서 Storage 활성화

### Storage 활성화

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. **culcom-project** 프로젝트 선택
3. 왼쪽 메뉴에서 **"Storage"** 클릭
4. **"시작하기"** 버튼 클릭

### 프로덕션 모드 vs 테스트 모드

**테스트 모드 (개발 단계 권장):**
- 30일 동안 모든 읽기/쓰기 허용
- 개발 중에는 테스트 모드로 시작하는 것이 편리합니다
- 나중에 보안 규칙을 설정할 수 있습니다

**프로덕션 모드:**
- 보안 규칙을 즉시 설정해야 합니다
- 프로덕션 배포 시 사용

**권장:** 처음에는 **테스트 모드**로 시작하세요.

### 위치 선택

- **asia-northeast3 (Seoul)** 권장 (한국 사용자에게 빠름)
- 또는 가장 가까운 리전 선택

---

## 🔒 2단계: Storage 보안 규칙 설정

Firebase Console → Storage → 규칙 탭에서 다음 규칙을 설정하세요:

### 테스트 모드 (개발용)

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // 모든 파일에 대한 접근 허용 (인증된 사용자만)
    match /{allPaths=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 프로덕션 모드 (권장)

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // 게시글 이미지 업로드 허용 (인증된 사용자만)
    match /posts/{postId}/{fileName} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && 
                   request.resource.size < 10 * 1024 * 1024 && // 10MB 제한
                   request.resource.contentType.matches('image/.*');
    }
    
    // 다른 경로는 거부
    match /{allPaths=**} {
      allow read, write: if false;
    }
  }
}
```

**⚠️ 주의:** 처음에는 테스트 모드로 시작하고, 나중에 보안 규칙을 적용하세요.

---

## 📦 3단계: 패키지 확인

`pubspec.yaml`에 다음이 포함되어 있는지 확인:

```yaml
dependencies:
  firebase_storage: ^12.3.4
  image_picker: ^1.1.2
```

패키지 설치:
```bash
flutter pub get
```

---

## 🔐 4단계: Android 권한 설정

`android/app/src/main/AndroidManifest.xml`에 다음 권한이 포함되어 있는지 확인:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<uses-permission android:name="android.permission.CAMERA"/>
```

---

## 🧪 5단계: 테스트

1. 앱에서 게시글 작성 화면으로 이동
2. 이미지 추가 버튼 클릭
3. 갤러리에서 이미지 선택 또는 카메라로 촬영
4. 게시글 작성
5. Firebase Console → Storage → 파일 탭에서 업로드된 이미지 확인

---

## ⚠️ 문제 해결

### 오류: "object-not-found"
- **원인**: Firebase Storage가 활성화되지 않음
- **해결**: Firebase Console에서 Storage 활성화

### 오류: "unauthorized"
- **원인**: Storage 보안 규칙 문제
- **해결**: Storage 규칙 탭에서 인증된 사용자에게 읽기/쓰기 권한 부여

### 오류: "quota-exceeded"
- **원인**: Storage 용량 초과
- **해결**: Firebase Console에서 Storage 사용량 확인 및 업그레이드

### 이미지가 업로드되지 않음
- **원인**: 파일 크기 제한 초과 (10MB)
- **해결**: 더 작은 이미지 선택 또는 이미지 압축

---

## 📊 Storage 사용량 확인

Firebase Console → Storage → 사용량 탭에서:
- 저장된 데이터 양
- 다운로드/업로드 트래픽
- 비용 정보

---

## 🚀 다음 단계

Storage가 정상적으로 작동하면:
1. 게시글 작성 시 이미지 업로드 테스트
2. 게시판에서 이미지 표시 확인
3. 필요시 이미지 최적화 (압축, 리사이징) 추가

