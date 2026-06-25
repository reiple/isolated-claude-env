# Claude Code 격리 보안 환경

Windows 11의 WSL2 환경에서 Docker를 사용하여 **Claude Code를 완전히 격리된 상태로 안전하게 실행**하기 위한 프로덕션급 보안 환경입니다.

## 🔒 보안 특징

- **네트워크 격리**: Docker 격리 네트워크 (`claude-isolated`)에서 실행
- **방화벽 규칙**: UFW를 통한 엄격한 인바운드/아웃바운드 필터링
  - ✅ 아웃바운드: HTTPS(443), DNS(53)만 허용
  - ✅ 인바운드: 완전 차단 (로컬호스트 제외)
- **리소스 제한**: CPU 및 메모리 사용량 제한으로 DoS 공격 방지
- **파일 격리**: 명시된 볼륨만 마운트 (프로젝트 디렉토리만 접근 가능)
- **API 필터링**: iptables 기반 도메인 필터링 (api.anthropic.com만 허용)

## 📋 요구사항

### 시스템
- **OS**: Windows 11 (WSL2 지원)
- **WSL2**: Ubuntu 20.04 LTS 이상
- **Docker**: 설치 필요
- **Docker Compose**: v1.29 이상 또는 Docker Desktop

### 개발 환경
- **Node.js**: 20.x (자동 설치됨)
- **Git**: 자동 설치됨
- **Claude Code API Key**: Anthropic 콘솔에서 생성

## ⚡ 빠른 시작

### 1단계: 환경 준비 (5분)

```bash
# WSL2 Ubuntu 터미널에서
# 1. Docker 설치
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
newgrp docker

# 2. Docker Compose 설치 (필요시)
sudo apt-get install docker-compose

# 3. API 키 설정
export ANTHROPIC_API_KEY='sk-...'
```

### 2단계: 자동 실행 (1분)

```bash
# 프로젝트 디렉토리에서
chmod +x run-claude-env.sh
./run-claude-env.sh
```

### 3단계: Claude Code 사용

```bash
# 컨테이너 접속
docker-compose exec claude-code /bin/bash

# Claude Code 명령어 사용
claude --version
claude read projects/my-app/src/main.ts
claude edit projects/my-app/src/app.ts
```

## 📁 파일 구조

```
.
├── Dockerfile                 # 컨테이너 이미지 정의
├── docker-compose.yml         # 네트워크 및 볼륨 설정
├── init-network.sh           # 방화벽 규칙 초기화 스크립트
├── run-claude-env.sh         # 자동 빌드 및 실행 스크립트
├── Makefile                   # 편의 명령어
├── .dockerignore             # Docker 빌드 제외 파일
├── .env.example              # 환경 변수 템플릿
├── README.md                 # 이 파일
├── QUICKSTART.md             # 빠른 시작 가이드
├── SECURITY-SETUP.md         # 상세 보안 설정 가이드
└── projects/                 # 프로젝트 소스 코드 (마운트됨)
    └── my-app/
        └── src/
```

## 🚀 주요 명령어

### Make 사용 (권장)

```bash
make help              # 모든 명령어 확인
make setup             # 환경 설정 및 시작
make start             # 컨테이너 시작
make stop              # 컨테이너 중지
make shell             # 컨테이너 접속
make logs              # 로그 확인
make security-check    # 보안 설정 확인
make clean             # 모든 것 제거
```

### Docker Compose 직접 사용

```bash
docker-compose build        # 이미지 빌드
docker-compose up -d        # 컨테이너 시작
docker-compose down         # 컨테이너 중지 및 제거
docker-compose exec claude-code /bin/bash  # 셸 접속
docker-compose logs -f      # 실시간 로그
```

## 🔍 네트워크 보안 상세

### 아키텍처

```
┌─────────────────────────────────────┐
│   Windows 11 Host                   │
│                                     │
│   ┌────────────────────────────┐    │
│   │  WSL2 (Ubuntu 22.04)       │    │
│   │                            │    │
│   │  ┌──────────────────────┐  │    │
│   │  │  Docker 컨테이너     │  │    │
│   │  │  (격리된 네트워크)   │  │    │
│   │  │                      │  │    │
│   │  │  ✓ Out: 443/TCP ─→   │  │    │
│   │  │    api.anthropic.com  │  │    │
│   │  │                      │  │    │
│   │  │  ✓ Out: 53/UDP ─→   │  │    │
│   │  │    DNS 쿼리          │  │    │
│   │  │                      │  │    │
│   │  │  ✗ In: 모두 차단     │  │    │
│   │  └──────────────────────┘  │    │
│   │                            │    │
│   └────────────────────────────┘    │
│                                     │
└─────────────────────────────────────┘
```

### 방화벽 규칙

| 방향 | 프로토콜 | 포트 | 목적 | 상태 |
|------|---------|------|------|------|
| 아웃 | TCP | 443 | HTTPS (API) | ✅ 허용 |
| 아웃 | UDP | 53 | DNS | ✅ 허용 |
| 아웃 | TCP | 53 | DNS | ✅ 허용 |
| 아웃 | ALL | lo | 루프백 | ✅ 허용 |
| 인 | ALL | * | 모든 인바운드 | ❌ 차단 |

## 📝 사용 예제

### 예제 1: 코드 읽기

```bash
docker-compose exec claude-code /bin/bash

cd /workspace/projects
claude read src/utils.ts
```

### 예제 2: 코드 수정

```bash
docker-compose exec claude-code /bin/bash

cd /workspace/projects
claude edit src/main.ts

# 변경사항은 자동으로 호스트에 동기화됨
```

### 예제 3: 보안 확인

```bash
docker-compose exec claude-code /bin/bash

# 방화벽 상태 확인
ufw status

# 현재 규칙 확인
ufw show added

# Anthropic API 통신 테스트
curl -I https://api.anthropic.com/

# 외부 사이트 접근 차단 확인
curl https://example.com  # 실패 예상
```

## 🛠️ 트러블슈팅

### Docker 권한 오류

```bash
# 해결
sudo usermod -aG docker $USER
newgrp docker
```

### API 키 인식 안 됨

```bash
# 해결
export ANTHROPIC_API_KEY='sk-...'
docker-compose restart
docker-compose exec claude-code printenv ANTHROPIC_API_KEY
```

### 네트워크 연결 실패

```bash
# 해결
docker-compose exec claude-code ufw show added
docker-compose exec claude-code ufw allow out 443/tcp
docker-compose restart
```

### 볼륨 권한 오류

```bash
# 해결
chmod -R 777 ./projects
```

상세한 트러블슈팅은 [SECURITY-SETUP.md](./SECURITY-SETUP.md#트러블슈팅)를 참고하세요.

## 📚 상세 문서

- **[QUICKSTART.md](./QUICKSTART.md)** - 5분 안내 및 예제
- **[SECURITY-SETUP.md](./SECURITY-SETUP.md)** - 전체 보안 설정 상세 가이드
  - 환경 구성 도표
  - 각 파일 상세 설명
  - 네트워크 격리 원리
  - 방화벽 규칙 설명
  - 고급 보안 설정

## 🔐 보안 체크리스트

초기 설정 후 다음을 확인하세요:

```bash
# 1. 컨테이너 실행 확인
docker ps | grep claude-code-secure

# 2. 격리 네트워크 사용 확인
docker inspect claude-code-secure | grep NetworkMode

# 3. UFW 방화벽 활성화 확인
docker-compose exec claude-code ufw status

# 4. 포트 제한 확인
docker-compose exec claude-code ufw show added

# 5. 리소스 제한 확인
docker stats --no-stream

# 6. 볼륨 마운트 확인
docker inspect claude-code-secure | grep -A 10 Mounts
```

또는 한 번에 확인:

```bash
make security-check
```

## 🚨 알려진 제한사항

1. **Windows 경로 변환**: WSL2에서 `C:\path\to\project`는 `/mnt/c/path/to/project`로 접근
2. **파일 퍼미션**: Windows와 Linux의 파일 권한이 다를 수 있음 (필요시 `chmod` 사용)
3. **성능**: WSL2 디스크 I/O가 네이티브 Linux보다 느릴 수 있음
4. **포트 포워딩**: 컨테이너 내 서버는 호스트에서 직접 접근 불가 (필요시 포트 매핑 추가)

## 💡 팁

- **자동 재시작**: `docker-compose.yml`에 `restart_policy: always` 추가 가능
- **커스텀 포트**: Docker 포트 매핑이 필요하면 `docker-compose.yml` 수정
- **프록시**: 회사 네트워크 뒤에 있다면 `.env.example`의 프록시 설정 활용
- **로그**: 문제 진단을 위해 항상 `make logs` 확인

## 📞 지원

- Claude Code 공식 문서: https://github.com/anthropics/claude-code
- Anthropic API 문서: https://docs.anthropic.com
- 버그 보고: 해당 GitHub 리포지토리

## 📄 라이선스

이 설정은 MIT 라이선스 하에 배포됩니다.

---

**버전**: 1.0  
**마지막 업데이트**: 2026-06-25

