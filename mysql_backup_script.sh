#!/bin/bash

# MySQL 데이터베이스 백업 스크립트
# 사용법: ./mysql_backup_script.sh

# ===== 설정 시작 =====
# 원본 서버 정보
SOURCE_HOST="localhost"
SOURCE_PORT="3306"
SOURCE_USER="root"
SOURCE_DB=""  # 백업할 데이터베이스명

# 백업 설정
BACKUP_DIR="./mysql_backups"
DATE=$(date +%Y%m%d_%H%M%S)
COMPRESS=true  # 압축 여부 (true/false)

# MySQL 옵션
MAX_ALLOWED_PACKET="1024M"
# ===== 설정 끝 =====

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 함수: 에러 메시지 출력
error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

# 함수: 성공 메시지 출력
success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

# 함수: 정보 메시지 출력
info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

# 백업 디렉토리 생성
mkdir -p "$BACKUP_DIR"

# 데이터베이스명 입력 받기
if [ -z "$SOURCE_DB" ]; then
    read -p "백업할 데이터베이스명을 입력하세요: " SOURCE_DB
fi

# 비밀번호 입력 받기
read -sp "MySQL 비밀번호를 입력하세요: " MYSQL_PWD
echo
export MYSQL_PWD

# 백업 파일명 설정
if [ "$COMPRESS" = true ]; then
    BACKUP_FILE="$BACKUP_DIR/${SOURCE_DB}_full_${DATE}.sql.gz"
else
    BACKUP_FILE="$BACKUP_DIR/${SOURCE_DB}_full_${DATE}.sql"
fi

info "백업을 시작합니다..."
info "데이터베이스: $SOURCE_DB"
info "백업 파일: $BACKUP_FILE"

# mysqldump 명령어 구성
DUMP_CMD="mysqldump -h $SOURCE_HOST -P $SOURCE_PORT -u $SOURCE_USER \
  --single-transaction \
  --routines \
  --triggers \
  --events \
  --hex-blob \
  --complete-insert \
  --extended-insert \
  --quick \
  --lock-tables=false \
  --add-drop-database \
  --max_allowed_packet=$MAX_ALLOWED_PACKET \
  --databases $SOURCE_DB"

# 백업 실행
if [ "$COMPRESS" = true ]; then
    info "압축 백업을 실행합니다..."
    $DUMP_CMD | gzip > "$BACKUP_FILE"
else
    info "백업을 실행합니다..."
    $DUMP_CMD > "$BACKUP_FILE"
fi

# 백업 결과 확인
if [ $? -eq 0 ]; then
    success "백업이 완료되었습니다!"
    info "파일 크기: $(ls -lh "$BACKUP_FILE" | awk '{print $5}')"
    
    # 백업 파일 검증
    info "백업 파일을 검증합니다..."
    
    if [ "$COMPRESS" = true ]; then
        # 프로시저 확인
        PROC_COUNT=$(zgrep -c "CREATE.*PROCEDURE" "$BACKUP_FILE" 2>/dev/null || echo "0")
        FUNC_COUNT=$(zgrep -c "CREATE.*FUNCTION" "$BACKUP_FILE" 2>/dev/null || echo "0")
        TRIG_COUNT=$(zgrep -c "CREATE.*TRIGGER" "$BACKUP_FILE" 2>/dev/null || echo "0")
    else
        PROC_COUNT=$(grep -c "CREATE.*PROCEDURE" "$BACKUP_FILE" 2>/dev/null || echo "0")
        FUNC_COUNT=$(grep -c "CREATE.*FUNCTION" "$BACKUP_FILE" 2>/dev/null || echo "0")
        TRIG_COUNT=$(grep -c "CREATE.*TRIGGER" "$BACKUP_FILE" 2>/dev/null || echo "0")
    fi
    
    info "백업된 객체:"
    info "  - 프로시저: $PROC_COUNT 개"
    info "  - 함수: $FUNC_COUNT 개"
    info "  - 트리거: $TRIG_COUNT 개"
    
else
    error "백업이 실패했습니다!"
    exit 1
fi

# 환경변수 정리
unset MYSQL_PWD

success "모든 작업이 완료되었습니다!"
echo
echo "다음 단계:"
echo "1. 백업 파일을 대상 서버로 전송하세요:"
echo "   scp $BACKUP_FILE user@target-server:/path/to/destination/"
echo
echo "2. 대상 서버에서 복원하세요:"
if [ "$COMPRESS" = true ]; then
    echo "   zcat $(basename "$BACKUP_FILE") | mysql -u [사용자명] -p"
else
    echo "   mysql -u [사용자명] -p < $(basename "$BACKUP_FILE")"
fi