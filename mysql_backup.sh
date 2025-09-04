#!/bin/bash

# MySQL 5 완전 백업 스크립트
# 프로시저, 함수, 트리거, 이벤트 모두 포함

# 설정 변수
DB_USER="your_username"
DB_PASS="your_password"
DB_HOST="localhost"
DB_NAME="your_database_name"
BACKUP_DIR="/backup"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/${DB_NAME}_backup_${DATE}.sql"
COMPRESSED_FILE="${BACKUP_FILE}.gz"

# 색상 정의
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# 사용법 출력
usage() {
    echo "사용법: $0 [옵션]"
    echo "옵션:"
    echo "  -u, --user       MySQL 사용자명"
    echo "  -p, --password   MySQL 비밀번호"
    echo "  -h, --host       MySQL 호스트 (기본값: localhost)"
    echo "  -d, --database   백업할 데이터베이스 이름"
    echo "  -o, --output     백업 파일 저장 디렉토리 (기본값: /backup)"
    echo "  -c, --compress   백업 파일 압축 (기본값: false)"
    echo "  --help           이 도움말 표시"
    echo ""
    echo "예시:"
    echo "  $0 -u root -p mypass -d mywebsite_db -o /home/backup -c"
}

# 파라미터 파싱
COMPRESS=false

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
        -d|--database)
            DB_NAME="$2"
            shift 2
            ;;
        -o|--output)
            BACKUP_DIR="$2"
            shift 2
            ;;
        -c|--compress)
            COMPRESS=true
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
if [[ -z "$DB_USER" || -z "$DB_PASS" || -z "$DB_NAME" ]]; then
    log_error "필수 파라미터가 누락되었습니다."
    usage
    exit 1
fi

# 백업 디렉토리 생성
if [[ ! -d "$BACKUP_DIR" ]]; then
    log_info "백업 디렉토리 생성: $BACKUP_DIR"
    mkdir -p "$BACKUP_DIR"
fi

# 디스크 공간 확인
AVAILABLE_SPACE=$(df "$BACKUP_DIR" | tail -1 | awk '{print $4}')
log_info "사용 가능한 디스크 공간: ${AVAILABLE_SPACE}KB"

# MySQL 연결 테스트
log_info "MySQL 연결 테스트..."
if ! mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "SELECT 1;" &>/dev/null; then
    log_error "MySQL 연결 실패. 사용자명, 비밀번호, 호스트를 확인하세요."
    exit 1
fi

# 데이터베이스 존재 확인
if ! mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "USE $DB_NAME;" &>/dev/null; then
    log_error "데이터베이스 '$DB_NAME'이 존재하지 않습니다."
    exit 1
fi

# 데이터베이스 크기 확인
DB_SIZE=$(mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "
SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'DB Size in MB' 
FROM information_schema.tables 
WHERE table_schema='$DB_NAME';" --skip-column-names 2>/dev/null)

log_info "데이터베이스 '$DB_NAME' 크기: ${DB_SIZE}MB"

# 백업 시작
log_info "백업 시작: $DB_NAME"
log_info "백업 파일: $BACKUP_FILE"

# mysqldump 명령어 실행
if [[ "$COMPRESS" == true ]]; then
    log_info "압축 백업 수행 중..."
    if mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
        --single-transaction \
        --routines \
        --events \
        --triggers \
        --create-options \
        --extended-insert \
        --quick \
        --lock-tables=false \
        --add-drop-database \
        --set-gtid-purged=OFF \
        --databases "$DB_NAME" | gzip > "$COMPRESSED_FILE"; then
        
        BACKUP_FILE="$COMPRESSED_FILE"
        log_info "압축 백업 완료: $BACKUP_FILE"
    else
        log_error "백업 실패"
        exit 1
    fi
else
    log_info "일반 백업 수행 중..."
    if mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
        --single-transaction \
        --routines \
        --events \
        --triggers \
        --create-options \
        --extended-insert \
        --quick \
        --lock-tables=false \
        --add-drop-database \
        --set-gtid-purged=OFF \
        --databases "$DB_NAME" > "$BACKUP_FILE"; then
        
        log_info "백업 완료: $BACKUP_FILE"
    else
        log_error "백업 실패"
        exit 1
    fi
fi

# 백업 파일 크기 확인
BACKUP_SIZE=$(ls -lh "$BACKUP_FILE" | awk '{print $5}')
log_info "백업 파일 크기: $BACKUP_SIZE"

# 백업 파일 무결성 확인
log_info "백업 파일 무결성 확인 중..."
if [[ "$COMPRESS" == true ]]; then
    if gzip -t "$BACKUP_FILE"; then
        log_info "압축 파일 무결성 확인 완료"
    else
        log_error "압축 파일이 손상되었습니다"
        exit 1
    fi
else
    if tail -1 "$BACKUP_FILE" | grep -q "Dump completed"; then
        log_info "백업 파일 무결성 확인 완료"
    else
        log_warn "백업 파일이 완전하지 않을 수 있습니다"
    fi
fi

# 백업 요약 정보
log_info "=== 백업 완료 요약 ==="
log_info "데이터베이스: $DB_NAME"
log_info "백업 파일: $BACKUP_FILE"
log_info "파일 크기: $BACKUP_SIZE"
log_info "백업 시간: $(date)"

echo ""
log_info "백업이 성공적으로 완료되었습니다!"
log_info "복원 시 다음 명령어를 사용하세요:"

if [[ "$COMPRESS" == true ]]; then
    echo "  zcat $BACKUP_FILE | mysql -u [username] -p[password]"
else
    echo "  mysql -u [username] -p[password] < $BACKUP_FILE"
fi