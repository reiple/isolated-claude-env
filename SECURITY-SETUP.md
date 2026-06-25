# Claude Code 격리 보안 환경 설정 가이드

## 개요

이 문서는 Windows 11의 WSL2 환경에서 Docker를 사용하여 Claude Code를 완전히 격리된 상태로 안전하게 실행하는 방법을 설명합니다.

---

## 목차

1. [환경 구성](#환경-구성)
2. [파일 설명](#파일-설명)
3. [설치 및 실행](#설치-및-실행)
4. [네트워크 보안 상세 설명](#네트워크-보안-상세-설명)
5. [볼륨 마운트 설명](#볼륨-마운트-설명)
6. [트러블슈팅](#트러블슈팅)

---

## 환경 구성

### 시스템 요구사항

```
┌─────────────────────────────────┐
│   Windows 11 Host OS            │
│  (WSL2 Hyper-V 기반 가상화)      │
└──────────────┬──────────────────┘
               │
┌──────────────▼──────────────────┐
│   WSL2 Linux 배포판             │
│  (Ubuntu 20.04 LTS 이상)         │
│  - Docker 설치 필요              │
│  - docker-compose 설치 필요      │
└──────────────┬──────────────────┘
               │
┌──────────────▼──────────────────┐
│   Docker 컨테이너               │
│  (격리된 실행 환경)             │
│  ├─ Ubuntu 22.04                │
│  ├─ Node.js 20.x                │
│  ├─ Claude Code CLI             │
│  └─ 네트워크 격리 규칙          │
└─────────────────────────────────┘
```

### 필수 소프트웨어

- **Windows 11**: WSL2 지원 (버전 2004 이상)
- **WSL2**: 경량 Linux 배포판 설치 필요
  ```powershell
  # PowerShell (관리자 권한)
  wsl --install -d Ubuntu-22.04
  ```

- **Docker**: WSL2 내에서 설치
  ```bash
  # WSL2 터미널 내
  curl -fsSL https://get.docker.com -o get-docker.sh
  sudo sh get-docker.sh
  sudo usermod -aG docker $USER
  ```

---

## 파일 설명

### 1. **Dockerfile**

**목적**: Claude Code 실행 환경을 정의하는 컨테이너 이미지 구성

**주요 특징**:
- **기본 이미지**: Ubuntu 22.04 (경량 경량화됨)
- **설치 패키지**:
  ```dockerfile
  - curl, wget: 파일 다운로드
  - git: 버전 관리
  - ca-certificates: SSL/TLS 인증서
  - iptables, ufw: 네트워크 방화벽
  - build-essential: C/C++ 컴파일 도구
  - python3: Python 지원
  ```

- **Node.js 설치**: 버전 20.x (최신 LTS)
- **Claude Code CLI**: npm을 통해 전역 설치
- **초기화 스크립트**: 컨테이너 시작 시 네트워크 규칙 적용

**이미지 크기**: ~800MB (경량화됨)

---

### 2. **init-network.sh**

**목적**: 컨테이너 내부에서 네트워크 격리 규칙을 적용하는 초기화 스크립트

#### 작동 원리 (5단계)

```bash
┌─────────────────────────────────────────────┐
│ [1단계] UFW 방화벽 초기화                     │
│         ↓ UFW 활성화 (처음이면 활성화)       │
├─────────────────────────────────────────────┤
│ [2단계] 기본 정책 설정                       │
│         ├─ 인바운드: 모두 거부 (DENY)       │
│         └─ 아웃바운드: 모두 허용 (ALLOW)    │
├─────────────────────────────────────────────┤
│ [3단계] 필수 포트만 허용                     │
│         ├─ 443/TCP (HTTPS) → Anthropic API │
│         └─ 53/UDP, 53/TCP (DNS) → 도메인   │
├─────────────────────────────────────────────┤
│ [4단계] 루프백 인터페이스 허용               │
│         └─ 127.0.0.1 통신 (localhost)      │
├─────────────────────────────────────────────┤
│ [5단계] iptables 추가 규칙 (DNS 필터링)      │
│         └─ 도메인 기반 패킷 검사             │
└─────────────────────────────────────────────┘
```

**허용 트래픽 요약**:
```
✓ 아웃바운드:
  - HTTPS (포트 443) → api.anthropic.com 통신
  - DNS (포트 53)    → 도메인 해석
  - 루프백           → 로컬호스트 간 통신

✗ 차단 트래픽:
  - 모든 인바운드 연결 (로컬호스트 제외)
  - 기타 모든 아웃바운드 포트
```

---

### 3. **docker-compose.yml**

**목적**: Docker 컨테이너 및 네트워크 설정을 통합 관리

#### 주요 섹션

**A. 서비스 설정 (claude-code)**
```yaml
services:
  claude-code:
    build: ./Dockerfile       # 이미지 빌드
    container_name: claude-code-secure
    networks: [claude-isolated]  # 격리 네트워크 사용
```

**B. 볼륨 마운트**
```yaml
volumes:
  - ./projects:/workspace/projects     # 프로젝트 소스 (읽기/쓰기)
  - ~/.claude:/root/.claude            # Claude 설정 (선택)
  - ./init-network.sh:/init-scripts/   # 초기화 스크립트
```

**C. 네트워크 격리**
```yaml
networks:
  claude-isolated:
    driver: bridge              # 격리 브리지 네트워크
    ipam:
      config:
        - subnet: 172.25.0.0/16 # 프라이빗 서브넷
```

**D. 보안 옵션**
```yaml
security_opt:
  - apparmor=docker-default    # AppArmor 프로필 적용
deploy:
  resources:
    limits:
      cpus: '2'
      memory: 2G               # 리소스 제한으로 DoS 방지
```

**E. 환경 변수**
```yaml
environment:
  - ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}  # 호스트에서 주입
```

---

### 4. **run-claude-env.sh**

**목적**: 컨테이너 빌드 및 실행을 자동화하는 스크립트

#### 실행 순서

| 단계 | 작업 | 확인 사항 |
|------|------|---------|
| 1 | 전제조건 확인 | Docker, Docker Compose, 필수 파일 |
| 2 | 디렉토리 생성 | `./projects` 디렉토리 생성 |
| 3 | 환경 변수 확인 | ANTHROPIC_API_KEY 설정 확인 |
| 4 | 이미지 빌드 | Docker 이미지 컴파일 (1-2분) |
| 5 | 네트워크 확인 | 격리 네트워크 존재 여부 확인 |
| 6 | 컨테이너 시작 | Docker 컨테이너 실행 |

**사용 방법**:
```bash
# WSL2 터미널에서
bash run-claude-env.sh
```

---

## 설치 및 실행

### 빠른 시작 (5분)

#### 1단계: WSL2 준비

```powershell
# Windows PowerShell (관리자)
wsl --install -d Ubuntu-22.04
```

#### 2단계: WSL2 내 Docker 설치

```bash
# WSL2 Ubuntu 터미널
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER

# 현재 세션 적용
newgrp docker
```

#### 3단계: 파일 준비

현재 디렉토리에 다음 파일 확인:
- `Dockerfile`
- `docker-compose.yml`
- `init-network.sh`
- `run-claude-env.sh`

#### 4단계: API 키 설정

```bash
# WSL2 터미널
export ANTHROPIC_API_KEY='sk-...'

# 또는 .env 파일 생성
echo "ANTHROPIC_API_KEY=sk-..." > .env
```

#### 5단계: 자동 실행

```bash
# 실행 권한 부여
chmod +x run-claude-env.sh

# 실행
./run-claude-env.sh
```

#### 6단계: 컨테이너 접속

```bash
# 컨테이너 진입
docker-compose exec claude-code /bin/bash

# 이제 Claude Code 사용 가능
claude --help
claude <command> [options]
```

---

### 수동 실행 (고급)

```bash
# 1. 이미지 빌드
docker-compose build --no-cache

# 2. 컨테이너 시작
docker-compose up -d

# 3. 컨테이너 접속
docker-compose exec claude-code /bin/bash

# 4. Claude Code 테스트
claude --version

# 5. 종료
docker-compose down
```

---

## 네트워크 보안 상세 설명

### 네트워크 격리 아키텍처

```
┌─────────────────────────────────────┐
│  호스트 시스템 (Windows 11 + WSL2)   │
│                                     │
│  ┌───────────────────────────────┐  │
│  │  Docker 격리 네트워크          │  │
│  │  (172.25.0.0/16)             │  │
│  │                               │  │
│  │  ┌─────────────────────────┐  │  │
│  │  │ Claude Code 컨테이너    │  │  │
│  │  │                         │  │  │
│  │  │  UFW 방화벽 규칙:       │  │  │
│  │  │  ├─ ✓ Out: 443/TCP     │  │  │
│  │  │  ├─ ✓ Out: 53/UDP|TCP  │  │  │
│  │  │  ├─ ✓ Lo: 127.0.0.1    │  │  │
│  │  │  └─ ✗ 모두: 인바운드    │  │  │
│  │  └─────────────────────────┘  │  │
│  │                               │  │
│  └───────────────────────────────┘  │
│                  │                  │
│         ┌─────────┴──────────┐      │
│         ▼                    ▼      │
│    [인터넷 (제한됨)]  [로컬 드라이브] │
│         │                          │
│    API 요청만                    볼륨 마운트 │
│    - api.anthropic.com             │
│    - DNS 쿼리                      │
│                                     │
└─────────────────────────────────────┘
```

### UFW 방화벽 규칙 상세

#### 규칙 1: 기본 정책
```bash
ufw default deny incoming    # 모든 인바운드 거부
ufw default allow outgoing   # 모든 아웃바운드 허용 (나중에 필터링)
```

**이유**: 외부에서의 무단 접근을 원천 차단

#### 규칙 2: HTTPS 포트 (443)
```bash
ufw allow out 443/tcp comment 'Anthropic API HTTPS'
```

**필요성**: 
```
Claude Code ← HTTPS (443) ← api.anthropic.com
                           └─ 암호화된 API 통신
```

#### 규칙 3: DNS 포트 (53)
```bash
ufw allow out 53/udp comment 'DNS UDP'
ufw allow out 53/tcp comment 'DNS TCP'
```

**필요성**:
```
도메인명 해석: api.anthropic.com → 223.23.23.42
                    ↓
            DNS 쿼리 (포트 53)
                    ↓
            응답: IP 주소
```

#### 규칙 4: 루프백 인터페이스 (lo)
```bash
ufw allow in lo   # 127.0.0.1만 허용
```

**필요성**:
```
localhost:3000 ← 로컬 개발 서버
localhost:5000 ← 로컬 API
    ↓
127.0.0.1 통신 (루프백)
```

### iptables를 통한 심화 필터링

**선택사항이지만 권장**: 도메인 기반 패킷 필터링

```bash
# 규칙: api.anthropic.com으로 가는 443 포트만 허용
iptables -A OUTPUT -p tcp --dport 443 \
  -m string --string "api.anthropic.com" --algo bm -j ACCEPT

# 그 외 모든 443 포트 차단
iptables -A OUTPUT -p tcp --dport 443 -j DROP
```

**작동 방식**:
```
패킷 전송 시도
    ↓
포트 확인: 443인가? ─ 아니오 → 통과
    ↓ 예
도메인 확인: api.anthropic.com인가?
    ↓                      ↓
   예: ACCEPT         아니오: DROP
```

---

## 볼륨 마운트 설명

### 마운트 구조

```
호스트 (WSL2)              컨테이너 (Docker)
─────────────              ──────────────
./projects/      ──────→  /workspace/projects/
                  (읽기/쓰기)
                  ← ────→

~/.claude/       ──────→  /root/.claude/
                  (선택)
```

### 볼륨 마운트 상세

#### 1. 프로젝트 볼륨 (필수)
```yaml
volumes:
  - ./projects:/workspace/projects
```

**효과**:
- 호스트의 `projects` 디렉토리가 컨테이너의 `/workspace/projects`에 마운트됨
- Claude Code가 로컬 파일을 읽고 수정 가능
- 변경사항은 호스트에 실시간 반영

**예시**:
```bash
# 호스트 WSL2에서
./projects/my-app/src/main.ts

# 컨테이너 내에서
/workspace/projects/my-app/src/main.ts

# 같은 파일! (바뀐 사항 동기화)
```

#### 2. Claude 설정 볼륨 (선택)
```yaml
volumes:
  - ~/.claude:/root/.claude
```

**효과**:
- Claude Code의 설정 파일 동기화 (선택사항)
- API 키, 프로필 등 유지

#### 3. 초기화 스크립트 (내부 사용)
```yaml
volumes:
  - ./init-network.sh:/init-scripts/init-network.sh
```

**효과**:
- 컨테이너 시작 시 네트워크 규칙 적용

---

## 트러블슈팅

### 문제 1: Docker 명령어 권한 오류

**증상**:
```
Got permission denied while trying to connect to Docker daemon
```

**원인**: 현재 사용자가 docker 그룹에 속하지 않음

**해결**:
```bash
# docker 그룹에 사용자 추가
sudo usermod -aG docker $USER

# 현재 세션 업데이트
newgrp docker

# 또는 로그아웃 후 다시 로그인
```

---

### 문제 2: 컨테이너 내 네트워크 연결 실패

**증상**:
```bash
$ curl https://api.anthropic.com
curl: (7) Failed to connect to api.anthropic.com port 443
```

**원인**: UFW 방화벽이 포트 443을 차단하고 있음

**확인 및 해결**:
```bash
# 컨테이너 내에서 방화벽 규칙 확인
docker-compose exec claude-code ufw show added

# 443 포트가 없으면 수동으로 추가
docker-compose exec claude-code \
  ufw allow out 443/tcp comment 'HTTPS'

# 재적용
docker-compose restart claude-code
```

---

### 문제 3: 볼륨 마운트 권한 오류

**증상**:
```
Permission denied: projects/file.txt
```

**원인**: 호스트와 컨테이너의 UID/GID 불일치

**해결**:
```bash
# 호스트에서 권한 수정
chmod -R 777 ./projects

# 또는 docker-compose.yml에 사용자 지정
services:
  claude-code:
    user: "1000:1000"  # 호스트 UID:GID
```

---

### 문제 4: ANTHROPIC_API_KEY 인식 안 됨

**증상**:
```bash
$ claude --version
Error: API key not found
```

**원인**: 환경 변수 미설정

**확인 및 해결**:
```bash
# 호스트 WSL2에서 설정 확인
echo $ANTHROPIC_API_KEY

# 미설정이면 설정
export ANTHROPIC_API_KEY='sk-...'

# 컨테이너에서 다시 확인
docker-compose exec claude-code printenv ANTHROPIC_API_KEY

# 여전히 미설정이면 컨테이너 재시작
docker-compose down
docker-compose up -d
```

---

### 문제 5: 컨테이너가 시작 후 즉시 종료됨

**증상**:
```
claude-code-secure exited with code 0
```

**원인**: 초기화 스크립트 오류 또는 네트워크 설정 실패

**확인 및 해결**:
```bash
# 로그 확인
docker-compose logs claude-code

# 상세 로그 보기
docker-compose logs -f claude-code

# 초기화 스크립트 수동 실행으로 오류 확인
docker-compose exec claude-code /init-scripts/init-network.sh
```

---

## 보안 체크리스트

- [ ] Docker 컨테이너가 `claude-isolated` 네트워크에서 실행 중
- [ ] UFW 방화벽 활성화: `docker-compose exec claude-code ufw status`
- [ ] 443/TCP 아웃바운드만 허용: `docker-compose exec claude-code ufw show added`
- [ ] 프로젝트 볼륨만 마운트됨: `docker-compose exec claude-code ls /workspace`
- [ ] ANTHROPIC_API_KEY 설정됨: `docker-compose exec claude-code printenv ANTHROPIC_API_KEY`
- [ ] 컨테이너가 특정 리소스(CPU, 메모리)로 제한됨: `docker stats`

---

## 추가 보안 강화 (선택)

### 1. SELinux 활성화 (Linux 호스트에만)
```yaml
security_opt:
  - selinux=type:spc_t
```

### 2. 읽기 전용 루트 파일시스템
```yaml
read_only: true
tmpfs:
  - /tmp
  - /run
```

### 3. 특정 시스템 콜만 허용 (Seccomp)
```yaml
security_opt:
  - seccomp:unconfined
```

---

## 참고 자료

- [Docker Security Best Practices](https://docs.docker.com/engine/security/)
- [UFW Ubuntu 방화벽](https://help.ubuntu.com/community/UFW)
- [iptables 튜토리얼](https://linux.die.net/man/8/iptables)
- [Anthropic API Documentation](https://docs.anthropic.com)
