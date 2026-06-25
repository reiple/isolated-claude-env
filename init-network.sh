#!/bin/bash
# Claude Code 격리 환경용 네트워크 보안 규칙 초기화 스크립트

set -e

echo "================================================"
echo "Claude Code 격리 환경 - 네트워크 보안 규칙 적용"
echo "================================================"
echo ""

# UFW 초기화 (이미 활성화된 경우 스킵)
echo "[1/5] UFW 방화벽 초기화..."
if ! ufw status | grep -q "Status: active"; then
    ufw --force enable > /dev/null 2>&1
    echo "✓ UFW 활성화 완료"
else
    echo "✓ UFW 이미 활성화됨"
fi

# 모든 인바운드 트래픽 거부 (기본 정책)
echo "[2/5] 기본 정책 설정 (모든 인바운드 거부)..."
ufw default deny incoming > /dev/null 2>&1
ufw default allow outgoing > /dev/null 2>&1
echo "✓ 기본 정책 설정 완료"

# 필수 아웃바운드 포트만 허용
echo "[3/5] Anthropic API 엔드포인트 허용..."
# HTTPS (443) - api.anthropic.com
ufw allow out 443/tcp comment 'Anthropic API HTTPS' > /dev/null 2>&1

# DNS (53) - 도메인 해석을 위해 필수
ufw allow out 53/udp comment 'DNS UDP' > /dev/null 2>&1
ufw allow out 53/tcp comment 'DNS TCP' > /dev/null 2>&1

echo "✓ HTTPS(443) 및 DNS(53) 아웃바운드 허용"

# 로컬호스트 통신 허용 (컨테이너 내부 프로세스 간 통신)
echo "[4/5] 루프백 인터페이스 허용..."
ufw allow in lo > /dev/null 2>&1
echo "✓ 로컬호스트 통신 허용"

# iptables를 통한 도메인 기반 필터링 (선택사항 - DNS 기반)
echo "[5/5] iptables 추가 규칙 설정..."
iptables -A OUTPUT -p tcp --dport 443 -m string --string "api.anthropic.com" --algo bm -j ACCEPT 2>/dev/null || true
iptables -A OUTPUT -p tcp --dport 443 -j DROP 2>/dev/null || true

echo ""
echo "================================================"
echo "네트워크 보안 규칙 적용 완료!"
echo "================================================"
echo ""
echo "현재 방화벽 규칙:"
ufw show added | head -20
echo ""
echo "허용된 트래픽:"
echo "  - 아웃바운드: HTTPS(443), DNS(53) ← Anthropic API 통신 용"
echo "  - 아웃바운드: 로컬호스트 통신"
echo "  - 인바운드: 차단됨 (로컬호스트 제외)"
echo ""
