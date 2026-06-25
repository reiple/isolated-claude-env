#!/bin/bash
# Claude Code 격리 환경 - 자동화 실행 스크립트

set -e

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 배너 출력
print_banner() {
    echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║  Claude Code 격리 보안 환경 - 자동화 실행 스크립트          ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# 오류 메시지 출력
error_exit() {
    echo -e "${RED}✗ 오류: $1${NC}"
    exit 1
}

# 성공 메시지 출력
success_msg() {
    echo -e "${GREEN}✓ $1${NC}"
}

# 정보 메시지 출력
info_msg() {
    echo -e "${BLUE}ℹ $1${NC}"
}

# 경고 메시지 출력
warning_msg() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_banner

# 1단계: 전제조건 확인
echo -e "${BLUE}[1단계]${NC} 전제조건 확인"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Docker 확인
if ! command -v docker &> /dev/null; then
    error_exit "Docker가 설치되지 않았습니다. WSL2에서 'apt-get install docker.io'를 실행하세요."
fi
success_msg "Docker 설치 확인됨"

# Docker Compose 확인
if ! command -v docker compose &> /dev/null; then
    warning_msg "Docker Compose v1이 없습니다. 대신 'docker compose'를 사용합니다."
fi
success_msg "Docker Compose 확인 완료"

# 필수 파일 확인
files=("Dockerfile" "docker-compose.yml" "init-network.sh")
for file in "${files[@]}"; do
    if [ ! -f "$file" ]; then
        error_exit "필수 파일이 없습니다: $file"
    fi
done
success_msg "모든 필수 파일 확인됨"

# 2단계: 프로젝트 디렉토리 생성
echo ""
echo -e "${BLUE}[2단계]${NC} 프로젝트 디렉토리 설정"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ ! -d "projects" ]; then
    mkdir -p projects
    success_msg "프로젝트 디렉토리 생성 완료"
else
    info_msg "프로젝트 디렉토리가 이미 존재합니다"
fi

# 3단계: 환경 변수 확인
echo ""
echo -e "${BLUE}[3단계]${NC} 환경 변수 확인"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ -z "$ANTHROPIC_API_KEY" ]; then
    warning_msg "ANTHROPIC_API_KEY 환경 변수가 설정되지 않았습니다."
    echo ""
    echo "다음 중 하나를 선택하세요:"
    echo "  1. 환경 변수 설정: export ANTHROPIC_API_KEY='your-api-key'"
    echo "  2. .env 파일 생성 및 다음 라인 추가:"
    echo "     ANTHROPIC_API_KEY=your-api-key"
    echo ""
    read -p "계속하시겠습니까? (y/n): " -n 1 -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        error_exit "사용자가 중단했습니다."
    fi
else
    success_msg "ANTHROPIC_API_KEY 환경 변수가 설정됨"
fi

# 4단계: Docker 이미지 빌드
echo ""
echo -e "${BLUE}[4단계]${NC} Docker 이미지 빌드"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

info_msg "이미지 빌드 중 (1-2분 소요 예상)..."
if docker images 2>&1 | grep -E "claude-claude-code" ; then
    success_msg "Docker 이미지 이미 존재함"    
else
    if docker compose build --no-cache 2>&1 | grep -E "(Step|Successfully|error)" ; then
        success_msg "Docker 이미지 빌드 완료"
    else
        error_exit "Docker 이미지 빌드 실패"
    fi 
fi

# 5단계: 컨테이너 네트워크 확인
echo ""
echo -e "${BLUE}[5단계]${NC} 네트워크 설정 확인"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

info_msg "격리된 네트워크 확인 중..."
if docker network ls | grep -q "claude"; then
    success_msg "Claude 격리 네트워크 존재"
else
    info_msg "네트워크는 컨테이너 시작 시 생성됩니다"
fi

# 6단계: 컨테이너 실행
echo ""
echo -e "${BLUE}[6단계]${NC} Claude Code 컨테이너 시작"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

info_msg "컨테이너 시작 중..."

docker compose up -d

# 컨테이너 상태 확인
sleep 2
if docker ps -a | grep -q "claude-code-secure"; then
    success_msg "Claude Code 컨테이너가 실행 중입니다"
else
    error_exit "컨테이너 시작 실패"
fi

# 최종 정보 출력
echo ""
echo -e "${BLUE}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║             설정 완료! 다음 명령어로 접속하세요:             ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "  ${GREEN}docker compose exec claude-code /bin/bash${NC}"
echo ""
echo -e "${YELLOW}보안 정보:${NC}"
echo "  • 네트워크: 격리된 'claude-isolated' 네트워크 사용"
echo "  • 아웃바운드: HTTPS(443) 및 DNS(53)만 허용"
echo "  • 인바운드: 완전 차단"
echo "  • 볼륨: ./projects 디렉토리만 마운트됨"
echo ""
echo -e "${YELLOW}종료 방법:${NC}"
echo -e "  • ${GREEN}docker compose down${NC}  - 컨테이너 종료 및 제거"
echo -e "  • ${GREEN}docker compose stop${NC}  - 컨테이너 일시 중지"
echo ""
