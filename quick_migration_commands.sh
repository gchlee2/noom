#!/bin/bash

# MySQL 데이터베이스 빠른 이관 명령어 모음
# 자주 사용하는 명령어들을 스크립트로 정리

echo "=== MySQL 데이터베이스 이관 빠른 명령어 ==="
echo ""

# 사용자 입력 받기
read -p "데이터베이스 이름: " DB_NAME
read -p "MySQL 사용자명: " DB_USER
read -s -p "MySQL 비밀번호: " DB_PASS
echo ""
read -p "MySQL 호스트 (기본값: localhost): " DB_HOST
DB_HOST=${DB_HOST:-localhost}

echo ""
echo "=== 선택할 작업 ==="
echo "1. 완전 백업 (프로시저, 함수, 트리거 포함)"
echo "2. 압축 백업"
echo "3. 스키마만 백업"
echo "4. 데이터만 백업"
echo "5. 백업 파일 복원"
echo "6. 백업 파일 검증"
echo "7. 데이터베이스 상태 확인"
echo ""

read -p "작업 번호 선택: " CHOICE

case $CHOICE in
    1)
        echo ""
        echo "=== 완전 백업 명령어 ==="
        BACKUP_FILE="${DB_NAME}_full_backup_$(date +%Y%m%d_%H%M%S).sql"
        echo "mysqldump -u $DB_USER -p$DB_PASS -h $DB_HOST \\"
        echo "  --single-transaction \\"
        echo "  --routines \\"
        echo "  --events \\"
        echo "  --triggers \\"
        echo "  --create-options \\"
        echo "  --extended-insert \\"
        echo "  --quick \\"
        echo "  --lock-tables=false \\"
        echo "  --add-drop-database \\"
        echo "  --set-gtid-purged=OFF \\"
        echo "  --databases $DB_NAME > $BACKUP_FILE"
        echo ""
        read -p "실행하시겠습니까? (y/N): " CONFIRM
        if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
            mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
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
                --databases "$DB_NAME" > "$BACKUP_FILE"
            echo "백업 완료: $BACKUP_FILE"
            ls -lh "$BACKUP_FILE"
        fi
        ;;
    2)
        echo ""
        echo "=== 압축 백업 명령어 ==="
        BACKUP_FILE="${DB_NAME}_compressed_backup_$(date +%Y%m%d_%H%M%S).sql.gz"
        echo "mysqldump -u $DB_USER -p$DB_PASS -h $DB_HOST \\"
        echo "  --single-transaction \\"
        echo "  --routines \\"
        echo "  --events \\"
        echo "  --triggers \\"
        echo "  --create-options \\"
        echo "  --extended-insert \\"
        echo "  --quick \\"
        echo "  --lock-tables=false \\"
        echo "  --add-drop-database \\"
        echo "  --set-gtid-purged=OFF \\"
        echo "  --databases $DB_NAME | gzip > $BACKUP_FILE"
        echo ""
        read -p "실행하시겠습니까? (y/N): " CONFIRM
        if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
            mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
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
                --databases "$DB_NAME" | gzip > "$BACKUP_FILE"
            echo "압축 백업 완료: $BACKUP_FILE"
            ls -lh "$BACKUP_FILE"
        fi
        ;;
    3)
        echo ""
        echo "=== 스키마만 백업 명령어 ==="
        BACKUP_FILE="${DB_NAME}_schema_$(date +%Y%m%d_%H%M%S).sql"
        echo "mysqldump -u $DB_USER -p$DB_PASS -h $DB_HOST \\"
        echo "  --no-data \\"
        echo "  --routines \\"
        echo "  --events \\"
        echo "  --triggers \\"
        echo "  --create-options \\"
        echo "  --add-drop-database \\"
        echo "  --databases $DB_NAME > $BACKUP_FILE"
        echo ""
        read -p "실행하시겠습니까? (y/N): " CONFIRM
        if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
            mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
                --no-data \
                --routines \
                --events \
                --triggers \
                --create-options \
                --add-drop-database \
                --databases "$DB_NAME" > "$BACKUP_FILE"
            echo "스키마 백업 완료: $BACKUP_FILE"
            ls -lh "$BACKUP_FILE"
        fi
        ;;
    4)
        echo ""
        echo "=== 데이터만 백업 명령어 ==="
        BACKUP_FILE="${DB_NAME}_data_$(date +%Y%m%d_%H%M%S).sql"
        echo "mysqldump -u $DB_USER -p$DB_PASS -h $DB_HOST \\"
        echo "  --no-create-info \\"
        echo "  --complete-insert \\"
        echo "  --extended-insert \\"
        echo "  --quick \\"
        echo "  --single-transaction \\"
        echo "  --databases $DB_NAME > $BACKUP_FILE"
        echo ""
        read -p "실행하시겠습니까? (y/N): " CONFIRM
        if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
            mysqldump -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" \
                --no-create-info \
                --complete-insert \
                --extended-insert \
                --quick \
                --single-transaction \
                --databases "$DB_NAME" > "$BACKUP_FILE"
            echo "데이터 백업 완료: $BACKUP_FILE"
            ls -lh "$BACKUP_FILE"
        fi
        ;;
    5)
        echo ""
        echo "=== 백업 파일 복원 ==="
        read -p "백업 파일 경로: " BACKUP_PATH
        
        if [[ ! -f "$BACKUP_PATH" ]]; then
            echo "백업 파일을 찾을 수 없습니다: $BACKUP_PATH"
            exit 1
        fi
        
        if [[ "$BACKUP_PATH" == *.gz ]]; then
            echo "zcat $BACKUP_PATH | mysql -u $DB_USER -p$DB_PASS -h $DB_HOST"
            read -p "실행하시겠습니까? (y/N): " CONFIRM
            if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
                echo "복원 시작..."
                zcat "$BACKUP_PATH" | mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST"
                echo "복원 완료"
            fi
        else
            echo "mysql -u $DB_USER -p$DB_PASS -h $DB_HOST < $BACKUP_PATH"
            read -p "실행하시겠습니까? (y/N): " CONFIRM
            if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
                echo "복원 시작..."
                mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" < "$BACKUP_PATH"
                echo "복원 완료"
            fi
        fi
        ;;
    6)
        echo ""
        echo "=== 백업 파일 검증 ==="
        read -p "백업 파일 경로: " BACKUP_PATH
        
        if [[ ! -f "$BACKUP_PATH" ]]; then
            echo "백업 파일을 찾을 수 없습니다: $BACKUP_PATH"
            exit 1
        fi
        
        echo "파일 크기: $(ls -lh "$BACKUP_PATH" | awk '{print $5}')"
        
        if [[ "$BACKUP_PATH" == *.gz ]]; then
            echo "압축 파일 무결성 확인..."
            if gzip -t "$BACKUP_PATH"; then
                echo "✓ 압축 파일 무결성 확인 완료"
            else
                echo "✗ 압축 파일이 손상되었습니다"
                exit 1
            fi
            
            echo "SQL 구문 확인..."
            zcat "$BACKUP_PATH" | head -20
            echo "..."
            zcat "$BACKUP_PATH" | tail -10
        else
            echo "SQL 구문 확인..."
            head -20 "$BACKUP_PATH"
            echo "..."
            tail -10 "$BACKUP_PATH"
            
            if tail -1 "$BACKUP_PATH" | grep -q "Dump completed"; then
                echo "✓ 백업 파일 완전성 확인 완료"
            else
                echo "⚠ 백업 파일이 완전하지 않을 수 있습니다"
            fi
        fi
        ;;
    7)
        echo ""
        echo "=== 데이터베이스 상태 확인 ==="
        
        # 데이터베이스 목록
        echo "--- 데이터베이스 목록 ---"
        mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "SHOW DATABASES;"
        
        # 특정 DB 정보
        echo ""
        echo "--- $DB_NAME 상세 정보 ---"
        mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "
        SELECT 
            COUNT(*) AS table_count 
        FROM information_schema.tables 
        WHERE table_schema='$DB_NAME';"
        
        mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "
        SELECT 
            ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size_MB'
        FROM information_schema.tables 
        WHERE table_schema='$DB_NAME';"
        
        # 프로시저, 함수, 트리거 개수
        mysql -u "$DB_USER" -p"$DB_PASS" -h "$DB_HOST" -e "
        SELECT 
            (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='$DB_NAME' AND routine_type='PROCEDURE') AS procedures,
            (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='$DB_NAME' AND routine_type='FUNCTION') AS functions,
            (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='$DB_NAME') AS triggers,
            (SELECT COUNT(*) FROM information_schema.events WHERE event_schema='$DB_NAME') AS events;"
        ;;
    *)
        echo "잘못된 선택입니다."
        exit 1
        ;;
esac

echo ""
echo "작업 완료!"