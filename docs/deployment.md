# 배포 후보 메모

Garmin SCL MVP 서버는 현재 Node 내장 모듈만 사용한다. `backend/server.mjs`가 API와 `webapp/` 정적 파일을 함께 제공하므로, 1차 배포 후보는 단일 Node 서비스 또는 Docker 컨테이너로 충분하다.

## 환경 변수

```powershell
$env:HOST = "0.0.0.0"
$env:PORT = "8787"
$env:SCL_DATA_PATH = "data/scl-store.db"
npm start
```

- `HOST`: 로컬 개발은 `127.0.0.1`, 컨테이너/호스팅은 `0.0.0.0`
- `PORT`: 플랫폼이 주입하는 포트를 우선 사용
- `SCL_DATA_PATH`: 그룹, 초대 key, 공유 세션, 최근 위치 저장 파일. 기본값은 SQLite DB인 `data/scl-store.db`다. `.json` 확장자를 지정하면 이전 JSON 저장소 호환 모드로 동작한다.

## Docker 실행 후보

```powershell
docker build -t garmin-scl:0.2.0-alpha .
docker run --rm -p 8787:8787 -v ${PWD}\data:/data garmin-scl:0.2.0-alpha
```

`data/scl-store.db`에는 access key와 위치 데이터가 포함될 수 있으므로 커밋하지 않는다.

## 검증

```powershell
.\scripts\validate-deploy-config.ps1
.\scripts\run-harness.ps1
```

현재 검증은 배포 설정 파일과 로컬 API 동작을 확인한다. 실제 클라우드 배포, HTTPS, 운영 인증, 영구 DB 연결은 다음 단계다.
