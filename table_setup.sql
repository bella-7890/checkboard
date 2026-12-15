-- 교육 준비 체크 보드: table 만들기와 접근 권한 설정
-- Supabase의 SQL Editor에 전체를 붙여 넣고 Run을 누릅니다.
-- 교육용 가상 데이터 전용입니다. 누구나 읽고 쓸 수 있게 열어 두는 설정이므로
-- 실제 이름, 연락처, 사내 정보는 넣지 않습니다.

-- 잘못 만들었을 때: 이 query 전체를 다시 붙여 넣고 Run을 누르면
-- 기존 table을 지우고 처음 상태로 새로 만듭니다. table 안의 데이터도 함께 지워집니다.

-- 0. 기존 table이 있으면 지우기 (처음 만들 때는 아무 일도 일어나지 않습니다)
drop table if exists public.prep_items;

-- 1. table 만들기: 준비 항목 한 개가 row 하나입니다.
create table public.prep_items (
  id            bigint generated always as identity primary key, -- row 번호 (자동)
  training_id   uuid    not null,               -- 교육 번호: 같은 교육의 row 6개가 같은 값
  training_name text    not null,               -- 교육명
  training_date date    not null,               -- 교육일
  registered_by text    not null,               -- 등록자 (부서명이나 별명. 실제 이름은 넣지 않음)
  item_name     text    not null,               -- 준비 항목
  due_date      date    not null,               -- 항목 기한
  done          boolean not null default false, -- 완료 여부
  done_at       timestamptz,                    -- 완료로 바꾼 시각 (체크를 풀면 비움)
  created_at    timestamptz not null default now() -- 등록한 시각 (자동)
);

-- 2. 접근 권한 켜기: 켜 두고 정책을 만들지 않으면 아무것도 읽고 쓸 수 없습니다.
alter table public.prep_items enable row level security;

-- 3. 정책 만들기: 공개용 키로 읽기, 넣기, 고치기, 지우기를 허용합니다.
create policy "read for everyone"   on public.prep_items for select to anon using (true);
create policy "insert for everyone" on public.prep_items for insert to anon with check (true);
create policy "update for everyone" on public.prep_items for update to anon using (true) with check (true);
create policy "delete for everyone" on public.prep_items for delete to anon using (true);

-- 4. 공개용 키에 table 사용 권한 주기
grant select, insert, update, delete on public.prep_items to anon;
