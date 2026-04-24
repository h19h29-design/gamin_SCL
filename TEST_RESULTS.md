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
