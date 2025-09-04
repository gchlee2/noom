# MySQL 5 데이터베이스 이관 가이드

## 1. 사전 준비사항

### 필요한 정보 확인
- 원본 서버(Source) DB 접속 정보: 호스트, 포트, 사용자명, 비밀번호
- 대상 서버(Target) DB 접속 정보: 호스트, 포트, 사용자명, 비밀번호
- 이관할 데이터베이스명
- MySQL 버전 확인 (원본과 대상 서버)

### 버전 확인 명령어
```bash
mysql -u root -p -e "SELECT VERSION();"
```

## 2. 데이터베이스 백업 (mysqldump 사용)

### 2.1 전체 데이터베이스 백업 (프로시저, 함수, 트리거 포함)

```bash
# 단일 데이터베이스 백업 (모든 객체 포함)
mysqldump -h [호스트] -P [포트] -u [사용자명] -p \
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
  --databases [데이터베이스명] > backup_full_$(date +%Y%m%d_%H%M%S).sql
```

### 2.2 옵션 설명
- `--single-transaction`: InnoDB 테이블의 일관된 백업 보장
- `--routines`: 저장 프로시저와 함수 포함
- `--triggers`: 트리거 포함
- `--events`: 이벤트 스케줄러 포함
- `--hex-blob`: BLOB 데이터를 16진수로 덤프
- `--complete-insert`: 컬럼명을 포함한 INSERT 문 생성
- `--extended-insert`: 여러 행을 하나의 INSERT 문으로 (성능 향상)
- `--quick`: 큰 테이블 처리 시 메모리 사용 최적화
- `--lock-tables=false`: 백업 중 테이블 잠금 방지
- `--add-drop-database`: CREATE DATABASE 전에 DROP DATABASE 추가

### 2.3 대용량 데이터베이스 백업 시 추가 옵션

```bash
# 대용량 DB 백업 (압축 포함)
mysqldump -h [호스트] -P [포트] -u [사용자명] -p \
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
  --max_allowed_packet=1024M \
  --databases [데이터베이스명] | gzip > backup_full_$(date +%Y%m%d_%H%M%S).sql.gz
```

## 3. 백업 파일 검증

### 3.1 백업 파일 확인
```bash
# 압축된 파일의 경우
zcat backup_full_*.sql.gz | head -100

# 압축하지 않은 파일의 경우
head -100 backup_full_*.sql

# 파일 크기 확인
ls -lh backup_full_*.sql*
```

### 3.2 백업 파일에서 특정 객체 확인
```bash
# 프로시저 확인
grep -i "CREATE PROCEDURE" backup_full_*.sql

# 함수 확인
grep -i "CREATE FUNCTION" backup_full_*.sql

# 트리거 확인
grep -i "CREATE TRIGGER" backup_full_*.sql

# 뷰 확인
grep -i "CREATE VIEW" backup_full_*.sql
```

## 4. 대상 서버로 파일 전송

### 4.1 SCP를 이용한 전송
```bash
scp backup_full_*.sql.gz [사용자명]@[대상서버IP]:/path/to/destination/
```

### 4.2 rsync를 이용한 전송 (대용량 파일)
```bash
rsync -avz --progress backup_full_*.sql.gz [사용자명]@[대상서버IP]:/path/to/destination/
```

## 5. 대상 서버에서 복원

### 5.1 데이터베이스 복원
```bash
# 압축된 파일 복원
zcat backup_full_*.sql.gz | mysql -h [호스트] -P [포트] -u [사용자명] -p

# 압축하지 않은 파일 복원
mysql -h [호스트] -P [포트] -u [사용자명] -p < backup_full_*.sql
```

### 5.2 대용량 파일 복원 시
```bash
# max_allowed_packet 설정과 함께 복원
mysql -h [호스트] -P [포트] -u [사용자명] -p --max_allowed_packet=1024M < backup_full_*.sql
```

## 6. 복원 후 검증

### 6.1 데이터베이스 확인
```sql
-- MySQL 접속 후
SHOW DATABASES;
USE [데이터베이스명];

-- 테이블 확인
SHOW TABLES;

-- 프로시저 확인
SHOW PROCEDURE STATUS WHERE Db = '[데이터베이스명]';

-- 함수 확인
SHOW FUNCTION STATUS WHERE Db = '[데이터베이스명]';

-- 트리거 확인
SHOW TRIGGERS FROM [데이터베이스명];

-- 뷰 확인
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- 테이블 레코드 수 확인
SELECT table_name, table_rows 
FROM information_schema.tables 
WHERE table_schema = '[데이터베이스명]';
```

### 6.2 특정 객체 상세 확인
```sql
-- 프로시저 정의 확인
SHOW CREATE PROCEDURE [프로시저명];

-- 함수 정의 확인
SHOW CREATE FUNCTION [함수명];

-- 트리거 정의 확인
SHOW CREATE TRIGGER [트리거명];
```

## 7. 추가 고려사항

### 7.1 문자셋 이슈 대응
```bash
# 문자셋 지정 백업
mysqldump -h [호스트] -P [포트] -u [사용자명] -p \
  --default-character-set=utf8mb4 \
  --single-transaction \
  --routines \
  --triggers \
  --events \
  --databases [데이터베이스명] > backup_full.sql
```

### 7.2 사용자 권한 백업
```bash
# 사용자 권한 별도 백업
mysql -h [호스트] -P [포트] -u [사용자명] -p -e "
SELECT CONCAT('SHOW GRANTS FOR ''', user, '''@''', host, ''';') AS query 
FROM mysql.user 
WHERE user NOT IN ('root', 'mysql.sys', 'mysql.session', 'mysql.infoschema')
" | grep -v query | while read line; do
    mysql -h [호스트] -P [포트] -u [사용자명] -p -e "$line"
done > user_grants.sql
```

### 7.3 증분 백업 (binlog 사용)
```bash
# binlog 위치 확인
mysql -u [사용자명] -p -e "SHOW MASTER STATUS;"

# binlog 백업
mysqlbinlog --start-datetime="2024-01-01 00:00:00" \
            --stop-datetime="2024-01-02 00:00:00" \
            /var/lib/mysql/mysql-bin.000001 > incremental_backup.sql
```

## 8. 트러블슈팅

### 8.1 일반적인 문제 해결

1. **"Got packet bigger than 'max_allowed_packet'" 오류**
   ```bash
   # my.cnf 수정 또는 명령어에 옵션 추가
   mysql -h [호스트] -u [사용자명] -p --max_allowed_packet=1024M < backup.sql
   ```

2. **함수/프로시저 생성 권한 오류**
   ```sql
   -- 권한 부여
   GRANT CREATE ROUTINE, ALTER ROUTINE, EXECUTE ON [데이터베이스명].* TO '[사용자명]'@'%';
   FLUSH PRIVILEGES;
   ```

3. **DEFINER 관련 오류**
   ```bash
   # 백업 파일에서 DEFINER 제거
   sed -i 's/DEFINER=`[^`]*`@`[^`]*`//g' backup.sql
   ```

### 8.2 백업/복원 스크립트 예제

```bash
#!/bin/bash
# backup_mysql.sh

# 설정
SOURCE_HOST="source.example.com"
SOURCE_PORT="3306"
SOURCE_USER="backup_user"
SOURCE_DB="mydatabase"
BACKUP_DIR="/backup/mysql"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="$BACKUP_DIR/${SOURCE_DB}_full_$DATE.sql.gz"

# 백업 디렉토리 생성
mkdir -p $BACKUP_DIR

# 백업 실행
echo "Starting backup of $SOURCE_DB at $(date)"
mysqldump -h $SOURCE_HOST -P $SOURCE_PORT -u $SOURCE_USER -p \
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
  --databases $SOURCE_DB | gzip > $BACKUP_FILE

# 백업 결과 확인
if [ $? -eq 0 ]; then
    echo "Backup completed successfully: $BACKUP_FILE"
    echo "File size: $(ls -lh $BACKUP_FILE | awk '{print $5}')"
else
    echo "Backup failed!"
    exit 1
fi

# 오래된 백업 삭제 (7일 이상)
find $BACKUP_DIR -name "${SOURCE_DB}_full_*.sql.gz" -mtime +7 -delete
```

## 9. 체크리스트

- [ ] 원본 서버 MySQL 버전 확인
- [ ] 대상 서버 MySQL 버전 확인 (호환성)
- [ ] 데이터베이스 크기 확인
- [ ] 백업 공간 확보
- [ ] 네트워크 대역폭 확인
- [ ] 백업 시간대 결정 (트래픽이 적은 시간)
- [ ] 백업 테스트 (작은 DB로 먼저 테스트)
- [ ] 복원 후 애플리케이션 연결 테스트
- [ ] 백업 파일 보관 정책 수립