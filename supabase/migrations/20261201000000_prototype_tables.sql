-- k-DISC 조직관리자 개편안 프로토타입 저장용 테이블
-- 예시 데이터만 저장한다. 방문자는 익명 로그인하고, RLS로 자기 행만 읽고 쓴다.
-- service_role 키는 쓰지 않는다. 브라우저에는 publishable(anon) 키만 넣는다.

-- 분류 (1차: parent_id 없음 / 2차: parent_id = 1차 id)
create table if not exists public.groups (
  id         uuid primary key,
  owner      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  parent_id  uuid references public.groups(id) on delete cascade,
  name       text not null check (char_length(name) between 1 and 20),
  mgr        text not null default '' check (char_length(mgr) <= 20),
  ord        int  not null default 0,
  created_at timestamptz not null default now()
);

-- 검사코드 (방문자마다 같은 예시 코드 18개를 따로 가짐)
create table if not exists public.codes (
  owner      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  code       text not null check (char_length(code) <= 20),
  ord        int  not null default 0,
  g1         uuid,           -- 1차 분류 (없으면 조직 미지정)
  g2         uuid,           -- 2차 분류
  st         text not null default 'unused' check (st in ('unused','ing','done')),
  name       text not null default '' check (char_length(name) <= 20),
  tel        text not null default '' check (char_length(tel) <= 20),   -- 가린 번호만 (010-****-1234)
  type       text not null default '' check (char_length(type) <= 4),
  test_date  text not null default '' check (char_length(test_date) <= 10),
  sent       jsonb,          -- 최근 발송 표시 {t,n,d,to}. 할당 취소 시 null
  primary key (owner, code)
);

-- 발송 이력 (한 번 보낸 묶음당 한 줄). 할당 취소된 코드는 voided에 남기고 원본은 지우지 않음
create table if not exists public.send_log (
  id         uuid primary key,
  owner      uuid not null default auth.uid() references auth.users(id) on delete cascade,
  ord        int  not null default 0,
  sent_at    text not null check (char_length(sent_at) <= 20),
  method     text not null check (method in ('kakao','mail')),
  total      int  not null check (total between 0 and 1000),
  ok         int  not null check (ok between 0 and 1000),
  ns         int  not null check (ns between 0 and 1000),
  codes      text[] not null default '{}' check (cardinality(codes) <= 1000),
  voided     text[] not null default '{}' check (cardinality(voided) <= 1000)
);

create index if not exists groups_owner_idx   on public.groups(owner);
create index if not exists send_log_owner_idx on public.send_log(owner);

-- RLS: 로그인한 사람(익명 포함)이 자기 행만
alter table public.groups   enable row level security;
alter table public.codes    enable row level security;
alter table public.send_log enable row level security;

do $$
declare t text;
begin
  foreach t in array array['groups','codes','send_log'] loop
    execute format('drop policy if exists own_rows on public.%I', t);
    execute format('create policy own_rows on public.%I for all to authenticated
                    using (owner = (select auth.uid())) with check (owner = (select auth.uid()))', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
  end loop;
end $$;
