# 위치 동기화 API 초안

실제 서버는 아직 구현하지 않는다. 이 문서는 휴대폰 bridge와 backend가 맞춰야 할 계약 초안이다.

## 위치 업로드

```http
POST /v1/scl/location-sync
```

```json
{
  "deviceId": "mock-device-id",
  "userId": "mock-user-id",
  "timestamp": "2026-04-24T10:30:00Z",
  "location": {
    "lat": 37.56,
    "lng": 126.97,
    "accuracyMeters": 12.5,
    "altitudeMeters": 35.2,
    "speedMps": 7.1,
    "headingDegrees": 84
  },
  "source": "garmin",
  "sequence": 128,
  "clientSyncId": "mock-client-sync-id"
}
```

## 그룹 위치 조회

```http
GET /v1/scl/groups/{groupId}/locations
```

```json
{
  "groupId": "mock-group",
  "serverTime": "2026-04-24T10:30:02Z",
  "riders": [
    {
      "id": "rider-lee",
      "name": "Lee",
      "lat": 37.56672,
      "lon": 126.97892,
      "speedMps": 7.1,
      "headingDeg": 84,
      "ageSeconds": 8
    }
  ]
}
```

## 오류 응답

```json
{
  "errorCode": "SERVER_TEMPORARILY_UNAVAILABLE",
  "message": "Temporary unavailable",
  "retryable": true,
  "retryAfterMs": 3000
}
```

## 보안 원칙

- 운영 API URL, 토큰, 사용자 ID, device ID는 저장소에 하드코딩하지 않는다.
- fixture에는 가짜 좌표와 가짜 식별자만 둔다.
- 로그에는 정밀 좌표와 토큰을 남기지 않는다.
