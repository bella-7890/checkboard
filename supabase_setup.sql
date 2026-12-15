-- 교육 준비사항 확인 도구: Supabase 설정
-- Supabase 화면의 SQL Editor에 전체를 붙여 넣고 한 번 실행한다. 다시 실행해도 안전하다.
-- 연습용 자료는 모두 지어낸 것이다.

-- 0. 예전 구조의 table 정리 ------------------------------------------------
-- 예전 table_setup.sql로 만든 prep_items(training_name column이 있는 구조)가
-- 남아 있을 때만 지운다. 안의 자료도 함께 지워진다.
-- 이 파일로 만든 table은 지우지 않는다.

do $$
begin
  if exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'prep_items' and column_name = 'training_name'
  ) then
    drop table public.prep_items;
  end if;
end;
$$;

-- 1. table ---------------------------------------------------------------

create table if not exists public.trainings (
  id            uuid primary key default gen_random_uuid(),
  name          text not null check (char_length(name) between 1 and 50),
  training_date date not null,
  created_at    timestamptz not null default now(),
  unique (name, training_date)
);

create table if not exists public.prep_items (
  id          uuid primary key default gen_random_uuid(),
  training_id uuid not null references public.trainings (id) on delete cascade,
  sort_order  integer not null check (sort_order between 1 and 6),
  item_name   text not null,
  days_before integer not null check (days_before >= 0),
  due_date    date not null,
  is_done     boolean not null default false,
  done_at     timestamptz,
  unique (training_id, sort_order)
);

-- 2. 권한 ----------------------------------------------------------------
-- 로그인하지 않은 방문자(anon)는 읽기와 완료 체크만 할 수 있다.

alter table public.trainings  enable row level security;
alter table public.prep_items enable row level security;

revoke all on public.trainings  from anon, authenticated;
revoke all on public.prep_items from anon, authenticated;

grant select on public.trainings  to anon;
grant select on public.prep_items to anon;
grant update (is_done, done_at) on public.prep_items to anon;

drop policy if exists "anon read trainings" on public.trainings;
create policy "anon read trainings" on public.trainings
  for select to anon using (true);

drop policy if exists "anon read prep_items" on public.prep_items;
create policy "anon read prep_items" on public.prep_items
  for select to anon using (true);

drop policy if exists "anon check prep_items" on public.prep_items;
create policy "anon check prep_items" on public.prep_items
  for update to anon using (true) with check (true);

-- 3. 등록 처리 -----------------------------------------------------------
-- 교육 한 건과 준비 항목 여섯 건을 한 번에 저장한다.
-- 기한 규칙(교육일 며칠 전)은 여기 한 곳에만 둔다.

create or replace function public.create_training(p_name text, p_training_date date)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_id   uuid;
begin
  if v_name = '' then
    raise exception '교육 이름을 입력해 주세요.';
  end if;
  if char_length(v_name) > 50 then
    raise exception '교육 이름은 50자까지 입력할 수 있습니다.';
  end if;
  if p_training_date is null then
    raise exception '교육일을 선택해 주세요.';
  end if;
  -- "오늘"은 화면에서 방문자 기기 날짜로 확인한다. 여기서는 시차를 감안해 하루 여유를 둔다.
  if p_training_date < (now() at time zone 'Asia/Seoul')::date - 1 then
    raise exception '교육일은 오늘 또는 그 이후여야 합니다.';
  end if;

  insert into trainings (name, training_date)
  values (v_name, p_training_date)
  returning id into v_id;

  insert into prep_items (training_id, sort_order, item_name, days_before, due_date)
  select v_id, r.sort_order, r.item_name, r.days_before, p_training_date - r.days_before
  from (values
    (1, '강의장 예약',    14),
    (2, '강사 일정 확정', 14),
    (3, '수강 안내 발송',  7),
    (4, '교재 인쇄',       5),
    (5, '다과 주문',       3),
    (6, '장비 점검',       1)
  ) as r (sort_order, item_name, days_before);

  return v_id;
end;
$$;

revoke all on function public.create_training(text, date) from public;
grant execute on function public.create_training(text, date) to anon;

-- 4. 연습용 자료 ---------------------------------------------------------
-- 교육일은 이 SQL을 실행하는 날을 기준으로 정한다. 같은 이름이 이미 있으면 넣지 않는다.

do $$
declare
  v_today date := (now() at time zone 'Asia/Seoul')::date;
  v_id    uuid;
begin
  if not exists (select 1 from trainings where name = '(연습) 신입사원 입문 교육') then
    v_id := create_training('(연습) 신입사원 입문 교육', v_today + 2);
    update prep_items set is_done = true, done_at = now()
    where training_id = v_id and sort_order in (1, 2, 3);
  end if;

  if not exists (select 1 from trainings where name = '(연습) 리더십 기초 교육') then
    v_id := create_training('(연습) 리더십 기초 교육', v_today + 10);
    update prep_items set is_done = true, done_at = now()
    where training_id = v_id and sort_order = 1;
  end if;

  if not exists (select 1 from trainings where name = '(연습) 엑셀 실무 교육') then
    perform create_training('(연습) 엑셀 실무 교육', v_today + 30);
  end if;
end;
$$;
