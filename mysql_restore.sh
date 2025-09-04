#!/bin/bash

# MySQL 5 데이터베이스 복원 스크립트
# 백업 파일로부터 완전한 복원 수행

# 설정 변수
DB_USER="your_username"
DB_PASS="your_password"
DB_HOST="localhost"
DB_PORT="3306"
BACKUP_FILE=""
DB_NAME=""

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 로그 함수
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "${BLUE}[STEP]${NC} $1"
}

# 사용법 출력
usage() {
    echo "사용법: $0 [옵션]"
    echo "옵션:"
    echo "  -u, --user       MySQL 사용자명"
    echo "  -p, --password   MySQL 비밀번호"
    echo "  -h, --host       MySQL 호스트 (기본값: localhost)"
    echo "  -P, --port       MySQL 포트 (기본값: 3306)"
    echo "  -f, --file       백업 파일 경로 (.sql 또는 .sql.gz)"
    echo "  -d, --database   복원할 데이터베이스 이름 (선택사항)"
    echo "  --force          기존 데이터베이스 강제 덮어쓰기"
    echo "  --verify         복원 후 검증 수행"
    echo "  --help           이 도움말 표시"
    echo ""
    echo "예시:"
    echo "  $0 -u root -p mypass -f /backup/mydb_backup_20241215.sql --verify"
    echo "  $0 -u root -p mypass -f /backup/mydb_backup_20241215.sql.gz -d new_db_name"
}

# 파라미터 파싱
FORCE_OVERWRITE=false
VERIFY_RESTORE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -u|--user)
            DB_USER="$2"
            shift 2
            ;;
        -p|--password)
            DB_PASS="$2"
            shift 2
            ;;
        -h|--host)
            DB_HOST="$2"
            shift 2
            ;;
        -P|--port)
            DB_PORT="$2"
            shift 2
            ;;
        -f|--file)
            BACKUP_FILE="$2"
            shift 2
            ;;
        -d|--database)
            DB_NAME="$2"
            shift 2
            ;;
        --force)
            FORCE_OVERWRITE=true
            shift
            ;;
        --verify)
            VERIFY_RESTORE=true
            shift
            ;;
        --help)
            usage
            exit 0
            ;;
        *)
            log_error "알 수 없는 옵션: $1"
            usage
            exit 1
            ;;
    esac
done

# 필수 파라미터 확인
if [[ -z "$DB_USER" || -z "$DB_PASS" || -z "$BACKUP_FILE" ]]; then
    log_error "필수 파라미터가 누락되었습니다."
    usage
    exit 1
fi

# 백업 파일 존재 확인
if [[ ! -f "$BACKUP_FILE" ]]; then
    log_error "백업 파일을 찾을 수 없습니다: $BACKUP_FILE"
    exit 1
fi

# 파일 형식 확인
if [[ "$BACKUP_FILE" == *.gz ]]; then
    IS_COMPRESSED=true
    log_info "압축된 백업 파일 감지"
else
    IS_COMPRESSED=false
    log_info "일반 SQL 백업 파일 감지"
fi

# MySQL 연결 테스트
log_step "MySQL 서버 연결 테스트"
if ! mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "SELECT VERSION();" &>/dev/null; then
    log_error "MySQL 연결 실패. 사용자명, 비밀번호, 호스트를 확인하세요."
    exit 1
fi
log_info "MySQL 연결 성공"

# 백업 파일에서 데이터베이스 이름 추출 (지정되지 않은 경우)
if [[ -z "$DB_NAME" ]]; then
    log_step "백업 파일에서 데이터베이스 이름 추출"
    if [[ "$IS_COMPRESSED" == true ]]; then
        DB_NAME=$(zcat "$BACKUP_FILE" | grep -m 1 "^CREATE DATABASE" | sed "s/.*\`\([^`]*\)\`.*/\1/")
    else
        DB_NAME=$(grep -m 1 "^CREATE DATABASE" "$BACKUP_FILE" | sed "s/.*\`\([^`]*\)\`.*/\1/")
    fi
    
    if [[ -z "$DB_NAME" ]]; then
        log_error "백업 파일에서 데이터베이스 이름을 찾을 수 없습니다. -d 옵션으로 지정해주세요."
        exit 1
    fi
    
    log_info "감지된 데이터베이스 이름: $DB_NAME"
fi

# 기존 데이터베이스 확인
EXISTING_DB=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "SHOW DATABASES LIKE '$DB_NAME';" --skip-column-names 2>/dev/null)

if [[ -n "$EXISTING_DB" ]]; then
    if [[ "$FORCE_OVERWRITE" == false ]]; then
        log_warn "데이터베이스 '$DB_NAME'이 이미 존재합니다."
        echo -n "덮어쓰시겠습니까? (y/N): "
        read -r response
        if [[ ! "$response" =~ ^[Yy]$ ]]; then
            log_info "복원이 취소되었습니다."
            exit 0
        fi
    fi
    log_warn "기존 데이터베이스를 덮어쓰겠습니다."
fi

# 복원 성능 최적화 설정
log_step "복원 성능 최적화 설정 적용"
mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
SET GLOBAL foreign_key_checks = 0;
SET GLOBAL unique_checks = 0;
SET GLOBAL autocommit = 0;
SET GLOBAL innodb_buffer_pool_size = 1073741824;
" 2>/dev/null

# 복원 실행
log_step "데이터베이스 복원 시작"
START_TIME=$(date +%s)

if [[ "$IS_COMPRESSED" == true ]]; then
    log_info "압축 파일 복원 중..."
    if zcat "$BACKUP_FILE" | mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT"; then
        log_info "압축 파일 복원 완료"
    else
        log_error "복원 실패"
        exit 1
    fi
else
    log_info "SQL 파일 복원 중..."
    if mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" < "$BACKUP_FILE"; then
        log_info "SQL 파일 복원 완료"
    else
        log_error "복원 실패"
        exit 1
    fi
fi

END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
log_info "복원 소요 시간: ${DURATION}초"

# 설정 복구
log_step "MySQL 설정 복구"
mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
SET GLOBAL foreign_key_checks = 1;
SET GLOBAL unique_checks = 1;
SET GLOBAL autocommit = 1;
" 2>/dev/null

# 복원 검증
if [[ "$VERIFY_RESTORE" == true ]]; then
    log_step "복원 검증 수행"
    
    # 데이터베이스 존재 확인
    if mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "USE $DB_NAME;" &>/dev/null; then
        log_info "✓ 데이터베이스 복원 확인"
    else
        log_error "✗ 데이터베이스 복원 실패"
        exit 1
    fi
    
    # 테이블 개수 확인
    TABLE_COUNT=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
    SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DB_NAME';" --skip-column-names 2>/dev/null)
    log_info "✓ 복원된 테이블 개수: $TABLE_COUNT"
    
    # 프로시저 개수 확인
    PROC_COUNT=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
    SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='$DB_NAME' AND routine_type='PROCEDURE';" --skip-column-names 2>/dev/null)
    log_info "✓ 복원된 프로시저 개수: $PROC_COUNT"
    
    # 함수 개수 확인
    FUNC_COUNT=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
    SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='$DB_NAME' AND routine_type='FUNCTION';" --skip-column-names 2>/dev/null)
    log_info "✓ 복원된 함수 개수: $FUNC_COUNT"
    
    # 트리거 개수 확인
    TRIGGER_COUNT=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
    SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='$DB_NAME';" --skip-column-names 2>/dev/null)
    log_info "✓ 복원된 트리거 개수: $TRIGGER_COUNT"
    
    # 이벤트 개수 확인
    EVENT_COUNT=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -P "$DB_PORT" -e "
    SELECT COUNT(*) FROM information_schema.events WHERE event_schema='$DB_NAME';" --skip-column-names 2>/dev/null)
    log_info "✓ 복원된 이벤트 개수: $EVENT_COUNT"
    
    log_info "모든 검증이 완료되었습니다."
fi

# 복원 완료 요약
echo ""
log_info "=== 복원 완료 요약 ==="
log_info "데이터베이스: $DB_NAME"
log_info "백업 파일: $BACKUP_FILE"
log_info "복원 시간: ${DURATION}초"
log_info "복원 완료: $(date)"

echo ""
log_info "데이터베이스 복원이 성공적으로 완료되었습니다!"

# 추가 검증 명령어 안내
echo ""
log_info "추가 검증을 원하시면 다음 명령어를 실행하세요:"
echo "  mysql -u $DB_USER -p -e \"USE $DB_NAME; SHOW TABLES;\""
echo "  mysql -u $DB_USER -p -e \"USE $DB_NAME; SHOW PROCEDURE STATUS WHERE Db='$DB_NAME';\""
echo "  mysql -u $DB_USER -p -e \"USE $DB_NAME; SHOW FUNCTION STATUS WHERE Db='$DB_NAME';\""