# Claude Code 격리 환경 - 빠른 시작 가이드

## 1분 안내

### 전제조건 확인
```bash
# WSL2 Ubuntu 터미널
docker --version       # Docker 설치 확인
docker-compose --version  # Docker Compose 설치 확인
```

### 설정 (5분)

```bash
# 1. 현재 디렉토리에서 파일 확인
ls -la Dockerfile docker-compose.yml run-claude-env.sh

# 2. API 키 설정
export ANTHROPIC_API_KEY='sk-...'

# 3. 자동 실행 스크립트 실행
chmod +x run-claude-env.sh
./run-claude-env.sh
```

### 사용 시작

```bash
# 컨테이너 접속
docker compose exec claude-code /bin/bash

# Claude Code 확인
claude --version

# 예: 현재 디렉토리에서 파일 읽기
claude read projects/my-app/src/main.ts

# 예: 파일 수정
claude edit projects/my-app/src/main.ts
```

---

## 주요 명령어

| 명령어 | 설명 |
|--------|------|
| `./run-claude-env.sh` | 자동 빌드 및 시작 |
| `docker-compose up -d` | 컨테이너 백그라운드 시작 |
| `docker-compose down` | 컨테이너 종료 및 제거 |
| `docker-compose exec claude-code /bin/bash` | 컨테이너 접속 |
| `docker-compose logs -f claude-code` | 실시간 로그 확인 |
| `docker ps` | 실행 중인 컨테이너 확인 |

---

## 예제 사용 시나리오

### 시나리오 1: 프로젝트 코드 분석

```bash
# 1. 컨테이너 접속
docker-compose exec claude-code /bin/bash

# 2. 프로젝트 디렉토리로 이동
cd /workspace/projects/my-app

# 3. Claude Code로 파일 분석
claude read src/utils.ts
claude grep "function calculateTotal" src/

# 4. 종료
exit
```

### 시나리오 2: 코드 수정 및 저장

```bash
# 1. 컨테이너 접속
docker-compose exec claude-code /bin/bash

# 2. 파일 수정
claude edit projects/my-app/src/main.ts

# 3. 변경사항 확인 (호스트에서도 확인 가능)
cat /workspace/projects/my-app/src/main.ts

# 4. 종료
exit

# 5. 호스트에서 변경사항 확인
cat ./projects/my-app/src/main.ts
```

### 시나리오 3: 네트워크 보안 확인

```bash
# 1. 컨테이너 접속
docker-compose exec claude-code /bin/bash

# 2. 방화벽 규칙 확인
ufw status
ufw show added

# 3. 허용된 통신만 가능 확인
curl https://api.anthropic.com/health  # ✓ 작동
curl https://example.com               # ✗ 차단됨

# 4. DNS 확인
nslookup api.anthropic.com

# 5. 종료
exit
```

---

## 일반적인 오류 및 해결

### 오류: "Docker daemon이 응답하지 않음"
```bash
# 해결
sudo usermod -aG docker $USER
newgrp docker
```

### 오류: "API 키를 찾을 수 없음"
```bash
# 해결
export ANTHROPIC_API_KEY='your-key-here'
docker-compose restart
```

### 오류: "네트워크 연결 실패"
```bash
# 해결
docker-compose exec claude-code ufw allow out 443/tcp
docker-compose restart
```

---

## 도움말

- 상세 설정 정보: [SECURITY-SETUP.md](./SECURITY-SETUP.md)
- 네트워크 격리 상세: [SECURITY-SETUP.md#네트워크-보안-상세-설명](./SECURITY-SETUP.md#네트워크-보안-상세-설명)
- Claude Code 공식 문서: https://github.com/anthropics/claude-code
