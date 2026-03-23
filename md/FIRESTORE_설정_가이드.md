# Firestore 데이터베이스 설정 가이드

## 📋 개요

Firestore는 Firebase의 NoSQL 데이터베이스로, 사용자 정보, 게시판, 클래스 등 모든 데이터를 저장합니다.

## ✅ 1단계: Firebase Console에서 Firestore 활성화

### Firestore 데이터베이스 생성

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. **culcom-project** 프로젝트 선택
3. 왼쪽 메뉴에서 **"Firestore Database"** 클릭
4. **"데이터베이스 만들기"** 버튼 클릭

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

## 📊 2단계: 데이터 구조 설계

### 사용자 컬렉션 (`users`)

각 문서 ID는 사용자의 UID (Firebase Auth의 user.uid)입니다.

```
users/
  {userId}/
    - id: string (UID)
    - email: string
    - name: string
    - branchId: string? (선택한 지점 ID)
    - createdAt: timestamp
    - updatedAt: timestamp
    - role: string? (예: "leader", "member")
```

### 지점 컬렉션 (`branches`) - 추후 구현

```
branches/
  {branchId}/
    - id: string
    - name: string
    - address: string
    - createdAt: timestamp
```

### 클래스 컬렉션 (`classes`) - 추후 구현

```
classes/
  {classId}/
    - id: string
    - name: string
    - branchId: string
    - leaderId: string
    - memberIds: array<string>
    - createdAt: timestamp
```

---

## 🔒 3단계: 보안 규칙 설정 (중요!)

Firestore Console → 규칙 탭에서 다음 규칙을 설정하세요:

### 기본 보안 규칙 (테스트 후 적용)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // 사용자 정보: 본인만 읽기/쓰기 가능
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // 지점 정보: 모든 인증된 사용자가 읽기 가능
    match /branches/{branchId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null; // 추후 관리자만 쓰기로 변경
    }
    
    // 클래스 정보: 인증된 사용자만 읽기/쓰기
    match /classes/{classId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null; // 추후 리더만 쓰기로 변경
    }
    
    // 게시판 (추후 구현)
    match /posts/{postId} {
      allow read: if request.auth != null;
      allow create: if request.auth != null;
      allow update, delete: if request.auth != null && 
        resource.data.authorId == request.auth.uid;
    }
  }
}
```

**⚠️ 주의:** 처음에는 테스트 모드로 시작하고, 나중에 보안 규칙을 적용하세요.

---

## 📦 4단계: 패키지 확인

`pubspec.yaml`에 다음이 포함되어 있는지 확인:

```yaml
dependencies:
  firebase_firestore: ^5.4.3
```

패키지 설치:
```bash
flutter pub get
```

---

## ✅ 5단계: Firestore 초기화 확인

`main.dart`에서 Firebase 초기화가 되어 있으면 Firestore도 자동으로 사용 가능합니다.

```dart
await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);
```

---

## 🧪 6단계: 테스트

회원가입을 통해 Firestore에 데이터가 저장되는지 확인:

1. 앱에서 회원가입 진행
2. Firebase Console → Firestore Database → 데이터 탭
3. `users` 컬렉션에 새 문서가 생성되었는지 확인

---

## 📝 다음 단계

1. ✅ Firestore 활성화 (이 가이드)
2. ✅ 회원가입 시 Firestore에 사용자 정보 저장
3. ⏳ 지점 선택 기능 구현
4. ⏳ 클래스 관리 기능 구현
5. ⏳ 게시판 기능 구현

---

## 🔗 참고 자료

- [Firestore 문서](https://firebase.google.com/docs/firestore)
- [FlutterFire Firestore](https://firebase.flutter.dev/docs/firestore/overview)
- [보안 규칙 가이드](https://firebase.google.com/docs/firestore/security/get-started)

