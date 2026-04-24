# Garmin SCL MVP 요구사항

## 제품 목표

로드자전거 라이딩 중 Garmin Edge 화면에서 동료 라이더 정보를 확인한다. 직접 기기 간 통신이 아니라 휴대폰/서버 경유 위치 동기화를 전제로 한다.

## 핵심 기능

### 지도 모드
- 내 위치를 중심으로 동료 라이더를 상대 위치 마커로 표시한다.
- 친구 마커는 설정에서 켜고 끌 수 있다.
- 친구 데이터가 없으면 empty state를 보여준다.
- GPS, 휴대폰, 서버 연결이 끊기면 degraded UI를 보여준다.

### 특정인 거리 모드
- 선택된 대상 1명과의 거리 차이를 표시한다.
- 앞/뒤 여부를 표시한다.
- m 또는 km 단위로 거리 값을 표시한다.
- 추정 도달 시간 차이를 계산할 수 있는 구조를 둔다.
- 대상이 없거나 끊긴 경우 안내 문구를 표시한다.

### 설정
- 표시 모드: 지도 모드, 특정인 거리 모드, 끔
- 친구 표시 on/off
- 비교 대상 선택
- 갱신 옵션: 빠름, 기본, 절전, mock timeout, mock offline
- 설정값은 `Application.Properties`를 통해 재실행 후 유지되도록 설계한다.

## 실패 상태

- no GPS
- no phone
- timeout
- server error
- empty riders
- no target
- stale rider
- friends hidden

## 완료 기준

- mock 데이터로 지도 모드와 특정인 거리 모드가 재현된다.
- 정상 흐름 1개와 실패/저하 흐름 3개 이상이 하네스로 검증된다.
- README, CHANGELOG, docs, 릴리스 노트, Obsidian 작업로그가 한국어로 남는다.
