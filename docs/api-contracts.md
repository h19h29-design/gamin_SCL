# 위치 동기화 API 초안

실제 서버는 아직 구현하지 않는다. 이 문서는 Garmin phone bridge, 모바일 웹앱, backend가 맞춰야 할 계약 초안이다.

## 위치 업로드

```http
POST /v1/scl/location-sync
```

```json
{
  "groupId": "mock-group",
  "riderId": "rider-lee",
  "source": "garmin-phone-bridge",
  "timestamp": "2026-04-25T10:30:00Z",
  "location": {
    "lat": 37.56,
    "lng": 126.97,
    "accuracyMeters": 12.5,
    "altitudeMeters": 35.2,
    "speedMps": 7.1,
    "headingDegrees": 84
  },
  "sequence": 128,
  "clientSyncId": "mock-client-sync-id"
}
```

공유 세션으로 업로드할 때는 `shareSessionId`를 함께 보낸다. 서버는 세션이 없거나 만료된 경우 `SHARE_SESSION_INVALID`로 거부한다.

`source` 후보:

- `garmin-phone-bridge`
- `mobile-web`
- `manual-test`

## 그룹 생성

```http
POST /v1/scl/groups
```

```json
{
  "groupName": "Saturday Han River",
  "durationMinutes": 240
}
```

응답:

```json
{
  "groupId": "groupabc123",
  "groupName": "Saturday Han River",
  "expiresAt": "2026-04-25T13:00:00Z",
  "inviteUrl": "http://127.0.0.1:8787/?group=groupabc123&key=viewabc123",
  "shareUrl": "http://127.0.0.1:8787/?group=groupabc123&key=shareabc123",
  "garmin": {
    "groupId": "groupabc123",
    "accessKey": "viewabc123"
  }
}
```

MVP의 groupId와 access key는 Connect IQ 설정 입력을 단순하게 유지하기 위해 영숫자만 사용한다. 로그인은 요구하지 않고, 초대 링크의 key가 임시 접근 권한 역할을 한다.

## 초대 확인

```http
GET /v1/scl/groups/{groupId}/invite?key={accessKey}
```

```json
{
  "groupId": "groupabc123",
  "groupName": "Saturday Han River",
  "expiresAt": "2026-04-25T13:00:00Z",
  "viewerMode": "view_only",
  "refreshAfterSeconds": 30
}
```

## 그룹 위치 조회

```http
GET /v1/scl/groups/{groupId}/locations
```

```json
{
  "groupId": "mock-group",
  "serverTime": "2026-04-25T10:30:02Z",
  "expiresAt": "2026-04-25T13:00:00Z",
  "riders": [
    {
      "id": "rider-lee",
      "name": "Lee",
      "lat": 37.56672,
      "lon": 126.97892,
      "speedMps": 7.1,
      "headingDeg": 84,
      "ageSeconds": 8,
      "source": "mobile-web"
    }
  ]
}
```

Connect IQ 데이터필드는 `apiBaseUrl` 설정이 비어 있으면 mock fixture를 사용한다. `apiBaseUrl`이 설정되면 `Toybox.Communications.makeWebRequest()`로 위 그룹 위치 조회 API를 호출하고, 응답 성공 시 `SYNCED`, rider 없음 시 `EMPTY`, 서버 오류 시 `SERVER_ERROR`, 콜백 지연 시 `TIMEOUT`으로 저하 처리한다.

MVP 단계의 Garmin 설정 기본 그룹 ID는 `mockhanriver`다. 로컬 웹앱 호환을 위해 서버는 기존 `mock-hanriver` 별칭도 받아들인다. 운영 단계에서는 모바일 웹앱의 그룹 생성/초대 흐름에서 발급된 groupId와 access key를 설정 또는 휴대폰 bridge 메시지로 주입하는 방식으로 확장한다.

## 모바일 보기 전용 조회

```http
GET /v1/scl/groups/{groupId}/viewer
```

보기 전용 조회는 자신의 위치를 업로드하지 않는다.

```json
{
  "groupId": "mock-group",
  "viewerMode": "view_only",
  "refreshAfterSeconds": 30,
  "riders": []
}
```

## 모바일 공유 세션 시작

```http
POST /v1/scl/groups/{groupId}/share-session
```

```json
{
  "displayName": "Lee",
  "durationMinutes": 180,
  "batteryMode": "normal"
}
```

응답:

```json
{
  "shareSessionId": "mock-share-session",
  "expiresAt": "2026-04-25T13:00:00Z",
  "uploadEverySeconds": 15
}
```

## 오류 응답

```json
{
  "errorCode": "GROUP_EXPIRED",
  "message": "Group link expired",
  "retryable": false,
  "retryAfterMs": null
}
```

주요 오류 코드:

- `GROUP_NOT_FOUND`: 실제 그룹이 존재하지 않음
- `GROUP_EXPIRED`: 그룹 만료
- `GROUP_ACCESS_REQUIRED`: 보기 access key 누락 또는 불일치
- `GROUP_SHARE_REQUIRED`: 공유 access key 누락 또는 불일치
- `SHARE_SESSION_REQUIRED`: 운영 그룹 위치 업로드에 공유 세션 없음
- `SHARE_SESSION_INVALID`: 공유 세션 식별자 불일치
- `SHARE_SESSION_EXPIRED`: 공유 세션 만료
- `LOCATION_REQUIRED`: 위치 좌표 누락

## 운영 정리

```http
POST /v1/scl/admin/cleanup
```

만료된 그룹과 공유 세션을 저장소에서 제거한다. 현재 MVP에서는 로컬 검증용 엔드포인트이며, 운영 배포 전에는 관리자 인증으로 보호해야 한다.

## 보안 원칙

- 운영 API URL, 토큰, 사용자 ID, device ID는 저장소에 하드코딩하지 않는다.
- fixture에는 가짜 좌표와 가짜 식별자만 둔다.
- 그룹 링크는 만료 시간을 가진다.
- 보기 전용 사용자는 위치 업로드를 하지 않는다.
- 로그에는 정밀 좌표와 토큰을 남기지 않는다.
- `apiBaseUrl`은 사용자/테스터가 Connect IQ 설정에서 입력하며 저장소 기본값은 빈 문자열로 유지한다.
- `groupId`와 `groupAccessKey`는 영숫자 초대 값만 사용하고, 저장소에는 운영 값을 넣지 않는다.

## 로컬 검증 서버

현재 MVP는 Node 내장 모듈만 사용하는 로컬 API 서버를 포함한다.

```powershell
.\scripts\start-api.ps1
```

로컬 API는 기본적으로 SQLite 파일인 `data/scl-store.db`에 그룹, 초대 key, 공유 세션, 최근 rider 위치를 저장한다. `.json` 확장자를 지정하면 이전 JSON 저장소 호환 모드로 동작한다. 저장 파일에는 위치와 접근 key가 들어갈 수 있으므로 `.gitignore`에 포함한다. 하네스는 사용자 데이터와 섞이지 않도록 `build/api-validation-store.db`를 임시 저장소로 사용한다.

검증되는 엔드포인트:

- `GET /health`
- `POST /v1/scl/groups`
- `GET /v1/scl/groups/mockhanriver/invite?key=mockviewkey`
- `GET /v1/scl/groups/mockhanriver/viewer?key=mockviewkey`
- `POST /v1/scl/groups/mockhanriver/share-session?key=mocksharekey`
- `POST /v1/scl/location-sync`
- `GET /v1/scl/groups/mockhanriver/locations?key=mockviewkey`
- `POST /v1/scl/admin/cleanup`

자동 검증:

```powershell
.\scripts\validate-api.ps1
```
