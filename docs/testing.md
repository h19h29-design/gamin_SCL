# Garmin SCL 테스트 방법

## SDK 없는 검증

PowerShell에서 실행한다.

```powershell
.\scripts\run-harness.ps1
```

반복 실행:

```powershell
.\scripts\run-harness.ps1 -Repeat 5
```

검증 항목:

- 필수 파일과 폴더 존재
- manifest 대상 기기 등록
- Monkey C 핵심 모듈 존재
- fixture JSON 구조와 값 범위
- 정상 흐름 거리 계산
- timeout/no GPS/no target/empty 상태
- 비밀값 하드코딩 패턴

## SDK 빌드 검증

Garmin Connect IQ SDK와 developer key가 있는 로컬에서만 실행한다.

```powershell
$env:CIQ_HOME = "C:\Garmin\ConnectIQ"
.\scripts\run-harness.ps1 -WithSdk -Device edge840
```

## 수동 시뮬레이터 체크리스트

- Edge 840 기준 지도 모드가 뜬다.
- Lee/Kim mock rider가 지도에 표시된다.
- 친구 표시 off에서 empty/숨김 상태가 나온다.
- 특정인 거리 모드에서 Lee 거리와 앞/뒤가 표시된다.
- target 없음에서 안내 문구가 나온다.
- timeout refreshProfile에서 서버 응답 지연 메시지가 나온다.
- no GPS 상태에서 앱이 멈추지 않는다.
- 재실행 후 설정값이 유지된다.

## 현재 검증 한계

현재 작업 환경에는 Connect IQ SDK가 없어 `monkeyc` 빌드는 선택 검증으로 남아 있다. SDK 설치 후 첫 빌드에서 API 이름과 리소스 문법 보정이 필요할 수 있다.
