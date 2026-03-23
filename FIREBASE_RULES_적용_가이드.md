                                                                                                                                                                                                    # Firebase 규칙 적용 가이드

Firestore와 Storage 보안 규칙을 Firebase에 적용하는 방법입니다.

---

## 방법 1: Firebase Console에서 직접 적용 (권장 - 간단함)

### 🔥 Firestore 규칙 적용

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 선택: **culcom-project**
3. 왼쪽 메뉴에서 **"Firestore Database"** 클릭
4. 상단 탭에서 **"규칙"** 탭 클릭
5. `firestore.rules` 파일의 내용을 복사하여 붙여넣기
6. **"게시"** 버튼 클릭

### 💾 Storage 규칙 적용

1. [Firebase Console](https://console.firebase.google.com/) 접속
2. 프로젝트 선택: **culcom-project**
3. 왼쪽 메뉴에서 **"Storage"** 클릭
4. 상단 탭에서 **"규칙"** 탭 클릭
5. `storage.rules` 파일의 내용을 복사하여 붙여넣기
6. **"게시"** 버튼 클릭

---

## 방법 2: Firebase CLI 사용 (고급)

### 1단계: Firebase CLI 설치

```bash
npm install -g firebase-tools
```

또는

```bash
# Windows (PowerShell)
npm install -g firebase-tools

# macOS/Linux
sudo npm install -g firebase-tools
```

### 2단계: Firebase 로그인

```bash
firebase login
```

브라우저가 열리면 Google 계정으로 로그인하세요.

### 3단계: 프로젝트 초기화 (처음 한 번만)

프로젝트 루트 디렉토리에서:

```bash
firebase init firestore
firebase init storage
```

또는 `firebase.json` 파일을 수정하여 규칙 파일 경로를 지정:

```json
{
  "firestore": {
    "rules": "firestore.rules"
  },
  "storage": {
    "rules": "storage.rules"
  }
}
```

### 4단계: 규칙 배포

```bash
# Firestore 규칙만 배포
firebase deploy --only firestore:rules

# Storage 규칙만 배포
firebase deploy --only storage:rules

# 둘 다 배포
firebase deploy --only firestore:rules,storage:rules
```

---

## ⚠️ 주의사항

### 규칙 적용 전 확인사항

1. **Firestore Database가 활성화되어 있는지 확인**
   - Firebase Console → Firestore Database → 데이터 탭
   - 데이터베이스가 생성되어 있어야 합니다

2. **Storage가 활성화되어 있는지 확인**
   - Firebase Console → Storage
   - Storage가 활성화되어 있어야 합니다

3. **규칙 문법 확인**
   - Firebase Console에서 규칙을 붙여넣으면 자동으로 문법 검사를 해줍니다
   - 오류가 있으면 빨간색으로 표시됩니다

### 규칙 테스트

Firebase Console에서 규칙을 적용한 후:

1. **Firestore 규칙 시뮬레이터**
   - Firestore Database → 규칙 탭 → "시뮬레이터" 버튼
   - 다양한 시나리오를 테스트할 수 있습니다

2. **Storage 규칙 시뮬레이터**
   - Storage → 규칙 탭 → "시뮬레이터" 버튼
   - 파일 경로와 권한을 테스트할 수 있습니다

---

## 🔍 규칙 확인 방법

### Firestore 규칙 확인

1. Firebase Console → Firestore Database → 규칙 탭
2. 현재 적용된 규칙이 표시됩니다

### Storage 규칙 확인

1. Firebase Console → Storage → 규칙 탭
2. 현재 적용된 규칙이 표시됩니다

---

## 🐛 문제 해결

### 규칙 적용이 안 될 때

1. **문법 오류 확인**
   - Firebase Console에서 규칙을 붙여넣으면 자동으로 검사합니다
   - 오류가 있으면 수정 후 다시 게시하세요

2. **권한 확인**
   - Firebase 프로젝트에 대한 편집 권한이 있는지 확인하세요
   - 프로젝트 소유자 또는 편집자 권한이 필요합니다

3. **캐시 문제**
   - 브라우저 캐시를 지우고 다시 시도해보세요
   - 또는 시크릿 모드에서 시도해보세요

### 규칙이 적용되었는데 작동하지 않을 때

1. **규칙이 실제로 적용되었는지 확인**
   - Firebase Console에서 규칙 탭을 확인하세요
   - 최근 게시 시간이 표시됩니다

2. **인증 토큰 확인**
   - 규칙에서 `request.auth.token.admin` 등을 사용하는 경우
   - Firebase Authentication에서 Custom Claims를 설정해야 합니다
   - 자세한 내용은 `FIREBASE_CUSTOM_CLAIMS_가이드.md` 참고

3. **규칙 로직 확인**
   - 규칙이 너무 제한적이거나 너무 느슨할 수 있습니다
   - 시뮬레이터로 테스트해보세요

---

## 📝 다음 단계

규칙을 적용한 후:

1. **앱에서 테스트**
   - 회원가입, 로그인, 게시글 작성 등을 테스트해보세요
   - 권한 오류가 발생하면 규칙을 확인하세요

2. **Custom Claims 설정** (필요한 경우)
   - `request.auth.token.admin`, `manager`, `leader` 등을 사용하는 경우
   - Firebase Admin SDK로 Custom Claims를 설정해야 합니다
   - 자세한 내용은 별도 가이드 참고

3. **모니터링**
   - Firebase Console → Firestore Database → 사용량 탭
   - Firebase Console → Storage → 사용량 탭
   - 규칙 위반이나 오류를 확인하세요

