# Claude Code 격리 환경용 경량 Ubuntu 기반 이미지
FROM ubuntu:22.04

# 환경 변수 설정
ENV DEBIAN_FRONTEND=noninteractive \
    NODE_VERSION=20.x \
    PATH=/root/.local/bin:$PATH

# 기본 패키지 및 필수 도구 설치
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    wget \
    git \
    ca-certificates \
    gnupg \
    lsb-release \
    build-essential \
    python3 \
    iptables \
    ufw \
    net-tools \
    && rm -rf /var/lib/apt/lists/*

# Node.js 설치
RUN curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION} | bash - && \
    apt-get install -y nodejs && \
    npm install -g npm@latest

# Claude Code CLI 설치
RUN npm install -g @anthropic-ai/claude-code

# 작업 디렉토리 설정
WORKDIR /workspace

# 네트워크 초기화 스크립트
RUN mkdir -p /init-scripts
COPY init-network.sh /init-scripts/
RUN chmod +x /init-scripts/init-network.sh

# 기본 쉘 및 진입점 설정
ENTRYPOINT ["/bin/bash"]
CMD ["-i"]
