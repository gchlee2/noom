# MySQL 데이터베이스 이관 체크리스트

## 사전 준비 단계

### 1. 환경 확인
- [ ] 원본 서버 MySQL 버전 확인
  ```bash
  mysql -V
  # 또는
  mysql -u root -p -e "SELECT VERSION();"
  ```
- [ ] 대상 서버 MySQL 버전 확인 (호환성 검토)
- [ ] 원본 서버 문자셋/콜레이션 확인
  ```sql
  SHOW VARIABLES LIKE 'character_set_%';
  SHOW VARIABLES LIKE 'collation_%';
  ```
- [ ] 대상 서버 문자셋/콜레이션 설정 확인

### 2. 데이터베이스 분석
- [ ] 데이터베이스 크기 확인
  ```sql
  SELECT 
    table_schema AS 'Database',
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)'
  FROM information_schema.tables
  WHERE table_schema = 'your_database_name'
  GROUP BY table_schema;
  ```
- [ ] 테이블 수 확인
- [ ] 저장 프로시저/함수 목록 확인
- [ ] 트리거 목록 확인
- [ ] 뷰 목록 확인
- [ ] 이벤트 스케줄러 사용 여부 확인

### 3. 백업 준비
- [ ] 백업 저장 공간 확보 (DB 크기의 2배 이상 권장)
- [ ] 네트워크 대역폭 확인
- [ ] 백업 시간대 결정 (서비스 영향 최소화)
- [ ] 백업 스크립트 권한 설정
  ```bash
  chmod +x mysql_backup_script.sh
  chmod +x mysql_restore_script.sh
  ```

## 백업 단계

### 4. 백업 실행
- [ ] 테스트 환경에서 백업 스크립트 테스트
- [ ] 실제 백업 실행
  ```bash
  ./mysql_backup_script.sh
  ```
- [ ] 백업 파일 무결성 확인
- [ ] 백업 파일 크기 확인
- [ ] 백업 로그 검토

### 5. 백업 검증
- [ ] 프로시저/함수 백업 확인
  ```bash
  # 압축 파일의 경우
  zgrep -c "CREATE.*PROCEDURE\|CREATE.*FUNCTION" backup_file.sql.gz
  ```
- [ ] 트리거 백업 확인
- [ ] 데이터 샘플 확인

## 전송 단계

### 6. 파일 전송
- [ ] 전송 방법 선택 (SCP/RSYNC/FTP)
- [ ] 전송 시작
  ```bash
  # SCP 예제
  scp backup_file.sql.gz user@target-server:/backup/
  
  # RSYNC 예제 (대용량)
  rsync -avz --progress backup_file.sql.gz user@target-server:/backup/
  ```
- [ ] 전송 완료 확인
- [ ] 대상 서버에서 파일 무결성 확인 (MD5/SHA256)
  ```bash
  # 원본 서버
  md5sum backup_file.sql.gz
  
  # 대상 서버
  md5sum /backup/backup_file.sql.gz
  ```

## 복원 단계

### 7. 복원 준비
- [ ] 대상 서버 MySQL 서비스 상태 확인
- [ ] 필요한 권한 확인
- [ ] max_allowed_packet 설정 확인/조정
  ```sql
  SHOW VARIABLES LIKE 'max_allowed_packet';
  ```

### 8. 복원 실행
- [ ] 테스트 DB에서 복원 테스트 (가능한 경우)
- [ ] 실제 복원 실행
  ```bash
  ./mysql_restore_script.sh backup_file.sql.gz
  ```
- [ ] 복원 로그 확인
- [ ] 에러 메시지 검토

## 검증 단계

### 9. 데이터 검증
- [ ] 데이터베이스 목록 확인
- [ ] 테이블 수 비교
- [ ] 레코드 수 비교 (주요 테이블)
  ```sql
  SELECT COUNT(*) FROM important_table;
  ```
- [ ] 프로시저/함수 동작 테스트
- [ ] 트리거 동작 테스트

### 10. 애플리케이션 연동
- [ ] DB 연결 설정 변경
- [ ] 연결 테스트
- [ ] 기본 기능 테스트
- [ ] 성능 테스트

## 마무리 단계

### 11. 사용자 권한
- [ ] 필요한 사용자 계정 생성
- [ ] 권한 부여
  ```sql
  GRANT ALL PRIVILEGES ON database_name.* TO 'user'@'%' IDENTIFIED BY 'password';
  FLUSH PRIVILEGES;
  ```
- [ ] 권한 테스트

### 12. 최종 확인
- [ ] 모든 기능 정상 동작 확인
- [ ] 성능 모니터링
- [ ] 백업 정책 수립
- [ ] 문서화 완료

## 롤백 계획

### 13. 문제 발생 시
- [ ] 원본 서버 백업 보관
- [ ] 롤백 절차 문서화
- [ ] 긴급 연락처 목록
- [ ] 복구 시간 목표(RTO) 설정

## 주의사항

1. **백업 전 반드시 테스트 환경에서 검증**
2. **운영 중단 시간 최소화를 위한 계획 수립**
3. **백업 파일은 최소 2개 이상 보관**
4. **이관 후 최소 1주일은 원본 서버 유지**
5. **모든 단계마다 로그 기록 보관**