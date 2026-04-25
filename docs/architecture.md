# Garmin SCL 아키텍처

## 앱 형태

1차 MVP는 두 표면으로 나눈다.

- Garmin Edge: Connect IQ `datafield`
- 휴대폰: 링크 기반 모바일 웹앱

Garmin Edge는 라이딩 중 빠른 확인에 집중하고, 모바일 웹앱은 Wahoo/비Garmin 사용자의 위치 공유와 도착 후 팀원 위치 확인에 집중한다.

## 전체 흐름

```text
Garmin rider
  Edge Data Field
  -> Phone Bridge
  -> SCL Backend
  -> Group Location Store

Wahoo / Other rider
  Mobile Web Team View
  -> Phone GPS
  -> SCL Backend
  -> Group Location Store

Arrived rider
  Mobile Web Team View
  -> view group only
  -> no own location upload unless sharing is on
```

## Garmin 모듈 구조

```text
SclDataFieldView
  -> AppState
  -> SettingsStore
  -> MockGroupLocationClient
  -> ModeController
       -> MapModeRenderer
       -> TargetDistanceRenderer
       -> OffModeRenderer
```

## 모바일 웹 모듈 구조

```text
webapp/
  index.html  shell and controls
  styles.css  mobile-first visual system
  app.js      mock group rendering, view/share state, battery mode
```

모바일 웹은 MVP에서 정적 파일로 시작한다. 이후 실제 서버가 붙으면 `app.js`의 mock group을 API client로 교체한다.

## 레이아웃 전략

Garmin:

- Edge 540/840: small, 246 x 322
- Edge 1040: medium, 282 x 470
- Edge 550/850: large, 420 x 600
- Edge 1050: xlarge, 480 x 800

모바일 웹:

- 360px 폭의 작은 스마트폰을 최소 기준으로 둔다.
- 지도 영역은 정사각형 canvas로 유지한다.
- 보기/공유 버튼은 엄지로 누르기 쉬운 하단 근처에 둔다.

## 배터리 정책

- 위치 공유는 사용자가 명시적으로 켠 경우에만 시작한다.
- 보기 전용은 자신의 위치를 업로드하지 않는다.
- 일반 모드 기본 전송 주기는 10~30초 범위로 둔다.
- 절약 모드는 30~60초 범위로 둔다.
- 정지 중, 배터리 부족, 백그라운드 상태에서는 자동으로 주기를 늘린다.
- 60초 이상 오래된 위치는 stale로 표시한다.

## 상태 모델

- `DisplayMode`: map, target, off
- `SyncState`: idle, syncing, synced, empty, stale, timeout, no_gps, no_phone, server_error
- `MobileViewState`: viewing, hidden
- `MobileShareState`: off, sharing, paused, expired
- `RiderModel`: id, name, lat/lon, speed, heading, stale
- `TargetGap`: distance, bearing, ahead/behind, eta delta
