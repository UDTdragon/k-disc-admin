-- 검사코드 추가요청 기록 (중복 요청을 막으려고 요청 시각과 수량만 남김. 담당자 이름·연락처는 저장하지 않음)
-- 기존 데이터는 바꾸지 않는다. 여러 번 실행해도 결과가 같다.
create table if not exists public.requests (
  id           uuid primary key,
  owner        uuid not null default auth.uid() references auth.users(id) on delete cascade,
  ord          int  not null default 0,
  requested_at text not null check (char_length(requested_at) <= 20),
  qty          int  not null check (qty between 1 and 1000000)
);
create index if not exists requests_owner_idx on public.requests(owner);

-- RLS: 로그인한 사람(익명 포함)이 자기 행만
alter table public.requests enable row level security;
drop policy if exists own_rows on public.requests;
create policy own_rows on public.requests for all to authenticated
  using (owner = (select auth.uid())) with check (owner = (select auth.uid()));
revoke all on public.requests from anon;
grant select, insert, update, delete on public.requests to authenticated;
