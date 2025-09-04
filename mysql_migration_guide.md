# MySQL 5 데이터베이스 완전 이관 가이드

## 개요
운영 중인 웹사이트의 MySQL 5 데이터베이스를 다른 서버로 이관하는 완전한 가이드입니다. 
프로시저, 함수, 트리거 등 모든 객체를 포함한 완전한 백업과 복원 방법을 제공합니다.

## 1. 백업 준비 사항

### 1.1 백업 전 확인사항
- 현재 DB 크기 확인
- 디스크 여유 공간 확인 (백업 파일 크기의 2-3배 권장)
- 백업 중 서비스 중단 시간 계획
- 네트워크 연결 상태 확인

### 1.2 권한 확인
백업을 수행할 MySQL 사용자가 다음 권한을 가지고 있는지 확인:
```sql
-- 필요한 권한 확인
SHOW GRANTS FOR 'backup_user'@'%';

-- 최소 필요 권한
GRANT SELECT, LOCK TABLES, SHOW VIEW, EVENT, TRIGGER ON *.* TO 'backup_user'@'%';
GRANT RELOAD ON *.* TO 'backup_user'@'%';
```

## 2. 완전한 데이터베이스 백업

### 2.1 기본 백업 명령어 (프로시저, 함수, 트리거 포함)
```bash
# 단일 데이터베이스 완전 백업
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --create-options \
  --extended-insert \
  --quick \
  --lock-tables=false \
  --add-drop-database \
  --databases [database_name] > backup_$(date +%Y%m%d_%H%M%S).sql

# 예시
mysqldump -u root -p \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --create-options \
  --extended-insert \
  --quick \
  --lock-tables=false \
  --add-drop-database \
  --databases mywebsite_db > mywebsite_backup_20241215_143000.sql
```

### 2.2 옵션 설명
- `--single-transaction`: InnoDB 테이블의 일관된 백업 (트랜잭션 격리)
- `--routines`: 저장 프로시저와 함수 포함
- `--events`: 이벤트 스케줄러 이벤트 포함
- `--triggers`: 트리거 포함
- `--create-options`: 테이블 생성 옵션 포함
- `--extended-insert`: 다중 행 INSERT 문 사용 (복원 속도 향상)
- `--quick`: 결과를 메모리에 저장하지 않고 직접 출력
- `--lock-tables=false`: 테이블 잠금 방지 (--single-transaction과 함께 사용)
- `--add-drop-database`: 복원 시 기존 DB 삭제 후 생성

### 2.3 압축 백업 (대용량 DB 권장)
```bash
# gzip 압축 백업
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --create-options \
  --extended-insert \
  --quick \
  --lock-tables=false \
  --add-drop-database \
  --databases [database_name] | gzip > backup_$(date +%Y%m%d_%H%M%S).sql.gz
```

## 3. 백업 검증

### 3.1 백업 파일 확인
```bash
# 백업 파일 크기 확인
ls -lh backup_*.sql*

# 백업 파일 내용 확인 (처음 몇 줄)
head -20 backup_20241215_143000.sql

# 백업 파일 내용 확인 (마지막 몇 줄)
tail -20 backup_20241215_143000.sql

# 압축 파일인 경우
zcat backup_20241215_143000.sql.gz | head -20
```

### 3.2 백업 완정성 확인
```bash
# SQL 문법 오류 확인
mysql -u [username] -p[password] --execute="SET SESSION sql_mode='STRICT_TRANS_TABLES';" < backup_20241215_143000.sql

# 또는 압축 파일인 경우
zcat backup_20241215_143000.sql.gz | mysql -u [username] -p[password] --execute="SET SESSION sql_mode='STRICT_TRANS_TABLES';"
```

## 4. 새 서버에서 복원

### 4.1 새 서버 준비
```bash
# MySQL 서비스 상태 확인
sudo systemctl status mysql

# MySQL 접속 확인
mysql -u root -p -e "SELECT VERSION();"
```

### 4.2 데이터베이스 복원
```bash
# 일반 SQL 파일 복원
mysql -u [username] -p[password] < backup_20241215_143000.sql

# 압축 파일 복원
zcat backup_20241215_143000.sql.gz | mysql -u [username] -p[password]

# 복원 진행상황 모니터링 (pv 설치 필요)
pv backup_20241215_143000.sql | mysql -u [username] -p[password]
```

### 4.3 복원 후 검증
```bash
# 데이터베이스 존재 확인
mysql -u [username] -p[password] -e "SHOW DATABASES;"

# 테이블 목록 확인
mysql -u [username] -p[password] -e "USE [database_name]; SHOW TABLES;"

# 프로시저 확인
mysql -u [username] -p[password] -e "USE [database_name]; SHOW PROCEDURE STATUS WHERE Db='[database_name]';"

# 함수 확인
mysql -u [username] -p[password] -e "USE [database_name]; SHOW FUNCTION STATUS WHERE Db='[database_name]';"

# 트리거 확인
mysql -u [username] -p[password] -e "USE [database_name]; SHOW TRIGGERS;"

# 이벤트 확인
mysql -u [username] -p[password] -e "USE [database_name]; SHOW EVENTS;"

# 데이터 개수 확인 (주요 테이블)
mysql -u [username] -p[password] -e "USE [database_name]; SELECT COUNT(*) FROM [main_table];"
```

## 5. 고급 백업 옵션

### 5.1 특정 테이블만 백업
```bash
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --triggers \
  [database_name] [table1] [table2] > specific_tables_backup.sql
```

### 5.2 스키마만 백업 (구조만)
```bash
mysqldump -u [username] -p[password] \
  --no-data \
  --routines \
  --events \
  --triggers \
  --databases [database_name] > schema_only_backup.sql
```

### 5.3 데이터만 백업 (구조 제외)
```bash
mysqldump -u [username] -p[password] \
  --no-create-info \
  --complete-insert \
  --databases [database_name] > data_only_backup.sql
```

## 6. 이관 시 주의사항

### 6.1 서비스 중단 최소화
1. **읽기 전용 모드 설정**
```sql
-- 백업 시작 전
SET GLOBAL read_only = ON;
FLUSH TABLES WITH READ LOCK;

-- 백업 완료 후
SET GLOBAL read_only = OFF;
UNLOCK TABLES;
```

2. **마스터-슬레이브 복제 활용**
- 슬레이브 서버에서 백업 수행
- 마스터 서버 부하 최소화

### 6.2 대용량 DB 이관 팁
```bash
# 병렬 백업 (mydumper 사용 권장)
# mydumper 설치 후
mydumper -u [username] -p[password] -B [database_name] -c -e --trx-consistency-only -o /backup/directory/

# 병렬 복원
myloader -u [username] -p[password] -B [database_name] -d /backup/directory/
```

### 6.3 네트워크 전송
```bash
# 원격 서버로 직접 전송
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --databases [database_name] | \
  ssh user@remote_server "mysql -u [remote_username] -p[remote_password]"

# 압축하여 전송
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --databases [database_name] | \
  gzip | ssh user@remote_server "gunzip | mysql -u [remote_username] -p[remote_password]"
```

## 7. 문제 해결

### 7.1 일반적인 오류
- **ERROR 1044**: 권한 부족 → 사용자 권한 확인
- **ERROR 2013**: 연결 시간 초과 → `--quick` 옵션 사용
- **ERROR 1146**: 테이블 없음 → `--add-drop-table` 옵션 확인

### 7.2 백업 파일 크기 최적화
```bash
# 불필요한 데이터 제외
mysqldump -u [username] -p[password] \
  --single-transaction \
  --routines \
  --events \
  --triggers \
  --where="created_date > '2023-01-01'" \
  --databases [database_name] > optimized_backup.sql
```

## 8. 성능 최적화 팁

### 8.1 백업 성능 향상
- `--quick`: 메모리 사용량 최소화
- `--single-transaction`: 일관성 유지하면서 잠금 최소화
- `--extended-insert`: 복원 속도 향상

### 8.2 복원 성능 향상
```sql
-- 복원 전 설정
SET foreign_key_checks = 0;
SET unique_checks = 0;
SET autocommit = 0;

-- 복원 실행
SOURCE backup_20241215_143000.sql;

-- 복원 후 설정 복구
SET foreign_key_checks = 1;
SET unique_checks = 1;
SET autocommit = 1;
```

이 가이드를 따라하시면 프로시저, 함수, 트리거 등을 모두 포함한 완전한 데이터베이스 이관이 가능합니다.