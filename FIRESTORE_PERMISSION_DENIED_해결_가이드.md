# Firestore Permission Denied 오류 해결 가이드

## 🔍 문제 상황

`cloud_firestore/permission-denied` 오류가 발생하는 경우, Firestore 보안 규칙이 제대로 설정되지 않았거나 적용되지 않은 것입니다.

---

## ✅ 해결 방법

### 1단계: Firebase Console에서 규칙 확인 및 적용

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 선택: **culcom-project**
3. 왼쪽 메뉴 → **Firestore Database** 클릭
4. 상단 **"규칙"** 탭 클릭
5. `firestore.rules` 파일의 내용을 복사하여 붙여넣기
6. **"게시"** 버튼 클릭

### 2단계: 규칙이 적용되었는지 확인

규칙을 게시한 후:
- 규칙 탭 하단에 "마지막 게시 시간"이 표시됩니다
- 문법 오류가 있으면 빨간색으로 표시됩니다

### 3단계: 규칙 테스트 (시뮬레이터)

1. Firestore Database → 규칙 탭
2. **"시뮬레이터"** 버튼 클릭
3. 다양한 시나리오를 테스트:
   - 인증된 사용자가 게시글 읽기
   - 인증된 사용자가 게시글 작성
   - 본인 문서 읽기/쓰기

---

## 🔧 규칙 변경 사항

### 이전 규칙 (Custom Claims 사용)
```javascript
allow write: if request.auth != null &&
  (request.auth.token.admin == true ||
   request.auth.token.manager == true);
```

### 수정된 규칙 (Firestore role 필드 사용)
```javascript
function getUserRole() {
  return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role;
}

function isAdmin() {
  return request.auth != null && getUserRole() == 'admin';
}

allow write: if isAdminOrManager();
```

**변경 이유:**
- 기존 규칙은 Firebase Custom Claims를 사용했지만, 앱에서는 Firestore의 `users` 컬렉션에 `role` 필드로 권한을 관리합니다
- Custom Claims를 설정하지 않으면 `request.auth.token.admin` 등이 항상 `null`이 되어 권한이 거부됩니다
- 수정된 규칙은 Firestore의 `users` 컬렉션에서 `role` 필드를 읽어서 권한을 체크합니다

---

## ⚠️ 주의사항

### 1. 사용자 문서가 없을 때

새로 가입한 사용자의 경우 `users` 컬렉션에 문서가 없을 수 있습니다. 이 경우:
- 회원가입 시 `users` 컬렉션에 문서가 생성되어야 합니다
- `UserRepository.createUser()`가 정상적으로 실행되는지 확인하세요

### 2. 권한 체크 순서

규칙은 위에서 아래로 평가되므로:
- 더 구체적인 규칙을 먼저 작성
- 일반적인 규칙을 나중에 작성

### 3. 읽기 권한

`getUserRole()` 함수는 `users` 컬렉션을 읽으므로:
- `users` 컬렉션에 대한 읽기 권한이 필요합니다
- 현재 규칙에서는 본인 문서와 admin/manager가 모든 사용자 문서를 읽을 수 있습니다

---

## 🧪 테스트 방법

### 1. 회원가입 테스트
1. 앱에서 회원가입 진행
2. Firebase Console → Firestore Database → 데이터 탭
3. `users` 컬렉션에 새 문서가 생성되었는지 확인
4. `role` 필드가 `'member'`로 설정되어 있는지 확인

### 2. 게시글 작성 테스트
1. 로그인 후 게시글 작성 시도
2. 오류가 발생하지 않으면 성공
3. Firebase Console에서 `posts` 컬렉션에 문서가 생성되었는지 확인

### 3. 권한별 테스트
- **일반 사용자 (member)**: 게시글 읽기/쓰기 가능
- **리더 (leader)**: 클래스 생성 가능
- **매니저 (manager)**: 지점, 클래스 관리 가능
- **관리자 (admin)**: 모든 권한

---

## 🐛 문제 해결

### 오류: "Missing or insufficient permissions"

**원인:**
- 규칙이 Firebase Console에 적용되지 않음
- 사용자 문서가 `users` 컬렉션에 없음
- 규칙 문법 오류

**해결:**
1. Firebase Console에서 규칙이 게시되었는지 확인
2. `users` 컬렉션에 사용자 문서가 있는지 확인
3. 규칙 문법 오류 확인 (빨간색 표시)

### 오류: "Permission denied" (특정 작업만)

**원인:**
- 해당 작업에 대한 규칙이 너무 제한적

**해결:**
1. 규칙 시뮬레이터로 테스트
2. 필요한 권한을 확인하고 규칙 수정
3. 개발 단계에서는 일시적으로 규칙을 느슨하게 설정

### 사용자 문서가 없을 때

**원인:**
- 회원가입 시 `UserRepository.createUser()`가 실행되지 않음
- Firestore 쓰기 권한 오류

**해결:**
1. 회원가입 로직 확인
2. `users` 컬렉션에 대한 쓰기 권한 확인 (본인 문서는 쓰기 가능)
3. 에러 로그 확인

---

## 📝 다음 단계

규칙을 적용한 후:

1. **앱 재시작**
   - 규칙 변경 후 앱을 재시작하세요

2. **테스트**
   - 회원가입, 로그인, 게시글 작성 등을 테스트하세요

3. **모니터링**
   - Firebase Console → Firestore Database → 사용량 탭
   - 규칙 위반이나 오류를 확인하세요

---

## 💡 추가 개선 사항

### Custom Claims 사용 (선택적)

나중에 더 안전한 권한 관리를 위해 Custom Claims를 사용할 수 있습니다:

1. Firebase Admin SDK로 Custom Claims 설정
2. 규칙에서 `request.auth.token.role` 사용
3. Firestore 읽기 없이도 권한 체크 가능

하지만 현재는 Firestore의 `role` 필드를 사용하는 방식으로 충분합니다.

