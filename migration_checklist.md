# MySQL 데이터베이스 이관 체크리스트

## 이관 전 준비사항 체크리스트

### 📋 환경 준비
- [ ] 새 서버에 MySQL 5.x 설치 및 설정 완료
- [ ] 새 서버의 MySQL 버전이 기존 서버와 호환되는지 확인
- [ ] 백업 파일 저장을 위한 충분한 디스크 공간 확보 (DB 크기의 3배 이상 권장)
- [ ] 네트워크 연결 상태 및 대역폭 확인
- [ ] 방화벽 설정 확인 (MySQL 포트 3306 열림)

### 🔐 권한 및 보안
- [ ] 백업 수행할 MySQL 사용자 권한 확인 (`SELECT`, `LOCK TABLES`, `SHOW VIEW`, `EVENT`, `TRIGGER`, `RELOAD`)
- [ ] 새 서버의 MySQL 사용자 계정 생성 및 권한 설정
- [ ] SSL 연결 설정 (필요한 경우)
- [ ] 백업 파일 암호화 방법 결정

### 📊 현재 상태 파악
- [ ] 현재 데이터베이스 크기 측정
- [ ] 테이블, 프로시저, 함수, 트리거, 이벤트 개수 확인
- [ ] 실행 중인 프로세스 및 연결 확인
- [ ] 바이너리 로그 설정 확인

### ⏰ 이관 계획
- [ ] 서비스 중단 시간 계획 및 공지
- [ ] 백업 수행 시간 예상 (테스트 백업으로 측정)
- [ ] 롤백 계획 수립
- [ ] 이관 담당자 및 역할 분담

## 백업 수행 체크리스트

### 🔒 백업 전 조치
- [ ] 웹 애플리케이션을 읽기 전용 모드로 설정
- [ ] 실행 중인 배치 작업 중지
- [ ] 현재 연결된 세션 확인 및 정리
```sql
-- 현재 연결 확인
SHOW PROCESSLIST;

-- 읽기 전용 모드 설정
SET GLOBAL read_only = ON;
FLUSH TABLES WITH READ LOCK;
```

### 💾 백업 실행
- [ ] 완전 백업 명령어 실행 (프로시저, 함수, 트리거, 이벤트 포함)
- [ ] 백업 진행상황 모니터링
- [ ] 백업 파일 크기 및 무결성 확인
- [ ] 백업 로그 확인 (오류 메시지 체크)

### ✅ 백업 후 조치
- [ ] 읽기 전용 모드 해제
```sql
SET GLOBAL read_only = OFF;
UNLOCK TABLES;
```
- [ ] 백업 파일을 안전한 위치로 복사
- [ ] 백업 파일 체크섬 생성
```bash
md5sum backup_file.sql > backup_file.sql.md5
```

## 복원 수행 체크리스트

### 🎯 새 서버 준비
- [ ] MySQL 서비스 정상 동작 확인
- [ ] 복원할 데이터베이스 이름 결정
- [ ] 기존 데이터베이스 백업 (있는 경우)
- [ ] 복원 성능 최적화 설정 적용

### 🔄 복원 실행
- [ ] 백업 파일 새 서버로 전송 완료
- [ ] 백업 파일 무결성 확인 (체크섬 비교)
- [ ] 복원 스크립트 실행
- [ ] 복원 진행상황 모니터링
- [ ] 오류 로그 확인

### 🔍 복원 검증
- [ ] 데이터베이스 존재 확인
- [ ] 테이블 개수 및 구조 확인
- [ ] 데이터 개수 확인 (주요 테이블)
- [ ] 프로시저 동작 테스트
- [ ] 함수 동작 테스트
- [ ] 트리거 동작 테스트
- [ ] 이벤트 스케줄러 상태 확인
- [ ] 인덱스 및 제약조건 확인
- [ ] 문자셋 및 콜레이션 확인

## 애플리케이션 연동 체크리스트

### 🔧 설정 변경
- [ ] 애플리케이션 DB 연결 설정 변경
- [ ] 연결 풀 설정 조정
- [ ] 타임아웃 설정 확인
- [ ] SSL 설정 적용 (필요한 경우)

### 🧪 기능 테스트
- [ ] 데이터베이스 연결 테스트
- [ ] 주요 기능 동작 테스트
- [ ] 읽기/쓰기 작업 테스트
- [ ] 트랜잭션 처리 테스트
- [ ] 성능 테스트 (응답시간, 처리량)

### 📊 모니터링 설정
- [ ] 데이터베이스 모니터링 도구 설정
- [ ] 알림 설정 (에러, 성능 저하)
- [ ] 로그 수집 및 분석 도구 설정
- [ ] 백업 스케줄 설정

## 이관 완료 후 체크리스트

### 🏁 최종 확인
- [ ] 모든 기능 정상 동작 확인
- [ ] 성능 기준치 만족 확인
- [ ] 데이터 일관성 확인
- [ ] 사용자 피드백 수집

### 🧹 정리 작업
- [ ] 기존 서버 백업 파일 정리
- [ ] 임시 파일 및 로그 정리
- [ ] 문서 업데이트 (서버 정보, 접속 정보 등)
- [ ] 팀원에게 이관 완료 공지

### 📈 사후 관리
- [ ] 정기 백업 스케줄 설정
- [ ] 모니터링 대시보드 확인
- [ ] 성능 최적화 작업 계획
- [ ] 장애 대응 절차 업데이트

## 응급 상황 대응

### 🚨 롤백 절차
1. **즉시 조치**
   - [ ] 웹 서비스 중지 또는 점검 페이지 표시
   - [ ] 기존 서버로 DB 연결 복구
   - [ ] 사용자 공지

2. **원인 파악**
   - [ ] 에러 로그 분석
   - [ ] 성능 지표 확인
   - [ ] 데이터 일관성 확인

3. **재이관 준비**
   - [ ] 문제점 해결 방안 수립
   - [ ] 테스트 환경에서 재검증
   - [ ] 이관 절차 수정

## 주요 명령어 참고

### 백업 명령어
```bash
# 완전 백업
./mysql_backup.sh -u root -p password -d mywebsite_db -o /backup -c --verify

# 수동 백업
mysqldump -u root -p --single-transaction --routines --events --triggers --databases mywebsite_db > backup.sql
```

### 복원 명령어
```bash
# 스크립트 사용
./mysql_restore.sh -u root -p password -f /backup/backup.sql --verify

# 수동 복원
mysql -u root -p < backup.sql
```

### 검증 명령어
```bash
# 데이터 개수 비교
mysql -u root -p -e "SELECT table_name, table_rows FROM information_schema.tables WHERE table_schema='mywebsite_db';"

# 객체 개수 확인
mysql -u root -p -e "SELECT 
  (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='mywebsite_db') AS tables,
  (SELECT COUNT(*) FROM information_schema.routines WHERE routine_schema='mywebsite_db') AS routines,
  (SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema='mywebsite_db') AS triggers,
  (SELECT COUNT(*) FROM information_schema.events WHERE event_schema='mywebsite_db') AS events;"
```

---
**💡 팁**: 이관 작업은 반드시 테스트 환경에서 먼저 수행하여 절차를 검증한 후 운영 환경에 적용하세요.