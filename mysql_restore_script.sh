#!/bin/bash

# MySQL 데이터베이스 복원 스크립트
# 사용법: ./mysql_restore_script.sh [백업파일]

# ===== 설정 시작 =====
# 대상 서버 정보
TARGET_HOST="localhost"
TARGET_PORT="3306"
TARGET_USER="root"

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

# 백업 파일 확인
if [ $# -eq 0 ]; then
    error "백업 파일을 지정해주세요!"
    echo "사용법: $0 [백업파일]"
    exit 1
fi

BACKUP_FILE=$1

if [ ! -f "$BACKUP_FILE" ]; then
    error "백업 파일을 찾을 수 없습니다: $BACKUP_FILE"
    exit 1
fi

info "복원할 백업 파일: $BACKUP_FILE"

# 파일 형식 확인
if [[ "$BACKUP_FILE" == *.gz ]]; then
    COMPRESSED=true
    info "압축된 백업 파일입니다."
else
    COMPRESSED=false
    info "압축되지 않은 백업 파일입니다."
fi

# 비밀번호 입력 받기
read -sp "MySQL 비밀번호를 입력하세요: " MYSQL_PWD
echo
export MYSQL_PWD

# 복원 전 확인
echo
read -p "정말로 복원을 진행하시겠습니까? 기존 데이터가 덮어쓰여집니다. (yes/no): " CONFIRM
if [ "$CONFIRM" != "yes" ]; then
    info "복원을 취소했습니다."
    exit 0
fi

# 복원 시작
info "데이터베이스 복원을 시작합니다..."

# MySQL 연결 테스트
mysql -h $TARGET_HOST -P $TARGET_PORT -u $TARGET_USER -e "SELECT 1" > /dev/null 2>&1
if [ $? -ne 0 ]; then
    error "MySQL 서버에 연결할 수 없습니다."
    exit 1
fi

# 복원 실행
if [ "$COMPRESSED" = true ]; then
    info "압축 해제 및 복원 중..."
    zcat "$BACKUP_FILE" | mysql -h $TARGET_HOST -P $TARGET_PORT -u $TARGET_USER --max_allowed_packet=$MAX_ALLOWED_PACKET
else
    info "복원 중..."
    mysql -h $TARGET_HOST -P $TARGET_PORT -u $TARGET_USER --max_allowed_packet=$MAX_ALLOWED_PACKET < "$BACKUP_FILE"
fi

# 복원 결과 확인
if [ $? -eq 0 ]; then
    success "복원이 완료되었습니다!"
    
    # 복원된 데이터베이스 확인
    info "복원된 데이터베이스를 확인합니다..."
    
    # 백업 파일에서 데이터베이스명 추출
    if [ "$COMPRESSED" = true ]; then
        DB_NAME=$(zgrep -m1 "CREATE DATABASE" "$BACKUP_FILE" | sed -n 's/.*`\([^`]*\)`.*/\1/p')
    else
        DB_NAME=$(grep -m1 "CREATE DATABASE" "$BACKUP_FILE" | sed -n 's/.*`\([^`]*\)`.*/\1/p')
    fi
    
    if [ -n "$DB_NAME" ]; then
        info "복원된 데이터베이스: $DB_NAME"
        
        # 복원 검증 SQL 실행
        mysql -h $TARGET_HOST -P $TARGET_PORT -u $TARGET_USER << EOF
USE $DB_NAME;

SELECT '=== 테이블 목록 ===' AS '';
SELECT COUNT(*) AS '전체 테이블 수' FROM information_schema.tables WHERE table_schema = '$DB_NAME' AND table_type = 'BASE TABLE';

SELECT '=== 저장 프로시저 ===' AS '';
SELECT COUNT(*) AS '프로시저 수' FROM information_schema.routines WHERE routine_schema = '$DB_NAME' AND routine_type = 'PROCEDURE';

SELECT '=== 함수 ===' AS '';
SELECT COUNT(*) AS '함수 수' FROM information_schema.routines WHERE routine_schema = '$DB_NAME' AND routine_type = 'FUNCTION';

SELECT '=== 트리거 ===' AS '';
SELECT COUNT(*) AS '트리거 수' FROM information_schema.triggers WHERE trigger_schema = '$DB_NAME';

SELECT '=== 뷰 ===' AS '';
SELECT COUNT(*) AS '뷰 수' FROM information_schema.views WHERE table_schema = '$DB_NAME';
EOF
    fi
    
else
    error "복원이 실패했습니다!"
    exit 1
fi

# 환경변수 정리
unset MYSQL_PWD

success "모든 작업이 완료되었습니다!"
echo
echo "다음 단계:"
echo "1. 애플리케이션 연결 설정을 확인하세요."
echo "2. 데이터 무결성을 검증하세요."
echo "3. 필요한 경우 사용자 권한을 재설정하세요."