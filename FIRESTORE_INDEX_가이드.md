# Firestore 인덱스 생성 가이드

## 📋 필요한 인덱스 목록

### 채팅 기능 인덱스 (필수)

#### 1. 메시지 조회 인덱스
- **컬렉션**: `messages`
- **필드**:
  - `roomId` (오름차순)
  - `createdAt` (내림차순)

### 게시판 기능 인덱스

게시판 기능을 위해 다음 3개의 복합 인덱스가 필요합니다:

### 1. 지점 게시판 인덱스
- **컬렉션**: `posts`
- **필드**:
  - `type` (오름차순)
  - `branchId` (오름차순)
  - `createdAt` (내림차순)

### 2. 클래스 게시판 인덱스
- **컬렉션**: `posts`
- **필드**:
  - `type` (오름차순)
  - `classId` (오름차순)
  - `createdAt` (내림차순)

### 3. 레벨 게시판 인덱스
- **컬렉션**: `posts`
- **필드**:
  - `type` (오름차순)
  - `level` (오름차순)
  - `createdAt` (내림차순)

---

## 🔧 방법 1: 오류 메시지 링크 사용 (가장 쉬운 방법) ⭐ 추천

1. 앱을 실행하고 채팅방 또는 게시판 화면에 접근
2. 오류 메시지에 표시된 링크를 클릭 (파란색 링크)
3. Firebase Console이 자동으로 열리고 인덱스 생성 페이지로 이동
4. **"인덱스 만들기"** 버튼 클릭
5. 인덱스 생성 완료까지 대기 (보통 1-2분)

**장점**: 필요한 인덱스가 자동으로 감지되어 생성됨

**채팅방 오류의 경우**: 오류 메시지의 링크를 클릭하면 `messages` 컬렉션의 `roomId` + `createdAt` 인덱스가 자동으로 생성됩니다.

---

## 🔧 방법 2: Firebase Console에서 수동 생성

### 단계별 가이드

1. **Firebase Console 접속**
   - https://console.firebase.google.com/
   - `culcom-project` 프로젝트 선택

2. **Firestore Database로 이동**
   - 왼쪽 메뉴에서 **"Firestore Database"** 클릭
   - 상단 탭에서 **"인덱스"** 클릭

3. **복합 인덱스 생성**
   - **"인덱스 만들기"** 버튼 클릭

4. **메시지 조회 인덱스 생성 (채팅 기능)**
   - 컬렉션 ID: `messages`
   - 필드 추가:
     - 필드: `roomId`, 정렬: 오름차순
     - 필드: `createdAt`, 정렬: 내림차순
   - **"만들기"** 버튼 클릭

5. **지점 게시판 인덱스 생성**
   - 컬렉션 ID: `posts`
   - 필드 추가:
     - 필드: `type`, 정렬: 오름차순
     - 필드: `branchId`, 정렬: 오름차순
     - 필드: `createdAt`, 정렬: 내림차순
   - **"만들기"** 버튼 클릭

5. **클래스 게시판 인덱스 생성**
   - 컬렉션 ID: `posts`
   - 필드 추가:
     - 필드: `type`, 정렬: 오름차순
     - 필드: `classId`, 정렬: 오름차순
     - 필드: `createdAt`, 정렬: 내림차순
   - **"만들기"** 버튼 클릭

6. **레벨 게시판 인덱스 생성**
   - 컬렉션 ID: `posts`
   - 필드 추가:
     - 필드: `type`, 정렬: 오름차순
     - 필드: `level`, 정렬: 오름차순
     - 필드: `createdAt`, 정렬: 내림차순
   - **"만들기"** 버튼 클릭

7. **인덱스 생성 완료 대기**
   - 각 인덱스는 생성에 1-2분 정도 소요됩니다
   - 상태가 "사용 가능"으로 변경되면 완료입니다

---

## 🔧 방법 3: firestore.indexes.json 파일 사용 (선택사항)

프로젝트 루트에 `firestore.indexes.json` 파일을 생성하여 인덱스를 코드로 관리할 수 있습니다:

```json
{
  "indexes": [
    {
      "collectionGroup": "messages",
      "queryScope": "COLLECTION",
      "fields": [
        {
          "fieldPath": "roomId",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "createdAt",
          "order": "DESCENDING"
        }
      ]
    },
    {
      "collectionGroup": "posts",
      "queryScope": "COLLECTION",
      "fields": [
        {
          "fieldPath": "type",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "branchId",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "createdAt",
          "order": "DESCENDING"
        }
      ]
    },
    {
      "collectionGroup": "posts",
      "queryScope": "COLLECTION",
      "fields": [
        {
          "fieldPath": "type",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "classId",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "createdAt",
          "order": "DESCENDING"
        }
      ]
    },
    {
      "collectionGroup": "posts",
      "queryScope": "COLLECTION",
      "fields": [
        {
          "fieldPath": "type",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "level",
          "order": "ASCENDING"
        },
        {
          "fieldPath": "createdAt",
          "order": "DESCENDING"
        }
      ]
    }
  ]
}
```

그리고 Firebase CLI로 배포:
```bash
firebase deploy --only firestore:indexes
```

---

## ✅ 인덱스 생성 확인

1. Firebase Console → Firestore Database → 인덱스 탭
2. 생성된 인덱스 목록 확인
3. 상태가 **"사용 가능"**인지 확인

---

## ⚠️ 주의사항

- 인덱스 생성은 **1-2분** 정도 소요됩니다
- 인덱스가 생성되는 동안 해당 쿼리는 실패할 수 있습니다
- 인덱스 생성이 완료되면 앱을 다시 실행해보세요

---

## 🚀 빠른 해결 방법

**가장 빠른 방법**: 앱에서 오류가 발생하면 오류 메시지에 표시된 링크를 클릭하세요. Firebase가 자동으로 필요한 인덱스를 감지하고 생성 페이지로 이동시켜줍니다!

