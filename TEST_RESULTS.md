# Garmin SCL 테스트 결과

## 2026-04-24

### 실행 명령

```powershell
.\scripts\run-harness.ps1
.\scripts\run-harness.ps1 -Repeat 2
```

### 결과

- 정적 구조 검증 통과
- fixture 검증 통과
- 시나리오 검증 통과
- 반복 실행 2회 통과
- 정상 흐름: `happy_path`
- 실패/저하 흐름: `empty_group`, `network_timeout`, `no_gps`, `no_target`

### 미실행

- Garmin Connect IQ SDK가 현재 환경에서 확인되지 않아 `monkeyc` 빌드는 미실행
- Device Simulator 수동 화면 검증은 미실행

### 자체 리뷰 메모

- GPS가 없을 때 mock 동기화가 `NO_GPS` 상태를 덮어쓰지 않도록 refresh guard를 추가했다.
- 실제 SDK 빌드에서는 manifest/resource 문법과 launcher icon 자산을 추가 보정할 수 있다.

## 2026-04-25

### 실행 명령

```powershell
.\scripts\run-harness.ps1
.\scripts\run-harness.ps1 -Repeat 3
.\scripts\run-harness.ps1 -Repeat 10
.\scripts\check-sdk.ps1
.\scripts\resolve-ciq-env.ps1
.\scripts\validate-api.ps1
.\scripts\run-harness.ps1 -WithSdk -Device edge840
.\scripts\smoke-simulator.ps1 -Device edge840 -DurationSeconds 1
.\scripts\validate-deploy-config.ps1
.\scripts\validate-release.ps1
foreach ($device in @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")) {
    .\scripts\run-harness.ps1 -WithSdk -Device $device
}
foreach ($device in @("edge540", "edge840", "edge1040", "edge1050", "edge550", "edge850")) {
    .\scripts\run-harness.ps1 -WithSdk -Device $device
}
monkeydo build\garmin-scl-edge840.prg edge840
```

### 결과

- 정적 구조 검증 통과
- resource XML 파싱 검증 통과
- manifest `entry="SclDataFieldApp"` 검증 통과
- settings/property 참조 검증 통과
- fixture 10개 검증 통과
- 시나리오 검증 통과
- 모바일 웹앱 정적 검증 통과
- 로컬 API 검증 통과
  - health
  - group creation
  - invite access
  - missing access rejection
  - persistence after restart
  - view only
  - share session
  - location upload
  - group locations
  - unknown group rejection
  - expired group rejection
  - expired share session rejection
  - cleanup expired data
- 반복 실행 3회 통과
- 반복 실행 10회 통과
- JDK 21 설치 및 Java 경로 탐지 성공
- SDK Manager 다운로드/압축 해제 완료
- SDK 탐지 성공
- Edge 840 `monkeyc` 빌드 성공
- 1차 출시 대상 6개 기기 SDK 빌드 성공
  - Edge 540
  - Edge 840
  - Edge 1040
  - Edge 1050
  - Edge 550
  - Edge 850
- Edge 840 시뮬레이터 smoke 실행에서 신규 crash log 없음
- Garmin API 클라이언트 골격 추가 후 1차 출시 대상 6개 기기 SDK 재빌드 성공
- `apiBaseUrl` 설정 미입력 시 mock 데이터 fallback 유지 확인
- 로컬 API 검증 서버 기준 모바일 웹 fetch, 보기 전용, 위치 공유, 그룹 위치 조회 검증 통과
- groupId/groupAccessKey 설정과 access key 헤더 추가 후 1차 출시 대상 6개 기기 SDK 재빌드 성공
- JSON 파일 저장소 추가 후 API 서버 재시작에도 생성 그룹 유지 확인
- 모바일 웹 초대 링크/Garmin 설정 복사 패널 정적 검증 통과
- `smoke-simulator.ps1` 구문 검증 통과
- 시뮬레이터 미실행 상태에서 `smoke-simulator.ps1`가 실행 안내 메시지로 종료됨 확인
- 배포 후보 설정 검증 통과
- SQLite 저장소 전환 후 API 재시작 유지 검증 통과
- 낮은 Java heap 빌드 경로로 Edge 840 SDK 빌드 통과
- 그룹 만료, 공유 세션 만료, cleanup 검증 통과
- 릴리스 후보 검증 스크립트 통과
- `.\scripts\validate-release.ps1 -WithSdk` 통과
- 릴리스 게이트 기준 Edge 540/840/1040/1050/550/850 전체 SDK 빌드 통과

### Fixture Coverage

| caseId | 상태 |
|---|---|
| `happy_path` | 정상 |
| `empty_group` | empty |
| `network_timeout` | timeout |
| `no_gps` | no GPS |
| `no_target` | no target |
| `no_phone_offline` | no phone |
| `server_error` | server error |
| `stale_rider` | stale rider |
| `friends_hidden` | friends hidden |
| `display_off` | off mode |

### 미실행

- Device Simulator 수동 화면 검증은 미실행
- 시뮬레이터 smoke 스크립트는 추가되었으나 현재 세션에서는 simulator 미실행 안내까지만 확인

### 자체 리뷰 메모

- 손상된 settings XML과 런타임 문자열 인코딩 리스크를 정리했다.
- 하네스가 XML 리소스와 settings/property 계약을 직접 검사하도록 강화했다.
- `scripts/build-ciq.ps1`로 SDK 설치 후 바로 빌드할 수 있게 준비했다.
- `webapp/` mock 프로토타입으로 보기 전용 Team View와 위치 공유 시작/중지를 분리했다.
- `backend/server.mjs` 로컬 API와 모바일 웹 fetch 연결을 추가했다.
- launcher icon PNG, 색상 상수, settings list backing value 문제를 실제 빌드로 확인하고 수정했다.
- `GeoMath.normalizeBearing()`의 float `%` 런타임 crash를 시뮬레이터 로그로 확인하고 수정했다.
- `SclApiClient`가 `Communications.makeWebRequest()`로 로컬 API 계약을 조회할 수 있는 구조를 추가했다.
- API 요청 pending timeout, URL trailing slash 정리, 서버 오류/empty/synced 결과 매핑을 빌드로 확인했다.
- 로컬 API에 그룹 생성과 초대 링크, 보기/공유 access key를 추가하고 하네스로 정상/실패 흐름을 확인했다.
- 로컬 API 저장소를 `data/scl-store.json` 기본값으로 추가하고 검증에서는 `build/api-validation-store.json`을 사용하도록 분리했다.
- `scripts/smoke-simulator.ps1`로 simulator가 실행 중일 때 `monkeydo` smoke와 최근 로그 패턴 검사를 수행할 수 있게 했다.
- `package.json`, `Dockerfile`, `.env.example`와 `scripts/validate-deploy-config.ps1`를 추가해 단일 Node/Docker 배포 후보를 검증했다.
- 기본 저장소를 SQLite로 바꾸고, Garmin SDK 빌드의 1GB 초기 heap 문제를 `build-ciq.ps1`에서 우회했다.
- 실제 그룹 조회의 자동 생성 경로를 막고 만료/cleanup 상태 코드를 하네스에서 검증했다.
