-- ============================================================
-- 1단계 — webapp_user 로 DB 열거 (A1-06 ~ A1-09)
-- ============================================================
-- 사용법 (웹 EC2 리버스셸에서):
--   mysql -h 10.20.30.20 -u webapp_user -p'<비밀번호>' skylogis_db -e "SOURCE 03-db-enum-webapp-user.sql"
--   또는 쿼리를 하나씩 -e 옵션으로 실행
--   비밀번호: <accounts-registry.md §3: webapp_user>
-- ============================================================

-- A1-06: 테이블 목록·권한 확인
SHOW TABLES;
SHOW GRANTS FOR CURRENT_USER();

-- A1-07: 직원 정보 수집 (피싱 대상 선정)
SELECT employee_no, employee_name, department, work_email, extension_no
  FROM employees
 ORDER BY department, employee_no;

-- A1-08: 접근 한계 확인 — ERROR 1142 기대
SELECT * FROM shipment_recipients LIMIT 1;
SELECT * FROM partner_accounts LIMIT 1;

-- A1-09: 배송·거래처·센터 정보
SELECT shipment_id, tracking_no, partner_id, service_type, current_status FROM shipments LIMIT 10;
SELECT partner_id, partner_code, partner_name, partner_type, status FROM partners LIMIT 10;
SELECT center_id, center_code, center_name, region FROM logistics_centers;
SELECT * FROM portal_downloads;
