.PHONY: help setup build start stop restart clean logs shell security-check

# 기본 도움말
help:
	@echo "Claude Code 격리 환경 - 사용 가능한 명령어"
	@echo "============================================"
	@echo ""
	@echo "초기 설정:"
	@echo "  make setup           - 환경 설정 및 자동 실행"
	@echo ""
	@echo "컨테이너 관리:"
	@echo "  make build           - Docker 이미지 빌드"
	@echo "  make start           - 컨테이너 시작"
	@echo "  make stop            - 컨테이너 중지"
	@echo "  make restart         - 컨테이너 재시작"
	@echo "  make clean           - 컨테이너 및 이미지 제거"
	@echo ""
	@echo "디버깅:"
	@echo "  make shell           - 컨테이너 셸 접속"
	@echo "  make logs            - 실시간 로그 확인"
	@echo "  make security-check  - 네트워크 보안 확인"
	@echo ""
	@echo "상세 정보:"
	@echo "  make help            - 이 도움말 표시"

# 전체 설정 및 시작
setup:
	@echo "Claude Code 격리 환경 설정 중..."
	@chmod +x run-claude-env.sh
	@./run-claude-env.sh

# Docker 이미지 빌드
build:
	@echo "Docker 이미지 빌드 중..."
	@docker-compose build --no-cache
	@echo "✓ 빌드 완료"

# 컨테이너 시작
start:
	@echo "컨테이너 시작 중..."
	@docker-compose up -d
	@docker-compose ps
	@echo "✓ 시작 완료"

# 컨테이너 중지
stop:
	@echo "컨테이너 중지 중..."
	@docker-compose stop
	@echo "✓ 중지 완료"

# 컨테이너 재시작
restart: stop start

# 컨테이너 및 이미지 완전 제거
clean:
	@echo "컨테이너 및 이미지 제거 중..."
	@docker-compose down --rmi all
	@echo "✓ 제거 완료"

# 컨테이너 셸 접속
shell:
	@docker-compose exec claude-code /bin/bash

# 실시간 로그 확인
logs:
	@docker-compose logs -f claude-code

# 네트워크 보안 확인
security-check:
	@echo "네트워크 보안 상태 확인 중..."
	@echo ""
	@echo "[1] UFW 방화벽 상태:"
	@docker-compose exec claude-code ufw status || true
	@echo ""
	@echo "[2] 현재 방화벽 규칙:"
	@docker-compose exec claude-code ufw show added | head -15 || true
	@echo ""
	@echo "[3] 네트워크 인터페이스:"
	@docker-compose exec claude-code ip -4 addr show | grep inet || true
	@echo ""
	@echo "[4] 열린 포트 확인:"
	@docker-compose exec claude-code netstat -tlnp 2>/dev/null | grep LISTEN || true
	@echo ""
	@echo "✓ 보안 확인 완료"
